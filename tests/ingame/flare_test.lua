local Balance = require("core.balance")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")

local surface = function()
  return game.surfaces[1]
end

-- A larva flare stick on the ground at position, as a script makes one:
-- create_entity for a flare needs height, speeds and movement.
local function stick(position)
  return surface().create_entity({
    name = Names.FLARE,
    position = position,
    force = "player",
    movement = { 0, 0 },
    height = 0,
    vertical_speed = 0,
    frame_speed = 1,
  })
end

-- The entities named name, or every stick, dot and ember, within half a
-- tile.
local function near(position, name)
  return surface().find_entities_filtered({
    name = name or { Names.FLARE, Names.FLARE_DOT, Names.FLARE_EMBER },
    position = position,
    radius = 0.5,
  })
end

local function count(name, position)
  return #near(position, name)
end

test("a larva flare stick makes one laser dot and one ember where it is", function()
  local position = { 2000, 2000 }
  Helpers.arena(surface(), position)
  local s = stick(position)
  for _, name in ipairs({ Names.FLARE_DOT, Names.FLARE_EMBER }) do
    assert(count(name, position) == 1, "no " .. name)
    local e = near(position, name)[1]
    assert(
      e.position.x == s.position.x and e.position.y == s.position.y,
      name .. " is beside the stick"
    )
  end
  Helpers.destroy_all(near(position))
end)

-- A script cannot see trivial smoke, so this test counts the ember's
-- script trigger, which fires with each puff. It wraps the mod's handler
-- and restores it at the end.
test("the ember of a stick on the ground puffs once a second", function()
  local position = { 2000, 2020 }
  Helpers.arena(surface(), position)
  local event = defines.events.on_script_trigger_effect
  local handler = assert(script.get_event_handler(event), "control.lua handles no triggers")
  local puffs = 0
  script.on_event(event, function(e)
    -- Only this test's ember counts, not one that another test left.
    local at = e.source_position or e.target_position
    if
      e.effect_id == Names.FLARE_EMBER
      and at
      and math.abs(at.x - position[1]) < 0.5
      and math.abs(at.y - position[2]) < 0.5
    then
      puffs = puffs + 1
    end
    handler(e)
  end)
  stick(position)
  after_ticks(5 * Balance.flare.puff_ticks - 10, function()
    script.on_event(event, handler)
    -- A landing rocket puts out only an ember that stays on its spot.
    local embers = surface().find_entities_filtered({
      name = Names.FLARE_EMBER,
      position = position,
      radius = Balance.flare.put_out_radius,
    })
    Helpers.destroy_all(near(position))
    assert(#embers == 1, "the ember drifted off the stick")
    assert(puffs >= 4, "the ember puffed " .. puffs .. " times in five seconds")
  end)
end)

test("a larva rocket that lands on a flare puts out the stick, the dot and the ember", function()
  local from, to = { 2000, 2040 }, { 2020, 2040 }
  Helpers.arena(surface(), to)
  stick(to)
  surface().create_entity({
    name = "ao-larva-projectile-biter-explosive",
    position = from,
    target = to,
    force = "player",
    speed = 1,
  })
  after_ticks(120, function()
    assert(count(Names.FLARE, to) == 0, "the stick still burns")
    assert(count(Names.FLARE_DOT, to) == 0, "the dot still shines")
    assert(count(Names.FLARE_EMBER, to) == 0, "the ember still puffs")
    for _, unit in ipairs(Helpers.find_units(surface(), to, { force = Names.TAMED })) do
      unit.destroy()
    end
  end)
end)

test("a flare that no launcher shoots goes out with its dot and ember", function()
  local position = { 2000, 2080 }
  Helpers.arena(surface(), position)
  stick(position)
  -- The flare lives as long as the default test timeout, so this test
  -- sets a longer one and ends itself with done().
  async(Balance.flare.life_time + 60)
  after_ticks(Balance.flare.life_time - 60, function()
    assert(count(Names.FLARE, position) == 1, "the stick went out early")
    assert(count(Names.FLARE_DOT, position) == 1, "the dot went out early")
    assert(count(Names.FLARE_EMBER, position) == 1, "the ember went out early")
  end)
  after_ticks(Balance.flare.life_time + 10, function()
    assert(count(Names.FLARE, position) == 0, "the stick still burns")
    assert(count(Names.FLARE_DOT, position) == 0, "the dot outlives the stick")
    assert(count(Names.FLARE_EMBER, position) == 0, "the ember outlives the stick")
    done()
  end)
end)

test("vanilla artillery fires at neither the stick nor the dot", function()
  local position = { 2000, 2120 }
  Helpers.arena(surface(), position, 96)
  local vanilla = Helpers.launcher(
    surface(),
    position,
    "artillery-turret",
    { name = "artillery-shell", count = 1 }
  )
  local target = { position[1] + 40, position[2] }
  stick(target)
  after_ticks(10 * 60, function()
    local fired = Helpers.ammo(vanilla) == 0
    vanilla.destroy()
    Helpers.destroy_all(near(target))
    assert(not fired, "vanilla artillery fired at a larva flare")
  end)
end)
