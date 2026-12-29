local Balance = require("core.balance")
local Graphics = require("core.prototypes.graphics")
local Lifecycle = require("core.prototypes.lifecycle")
local Names = require("core.names")
local Ordnance = require("core.prototypes.ordnance")
local Payloads = require("core.payloads")
local Species = require("core.species")
local Stubs = require("spec.support.stubs")

local function build()
  return Stubs.by_name((Ordnance.prototypes(Stubs.ordnance_opts())))
end

describe("the ordnance prototypes", function()
  local function icon(file)
    return { { icon = Graphics.icon_path(file), icon_size = 64 } }
  end

  local function assert_no_tint(value)
    if type(value) == "table" then
      assert.is_nil(value.tint)
      for _, v in pairs(value) do
        assert_no_tint(v)
      end
    end
  end

  it("give the incubator and the chamber their art at 4x4", function()
    local all = build()
    local incubator = all["assembling-machine/" .. Names.INCUBATOR]
    local chamber = all["assembling-machine/" .. Names.CHAMBER]
    assert.are.same(Graphics.machine("incubator", 4), incubator.graphics_set)
    assert.are.same(Graphics.machine("loading-chamber", 4), chamber.graphics_set)
    for _, m in ipairs({ incubator, chamber }) do
      assert.are.same({ { -2, -2 }, { 2, 2 } }, m.selection_box)
      assert_no_tint(m.graphics_set)
    end
    assert.are.same(icon("incubator.png"), all["item/" .. Names.INCUBATOR].icons)
    assert.are.same(icon("loading-chamber.png"), all["item/" .. Names.CHAMBER].icons)
  end)

  it("give the incubator its own sound and remnants", function()
    local all = build()
    local incubator = all["assembling-machine/" .. Names.INCUBATOR]
    assert.are.same(Graphics.machine_sound("incubator"), incubator.working_sound)
    assert.are.equal("ao-incubator-remnants", incubator.corpse)
    assert.are.same(Graphics.remnants("incubator"), all["corpse/ao-incubator-remnants"])
  end)

  it("return a record for each loaded larva, in build order", function()
    local _, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
    assert.are.equal(78, #loaded)
    assert.are.same(
      { name = "ao-biter-larva-explosive", species = "biter", loadout = { "explosive" } },
      loaded[1]
    )
    assert.are.equal("ao-spitter-larva-flame-tesla", loaded[78].name)
  end)

  it("give every larva and loaded larva the sounds of its group, and the casing none", function()
    local all = build()
    local check = Stubs.assert_item_sounds
    for _, species in ipairs(Species.ALL) do
      check(all["item/" .. species.larva], "larva")
      for _, payload in ipairs(Payloads.ALL) do
        check(all["ammo/" .. Payloads.loaded_name(species, { payload.name })], "loaded-larva")
      end
    end
    assert.is_nil(all["item/" .. Names.CASING].pick_sound)
  end)

  it("name no vanilla corpse for the three machines", function()
    local all = {}
    for _, p in ipairs((Ordnance.prototypes(Stubs.ordnance_opts()))) do
      all[#all + 1] = p
    end
    for _, p in ipairs(Lifecycle.prototypes(Stubs.lifecycle_opts(true))) do
      all[#all + 1] = p
    end
    for _, p in ipairs(all) do
      if p.corpse then
        assert.truthy(p.corpse:find("^ao%-"), p.name .. " leaves " .. p.corpse)
      end
    end
  end)

  it("keep the incubator and the chamber off Aquilo only with space travel", function()
    local opts = Stubs.ordnance_opts()
    opts.space_travel = true
    local all = Stubs.by_name((Ordnance.prototypes(opts)))
    for _, name in ipairs({ Names.INCUBATOR, Names.CHAMBER }) do
      assert.are.same(
        { { property = "pressure", min = 400 } },
        all["assembling-machine/" .. name].surface_conditions
      )
      assert.is_nil(build()["assembling-machine/" .. name].surface_conditions)
    end
  end)

  it("give the chamber its own sound and remnants", function()
    local all = build()
    local chamber = all["assembling-machine/" .. Names.CHAMBER]
    assert.are.same(Graphics.machine_sound("loading-chamber"), chamber.working_sound)
    assert.are.equal("ao-loading-chamber-remnants", chamber.corpse)
    assert.are.same(Graphics.remnants("loading-chamber"), all["corpse/ao-loading-chamber-remnants"])
  end)

  it("give each larva its own icon with no tint", function()
    local all = build()
    for _, species in ipairs(Species.ALL) do
      assert.are.same(icon("larva-" .. species.name .. ".png"), all["item/" .. species.larva].icons)
    end
  end)

  it("give each loaded larva the tinted rocket and its payload badge", function()
    local all = build()
    for _, species in ipairs(Species.ALL) do
      for _, payload in ipairs(Payloads.ALL) do
        local item = all["ammo/" .. Payloads.loaded_name(species, { payload.name })]
        assert.are.same(Graphics.loaded_larva(species, { payload.icon }), item.icons)
      end
    end
  end)

  it("give the casing the empty rocket", function()
    assert.are.same(icon("larva-rocket-base.png"), build()["item/" .. Names.CASING].icons)
  end)

  it("give Ordnance loading its 256 px icon", function()
    assert.are.same(
      { { icon = Graphics.tech_path("ordnance-loading.png"), icon_size = 256 } },
      build()["technology/" .. Names.ORDNANCE_TECH].icons
    )
  end)

  it("give each later loading research that art with a mark of its own", function()
    local by_name = build()
    local art = { icon = Graphics.tech_path("ordnance-loading.png"), icon_size = 256 }
    local marks = {
      [Names.MORE_TECH] = Graphics.item_mark("__base__/graphics/icons/grenade.png"),
      [Names.ORIFICES_TECH] = Graphics.capacity_mark(),
      [Names.NUCLEAR_TECH] = Graphics.item_mark("__base__/graphics/icons/atomic-bomb.png"),
    }
    for name, mark in pairs(marks) do
      assert.are.same({ art, mark }, by_name["technology/" .. name].icons, name)
    end
  end)

  it("make larvae that hatch one monster each, with the egg's effect", function()
    local larva = build()["item/ao-biter-larva"]
    assert.are.equal(20, larva.stack_size)
    assert.are.equal(10 * 60 * 60, larva.spoil_ticks)
    local result = larva.spoil_to_trigger_result
    assert.are.equal(1, result.items_per_trigger)
    local effect = result.trigger.action_delivery.source_effects[1]
    assert.are.equal("ao-hatch-biter", effect.effect_id)
  end)

  it("incubate 10 eggs into 1 fresh larva", function()
    local r = build()["recipe/ao-incubate-spitter"]
    assert.are.same({ "ao-incubation" }, r.categories)
    assert.are.same({ type = "item", name = "ao-spitter-egg", amount = 10 }, r.ingredients[1])
    local result = r.results[1]
    assert.are.equal("ao-spitter-larva", result.name)
    assert.are.equal(1, result.amount)
    assert.is_true(result.reset_freshness_on_craft)
    assert.is_false(r.auto_recycle)
    assert.is_false(r.enabled)
  end)

  it("make the incubator a machine of the incubation category", function()
    local all = build()
    local m = all["assembling-machine/ao-incubator"]
    assert.are.same({ "ao-incubation" }, m.crafting_categories)
    assert.are.equal("ao-incubator", all["item/ao-incubator"].place_result)
    assert.truthy(all["recipe-category/ao-incubation"])
    assert.truthy(all["recipe/ao-incubator"])
  end)

  it("let Monster husbandry unlock the incubator and its recipes", function()
    local _, husbandry = Ordnance.prototypes(Stubs.ordnance_opts())
    assert.are.same({ "ao-incubate-biter", "ao-incubate-spitter", "ao-incubator" }, husbandry)
    local opts = Stubs.lifecycle_opts()
    opts.extra_unlocks = husbandry
    local tech = Stubs.by_name(Lifecycle.prototypes(opts))["technology/ao-monster-husbandry"]
    local unlocked = {}
    for _, effect in ipairs(tech.effects) do
      unlocked[effect.recipe] = true
    end
    for _, name in ipairs(husbandry) do
      assert.truthy(unlocked[name], name)
    end
  end)

  it("make eighteen larva rockets with one payload that spoil into their loaded effect", function()
    local all = build()
    local count = 0
    for key, p in pairs(all) do
      if key:match("^ammo/ao%-%a+%-larva%-%a+$") then
        count = count + 1
        assert.are.equal(10, p.stack_size, key)
        assert.are.equal(5 * 60 * 60, p.spoil_ticks, key)
        assert.are.equal(1, p.spoil_to_trigger_result.items_per_trigger, key)
        assert.are.equal("ao-larva-rocket", p.ammo_category, key)
      end
    end
    assert.are.equal(18, count)
    local acid = all["ammo/ao-spitter-larva-acid"]
    local effect = acid.spoil_to_trigger_result.trigger.action_delivery.source_effects[1]
    assert.are.equal("ao-hatch-spitter-acid", effect.effect_id)
  end)

  it("fire each larva rocket as its own artillery projectile", function()
    local all = build()
    local rocket = all["ammo/ao-biter-larva-poison"]
    assert.are.equal("position", rocket.ammo_type.target_type)
    local delivery = rocket.ammo_type.action.action_delivery
    assert.are.equal("artillery", delivery.type)
    assert.are.equal("ao-larva-projectile-biter-poison", delivery.projectile)
    assert.truthy(all["artillery-projectile/ao-larva-projectile-biter-poison"])
    assert.truthy(all["ammo-category/ao-larva-rocket"])
  end)

  it("land with the landing explosion, then the landing effect", function()
    local p = build()["artillery-projectile/ao-larva-projectile-spitter-acid"]
    assert.is_false(p.reveal_map)
    assert.is_true(p.hidden)
    assert.truthy(p.map_color)
    local effects = p.action.action_delivery.target_effects
    -- The probe showed that an area trigger with force "enemy" also hurts
    -- the tamed force, so the script deals the blast damage instead.
    assert.are.same({ type = "create-entity", entity_name = Names.LANDING }, effects[1])
    assert.are.same({ type = "script", effect_id = "ao-land-spitter-acid" }, effects[2])
    assert.are.equal(2, #effects)
  end)

  it("keep the vanilla projectile's looks without changing it", function()
    local opts = Stubs.ordnance_opts()
    local all = Stubs.by_name((Ordnance.prototypes(opts)))
    local p = all["artillery-projectile/ao-larva-projectile-biter-acid"]
    assert.are.same(opts.projectile.picture, p.picture)
    assert.are_not.equal(opts.projectile.picture, p.picture)
    local vanilla_action = Stubs.ordnance_opts().projectile.action
    assert.are.same(vanilla_action, opts.projectile.action)
    assert.are_not.equal(opts.projectile.action, p.action)
    assert.are_not.same(vanilla_action, p.action)
  end)

  it("load a larva with one payload item and one casing", function()
    local r = build()["recipe/ao-load-biter-explosive"]
    assert.are.same({ "ao-loading" }, r.categories)
    assert.are.same({
      { type = "item", name = "ao-biter-larva", amount = 1 },
      { type = "item", name = "explosive-rocket", amount = 1 },
      { type = "item", name = "ao-larva-rocket-casing", amount = 1 },
    }, r.ingredients)
    assert.are.equal("ao-biter-larva-explosive", r.results[1].name)
    assert.is_true(r.results[1].reset_freshness_on_craft)
    assert.is_false(r.auto_recycle)
  end)

  it("make the casing from steel, explosives and a circuit", function()
    local all = build()
    assert.are.equal(50, all["item/ao-larva-rocket-casing"].stack_size)
    local r = all["recipe/ao-larva-rocket-casing"]
    assert.are.same({ "crafting" }, r.categories)
    assert.are.equal(5, r.energy_required)
    assert.are.same({
      { type = "item", name = "steel-plate", amount = 2 },
      { type = "item", name = "explosives", amount = 1 },
      { type = "item", name = "electronic-circuit", amount = 1 },
    }, r.ingredients)
  end)

  it("make the loading chamber a machine of the loading category", function()
    local all = build()
    local m = all["assembling-machine/ao-loading-chamber"]
    assert.are.same({ "ao-loading" }, m.crafting_categories)
    assert.are.equal("ao-loading-chamber", all["item/ao-loading-chamber"].place_result)
    assert.truthy(all["recipe-category/ao-loading"])
  end)

  it("unlock the chamber and the load recipes with Ordnance loading", function()
    local tech = build()["technology/ao-ordnance-loading"]
    assert.are.same({ "ao-monster-husbandry", "explosive-rocketry" }, tech.prerequisites)
    local unlocked = {}
    for _, effect in ipairs(tech.effects) do
      unlocked[effect.recipe] = true
    end
    assert.truthy(unlocked["ao-loading-chamber"])
    assert.truthy(unlocked["ao-larva-rocket-casing"])
    for _, species in ipairs({ "biter", "spitter" }) do
      for _, payload in ipairs({ "explosive", "acid", "poison" }) do
        assert.truthy(unlocked["ao-load-" .. species .. "-" .. payload])
      end
    end
  end)
end)

describe("the look-alikes", function()
  local function build_with(opts)
    return Stubs.by_name(Ordnance.lookalikes(opts))
  end

  local function lookalikes()
    return build_with(Stubs.lookalike_opts())
  end

  it("are not part of the data stage prototypes", function()
    -- data-final-fixes.lua builds them, so a vanilla effect passed here
    -- by mistake must not make one.
    local opts = Stubs.ordnance_opts()
    local vanilla = Stubs.lookalike_opts()
    opts.cloud, opts.pool, opts.puddle = vanilla.cloud, vanilla.pool, vanilla.puddle
    local all = Stubs.by_name((Ordnance.prototypes(opts)))
    assert.is_nil(all["smoke-with-trigger/ao-poison-cloud"])
    assert.is_nil(all["fire/ao-acid-pool"])
    assert.is_nil(all["fire/ao-acid-puddle"])
    assert.is_nil(all["smoke-with-trigger/ao-poison-puff"])
  end)

  it("make a small puff from the vanilla cloud, with no effects", function()
    local p = lookalikes()["smoke-with-trigger/ao-poison-puff"]
    assert.are.equal("cloud.png", p.animation.filename)
    assert.is_true(p.hidden)
    assert.is_nil(p.action)
    assert.is_nil(p.created_effect)
    assert.are.equal(8, p.particle_count)
    assert.are.same({ 3, 1.8 }, p.particle_spread)
    assert.are.equal(60, p.duration)
    assert.are.equal(30, p.fade_away_duration)
    assert.are.equal(20, p.spread_duration)
    assert.is_true(p.fade_away_duration <= p.duration)
  end)

  it("make no puff when the vanilla cloud is missing", function()
    local opts = Stubs.lookalike_opts()
    opts.cloud = nil
    assert.is_nil(build_with(opts)["smoke-with-trigger/ao-poison-puff"])
  end)

  it("leave the vanilla cloud unchanged", function()
    local opts = Stubs.lookalike_opts()
    Ordnance.lookalikes(opts)
    assert.are.equal(1200, opts.cloud.duration)
    assert.is_not_nil(opts.cloud.created_effect)
  end)

  it("copy the vanilla cloud's looks, with no action, for the cloud's time", function()
    local c = lookalikes()["smoke-with-trigger/ao-poison-cloud"]
    assert.are.equal("cloud.png", c.animation.filename)
    assert.is_nil(c.action)
    assert.are.equal(0, c.action_cooldown)
    assert.are.equal(1200, c.duration)
    assert.are.equal("cluster", c.created_effect[1].type)
  end)

  it("copy the vanilla pool's looks, with no damage, no spread and the pool's time", function()
    local p = lookalikes()["fire/ao-acid-pool"]
    assert.are.equal("pool.png", p.pictures[1].filename)
    assert.is_nil(p.on_damage_tick_effect)
    assert.is_nil(p.created_effect)
    assert.is_nil(p.on_fuel_added_action)
    assert.is_nil(p.spawn_entity)
    assert.are.same({ amount = 0, type = "acid" }, p.damage_per_tick)
    assert.are.equal(0, p.maximum_spread_count)
    assert.are.equal(900, p.initial_lifetime)
    assert.are.equal(900, p.maximum_lifetime)
    assert.are.equal(0, p.lifetime_increase_by)
  end)

  it("copy the vanilla trail puddle's looks, with no damage, no spread and its own time", function()
    local p = lookalikes()["fire/ao-acid-puddle"]
    assert.are.equal("puddle.png", p.pictures[1].filename)
    assert.is_nil(p.on_damage_tick_effect)
    assert.is_nil(p.created_effect)
    assert.is_nil(p.on_fuel_added_action)
    assert.is_nil(p.spawn_entity)
    assert.are.same({ amount = 0, type = "acid" }, p.damage_per_tick)
    assert.are.equal(0, p.maximum_spread_count)
    assert.are.equal(600, p.initial_lifetime)
    assert.are.equal(1800, p.maximum_lifetime)
    assert.are.equal(20, p.lifetime_increase_by)
  end)

  it("give the trail puddle the vanilla puddle's damage type as it stands", function()
    local opts = Stubs.lookalike_opts()
    opts.puddle.damage_per_tick.type = "corrosion"
    local p = build_with(opts)["fire/ao-acid-puddle"]
    assert.are.same({ amount = 0, type = "corrosion" }, p.damage_per_tick)
  end)

  it("give the pool the vanilla pool's damage type as it stands", function()
    local opts = Stubs.lookalike_opts()
    opts.pool.damage_per_tick.type = "corrosion"
    local p = build_with(opts)["fire/ao-acid-pool"]
    assert.are.same({ amount = 0, type = "corrosion" }, p.damage_per_tick)
  end)

  it("leave the vanilla prototypes unchanged", function()
    local opts = Stubs.lookalike_opts()
    build_with(opts)
    assert.are.same({ type = "direct" }, opts.cloud.action)
    assert.are.same({ type = "direct" }, opts.pool.on_damage_tick_effect)
    assert.are.equal(5, opts.pool.damage_per_tick.amount)
    assert.are.same({ type = "direct" }, opts.puddle.on_damage_tick_effect)
    assert.are.equal(1, opts.puddle.damage_per_tick.amount)
  end)

  it("skip a look-alike whose vanilla prototype is missing", function()
    local opts = Stubs.lookalike_opts()
    opts.cloud = nil
    local all = build_with(opts)
    assert.is_nil(all["smoke-with-trigger/ao-poison-cloud"])
    assert.truthy(all["fire/ao-acid-pool"])
    assert.truthy(all["fire/ao-acid-puddle"])
  end)

  it("skip the trail puddle when the vanilla puddle is missing", function()
    local opts = Stubs.lookalike_opts()
    opts.puddle = nil
    local all = build_with(opts)
    assert.is_nil(all["fire/ao-acid-puddle"])
    assert.truthy(all["fire/ao-acid-pool"])
  end)

  it("drop the cloud's created_effect when an entity it names was removed", function()
    local opts = Stubs.lookalike_opts()
    opts.entity_exists = function(name)
      return name ~= "poison-cloud-visual-dummy"
    end
    local c = build_with(opts)["smoke-with-trigger/ao-poison-cloud"]
    assert.is_nil(c.created_effect)
    assert.are.equal("cloud.png", c.animation.filename)
  end)

  it("keep only the smoke and sound effects of the cloud's created_effect", function()
    local opts = Stubs.lookalike_opts()
    local effects = opts.cloud.created_effect[1].action_delivery.target_effects
    effects[#effects + 1] = { type = "play-sound", sound = { filename = "puff.ogg" } }
    effects[#effects + 1] = { type = "damage", damage = { amount = 5, type = "poison" } }
    effects[#effects + 1] = { type = "create-entity", entity_name = "gone" }
    opts.cloud.created_effect[2] = {
      type = "direct",
      action_delivery = { type = "projectile", projectile = "gone" },
    }
    opts.entity_exists = function(name)
      return name ~= "gone"
    end
    local c = build_with(opts)["smoke-with-trigger/ao-poison-cloud"]
    assert.are.same({
      {
        type = "cluster",
        action_delivery = {
          {
            type = "instant",
            target_effects = {
              { type = "create-smoke", entity_name = "poison-cloud-visual-dummy" },
              { type = "play-sound", sound = { filename = "puff.ogg" } },
            },
          },
        },
      },
    }, c.created_effect)
  end)

  it("keep a created_effect written as single tables", function()
    local opts = Stubs.lookalike_opts()
    local smoke = { type = "create-smoke", entity_name = "poison-cloud-visual-dummy" }
    opts.cloud.created_effect = {
      type = "direct",
      action_delivery = { type = "instant", source_effects = smoke },
    }
    local c = build_with(opts)["smoke-with-trigger/ao-poison-cloud"]
    assert.are.same({
      { type = "direct", action_delivery = { { type = "instant", source_effects = { smoke } } } },
    }, c.created_effect)
  end)

  it("drop a created_effect with nothing left to show", function()
    local opts = Stubs.lookalike_opts()
    opts.cloud.created_effect[1].action_delivery.target_effects =
      { { type = "damage", damage = { amount = 5, type = "poison" } } }
    local c = build_with(opts)["smoke-with-trigger/ao-poison-cloud"]
    assert.is_nil(c.created_effect)
  end)

  it("skip the pool and the trail puddle when their damage type was removed", function()
    local opts = Stubs.lookalike_opts()
    opts.damage_exists = function(name)
      return name ~= "acid"
    end
    local all = build_with(opts)
    assert.is_nil(all["fire/ao-acid-pool"])
    assert.is_nil(all["fire/ao-acid-puddle"])
    assert.truthy(all["smoke-with-trigger/ao-poison-cloud"])
  end)

  it("copy the vanilla explosion for the landing, with the landing sounds", function()
    local opts = Stubs.lookalike_opts()
    -- Another mod can add an effect to the vanilla explosion, such as
    -- area damage that would hurt the tamed force.
    opts.explosion.created_effect = { type = "area" }
    local p = build_with(opts)["explosion/" .. Names.LANDING]
    assert.is_nil(p.created_effect)
    assert.are.same({ type = "area" }, opts.explosion.created_effect)
    assert.are.same(opts.explosion.animations, p.animations)
    assert.are_not.equal(opts.explosion.animations, p.animations)
    assert.is_true(p.hidden)
    assert.are.same(Graphics.landing_sound(), p.sound)
    assert.are.equal("grenade-explosion", opts.explosion.name)
    assert.are.same({ filename = "boom.ogg" }, opts.explosion.sound)
  end)

  it("build a landing with an empty picture when the vanilla explosion is missing", function()
    local opts = Stubs.lookalike_opts()
    opts.explosion = nil
    local p = build_with(opts)["explosion/" .. Names.LANDING]
    assert.is_true(p.hidden)
    assert.are.same({ "not-on-map" }, p.flags)
    assert.are.same({
      { filename = "__core__/graphics/empty.png", width = 1, height = 1, frame_count = 1 },
    }, p.animations)
    assert.are.same(Graphics.landing_sound(), p.sound)
  end)

  it("skip the pool when the vanilla pool has no damage per tick", function()
    local opts = Stubs.lookalike_opts()
    opts.pool.damage_per_tick = nil
    assert.is_nil(build_with(opts)["fire/ao-acid-pool"])
  end)

  it("come in name order", function()
    local names = {}
    for _, p in ipairs(Ordnance.lookalikes(Stubs.lookalike_opts())) do
      names[#names + 1] = p.name
    end
    assert.are.same({
      "ao-acid-pool",
      "ao-acid-puddle",
      "ao-flame",
      "ao-flame-trail",
      "ao-grenade-blast",
      "ao-larva-landing",
      "ao-poison-cloud",
      "ao-poison-puff",
      "ao-slowdown-burst",
      "ao-slowdown-puff",
      "ao-tesla-beam",
    }, names)
  end)
end)

describe("the blast payload prototypes", function()
  local function built(change)
    local opts = Stubs.ordnance_opts()
    for key, value in pairs(change or {}) do
      opts[key] = value
    end
    local protos, _, loaded = Ordnance.prototypes(opts)
    return Stubs.by_name(protos), loaded
  end

  it("build a larva, a projectile and a recipe for each new payload", function()
    local by_name, loaded = built()
    for _, species in ipairs({ "biter", "spitter" }) do
      for _, payload in ipairs({ "grenade", "cluster" }) do
        assert.is_table(by_name["ammo/ao-" .. species .. "-larva-" .. payload])
        assert.is_table(
          by_name["artillery-projectile/ao-larva-projectile-" .. species .. "-" .. payload]
        )
        assert.is_table(by_name["recipe/ao-load-" .. species .. "-" .. payload])
      end
    end
    assert.are.equal(78, #loaded)
    assert.are.equal("ao-biter-larva-explosive", loaded[1].name)
  end)

  it("load a grenade larva from a larva, a grenade and a casing", function()
    local recipe = built()["recipe/ao-load-biter-grenade"]
    assert.are.same({
      { type = "item", name = "ao-biter-larva", amount = 1 },
      { type = "item", name = "grenade", amount = 1 },
      { type = "item", name = Names.CASING, amount = 1 },
    }, recipe.ingredients)
    assert.are.equal(Balance.load.time, recipe.energy_required)
  end)

  it("hide every loading recipe from the player's crafting screen", function()
    local by_name, loaded = built()
    local species = {}
    for _, s in ipairs(Species.ALL) do
      species[s.name] = s
    end
    for _, record in ipairs(loaded) do
      local recipe =
        by_name["recipe/" .. Payloads.load_recipe(species[record.species], record.loadout)]
      assert.is_true(recipe.hide_from_player_crafting)
    end
    assert.is_nil(by_name["recipe/" .. Names.CASING].hide_from_player_crafting)
  end)

  local function unlocks(tech)
    local out = {}
    for _, effect in ipairs(tech.effects) do
      out[#out + 1] = effect.recipe
    end
    table.sort(out)
    return out
  end

  it("give More payloads the ten loading recipes", function()
    local tech = built()["technology/" .. Names.MORE_TECH]
    assert.are.same({
      "ao-load-biter-cluster",
      "ao-load-biter-flame",
      "ao-load-biter-grenade",
      "ao-load-biter-slowdown",
      "ao-load-biter-tesla",
      "ao-load-spitter-cluster",
      "ao-load-spitter-flame",
      "ao-load-spitter-grenade",
      "ao-load-spitter-slowdown",
      "ao-load-spitter-tesla",
    }, unlocks(tech))
    assert.are.same({ Names.ORDNANCE_TECH, "military-4", "flamethrower" }, tech.prerequisites)
    assert.are.equal(500, tech.unit.count)
    assert.are.equal(30, tech.unit.time)
    local packs = {}
    for _, pack in ipairs(tech.unit.ingredients) do
      packs[#packs + 1] = pack[1]
    end
    assert.are.same({
      "automation-science-pack",
      "logistic-science-pack",
      "military-science-pack",
      "chemical-science-pack",
      "utility-science-pack",
    }, packs)
  end)

  it("keep the version 1 recipes of Ordnance loading", function()
    local names = unlocks(built()["technology/" .. Names.ORDNANCE_TECH])
    assert.are.equal(8, #names)
    for _, name in ipairs(names) do
      assert.is_nil(name:find("grenade"))
      assert.is_nil(name:find("cluster"))
    end
  end)

  it("drop a prerequisite that does not exist", function()
    local tech = built({ technologies = { flamethrower = true } })["technology/" .. Names.MORE_TECH]
    assert.are.same({ Names.ORDNANCE_TECH, "flamethrower" }, tech.prerequisites)
  end)

  it("build nothing for a payload that is left out", function()
    local by_name, loaded = built({ left_out = { grenade = true } })
    assert.is_nil(by_name["ammo/ao-biter-larva-grenade"])
    assert.is_nil(by_name["recipe/ao-load-biter-grenade"])
    assert.is_nil(by_name["artillery-projectile/ao-larva-projectile-biter-grenade"])
    assert.is_table(by_name["ammo/ao-biter-larva-cluster"])
    assert.are.equal(66, #loaded)
    assert.are.equal(8, #unlocks(by_name["technology/" .. Names.MORE_TECH]))
  end)

  it("leave out More payloads when it has no recipe", function()
    local by_name = built({
      left_out = {
        grenade = true,
        cluster = true,
        slowdown = true,
        flame = true,
        tesla = true,
      },
    })
    assert.is_nil(by_name["technology/" .. Names.MORE_TECH])
    assert.is_table(by_name["technology/" .. Names.ORDNANCE_TECH])
  end)

  it("copy the grenade explosion with its sound and no effect", function()
    local opts = Stubs.lookalike_opts()
    opts.explosion.created_effect = { type = "direct" }
    local blast = Stubs.by_name(Ordnance.lookalikes(opts))["explosion/" .. Names.GRENADE_BLAST]
    assert.are.equal("explosion", blast.type)
    assert.is_true(blast.hidden)
    assert.is_nil(blast.created_effect)
    assert.are.same({ filename = "boom.ogg" }, blast.sound)
  end)

  it("drop the explosion effect of the vanilla explosion from both look-alikes", function()
    local opts = Stubs.lookalike_opts()
    -- Another mod can give the vanilla explosion a trigger that deals damage.
    opts.explosion.explosion_effect = { type = "direct" }
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    assert.is_nil(by_name["explosion/" .. Names.GRENADE_BLAST].explosion_effect)
    assert.is_nil(by_name["explosion/" .. Names.LANDING].explosion_effect)
  end)

  it("make no grenade look-alike without the vanilla explosion", function()
    local opts = Stubs.lookalike_opts()
    opts.explosion = nil
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    assert.is_nil(by_name["explosion/" .. Names.GRENADE_BLAST])
    assert.is_table(by_name["explosion/" .. Names.LANDING])
  end)
end)

describe("the gland payload prototypes", function()
  it("build a larva and a loading recipe for each new payload", function()
    local protos, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
    local by_name = Stubs.by_name(protos)
    for _, payload in ipairs({ "slowdown", "flame", "tesla" }) do
      assert.is_table(by_name["ammo/ao-biter-larva-" .. payload])
      assert.is_table(by_name["recipe/ao-load-spitter-" .. payload])
    end
    assert.are.equal(78, #loaded)
  end)

  it("build no tesla larva when tesla ammo is left out", function()
    local opts = Stubs.ordnance_opts()
    opts.left_out = { tesla = true }
    local protos, _, loaded = Ordnance.prototypes(opts)
    local by_name = Stubs.by_name(protos)
    assert.is_nil(by_name["ammo/ao-biter-larva-tesla"])
    assert.is_table(by_name["ammo/ao-biter-larva-flame"])
    assert.are.equal(60, #loaded)
  end)

  it("build the slow sticker from the balance numbers", function()
    local picture = { filename = "slow.png" }
    local s = Ordnance.slow_sticker({
      type = "sticker",
      animation = picture,
      damage_per_tick = { amount = 1, type = "fire" },
    })
    assert.are.equal("sticker", s.type)
    assert.are.equal(Names.SLOW_STICKER, s.name)
    local n = Balance.payload_damage.slow_sticker
    assert.are.equal(n.ticks, s.duration_in_ticks)
    assert.are.equal(n.movement, s.target_movement_modifier)
    assert.are.equal(n.vehicle_speed, s.vehicle_speed_modifier)
    assert.are.same(picture, s.animation)
    assert.is_nil(s.damage_per_tick)
  end)

  it("build the slow sticker with no picture when the vanilla one is gone", function()
    local s = Ordnance.slow_sticker(nil)
    assert.are.equal(Names.SLOW_STICKER, s.name)
    local n = Balance.payload_damage.slow_sticker
    assert.are.equal(n.ticks, s.duration_in_ticks)
    assert.are.equal(n.movement, s.target_movement_modifier)
    assert.are.equal(n.vehicle_speed, s.vehicle_speed_modifier)
    assert.is_nil(s.animation)
  end)

  it("copy the flame twice, with no damage, no spread and no pollution", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local lifetime = { [Names.FLAME] = 600, [Names.FLAME_TRAIL] = 60 }
    for name, ticks in pairs(lifetime) do
      local flame = by_name["fire/" .. name]
      assert.are.equal(0, flame.damage_per_tick.amount)
      assert.is_nil(flame.spawn_entity)
      assert.are.equal(0, flame.maximum_spread_count)
      assert.is_nil(flame.emissions_per_second)
      assert.are.equal(ticks, flame.initial_lifetime)
      -- A fire lives its lifetime plus its burnt patch lifetime.
      assert.are.equal(0, flame.burnt_patch_lifetime)
      assert.is_true(flame.hidden)
    end
    local trail = by_name["fire/" .. Names.FLAME_TRAIL]
    assert.are.equal(10, trail.fade_in_duration)
    assert.are.equal(20, trail.fade_out_duration)
  end)

  it("copy the slowdown burst with its sound and no effect", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local burst = by_name["explosion/" .. Names.SLOW_BURST]
    assert.is_nil(burst.created_effect)
    assert.are.same({ filename = "puff.ogg" }, burst.sound)
  end)

  it("copy the slowdown puff with no sound and no effect", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local puff = by_name["explosion/" .. Names.SLOW_PUFF]
    assert.is_nil(puff.created_effect)
    assert.is_nil(puff.sound)
    assert.is_true(puff.hidden)
  end)

  it("copy the tesla beam with no action and no created effect", function()
    local opts = Stubs.lookalike_opts()
    opts.beam.created_effect = { type = "direct" }
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    local beam = by_name["beam/" .. Names.BEAM]
    assert.is_nil(beam.action)
    assert.is_nil(beam.created_effect)
    assert.is_true(beam.hidden)
    assert.is_table(beam.graphics_set)
  end)

  it("make no look-alike for a source that is gone", function()
    local opts = Stubs.lookalike_opts()
    opts.flame, opts.slow_burst, opts.beam = nil, nil, nil
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    assert.is_nil(by_name["fire/" .. Names.FLAME])
    assert.is_nil(by_name["fire/" .. Names.FLAME_TRAIL])
    assert.is_nil(by_name["explosion/" .. Names.SLOW_BURST])
    assert.is_nil(by_name["explosion/" .. Names.SLOW_PUFF])
    assert.is_nil(by_name["beam/" .. Names.BEAM])
    assert.is_table(by_name["explosion/" .. Names.LANDING])
  end)
end)

describe("the tab of the loaded larvae", function()
  local protos = Ordnance.prototypes(Stubs.ordnance_opts())
  local by_name = Stubs.by_name(protos)

  it("build the group and one row for each species", function()
    local group = by_name["item-group/" .. Names.LOADED_GROUP]
    assert.are.equal("z[ao]", group.order)
    assert.is_table(group.icons)
    local biter = by_name["item-subgroup/ao-loaded-biter"]
    local spitter = by_name["item-subgroup/ao-loaded-spitter"]
    assert.are.equal(Names.LOADED_GROUP, biter.group)
    assert.are.equal("01-0", biter.order)
    assert.are.equal("02-0", spitter.order)
  end)

  it("put each loaded larva in the row of its species, in loadout order", function()
    local explosive = by_name["ammo/ao-biter-larva-explosive"]
    local tesla = by_name["ammo/ao-biter-larva-tesla"]
    assert.are.equal("ao-loaded-biter", explosive.subgroup)
    assert.are.equal("001", explosive.order)
    assert.are.equal("009", tesla.order)
    assert.are.equal("009", by_name["recipe/ao-load-biter-tesla"].order)
    assert.are.equal("ao-loaded-spitter", by_name["ammo/ao-spitter-larva-acid"].subgroup)
  end)

  it("build the names of a larva, its recipe and its projectile", function()
    assert.are.same(
      { "ao-name.loaded-1", { "ao-species-capital.biter" }, { "ao-payload.acid" } },
      by_name["ammo/ao-biter-larva-acid"].localised_name
    )
    assert.are.same(
      { "ao-name.load-1", { "ao-species.biter" }, { "ao-payload.acid" } },
      by_name["recipe/ao-load-biter-acid"].localised_name
    )
    assert.are.same(
      { "ao-name.projectile" },
      by_name["artillery-projectile/ao-larva-projectile-biter-acid"].localised_name
    )
  end)

  it("give a larva with one payload a page of its own", function()
    assert.is_nil(by_name["ammo/ao-biter-larva-acid"].factoriopedia_alternative)
  end)
end)

-- The prototypes by name and the loaded records of a build that leaves
-- out the payloads in left_out.
local function build_loaded(left_out)
  local opts = Stubs.ordnance_opts()
  opts.left_out = left_out
  local protos, _, loaded = Ordnance.prototypes(opts)
  return Stubs.by_name(protos), loaded
end

describe("the larvae with two payloads", function()
  local built = build_loaded

  it("build 39 loaded larvae for each species", function()
    local by_name, loaded = built()
    assert.are.equal(78, #loaded)
    assert.is_table(by_name["ammo/ao-biter-larva-explosive-acid"])
    assert.is_table(by_name["artillery-projectile/ao-larva-projectile-spitter-flame-tesla"])
    assert.is_nil(by_name["ammo/ao-biter-larva-explosive-grenade"])
    assert.is_nil(by_name["ammo/ao-biter-larva-acid-acid"])
  end)

  it("load two payloads in 10 seconds, from four ingredients", function()
    local recipe = built()["recipe/ao-load-biter-grenade-acid"]
    assert.are.equal(10, recipe.energy_required)
    assert.are.same({
      { type = "item", name = "ao-biter-larva", amount = 1 },
      { type = "item", name = "grenade", amount = 1 },
      { type = "item", name = "sulfuric-acid-barrel", amount = 1 },
      { type = "item", name = Names.CASING, amount = 1 },
    }, recipe.ingredients)
    assert.is_true(recipe.hide_from_player_crafting)
    assert.are.equal(5, built()["recipe/ao-load-biter-grenade"].energy_required)
  end)

  it("spoil into the effect of the whole loadout", function()
    local item = built()["ammo/ao-biter-larva-acid-flame"]
    assert.are.equal(
      "ao-hatch-biter-acid-flame",
      item.spoil_to_trigger_result.trigger.action_delivery.source_effects[1].effect_id
    )
  end)

  it("show both badges, and the page of the larva with the first payload", function()
    local item = built()["ammo/ao-biter-larva-grenade-acid"]
    assert.are.equal(6, #item.icons)
    assert.are.equal("ao-biter-larva-grenade", item.factoriopedia_alternative)
    assert.are.equal("ao-loaded-biter", item.subgroup)
    assert.are.equal("015", item.order)
    assert.are.same({
      "ao-name.loaded-2",
      { "ao-species-capital.biter" },
      { "ao-payload.grenade" },
      { "ao-payload.acid" },
    }, item.localised_name)
  end)

  it("unlock every recipe of two payloads with Expand Orifices I", function()
    local by_name = built()
    local tech = by_name["technology/" .. Names.ORIFICES_TECH]
    assert.are.equal(50, #tech.effects)
    assert.are.same({ Names.MORE_TECH }, tech.prerequisites)
    assert.are.equal(750, tech.unit.count)
    assert.are.equal(30, tech.unit.time)
    assert.are.same(
      by_name["technology/" .. Names.MORE_TECH].unit.ingredients,
      tech.unit.ingredients
    )
    -- The two researches share the art, and each has a table of its own.
    local more_icons = by_name["technology/" .. Names.MORE_TECH].icons
    assert.are.same(more_icons[1], tech.icons[1])
    assert.are_not.equal(more_icons[1], tech.icons[1])
  end)

  it("build nothing with a payload that is left out", function()
    local by_name, loaded = built({ flame = true })
    assert.are.equal(60, #loaded)
    local exists = {}
    for _, record in ipairs(loaded) do
      exists[record.name] = true
      assert.is_nil(record.name:find("flame", 1, true))
    end
    for _, effect in ipairs(by_name["technology/" .. Names.ORIFICES_TECH].effects) do
      assert.is_table(by_name["recipe/" .. effect.recipe], effect.recipe)
    end
    for _, record in ipairs(loaded) do
      local alternative = by_name["ammo/" .. record.name].factoriopedia_alternative
      assert.is_true(alternative == nil or exists[alternative] == true, record.name)
    end
  end)

  it("need Ordnance loading when MOAR PAYLOADS does not exist", function()
    local by_name =
      built({ grenade = true, cluster = true, slowdown = true, flame = true, tesla = true })
    assert.is_nil(by_name["technology/" .. Names.MORE_TECH])
    local tech = by_name["technology/" .. Names.ORIFICES_TECH]
    assert.are.same({ Names.ORDNANCE_TECH }, tech.prerequisites)
    assert.are.equal(6, #tech.effects)
  end)

  it("build no Expand Orifices I with no recipe of two payloads", function()
    local by_name =
      built({ acid = true, poison = true, slowdown = true, flame = true, tesla = true })
    assert.is_nil(by_name["technology/" .. Names.ORIFICES_TECH])
  end)
end)

describe("the atomic prototypes", function()
  local built = build_loaded

  it("build 39 loaded larvae for each species", function()
    local by_name, loaded = built()
    assert.are.equal(78, #loaded)
    assert.is_table(by_name["ammo/ao-biter-larva-atomic"])
    assert.is_table(by_name["ammo/ao-spitter-larva-atomic-tesla"])
    assert.is_nil(by_name["ammo/ao-biter-larva-explosive-atomic"])
    assert.are.equal("004", by_name["ammo/ao-biter-larva-atomic"].order)
    assert.are.equal("009", by_name["ammo/ao-biter-larva-tesla"].order)
  end)

  it("unlock every atomic recipe with Nuclear payload", function()
    local by_name = built()
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.equal(12, #tech.effects)
    assert.are.same({ Names.ORIFICES_TECH, "atomic-bomb" }, tech.prerequisites)
    assert.are.equal(1000, tech.unit.count)
    assert.are.equal(45, tech.unit.time)
    assert.are.same({
      { "automation-science-pack", 1 },
      { "logistic-science-pack", 1 },
      { "chemical-science-pack", 1 },
      { "military-science-pack", 1 },
      { "production-science-pack", 1 },
      { "utility-science-pack", 1 },
    }, tech.unit.ingredients)
  end)

  it("give each loading recipe to exactly one of the four researches", function()
    local by_name = built()
    local owners = {}
    local techs = { Names.ORDNANCE_TECH, Names.MORE_TECH, Names.ORIFICES_TECH, Names.NUCLEAR_TECH }
    for _, name in ipairs(techs) do
      for _, effect in ipairs(by_name["technology/" .. name].effects) do
        owners[effect.recipe] = (owners[effect.recipe] or 0) + 1
      end
    end
    local recipes = 0
    for key, p in pairs(by_name) do
      if key:find("^recipe/ao%-load%-") then
        recipes = recipes + 1
        assert.are.equal(1, owners[p.name], p.name)
      end
    end
    assert.are.equal(78, recipes)
    assert.are.equal(50, #by_name["technology/" .. Names.ORIFICES_TECH].effects)
  end)

  it("build nothing atomic when the atomic bomb is left out", function()
    local by_name, loaded = built({ atomic = true })
    assert.are.equal(66, #loaded)
    assert.is_nil(by_name["technology/" .. Names.NUCLEAR_TECH])
    assert.is_nil(by_name["ammo/ao-biter-larva-atomic"])
  end)

  it("keep the prerequisites of MOAR PAYLOADS", function()
    local tech = built()["technology/" .. Names.MORE_TECH]
    assert.are.same({ Names.ORDNANCE_TECH, "military-4", "flamethrower" }, tech.prerequisites)
  end)

  it("drop the Atomic bomb research when it does not exist", function()
    local opts = Stubs.ordnance_opts()
    opts.atomic_research = nil
    local tech = Stubs.by_name((Ordnance.prototypes(opts)))["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.ORIFICES_TECH }, tech.prerequisites)
    local orifices = built()["technology/" .. Names.ORIFICES_TECH]
    assert.are.same(orifices.unit.ingredients, tech.unit.ingredients)
  end)

  it("need MOAR PAYLOADS when Expand Orifices I does not exist", function()
    local glands = { acid = true, poison = true, slowdown = true, flame = true, tesla = true }
    local by_name = built(glands)
    assert.is_nil(by_name["technology/" .. Names.ORIFICES_TECH])
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.MORE_TECH, "atomic-bomb" }, tech.prerequisites)
    assert.are.equal(2, #tech.effects)
  end)

  it("need Ordnance loading when no other loading research exists", function()
    local left_out = {}
    for _, payload in ipairs(Payloads.ALL) do
      left_out[payload.name] = payload.name ~= "explosive" and payload.name ~= "atomic"
    end
    local by_name = built(left_out)
    assert.is_nil(by_name["technology/" .. Names.MORE_TECH])
    assert.is_nil(by_name["technology/" .. Names.ORIFICES_TECH])
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.ORDNANCE_TECH, "atomic-bomb" }, tech.prerequisites)
  end)

  it("take the packs of Expand Orifices I when the research lists none", function()
    local opts = Stubs.ordnance_opts()
    opts.atomic_research = { unit = { ingredients = {} } }
    local by_name = Stubs.by_name((Ordnance.prototypes(opts)))
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.ORIFICES_TECH, "atomic-bomb" }, tech.prerequisites)
    assert.are.same(
      by_name["technology/" .. Names.ORIFICES_TECH].unit.ingredients,
      tech.unit.ingredients
    )
  end)

  it("build the damage type of the fallout", function()
    assert.is_table(built()["damage-type/" .. Names.FALLOUT])
    assert.is_table(built({ atomic = true })["damage-type/" .. Names.FALLOUT])
  end)

  it("build the sticker of an atomic monster from the balance numbers", function()
    local s = Ordnance.atomic_sticker()
    assert.are.equal("sticker", s.type)
    assert.are.equal(Names.ATOMIC_STICKER, s.name)
    assert.are.equal(4294967295, s.duration_in_ticks)
    assert.are.equal(0.6, s.target_movement_modifier)
    assert.is_true(s.hidden)
    assert.is_nil(s.animation)
    assert.is_nil(s.damage_per_tick)
  end)
end)

describe("the packs of a research", function()
  it("come from ingredients in pair form and in named form", function()
    local research = {
      unit = {
        ingredients = {
          { "automation-science-pack", 1 },
          { name = "space-science-pack", amount = 1 },
        },
      },
    }
    assert.are.same(
      { "automation-science-pack", "space-science-pack" },
      Ordnance.pack_names(research)
    )
  end)

  it("are nil when the research lists no pack", function()
    assert.is_nil(Ordnance.pack_names(nil))
    assert.is_nil(Ordnance.pack_names({}))
    assert.is_nil(Ordnance.pack_names({ unit = {} }))
    assert.is_nil(Ordnance.pack_names({ unit = { ingredients = {} } }))
  end)
end)

describe("the packs of Nuclear payload in the final fixes", function()
  local function tech()
    return { unit = { count = 1000, ingredients = { { "automation-science-pack", 1 } } } }
  end
  local research = {
    unit = { ingredients = { { "automation-science-pack", 2 }, { name = "space-science-pack" } } },
  }

  it("follow the Atomic bomb research as it stands", function()
    local t = tech()
    local ingredients = Ordnance.nuclear_ingredients(t, research)
    assert.are.same({ { "automation-science-pack", 1 }, { "space-science-pack", 1 } }, ingredients)
    assert.are.same({ { "automation-science-pack", 1 } }, t.unit.ingredients)
  end)

  it("are nil when a research or a pack is missing", function()
    assert.is_nil(Ordnance.nuclear_ingredients(nil, research))
    assert.is_nil(Ordnance.nuclear_ingredients(tech(), nil))
    assert.is_nil(Ordnance.nuclear_ingredients({}, research))
    assert.is_nil(Ordnance.nuclear_ingredients(tech(), { unit = { ingredients = {} } }))
  end)
end)
