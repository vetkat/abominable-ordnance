-- A monster with two payloads. No larva has two payloads yet, so each
-- test writes the entry in storage.loaded by hand. Each test has a spot
-- of its own on the row y = 9000, from x = 4000.5 on, at least 100 tiles
-- from the next. A spot is at the middle of a tile.
local Damage = require("shell.damage")
local Feral = require("core.feral")
local FeralShell = require("shell.feral")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")
local Setup = require("shell.setup")

local surface = function()
  return game.surfaces[1]
end

test("a monster with acid and flame leaves both trails", function()
  local spot = { 4000.5, 9000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "acid", "flame" })
  local pack = Helpers.still("medium-biter", { spot[1] - 0.5, spot[2] }, Names.TAMED)
  local native = Helpers.still("medium-biter", { spot[1] + 0.5, spot[2] }, "enemy")
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local result = {
    puddles = Helpers.count_named(Names.PUDDLE, spot, 2),
    flames = Helpers.count_named(Names.FLAME_TRAIL, spot, 2),
    native = Helpers.hurt(native),
    pack = Helpers.hurt(pack),
  }
  Helpers.unload(biter)
  Helpers.put_out(spot)
  Helpers.destroy_all({ biter, pack, native })
  assert(ok, err)
  assert(result.puddles == 1, result.puddles .. " acid puddles")
  assert(result.flames == 1, result.flames .. " flame trails")
  assert(result.native, "the native kept its health")
  assert(not result.pack, "the pack lost health")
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
  local hit = Damage.hit
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.hit = function()
    biter.destroy()
  end
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  Damage.hit = hit
  local flames = Helpers.count_named(Names.FLAME_TRAIL, spot, 5)
  Helpers.unload(biter)
  Helpers.put_out(spot)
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
