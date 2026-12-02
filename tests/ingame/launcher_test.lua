local Damage = require("shell.damage")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local LauncherShell = require("shell.launcher")
local Names = require("core.names")

local surface = function()
  return game.surfaces[1]
end

-- A chest of a third force. It is at war with the player and at peace
-- with the natives, so only a blast that follows the launcher's force
-- can hurt it.
local function rival_chest(position)
  local rival = game.forces["ao-rival"] or game.create_force("ao-rival")
  local player, enemy = game.forces["player"], game.forces["enemy"]
  rival.set_cease_fire(player, false)
  player.set_cease_fire(rival, false)
  rival.set_cease_fire(enemy, true)
  enemy.set_cease_fire(rival, true)
  return surface().create_entity({ name = "wooden-chest", position = position, force = rival })
end

test("a larva rocket lands as its loaded monster at full health", function()
  local from, to = { 1100, 700 }, { 1120, 700 }
  Helpers.arena(surface(), to)
  Helpers.fire(from, to, "ao-larva-projectile-biter-acid")
  after_ticks(120, function()
    local units = Helpers.tamed_units(to)
    assert(#units == 1, #units .. " tamed units")
    local unit = units[1]
    assert(unit.health == unit.max_health, "the monster is hurt")
    local entry = storage.loaded[unit.unit_number]
    assert(entry and entry.payloads[1] == "acid", "no loaded entry")
  end)
end)

-- The targets of a landing blast around a spot, by name. Each one is
-- within 3.5 tiles of the spot.
local function blast_targets(to)
  local t = {
    native = surface().create_entity({
      name = "medium-biter",
      position = { to[1] + 1, to[2] },
      force = "enemy",
    }),
    tamed = surface().create_entity({
      name = "medium-biter",
      position = { to[1] - 1, to[2] },
      force = Names.TAMED,
    }),
    chest = surface().create_entity({
      name = "wooden-chest",
      position = { to[1], to[2] + 1.5 },
      force = "player",
    }),
    character = Helpers.character(surface(), { to[1] + 1.5, to[2] + 1.5 }),
    tree = surface().create_entity({ name = "tree-01", position = { to[1] - 1.5, to[2] + 1.5 } }),
    rock = surface().create_entity({ name = "big-rock", position = { to[1], to[2] - 2 } }),
  }
  t.native.disabled_by_script = true
  t.tamed.disabled_by_script = true
  return t
end

-- Reads which targets lost health, then removes the targets, the
-- hatched monsters and the launcher, so a failed assert leaves nothing.
local function settle_blast(to, targets, launcher)
  local hurt = {}
  for name, entity in pairs(targets) do
    hurt[name] = not entity.valid or entity.health < entity.max_health
    if entity.valid then
      entity.destroy()
    end
  end
  for _, unit in ipairs(Helpers.tamed_units(to)) do
    unit.destroy()
  end
  if launcher and launcher.valid then
    launcher.destroy()
  end
  return hurt
end

-- Fires a rocket from a launcher at a row and checks which of the
-- blast targets took damage against rule, a table of name = boolean.
-- The optional check(to) runs first, in the tick the monster hatched,
-- and asserts what stands at the spot.
local function landing(y, projectile, rule, check)
  local from, to = { 1100, y }, { 1120, y }
  Helpers.arena(surface(), to)
  local launcher = surface().create_entity({
    name = Names.LAUNCHER,
    position = from,
    force = "player",
  })
  local targets = blast_targets(to)
  Helpers.fire(from, to, projectile, launcher)
  -- The pre-placed tamed monster plus the hatched one.
  Helpers.once_landed(to, 2, 300, function(hatched)
    local ok, err = pcall(check or function() end, to)
    local hurt = settle_blast(to, targets, launcher)
    assert(ok, err)
    assert(hatched, "the monster did not hatch within 300 ticks")
    for name, hit in pairs(rule) do
      assert(hurt[name] == hit, name .. (hit and " is untouched" or " is hurt"))
    end
  end)
end

test(
  "an explosive landing hurts a native, a chest, a character, a tamed monster, a tree and a rock",
  function()
    landing(760, "ao-larva-projectile-biter-explosive", {
      native = true,
      tamed = true,
      chest = true,
      character = true,
      tree = true,
      rock = true,
    })
  end
)

test(
  "a poison landing hurts a native, a character, a tamed monster and a tree, not a chest or a rock",
  function()
    landing(1220, "ao-larva-projectile-biter-poison", {
      native = true,
      tamed = true,
      character = true,
      tree = true,
      chest = false,
      rock = false,
    })
  end
)

test(
  "an acid landing hurts a native, a chest, a character, a tamed monster and a tree, not a rock",
  function()
    landing(1260, "ao-larva-projectile-spitter-acid", {
      native = true,
      tamed = true,
      chest = true,
      character = true,
      tree = true,
      rock = false,
    })
  end
)

local ALL_HURT = {
  native = true,
  tamed = true,
  chest = true,
  character = true,
  tree = true,
  rock = true,
}

test("a grenade landing hurts every kind of target", function()
  landing(1340, "ao-larva-projectile-biter-grenade", ALL_HURT)
end)

test("a cluster landing hurts every kind of target", function()
  landing(1380, "ao-larva-projectile-biter-cluster", ALL_HURT)
end)

test("a flame landing burns all but a rock and sets no tree alight", function()
  landing(1420, "ao-larva-projectile-biter-flame", {
    native = true,
    tamed = true,
    chest = true,
    character = true,
    tree = true,
    rock = false,
  }, function(to)
    local fires = surface().find_entities_filtered({
      name = { Names.TREE_FIRE, Names.FLAME_TRAIL },
      position = to,
      radius = 6,
    })
    local count = 0
    for _, blaze in pairs(fires) do
      count = count + (blaze.name == Names.TREE_FIRE and 1 or 0)
      blaze.destroy()
    end
    assert(count == 0, count .. " tree fires at the landing")
  end)
end)

tags("space-age")
test("a tesla landing hurts creatures only", function()
  landing(1460, "ao-larva-projectile-biter-tesla", {
    native = true,
    tamed = true,
    character = true,
    tree = false,
    chest = false,
    rock = false,
  })
end)

test("an atomic larva lands with the landing blast of an explosive rocket", function()
  -- The check unloads the tamed monsters before the test destroys them,
  -- so no atomic monster stays in storage.loaded.
  landing(1540, "ao-larva-projectile-biter-atomic", ALL_HURT, function(to)
    for _, unit in ipairs(Helpers.tamed_units(to)) do
      Helpers.unload(unit)
    end
  end)
end)

test("a slowdown landing slows and takes no health", function()
  local from, to = { 1100, 1500 }, { 1120, 1500 }
  Helpers.arena(surface(), to)
  local native = surface().create_entity({
    name = "medium-biter",
    position = { to[1] + 1, to[2] },
    force = "enemy",
  })
  native.disabled_by_script = true
  local car =
    surface().create_entity({ name = "car", position = { to[1] - 2, to[2] }, force = "player" })
  -- The hatched monster's aura could slow the targets too. The test
  -- empties the live step for its ticks and puts it back in the callback.
  local live = Damage.live
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.live = function() end
  local ok, err = pcall(Helpers.fire, from, to, "ao-larva-projectile-biter-slowdown")
  if not ok then
    Damage.live = live
    settle_blast(to, { native = native, car = car }, nil)
    error(err)
  end
  local landed_ok, landed_err = pcall(Helpers.once_landed, to, 1, 300, function(hatched)
    Damage.live = live
    local stickers = {
      native = native.valid and #(native.stickers or {}) or -1,
      car = car.valid and #(car.stickers or {}) or -1,
    }
    local whole = {
      native = native.valid and native.health == native.max_health,
      car = car.valid and car.health == car.max_health,
    }
    settle_blast(to, { native = native, car = car }, nil)
    assert(hatched, "the monster did not hatch within 300 ticks")
    assert(stickers.native == 1, stickers.native .. " stickers on the native")
    assert(stickers.car == 1, stickers.car .. " stickers on the car")
    assert(whole.native, "the native lost health")
    assert(whole.car, "the car lost health")
  end)
  if not landed_ok then
    Damage.live = live
    error(landed_err)
  end
end)

test("the blast of a rocket without a launcher still follows the payload", function()
  local from, to = { 1100, 780 }, { 1120, 780 }
  Helpers.arena(surface(), to)
  local targets = {
    native = surface().create_entity({
      name = "medium-biter",
      position = { to[1] + 1, to[2] },
      force = "enemy",
    }),
    chest = surface().create_entity({
      name = "wooden-chest",
      position = { to[1], to[2] + 1.5 },
      force = "player",
    }),
    rival = rival_chest({ to[1] - 1.5, to[2] + 1.5 }),
  }
  targets.native.disabled_by_script = true
  Helpers.fire(from, to, "ao-larva-projectile-spitter-acid")
  Helpers.once_landed(to, 1, 300, function(hatched)
    local hurt = settle_blast(to, targets, nil)
    assert(hatched, "the monster did not hatch within 300 ticks")
    assert(hurt.native, "the native is untouched")
    assert(hurt.chest, "the player chest is untouched")
    assert(hurt.rival, "the rival chest is untouched")
  end)
end)

test(
  "an explosive landing still hurts the launcher's own chest when its force has friendly fire off",
  function()
    local player = game.forces["player"]
    local old = player.friendly_fire
    local from, to = { 1100, 1300 }, { 1120, 1300 }
    Helpers.arena(surface(), to)
    local launcher = surface().create_entity({
      name = Names.LAUNCHER,
      position = from,
      force = "player",
    })
    local chest = Helpers.chest(surface(), { to[1] + 1, to[2] })
    local plain = Helpers.chest(surface(), { from[1] + 5, from[2] })
    -- A plain hit is the control: with friendly fire off, the engine
    -- swallows it. The flag goes back in the landing callback, or at
    -- once when the shot itself fails.
    player.friendly_fire = false
    plain.damage(10, "player", "explosion")
    local plain_whole = plain.health == plain.max_health
    plain.destroy()
    local ok, err = pcall(Helpers.fire, from, to, "ao-larva-projectile-biter-explosive", launcher)
    if not ok then
      player.friendly_fire = old
      settle_blast(to, { chest = chest }, launcher)
      error(err)
    end
    Helpers.once_landed(to, 1, 300, function(hatched)
      player.friendly_fire = old
      local hurt = settle_blast(to, { chest = chest }, launcher)
      assert(plain_whole, "control: a plain hit hurt the chest, so the engine does not swallow it")
      assert(hatched, "the monster did not hatch within 300 ticks")
      assert(hurt.chest, "the chest is untouched")
    end)
  end
)

test("a larva rocket that lands in water sets off its payload through the queue", function()
  local from, to = { 1100, 820 }, { 1130, 820 }
  Helpers.arena(surface(), to)
  local tiles = {}
  for x = -10, 10 do
    for y = -10, 10 do
      tiles[#tiles + 1] = { name = "deepwater", position = { to[1] + x, to[2] + y } }
    end
  end
  surface().set_tiles(tiles)
  -- A death of an earlier test can reach the queue in the same ticks,
  -- so the test counts only the detonations at the landing spot.
  local queue, queued = Damage.queue, 0
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.queue = function(on, position, payloads, force)
    if math.abs(position.x - to[1]) < 1 and math.abs(position.y - to[2]) < 1 then
      queued = queued + #payloads
    end
    return queue(on, position, payloads, force)
  end
  local ok, err = pcall(Helpers.fire, from, to, "ao-larva-projectile-biter-poison")
  if not ok then
    Damage.queue = queue
    error(err)
  end
  after_ticks(120, function()
    Damage.queue = queue
    local clouds = surface().find_entities_filtered({
      position = to,
      radius = 6,
      name = Names.CLOUD,
    })
    local force = clouds[1] and clouds[1].force.name
    for _, cloud in pairs(clouds) do
      cloud.destroy()
    end
    assert(#Helpers.tamed_units(to) == 0, "a monster hatched in the water")
    assert(queued == 1, queued .. " detonations queued")
    assert(force == Names.TAMED, "the cloud belongs to " .. tostring(force))
  end)
end)

test("a launcher fires on its own at a spawner in range", function()
  local position = { 1100, 900 }
  local target = { position[1] + 30, position[2] }
  Helpers.arena(surface(), position, 96)
  local spawner = surface().create_entity({
    name = "biter-spawner",
    position = target,
    force = "enemy",
  })
  spawner.disabled_by_script = true
  local launcher = Helpers.launcher(
    surface(),
    position,
    Names.LAUNCHER,
    { name = "ao-biter-larva-acid", count = 1 }
  )
  after_ticks(10 * 60, function()
    local fired = Helpers.ammo(launcher) == 0
    -- The shot landed if the spawner took damage or a tamed unit hatched.
    local hit = not spawner.valid or spawner.health < spawner.max_health
    local hatched = #Helpers.tamed_units(target) > 0
    -- Vanilla artillery in later tests reaches this far, so nothing stays.
    if spawner.valid then
      spawner.destroy()
    end
    launcher.destroy()
    assert(fired, "the launcher did not fire")
    assert(hit or hatched, "the shot did not land at the spawner")
  end)
end)

test("a launcher does not fire on its own at a lone biter", function()
  local position = { 1100, 980 }
  local target = { position[1] + 30, position[2] }
  Helpers.arena(surface(), position, 96)
  local biter =
    surface().create_entity({ name = "small-biter", position = target, force = "enemy" })
  biter.disabled_by_script = true
  local launcher = Helpers.launcher(
    surface(),
    position,
    Names.LAUNCHER,
    { name = "ao-biter-larva-acid", count = 1 }
  )
  after_ticks(10 * 60, function()
    local held = Helpers.ammo(launcher) == 1
    biter.destroy()
    launcher.destroy()
    assert(held, "the launcher fired at a biter")
  end)
end)

-- A larva launcher and a vanilla artillery turret side by side, each
-- with one round, and a flare 40 tiles away.
local function flare_pair(y, flare)
  local position = { 1100, y }
  Helpers.arena(surface(), position, 96)
  local larva = Helpers.launcher(
    surface(),
    position,
    Names.LAUNCHER,
    { name = "ao-biter-larva-acid", count = 1 }
  )
  local vanilla = Helpers.launcher(
    surface(),
    { position[1], position[2] + 6 },
    "artillery-turret",
    { name = "artillery-shell", count = 1 }
  )
  local target = { position[1] + 40, position[2] + 3 }
  local lit = surface().create_entity({
    name = flare,
    position = target,
    force = "player",
    movement = { 0, 0 },
    height = 0,
    vertical_speed = 0,
    frame_speed = 1,
  })
  return larva, vanilla, lit
end

-- Reads which of the two fired, then removes all three entities, so a
-- failed assert cannot leave a flare or a turret for the next test.
local function settle(larva, vanilla, lit)
  local larva_fired, vanilla_fired = Helpers.ammo(larva) == 0, Helpers.ammo(vanilla) == 0
  -- A larva flare stick also leaves its laser dot.
  if lit.valid then
    Helpers.destroy_all(lit.surface.find_entities_filtered({
      name = Names.FLARE_DOT,
      position = lit.position,
      radius = 0.5,
    }))
  end
  for _, entity in pairs({ larva, vanilla, lit }) do
    if entity.valid then
      entity.destroy()
    end
  end
  return larva_fired, vanilla_fired
end

test("a larva flare fires a larva launcher and not vanilla artillery", function()
  local larva, vanilla, lit = flare_pair(1060, Names.FLARE)
  after_ticks(10 * 60, function()
    local larva_fired, vanilla_fired = settle(larva, vanilla, lit)
    assert(larva_fired, "the larva launcher did not fire")
    assert(not vanilla_fired, "vanilla artillery fired at a larva flare")
  end)
end)

test("a vanilla flare fires vanilla artillery and not a larva launcher", function()
  local larva, vanilla, lit = flare_pair(1140, "artillery-flare")
  after_ticks(10 * 60, function()
    local larva_fired, vanilla_fired = settle(larva, vanilla, lit)
    assert(vanilla_fired, "vanilla artillery did not fire")
    assert(not larva_fired, "the larva launcher fired at a vanilla flare")
  end)
end)

-- With no vanilla artillery to use up the flare first, the larva
-- launcher must still ignore a vanilla flare (play test, 2026-11-27).
test("a vanilla flare alone does not fire a larva launcher", function()
  local larva, vanilla, lit = flare_pair(1220, "artillery-flare")
  vanilla.destroy()
  after_ticks(15 * 60, function()
    local larva_fired = Helpers.ammo(larva) == 0
    for _, entity in pairs({ larva, lit }) do
      if entity.valid then
        entity.destroy()
      end
    end
    assert(not larva_fired, "the larva launcher fired at a vanilla flare")
  end)
end)

test("a rocket that spoils in the launcher hatches its monster beside it", function()
  local position = { 1300, 760 }
  Helpers.arena(surface(), position, 96)
  local launcher = Helpers.launcher(
    surface(),
    position,
    Names.LAUNCHER,
    { name = "ao-biter-larva-acid", count = 1 }
  )
  Helpers.spoil(launcher.get_inventory(defines.inventory.artillery_turret_ammo)[1])
  after_ticks(2, function()
    assert(Helpers.ammo(launcher) == 0, "the rocket is still in the launcher")
    local units = Helpers.tamed_units(position)
    assert(#units == 1, #units .. " tamed units")
    local entry = storage.loaded[units[1].unit_number]
    assert(entry and entry.payloads[1] == "acid", "no loaded entry")
    local distance =
      math.sqrt((units[1].position.x - position[1]) ^ 2 + (units[1].position.y - position[2]) ^ 2)
    assert(distance < 8, "the monster hatched " .. distance .. " tiles away")
  end)
end)

-- A stand-in for a player that records the sounds played for it alone,
-- and the sounds played on its surface for everyone.
local function stand_in()
  local calls, public = {}, {}
  local s = surface()
  local fake_surface = setmetatable({
    play_sound = function(spec)
      public[#public + 1] = spec
    end,
  }, { __index = s })
  local player = {
    surface = fake_surface,
    position = { 3, 4 },
    play_sound = function(spec)
      calls[#calls + 1] = spec
      s.play_sound(spec)
    end,
  }
  return player, calls, public
end

test("the larva targeting remote clicks for its user alone", function()
  local player, calls, public = stand_in()
  LauncherShell.click(Names.REMOTE, player)
  assert(#calls == 1, "no click")
  assert(calls[1].path == Names.REMOTE_CLICK, "the wrong sound")
  assert(calls[1].position == nil, "a click in the world")
  assert(#public == 0, "other players hear the click")
end)

test("the capsule handler clicks for the remote's user, and for no one without a player", function()
  local player, calls = stand_in()
  local function get_player(index)
    return index == 7 and player or nil
  end
  LauncherShell.on_capsule({ item = { name = Names.REMOTE }, player_index = 7 }, get_player)
  assert(#calls == 1, "no click for the remote's user")
  LauncherShell.on_capsule({ item = { name = Names.REMOTE }, player_index = 8 }, get_player)
  assert(#calls == 1, "a click without a player")
end)

test("another capsule makes no click", function()
  local player, calls = stand_in()
  LauncherShell.click("grenade", player)
  LauncherShell.click("artillery-targeting-remote", player)
  assert(#calls == 0, "a click for another capsule")
end)

test("the larva launcher fires a larva with two payloads", function()
  local position = { 1100, 1020 }
  local target = { position[1] + 30, position[2] }
  Helpers.arena(surface(), position, 96)
  local spawner = surface().create_entity({
    name = "biter-spawner",
    position = target,
    force = "enemy",
  })
  spawner.disabled_by_script = true
  local launcher = Helpers.launcher(
    surface(),
    position,
    Names.LAUNCHER,
    { name = "ao-biter-larva-acid-poison", count = 1 }
  )
  local loaded = Helpers.ammo(launcher)
  if loaded ~= 1 then
    Helpers.destroy_all({ spawner, launcher })
    error("the launcher took " .. loaded .. " larvae with two payloads, not 1")
  end
  after_ticks(10 * 60, function()
    local fired = Helpers.ammo(launcher) == 0
    local hit = not spawner.valid or spawner.health < spawner.max_health
    local units = Helpers.tamed_units(target)
    local hatched = #units > 0
    local entry = hatched and storage.loaded[units[1].unit_number]
    local payloads = entry and { table.unpack(entry.payloads) }
    for _, unit in ipairs(units) do
      Helpers.unload(unit)
    end
    Helpers.destroy_all(units)
    Helpers.destroy_all({ spawner, launcher })
    Helpers.put_out(target)
    Helpers.destroy_all(surface().find_entities_filtered({
      name = { Names.PUDDLE, Names.CLOUD, Names.PUFF },
      position = target,
      radius = 12,
    }))
    assert(fired, "the launcher did not fire")
    assert(hit or hatched, "the shot did not land at the spawner")
    if hatched then
      assert(
        payloads and #payloads == 2 and payloads[1] == "acid" and payloads[2] == "poison",
        "the monster has the wrong payloads"
      )
    end
  end)
end)
