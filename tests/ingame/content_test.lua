local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")

local Launcher = require("core.launcher")
local Names = require("core.names")
local Sounds = require("core.prototypes.sounds")
local Species = require("core.species")

test("the items, pod, recipes and research exist", function()
  local items = { Names.MONSTER_CHOW, Names.SPITTER_CHOW, Names.POD }
  local recipes = { Names.MONSTER_CHOW, Names.SPITTER_CHOW, Names.POD }
  for _, species in ipairs(Species.ALL) do
    items[#items + 1] = species.egg
    recipes[#recipes + 1] = "ao-breed-" .. species.name
  end
  for _, name in ipairs(items) do
    assert(prototypes.item[name], name)
  end
  for _, name in ipairs(recipes) do
    assert(prototypes.recipe[name], name)
  end
  assert(prototypes.entity[Names.POD], Names.POD)
  assert(prototypes.technology[Names.TECH], Names.TECH)
end)

test("the loaded larvae exist, one for each species and loadout", function()
  local names = Helpers.loaded_names()
  for _, species in ipairs(Species.ALL) do
    local payloads =
      { "explosive", "grenade", "cluster", "atomic", "acid", "poison", "slowdown", "flame" }
    for _, payload in ipairs(payloads) do
      local name = "ao-" .. species.name .. "-larva-" .. payload
      assert(prototypes.item[name], name)
    end
    local pair = "ao-" .. species.name .. "-larva-acid-flame"
    assert(prototypes.item[pair], pair)
    local atomic_pair = "ao-" .. species.name .. "-larva-atomic-acid"
    assert(prototypes.item[atomic_pair], atomic_pair)
    -- Tesla ammo comes with Space Age. Without it, the tesla larvae are left out.
    local tesla = "ao-" .. species.name .. "-larva-tesla"
    if script.active_mods["space-age"] then
      assert(prototypes.item[tesla], tesla)
    else
      assert(prototypes.item[tesla] == nil, tesla .. " exists without Space Age")
    end
  end
  assert(prototypes.item["ao-biter-larva-explosive-acid"], "ao-biter-larva-explosive-acid")
  if script.active_mods["space-age"] then
    assert(prototypes.item["ao-biter-larva-flame-tesla"], "ao-biter-larva-flame-tesla")
  end
  local expected = script.active_mods["space-age"] and 78 or 60
  assert(#names == expected, #names .. " loaded names, expected " .. expected)
end)

test("an atomic larva has a warded version", function()
  assert(prototypes.item["ao-warded-biter-larva-atomic"], "no warded atomic larva")
end)

test("the fallout damage type and the atomic sticker exist", function()
  assert(prototypes.damage[Names.FALLOUT], "no fallout damage type")
  local sticker = prototypes.entity[Names.ATOMIC_STICKER]
  assert(sticker and sticker.type == "sticker", "no atomic sticker")
end)

test("Nuclear payload needs the packs of the Atomic bomb research", function()
  local function packs(name)
    local set = {}
    for _, ingredient in ipairs(prototypes.technology[name].research_unit_ingredients) do
      set[ingredient.name] = true
    end
    return set
  end
  local mine, vanilla = packs(Names.NUCLEAR_TECH), packs("atomic-bomb")
  for name in pairs(vanilla) do
    assert(mine[name], "Nuclear payload lacks " .. name)
  end
  for name in pairs(mine) do
    assert(vanilla[name], "Nuclear payload adds " .. name)
  end
end)

test("no larva with two payloads has a warded version", function()
  assert(
    prototypes.item["ao-warded-biter-larva-explosive-acid"] == nil,
    "a warded larva with two payloads exists"
  )
end)

test("a breeding pod makes 2 eggs from 1 egg and 5 chow", function()
  Helpers.arena(game.surfaces[1], { 400, 400 })
  local pod = Helpers.powered_pod(game.surfaces[1], { 400, 400 })
  pod.set_recipe("ao-breed-biter")
  pod.insert({ name = "ao-biter-egg", count = 1 })
  pod.insert({ name = "ao-monster-chow", count = 5 })
  after_ticks(1000, function()
    assert(
      pod.get_output_inventory().get_item_count("ao-biter-egg") == 2,
      "the pod did not make 2 eggs"
    )
  end)
end)

tags("space-age")
test("the adopt recipe turns a biter-egg into a mod egg", function()
  Helpers.arena(game.surfaces[1], { 420, 400 })
  local pod = Helpers.powered_pod(game.surfaces[1], { 420, 400 })
  pod.set_recipe("ao-adopt-biter-egg")
  pod.insert({ name = "biter-egg", count = 1 })
  pod.insert({ name = "ao-monster-chow", count = 1 })
  after_ticks(400, function()
    assert(
      pod.get_output_inventory().get_item_count("ao-biter-egg") == 1,
      "the pod did not adopt the egg"
    )
  end)
end)

test("an incubator makes 1 larva from 10 eggs", function()
  Helpers.arena(game.surfaces[1], { 440, 400 })
  local incubator = Helpers.powered_machine(game.surfaces[1], { 440, 400 }, Names.INCUBATOR)
  incubator.set_recipe("ao-incubate-biter")
  incubator.insert({ name = "ao-biter-egg", count = 10 })
  after_ticks(900, function()
    assert(
      incubator.get_output_inventory().get_item_count("ao-biter-larva") == 1,
      "the incubator did not make a larva"
    )
  end)
end)

test("a loading chamber loads a larva with an explosive rocket", function()
  Helpers.arena(game.surfaces[1], { 460, 400 })
  local chamber = Helpers.powered_machine(game.surfaces[1], { 460, 400 }, Names.CHAMBER)
  Helpers.research(true, Names.ORDNANCE_TECH)
  chamber.set_recipe("ao-load-biter-explosive")
  chamber.insert({ name = "ao-biter-larva", count = 1 })
  chamber.insert({ name = "explosive-rocket", count = 1 })
  chamber.insert({ name = Names.CASING, count = 1 })
  after_ticks(600, function()
    assert(
      chamber.get_output_inventory().get_item_count("ao-biter-larva-explosive") == 1,
      "the chamber did not load the larva"
    )
  end)
end)

test("the machines have their new footprints", function()
  assert(prototypes.entity[Names.POD].tile_width == 5, "the pod is not 5 tiles wide")
  assert(prototypes.entity[Names.POD].tile_height == 5, "the pod is not 5 tiles high")
  for _, name in ipairs({ Names.INCUBATOR, Names.CHAMBER }) do
    assert(prototypes.entity[name].tile_width == 4, name .. " is not 4 tiles wide")
    assert(prototypes.entity[name].tile_height == 4, name .. " is not 4 tiles high")
  end
  for _, name in ipairs({ Names.POD, Names.INCUBATOR, Names.CHAMBER }) do
    assert(prototypes.entity[name .. "-remnants"], name .. " has no remnants")
    assert(prototypes.entity[name].corpses[name .. "-remnants"], name .. " leaves other remnants")
  end
end)

test("the landing explosion and the vanilla one it copies exist", function()
  local landing = prototypes.entity[Names.LANDING]
  assert(landing and landing.type == "explosion", "no landing explosion")
  -- The vanilla explosion exists, so data-final-fixes.lua can copy it.
  -- The game shows no field that tells the copy from the fallback, so
  -- the maintainer checks the picture in the game.
  assert(prototypes.entity["grenade-explosion"], "no vanilla grenade explosion")
end)

test("no turret may fire at the larva flare's laser dot", function()
  local dot = prototypes.entity[Names.FLARE_DOT]
  assert(dot and dot.shot_category, "no laser dot, or a dot with no category")
  assert(
    dot.shot_category.name == Names.NO_SHOT,
    "the dot has the category " .. dot.shot_category.name
  )
  assert(
    prototypes.entity[Names.FLARE].shot_category.name == Names.AMMO,
    "the stick lost its category"
  )
end)

test("every script sound loads", function()
  local sounds = Sounds.prototypes()
  assert(#sounds >= 6, "too few script sounds")
  for _, sound in ipairs(sounds) do
    assert(helpers.is_valid_sound_path(sound.name), sound.name .. " is no sound")
  end
end)

test("the mod's buildings stay off Aquilo and space platforms", function()
  local space_travel = script.feature_flags["space_travel"]
  -- Space Age turns space travel on, so the flag must follow the mode.
  assert(
    space_travel == (script.active_mods["space-age"] ~= nil),
    "space travel does not follow Space Age"
  )
  local names = { Names.POD, Names.INCUBATOR, Names.CHAMBER }
  for _, level in ipairs(Launcher.levels()) do
    names[#names + 1] = Launcher.name(level)
  end
  for _, name in ipairs(names) do
    assert(prototypes.entity[name], name .. " is missing")
    local min
    for _, c in pairs(prototypes.entity[name].surface_conditions or {}) do
      if c.property == "pressure" then
        min = c.min
      end
    end
    if space_travel then
      assert(min == 400, name .. " lacks the pressure rule")
    else
      assert(min == nil, name .. " has a pressure rule without space travel")
    end
  end
  if game.planets["aquilo"] then
    local pressure = game.planets["aquilo"].prototype.surface_properties["pressure"]
    assert(pressure < 400, "Aquilo has pressure " .. pressure)
  end
end)

test("the loaded larvae sit in the mod's own tab", function()
  local item = prototypes.item["ao-biter-larva-acid"]
  assert(item.group.name == Names.LOADED_GROUP, "group " .. item.group.name)
  assert(item.subgroup.name == "ao-loaded-biter", "subgroup " .. item.subgroup.name)
  local warded = prototypes.item["ao-warded-biter-larva-acid"]
  assert(warded.subgroup.name == "ao-warded-loaded-biter", "warded " .. warded.subgroup.name)
end)

test("a warded loaded larva shows the page of its larva", function()
  local alternative = prototypes.item["ao-warded-biter-larva-acid"].factoriopedia_alternative
  assert(alternative and alternative.name == "ao-biter-larva-acid", "alternative")
end)
