-- Builds every prototype of slice 2 as plain tables. data.lua passes the
-- result to data:extend. This module reads no game globals: only its
-- parameters and other core modules.
local Balance = require("core.balance")
local Common = require("core.prototypes.common")
local Graphics = require("core.prototypes.graphics")
local Labels = require("core.prototypes.labels")
local Names = require("core.names")
local Payloads = require("core.payloads")
local Species = require("core.species")

local Ordnance = {}

-- The vanilla technologies that More payloads needs, when they exist.
-- data.lua looks them up and passes the existing ones to
-- Ordnance.prototypes.
Ordnance.VANILLA_TECHS = { "military-4", "flamethrower" }

-- The vanilla research that Nuclear payload needs, when it exists. It is
-- not in VANILLA_TECHS: More payloads must not need it.
Ordnance.ATOMIC_TECH = "atomic-bomb"

-- The fields of the vanilla artillery projectile that a larva rocket
-- copies: how it looks in flight and on the map.
local PROJECTILE_LOOKS =
  { "picture", "shadow", "chart_picture", "map_color", "height_from_ground", "rotatable" }

-- The science packs of the late loading research: More payloads and
-- Expand Orifices I.
local LATE_PACKS = {
  "automation-science-pack",
  "logistic-science-pack",
  "military-science-pack",
  "chemical-science-pack",
  "utility-science-pack",
}

-- An item that spoils into one script effect per item, with the sounds
-- of group. numbers has stack and spoil_ticks.
local function spoiling(name, icons, numbers, effect_id, group)
  local p = Common.item(name, icons, "intermediate-product", numbers.stack)
  p.spoil_ticks = numbers.spoil_ticks
  p.spoil_to_trigger_result = Common.spoil_trigger(effect_id, 1)
  return Graphics.with_sounds(p, group)
end

-- A recipe with one fresh result that the recycler must not undo.
local function fresh_recipe(name, category, time, ingredients, result)
  return Common.no_recycling(
    Common.recipe(
      name,
      { category },
      time,
      ingredients,
      { { type = "item", name = result, amount = 1, reset_freshness_on_craft = true } }
    )
  )
end

-- The tab of the loaded larvae: the group, and one row for each species.
local function tab()
  local out = {
    {
      type = "item-group",
      name = Names.LOADED_GROUP,
      order = "z[ao]",
      icons = Graphics.loaded_larva(Species.ALL[1], Payloads.icons({ "explosive" })),
    },
  }
  for i, species in ipairs(Species.ALL) do
    out[#out + 1] = {
      type = "item-subgroup",
      name = Common.row_name("ao-", species.name),
      group = Names.LOADED_GROUP,
      order = Common.row_order(i, 0),
    }
  end
  return out
end

-- A larva rocket: the loaded larva as ammo for the larva launcher. It
-- still spoils into its loaded monster. order is its place in the row of
-- its species.
local function rocket(species, loadout, order)
  local p = spoiling(
    Payloads.loaded_name(species, loadout),
    Graphics.loaded_larva(species, Payloads.icons(loadout)),
    Balance.loaded,
    Payloads.effect_id(species, loadout),
    "loaded-larva"
  )
  p.type = "ammo"
  p.subgroup = Common.row_name("ao-", species.name)
  p.order = order
  p.localised_name = Labels.loadout("loaded", species.name, loadout, true)
  -- A larva with several payloads shows the page of the larva with only
  -- its first payload.
  if #loadout > 1 then
    p.factoriopedia_alternative = Payloads.loaded_name(species, { loadout[1] })
  end
  p.ammo_category = Names.AMMO
  p.ammo_type = {
    target_type = "position",
    action = {
      type = "direct",
      action_delivery = {
        type = "artillery",
        projectile = Payloads.projectile_name(species, loadout),
        starting_speed = 1,
        direction_deviation = 0,
        range_deviation = 0,
      },
    },
  }
  return p
end

-- The projectile of a larva rocket. Where it lands, it creates the
-- explosion Names.LANDING and runs the script effect Payloads.land_id.
-- The script deals the blast damage, because an area trigger with force
-- "enemy" also hurts the tamed force (probe, fact 6).
local function projectile(species, loadout, looks)
  local p = Common.pick(looks, PROJECTILE_LOOKS)
  p.type = "artillery-projectile"
  p.hidden = true
  p.name = Payloads.projectile_name(species, loadout)
  p.localised_name = Labels.projectile()
  p.reveal_map = false
  p.map_color = p.map_color or { r = 1, g = 0.5, b = 0 }
  p.action = {
    type = "direct",
    action_delivery = {
      type = "instant",
      target_effects = {
        { type = "create-entity", entity_name = Names.LANDING },
        { type = "script", effect_id = Payloads.land_id(species, loadout) },
      },
    },
  }
  return p
end

-- The shared casing that every larva rocket uses up, and its recipe.
local function casing()
  local c = Balance.casing
  local item = Common.item(
    Names.CASING,
    Common.icon(Graphics.icon_path("larva-rocket-base.png")),
    "intermediate-product",
    c.stack
  )
  local recipe = Common.recipe(Names.CASING, { "crafting" }, c.time, {
    { type = "item", name = "steel-plate", amount = c.steel },
    { type = "item", name = "explosives", amount = c.explosives },
    { type = "item", name = "electronic-circuit", amount = c.circuit },
  }, { { type = "item", name = Names.CASING, amount = 1 } })
  return item, recipe
end

local function ordnance_loading(recipes)
  return Common.technology({
    name = Names.ORDNANCE_TECH,
    icons = Graphics.tech_icon("ordnance-loading.png"),
    prerequisites = { Names.TECH, "explosive-rocketry" },
    count = Balance.ordnance_research.count,
    time = Balance.ordnance_research.time,
    packs = {
      "automation-science-pack",
      "logistic-science-pack",
      "military-science-pack",
      "chemical-science-pack",
    },
    unlocks = Common.names(recipes),
  })
end

-- A loading research with the art of Ordnance loading and a mark of its
-- own. It has the count and time of research, and packs, or LATE_PACKS
-- when packs is nil. It unlocks recipes. It returns nil for an empty
-- recipe list.
local function loading_tech(name, research, recipes, prerequisites, mark, packs)
  if #recipes == 0 then
    return nil
  end
  return Common.technology({
    name = name,
    icons = Graphics.tech_icon("ordnance-loading.png", mark),
    prerequisites = prerequisites,
    count = research.count,
    time = research.time,
    packs = packs or LATE_PACKS,
    unlocks = Common.names(recipes),
  })
end

-- The mark of a research that stands for a payload: the vanilla icon of
-- the payload's item.
local function payload_mark(payload)
  return Graphics.item_mark(Payloads.icons({ payload })[1])
end

-- More payloads unlocks the grenade and cluster recipes. It needs
-- Ordnance loading, and each vanilla technology of Ordnance.VANILLA_TECHS
-- that technologies holds.
local function more_payloads(recipes, technologies)
  local prerequisites = { Names.ORDNANCE_TECH }
  for _, name in ipairs(Ordnance.VANILLA_TECHS) do
    if technologies[name] then
      prerequisites[#prerequisites + 1] = name
    end
  end
  return loading_tech(
    Names.MORE_TECH,
    Balance.more_payloads_research,
    recipes,
    prerequisites,
    payload_mark("grenade")
  )
end

-- Expand Orifices I unlocks the recipes of two payloads. It needs More
-- payloads when has_more is true, or Ordnance loading when it is not.
local function expand_orifices(recipes, has_more)
  local parent = has_more and Names.MORE_TECH or Names.ORDNANCE_TECH
  return loading_tech(
    Names.ORIFICES_TECH,
    Balance.orifices_research,
    recipes,
    { parent },
    Graphics.capacity_mark()
  )
end

-- The names of the science packs of a research, in the order of its
-- ingredients. An ingredient is a pair or a table with a name. Returns
-- nil when the research, its unit or its ingredients are missing, or
-- when the list names no pack.
function Ordnance.pack_names(research)
  local unit = type(research) == "table" and research.unit or nil
  local ingredients = type(unit) == "table" and unit.ingredients or nil
  if type(ingredients) ~= "table" then
    return nil
  end
  local packs = {}
  for _, ingredient in ipairs(ingredients) do
    local name = type(ingredient) == "table" and (ingredient.name or ingredient[1]) or nil
    if type(name) == "string" then
      packs[#packs + 1] = name
    end
  end
  return #packs > 0 and packs or nil
end

-- Nuclear payload unlocks the recipes of a loadout with an atomic bomb.
-- It needs the loading research in parent. The argument atomic_research
-- is the vanilla Atomic bomb research, or nil. Nuclear payload then
-- needs it too and takes its packs. Without packs from it, Nuclear
-- payload takes LATE_PACKS.
local function nuclear_payload(recipes, parent, atomic_research)
  local prerequisites = { parent }
  if atomic_research ~= nil then
    prerequisites[2] = Ordnance.ATOMIC_TECH
  end
  return loading_tech(
    Names.NUCLEAR_TECH,
    Balance.nuclear_research,
    recipes,
    prerequisites,
    payload_mark("atomic"),
    Ordnance.pack_names(atomic_research)
  )
end

-- The new ingredient list of the Nuclear payload technology tech, with
-- one of each pack of the Atomic bomb research as it stands. Returns nil
-- when tech or its unit is missing, or when the research lists no pack.
-- data-final-fixes.lua assigns the list.
function Ordnance.nuclear_ingredients(tech, atomic_research)
  local packs = Ordnance.pack_names(atomic_research)
  if not (packs and type(tech) == "table" and type(tech.unit) == "table") then
    return nil
  end
  local ingredients = {}
  for i, pack in ipairs(packs) do
    ingredients[i] = { pack, 1 }
  end
  return ingredients
end

-- Larvae, the incubator, its remnants and their recipes. Returns the
-- prototypes and the recipes.
local function incubation(space_travel)
  local out = { { type = "recipe-category", name = Names.INCUBATION } }
  local recipes = {}
  for _, species in ipairs(Species.ALL) do
    local icons = Common.icon(Graphics.icon_path("larva-" .. species.name .. ".png"))
    out[#out + 1] = spoiling(species.larva, icons, Balance.larva, species.effect_id, "larva")
    recipes[#recipes + 1] = fresh_recipe(
      "ao-incubate-" .. species.name,
      Names.INCUBATION,
      Balance.incubate.time,
      { { type = "item", name = species.egg, amount = Balance.incubate.eggs } },
      species.larva
    )
  end
  local r = Balance.incubator.recipe
  local remnants = Graphics.remnants("incubator")
  local item, recipe, machine = Common.machine_kit({
    name = Names.INCUBATOR,
    icon = Graphics.icon_path("incubator.png"),
    size = Graphics.SIZE.incubator,
    space_travel = space_travel,
    corpse = remnants.name,
    categories = { Names.INCUBATION },
    graphics = {
      graphics_set = Graphics.machine("incubator", Graphics.SIZE.incubator),
      working_sound = Graphics.machine_sound("incubator"),
    },
    numbers = Balance.incubator,
    ingredients = {
      { type = "item", name = "steel-plate", amount = r.steel },
      { type = "item", name = "electronic-circuit", amount = r.circuit },
      { type = "item", name = "pipe", amount = r.pipe },
    },
  })
  recipes[#recipes + 1] = recipe
  out[#out + 1] = item
  out[#out + 1] = machine
  out[#out + 1] = remnants
  return out, recipes
end

-- Larva rockets, their projectiles, the casing, the chamber with its
-- remnants, their recipes and their technologies. A loadout with a
-- payload in left_out gets nothing. Returns the prototypes and the
-- recipes. It also returns a record { name, species, loadout } of each
-- loaded larva in build order. atomic_research is the vanilla Atomic
-- bomb research, or nil.
local function loading(projectile_looks, space_travel, left_out, technologies, atomic_research)
  local out = {
    { type = "recipe-category", name = Names.LOADING },
    { type = "ammo-category", name = Names.AMMO },
  }
  local casing_item, casing_recipe = casing()
  out[#out + 1] = casing_item
  Common.append(out, tab())
  local recipes, loaded = { casing_recipe }, {}
  local by_tech = {
    [Names.ORDNANCE_TECH] = { casing_recipe },
    [Names.MORE_TECH] = {},
    [Names.ORIFICES_TECH] = {},
    [Names.NUCLEAR_TECH] = {},
  }
  for _, species in ipairs(Species.ALL) do
    -- The place of a loadout in the list of its species orders the row.
    -- Every list starts with each loadout of one payload, so a larva with
    -- one payload has the same place with one slot or two. A left-out
    -- payload leaves a gap that moves no other place.
    for n, loadout in ipairs(Payloads.loadouts(species.slots)) do
      if Payloads.present(loadout, left_out) then
        local order = string.format("%03d", n)
        out[#out + 1] = rocket(species, loadout, order)
        out[#out + 1] = projectile(species, loadout, projectile_looks)
        local ingredients = { { type = "item", name = species.larva, amount = 1 } }
        for _, item in ipairs(Payloads.items(loadout)) do
          ingredients[#ingredients + 1] = { type = "item", name = item, amount = 1 }
        end
        ingredients[#ingredients + 1] = { type = "item", name = Names.CASING, amount = 1 }
        local recipe = fresh_recipe(
          Payloads.load_recipe(species, loadout),
          Names.LOADING,
          Balance.load.time * #loadout,
          ingredients,
          Payloads.loaded_name(species, loadout)
        )
        -- A player loads a larva in the chamber, so no crafting screen
        -- lists the recipe.
        recipe.hide_from_player_crafting = true
        recipe.order = order
        recipe.localised_name = Labels.loadout("load", species.name, loadout, false)
        recipes[#recipes + 1] = recipe
        -- Each loadout here comes from `Payloads.loadouts`, so its research
        -- always exists.
        local group = by_tech[Payloads.tech(loadout)]
        group[#group + 1] = recipe
        loaded[#loaded + 1] = {
          name = Payloads.loaded_name(species, loadout),
          species = species.name,
          loadout = loadout,
        }
      end
    end
  end
  local r = Balance.chamber.recipe
  local remnants = Graphics.remnants("loading-chamber")
  local item, recipe, machine = Common.machine_kit({
    name = Names.CHAMBER,
    icon = Graphics.icon_path("loading-chamber.png"),
    size = Graphics.SIZE["loading-chamber"],
    space_travel = space_travel,
    corpse = remnants.name,
    categories = { Names.LOADING },
    graphics = {
      graphics_set = Graphics.machine("loading-chamber", Graphics.SIZE["loading-chamber"]),
      working_sound = Graphics.machine_sound("loading-chamber"),
    },
    numbers = Balance.chamber,
    ingredients = {
      { type = "item", name = "steel-plate", amount = r.steel },
      { type = "item", name = "advanced-circuit", amount = r.advanced },
      { type = "item", name = "iron-gear-wheel", amount = r.gear },
    },
  })
  recipes[#recipes + 1] = recipe
  local ordnance_recipes = by_tech[Names.ORDNANCE_TECH]
  ordnance_recipes[#ordnance_recipes + 1] = recipe
  out[#out + 1] = item
  out[#out + 1] = machine
  out[#out + 1] = remnants
  out[#out + 1] = ordnance_loading(ordnance_recipes)
  local more = more_payloads(by_tech[Names.MORE_TECH], technologies)
  out[#out + 1] = more
  local orifices = expand_orifices(by_tech[Names.ORIFICES_TECH], more ~= nil)
  out[#out + 1] = orifices
  local parent = orifices and Names.ORIFICES_TECH or more and Names.MORE_TECH or Names.ORDNANCE_TECH
  out[#out + 1] = nuclear_payload(by_tech[Names.NUCLEAR_TECH], parent, atomic_research)
  return out, recipes, loaded
end

-- A look-alike copies a vanilla effect. It shows the same picture and
-- deals no damage of its own: shell/damage.lua deals the damage. Each
-- returns nil when another mod removed the vanilla prototype.

-- A trigger field holds one table or a list of them. Returns a list.
local function as_list(x)
  if x == nil then
    return {}
  end
  if x.type then
    return { x }
  end
  return x
end

-- The effects of the cloud's created_effect that only show something.
local LOOKS = { ["create-smoke"] = true, ["play-sound"] = true }

-- The effects of a list that only show something, or nil when a smoke
-- names a missing entity.
local function looks(effects, entity_exists)
  local out = {}
  for _, e in ipairs(as_list(effects)) do
    if LOOKS[e.type] then
      if e.type == "create-smoke" and not entity_exists(e.entity_name) then
        return nil
      end
      out[#out + 1] = e
    end
  end
  return out
end

-- The instant deliveries of a trigger, with only the effects that show
-- something. Returns nil when a smoke names a missing entity.
local function deliveries(trigger, entity_exists)
  local out = {}
  for _, d in ipairs(as_list(trigger.action_delivery)) do
    if d.type == "instant" then
      local target = looks(d.target_effects, entity_exists)
      local source = looks(d.source_effects, entity_exists)
      if not (target and source) then
        return nil
      end
      if #target + #source > 0 then
        out[#out + 1] = {
          type = "instant",
          target_effects = target[1] and target or nil,
          source_effects = source[1] and source or nil,
        }
      end
    end
  end
  return out
end

-- The cloud's created_effect with only its smoke and sound, or nil when
-- nothing is left or a smoke names a missing entity. Another mod can
-- add a damage effect to the vanilla cloud, and the look-alike deals no
-- damage of its own.
local function cloud_looks(created_effect, entity_exists)
  local out = {}
  for _, trigger in ipairs(as_list(created_effect)) do
    local kept = deliveries(trigger, entity_exists)
    if not kept then
      return nil
    end
    if #kept > 0 then
      local t = Common.copy(trigger)
      t.action_delivery = kept
      out[#out + 1] = t
    end
  end
  return out[1] and out or nil
end

-- The two look-alikes made from the vanilla poison cloud. The cloud
-- keeps the vanilla smoke and sound for as long as its hazard lasts. The
-- puff shows the aura for one second: a few particles, no extra smokes
-- and no sound.
local CLOUD_SHAPE = {
  name = Names.CLOUD,
  duration = Balance.payload_damage.poison.ticks,
  keep_looks = true,
}
local PUFF_SHAPE = {
  name = Names.PUFF,
  duration = 60,
  fields = {
    particle_count = 8,
    particle_spread = { 3, 1.8 },
    fade_away_duration = 30,
    spread_duration = 20,
  },
}

-- A look-alike of the vanilla cloud in a shape. It deals no damage. With
-- keep_looks, its created_effect keeps only the vanilla smoke and sound.
-- Without it, it has no created_effect.
local function cloud(vanilla, entity_exists, shape)
  if not vanilla then
    return nil
  end
  local p = Common.copy(vanilla)
  p.name = shape.name
  p.hidden = true
  p.action = nil
  p.action_cooldown = 0
  p.duration = shape.duration
  p.created_effect = shape.keep_looks and cloud_looks(vanilla.created_effect, entity_exists) or nil
  for key, value in pairs(shape.fields or {}) do
    p[key] = Common.copy(value)
  end
  return p
end

-- An acid puddle that never spreads and never acts. It keeps the
-- vanilla damage type, and it is nil when another mod removed that
-- type. With a lifetime, it lasts exactly that long. Without one, it
-- keeps the vanilla lifetime.
local function puddle(vanilla, name, lifetime, damage_exists)
  local kind = vanilla and vanilla.damage_per_tick and vanilla.damage_per_tick.type
  if not (kind and damage_exists(kind)) then
    return nil
  end
  local p = Common.copy(vanilla)
  p.name = name
  p.hidden = true
  p.damage_per_tick = { amount = 0, type = kind }
  p.on_damage_tick_effect = nil
  p.created_effect = nil
  p.on_fuel_added_action = nil
  p.spawn_entity = nil
  p.emissions_per_second = nil
  p.maximum_spread_count = 0
  -- A fire lives its lifetime plus its burnt patch lifetime, 1800 ticks
  -- by default. The look-alike must end with its own lifetime.
  p.burnt_patch_lifetime = 0
  if lifetime then
    p.initial_lifetime = lifetime
    p.maximum_lifetime = lifetime
    p.lifetime_increase_by = 0
  end
  return p
end

-- An explosion look-alike: a copy of the vanilla explosion, with the
-- sound given. With a nil sound it keeps the sound of the copy. With
-- false it has no sound. The rocket explosion gets the rocket sounds,
-- and the grenade look-alike keeps the vanilla sound. It drops an
-- effect that another mod gave the vanilla explosion, which could hurt
-- the tamed force. When another mod removed the vanilla explosion, it
-- shows nothing and only plays the sound.
local function landing(name, explosion, sound)
  local p = Common.copy(explosion)
    or {
      type = "explosion",
      flags = { "not-on-map" },
      animations = {
        { filename = "__core__/graphics/empty.png", width = 1, height = 1, frame_count = 1 },
      },
    }
  p.name = name
  p.hidden = true
  p.created_effect = nil
  p.explosion_effect = nil
  if sound == false then
    p.sound = nil
  elseif sound then
    p.sound = sound
  end
  return p
end

-- The slow sticker of the slowdown payload. It copies only the picture
-- of the vanilla slowdown sticker, which can be nil. It deals no damage.
function Ordnance.slow_sticker(vanilla)
  local n = Balance.payload_damage.slow_sticker
  return {
    type = "sticker",
    name = Names.SLOW_STICKER,
    hidden = true,
    animation = vanilla and Common.copy(vanilla.animation) or nil,
    duration_in_ticks = n.ticks,
    target_movement_modifier = n.movement,
    vehicle_speed_modifier = n.vehicle_speed,
  }
end

-- The sticker of an atomic monster. It slows the monster for as long as
-- it lives, shows nothing and deals no damage.
function Ordnance.atomic_sticker()
  local n = Balance.atomic
  return {
    type = "sticker",
    name = Names.ATOMIC_STICKER,
    hidden = true,
    duration_in_ticks = n.sticker_ticks,
    target_movement_modifier = n.speed,
  }
end

-- The beam of a tesla death: a copy of the vanilla beam that does
-- nothing. The script shows it and deals the damage.
local function beam(vanilla)
  if not vanilla then
    return nil
  end
  local p = Common.copy(vanilla)
  p.name = Names.BEAM
  p.hidden = true
  p.action = nil
  p.created_effect = nil
  return p
end

-- The flame trail shows for one second. The vanilla flame fades in and
-- out for longer than that, so the trail fades faster.
local function flame_trail(vanilla, damage_exists)
  local p = puddle(vanilla, Names.FLAME_TRAIL, Balance.acid_trail_ticks, damage_exists)
  if p then
    p.fade_in_duration = 10
    p.fade_out_duration = 20
  end
  return p
end

-- The look-alikes, in name order, for data-final-fixes.lua. The opts
-- hold the vanilla prototypes as they stand then: explosion (grenade),
-- cloud (poison), pool and puddle (acid), flame, slow_burst (slowdown
-- explosion) and beam (tesla). Any of them can be nil. The opts also hold
-- entity_exists(name) and damage_exists(name), which read the data
-- stage. The trail puddle keeps the vanilla lifetime.
function Ordnance.lookalikes(opts)
  local out = {}
  out[#out + 1] =
    puddle(opts.pool, Names.POOL, Balance.payload_damage.acid.ticks, opts.damage_exists)
  out[#out + 1] = puddle(opts.puddle, Names.PUDDLE, nil, opts.damage_exists)
  out[#out + 1] =
    puddle(opts.flame, Names.FLAME, Balance.payload_damage.flame.ticks, opts.damage_exists)
  out[#out + 1] = flame_trail(opts.flame, opts.damage_exists)
  -- With no vanilla explosion the mod builds no grenade look-alike. The
  -- death then shows nothing and still deals its damage. The landing
  -- look-alike keeps its fallback because the projectile names it.
  out[#out + 1] = opts.explosion and landing(Names.GRENADE_BLAST, opts.explosion, nil)
  out[#out + 1] = landing(Names.LANDING, opts.explosion, Graphics.landing_sound())
  out[#out + 1] = cloud(opts.cloud, opts.entity_exists, CLOUD_SHAPE)
  out[#out + 1] = cloud(opts.cloud, opts.entity_exists, PUFF_SHAPE)
  out[#out + 1] = opts.slow_burst and landing(Names.SLOW_BURST, opts.slow_burst, nil)
  -- The puff shows once a second, so it has no sound.
  out[#out + 1] = opts.slow_burst and landing(Names.SLOW_PUFF, opts.slow_burst, false)
  out[#out + 1] = beam(opts.beam)
  return out
end

-- Returns three values. The first is the prototypes. The second is the
-- names of the recipes that Monster husbandry unlocks. The third is a
-- record { name, species, loadout } for each loaded larva, in build
-- order. The species is its name.
--
-- opts.left_out is the set of payloads to leave out. A missing set
-- leaves out none. opts.technologies is the set of the vanilla
-- technologies that exist.
-- The larva rockets copy the looks of the vanilla artillery projectile
-- in opts.projectile. opts.space_travel is true when the game has space
-- travel.
--
-- opts.atomic_research is the vanilla Atomic bomb research, or nil when
-- it does not exist.
function Ordnance.prototypes(opts)
  local out = { { type = "damage-type", name = Names.FALLOUT } }
  local incubation_protos, husbandry = incubation(opts.space_travel)
  local loading_protos, loading_recipes, loaded = loading(
    opts.projectile,
    opts.space_travel,
    opts.left_out or {},
    opts.technologies or {},
    opts.atomic_research
  )
  for _, list in ipairs({
    incubation_protos,
    husbandry,
    loading_protos,
    loading_recipes,
  }) do
    Common.append(out, list)
  end
  return out, Common.names(husbandry), loaded
end

return Ordnance
