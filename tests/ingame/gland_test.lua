-- The slowdown, flame and tesla payloads. Each test has a spot of its
-- own on the row y = 8000, from x = 4000.5 on, at least 100 tiles from
-- the next. A spot is at the middle of a tile.
local Balance = require("core.balance")
local Damage = require("shell.damage")
local Helpers = require("__abominable-ordnance__/tests/ingame/helpers")
local Names = require("core.names")

local surface = function()
  return game.surfaces[1]
end

test("a live effect with no look-alike raises no error", function()
  local spot = { 4000.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter =
    surface().create_entity({ name = "medium-biter", position = spot, force = Names.TAMED })
  biter.disabled_by_script = true
  local id = biter.unit_number
  storage.loaded[id] = { unit = biter, payloads = { "tesla" }, test = true }
  local function others()
    local count = 0
    for _, e in pairs(surface().find_entities_filtered({ position = spot, radius = 10 })) do
      if e ~= biter then
        count = count + 1
      end
    end
    return count
  end
  local before = others()
  local ok, err = pcall(Damage.live, storage.loaded[id], Names.TAMED)
  local after = others()
  storage.loaded[id] = nil
  Helpers.destroy_all({ biter })
  assert(ok, err)
  assert(before == after, "the live effect made " .. (after - before) .. " entities")
end)

local function at(spot)
  return { x = spot[1], y = spot[2] }
end

local function hurt(entity)
  return not entity.valid or entity.health < entity.max_health
end

local function whole(entity)
  return entity.valid and entity.health == entity.max_health
end

-- The number of slow stickers on an entity, or -1 when the entity no
-- longer exists.
local function stickers_of(entity)
  if not entity.valid then
    return -1
  end
  local count = 0
  for _, sticker in pairs(entity.stickers or {}) do
    if sticker.name == Names.SLOW_STICKER then
      count = count + 1
    end
  end
  return count
end

-- A native or tamed monster that stands still.
local function still(name, position, force)
  local biter = surface().create_entity({ name = name, position = position, force = force })
  biter.disabled_by_script = true
  return biter
end

-- A tamed monster with a loaded entry, as a live effect reads it.
local function loaded(spot, payload)
  local biter = still("medium-biter", spot, Names.TAMED)
  local entry = { unit = biter, payloads = { payload }, test = true }
  storage.loaded[biter.unit_number] = entry
  return biter, entry
end

local function unload(biter)
  if biter.valid then
    storage.loaded[biter.unit_number] = nil
  end
end

-- Destroys each fire and look-alike flame within 6 tiles of a spot.
local function put_out(spot)
  for _, fire in
    pairs(surface().find_entities_filtered({
      name = { Names.TREE_FIRE, Names.FLAME, Names.FLAME_TRAIL },
      position = spot,
      radius = 6,
    }))
  do
    fire.destroy()
  end
end

local function count_named(name, spot, radius)
  return #surface().find_entities_filtered({ name = name, position = spot, radius = radius })
end

local function destroy_named(name, spot, radius)
  for _, entity in
    pairs(surface().find_entities_filtered({ name = name, position = spot, radius = radius }))
  do
    entity.destroy()
  end
end

-- Runs one detonation of a payload at a spot on a queue and a hazard
-- table of its own, with one hazard pass. Other tests leave entries in
-- the shared tables. Then read(spot) runs in the same tick, before the
-- fires of the flame go out. It returns what read returns.
local function detonate(spot, payload, read)
  local fields = { "detonations", "detonation_counter" }
  for _, field in ipairs(Helpers.HAZARD_FIELDS) do
    fields[#fields + 1] = field
  end
  local result
  local ok, err = pcall(Helpers.without, fields, function()
    storage.hazards, storage.hazard_counter = {}, 0
    Damage.queue(surface(), at(spot), { payload }, Names.TAMED)
    Damage.run_detonations()
    Damage.run_hazards(game.tick)
    result = read and read(spot)
  end)
  put_out(spot)
  assert(ok, err)
  return result
end

local function flame_scene(spot, tree_count)
  local scene = {
    biter = still("big-biter", { spot[1] + 1.5, spot[2] }, "enemy"),
    chest = Helpers.chest(surface(), { spot[1] - 1.5, spot[2] }),
    rock = surface().create_entity({ name = "big-rock", position = { spot[1], spot[2] - 2 } }),
    trees = {},
  }
  for i = 1, tree_count do
    scene.trees[i] =
      surface().create_entity({ name = "tree-01", position = { spot[1] - 1 + i, spot[2] + 2 } })
  end
  return scene
end

local function scene_things(scene)
  local things = { scene.biter, scene.chest, scene.rock }
  for _, tree in ipairs(scene.trees) do
    things[#things + 1] = tree
  end
  return things
end

test("a flame death burns creatures, plants and buildings, and no rock", function()
  local spot = { 4100.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local scene = flame_scene(spot, 1)
  local ok, flames = pcall(detonate, spot, "flame", function(s)
    return count_named(Names.FLAME, s, 6)
  end)
  local result = {
    biter = hurt(scene.biter),
    tree = hurt(scene.trees[1]),
    chest = hurt(scene.chest),
    rock = hurt(scene.rock),
  }
  Helpers.destroy_all(scene_things(scene))
  assert(ok, flames)
  assert(result.biter, "the burst spared the biter")
  assert(result.tree, "the burst spared the tree")
  assert(result.chest, "the burst spared the chest")
  assert(not result.rock, "the burst hurt the rock")
  assert(flames == 5, flames .. " flames")
end)

test("a flame death sets a tree alight", function()
  local spot = { 4200.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local scene = flame_scene(spot, 3)
  local ok, fires = pcall(detonate, spot, "flame", function(s)
    return count_named(Names.TREE_FIRE, s, 3)
  end)
  Helpers.destroy_all(scene_things(scene))
  assert(ok, fires)
  assert(fires >= 1, "no tree burns")
end)

test("a flame death sets at most 10 trees alight", function()
  local spot = { 5800.5, 8000.5 }
  Helpers.arena(surface(), spot)
  -- No natural tree may stand in range, or it would add a fire.
  for _, tree in
    pairs(surface().find_entities_filtered({ position = spot, radius = 8, type = "tree" }))
  do
    tree.destroy()
  end
  -- Tile centres inside the radius of 3 tiles, one tree on each: 14 of
  -- the 24 tiles of the square of 5 by 5 that surround the spot.
  local trees = {}
  for dx = -2, 2 do
    for dy = -2, 2 do
      if (dx ~= 0 or dy ~= 0) and #trees < 14 then
        trees[#trees + 1] =
          surface().create_entity({ name = "tree-01", position = { spot[1] + dx, spot[2] + dy } })
      end
    end
  end
  local ok, fires = pcall(detonate, spot, "flame", function(s)
    return count_named(Names.TREE_FIRE, s, 4)
  end)
  Helpers.destroy_all(trees)
  put_out(spot)
  assert(ok, fires)
  assert(#trees == 14, #trees .. " trees were placed")
  local limit = Balance.payload_damage.flame.trees
  assert(fires == limit, fires .. " tree fires, expected " .. limit)
end)

test("a flame death burns with no tree fire prototype", function()
  local spot = { 4300.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local scene = flame_scene(spot, 3)
  local exists = Damage.entity_exists
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.entity_exists = function(name)
    if name == Names.TREE_FIRE or name == Names.FLAME then
      return false
    end
    return exists(name)
  end
  local ok, counts = pcall(detonate, spot, "flame", function(s)
    return { fire = count_named(Names.TREE_FIRE, s, 3), flame = count_named(Names.FLAME, s, 6) }
  end)
  Damage.entity_exists = exists
  local chest_hurt = hurt(scene.chest)
  Helpers.destroy_all(scene_things(scene))
  assert(ok, counts)
  assert(chest_hurt, "the burst spared the chest")
  assert(counts.fire == 0, counts.fire .. " tree fires")
  assert(counts.flame == 0, counts.flame .. " flames")
end)

test("a fire trail does not spread", function()
  local spot = { 4400.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "flame")
  local trees = {}
  for i = 1, 3 do
    trees[i] = surface().create_entity({ name = "tree-01", position = { spot[1] + i, spot[2] } })
  end
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local first = count_named(Names.FLAME_TRAIL, spot, 5)
  unload(biter)
  Helpers.destroy_all({ biter })
  if not (ok and first == 1) then
    Helpers.destroy_all(trees)
    put_out(spot)
    error(ok and (first .. " trails after the first visit") or err)
  end
  after_ticks(180, function()
    local trail = count_named(Names.FLAME_TRAIL, spot, 5)
    local fires = count_named(Names.TREE_FIRE, spot, 5)
    put_out(spot)
    Helpers.destroy_all(trees)
    assert(trail == 0, trail .. " trails")
    assert(fires == 0, fires .. " tree fires")
  end)
end)

test("a flame burst is gone when its hazard ends", function()
  local spot = { 5500.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local flame = surface().create_entity({ name = Names.FLAME, position = at(spot) })
  assert(flame and flame.valid, "the flame was not created")
  after_ticks(450, function()
    local mid = count_named(Names.FLAME, spot, 3)
    if mid ~= 1 then
      put_out(spot)
      error(mid .. " flames after 450 ticks")
    end
    after_ticks(300, function()
      local count = count_named(Names.FLAME, spot, 3)
      put_out(spot)
      assert(count == 0, count .. " flames after 750 ticks")
    end)
  end)
end)

test("a fire trail hurts a native and spares its pack", function()
  local spot = { 4500.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "flame")
  local pack = still("big-biter", { spot[1] - 0.5, spot[2] }, Names.TAMED)
  local native = still("big-biter", { spot[1] + 0.5, spot[2] }, "enemy")
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local result = { native = hurt(native), pack = hurt(pack) }
  unload(biter)
  put_out(spot)
  Helpers.destroy_all({ biter, pack, native })
  assert(ok, err)
  assert(result.native, "the trail spared the native")
  assert(not result.pack, "the trail hurt the pack")
end)

test("a slowdown death slows mobile targets and takes no health", function()
  local spot = { 4600.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local native = still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local car =
    surface().create_entity({ name = "car", position = { spot[1] - 3, spot[2] }, force = "player" })
  local pack = still("big-biter", { spot[1], spot[2] + 2 }, Names.TAMED)
  local spider = surface().create_entity({
    name = "spidertron",
    position = { spot[1] + 3, spot[2] + 3 },
    force = "player",
  })
  local ok, bursts = pcall(detonate, spot, "slowdown", function(s)
    return count_named(Names.SLOW_BURST, s, 1)
  end)
  local things = { native, car, pack, spider }
  local stickers, full = {}, {}
  for i, entity in ipairs(things) do
    stickers[i], full[i] = stickers_of(entity), whole(entity)
  end
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all(things)
  assert(ok, bursts)
  for i, name in ipairs({ "native", "car", "tamed biter", "spidertron" }) do
    assert(stickers[i] == 1, stickers[i] .. " stickers on the " .. name)
    assert(full[i], "the " .. name .. " lost health")
  end
  assert(bursts == 1, bursts .. " bursts")
end)

tags("space-age")
test("a slowdown death slows a pentapod", function()
  local spot = { 5600.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local pentapod = still("small-strafer-pentapod", { spot[1] + 2, spot[2] }, "enemy")
  local ok, err = pcall(detonate, spot, "slowdown")
  local count = stickers_of(pentapod)
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all({ pentapod })
  assert(ok, err)
  assert(count == 1, count .. " stickers on the pentapod")
end)

test("a slowdown death with no sticker prototype raises no error", function()
  local spot = { 5700.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local native = still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local exists = Damage.entity_exists
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.entity_exists = function(name)
    return name ~= Names.SLOW_STICKER and exists(name)
  end
  local ok, err = pcall(detonate, spot, "slowdown")
  Damage.entity_exists = exists
  local count = stickers_of(native)
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all({ native })
  assert(ok, err)
  assert(count == 0, count .. " stickers on the native")
end)

test("a slowdown death spares what cannot move", function()
  local spot = { 4700.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local tree = surface().create_entity({ name = "tree-01", position = { spot[1] + 2, spot[2] } })
  local chest = Helpers.chest(surface(), { spot[1] - 2, spot[2] })
  local ok, err = pcall(detonate, spot, "slowdown")
  local counts = { stickers_of(tree), stickers_of(chest) }
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all({ tree, chest })
  assert(ok, err)
  assert(counts[1] == 0, counts[1] .. " stickers on the tree")
  assert(counts[2] == 0, counts[2] .. " stickers on the chest")
end)

test("a slowdown aura slows a native and a player, and spares its pack", function()
  local spot = { 4800.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "slowdown")
  local pack = still("big-biter", { spot[1] - 2, spot[2] }, Names.TAMED)
  local native = still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local character = Helpers.character(surface(), { spot[1], spot[2] + 2 })
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local counts = {
    native = stickers_of(native),
    character = stickers_of(character),
    pack = stickers_of(pack),
    puffs = count_named(Names.SLOW_PUFF, spot, 1),
  }
  unload(biter)
  destroy_named(Names.SLOW_PUFF, spot, 6)
  Helpers.destroy_all({ biter, pack, native, character })
  assert(ok, err)
  assert(counts.native == 1, counts.native .. " stickers on the native")
  assert(counts.character == 1, counts.character .. " stickers on the character")
  assert(counts.pack == 0, counts.pack .. " stickers on the pack")
  assert(counts.puffs == 1, counts.puffs .. " puffs")
end)

-- Natives on a ring around a spot.
local function ring(spot, count, radius, name)
  local natives = {}
  for i = 1, count do
    local angle = i * 2 * math.pi / count
    natives[i] = still(
      name or "big-biter",
      { spot[1] + radius * math.cos(angle), spot[2] + radius * math.sin(angle) },
      "enemy"
    )
  end
  return natives
end

local function count_hurt(entities)
  local count = 0
  for _, entity in ipairs(entities) do
    if hurt(entity) then
      count = count + 1
    end
  end
  return count
end

test("a slowdown aura slows at most 8 targets", function()
  local spot = { 4900.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "slowdown")
  local natives = ring(spot, 12, 2)
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local slowed = 0
  local limit = Balance.payload_damage.slow_aura.max_targets
  for _, native in ipairs(natives) do
    slowed = slowed + math.min(stickers_of(native), 1)
  end
  unload(biter)
  destroy_named(Names.SLOW_PUFF, spot, 6)
  Helpers.destroy_all(natives)
  Helpers.destroy_all({ biter })
  assert(ok, err)
  assert(slowed == limit, slowed .. " slowed natives")
end)

tags("space-age")
test("a tesla death hurts creatures only", function()
  local spot = { 5000.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local native = still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local tree = surface().create_entity({ name = "tree-01", position = { spot[1], spot[2] + 2 } })
  local chest = Helpers.chest(surface(), { spot[1] - 2, spot[2] })
  local nest = surface().create_entity({
    name = "biter-spawner",
    position = { spot[1], spot[2] - 4 },
    force = "enemy",
  })
  local ok, beams = pcall(detonate, spot, "tesla", function(s)
    return count_named(Names.BEAM, s, 8)
  end)
  local result = { hurt(native), hurt(tree), hurt(chest), hurt(nest) }
  destroy_named(Names.BEAM, spot, 8)
  Helpers.destroy_all({ native, tree, chest, nest })
  assert(ok, beams)
  assert(result[1], "the arc spared the biter")
  assert(not result[2], "the arc hurt the tree")
  assert(not result[3], "the arc hurt the chest")
  assert(not result[4], "the arc hurt the nest")
  assert(beams >= 1, "no beam")
end)

tags("space-age")
test("a tesla death hits at most 10 creatures", function()
  local spot = { 5100.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local natives = ring(spot, 14, 4)
  local ok, err = pcall(detonate, spot, "tesla")
  local count = count_hurt(natives)
  destroy_named(Names.BEAM, spot, 8)
  Helpers.destroy_all(natives)
  assert(ok, err)
  assert(count == Balance.payload_damage.tesla.max_targets, count .. " creatures hurt")
end)

tags("space-age")
test("a tesla arc hits at most 3 creatures and spares its pack", function()
  local spot = { 5200.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "tesla")
  local pack = still("big-biter", { spot[1] - 1, spot[2] }, Names.TAMED)
  local natives = ring(spot, 5, 1.5)
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local count, pack_hurt = count_hurt(natives), hurt(pack)
  unload(biter)
  destroy_named(Names.BEAM, spot, 8)
  Helpers.destroy_all(natives)
  Helpers.destroy_all({ biter, pack })
  assert(ok, err)
  assert(count == Balance.payload_damage.arc.max_targets, count .. " natives hurt")
  assert(not pack_hurt, "the arc hurt the pack")
end)

tags("space-age")
test("a tesla arc reaches a player", function()
  local spot = { 5300.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = loaded(spot, "tesla")
  local character = Helpers.character(surface(), { spot[1] + 1.5, spot[2] })
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local character_hurt = hurt(character)
  unload(biter)
  destroy_named(Names.BEAM, spot, 8)
  Helpers.destroy_all({ biter, character })
  assert(ok, err)
  assert(character_hurt, "the arc spared the character")
end)

test("a hit with a missing beam raises no error", function()
  local spot = { 5400.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local chest = Helpers.chest(surface(), { spot[1] + 1, spot[2] })
  local ok, err = pcall(Damage.hit, {
    surface = surface(),
    position = at(spot),
    radius = 4,
    payload = "explosive",
    damage = 50,
    force = Names.TAMED,
    beam = { name = "ao-no-such-beam", position = at(spot) },
  })
  local chest_hurt = hurt(chest)
  Helpers.destroy_all({ chest })
  assert(ok, err)
  assert(chest_hurt, "the hit spared the chest")
end)
