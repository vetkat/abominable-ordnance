local Balance = require("core.balance")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")
local Payloads = require("core.payloads")
local Setup = require("shell.setup")
local Species = require("core.species")
local Tamed = require("shell.tamed")

local BITER = Species.ALL[1]

local surface = function()
  return game.surfaces[1]
end

local function tamed_units(position)
  return Helpers.find_units(surface(), position, { force = Names.TAMED })
end

test("the tamed force fights the natives and spares the players", function()
  local tamed = game.forces[Names.TAMED]
  assert(tamed, "no tamed force")
  assert(not tamed.get_cease_fire("enemy"), "the tamed force spares the natives")
  assert(not game.forces["enemy"].get_cease_fire(tamed), "the natives spare the tamed force")
  assert(tamed.get_cease_fire("player"), "the tamed force attacks players")
  assert(game.forces["player"].get_cease_fire(tamed), "players attack the tamed force")
end)

test("a force made later gets cease-fire with the tamed force", function()
  local other = game.create_force("ao-test-force")
  after_ticks(1, function()
    local tamed = game.forces[Names.TAMED]
    assert(tamed.get_cease_fire(other) and other.get_cease_fire(tamed), "no cease-fire")
  end)
end)

test("the tamed force setup can run twice", function()
  Tamed.ensure()
  Tamed.ensure()
  local tamed = game.forces[Names.TAMED]
  assert(tamed.get_cease_fire("player") and not tamed.get_cease_fire("enemy"))
end)

test("a loaded larva that spoils in a character's inventory becomes a loaded monster", function()
  local position = { 700, 700 }
  Helpers.arena(surface(), position)
  local character =
    surface().create_entity({ name = "character", position = position, force = "player" })
  character.insert({ name = "ao-biter-larva-explosive", count = 1 })
  Helpers.spoil(character.get_main_inventory()[1])
  after_ticks(2, function()
    local units = tamed_units(position)
    assert(#units == 1, #units .. " tamed units")
    local entry = storage.loaded[units[1].unit_number]
    assert(entry and entry.payloads[1] == "explosive", "no loaded entry")
  end)
end)

test("a loaded monster attacks a nearby spawner", function()
  local position = { 740, 700 }
  Helpers.arena(surface(), position)
  local spawner = surface().create_entity({
    name = BITER.spawner,
    position = { position[1] + 10, position[2] },
    force = "enemy",
  })
  -- A working spawner sends defenders, which kill one small monster fast.
  spawner.disabled_by_script = true
  Helpers.spoil(Helpers.spill(surface(), position, "ao-biter-larva-poison", 1))
  after_ticks(20 * 60, function()
    local touched = not spawner.valid or spawner.health < spawner.max_health
    -- The poison monster would stay in storage.trails for later tests.
    for _, unit in
      pairs(
        surface().find_entities_filtered({ force = Names.TAMED, position = position, radius = 40 })
      )
    do
      unit.destroy()
    end
    if spawner.valid then
      spawner.destroy()
    end
    assert(touched, "the spawner is untouched")
  end)
end)

-- Hatches a loaded monster at a position and passes it to then(unit) a
-- tick later.
local function with_loaded_monster(position, item, after)
  Helpers.arena(surface(), position)
  Helpers.spoil(Helpers.spill(surface(), position, item, 1))
  after_ticks(1, function()
    after(tamed_units(position)[1])
  end)
end

test("an explosive monster that dies blows up the natives' chest", function()
  local position = { 780, 700 }
  local chest
  with_loaded_monster(position, "ao-biter-larva-explosive", function(unit)
    chest = surface().create_entity({
      name = "wooden-chest",
      position = { unit.position.x + 1.5, unit.position.y },
      force = "enemy",
    })
    local number = unit.unit_number
    unit.die()
    after_ticks(2, function()
      assert(not chest.valid or chest.health < chest.max_health, "the chest is untouched")
      assert(storage.loaded[number] == nil, "the loaded entry is still there")
    end)
  end)
end)

test("a poison monster that dies poisons a native biter", function()
  local position = { 820, 700 }
  local foe
  with_loaded_monster(position, "ao-biter-larva-poison", function(unit)
    foe = surface().create_entity({
      name = "medium-biter",
      position = { unit.position.x + 1.5, unit.position.y },
      force = "enemy",
    })
    foe.disabled_by_script = true
    unit.die()
    after_ticks(120, function()
      assert(not foe.valid or foe.health < foe.max_health, "the biter is untouched")
    end)
  end)
end)

test("a loaded monster removed without dying loses its entry", function()
  with_loaded_monster({ 860, 700 }, "ao-biter-larva-acid", function(unit)
    local number = unit.unit_number
    unit.destroy()
    after_ticks(1, function()
      assert(storage.loaded[number] == nil, "the loaded entry is still there")
    end)
  end)
end)

test("a native biter that dies sets off nothing", function()
  local position = { 900, 700 }
  Helpers.arena(surface(), position)
  local biter =
    surface().create_entity({ name = "small-biter", position = position, force = "enemy" })
  -- A death only queues its detonations, and the queue runs on a later
  -- tick. So the test checks the queue at once, and the hazards and the
  -- entities after the queue runs.
  local detonations, hazards = storage.detonation_counter, storage.hazard_counter
  biter.die()
  local queued = storage.detonation_counter ~= detonations
  after_ticks(2, function()
    local hazard = storage.hazard_counter ~= hazards
    local effects = surface().count_entities_filtered({
      position = position,
      radius = 6,
      name = { "big-explosion", Names.CLOUD, Names.POOL },
    })
    assert(not queued, "the death queued a detonation")
    assert(not hazard, "the death started a hazard")
    assert(effects == 0, effects .. " effects")
  end)
end)

-- The acid trail look-alikes near a position.
local function puddles_near(position, radius)
  return surface().count_entities_filtered({
    position = position,
    radius = radius,
    name = Names.PUDDLE,
  })
end

test("an acid monster leaves an acid trail", function()
  with_loaded_monster({ 940, 700 }, "ao-biter-larva-acid", function(unit)
    unit.disabled_by_script = true
    after_ticks(90, function()
      assert(puddles_near(unit.position, 2) >= 1, "no acid trail")
    end)
  end)
end)

test("another object's destruction leaves the loaded entries alone", function()
  local text = rendering.draw_text({
    text = "x",
    surface = surface(),
    target = { 0, 0 },
    color = { r = 1, g = 1, b = 1 },
  })
  local _, id = script.register_on_object_destroyed(text)
  storage.loaded[id] = { unit = { valid = false }, payloads = { "poison" } }
  text.destroy()
  after_ticks(1, function()
    local kept = storage.loaded[id] ~= nil
    storage.loaded[id] = nil
    assert(kept, "a render object's destruction removed a loaded entry")
  end)
end)

test("an acid monster is in the trail list", function()
  with_loaded_monster({ 1020, 700 }, "ao-biter-larva-acid", function(unit)
    assert(storage.trails[unit.unit_number], "the acid monster has no trail entry")
    unit.destroy()
  end)
end)

test("a poison monster is in the trail list", function()
  with_loaded_monster({ 1060, 700 }, "ao-biter-larva-poison", function(unit)
    local listed = storage.trails[unit.unit_number] ~= nil
    unit.destroy()
    assert(listed, "the poison monster has no trail entry")
  end)
end)

test("a monster that dies under the cursor does not stop the other trails", function()
  local position = { 1100, 700 }
  Helpers.arena(surface(), position)
  for _ = 1, Balance.trail_batch + 2 do
    Helpers.spoil(Helpers.spill(surface(), position, "ao-biter-larva-acid", 1))
  end
  after_ticks(2, function()
    local units = tamed_units(position)
    for _, unit in ipairs(units) do
      unit.disabled_by_script = true
    end
    -- Wait until a pass is under way, so the cursor holds a key.
    local function kill_under_cursor()
      local id = storage.trail_cursor
      if id == nil or storage.loaded[id] == nil then
        after_ticks(1, kill_under_cursor)
        return
      end
      local victim = storage.loaded[id].unit
      victim.destroy()
      after_ticks(Balance.acid_trail_ticks * 2, function()
        for _, unit in ipairs(units) do
          if unit.valid then
            assert(puddles_near(unit.position, 1) >= 1, "a monster lost its trail")
            unit.destroy()
          end
        end
      end)
    end
    kill_under_cursor()
  end)
end)

test("a configuration change adds old acid monsters to the trail list", function()
  with_loaded_monster({ 1140, 700 }, "ao-biter-larva-acid", function(unit)
    local number = unit.unit_number
    local entry = storage.loaded[number]
    entry.trail = "acid-splash-fire-spitter-small"
    storage.trails = nil
    Setup.on_configuration_changed()
    local trail = entry.trail
    unit.destroy()
    assert(storage.trails[number], "the old acid monster has no trail entry")
    assert(trail == nil, "the old entry keeps its trail name " .. tostring(trail))
  end)
end)

test("a monster that leaves loses its trail entry", function()
  with_loaded_monster({ 1180, 700 }, "ao-biter-larva-acid", function(unit)
    local number = unit.unit_number
    unit.destroy()
    after_ticks(1, function()
      assert(storage.trails[number] == nil, "the trail entry is still there")
    end)
  end)
end)

test("every payload effect entity exists", function()
  for _, payload in ipairs(Payloads.ALL) do
    -- A payload whose item is missing has no larva and no look-alike.
    if prototypes.item[Payloads.loaded_name(BITER, { payload.name })] then
      if payload.death.entity then
        assert(prototypes.entity[payload.death.entity], payload.death.entity)
      end
      if payload.live and payload.live.lookalike then
        assert(prototypes.entity[payload.live.lookalike], payload.live.lookalike)
      end
      if payload.sticker then
        assert(prototypes.entity[payload.sticker], payload.sticker)
      end
    end
  end
  for _, effect in ipairs(Payloads.EFFECTS) do
    if effect.death.entity then
      assert(prototypes.entity[effect.death.entity], effect.death.entity)
    end
  end
  assert(prototypes.entity[Names.SLOW_STICKER], Names.SLOW_STICKER)
  assert(prototypes.entity[Names.ATOMIC_ROCKET], Names.ATOMIC_ROCKET)
  assert(prototypes.entity[Names.NUKE_EXPLOSION], Names.NUKE_EXPLOSION)
end)

test("a configuration change unlocks new recipes of a finished research", function()
  Helpers.research(true)
  local recipe = game.forces["player"].recipes[Names.INCUBATOR]
  recipe.enabled = false
  Setup.on_configuration_changed()
  assert(recipe.enabled, "the incubator recipe stayed locked")
end)
