-- The atomic payload: the blast, the fallout, the queue of its own and
-- the atomic monster. Each test has a spot of its own on the row
-- y = 10000, from x = 4000.5 on, at least 100 tiles from the next. A
-- test that sets off the vanilla atomic blast keeps 300 tiles to the
-- next spot, because the blast reaches 35 tiles and changes the ground.
-- A spot is at the middle of a tile.
local Balance = require("core.balance")
local Damage = require("shell.damage")
local FeralShell = require("shell.feral")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")

local surface = function()
  return game.surfaces[1]
end

-- The blast reaches 35 tiles, so a test clears the natives of a wider
-- arena. A nest in reach would drop eggs and send natives elsewhere.
local ARENA = 48

-- The vanilla atomic blast runs its effects for about 280 ticks.
local BLAST_TICKS = 300

local QUEUE_FIELDS = {
  "detonations",
  "detonation_counter",
  "atomic_detonations",
  "atomic_counter",
  "atomic_last_tick",
}

-- Runs body with Damage[name] replaced by wrap(original), and puts the
-- original back also when body fails.
local function with_wrapped(name, wrap, body)
  local original = Damage[name]
  Damage[name] = wrap(original)
  local ok, result = pcall(body)
  Damage[name] = original
  if not ok then
    error(result)
  end
  return result
end

-- An entity_exists that denies the vanilla atomic rocket and its
-- picture, so a detonation takes the fallback path.
local function without_rocket(exists)
  return function(name)
    if name == Names.ATOMIC_ROCKET or name == Names.NUKE_EXPLOSION then
      return false
    end
    return exists(name)
  end
end

-- A Damage.detonate that records the payload of each call in calls and
-- runs nothing.
local function recorder(calls)
  return function()
    return function(d)
      calls[#calls + 1] = d.payload
    end
  end
end

-- The four targets of a blast test within 5 tiles of a spot. ally is
-- the biter of the force that sets off the blast.
local function blast_targets(spot, ally_force)
  local x, y = spot[1], spot[2]
  return {
    native = Helpers.still("medium-biter", { x + 3, y }, "enemy"),
    chest = Helpers.chest(surface(), { x, y + 3 }),
    ally = Helpers.still("medium-biter", { x - 3, y }, ally_force),
    rock = surface().create_entity({ name = "big-rock", position = { x, y - 3 } }),
  }
end

-- Reads which targets lost health, then destroys the ones left.
local function settle(targets)
  local hurt = {}
  for name, entity in pairs(targets) do
    hurt[name] = Helpers.hurt(entity)
  end
  Helpers.destroy_all({ targets.native, targets.chest, targets.ally, targets.rock })
  return hurt
end

-- Sets off one atomic detonation of a force among the four targets and
-- checks after the blast that each of them lost health or no longer exists.
local function blast_test(spot, force)
  Helpers.arena(surface(), spot, ARENA)
  local targets = blast_targets(spot, force)
  local ok, err = pcall(Helpers.detonate, spot, { "atomic" }, nil, {
    force = force,
    no_hazards = true,
  })
  if not ok then
    settle(targets)
    error(err)
  end
  after_ticks(BLAST_TICKS, function()
    local hurt = settle(targets)
    for _, name in ipairs({ "native", "chest", "ally", "rock" }) do
      assert(hurt[name], "the " .. name .. " is untouched")
    end
  end)
end

test("an atomic death hurts everything near it", function()
  blast_test({ 4000.5, 10000.5 }, Names.TAMED)
end)

test("a feral atomic death hurts the same targets", function()
  blast_test({ 4300.5, 10000.5 }, Names.FERAL)
end)

test("an atomic death starts a fallout", function()
  local spot = { 4600.5, 10000.5 }
  local tick = game.tick
  local hazards = with_wrapped("entity_exists", without_rocket, function()
    return Helpers.detonate(spot, { "atomic" }, function()
      local out = {}
      for _, hazard in pairs(storage.hazards) do
        out[#out + 1] = { payload = hazard.payload, end_tick = hazard.end_tick }
      end
      return out
    end)
  end)
  assert(#hazards == 1, #hazards .. " hazards")
  assert(hazards[1].payload == "fallout", "the hazard is " .. tostring(hazards[1].payload))
  local ticks = hazards[1].end_tick - tick
  assert(
    ticks == Balance.payload_damage.fallout.ticks,
    "the fallout ends " .. ticks .. " ticks after the detonation"
  )
end)

test("an atomic death with no rocket deals the fallback hit", function()
  local spot = { 4700.5, 10000.5 }
  Helpers.arena(surface(), spot)
  local near = Helpers.chest(surface(), { spot[1] + 10, spot[2] })
  local far = Helpers.chest(surface(), { spot[1] - 14, spot[2] })
  local ok, err = pcall(with_wrapped, "entity_exists", without_rocket, function()
    Helpers.detonate(spot, { "atomic" })
  end)
  local hurt = { near = Helpers.hurt(near), far = Helpers.hurt(far) }
  Helpers.destroy_all({ near, far })
  assert(ok, err)
  assert(hurt.near, "the near chest is untouched")
  assert(not hurt.far, "the far chest is hurt")
end)

test("a fallout hurts creatures and plants only", function()
  local spot = { 4800.5, 10000.5 }
  local x, y = spot[1], spot[2]
  Helpers.arena(surface(), spot)
  local targets = {
    biter = Helpers.still("medium-biter", { x + 3, y }, "enemy"),
    tree = surface().create_entity({ name = "tree-01", position = { x - 3, y } }),
    chest = Helpers.chest(surface(), { x, y + 3 }),
    nest = surface().create_entity({
      name = "biter-spawner",
      position = { x, y - 6 },
      force = "enemy",
    }),
  }
  targets.nest.disabled_by_script = true
  local ok, err = pcall(Helpers.without, Helpers.HAZARD_FIELDS, function()
    storage.hazards, storage.hazard_counter = {}, 0
    Helpers.add_hazard(Helpers.at(spot), "fallout", Balance.payload_damage.fallout.ticks)
    Damage.run_hazards(game.tick)
  end)
  local hurt = {}
  for name, entity in pairs(targets) do
    hurt[name] = Helpers.hurt(entity)
  end
  Helpers.destroy_all({ targets.biter, targets.tree, targets.chest, targets.nest })
  assert(ok, err)
  assert(hurt.biter, "the biter is untouched")
  assert(hurt.tree, "the tree is untouched")
  assert(not hurt.chest, "the chest is hurt")
  assert(not hurt.nest, "the nest is hurt")
end)

-- Counts the payloads of a list.
local function count(calls, payload)
  local n = 0
  for _, name in ipairs(calls) do
    n = n + (name == payload and 1 or 0)
  end
  return n
end

test("atomic blasts wait for the gap, and grenades do not wait", function()
  local spot = Helpers.at({ 4900.5, 10000.5 })
  local gap = Balance.atomic.gap
  local start = 1000
  local calls = {}
  local result = Helpers.without(QUEUE_FIELDS, function()
    return with_wrapped("detonate", recorder(calls), function()
      for _ = 1, 5 do
        Damage.queue(surface(), spot, { "atomic" }, Names.TAMED)
      end
      for _ = 1, 3 do
        Damage.queue(surface(), spot, { "grenade" }, Names.TAMED)
      end
      Damage.run_detonations()
      Damage.run_atomic(start)
      local first = { grenade = count(calls, "grenade"), atomic = count(calls, "atomic") }
      local wrong = {}
      for t = start + 1, start + 4 * gap do
        local before = count(calls, "atomic")
        Damage.run_atomic(t)
        local fired = count(calls, "atomic") - before
        local due = (t - start) % gap == 0 and 1 or 0
        if fired ~= due then
          wrong[#wrong + 1] = t .. ": " .. fired
        end
      end
      return { first = first, wrong = wrong, atomic = count(calls, "atomic") }
    end)
  end)
  assert(result.first.grenade == 3, result.first.grenade .. " grenades on the first tick")
  assert(result.first.atomic == 1, result.first.atomic .. " atomic on the first tick")
  assert(#result.wrong == 0, "wrong ticks: " .. table.concat(result.wrong, ", "))
  assert(result.atomic == 5, result.atomic .. " atomic in all")
end)

test("the atomic queue works in a save that lacks its fields", function()
  local spot = Helpers.at({ 5000.5, 10000.5 })
  local calls = {}
  Helpers.without({ "atomic_detonations", "atomic_counter", "atomic_last_tick" }, function()
    with_wrapped("detonate", recorder(calls), function()
      Damage.queue(surface(), spot, { "atomic" }, Names.TAMED)
      Damage.run_atomic(game.tick)
    end)
  end)
  assert(#calls == 1, #calls .. " detonations")
end)

-- The number of atomic stickers on an entity.
local function atomic_stickers(entity)
  local n = 0
  for _, sticker in pairs(entity.stickers or {}) do
    n = n + (sticker.name == Names.ATOMIC_STICKER and 1 or 0)
  end
  return n
end

-- The number of the mod's lights with the entity as target.
local function lights_on(entity)
  local n = 0
  for _, object in pairs(rendering.get_all_objects(script.mod_name)) do
    if object.type == "light" and object.target.entity == entity then
      n = n + 1
    end
  end
  return n
end

-- Spills and spoils a larva at a spot and passes the hatched monster to
-- after(unit) a tick later. Then it unloads and destroys the tamed
-- units that it found at the spot, and the acid puddles there, also
-- when after fails. So no atomic blast follows the test.
local function hatch(spot, item, after)
  Helpers.arena(surface(), spot)
  Helpers.spoil(Helpers.spill(surface(), spot, item, 1))
  after_ticks(1, function()
    local units = Helpers.tamed_units(spot)
    local ok, err = pcall(function()
      assert(#units == 1, #units .. " tamed units")
      after(units[1])
    end)
    for _, unit in ipairs(units) do
      Helpers.unload(unit)
    end
    Helpers.destroy_all(units)
    Helpers.destroy_all(
      surface().find_entities_filtered({ name = Names.PUDDLE, position = spot, radius = 10 })
    )
    assert(ok, err)
  end)
end

test("an atomic monster glows, walks slowly and stays out of the live pass", function()
  hatch({ 5100.5, 10000.5 }, "ao-biter-larva-atomic", function(unit)
    local stickers, lights = atomic_stickers(unit), lights_on(unit)
    local trail = storage.trails[unit.unit_number]
    assert(stickers == 1, stickers .. " atomic stickers")
    assert(lights == 1, lights .. " lights on the monster")
    assert(trail == nil, "the monster is in the live pass")
  end)
end)

test("an atomic monster walks slower than the same unit", function()
  local spot = { 5200.5, 10000.5 }
  local x, y = spot[1], spot[2]
  Helpers.arena(surface(), spot, ARENA)
  -- The two units walk on one line, the plain one ahead. Two units on
  -- lines 6 tiles apart take the same path, and then the plain one walks
  -- behind the slow one.
  local units = {
    slow = surface().create_entity({ name = "medium-biter", position = spot, force = Names.TAMED }),
    plain = surface().create_entity({
      name = "medium-biter",
      position = { x + 6, y },
      force = Names.TAMED,
    }),
  }
  surface().create_entity({
    name = Names.ATOMIC_STICKER,
    position = units.slow.position,
    target = units.slow,
    force = Names.TAMED,
  })
  local start = {}
  for name, unit in pairs(units) do
    start[name] = unit.position.x
    unit.commandable.set_command({
      type = defines.command.go_to_location,
      destination = { unit.position.x + 30, unit.position.y },
      distraction = defines.distraction.none,
    })
  end
  after_ticks(120, function()
    local moved = {}
    for name, unit in pairs(units) do
      moved[name] = unit.valid and unit.position.x - start[name] or -1
    end
    Helpers.destroy_all({ units.slow, units.plain })
    assert(moved.plain > 0, "the plain unit moved " .. moved.plain)
    assert(
      moved.slow < 0.8 * moved.plain,
      "the slow unit moved " .. moved.slow .. " and the plain one " .. moved.plain
    )
  end)
end)

test("a monster with an atomic bomb and acid glows and leaves a trail", function()
  hatch({ 5400.5, 10000.5 }, "ao-biter-larva-atomic-acid", function(unit)
    local stickers, trail = atomic_stickers(unit), storage.trails[unit.unit_number]
    assert(stickers == 1, stickers .. " atomic stickers")
    assert(trail, "the monster is not in the live pass")
  end)
end)

test("an atomic monster keeps its sticker and its light when it goes feral", function()
  -- hatch keeps the unit, because Helpers.tamed_units does not find a
  -- feral monster.
  hatch({ 5500.5, 10000.5 }, "ao-biter-larva-atomic", function(unit)
    FeralShell.go_feral(storage.loaded[unit.unit_number], game.tick)
    local stickers, lights = atomic_stickers(unit), lights_on(unit)
    assert(unit.force.name == Names.FERAL, "the monster belongs to " .. unit.force.name)
    assert(stickers == 1, stickers .. " atomic stickers")
    assert(lights == 1, lights .. " lights on the monster")
  end)
end)

test("Nuclear payload unlocks the atomic larvae", function()
  local force = game.forces["ao-nuclear-test"] or game.create_force("ao-nuclear-test")
  local names = { "ao-load-biter-atomic", "ao-load-biter-atomic-acid" }
  local ok, result = pcall(function()
    for _, tech in ipairs({ Names.ORDNANCE_TECH, Names.MORE_TECH, Names.ORIFICES_TECH }) do
      force.technologies[tech].researched = true
    end
    local before = {}
    for _, name in ipairs(names) do
      before[#before + 1] = force.recipes[name].enabled
    end
    force.technologies[Names.NUCLEAR_TECH].researched = true
    local after = {}
    for _, name in ipairs(names) do
      after[#after + 1] = force.recipes[name].enabled
    end
    return { before = before, after = after }
  end)
  game.merge_forces(force, "player")
  if not ok then
    error(result)
  end
  for i, name in ipairs(names) do
    assert(not result.before[i], name .. " was open before the research")
    assert(result.after[i], "Nuclear payload did not unlock " .. name)
  end
end)
