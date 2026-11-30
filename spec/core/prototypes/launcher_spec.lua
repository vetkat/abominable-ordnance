local Balance = require("core.balance")
local Graphics = require("core.prototypes.graphics")
local Launcher = require("core.launcher")
local LauncherPrototypes = require("core.prototypes.launcher")
local Names = require("core.names")
local Stubs = require("spec.support.stubs")

local function build(levels, space_travel)
  local opts = Stubs.launcher_opts(levels)
  opts.space_travel = space_travel
  return Stubs.by_name(LauncherPrototypes.prototypes(opts))
end

describe("the vanilla flare", function()
  it("gets the artillery shell category when it has none", function()
    assert.are.equal(
      "artillery-shell",
      LauncherPrototypes.vanilla_flare_category({ type = "artillery-flare" }, true)
    )
  end)

  it("keeps a category that another mod set", function()
    local flare = { type = "artillery-flare", shot_category = "zz-shell" }
    assert.is_nil(LauncherPrototypes.vanilla_flare_category(flare, true))
  end)

  it("changes nothing when the flare or the shell category is gone", function()
    assert.is_nil(LauncherPrototypes.vanilla_flare_category(nil, true))
    assert.is_nil(LauncherPrototypes.vanilla_flare_category({ type = "artillery-flare" }, false))
  end)
end)

describe("the launcher prototypes", function()
  it("make a level 0 artillery turret that holds five rockets", function()
    local t = build()["artillery-turret/ao-larva-launcher"]
    assert.are.equal("ao-larva-launcher-gun-0", t.gun)
    assert.are.equal(1, t.inventory_size)
    assert.are.equal(5, t.ammo_stack_limit)
    assert.are.equal(5, t.automated_ammo_count)
    assert.are.equal(1.5, t.manual_range_modifier)
    assert.are.equal(600, t.max_health)
    assert.are.equal("ao-larva-launcher", t.minable.result)
    assert.is_nil(t.fast_replaceable_group)
    assert.is_nil(t.next_upgrade)
    assert.is_nil(t.hidden)
  end)

  it("show the launcher art at 3x3 with no tint", function()
    local all = build({ 0, 1 })
    for _, name in ipairs({ "ao-larva-launcher", "ao-larva-launcher-1" }) do
      local t = all["artillery-turret/" .. name]
      assert.are.same(Graphics.launcher(3), t.cannon_base_pictures, name)
      for _, layer in ipairs(t.cannon_base_pictures.layers) do
        assert.is_nil(layer.tint)
      end
      assert.are.same({ 0.25, -0.5, 1.75 }, t.cannon_base_shift)
      assert.are.equal(0.001, t.turret_rotation_speed)
    end
  end)

  it("drop the vanilla base, barrel and their fields", function()
    local t = build()["artillery-turret/ao-larva-launcher"]
    for _, field in ipairs({
      "base_picture",
      "base_picture_render_layer",
      "cannon_barrel_pictures",
      "cannon_barrel_recoil_shiftings",
      "cannon_barrel_recoil_shiftings_load_correction_matrix",
      "cannon_barrel_light_direction",
    }) do
      assert.is_nil(t[field], field)
    end
  end)

  it("give the launcher, its guns and its upgrades the launcher icon", function()
    local all = build({ 0, 1 })
    local want = { { icon = Graphics.icon_path("larva-launcher.png"), icon_size = 64 } }
    for _, key in ipairs({
      "item/ao-larva-launcher",
      "artillery-turret/ao-larva-launcher",
      "gun/ao-larva-launcher-gun-0",
      "technology/ao-larva-launcher-speed-1",
      "technology/ao-larva-launcher-range-1",
    }) do
      assert.are.same(want, all[key].icons, key)
    end
    assert.are.same(
      { { icon = Graphics.tech_path("larva-rockets.png"), icon_size = 256 } },
      all["technology/ao-larva-rockets"].icons
    )
  end)

  it("give the remote and the flare the remote's own icon with no tint", function()
    local all = build()
    for _, key in ipairs({ "capsule/" .. Names.REMOTE, "artillery-flare/" .. Names.FLARE }) do
      assert.are.same(
        { { icon = Graphics.icon_path("larva-targeting-remote.png"), icon_size = 64 } },
        all[key].icons,
        key
      )
    end
  end)

  it("copy the circuit connector and the cheap extras of the vanilla turret", function()
    local opts = Stubs.launcher_opts()
    local t =
      Stubs.by_name(LauncherPrototypes.prototypes(opts))["artillery-turret/ao-larva-launcher"]
    for _, field in ipairs({
      "circuit_connector",
      "circuit_wire_max_distance",
      "alert_when_attacking",
      "open_sound",
      "close_sound",
      "mined_sound",
      "damaged_trigger_effect",
    }) do
      assert.are.same(opts.turret[field], t[field], field)
    end
    assert.are_not.equal(opts.turret.circuit_connector, t.circuit_connector)
  end)

  it("stay off Aquilo and space platforms, so they need no heat", function()
    for _, space_travel in ipairs({ false, true }) do
      local t = build({ 0, 1 }, space_travel)
      for _, name in ipairs({ "ao-larva-launcher", "ao-larva-launcher-1" }) do
        local turret = t["artillery-turret/" .. name]
        local want = space_travel and { { property = "pressure", min = 400 } } or nil
        assert.are.same(want, turret.surface_conditions)
        assert.is_nil(turret.heating_energy)
      end
    end
  end)

  it("share no nested table with the vanilla prototypes", function()
    local opts = Stubs.launcher_opts()
    local all = Stubs.by_name(LauncherPrototypes.prototypes(opts))
    local t = all["artillery-turret/ao-larva-launcher"]
    assert.are.same(opts.turret.collision_box, t.collision_box)
    assert.are_not.equal(opts.turret.collision_box, t.collision_box)
    assert.are_not.equal(opts.turret.rotating_sound, t.rotating_sound)
    local f = all["artillery-flare/ao-larva-flare"]
    assert.are_not.equal(opts.flare.pictures, f.pictures)
    assert.are_not.equal(opts.flare.map_color, f.map_color)
  end)

  it("keep the vanilla resistance percentages but no flat decrease", function()
    -- A flat decrease of 15 left small and medium biters almost no
    -- damage: a 7-point bite did about 0.07.
    local opts = Stubs.launcher_opts()
    local t =
      Stubs.by_name(LauncherPrototypes.prototypes(opts))["artillery-turret/ao-larva-launcher"]
    assert.are.same({
      { type = "physical", percent = 30 },
      { type = "impact" },
    }, t.resistances)
    assert.are.equal(15, opts.turret.resistances[1].decrease)
  end)

  it("give the level 0 gun 64 tiles, a 5 s cooldown and larva rockets", function()
    local gun = build()["gun/ao-larva-launcher-gun-0"]
    assert.is_true(gun.hidden)
    local a = gun.attack_parameters
    assert.are.equal("projectile", a.type)
    assert.are.equal("ao-larva-rocket", a.ammo_category)
    assert.are.equal(64, a.range)
    assert.are.equal(300, a.cooldown)
    assert.are.equal(8, a.min_range)
  end)

  it("draw the flare stick in three variations, each with its shadow", function()
    local s = build()["artillery-flare/" .. Names.FLARE]
    assert.are.equal(3, #s.pictures)
    assert.are.equal(#s.pictures, #s.shadows)
    for i, picture in ipairs(s.pictures) do
      local stick, glow, light = picture.layers[1], picture.layers[2], picture.layers[3]
      assert.truthy(stick.filename:find("larva%-flare%-lure%-" .. i .. "%.png$"))
      assert.is_true(glow.draw_as_glow)
      assert.are.equal("additive", glow.blend_mode)
      assert.is_true(light.draw_as_light)
      local shadow = s.shadows[i]
      assert.is_true(shadow.draw_as_shadow)
      assert.truthy(shadow.filename:find("larva%-flare%-lure%-" .. i .. "%-shadow%.png$"))
      for _, layer in ipairs(picture.layers) do
        assert.are.equal(shadow.frame_count, layer.frame_count)
      end
    end
  end)

  it("drop the stick onto the dot it makes, with a landing sound", function()
    local f = Balance.flare
    local s = build()["artillery-flare/" .. Names.FLARE]
    assert.are.equal(f.initial_height, s.initial_height)
    assert.are.equal(f.initial_vertical_speed, s.initial_vertical_speed)
    assert.are.equal(f.early_death_ticks, s.early_death_ticks)
    assert.are.equal(f.life_time, s.life_time)
    assert.are.equal(1, s.shots_per_flare)
    local effects = s.created_effect.action_delivery.target_effects
    assert.are.same({ type = "create-entity", entity_name = Names.FLARE_DOT }, effects[1])
    assert.are.same({ type = "create-entity", entity_name = Names.FLARE_EMBER }, effects[2])
    assert.are.same({
      type = "play-sound",
      sound = Graphics.sound("larva-flare", "larva-flare-landing", 4, Balance.sound.flare_landing),
    }, effects[3])
    assert.are.equal(3, #effects)
  end)

  -- An artillery flare runs its regular trigger only while it falls (an
  -- in-game probe, 2026-11-30), so the stick on the ground would never
  -- puff. The ember that the stick makes puffs and hisses instead.
  it("let the stick's ember puff and hiss once a second while the stick burns", function()
    local all = build()
    local s = all["artillery-flare/" .. Names.FLARE]
    assert.is_nil(s.regular_trigger_effect)
    assert.is_nil(s.regular_trigger_effect_frequency)
    local e = all["smoke-with-trigger/" .. Names.FLARE_EMBER]
    assert.is_true(e.hidden)
    assert.are.equal(Balance.flare.life_time, e.duration)
    assert.are.equal(60, e.action_cooldown)
    assert.is_false(e.affected_by_wind)
    assert.are.equal(0, e.movement_slow_down_factor)
    assert.is_true(e.show_when_smoke_off)
    -- A smoke that is not cyclic dies after its first action.
    assert.is_true(e.cyclic)
    -- An empty sprite, for mods that rescale every smoke's animation.
    assert.are.equal("__core__/graphics/empty.png", e.animation.filename)
    assert.are.equal("direct", e.action.type)
    local effects = e.action.action_delivery.target_effects
    assert.are.equal("instant", e.action.action_delivery.type)
    assert.are.same({
      type = "create-trivial-smoke",
      smoke_name = Names.FLARE_SMOKE,
      initial_height = Balance.flare.smoke_height,
    }, effects[1])
    assert.is_true(Balance.flare.smoke_height > 0)
    assert.are.same({
      type = "play-sound",
      sound = Graphics.capped(
        Graphics.sound("larva-flare", "larva-flare-hiss", 4, Balance.sound.hiss),
        3
      ),
    }, effects[2])
    -- The in-game tests count the puffs by this script trigger.
    assert.are.same({ type = "script", effect_id = Names.FLARE_EMBER }, effects[3])
    assert.are.equal(3, #effects)
    local smoke = all["trivial-smoke/" .. Names.FLARE_SMOKE]
    assert.are.equal(Balance.flare.smoke_ticks, smoke.duration)
    assert.is_true(smoke.fade_away_duration <= smoke.duration)
  end)

  it("keep the dot still, off the map, and out of every turret's reach", function()
    local all = build()
    local d = all["artillery-flare/" .. Names.FLARE_DOT]
    assert.are.equal(Names.NO_SHOT, d.shot_category)
    assert.are.equal(0, d.initial_height)
    assert.are.equal(all["artillery-flare/" .. Names.FLARE].life_time, d.life_time)
    assert.is_nil(d.shadows)
    assert.is_nil(d.created_effect)
    assert.are.equal(0, d.map_color.a)
    assert.is_true(d.hidden)
    local layers = d.pictures[1].layers
    assert.are.equal(4, #layers)
    assert.truthy(layers[1].filename:find("larva%-flare%-dot%-scorch%.png$"))
    for i = 2, 3 do
      assert.is_true(layers[i].draw_as_glow, i)
      assert.are.equal("additive", layers[i].blend_mode, i)
    end
    assert.is_true(layers[4].draw_as_light)
  end)

  it("add an ammo category that no ammo of the mod uses", function()
    local all = build()
    assert.are.same(
      { type = "ammo-category", name = Names.NO_SHOT, hidden = true },
      all["ammo-category/" .. Names.NO_SHOT]
    )
    local Ordnance = require("core.prototypes.ordnance")
    local list = LauncherPrototypes.prototypes(Stubs.launcher_opts())
    for _, p in ipairs((Ordnance.prototypes(Stubs.ordnance_opts()))) do
      list[#list + 1] = p
    end
    local ammo = 0
    for _, p in ipairs(list) do
      if p.type == "ammo" then
        ammo = ammo + 1
        assert.are_not.equal(Names.NO_SHOT, p.ammo_category, p.name)
      end
    end
    assert.is_true(ammo > 0)
  end)

  it("let a flare live longer than the longest flight of a rocket", function()
    local b = Balance.launcher
    -- A rocket flies at 1 tile a tick, as far as the manual range.
    local flight = Launcher.range(b.max_level) * b.manual_range_modifier
    assert.is_true(Balance.flare.early_death_ticks > flight)
    assert.is_true(Balance.flare.life_time > Balance.flare.early_death_ticks)
  end)

  it("give every gun the launcher's own shot and the muzzle of the vanilla cannon", function()
    local opts = Stubs.launcher_opts(Launcher.levels())
    local all = Stubs.by_name(LauncherPrototypes.prototypes(opts))
    local shot = Graphics.sound("larva-launcher", "launcher-shot", 4, Balance.sound.shot)
    for _, level in ipairs(opts.levels) do
      assert.are.same(shot, all["gun/" .. Launcher.gun(level)].attack_parameters.sound, level)
    end
    local a = all["gun/ao-larva-launcher-gun-0"].attack_parameters
    assert.are.same(opts.cannon.projectile_center, a.projectile_center)
    assert.are.same(opts.cannon.projectile_creation_parameters, a.projectile_creation_parameters)
    assert.are.equal(1.6, a.projectile_creation_distance)
  end)

  it("place the level 0 launcher with the launcher item", function()
    local all = build()
    assert.are.equal("ao-larva-launcher", all["item/ao-larva-launcher"].place_result)
    local r = all["recipe/ao-larva-launcher"]
    assert.are.equal(10, r.energy_required)
    assert.are.same({
      { type = "item", name = "steel-plate", amount = 20 },
      { type = "item", name = "iron-gear-wheel", amount = 10 },
      { type = "item", name = "advanced-circuit", amount = 10 },
      { type = "item", name = "pipe", amount = 5 },
    }, r.ingredients)
  end)

  it("make a flare that only larva rockets answer", function()
    local flare = build()["artillery-flare/ao-larva-flare"]
    assert.are.equal("ao-larva-rocket", flare.shot_category)
    assert.are.equal(3600, flare.life_time)
    assert.is_true(flare.hidden)
  end)

  it("make a remote that places the larva flare and only a shortcut gives", function()
    local all = build()
    local remote = all["capsule/ao-larva-targeting-remote"]
    assert.are.same({ type = "artillery-remote", flare = "ao-larva-flare" }, remote.capsule_action)
    assert.are.equal(1, remote.stack_size)
    -- Remote view lets the cursor hold only spawnable items, as the
    -- vanilla remote is.
    assert.are.same({ "only-in-cursor", "not-stackable", "spawnable" }, remote.flags)
    assert.are.equal("spawnables", remote.subgroup)
    assert.is_false(remote.auto_recycle)
    assert.is_nil(all["recipe/ao-larva-targeting-remote"])
    assert.are.same({
      type = "shortcut",
      name = "ao-give-larva-targeting-remote",
      action = "spawn-item",
      item_to_spawn = "ao-larva-targeting-remote",
      technology_to_unlock = "ao-larva-rockets",
      unavailable_until_unlocked = true,
      order = "z[ao]-ao-give-larva-targeting-remote",
      icons = remote.icons,
      small_icons = remote.icons,
    }, all["shortcut/ao-give-larva-targeting-remote"])
  end)

  it("unlock the launcher with Larva rockets", function()
    local tech = build()["technology/ao-larva-rockets"]
    assert.are.same({ "ao-ordnance-loading", "rocketry" }, tech.prerequisites)
    assert.are.equal(200, tech.unit.count)
    assert.are.same({
      { type = "unlock-recipe", recipe = "ao-larva-launcher" },
    }, tech.effects)
  end)

  it("speed up larva rockets alone, 20% per level, in a chain", function()
    local all = build()
    for level, count in ipairs({ 150, 250, 400 }) do
      local tech = all["technology/ao-larva-launcher-speed-" .. level]
      assert.are.equal(count, tech.unit.count)
      assert.is_true(tech.upgrade)
      assert.are.same(
        { { type = "gun-speed", ammo_category = "ao-larva-rocket", modifier = 0.2 } },
        tech.effects
      )
      local before = level == 1 and "ao-larva-rockets" or "ao-larva-launcher-speed-" .. (level - 1)
      assert.are.same({ before }, tech.prerequisites)
    end
  end)

  it("build only the levels it is asked for", function()
    local all = build({ 0 })
    assert.is_nil(all["artillery-turret/ao-larva-launcher-1"])
  end)
end)

describe("the launcher levels", function()
  local all = build({ 0, 1, 2, 3 })

  it("build one turret and one gun per level", function()
    for level, range in pairs({ [0] = 64, [1] = 80, [2] = 96, [3] = 112 }) do
      local turret = all["artillery-turret/" .. Launcher.name(level)]
      assert.truthy(turret, "no turret for level " .. level)
      assert.are.equal(Launcher.gun(level), turret.gun)
      local gun = all["gun/" .. Launcher.gun(level)]
      assert.are.equal(range, gun.attack_parameters.range)
      assert.are.equal(1.5, turret.manual_range_modifier)
    end
  end)

  it("hide levels 1 to 3 and let the launcher item place them", function()
    for level = 1, 3 do
      local turret = all["artillery-turret/" .. Launcher.name(level)]
      assert.is_true(turret.hidden)
      assert.are.same({ item = "ao-larva-launcher", count = 1 }, turret.placeable_by)
      assert.are.equal("ao-larva-launcher", turret.minable.result)
    end
  end)

  it("give no level a fast-replace group or a next upgrade", function()
    for level = 0, 3 do
      local turret = all["artillery-turret/" .. Launcher.name(level)]
      assert.is_nil(turret.fast_replaceable_group)
      assert.is_nil(turret.next_upgrade)
    end
  end)

  it("add three range technologies with no effects", function()
    local u = Balance.upgrade_research
    for i = 1, 3 do
      local tech = all["technology/ao-larva-launcher-range-" .. i]
      assert.truthy(tech, "no range tech " .. i)
      assert.are.same({}, tech.effects)
      local before = i == 1 and "ao-larva-rockets" or "ao-larva-launcher-range-" .. (i - 1)
      assert.are.same({ before }, tech.prerequisites)
      assert.are.equal(u.counts[i], tech.unit.count)
      assert.are.equal(u.time, tech.unit.time)
      assert.is_true(tech.upgrade)
      -- The packs are not in Balance: the range chain uses the speed chain's.
      local speed = all["technology/ao-larva-launcher-speed-" .. i]
      assert.are.same(speed.unit.ingredients, tech.unit.ingredients)
      assert.are.equal(4, #tech.unit.ingredients)
    end
  end)
end)
