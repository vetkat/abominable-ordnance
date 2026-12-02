local Balance = require("core.balance")
local Names = require("core.names")
local Payloads = require("core.payloads")
local Species = require("core.species")

local BITER, SPITTER = Species.ALL[1], Species.ALL[2]

describe("the payload table", function()
  it("lists the nine payloads, with their items", function()
    local items = {}
    for _, p in ipairs(Payloads.ALL) do
      items[p.name] = p.item
    end
    assert.are.same({
      explosive = "explosive-rocket",
      grenade = "grenade",
      cluster = "cluster-grenade",
      atomic = "atomic-bomb",
      acid = "sulfuric-acid-barrel",
      poison = "poison-capsule",
      slowdown = "slowdown-capsule",
      flame = "flamethrower-ammo",
      tesla = "tesla-ammo",
    }, items)
  end)
end)

describe("the target rules", function()
  it("let explosive hurt every class", function()
    for _, class in ipairs(Payloads.CLASSES) do
      assert.is_true(Payloads.hits("explosive", class), class)
    end
  end)

  it("let poison hurt creatures and plants only", function()
    assert.is_true(Payloads.hits("poison", "creature"))
    assert.is_true(Payloads.hits("poison", "plant"))
    assert.is_false(Payloads.hits("poison", "rock"))
    assert.is_false(Payloads.hits("poison", "building"))
  end)

  it("let acid hurt everything except rocks", function()
    assert.is_true(Payloads.hits("acid", "creature"))
    assert.is_true(Payloads.hits("acid", "plant"))
    assert.is_true(Payloads.hits("acid", "building"))
    assert.is_false(Payloads.hits("acid", "rock"))
  end)

  it("split the organic class into creatures and plants", function()
    assert.are.same({ "creature", "plant", "rock", "building" }, Payloads.CLASSES)
    assert.is_true(Payloads.hits("poison", "creature"))
    assert.is_true(Payloads.hits("poison", "plant"))
    assert.is_false(Payloads.hits("poison", "building"))
    assert.is_false(Payloads.hits("acid", "rock"))
    assert.is_true(Payloads.hits("cluster_blast", "plant"))
    assert.is_false(Payloads.hits("poison", "organic"))
  end)

  it("hurt nothing for an unknown payload or class", function()
    assert.is_false(Payloads.hits("glitter", "creature"))
    assert.is_false(Payloads.hits("explosive", "cloud"))
  end)

  it("give each payload its own damage type", function()
    assert.are.equal("explosion", Payloads.damage_type("explosive"))
    assert.are.equal("acid", Payloads.damage_type("acid"))
    assert.are.equal("poison", Payloads.damage_type("poison"))
    assert.is_nil(Payloads.damage_type("glitter"))
  end)
end)

describe("the payload numbers", function()
  it("all live in Balance.payload_damage", function()
    local d = Balance.payload_damage
    for _, name in ipairs({ "explosive", "poison", "acid", "trail" }) do
      assert.is_number(d[name].damage, name)
      assert.is_number(d[name].radius, name)
    end
    assert.is_number(d.poison.ticks)
    assert.is_number(d.acid.ticks)
    local keys =
      { "hazard_interval", "hazard_hits", "hazard_visits", "detonation_batch", "beam_ticks" }
    for _, key in ipairs(keys) do
      assert.is_number(d[key], key)
    end
  end)

  it("hold every key that a death reads", function()
    local d = Balance.payload_damage
    -- The keys that Payloads.on_death reads for each field of a death.
    local reads = {
      hit = { "damage", "radius" },
      slow = { "radius" },
      ignite = { "radius", "trees" },
      scatter = { "ring" },
    }
    local function check(record, keys, label)
      assert.is_table(record, label)
      for _, key in ipairs(keys) do
        assert.is_number(record[key], label .. "." .. key)
      end
    end
    for _, list in ipairs({ Payloads.ALL, Payloads.EFFECTS }) do
      for _, payload in ipairs(list) do
        local death = payload.death
        for field, keys in pairs(reads) do
          if death[field] then
            check(d[payload.name], keys, payload.name)
          end
        end
        if death.hazard then
          local hazard = death.hazard == true and payload.name or death.hazard
          check(d[hazard], { "ticks" }, hazard)
        end
        if death.fallback then
          check(d[death.fallback], { "damage", "radius" }, death.fallback)
        end
      end
    end
  end)

  it("come from Payloads.numbers by payload name", function()
    assert.are.equal(Balance.payload_damage.acid, Payloads.numbers("acid"))
    assert.is_nil(Payloads.numbers("glitter"))
    assert.is_nil(Payloads.numbers("hazard_hits"))
  end)
end)

describe("the death plans", function()
  local p = { x = 10, y = 20 }
  local function all()
    return true
  end

  it("show an explosion and deal one hit for an explosive payload", function()
    assert.are.same({
      {
        payload = "explosive",
        entities = { { name = "big-explosion", position = p } },
        hit = { damage = 150, radius = 4 },
      },
    }, Payloads.on_death({ "explosive" }, p, all))
  end)

  it("leave a cloud look-alike and a hazard for a poison payload", function()
    assert.are.same({
      {
        payload = "poison",
        entities = { { name = "ao-poison-cloud", position = p } },
        hazard = { ticks = 1200, payload = "poison" },
      },
    }, Payloads.on_death({ "poison" }, p, all))
  end)

  it("spread five pool look-alikes with one hazard for an acid payload", function()
    local d = Balance.acid_spread
    local plan = Payloads.on_death({ "acid" }, p, all)[1]
    assert.are.equal("acid", plan.payload)
    assert.is_nil(plan.hit)
    assert.are.same({ ticks = 900, payload = "acid" }, plan.hazard)
    local spots = {}
    for _, e in ipairs(plan.entities) do
      assert.are.equal("ao-acid-pool", e.name)
      spots[#spots + 1] = (e.position.x - 10) / d .. "," .. (e.position.y - 20) / d
    end
    table.sort(spots)
    assert.are.same({ "-1,0", "0,-1", "0,0", "0,1", "1,0" }, spots)
  end)

  it("keep the hazard when the look-alike's prototype is missing", function()
    local function none()
      return false
    end
    local plan = Payloads.on_death({ "poison" }, p, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ ticks = 1200, payload = "poison" }, plan.hazard)
  end)

  it("give each entity its own position table", function()
    local entity = Payloads.on_death({ "explosive" }, p, all)[1].entities[1]
    assert.are_not.equal(p, entity.position)
  end)

  it("skip an unknown payload", function()
    assert.are.same({}, Payloads.on_death({ "glitter" }, p, all))
  end)

  it("keep the hit when the explosion's prototype is missing", function()
    local function no_explosion(name)
      return name ~= "big-explosion"
    end
    local plan = Payloads.on_death({ "explosive" }, p, no_explosion)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 150, radius = 4 }, plan.hit)
  end)

  it("give one plan per payload, in order", function()
    local plans = Payloads.on_death({ "poison", "explosive" }, p, all)
    assert.are.same({ "poison", "explosive" }, { plans[1].payload, plans[2].payload })
  end)

  it("give acid a live trail", function()
    local live = Payloads.live({ "acid" })
    assert.are.same({
      { payload = "acid", kind = "hit", lookalike = "ao-acid-puddle", balance_key = "trail" },
    }, live)
  end)

  it("give poison a live aura", function()
    local live = Payloads.live({ "poison" })
    assert.are.same({
      { payload = "poison", kind = "hit", lookalike = "ao-poison-puff", balance_key = "aura" },
    }, live)
  end)

  it("list the live effects in the order of the payloads", function()
    local live = Payloads.live({ "explosive", "poison", "acid" })
    assert.are.same({ "poison", "acid" }, { live[1].payload, live[2].payload })
  end)

  it("give no live effect to explosive or an unknown payload", function()
    assert.are.same({}, Payloads.live({ "explosive" }))
    assert.are.same({}, Payloads.live({ "glitter" }))
  end)

  it("give the aura 3 damage in radius 3, at most 8 targets", function()
    assert.are.same({ damage = 3, radius = 3, max_targets = 8 }, Balance.payload_damage.aura)
  end)

  it("give only acid a sticker", function()
    assert.are.equal("acid-sticker-big", Payloads.sticker("acid"))
    assert.is_nil(Payloads.sticker("poison"))
    assert.is_nil(Payloads.sticker("glitter"))
  end)
end)

describe("the blast payloads", function()
  local exists = function()
    return true
  end

  it("let grenade, cluster and cluster_blast hurt every class", function()
    for _, name in ipairs({ "grenade", "cluster", "cluster_blast" }) do
      for _, class in ipairs(Payloads.CLASSES) do
        assert.is_true(Payloads.hits(name, class))
      end
      assert.are.equal("explosion", Payloads.damage_type(name))
    end
  end)

  it("keep cluster_blast out of the payloads a larva carries", function()
    for _, p in ipairs(Payloads.ALL) do
      assert.are_not.equal("cluster_blast", p.name)
    end
    assert.is_nil(Payloads.decode("ao-hatch-biter-cluster_blast"))
  end)

  it("give the numbers of the spec", function()
    assert.are.same({ damage = 60, radius = 6.5 }, Payloads.numbers("grenade"))
    assert.are.same({ ring = 4 }, Payloads.numbers("cluster"))
    assert.are.same({ damage = 35, radius = 6.5 }, Payloads.numbers("cluster_blast"))
  end)

  it("show the grenade look-alike and deal one hit for a grenade", function()
    local plan = Payloads.on_death({ "grenade" }, { x = 10, y = 20 }, exists)[1]
    assert.are.same(
      { { name = Names.GRENADE_BLAST, position = { x = 10, y = 20 } } },
      plan.entities
    )
    assert.are.same({ damage = 60, radius = 6.5 }, plan.hit)
    assert.is_nil(plan.scatter)
  end)

  it("scatter seven cluster_blast detonations for a cluster", function()
    local plan = Payloads.on_death({ "cluster" }, { x = 10, y = 20 }, exists)[1]
    assert.are.same({}, plan.entities)
    assert.is_nil(plan.hit)
    assert.are.equal("cluster_blast", plan.scatter.payload)
    local h = 4 * 0.8660254
    assert.are.same({
      { x = 10, y = 20 },
      { x = 14, y = 20 },
      { x = 12, y = 20 + h },
      { x = 8, y = 20 + h },
      { x = 6, y = 20 },
      { x = 8, y = 20 - h },
      { x = 12, y = 20 - h },
    }, plan.scatter.positions)
  end)

  it("give a cluster_blast one hit and no scatter", function()
    local plan = Payloads.on_death({ "cluster_blast" }, { x = 0, y = 0 }, exists)[1]
    assert.are.same({ damage = 35, radius = 6.5 }, plan.hit)
    assert.is_nil(plan.scatter)
  end)

  it("keep the grenade hit when the look-alike is missing", function()
    local none = function()
      return false
    end
    local plan = Payloads.on_death({ "grenade" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 60, radius = 6.5 }, plan.hit)
  end)

  it("give grenade and cluster no live effect and no sticker", function()
    assert.are.same({}, Payloads.live({ "grenade", "cluster" }))
    assert.is_nil(Payloads.sticker("grenade"))
    assert.is_nil(Payloads.sticker("cluster_blast"))
  end)

  it("name the technology of each payload", function()
    local tech = {}
    for _, p in ipairs(Payloads.ALL) do
      tech[p.name] = p.tech
    end
    assert.are.same({
      explosive = Names.ORDNANCE_TECH,
      acid = Names.ORDNANCE_TECH,
      poison = Names.ORDNANCE_TECH,
      grenade = Names.MORE_TECH,
      cluster = Names.MORE_TECH,
      atomic = Names.NUCLEAR_TECH,
      slowdown = Names.MORE_TECH,
      flame = Names.MORE_TECH,
      tesla = Names.MORE_TECH,
    }, tech)
  end)
end)

describe("the payloads to leave out", function()
  it("leave out a payload whose item does not exist", function()
    local left = Payloads.left_out(function(name)
      return name ~= "grenade"
    end)
    assert.are.same({ grenade = true }, left)
  end)

  it("leave out tesla when its mod is missing though its item exists", function()
    local left = Payloads.left_out(function()
      return true
    end, function(name)
      return name ~= "space-age"
    end)
    assert.are.same({ tesla = true }, left)
  end)

  it("keep tesla when its item and its mod exist", function()
    local left = Payloads.left_out(function()
      return true
    end, function()
      return true
    end)
    assert.are.same({}, left)
  end)

  it("count every mod as loaded when no mod check is given", function()
    local left = Payloads.left_out(function()
      return true
    end)
    assert.are.same({}, left)
  end)

  it("never leave out the acid barrel", function()
    local left = Payloads.left_out(function()
      return false
    end)
    assert.is_nil(left.acid)
    assert.is_true(left.explosive)
  end)
end)

describe("the gland payloads", function()
  local exists = function()
    return true
  end

  it("list nine payloads in the order of the spec", function()
    local names = {}
    for _, p in ipairs(Payloads.ALL) do
      names[#names + 1] = p.name
    end
    assert.are.same({
      "explosive",
      "grenade",
      "cluster",
      "atomic",
      "acid",
      "poison",
      "slowdown",
      "flame",
      "tesla",
    }, names)
  end)

  it("hurt the classes of the spec", function()
    local rule = {
      explosive = { creature = true, plant = true, rock = true, building = true },
      grenade = { creature = true, plant = true, rock = true, building = true },
      cluster = { creature = true, plant = true, rock = true, building = true },
      cluster_blast = { creature = true, plant = true, rock = true, building = true },
      atomic = { creature = true, plant = true, rock = true, building = true },
      acid = { creature = true, plant = true, building = true },
      flame = { creature = true, plant = true, building = true },
      poison = { creature = true, plant = true },
      tesla = { creature = true },
      slowdown = {},
    }
    for name, classes in pairs(rule) do
      for _, class in ipairs(Payloads.CLASSES) do
        assert.are.equal(classes[class] == true, Payloads.hits(name, class), name .. " " .. class)
      end
    end
  end)

  it("give flame and tesla their damage types, and slowdown none", function()
    assert.are.equal("fire", Payloads.damage_type("flame"))
    assert.are.equal("electric", Payloads.damage_type("tesla"))
    assert.is_nil(Payloads.damage_type("slowdown"))
  end)

  it("say that only slowdown slows", function()
    assert.is_true(Payloads.slows("slowdown"))
    assert.is_false(Payloads.slows("acid"))
    assert.is_false(Payloads.slows("no-such-payload"))
  end)

  it("give each live effect its kind", function()
    local kinds = {}
    for _, name in ipairs({ "acid", "poison", "slowdown", "flame", "tesla" }) do
      local live = Payloads.live({ name })
      assert.are.equal(name, live[1].payload)
      kinds[name] = live[1].kind
    end
    assert.are.same(
      { acid = "hit", poison = "hit", slowdown = "slow", flame = "hit", tesla = "arc" },
      kinds
    )
  end)

  it("give the flame trail and the slowdown aura a look-alike, and the arc none", function()
    assert.are.equal(Names.FLAME_TRAIL, Payloads.live({ "flame" })[1].lookalike)
    assert.are.equal(Names.SLOW_PUFF, Payloads.live({ "slowdown" })[1].lookalike)
    assert.is_nil(Payloads.live({ "tesla" })[1].lookalike)
  end)

  it("slow in 9 tiles, at most 50 targets, when a slowdown monster dies", function()
    local plan = Payloads.on_death({ "slowdown" }, { x = 1, y = 2 }, exists)[1]
    assert.are.same({ { name = Names.SLOW_BURST, position = { x = 1, y = 2 } } }, plan.entities)
    assert.are.same({ radius = 9, limit = 50 }, plan.slow)
    assert.is_nil(plan.hit)
    assert.is_nil(plan.hazard)
  end)

  it("spread five flames with a hazard and a tree fire when a flame monster dies", function()
    local plan = Payloads.on_death({ "flame" }, { x = 0, y = 0 }, exists)[1]
    assert.are.equal(5, #plan.entities)
    assert.are.equal(Names.FLAME, plan.entities[1].name)
    assert.are.same({ ticks = 600, payload = "flame" }, plan.hazard)
    assert.are.same({ radius = 3, trees = 10, entity = Names.TREE_FIRE }, plan.ignite)
  end)

  it("keep the flame hazard and drop the tree fire when its prototype is missing", function()
    local none = function()
      return false
    end
    local plan = Payloads.on_death({ "flame" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ ticks = 600, payload = "flame" }, plan.hazard)
    assert.is_nil(plan.ignite)
  end)

  it("hit at most 10 creatures with beams when a tesla monster dies", function()
    local plan = Payloads.on_death({ "tesla" }, { x = 0, y = 0 }, exists)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 120, radius = 8, limit = 10 }, plan.hit)
    assert.is_true(plan.beams)
  end)

  it("give the earlier plans no new field", function()
    for _, name in ipairs({ "explosive", "grenade", "acid", "poison" }) do
      local plan = Payloads.on_death({ name }, { x = 0, y = 0 }, exists)[1]
      assert.is_nil(plan.slow)
      assert.is_nil(plan.ignite)
      assert.is_nil(plan.beams)
    end
  end)

  it("give only acid a hazard sticker", function()
    assert.are.equal("acid-sticker-big", Payloads.sticker("acid"))
    assert.is_nil(Payloads.sticker("slowdown"))
    assert.is_nil(Payloads.sticker("flame"))
  end)
end)

describe("the live effects of a loadout", function()
  it("return every live effect, in the order of the payloads", function()
    assert.are.same({
      { payload = "acid", kind = "hit", lookalike = Names.PUDDLE, balance_key = "trail" },
      {
        payload = "flame",
        kind = "hit",
        lookalike = Names.FLAME_TRAIL,
        balance_key = "fire_trail",
      },
    }, Payloads.live({ "acid", "flame" }))
  end)

  it("skip a payload with no live effect and an unknown one", function()
    local live = Payloads.live({ "explosive", "glitter", "tesla" })
    assert.are.equal(1, #live)
    assert.are.same({ payload = "tesla", kind = "arc", balance_key = "arc" }, live[1])
  end)

  it("return an empty list when nothing acts", function()
    assert.are.same({}, Payloads.live({}))
  end)

  it("say if a monster joins the live pass", function()
    assert.is_true(Payloads.has_live({ "grenade", "poison" }))
    assert.is_false(Payloads.has_live({ "grenade" }))
    assert.is_false(Payloads.has_live({ "glitter" }))
    assert.is_false(Payloads.has_live({}))
  end)

  it("return a list that the caller can change safely", function()
    local first = Payloads.live({ "acid" })
    first[1].kind = "changed"
    assert.are.equal("hit", Payloads.live({ "acid" })[1].kind)
  end)
end)

describe("the loadouts", function()
  local function keys(slots)
    local out = {}
    for _, loadout in ipairs(Payloads.loadouts(slots)) do
      out[#out + 1] = Payloads.key(loadout)
    end
    return out
  end

  it("give each payload its kind", function()
    local kinds = {}
    for _, p in ipairs(Payloads.ALL) do
      kinds[p.name] = p.kind
    end
    assert.are.same({
      explosive = "blast",
      grenade = "blast",
      cluster = "blast",
      atomic = "blast",
      acid = "gland",
      poison = "gland",
      slowdown = "gland",
      flame = "gland",
      tesla = "gland",
    }, kinds)
  end)

  it("list one loadout for each payload with one slot", function()
    assert.are.same({
      "explosive",
      "grenade",
      "cluster",
      "atomic",
      "acid",
      "poison",
      "slowdown",
      "flame",
      "tesla",
    }, keys(1))
    assert.are.same({}, keys(0))
  end)

  it("list the single loadouts, then the double ones, with two slots", function()
    local k = keys(2)
    assert.are.equal(39, #k)
    assert.are.equal("tesla", k[9])
    assert.are.equal("explosive-acid", k[10])
    assert.are.equal("explosive-tesla", k[14])
    assert.are.equal("cluster-tesla", k[24])
    assert.are.equal("atomic-acid", k[25])
    assert.are.equal("atomic-tesla", k[29])
    assert.are.equal("acid-poison", k[30])
    assert.are.equal("flame-tesla", k[39])
  end)

  it("put only a later gland payload in the second slot", function()
    local index, kind = {}, {}
    for i, p in ipairs(Payloads.ALL) do
      index[p.name], kind[p.name] = i, p.kind
    end
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      if loadout[2] then
        assert.are.equal("gland", kind[loadout[2]], Payloads.key(loadout))
        assert.is_true(index[loadout[1]] < index[loadout[2]], Payloads.key(loadout))
      end
    end
  end)

  it("leave out each loadout with a payload that is left out", function()
    local function present(slots)
      local out = {}
      for _, loadout in ipairs(Payloads.loadouts(slots)) do
        if Payloads.present(loadout, { tesla = true }) then
          out[#out + 1] = loadout
        end
      end
      return out
    end
    assert.are.equal(30, #present(2))
    for _, loadout in ipairs(present(2)) do
      assert.is_nil(Payloads.key(loadout):find("tesla", 1, true))
    end
    assert.are.equal(8, #present(1))
    assert.is_false(Payloads.present({ "acid", "tesla" }, { tesla = true }))
    assert.is_true(Payloads.present({ "acid", "flame" }, { tesla = true }))
    assert.is_true(Payloads.present({ "acid" }, {}))
  end)

  it("copy a loadout into a new table", function()
    local loadout = { "acid", "flame" }
    local copy = Payloads.copy(loadout)
    assert.are.same(loadout, copy)
    assert.are_not.equal(loadout, copy)
  end)

  it("keep the names of version 1 for one payload", function()
    assert.are.equal("ao-biter-larva-explosive", Payloads.loaded_name(BITER, { "explosive" }))
    assert.are.equal("ao-load-spitter-acid", Payloads.load_recipe(SPITTER, { "acid" }))
    assert.are.equal("ao-hatch-biter-poison", Payloads.effect_id(BITER, { "poison" }))
    assert.are.equal("ao-land-biter-poison", Payloads.land_id(BITER, { "poison" }))
    assert.are.equal(
      "ao-larva-projectile-spitter-acid",
      Payloads.projectile_name(SPITTER, { "acid" })
    )
  end)

  it("join the payloads of a loadout with a hyphen", function()
    local loadout = { "grenade", "flame" }
    assert.are.equal("grenade-flame", Payloads.key(loadout))
    assert.are.equal("ao-biter-larva-grenade-flame", Payloads.loaded_name(BITER, loadout))
    assert.are.equal("ao-load-biter-grenade-flame", Payloads.load_recipe(BITER, loadout))
  end)

  it("decode both effect IDs of every loadout to its species and loadout", function()
    for _, species in ipairs(Species.ALL) do
      for _, loadout in ipairs(Payloads.loadouts(2)) do
        local s, l = Payloads.decode(Payloads.effect_id(species, loadout))
        assert.are.equal(species, s)
        assert.are.same(loadout, l)
        s, l = Payloads.decode_land(Payloads.land_id(species, loadout))
        assert.are.equal(species, s)
        assert.are.same(loadout, l)
      end
    end
  end)

  it("decode no ID that is not a loadout", function()
    for _, id in ipairs({
      "ao-hatch-biter-acid-acid",
      "ao-hatch-biter-poison-acid",
      "ao-hatch-biter-explosive-grenade",
      "ao-hatch-biter-acid-poison-flame",
      "ao-hatch-biter-",
      "ao-hatch-worm-acid",
    }) do
      assert.is_nil(Payloads.decode(id), id)
      assert.is_nil(Payloads.decode_land((id:gsub("hatch", "land"))), id)
    end
  end)

  it("decode only the IDs of its own kind", function()
    assert.is_nil(Payloads.decode_land("ao-hatch-biter-acid-flame"))
    assert.is_nil(Payloads.decode("ao-land-biter-acid-flame"))
  end)

  it("give a loadout the research that unlocks its recipe", function()
    assert.are.equal(Names.ORDNANCE_TECH, Payloads.tech({ "acid" }))
    assert.are.equal(Names.MORE_TECH, Payloads.tech({ "flame" }))
    assert.are.equal(Names.ORIFICES_TECH, Payloads.tech({ "explosive", "acid" }))
    assert.are.equal("ao-expand-orifices-1", Names.ORIFICES_TECH)
  end)

  it("give no research to an empty loadout or an unknown payload", function()
    assert.is_nil(Payloads.tech({}))
    assert.is_nil(Payloads.tech({ "glitter" }))
  end)

  it("list the items and the icons of a loadout", function()
    assert.are.same({ "grenade", "sulfuric-acid-barrel" }, Payloads.items({ "grenade", "acid" }))
    assert.are.same({
      "__base__/graphics/icons/grenade.png",
      "__base__/graphics/icons/fluid/sulfuric-acid.png",
    }, Payloads.icons({ "grenade", "acid" }))
  end)

  it("skip an unknown payload in the items and the icons", function()
    assert.are.same({ "grenade" }, Payloads.items({ "glitter", "grenade" }))
    assert.are.same(
      { "__base__/graphics/icons/grenade.png" },
      Payloads.icons({ "grenade", "glitter" })
    )
    assert.are.same({}, Payloads.items({}))
  end)
end)

describe("the atomic payload", function()
  local exists = function()
    return true
  end
  local function without(...)
    local gone = {}
    for _, name in ipairs({ ... }) do
      gone[name] = true
    end
    return function(name)
      return not gone[name]
    end
  end

  it("is a blast payload that hurts every class", function()
    for _, class in ipairs(Payloads.CLASSES) do
      assert.is_true(Payloads.hits("atomic", class), class)
    end
    assert.are.equal("explosion", Payloads.damage_type("atomic"))
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      assert.are_not.equal("atomic", loadout[2])
    end
  end)

  it("has no live effect", function()
    assert.are.same({}, Payloads.live({ "atomic" }))
    assert.is_false(Payloads.has_live({ "atomic" }))
    assert.is_true(Payloads.has_live({ "atomic", "acid" }))
  end)

  it("glows, alone and with a second payload", function()
    assert.is_true(Payloads.glows({ "atomic" }))
    assert.is_true(Payloads.glows({ "atomic", "poison" }))
    assert.is_false(Payloads.glows({ "explosive", "poison" }))
    assert.is_false(Payloads.glows({}))
  end)

  it("waits in a queue of its own", function()
    assert.is_true(Payloads.own_queue("atomic"))
    assert.is_false(Payloads.own_queue("grenade"))
    assert.is_false(Payloads.own_queue("fallout"))
    assert.is_false(Payloads.own_queue("glitter"))
  end)

  it("gives every loadout with an atomic bomb to Nuclear payload", function()
    assert.are.equal("ao-nuclear-payload", Names.NUCLEAR_TECH)
    assert.are.equal(Names.NUCLEAR_TECH, Payloads.tech({ "atomic" }))
    assert.are.equal(Names.NUCLEAR_TECH, Payloads.tech({ "atomic", "acid" }))
    assert.are.equal(Names.ORIFICES_TECH, Payloads.tech({ "explosive", "acid" }))
    assert.are.equal(Names.MORE_TECH, Payloads.tech({ "grenade" }))
    assert.is_nil(Payloads.tech({}))
    assert.is_nil(Payloads.tech({ "glitter" }))
  end)

  it("fires the vanilla rocket and starts a fallout when it dies", function()
    local plan = Payloads.on_death({ "atomic" }, { x = 1, y = 2 }, exists)[1]
    assert.are.same({ name = "atomic-rocket", speed = 1 }, plan.projectile)
    assert.are.same({ ticks = 10800, payload = "fallout" }, plan.hazard)
    assert.are.same({}, plan.entities)
    assert.is_nil(plan.hit)
  end)

  it("deals one hit with a picture when the rocket is gone", function()
    local plan = Payloads.on_death({ "atomic" }, { x = 1, y = 2 }, without("atomic-rocket"))[1]
    assert.is_nil(plan.projectile)
    assert.are.same({ damage = 400, radius = 12 }, plan.hit)
    assert.are.same({ { name = "nuke-explosion", position = { x = 1, y = 2 } } }, plan.entities)
    assert.are.same({ ticks = 10800, payload = "fallout" }, plan.hazard)
  end)

  it("still deals the hit when the picture is gone too", function()
    local none = without("atomic-rocket", "nuke-explosion")
    local plan = Payloads.on_death({ "atomic" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 400, radius = 12 }, plan.hit)
  end)

  it("gives no other plan a projectile", function()
    for _, payload in ipairs(Payloads.ALL) do
      if payload.name ~= "atomic" then
        local plan = Payloads.on_death({ payload.name }, { x = 0, y = 0 }, exists)[1]
        assert.is_nil(plan.projectile, payload.name)
      end
    end
  end)

  it("keeps its numbers in the balance table", function()
    assert.is_nil(Balance.payload_damage.atomic)
    assert.are.equal(30, Balance.atomic.gap)
    assert.are.same({ count = 1000, time = 45 }, Balance.nuclear_research)
  end)
end)

describe("the fallout", function()
  it("hurts creatures and plants only, with its own damage type", function()
    assert.is_true(Payloads.hits("fallout", "creature"))
    assert.is_true(Payloads.hits("fallout", "plant"))
    assert.is_false(Payloads.hits("fallout", "rock"))
    assert.is_false(Payloads.hits("fallout", "building"))
    assert.are.equal("ao-fallout", Payloads.damage_type("fallout"))
    assert.are.same({ damage = 20, radius = 12, ticks = 10800 }, Payloads.numbers("fallout"))
  end)

  it("is no payload of a larva", function()
    assert.is_nil(Payloads.decode("ao-hatch-biter-fallout"))
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      assert.is_nil(Payloads.key(loadout):find("fallout", 1, true))
    end
  end)

  it("names the payload of each hazard plan", function()
    local exists = function()
      return true
    end
    for _, name in ipairs({ "acid", "poison", "flame" }) do
      local plan = Payloads.on_death({ name }, { x = 0, y = 0 }, exists)[1]
      assert.are.equal(name, plan.hazard.payload)
    end
  end)
end)
