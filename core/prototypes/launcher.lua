-- Builds the larva launcher, its guns, the larva flare and remote, and
-- their research, as plain tables. data.lua passes the result to
-- data:extend. This module reads no game globals: only its parameters
-- and other core modules.
local Balance = require("core.balance")
local Common = require("core.prototypes.common")
local Graphics = require("core.prototypes.graphics")
local Launcher = require("core.launcher")
local Names = require("core.names")

local LauncherPrototypes = {}

local PACKS = {
  "automation-science-pack",
  "logistic-science-pack",
  "military-science-pack",
  "chemical-science-pack",
}

-- The vanilla turret fields the launcher copies. The launcher has its
-- own picture, which shows the base and the rocket pods in one sprite, so
-- it copies no base or barrel field.
local TURRET_LOOKS = {
  "cannon_base_shift",
  "cannon_parking_frame_count",
  "cannon_parking_speed",
  "rotating_sound",
  "turret_rotation_speed",
  "turn_after_shooting_cooldown",
  "collision_box",
  "selection_box",
  "drawing_box_vertical_extension",
  "corpse",
  "dying_explosion",
  "water_reflection",
  "circuit_connector",
  "circuit_wire_max_distance",
  "alert_when_attacking",
  "open_sound",
  "close_sound",
  "mined_sound",
  "damaged_trigger_effect",
}
-- The vanilla cannon's attack fields the hidden gun copies, so that a
-- shot leaves the barrel where an artillery shot does.
local CANNON_LOOKS = {
  "projectile_center",
  "projectile_creation_parameters",
  "projectile_creation_distance",
}
-- The vanilla flare's fields that the larva flare keeps. The mod sets its
-- own pictures, sounds and times.
local FLARE_LOOKS = {
  "map_color",
  "initial_frame_speed",
  "render_layer",
  "render_layer_when_on_ground",
  "movement_modifier",
  "movement_modifier_when_on_ground",
  "creation_shift",
  "selection_priority",
  "flags",
}
local REMOTE_LOOKS = { "inventory_move_sound", "pick_sound", "drop_sound", "radius_color" }

-- The remote's icon. The flare uses it too, as the vanilla flare uses the
-- vanilla remote's icon.
local function remote_icons()
  return Common.icon(Graphics.icon_path("larva-targeting-remote.png"))
end

local function launcher_icons()
  return Common.icon(Graphics.icon_path("larva-launcher.png"))
end

-- The vanilla resistances with the percentages only. A flat decrease of
-- 15 left a small biter's 7-point bite at about 0.07 damage, so low tier
-- biters could not hurt the launcher.
local function percent_only(resistances)
  local out = {}
  for i, r in ipairs(resistances or {}) do
    out[i] = { type = r.type, percent = r.percent }
  end
  return out
end

-- The hidden gun of one level: its range and its fire rate.
local function gun(level, cannon)
  local b = Balance.launcher
  local p = Common.item(Launcher.gun(level), launcher_icons(), "gun", 1)
  p.type = "gun"
  p.hidden = true
  local a = Common.pick(cannon, CANNON_LOOKS)
  a.type = "projectile"
  a.ammo_category = Names.AMMO
  a.sound = Graphics.sound("larva-launcher", "launcher-shot", 4, Balance.sound.shot)
  a.cooldown = b.cooldown
  a.range = Launcher.range(level)
  a.min_range = b.min_range
  p.attack_parameters = a
  return p
end

-- The turret of one level. Levels above 0 are hidden, and the launcher
-- item builds their ghosts. No level is a fast replace or an upgrade of
-- another: the script swaps them.
local function turret(level, looks, space_travel)
  local b = Balance.launcher
  local p = Common.pick(looks, TURRET_LOOKS)
  p.cannon_base_pictures = Graphics.launcher(Graphics.SIZE.launcher)
  p.resistances = percent_only(looks.resistances)
  p.type = "artillery-turret"
  p.name = Launcher.name(level)
  p.icons = launcher_icons()
  p.flags = { "placeable-neutral", "placeable-player", "player-creation" }
  p.minable = { mining_time = b.mining_time, result = Names.LAUNCHER }
  p.max_health = b.max_health
  p.gun = Launcher.gun(level)
  p.inventory_size = 1
  p.ammo_stack_limit = b.ammo
  p.automated_ammo_count = b.ammo
  p.manual_range_modifier = b.manual_range_modifier
  -- The launcher may not stand on Aquilo, so it never needs heat.
  if space_travel then
    p.surface_conditions = Common.copy(Common.SURFACE_CONDITIONS)
  end
  if level > 0 then
    p.hidden = true
    p.placeable_by = { item = Names.LAUNCHER, count = 1 }
  end
  return p
end

local function launcher_kit()
  local b = Balance.launcher
  local r = b.recipe
  local item = Common.item(Names.LAUNCHER, launcher_icons(), "defensive-structure", b.stack)
  item.place_result = Launcher.name(0)
  local recipe = Common.recipe(Names.LAUNCHER, { "crafting" }, r.time, {
    { type = "item", name = "steel-plate", amount = r.steel },
    { type = "item", name = "iron-gear-wheel", amount = r.gear },
    { type = "item", name = "advanced-circuit", amount = r.advanced },
    { type = "item", name = "pipe", amount = r.pipe },
  }, { { type = "item", name = Names.LAUNCHER, amount = 1 } })
  return item, recipe
end

-- What the stick and the dot share: the vanilla flare's kept fields, the
-- remote's icon, one shot, the start speed and the life_time.
local function flare_base(looks, name, shot_category)
  local p = Common.pick(looks, FLARE_LOOKS)
  p.type = "artillery-flare"
  p.name = name
  p.icons = remote_icons()
  p.shot_category = shot_category
  p.hidden = true
  p.shots_per_flare = 1
  p.initial_vertical_speed = Balance.flare.initial_vertical_speed
  p.life_time = Balance.flare.life_time
  return p
end

-- The larva flare stick. Only larva launchers fire at it. It falls onto
-- the target, where it makes the laser dot and the ember, and clinks.
local function flare(looks)
  local f = Balance.flare
  local p = flare_base(looks, Names.FLARE, Names.AMMO)
  p.pictures, p.shadows = Graphics.flare_stick()
  p.initial_height = f.initial_height
  p.early_death_ticks = f.early_death_ticks
  p.created_effect = {
    type = "direct",
    action_delivery = {
      type = "instant",
      target_effects = {
        { type = "create-entity", entity_name = Names.FLARE_DOT },
        { type = "create-entity", entity_name = Names.FLARE_EMBER },
        {
          type = "play-sound",
          sound = Graphics.sound(
            "larva-flare",
            "larva-flare-landing",
            4,
            Balance.sound.flare_landing
          ),
        },
      },
    },
  }
  return p
end

-- The stick's burning tip, an invisible smoke. While the stick burns, it
-- puffs smoke and hisses once a second: each puff and hiss outlasts the
-- second, so they overlap into a steady trail and hiss. The stick can't
-- do this itself: an artillery flare runs its regular trigger only while
-- it falls. The ember lasts as long as the stick, and a landing rocket
-- puts it out with the stick (control.lua).
local function ember()
  local f = Balance.flare
  return {
    type = "smoke-with-trigger",
    name = Names.FLARE_EMBER,
    hidden = true,
    -- An empty sprite, for mods that rescale every smoke's animation.
    animation = { filename = "__core__/graphics/empty.png", size = 1, frame_count = 1 },
    duration = f.life_time,
    -- A new smoke drifts about half a tile in Space Age (an in-game
    -- probe, 2026-11-30), out of the reach of a landing rocket. So the
    -- ember never moves.
    affected_by_wind = false,
    movement_slow_down_factor = 0,
    show_when_smoke_off = true,
    -- A smoke that is not cyclic dies after its first action (an in-game
    -- probe, 2026-11-30).
    cyclic = true,
    action_cooldown = f.puff_ticks,
    action = {
      type = "direct",
      action_delivery = {
        type = "instant",
        target_effects = {
          {
            type = "create-trivial-smoke",
            smoke_name = Names.FLARE_SMOKE,
            initial_height = f.smoke_height,
          },
          {
            type = "play-sound",
            sound = Graphics.capped(
              Graphics.sound("larva-flare", "larva-flare-hiss", 4, Balance.sound.hiss),
              3
            ),
          },
          -- control.lua ignores it. The in-game tests count the puffs by it.
          { type = "script", effect_id = Names.FLARE_EMBER },
        },
      },
    },
  }
end

-- The laser dot on the target. It never moves, and no turret fires at it.
-- The map shows only the stick's marker. It goes out with the stick, at
-- the same life_time, or when the rocket lands (control.lua).
local function dot(looks)
  local p = flare_base(looks, Names.FLARE_DOT, Names.NO_SHOT)
  p.pictures = Graphics.flare_dot()
  p.initial_height = 0
  p.map_color = { r = 1, g = 0, b = 0, a = 0 }
  return p
end

-- A puff of the stick's smoke.
local function smoke()
  local f = Balance.flare
  return {
    type = "trivial-smoke",
    name = Names.FLARE_SMOKE,
    animation = Graphics.flare_smoke(),
    duration = f.smoke_ticks,
    fade_away_duration = math.floor(f.smoke_ticks / 2),
    affected_by_wind = true,
    start_scale = 0.5,
    end_scale = 1.5,
  }
end

-- The remote and the shortcut that gives it. Remote view lets the cursor
-- hold only spawnable items, so the remote has no recipe and lives only
-- in the cursor, as the vanilla remote does.
local function remote_kit(looks)
  local item = Common.item(Names.REMOTE, remote_icons(), "spawnables", 1)
  for k, v in pairs(Common.pick(looks, REMOTE_LOOKS)) do
    item[k] = v
  end
  item.type = "capsule"
  item.flags = { "only-in-cursor", "not-stackable", "spawnable" }
  item.capsule_action = { type = "artillery-remote", flare = Names.FLARE }
  Common.no_recycling(item)
  local shortcut = {
    type = "shortcut",
    name = Names.REMOTE_SHORTCUT,
    action = "spawn-item",
    item_to_spawn = Names.REMOTE,
    technology_to_unlock = Names.ROCKETS_TECH,
    unavailable_until_unlocked = true,
    order = "z[ao]-" .. Names.REMOTE_SHORTCUT,
    icons = item.icons,
    small_icons = item.icons,
  }
  return item, shortcut
end

local function rockets_tech()
  return Common.technology({
    name = Names.ROCKETS_TECH,
    icons = Graphics.tech_icon("larva-rockets.png"),
    prerequisites = { Names.ORDNANCE_TECH, "rocketry" },
    count = Balance.rockets_research.count,
    time = Balance.rockets_research.time,
    packs = PACKS,
    unlocks = { Names.LAUNCHER },
  })
end

-- One research of an upgrade chain. The first needs Larva rockets, each
-- later one the level before it. effects replaces the unlocks.
local function upgrade(prefix, level, effects)
  local u = Balance.upgrade_research
  local tech = Common.technology({
    name = prefix .. level,
    icons = launcher_icons(),
    prerequisites = { level == 1 and Names.ROCKETS_TECH or prefix .. (level - 1) },
    count = u.counts[level],
    time = u.time,
    packs = PACKS,
    unlocks = {},
  })
  tech.effects = effects
  tech.upgrade = true
  return tech
end

-- The ammo category to give the vanilla artillery flare, or nil to leave
-- it as it is. A flare without a category calls every artillery turret,
-- the larva launcher too. So the vanilla flare gets the artillery shell
-- category, unless another mod already set one. has_shell is true when
-- that category exists.
function LauncherPrototypes.vanilla_flare_category(vanilla, has_shell)
  if vanilla and has_shell and not vanilla.shot_category then
    return "artillery-shell"
  end
  return nil
end

-- Returns the prototypes. The launcher copies the looks of vanilla
-- artillery. These options hold the vanilla prototypes:
--   turret: the artillery turret.
--   flare: the artillery flare.
--   remote: the artillery targeting remote.
--   cannon: the attack of the artillery wagon cannon.
-- The option levels lists the launcher levels to build. The option
-- space_travel is true when the game has space travel.
function LauncherPrototypes.prototypes(opts)
  local out = { { type = "ammo-category", name = Names.NO_SHOT, hidden = true } }
  for _, level in ipairs(opts.levels) do
    out[#out + 1] = gun(level, opts.cannon)
    out[#out + 1] = turret(level, opts.turret, opts.space_travel)
  end
  local item, recipe = launcher_kit()
  local kit, shortcut = remote_kit(opts.remote)
  Common.append(out, {
    item,
    recipe,
    flare(opts.flare),
    dot(opts.flare),
    ember(),
    smoke(),
    kit,
    shortcut,
    rockets_tech(),
  })
  local speed = {
    { type = "gun-speed", ammo_category = Names.AMMO, modifier = Balance.upgrade_research.speed },
  }
  for level = 1, Balance.launcher.max_level do
    out[#out + 1] = upgrade(Names.SPEED_TECH, level, speed)
    -- Range techs have no effect in the game. shell/launcher.lua reads
    -- them and swaps the launchers to the matching level.
    out[#out + 1] = upgrade(Names.RANGE_TECH, level, {})
  end
  return out
end

return LauncherPrototypes
