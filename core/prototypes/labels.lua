-- The localised names of the loaded larvae and what belongs to them. The
-- names come from patterns in the locale file, so a new loadout needs no
-- new line there. This module reads no game globals.
local Labels = {}

-- The name of every larva rocket projectile, as a fresh table.
function Labels.projectile()
  return { "ao-name.projectile" }
end

-- A localised string from a pattern of the locale section ao-name. The
-- pattern is the name of a family, such as "loaded" or "ward". The key is
-- the pattern and the number of payloads. The first parameter is the
-- species, with a capital letter when capital is true. One parameter
-- follows for each payload.
function Labels.loadout(pattern, species_name, loadout, capital)
  local section = capital and "ao-species-capital." or "ao-species."
  local out = { "ao-name." .. pattern .. "-" .. #loadout, { section .. species_name } }
  for _, payload in ipairs(loadout) do
    out[#out + 1] = { "ao-payload." .. payload }
  end
  return out
end

return Labels
