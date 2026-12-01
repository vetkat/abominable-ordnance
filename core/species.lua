-- The two species of version 1. The units and evolution points are each
-- species' own units from the vanilla spawners in Factorio 2.1.24.
local Names = require("core.names")

local Species = {}

Species.ALL = {
  {
    name = "biter",
    egg = "ao-biter-egg",
    feed = Names.MONSTER_CHOW,
    spawner = "biter-spawner",
    effect_id = "ao-hatch-biter",
    -- The file stem of the species' feral voice in sound/feral/. A species
    -- without one plays only the shared warning.
    feral_voice = "feral-biter",
    larva = "ao-biter-larva",
    -- How many payloads a loaded larva of the species carries.
    slots = 1,
    tint = { r = 1.00, g = 0.52, b = 0.10, a = 1 },
    -- With Space Age, the adopt recipe turns this vanilla item into the egg.
    adopts = "biter-egg",
    units = {
      { "small-biter", { { 0.0, 0.3 }, { 0.6, 0.0 } } },
      { "medium-biter", { { 0.2, 0.0 }, { 0.6, 0.3 }, { 0.7, 0.1 } } },
      { "big-biter", { { 0.5, 0.0 }, { 1.0, 0.4 } } },
      { "behemoth-biter", { { 0.9, 0.0 }, { 1.0, 0.3 } } },
    },
  },
  {
    name = "spitter",
    egg = "ao-spitter-egg",
    feed = Names.SPITTER_CHOW,
    spawner = "spitter-spawner",
    effect_id = "ao-hatch-spitter",
    feral_voice = "feral-spitter",
    larva = "ao-spitter-larva",
    slots = 1,
    tint = { r = 0.45, g = 0.85, b = 0.20, a = 1 },
    units = {
      { "small-spitter", { { 0.25, 0.0 }, { 0.5, 0.3 }, { 0.7, 0.0 } } },
      { "medium-spitter", { { 0.4, 0.0 }, { 0.7, 0.3 }, { 0.9, 0.1 } } },
      { "big-spitter", { { 0.5, 0.0 }, { 1.0, 0.4 } } },
      { "behemoth-spitter", { { 0.9, 0.0 }, { 1.0, 0.3 } } },
    },
  },
}

local function find(field, value)
  for _, species in ipairs(Species.ALL) do
    if species[field] == value then
      return species
    end
  end
  return nil
end

-- Eggs and larvae of a species share its hatch effect.
function Species.by_effect_id(id)
  return find("effect_id", id)
end

function Species.by_spawner(name)
  return find("spawner", name)
end

-- The species in all (default Species.ALL) whose units hold unit_name,
-- or nil.
function Species.by_unit(unit_name, all)
  for _, species in ipairs(all or Species.ALL) do
    for _, unit in ipairs(species.units) do
      if unit[1] == unit_name then
        return species
      end
    end
  end
  return nil
end

-- The sound of a species' feral voice, or nil without one.
function Species.voice(species)
  return species.feral_voice and "ao-" .. species.feral_voice
end

-- The sounds that play when the unit unit_name goes feral, in order: the
-- shared warning, then its species' voice if it has one.
function Species.feral_sounds(unit_name, all)
  local species = Species.by_unit(unit_name, all)
  local voice = species and Species.voice(species)
  if voice then
    return { Names.FERAL_STING, voice }
  end
  return { Names.FERAL_STING }
end

return Species
