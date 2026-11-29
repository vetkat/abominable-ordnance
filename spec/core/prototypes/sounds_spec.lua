local Balance = require("core.balance")
local Graphics = require("core.prototypes.graphics")
local Names = require("core.names")
local Sounds = require("core.prototypes.sounds")
local Species = require("core.species")
local Stubs = require("spec.support.stubs")

local AGGREGATION = { max_count = 2, remove = true, count_already_playing = true }

describe("the script sounds", function()
  local all = Stubs.by_name(Sounds.prototypes())

  it("build each sound from its files, with its volume and at most two at once", function()
    local want = {
      [Names.EGG_HATCH] = { "hatching", "egg-hatch", 4, Balance.sound.hatch },
      [Names.LARVA_BURST] = { "hatching", "larva-burst", 4, Balance.sound.burst },
      [Names.FERAL_STING] = { "feral", "feral-sting", 3, Balance.sound.feral },
      [Names.REMOTE_CLICK] = { "larva-flare", "larva-remote-click", 4, Balance.sound.click },
    }
    for _, species in ipairs(Species.ALL) do
      want["ao-feral-" .. species.name] =
        { "feral", "feral-" .. species.name, 3, Balance.sound.feral }
    end
    local count = 0
    for name, w in pairs(want) do
      local p = all["sound/" .. name]
      assert.truthy(p, name)
      assert.are.same(Graphics.sound(w[1], w[2], w[3], w[4]).variations, p.variations, name)
      assert.are.same(AGGREGATION, p.aggregation, name)
      count = count + 1
    end
    assert.are.equal(count, #Sounds.prototypes())
  end)

  it("lets players hear only the feral warning from further away", function()
    for key, p in pairs(all) do
      if p.name == Names.FERAL_STING then
        assert.are.equal(1.5, p.audible_distance_modifier)
        assert.are.equal(Balance.sound.feral_distance, p.audible_distance_modifier)
      else
        assert.is_nil(p.audible_distance_modifier, key)
      end
    end
  end)

  it("keep a number for each script sound volume", function()
    for _, key in ipairs({ "hatch", "burst", "feral", "click" }) do
      assert.are.equal("number", type(Balance.sound[key]), key)
    end
  end)
end)
