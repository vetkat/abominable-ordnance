-- Stub options for the prototype builders in the unit tests.
local Stubs = {}

function Stubs.lifecycle_opts(space_age)
  return {
    space_age = space_age or false,
  }
end

function Stubs.ordnance_opts()
  return {
    projectile = {
      picture = { filename = "shell.png" },
      shadow = { filename = "shell-shadow.png", draw_as_shadow = true },
      map_color = { r = 1, g = 1, b = 0 },
      height_from_ground = 1,
      action = { type = "direct", action_delivery = { type = "instant" } },
    },
    technologies = { ["military-4"] = true, flamethrower = true },
    -- The vanilla Atomic bomb research, with its six packs.
    atomic_research = {
      unit = {
        ingredients = {
          { "automation-science-pack", 1 },
          { "logistic-science-pack", 1 },
          { "chemical-science-pack", 1 },
          { "military-science-pack", 1 },
          { "production-science-pack", 1 },
          { "utility-science-pack", 1 },
        },
      },
    },
  }
end

-- The records of every loaded larva, from the Ordnance.prototypes build
-- with the stub options, in build order.
function Stubs.loaded()
  local Ordnance = require("core.prototypes.ordnance")
  local _, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
  return loaded
end

-- A function that gives the subgroup of a lifecycle item and its
-- recipes for a ward kind. A loaded larva sits in the row of its
-- species, and the rest sit in the stasis row. It reads the loaded
-- larvae once.
function Stubs.row(kind)
  local Stasis = require("core.prototypes.stasis")
  local species = {}
  for _, record in ipairs(Stubs.loaded()) do
    species[record.name] = record.species
  end
  return function(name)
    if species[name] then
      return kind.warded .. "loaded-" .. species[name]
    end
    return Stasis.SUBGROUP
  end
end

-- Stand-ins for the vanilla poison cloud and the big and small acid
-- puddles, which the look-alikes copy. Every entity and damage type exists.
function Stubs.lookalike_opts()
  return {
    explosion = {
      type = "explosion",
      name = "grenade-explosion",
      animations = { { filename = "boom.png", frame_count = 16 } },
      sound = { filename = "boom.ogg" },
    },
    cloud = {
      type = "smoke-with-trigger",
      name = "poison-cloud",
      animation = { filename = "cloud.png" },
      duration = 1200,
      action = { type = "direct" },
      action_cooldown = 30,
      created_effect = {
        {
          type = "cluster",
          action_delivery = {
            type = "instant",
            target_effects = {
              { type = "create-smoke", entity_name = "poison-cloud-visual-dummy" },
            },
          },
        },
      },
    },
    pool = {
      type = "fire",
      name = "acid-splash-fire-spitter-big",
      pictures = { { filename = "pool.png" } },
      damage_per_tick = { amount = 5, type = "acid" },
      on_damage_tick_effect = { type = "direct" },
      created_effect = { type = "direct" },
      on_fuel_added_action = { type = "direct" },
      spawn_entity = "fire-flame-on-tree",
      maximum_spread_count = 100,
      initial_lifetime = 1920,
      maximum_lifetime = 1920,
      lifetime_increase_by = 20,
    },
    puddle = {
      type = "fire",
      name = "acid-splash-fire-spitter-small",
      pictures = { { filename = "puddle.png" } },
      damage_per_tick = { amount = 1, type = "acid" },
      on_damage_tick_effect = { type = "direct" },
      created_effect = { type = "direct" },
      on_fuel_added_action = { type = "direct" },
      spawn_entity = "fire-flame-on-tree",
      maximum_spread_count = 100,
      initial_lifetime = 600,
      maximum_lifetime = 1800,
      lifetime_increase_by = 20,
    },
    flame = {
      type = "fire",
      name = "fire-flame",
      damage_per_tick = { amount = 13 / 60, type = "fire" },
      spawn_entity = "fire-flame-on-tree",
      maximum_spread_count = 100,
      emissions_per_second = { pollution = 0.005 },
      initial_lifetime = 120,
      burnt_patch_lifetime = 1800,
    },
    slow_burst = {
      type = "explosion",
      name = "slowdown-capsule-explosion",
      animations = { { filename = "puff.png", frame_count = 8 } },
      sound = { filename = "puff.ogg" },
      created_effect = { type = "direct" },
    },
    beam = {
      type = "beam",
      name = "chain-tesla-gun-beam-start",
      action = { type = "direct" },
      graphics_set = { beam = { body = { filename = "beam.png" } } },
    },
    entity_exists = function()
      return true
    end,
    damage_exists = function()
      return true
    end,
  }
end

-- Indexes prototypes by "type/name".
function Stubs.by_name(prototypes)
  local by_name = {}
  for _, p in ipairs(prototypes) do
    by_name[p.type .. "/" .. p.name] = p
  end
  return by_name
end

-- Stand-ins for the vanilla artillery turret, flare and remote.
function Stubs.launcher_opts(levels)
  return {
    levels = levels or { 0 },
    turret = {
      base_picture = { layers = { { filename = "base.png" } } },
      cannon_barrel_pictures = { layers = { { filename = "barrel.png" } } },
      cannon_base_pictures = { layers = { { filename = "cannon.png" } } },
      cannon_base_shift = { 0.25, -0.5, 1.75 },
      base_picture_render_layer = "lower-object",
      cannon_barrel_recoil_shiftings = { { x = 0, y = 0, z = 0 } },
      cannon_barrel_recoil_shiftings_load_correction_matrix = { { x = 0, y = 0, z = 0 } },
      cannon_barrel_light_direction = { 0, 0, 1 },
      turret_rotation_speed = 0.001,
      collision_box = { { -1.2, -1.2 }, { 1.2, 1.2 } },
      selection_box = { { -1.5, -1.5 }, { 1.5, 1.5 } },
      rotating_sound = { sound = { filename = "turn.ogg" } },
      circuit_connector = { points = { wire = { red = { 0, 1 } } } },
      circuit_wire_max_distance = 9,
      alert_when_attacking = false,
      open_sound = { filename = "open.ogg" },
      close_sound = { filename = "close.ogg" },
      mined_sound = { filename = "mined.ogg" },
      damaged_trigger_effect = { type = "create-entity", entity_name = "hit" },
      resistances = {
        { type = "physical", decrease = 15, percent = 30 },
        { type = "impact", decrease = 50 },
      },
    },
    cannon = {
      projectile_center = { -0.15625, -0.07812 },
      projectile_creation_parameters = { { "direction", { 0, 1 } } },
      projectile_creation_distance = 1.6,
    },
    flare = {
      pictures = { { filename = "flare.png" } },
      life_time = 3600,
      map_color = { r = 1, g = 0.5, b = 0 },
      shots_per_flare = 1,
    },
    remote = {
      flags = { "only-in-cursor", "not-stackable", "spawnable", "always-show" },
      pick_sound = { filename = "pick.ogg" },
    },
  }
end

-- Asserts that item has the pick, move and drop sounds of group.
function Stubs.assert_item_sounds(item, group)
  local Graphics = require("core.prototypes.graphics")
  local luassert = require("luassert")
  local want = Graphics.with_sounds({}, group)
  for _, field in ipairs(Graphics.ITEM_SOUNDS) do
    luassert.are.same(want[field], item[field], tostring(item.name) .. " " .. field)
  end
end

return Stubs
