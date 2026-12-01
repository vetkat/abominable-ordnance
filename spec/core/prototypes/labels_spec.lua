local Labels = require("core.prototypes.labels")

describe("the built names", function()
  it("name a larva with one payload", function()
    assert.are.same(
      { "ao-name.loaded-1", { "ao-species-capital.biter" }, { "ao-payload.acid" } },
      Labels.loadout("loaded", "biter", { "acid" }, true)
    )
  end)

  it("name a recipe for two payloads in lower case", function()
    assert.are.same({
      "ao-name.load-2",
      { "ao-species.spitter" },
      { "ao-payload.grenade" },
      { "ao-payload.flame" },
    }, Labels.loadout("load", "spitter", { "grenade", "flame" }, false))
  end)

  it("name every projectile the same", function()
    assert.are.same({ "ao-name.projectile" }, Labels.projectile())
    assert.are_not.equal(Labels.projectile(), Labels.projectile())
  end)
end)
