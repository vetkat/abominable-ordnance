-- The data stage. This file is the shell: it reads the game's data and
-- passes it to the pure builders in core/.
local Launcher = require("core.launcher")
local LauncherPrototypes = require("core.prototypes.launcher")
local Lifecycle = require("core.prototypes.lifecycle")
local Ordnance = require("core.prototypes.ordnance")
local Payloads = require("core.payloads")
local Sounds = require("core.prototypes.sounds")
local Stasis = require("core.prototypes.stasis")

local space_age = mods["space-age"] ~= nil
-- Space Age turns on space travel. The rule that keeps buildings off
-- Aquilo and platforms needs it.
local space_travel = feature_flags["space_travel"] == true

local Common = require("core.prototypes.common")

-- The larva launcher copies vanilla artillery. Another mod can remove
-- it, and the mod can't work without it.
local function vanilla(kind, name)
  return assert(
    (data.raw[kind] or {})[name],
    "Abominable Ordnance needs the vanilla " .. kind .. " " .. name
  )
end

-- A payload whose item does not exist is left out. Another mod can
-- remove a vanilla item of any item type. The set sees only what a mod
-- that loads before this one removed.
local function item_exists(name)
  for kind in pairs(defines.prototypes.item) do
    if (data.raw[kind] or {})[name] then
      return true
    end
  end
  return false
end

local technologies = {}
for _, name in ipairs(Ordnance.VANILLA_TECHS) do
  technologies[name] = (data.raw.technology or {})[name] ~= nil
end

technologies[Ordnance.ATOMIC_TECH] = (data.raw.technology or {})[Ordnance.ATOMIC_TECH] ~= nil

-- The names of the packs of the vanilla Atomic bomb research, or nil when
-- the research or its unit does not exist. An ingredient is a pair or a
-- table with a name.
local function atomic_packs()
  local unit = ((data.raw.technology or {})[Ordnance.ATOMIC_TECH] or {}).unit
  if not (unit and unit.ingredients) then
    return nil
  end
  local packs = {}
  for _, ingredient in ipairs(unit.ingredients) do
    packs[#packs + 1] = ingredient.name or ingredient[1]
  end
  return packs
end

local ordnance, husbandry, loaded = Ordnance.prototypes({
  space_travel = space_travel,
  projectile = vanilla("artillery-projectile", "artillery-projectile"),
  left_out = Payloads.left_out(item_exists, function(name)
    return mods[name] ~= nil
  end),
  technologies = technologies,
  atomic_packs = atomic_packs(),
})

-- Every item that spoils gets an explicit weight, so that a warded item
-- weighs what its source does in Space Age.
local lift_weight = vanilla("utility-constants", "default").default_rocket_lift_weight
local lifecycle = Stasis.weighted(
  Lifecycle.prototypes({
    space_age = space_age,
    space_travel = space_travel,
    extra_unlocks = husbandry,
  }),
  lift_weight
)
ordnance = Stasis.weighted(ordnance, lift_weight)
data:extend(lifecycle)
data:extend(ordnance)
data:extend({
  Ordnance.slow_sticker((data.raw.sticker or {})["slowdown-sticker"]),
  Ordnance.atomic_sticker(),
})

-- The stasis ward needs these vanilla items. An overhaul mod can remove
-- them.
for _, name in ipairs({ "plastic-bar", "steel-plate", "electronic-circuit" }) do
  vanilla("item", name)
end
local sources = {}
Common.append(sources, lifecycle)
Common.append(sources, ordnance)
-- With Space Age, the cryo ward needs these Aquilo prototypes. Another
-- mod can remove one. Then only the base ward loads, and the log says
-- why. A mod that removes one later, in data-updates.lua or
-- data-final-fixes.lua, still breaks the load.
local has = {}
for _, need in ipairs(Stasis.CRYO.needs) do
  has[Stasis.key(need.type, need.name)] = (data.raw[need.type] or {})[need.name] ~= nil
end
-- The ward recipe runs where Aquilo's pressure holds, so read it from the
-- planet and not from a number of our own.
local aquilo = (data.raw.planet or {}).aquilo
local pressure = aquilo and aquilo.surface_properties and aquilo.surface_properties.pressure
if space_age and aquilo and not pressure then
  log("Abominable Ordnance: Aquilo has no pressure, so the cryo ward uses the balance value")
end
local kinds, missing = Stasis.kinds({ space_age = space_age, has = has, pressure = pressure })
for _, key in ipairs(missing) do
  log("Abominable Ordnance: no cryo ward, because " .. key .. " is missing")
end
data:extend(Stasis.prototypes(sources, kinds, loaded))

data:extend(Sounds.prototypes())

data:extend(LauncherPrototypes.prototypes({
  turret = vanilla("artillery-turret", "artillery-turret"),
  flare = vanilla("artillery-flare", "artillery-flare"),
  remote = vanilla("capsule", "artillery-targeting-remote"),
  cannon = vanilla("gun", "artillery-wagon-cannon").attack_parameters,
  space_travel = space_travel,
  levels = Launcher.levels(),
}))
