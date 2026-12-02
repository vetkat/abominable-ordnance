-- Checks on the locale files. In the game, all of these failures are
-- silent: a broken value shows as cut-off text, and a broken key shows as
-- the raw key.

local L = require("spec.support.locale")

local Common = require("core.prototypes.common")
local LauncherPrototypes = require("core.prototypes.launcher")
local Lifecycle = require("core.prototypes.lifecycle")
local Ordnance = require("core.prototypes.ordnance")
local Stasis = require("core.prototypes.stasis")
local Stubs = require("spec.support.stubs")

local SECTION = {
  item = "item-name",
  ammo = "item-name",
  gun = "item-name",
  capsule = "item-name",
  recipe = "recipe-name",
  technology = "technology-name",
  ["assembling-machine"] = "entity-name",
  ["artillery-turret"] = "entity-name",
  ["artillery-projectile"] = "entity-name",
  ["artillery-flare"] = "entity-name",
  ["ammo-category"] = "ammo-category-name",
  ["item-subgroup"] = "item-subgroup-name",
  ["item-group"] = "item-group-name",
  ["damage-type"] = "damage-type-name",
  shortcut = "shortcut-name",
}

local function read(path)
  local f = assert(io.open(path, "r"), "cannot open " .. path)
  local s = f:read("*a")
  f:close()
  return s
end

describe("the locale checks", function()
  it("accept sections, keys and comments", function()
    assert.are.same({}, L.problems("x.cfg", "; comment\n[a]\nk=v\n\n# also\n"))
  end)

  it("catch a semicolon in a value", function()
    assert.are.equal(1, #L.problems("x.cfg", "[a]\nk=one; two\n"))
  end)

  it("catch a key outside a section", function()
    assert.are.equal(1, #L.problems("x.cfg", "k=v\n"))
  end)

  it("catch a line that is not key=value", function()
    assert.are.equal(1, #L.problems("x.cfg", "[a]\njust text\n"))
  end)

  it("list the keys of a localised string", function()
    assert.are.same(
      { { "ao-name", "loaded-1" }, { "ao-species", "biter" }, { "ao-payload", "acid" } },
      L.keys({ "ao-name.loaded-1", { "ao-species.biter" }, "text", { "ao-payload.acid" } })
    )
  end)

  it("list no key for a plain string, which the game shows as text", function()
    assert.are.same({}, L.keys("ao-name.projectile"))
  end)

  it("read a value", function()
    assert.are.equal("v", L.value("[a]\nk=v\n", "a", "k"))
    assert.is_nil(L.value("[a]\nk=v\n", "b", "k"))
  end)
end)

describe("locale/en/locale.cfg", function()
  local text = read("locale/en/locale.cfg")

  it("names every prototype", function()
    local all = Lifecycle.prototypes(Stubs.lifecycle_opts(true))
    local ordnance, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
    for _, p in ipairs(ordnance) do
      all[#all + 1] = p
    end
    for _, p in ipairs(LauncherPrototypes.prototypes(Stubs.launcher_opts({ 0, 1, 2, 3 }))) do
      all[#all + 1] = p
    end
    Common.append(all, Stasis.prototypes(all, { Stasis.BASE, Stasis.CRYO }, loaded))
    for _, p in ipairs(all) do
      local section = SECTION[p.type]
      if p.localised_name then
        -- The game shows a plain string as it is, so it would hide a
        -- missing key.
        assert.are.equal("table", type(p.localised_name), p.name)
        for _, pair in ipairs(L.keys(p.localised_name)) do
          assert.truthy(L.value(text, pair[1], pair[2]), pair[1] .. "." .. pair[2])
        end
        if section then
          assert.is_nil(L.value(text, section, p.name), "unused " .. section .. "." .. p.name)
        end
      elseif section then
        local key = p.type == "technology" and (p.name:gsub("%-%d+$", "")) or p.name
        assert.truthy(L.value(text, section, key), section .. "." .. key)
      end
    end
  end)

  it("has no problems", function()
    assert.are.same({}, L.problems("locale/en/locale.cfg", text))
  end)

  it("names the mod with the title from info.json", function()
    local title = read("info.json"):match('"title"%s*:%s*"(.-)"')
    assert.are.equal(title, L.value(text, "mod-name", "abominable-ordnance"))
  end)

  it("describes the mod", function()
    assert.truthy(L.value(text, "mod-description", "abominable-ordnance"))
  end)
end)
