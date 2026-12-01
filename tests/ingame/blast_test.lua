-- The grenade and cluster payloads: the detonation queue runs their
-- death, and the recipes follow the research. Each test has a spot of its
-- own on the row y = 7000, at least 100 tiles from the next. A spot is
-- at the middle of a tile, because a chest stands there and a hit counts
-- its distance from the middle of the chest.
local Balance = require("core.balance")
local Damage = require("shell.damage")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")
local Setup = require("shell.setup")

local surface = function()
  return game.surfaces[1]
end

local function chest_at(spot, dx, dy)
  return Helpers.chest(surface(), { spot[1] + dx, spot[2] + (dy or 0) })
end

local function at(spot)
  return { x = spot[1], y = spot[2] }
end

local function distance(a, b)
  local dx, dy = a.x - b.x, a.y - b.y
  return math.sqrt(dx * dx + dy * dy)
end

-- The detonations in the queue within 5 tiles of a spot. The ring of a
-- cluster is 4 tiles wide, and no other test is near.
local function waiting_at(spot, payload)
  local count = 0
  for _, d in pairs(storage.detonations) do
    if d.payload == payload and distance(d.position, at(spot)) <= 5 then
      count = count + 1
    end
  end
  return count
end

local function lost(chest)
  return not chest.valid or chest.health < chest.max_health
end

-- A new force with the technologies of a list researched. A merge takes
-- effect some ticks later, so each test names its own force.
local function new_force(name, techs)
  local force = game.forces[name] or game.create_force(name)
  for _, tech in ipairs(techs) do
    force.technologies[tech].researched = true
  end
  return force
end

local function enabled(force, name)
  return force.recipes[name].enabled
end

test("a grenade death deals 60 in 6.5 tiles", function()
  local spot = { 4000.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local near = chest_at(spot, 6)
  local far = chest_at(spot, -7)
  local control = chest_at(spot, 50)
  control.damage(60, "enemy", "explosion")
  Damage.queue(surface(), at(spot), { "grenade" }, Names.TAMED)
  Damage.run_detonations()
  local near_health, far_health = near.health, far.health
  local far_max, control_health = far.max_health, control.health
  Helpers.destroy_all({ near, far, control })
  assert(near_health == control_health, "the near chest has " .. near_health)
  assert(far_health == far_max, "the far chest has " .. far_health)
end)

test("a grenade death shows its look-alike", function()
  local spot = { 4100.5, 7000.5 }
  Helpers.arena(surface(), spot)
  Damage.queue(surface(), at(spot), { "grenade" }, Names.TAMED)
  Damage.run_detonations()
  local found = surface().count_entities_filtered({
    name = Names.GRENADE_BLAST,
    position = spot,
    radius = 3,
  })
  Helpers.destroy_all(surface().find_entities_filtered({
    name = Names.GRENADE_BLAST,
    position = spot,
    radius = 3,
  }))
  assert(found == 1, found .. " look-alikes")
end)

test("a cluster death goes through the queue", function()
  local spot = { 4200.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local chest = chest_at(spot, 3)
  Damage.queue(surface(), at(spot), { "cluster" }, Names.TAMED)
  Damage.run_detonations()
  local waiting = waiting_at(spot, "cluster_blast")
  local whole = not lost(chest)
  for _ = 1, math.ceil(7 / Balance.payload_damage.detonation_batch) do
    Damage.run_detonations()
  end
  local left = waiting_at(spot, "cluster_blast")
  local hurt = lost(chest)
  Helpers.destroy_all({ chest })
  assert(waiting == 7, waiting .. " detonations wait")
  assert(whole, "the chest lost health before the blasts ran")
  assert(left == 0, left .. " detonations still wait")
  assert(hurt, "the chest lost no health")
end)

test("a cluster death reaches past the ring", function()
  local spot = { 4300.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local near = chest_at(spot, 9)
  local far = chest_at(spot, -12)
  Damage.queue(surface(), at(spot), { "cluster" }, Names.TAMED)
  after_ticks(4, function()
    local near_hurt, far_hurt = lost(near), lost(far)
    Helpers.destroy_all({ near, far })
    assert(near_hurt, "the chest at 9 tiles lost no health")
    assert(not far_hurt, "the chest at 12 tiles lost health")
  end)
end)

test("a cluster's blasts do nothing without their force", function()
  local spot = { 4400.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local gone = new_force("ao-blast-gone", {})
  local chest = chest_at(spot, 1)
  Damage.queue(surface(), at(spot), { "cluster" }, gone.name)
  Damage.run_detonations()
  game.merge_forces(gone, "player")
  after_ticks(4, function()
    local exists = game.forces["ao-blast-gone"] ~= nil
    local waiting = waiting_at(spot, "cluster_blast")
    local hurt = lost(chest)
    Helpers.destroy_all({ chest })
    assert(not exists, "the force still exists")
    assert(waiting == 0, waiting .. " detonations still wait")
    assert(not hurt, "the chest took damage from a gone force")
  end)
end)

-- Runs body while Damage.entity_exists denies one name. The key is a
-- variable, as in damage_test.lua, so the language server does not read
-- the wrapper as a second definition.
local function without_prototype(name, body)
  local key = "entity_exists"
  local original = Damage[key]
  Damage[key] = function(asked)
    return asked ~= name and original(asked)
  end
  local ok, err = pcall(body)
  Damage[key] = original
  assert(ok, err)
end

test("a grenade death deals its damage without the look-alike", function()
  local spot = { 4500.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local chest = chest_at(spot, 3)
  without_prototype(Names.GRENADE_BLAST, function()
    Damage.queue(surface(), at(spot), { "grenade" }, Names.TAMED)
    Damage.run_detonations()
  end)
  local hurt = lost(chest)
  local found = surface().count_entities_filtered({
    name = Names.GRENADE_BLAST,
    position = spot,
    radius = 6,
  })
  Helpers.destroy_all({ chest })
  assert(hurt, "the chest lost no health")
  assert(found == 0, found .. " look-alikes")
end)

local GRENADE_RECIPES = {
  "ao-load-biter-grenade",
  "ao-load-biter-cluster",
  "ao-load-spitter-grenade",
  "ao-load-spitter-cluster",
}

test("More payloads gives the four recipes, and Ordnance loading does not", function()
  local force = new_force("ao-blast-recipes", { Names.ORDNANCE_TECH })
  local before = {}
  for _, name in ipairs(GRENADE_RECIPES) do
    before[#before + 1] = enabled(force, name)
  end
  local explosive = enabled(force, "ao-load-biter-explosive")
  force.technologies[Names.MORE_TECH].researched = true
  local after = {}
  for _, name in ipairs(GRENADE_RECIPES) do
    after[#after + 1] = enabled(force, name)
  end
  game.merge_forces(force, "player")
  assert(explosive, "Ordnance loading left explosive loading locked")
  for i, name in ipairs(GRENADE_RECIPES) do
    assert(not before[i], name .. " is enabled before More payloads")
    assert(after[i], name .. " is locked after More payloads")
  end
end)

test("a loaded monster from version 1 keeps its payload", function()
  local spot = { 4700.5, 7000.5 }
  Helpers.arena(surface(), spot)
  local force = new_force("ao-blast-v1", { Names.ORDNANCE_TECH })
  local biter = surface().create_entity({
    name = "medium-biter",
    position = spot,
    force = Names.TAMED,
  })
  biter.disabled_by_script = true
  local id = biter.unit_number
  storage.loaded[id] = { unit = biter, payloads = { "explosive" }, test = true }
  local ok, err = pcall(Setup.on_configuration_changed)
  local entry = storage.loaded[id]
  local payload = entry and entry.payloads[1]
  local count = #(entry and entry.payloads or {})
  storage.loaded[id] = nil
  biter.destroy()
  local open = {}
  for name, recipe in pairs(force.recipes) do
    if recipe.enabled and name:find("^ao%-load%-") then
      open[#open + 1] = name
    end
  end
  table.sort(open)
  game.merge_forces(force, "player")
  assert(ok, err)
  assert(payload == "explosive" and count == 1, "the entry changed")
  local expected = {}
  for _, species in ipairs({ "biter", "spitter" }) do
    for _, kind in ipairs({ "explosive", "acid", "poison" }) do
      expected[#expected + 1] = "ao-load-" .. species .. "-" .. kind
    end
  end
  table.sort(expected)
  assert(
    table.concat(open, ",") == table.concat(expected, ","),
    "enabled loading recipes: " .. table.concat(open, ",")
  )
end)
