local Names = require("core.names")
local Species = require("core.species")

describe("the species table", function()
  it("gives the biter an orange tint and the spitter a green one", function()
    assert.are.same({ r = 1.00, g = 0.52, b = 0.10, a = 1 }, Species.ALL[1].tint)
    assert.are.same({ r = 0.45, g = 0.85, b = 0.20, a = 1 }, Species.ALL[2].tint)
  end)

  it("gives each species two slots", function()
    for _, species in ipairs(Species.ALL) do
      assert.are.equal(2, species.slots, species.name)
    end
  end)

  it("lists the biter first, then the spitter", function()
    assert.are.equal("biter", Species.ALL[1].name)
    assert.are.equal("spitter", Species.ALL[2].name)
  end)

  it("gives each species its own egg, feed, spawner and effect", function()
    local biter, spitter = Species.ALL[1], Species.ALL[2]
    assert.are.equal("ao-biter-egg", biter.egg)
    assert.are.equal("ao-monster-chow", biter.feed)
    assert.are.equal("biter-spawner", biter.spawner)
    assert.are.equal("ao-hatch-biter", biter.effect_id)
    assert.are.equal("ao-spitter-egg", spitter.egg)
    assert.are.equal("ao-spitter-chow", spitter.feed)
    assert.are.equal("spitter-spawner", spitter.spawner)
    assert.are.equal("ao-hatch-spitter", spitter.effect_id)
  end)

  it("lists only the species' own units", function()
    for _, species in ipairs(Species.ALL) do
      for _, unit in ipairs(species.units) do
        assert.truthy(unit[1]:find(species.name, 1, true), unit[1])
      end
    end
  end)

  it("finds a species by effect ID and by spawner", function()
    assert.are.equal("spitter", Species.by_effect_id("ao-hatch-spitter").name)
    assert.are.equal("biter", Species.by_spawner("biter-spawner").name)
    assert.is_nil(Species.by_effect_id("ao-probe"))
    assert.is_nil(Species.by_spawner("gleba-spawner"))
  end)

  it("finds the species of a unit, or nil", function()
    assert.are.equal("spitter", Species.by_unit("big-spitter").name)
    assert.are.equal("biter", Species.by_unit("small-biter").name)
    assert.is_nil(Species.by_unit("small-worm-turret"))
  end)

  it("plays the warning and then the voice of a feral monster", function()
    for _, species in ipairs(Species.ALL) do
      assert.are.equal("feral-" .. species.name, species.feral_voice)
      for _, unit in ipairs(species.units) do
        assert.are.same(
          { Names.FERAL_STING, "ao-feral-" .. species.name },
          Species.feral_sounds(unit[1])
        )
      end
    end
    assert.are.equal("ao-feral-biter", Species.voice(Species.ALL[1]))
    assert.is_nil(Species.voice({ name = "worm" }))
  end)

  it("plays only the warning for a unit with no voice", function()
    assert.are.same({ Names.FERAL_STING }, Species.feral_sounds("small-worm-turret"))
    assert.are.same(
      { Names.FERAL_STING },
      Species.feral_sounds("small-biter", { { name = "biter", units = { { "small-biter" } } } })
    )
  end)

  it("gives each species a larva", function()
    assert.are.equal("ao-biter-larva", Species.ALL[1].larva)
    assert.are.equal("ao-spitter-larva", Species.ALL[2].larva)
  end)
end)
