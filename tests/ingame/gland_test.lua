-- The slowdown, flame and tesla payloads. Each test has a spot of its
-- own on the row y = 8000, from x = 4000.5 on, at least 100 tiles from
-- the next. A spot is at the middle of a tile.
local Damage = require("shell.damage")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")

local surface = function()
  return game.surfaces[1]
end

test("a live effect with no look-alike raises no error", function()
  local spot = { 4000.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter =
    surface().create_entity({ name = "medium-biter", position = spot, force = Names.TAMED })
  biter.disabled_by_script = true
  local id = biter.unit_number
  storage.loaded[id] = { unit = biter, payloads = { "tesla" }, test = true }
  local function others()
    local count = 0
    for _, e in pairs(surface().find_entities_filtered({ position = spot, radius = 10 })) do
      if e ~= biter then
        count = count + 1
      end
    end
    return count
  end
  local before = others()
  Damage.live(storage.loaded[id], Names.TAMED)
  local after = others()
  storage.loaded[id] = nil
  Helpers.destroy_all({ biter })
  assert(before == after, "the live effect made " .. (after - before) .. " entities")
end)
