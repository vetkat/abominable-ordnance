-- The sounds that the script plays with surface.play_sound. This module
-- reads no game globals: only its parameters and other core modules.
local Balance = require("core.balance")
local Graphics = require("core.prototypes.graphics")
local Names = require("core.names")
local Species = require("core.species")

local Sounds = {}

-- A sound prototype of count variations from sound/<folder>/<stem>-<n>.ogg.
-- At most two copies play at the same time, so a stack of eggs that
-- hatches together does not make a wall of sound.
local function sound(name, folder, stem, count, volume)
  local p = Graphics.sound(folder, stem, count, volume)
  p.type = "sound"
  p.name = name
  p.aggregation = { max_count = 2, remove = true, count_already_playing = true }
  return p
end

function Sounds.prototypes()
  local v = Balance.sound
  local sting = sound(Names.FERAL_STING, "feral", "feral-sting", 3, v.feral)
  -- Players hear the warning from further away than the other sounds.
  sting.audible_distance_modifier = 1.5
  local out = {
    sound(Names.EGG_HATCH, "hatching", "egg-hatch", 4, v.hatch),
    sound(Names.LARVA_BURST, "hatching", "larva-burst", 4, v.burst),
    sting,
    sound(Names.REMOTE_CLICK, "larva-flare", "larva-remote-click", 4, v.click),
  }
  for _, species in ipairs(Species.ALL) do
    if species.feral_voice then
      out[#out + 1] = sound(Species.voice(species), "feral", "feral-" .. species.name, 3, v.feral)
    end
  end
  return out
end

return Sounds
