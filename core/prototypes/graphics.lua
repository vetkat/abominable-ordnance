-- The art of design version 1: sheet values, looks, sounds and icon paths.
-- The values are for the size the artist drew each building at. The
-- builders fit them to the footprint with one factor, size / drawn. This
-- module reads no game globals: only its parameters.
local Balance = require("core.balance")
local Common = require("core.prototypes.common")
local Names = require("core.names")

local Graphics = {}

local MOD = "__abominable-ordnance__/"
local ENTITY = MOD .. "graphics/entity/"

-- The footprint in tiles of each building. The prototypes and their art
-- both read it, so the two cannot drift apart.
Graphics.SIZE = { ["breeding-pod"] = 5, incubator = 4, ["loading-chamber"] = 4, launcher = 3 }

function Graphics.icon_path(file)
  return MOD .. "graphics/icons/" .. file
end

function Graphics.tech_path(file)
  return MOD .. "graphics/technology/" .. file
end

-- The icons of a technology: its 256 px art, and a mark on it when the
-- caller gives one.
function Graphics.tech_icon(file, mark)
  return { { icon = Graphics.tech_path(file), icon_size = 256 }, mark }
end

-- A mark on a technology icon. In the 256 px frame, the game draws a
-- layer icon_size * scale * 2 wide, and a shift counts double. The
-- last field lets the layer reach past the frame.
local function tech_mark(icon, icon_size, scale, shift)
  return {
    icon = icon,
    icon_size = icon_size,
    scale = scale,
    shift = { shift, shift },
    floating = true,
  }
end

-- The 64 px icon of an item as a mark at the bottom right of a
-- technology icon, 112 px wide in the frame.
function Graphics.item_mark(icon)
  return tech_mark(icon, 64, 0.875, 32)
end

-- The vanilla mark for more capacity, placed as the vanilla game places
-- its marks.
function Graphics.capacity_mark()
  return tech_mark(
    "__core__/graphics/icons/technology/constants/constant-capacity.png",
    128,
    0.5,
    50
  )
end

-- A small icon in a corner of another icon. shift is { 8, 8 } for the
-- bottom right and { -8, -8 } for the top left.
function Graphics.badge(icon, shift)
  return { icon = icon, icon_size = 64, scale = 0.25, shift = shift }
end

-- One sheet at its drawn size. frames is the frame count, line the line
-- length, and shift is in tiles.
local function sheet(file, w, h, frames, line, speed, shift)
  return {
    file = file,
    w = w,
    h = h,
    frames = frames,
    line = line,
    speed = speed,
    shift = shift or { 0, 0 },
  }
end

local POD_SHIFT = { 0, -0.5 }
local INCUBATOR_SHIFT = { 2.5 / 64, 2.5 / 64 }

-- Each machine has its entity name, a drawn size, the sheets of its
-- animation (the second is the shadow) and its working visualisations.
-- The field sounds names the folder and file stem of its sounds in
-- sound/. The field remnants holds its rubble picture, the picture size
-- in pixels and the scale. The pod's and the incubator's rubble is a
-- tile wider than the building, so it spills over the edges.
local MACHINES = {
  ["breeding-pod"] = {
    entity = Names.POD,
    sounds = { folder = "breeding-pod", stem = "breeding-pod" },
    remnants = { file = "breeding-pod/pathogen-lab-remnants.png", px = 384, scale = 0.5 },
    drawn = 7,
    sheet = sheet("breeding-pod/pathogen-lab-animation.png", 500, 500, 60, 8, 0.15, POD_SHIFT),
    shadow = sheet("breeding-pod/pathogen-lab-shadow.png", 800, 700, 1, 1, 0.15, POD_SHIFT),
    repeat_shadow = 60,
    visualisations = {
      {
        sheet = sheet("breeding-pod/pathogen-lab-emission.png", 500, 500, 60, 8, 0.15, POD_SHIFT),
        glow = true,
        additive = true,
        fadeout = true,
      },
    },
  },
  incubator = {
    entity = Names.INCUBATOR,
    sounds = { folder = "incubator", stem = "incubator" },
    remnants = { file = "incubator/oxidizer-remnants.png", px = 320, scale = 0.5 },
    drawn = 4,
    sheet = sheet("incubator/oxidizer-base.png", 275, 313, 60, 8, 0.3, INCUBATOR_SHIFT),
    shadow = sheet("incubator/oxidizer-shadow.png", 372, 280, 1, 1, 0.3, { 51 / 64, 31 / 64 }),
    repeat_shadow = 60,
    visualisations = {
      {
        sheet = sheet("incubator/oxidizer-emission.png", 280, 320, 60, 9, 0.3),
        glow = true,
        additive = true,
        fadeout = true,
      },
    },
  },
  ["loading-chamber"] = {
    entity = Names.CHAMBER,
    sounds = { folder = "loading-chamber", stem = "simulation-chamber" },
    remnants = {
      file = "loading-chamber/simulation-chamber-remnants.png",
      px = 512,
      scale = 0.5 * Graphics.SIZE["loading-chamber"] / 6,
    },
    drawn = 6,
    sheet = sheet("loading-chamber/simulation-chamber-base.png", 512, 512, 1, 1),
    shadow = sheet("loading-chamber/simulation-chamber-shadow.png", 512, 512, 1, 1),
    visualisations = {
      {
        sheet = sheet(
          "loading-chamber/simulation-chamber-screen-animation.png",
          64,
          64,
          255,
          32,
          1,
          { -2, -1.75 }
        ),
        glow = true,
      },
      { sheet = sheet("loading-chamber/simulation-chamber-layer4.png", 512, 512, 1, 1) },
      {
        sheet = sheet("loading-chamber/simulation-chamber-glow.png", 512, 512, 1, 1),
        glow = true,
        additive = true,
      },
    },
  },
}

-- An animation layer for sheet s, fitted by the factor k.
local function layer(s, k)
  return {
    filename = ENTITY .. s.file,
    width = s.w,
    height = s.h,
    frame_count = s.frames,
    line_length = s.line,
    animation_speed = s.speed,
    scale = 0.5 * k,
    shift = { s.shift[1] * k, s.shift[2] * k },
  }
end

-- The graphics_set of a machine at size tiles. An unknown name is a
-- mistake in the mod's own code, so it raises an error.
function Graphics.machine(name, size)
  local m = MACHINES[name]
  if not m then
    error("graphics: no machine named " .. tostring(name))
  end
  local k = size / m.drawn
  local shadow = layer(m.shadow, k)
  shadow.draw_as_shadow = true
  shadow.repeat_count = m.repeat_shadow
  local visualisations = {}
  for i, v in ipairs(m.visualisations) do
    local a = layer(v.sheet, k)
    a.draw_as_glow = v.glow
    a.blend_mode = v.additive and "additive" or nil
    visualisations[i] = { fadeout = v.fadeout, animation = a }
  end
  return {
    animation = { layers = { layer(m.sheet, k), shadow } },
    working_visualisations = visualisations,
  }
end

-- The launcher art is drawn for 4x4 at scale 0.3. Each of its 64 frames
-- shows the whole turret.
local LAUNCHER_DRAWN = 4
local LAUNCHER_SCALE = 0.3
local LAUNCHER_SHADOW_SHIFT = { 2, 0 }

local function turret_layer(file, k)
  return {
    filename = ENTITY .. "larva-launcher/" .. file,
    width = 512,
    height = 512,
    direction_count = 64,
    line_length = 8,
    scale = LAUNCHER_SCALE * k,
  }
end

-- The cannon_base_pictures of the launcher at size tiles.
function Graphics.launcher(size)
  local k = size / LAUNCHER_DRAWN
  local shadow = turret_layer("rocket-turret-attack-shadow.png", k)
  shadow.draw_as_shadow = true
  shadow.shift = { LAUNCHER_SHADOW_SHIFT[1] * k, LAUNCHER_SHADOW_SHIFT[2] * k }
  return { layers = { turret_layer("rocket-turret-attack.png", k), shadow } }
end

-- A sound from sound/<folder>/. With count 1 it is the file <stem>.ogg.
-- With more, it is the variations <stem>-1.ogg to <stem>-<count>.ogg, and
-- the game picks one at random. Each variation carries the volume, because
-- the game ignores a volume beside variations.
function Graphics.sound(folder, stem, count, volume)
  local dir = MOD .. "sound/" .. folder .. "/"
  if count == 1 then
    return { filename = dir .. stem .. ".ogg", volume = volume }
  end
  local variations = {}
  for i = 1, count do
    variations[i] = { filename = dir .. stem .. "-" .. i .. ".ogg", volume = volume }
  end
  return { variations = variations }
end

-- The larva flare's sheets: 128 px a tile, 16 frames, 4 a line. The
-- shifts come from art/README.md, in tiles.
local FLARE = ENTITY .. "larva-flare/"
local STICK_SHIFT = { 0, -0.28125 }

local function flare_sheet(file, px_w, px_h, shift)
  return {
    filename = FLARE .. file,
    width = px_w,
    height = px_h,
    frame_count = 16,
    line_length = 4,
    animation_speed = 0.5,
    scale = 0.25,
    shift = shift or { 0, 0 },
  }
end

-- A sheet that glows and adds its light to what lies under it.
local function glow(s)
  s.draw_as_glow = true
  s.blend_mode = "additive"
  return s
end

local function light(s)
  s.draw_as_light = true
  return s
end

-- The flare stick: three variations, each with its stick, glow and light,
-- and one shadow for each.
function Graphics.flare_stick()
  local pictures, shadows = {}, {}
  for i = 1, 3 do
    local stem = "larva-flare-lure-" .. i
    pictures[i] = {
      layers = {
        flare_sheet(stem .. ".png", 64, 96, STICK_SHIFT),
        glow(flare_sheet(stem .. "-glow.png", 64, 96, STICK_SHIFT)),
        light(flare_sheet("larva-flare-lure-light.png", 384, 384)),
      },
    }
    local shadow = flare_sheet(stem .. "-shadow.png", 128, 96, { 0.25, STICK_SHIFT[2] })
    shadow.draw_as_shadow = true
    shadows[i] = shadow
  end
  return pictures, shadows
end

-- The laser dot: the scorch on the ground, the stick's glow on the
-- ground, the red dot and its light.
function Graphics.flare_dot()
  return {
    {
      layers = {
        flare_sheet("larva-flare-dot-scorch.png", 64, 64),
        glow(flare_sheet("larva-flare-lure-ground-glow.png", 384, 384)),
        glow(flare_sheet("larva-flare-dot.png", 64, 64)),
        light(flare_sheet("larva-flare-dot-light.png", 128, 128)),
      },
    },
  }
end

-- The puff of smoke that the burning stick leaves.
function Graphics.flare_smoke()
  return flare_sheet("larva-flare-smoke.png", 64, 64)
end

-- sound, which the caller built, capped at max copies at the same time.
-- Sounds still playing count too, so the cap also holds when the copies
-- start a few ticks apart. The game drops the copies above max.
function Graphics.capped(sound, max)
  sound.aggregation = { max_count = max, remove = true, count_already_playing = true }
  return sound
end

-- The four landings of a larva rocket. At most three landings play at
-- the same time, also when the rockets of a volley land a few ticks
-- apart. The game drops the landings above three.
function Graphics.landing_sound()
  local s = Graphics.sound("larva-launcher", "larva-landing", 4, Balance.sound.landing)
  return Graphics.capped(s, 3)
end

-- The sound fields of an item.
Graphics.ITEM_SOUNDS = { "pick_sound", "inventory_move_sound", "drop_sound" }

-- item with the pick-up and drop sounds of its group (egg, larva,
-- loaded-larva or chow). When the player moves the item in the
-- inventory, it plays the pick-up sound. Changes item, which the caller
-- built.
function Graphics.with_sounds(item, group)
  local volume = Balance.sound.item
  local pick = Graphics.sound("items", group .. "-pick", 3, volume)
  item.pick_sound = pick
  item.inventory_move_sound = Common.copy(pick)
  item.drop_sound = Graphics.sound("items", group .. "-drop", 3, volume)
  return item
end

-- The working_sound of a machine: its working loop and its quieter idle
-- loop.
function Graphics.machine_sound(name)
  local s = MACHINES[name].sounds
  local volume = Balance.sound.machine
  return {
    sound = Graphics.sound(s.folder, s.stem .. "-working", 1, volume),
    idle_sound = Graphics.sound(s.folder, s.stem .. "-idle", 1, volume),
  }
end

-- The remnants of the machine name, on its footprint. The name is
-- <entity>-remnants. The fields follow the vanilla big-remnants.
function Graphics.remnants(name)
  local entity, r = MACHINES[name].entity, MACHINES[name].remnants
  local size = Graphics.SIZE[name]
  local s = size / 2
  return {
    type = "corpse",
    name = entity .. "-remnants",
    localised_name = { "entity-name." .. entity },
    icon = Graphics.icon_path(name .. ".png"),
    hidden_in_factoriopedia = true,
    flags = { "placeable-neutral", "not-on-map" },
    subgroup = "generic-remnants",
    order = "z-ao",
    selection_box = { { -s, -s }, { s, s } },
    tile_width = size,
    tile_height = size,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = {
      {
        filename = ENTITY .. r.file,
        width = r.px,
        height = r.px,
        frame_count = 1,
        direction_count = 1,
        scale = r.scale,
      },
    },
  }
end

-- The shifts of the payload badges: the first at the bottom right, the
-- second at the bottom left.
local BADGE_SHIFTS = { { 8, 8 }, { -8, 8 } }

-- The loaded larva: the rocket, its two bands and the larva in the
-- species' colour. Each icon path in badges adds a badge. More badges
-- than BADGE_SHIFTS holds raise an error.
function Graphics.loaded_larva(species, badges)
  local function icon(file, tint)
    return { icon = Graphics.icon_path(file), icon_size = 64, tint = tint }
  end
  local icons = {
    icon("larva-rocket-base.png"),
    icon("larva-rocket-band-rear.png", species.tint),
    icon("larva-rocket-band-front.png", species.tint),
    icon("larva-rocket-larva.png", species.tint),
  }
  for i, path in ipairs(badges) do
    local s = BADGE_SHIFTS[i]
    if not s then
      error("graphics: a loaded larva shows at most " .. #BADGE_SHIFTS .. " badges")
    end
    icons[#icons + 1] = Graphics.badge(path, { s[1], s[2] })
  end
  return icons
end

return Graphics
