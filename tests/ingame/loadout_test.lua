-- Larvae and monsters with two payloads: the live effects, the death
-- effects, the feral radius, the landing, the spoil and the research.
-- Some tests write the entry in storage.loaded by hand, others load a
-- monster from a larva. Each test has a spot of its own on the row
-- y = 9000, from x = 4000.5 on, at least 100 tiles from the next. A spot
-- is at the middle of a tile.
local Damage = require("shell.damage")
local Feral = require("core.feral")
local FeralShell = require("shell.feral")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")
local Setup = require("shell.setup")

local surface = function()
  return game.surfaces[1]
end

-- The look-alikes that the effects of a test can leave at its spot.
local LOOKALIKES = {
  Names.PUDDLE,
  Names.FLAME_TRAIL,
  Names.PUFF,
  Names.SLOW_PUFF,
  Names.SLOW_BURST,
  Names.BEAM,
  Names.CLOUD,
  Names.POOL,
}

-- Destroys the fires and the look-alikes near a spot. It skips a
-- look-alike that the game lacks, such as the beam without Space Age.
local function sweep(spot)
  Helpers.put_out(spot)
  local names = {}
  for _, name in ipairs(LOOKALIKES) do
    if prototypes.entity[name] then
      names[#names + 1] = name
    end
  end
  Helpers.destroy_all(
    surface().find_entities_filtered({ name = names, position = spot, radius = 10 })
  )
end

test("a monster with acid and flame leaves both trails", function()
  local spot = { 4000.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "acid", "flame" })
  local pack = Helpers.still("medium-biter", { spot[1] - 0.5, spot[2] }, Names.TAMED)
  local native = Helpers.still("medium-biter", { spot[1] + 0.5, spot[2] }, "enemy")
  -- No target tells the acid hit from the flame hit, so the test records
  -- the payload of each hit and still deals it.
  local hit, hits = Damage.hit, {}
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.hit = function(opts)
    hits[#hits + 1] = opts.payload
    return hit(opts)
  end
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  Damage.hit = hit
  local result = {
    puddles = Helpers.count_named(Names.PUDDLE, spot, 2),
    flames = Helpers.count_named(Names.FLAME_TRAIL, spot, 2),
    native = Helpers.hurt(native),
    pack = Helpers.hurt(pack),
  }
  Helpers.unload(biter)
  sweep(spot)
  Helpers.destroy_all({ biter, pack, native })
  assert(ok, err)
  assert(result.puddles == 1, result.puddles .. " acid puddles")
  assert(result.flames == 1, result.flames .. " flame trails")
  assert(result.native, "the native kept its health")
  assert(not result.pack, "the pack lost health")
  assert(
    #hits == 2 and hits[1] == "acid" and hits[2] == "flame",
    "the hits carried " .. table.concat(hits, ", ")
  )
end)

tags("space-age")
test("a monster with slowdown and tesla slows and arcs", function()
  local spot = { 4100.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "slowdown", "tesla" })
  local native = Helpers.still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local stickers, hurt = Helpers.stickers_of(native), Helpers.hurt(native)
  Helpers.unload(biter)
  sweep(spot)
  Helpers.destroy_all({ biter, native })
  assert(ok, err)
  assert(stickers >= 1, "the native has no slow sticker")
  assert(hurt, "the native kept its health")
end)

-- A guard: a first effect can kill the monster.
test("a monster that dies between two live effects raises no error", function()
  local spot = { 4200.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "acid", "flame" })
  local id = biter.unit_number
  local hit = Damage.hit
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.hit = function()
    biter.destroy()
  end
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  Damage.hit = hit
  local flames = Helpers.count_named(Names.FLAME_TRAIL, spot, 5)
  storage.loaded[id] = nil
  sweep(spot)
  Helpers.destroy_all({ biter })
  assert(ok, err)
  assert(flames == 0, flames .. " flame trails")
end)

-- A guard: the death effects already run for every payload.
test("a monster with two payloads dies with both death effects", function()
  local spot = { 4300.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local chest = Helpers.chest(surface(), { spot[1] - 1.5, spot[2] })
  local car = surface().create_entity({
    name = "car",
    position = { spot[1] + 2, spot[2] },
    force = "player",
  })
  local ok, result = pcall(Helpers.detonate, spot, { "explosive", "slowdown" }, function()
    return { chest = Helpers.hurt(chest), stickers = Helpers.stickers_of(car) }
  end)
  sweep(spot)
  Helpers.destroy_all({ chest, car })
  assert(ok, result)
  assert(result.chest, "the chest kept its health")
  assert(result.stickers >= 1, "the car has no sticker")
end)

test("a monster with two payloads goes feral 2 tiles further out", function()
  local spot = { 4400.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local reach = Feral.radius("behemoth-biter", 2) - 0.5
  local one, one_entry = Helpers.loaded_biter(spot, { "acid" }, "behemoth-biter")
  local two, two_entry = Helpers.loaded_biter(
    { spot[1] + 2 * reach, spot[2] },
    { "acid", "flame" },
    "behemoth-biter"
  )
  local character = Helpers.character(surface(), { spot[1] + reach, spot[2] })
  FeralShell.scan_player({ character = character, force = character.force }, game.tick)
  local feral = { one = one_entry.feral, two = two_entry.feral }
  Helpers.unload(one)
  Helpers.unload(two)
  Helpers.destroy_all({ character, one, two })
  assert(not feral.one, "the monster with one payload went feral")
  assert(feral.two, "the monster with two payloads stayed tamed")
end)

-- A guard: the rebuild reads the whole payload list.
test("the rebuild of the live list reads every payload", function()
  local spot = { 4500.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local explosive = Helpers.loaded_biter(spot, { "explosive" })
  local acid = Helpers.loaded_biter({ spot[1] + 2, spot[2] }, { "acid" })
  local mixed = Helpers.loaded_biter({ spot[1] + 4, spot[2] }, { "grenade", "poison" })
  local ids = { explosive.unit_number, acid.unit_number, mixed.unit_number }
  local ok, trails = pcall(Helpers.without, { "trails" }, function()
    storage.trails = {}
    Setup.on_configuration_changed()
    return {
      explosive = storage.trails[ids[1]],
      acid = storage.trails[ids[2]],
      mixed = storage.trails[ids[3]],
    }
  end)
  for _, biter in ipairs({ explosive, acid, mixed }) do
    Helpers.unload(biter)
  end
  Helpers.destroy_all({ explosive, acid, mixed })
  assert(ok, trails)
  assert(not trails.explosive, "the explosive monster joined the live list")
  assert(trails.acid, "the acid monster is missing from the live list")
  assert(trails.mixed, "the grenade and poison monster is missing from the live list")
end)

test("a larva with two payloads lands with both landing blasts", function()
  local to = { 4600.5, 9000.5 }
  local from = { to[1] - 20, to[2] }
  Helpers.arena(surface(), to)
  local rock = surface().create_entity({ name = "big-rock", position = { to[1], to[2] - 2 } })
  local car = surface().create_entity({
    name = "car",
    position = { to[1] - 2, to[2] },
    force = "player",
  })
  -- The live effects of the new monster would act in the ticks after it
  -- hatches. The test empties them and puts them back in the callback.
  local live = Damage.live
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.live = function() end
  local ok, err = pcall(Helpers.fire, from, to, "ao-larva-projectile-biter-explosive-slowdown")
  if not ok then
    Damage.live = live
    Helpers.destroy_all({ rock, car })
    error(err)
  end
  local landed_ok, landed_err = pcall(Helpers.once_landed, to, 1, 300, function(hatched)
    Damage.live = live
    local units = Helpers.tamed_units(to)
    local entry = units[1] and storage.loaded[units[1].unit_number]
    local payloads = entry and { table.unpack(entry.payloads) }
    local result = {
      rock = Helpers.hurt(rock),
      stickers = Helpers.stickers_of(car),
    }
    for _, unit in ipairs(units) do
      Helpers.unload(unit)
    end
    Helpers.destroy_all(units)
    Helpers.destroy_all({ rock, car })
    sweep(to)
    assert(hatched, "the monster did not hatch within 300 ticks")
    assert(result.rock, "the rock kept its health")
    assert(result.stickers >= 1, "the car has no slow sticker")
    assert(
      payloads and payloads[1] == "explosive" and payloads[2] == "slowdown" and #payloads == 2,
      "the new monster has the wrong payloads"
    )
  end)
  if not landed_ok then
    Damage.live = live
    error(landed_err)
  end
end)

test("a landing with no free spot sets off both payloads", function()
  local to = { 4700.5, 9000.5 }
  local from = { to[1] - 30, to[2] }
  Helpers.arena(surface(), to)
  local tiles = {}
  for x = -10, 10 do
    for y = -10, 10 do
      tiles[#tiles + 1] = { name = "deepwater", position = { to[1] + x, to[2] + y } }
    end
  end
  surface().set_tiles(tiles)
  local queue, calls = Damage.queue, {}
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.queue = function(on, position, payloads, force)
    if math.abs(position.x - to[1]) < 1 and math.abs(position.y - to[2]) < 1 then
      calls[#calls + 1] = { table.unpack(payloads) }
    end
    return queue(on, position, payloads, force)
  end
  local ok, err = pcall(Helpers.fire, from, to, "ao-larva-projectile-biter-explosive-slowdown")
  if not ok then
    Damage.queue = queue
    error(err)
  end
  after_ticks(120, function()
    Damage.queue = queue
    local units = Helpers.tamed_units(to)
    Helpers.destroy_all(units)
    sweep(to)
    assert(#units == 0, "a monster hatched in the water")
    assert(#calls == 1, #calls .. " detonations queued")
    assert(
      #calls[1] == 2 and calls[1][1] == "explosive" and calls[1][2] == "slowdown",
      "wrong payloads"
    )
  end)
end)

-- Destroys the monsters near a spot, with their entries, and what their
-- live effects left there.
local function clear(spot)
  for _, unit in ipairs(Helpers.tamed_units(spot)) do
    Helpers.unload(unit)
    unit.destroy()
  end
  sweep(spot)
end

test("a larva with two payloads spoils into a monster with both", function()
  local spot = { 4800.5, 9000.5 }
  Helpers.arena(surface(), spot)
  Helpers.spoil(Helpers.spill(surface(), spot, "ao-biter-larva-acid-flame", 1))
  after_ticks(1, function()
    local units = Helpers.tamed_units(spot)
    local entry = units[1] and storage.loaded[units[1].unit_number]
    local result = {
      count = #units,
      force = units[1] and units[1].force.name,
      payloads = entry and { table.unpack(entry.payloads) },
      trail = units[1] and storage.trails[units[1].unit_number] ~= nil,
    }
    clear(spot)
    assert(result.count == 1, result.count .. " tamed units")
    assert(result.force == Names.TAMED, "the monster belongs to " .. tostring(result.force))
    assert(
      result.payloads and result.payloads[1] == "acid" and result.payloads[2] == "flame",
      "the monster has the wrong payloads"
    )
    assert(result.trail, "the monster is not in the live list")
  end)
end)

test("the monster does not share its loadout table with another", function()
  local first, second = { 4900.5, 9000.5 }, { 4900.5, 9020.5 }
  Helpers.arena(surface(), first, 40)
  Helpers.spoil(Helpers.spill(surface(), first, "ao-biter-larva-acid-flame", 1))
  Helpers.spoil(Helpers.spill(surface(), second, "ao-biter-larva-acid-flame", 1))
  after_ticks(1, function()
    local a = storage.loaded[(Helpers.tamed_units(first)[1] or {}).unit_number]
    local b = storage.loaded[(Helpers.tamed_units(second)[1] or {}).unit_number]
    local shared = a and b and a.payloads == b.payloads
    clear(first)
    clear(second)
    assert(a and b, "a monster is missing")
    assert(shared == false, "the monsters share one payload table")
  end)
end)

test("Expand Orifices I unlocks the larvae with two payloads", function()
  local force = game.forces["ao-orifices"] or game.create_force("ao-orifices")
  local ok, result = pcall(function()
    force.technologies[Names.ORDNANCE_TECH].researched = true
    force.technologies[Names.MORE_TECH].researched = true
    local before = force.recipes["ao-load-biter-explosive-acid"].enabled
    local single = force.recipes["ao-load-biter-acid"].enabled
    force.technologies[Names.ORIFICES_TECH].researched = true
    return {
      before = before,
      single = single,
      after = force.recipes["ao-load-biter-explosive-acid"].enabled,
    }
  end)
  game.merge_forces(force, "player")
  if not ok then
    error(result)
  end
  local before, single, after = result.before, result.single, result.after
  assert(single, "the larva with one payload was locked")
  assert(not before, "the larva with two payloads was open before the research")
  assert(after, "Expand Orifices I did not unlock the larva with two payloads")
end)
