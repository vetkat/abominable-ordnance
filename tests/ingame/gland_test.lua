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

local function whole(entity)
  return entity.valid and entity.health == entity.max_health
end

local function destroy_named(name, spot, radius)
  for _, entity in
    pairs(surface().find_entities_filtered({ name = name, position = spot, radius = radius }))
  do
    entity.destroy()
  end
end

local function flame_scene(spot, tree_count)
  local scene = {
    biter = Helpers.still("big-biter", { spot[1] + 1.5, spot[2] }, "enemy"),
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
  local ok, flames = pcall(Helpers.detonate, spot, { "flame" }, function(s)
    return Helpers.count_named(Names.FLAME, s, 6)
  end)
  local result = {
    biter = Helpers.hurt(scene.biter),
    tree = Helpers.hurt(scene.trees[1]),
    chest = Helpers.hurt(scene.chest),
    rock = Helpers.hurt(scene.rock),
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
  local ok, fires = pcall(Helpers.detonate, spot, { "flame" }, function(s)
    return Helpers.count_named(Names.TREE_FIRE, s, 3)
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
  local ok, fires = pcall(Helpers.detonate, spot, { "flame" }, function(s)
    return Helpers.count_named(Names.TREE_FIRE, s, 4)
  end)
  Helpers.destroy_all(trees)
  Helpers.put_out(spot)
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
  local ok, counts = pcall(Helpers.detonate, spot, { "flame" }, function(s)
    return {
      fire = Helpers.count_named(Names.TREE_FIRE, s, 3),
      flame = Helpers.count_named(Names.FLAME, s, 6),
    }
  end)
  Damage.entity_exists = exists
  local chest_hurt = Helpers.hurt(scene.chest)
  Helpers.destroy_all(scene_things(scene))
  assert(ok, counts)
  assert(chest_hurt, "the burst spared the chest")
  assert(counts.fire == 0, counts.fire .. " tree fires")
  assert(counts.flame == 0, counts.flame .. " flames")
end)

test("a fire trail does not spread", function()
  local spot = { 4400.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "flame" })
  local trees = {}
  for i = 1, 3 do
    trees[i] = surface().create_entity({ name = "tree-01", position = { spot[1] + i, spot[2] } })
  end
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local first = Helpers.count_named(Names.FLAME_TRAIL, spot, 5)
  Helpers.unload(biter)
  Helpers.destroy_all({ biter })
  if not (ok and first == 1) then
    Helpers.destroy_all(trees)
    Helpers.put_out(spot)
    error(ok and (first .. " trails after the first visit") or err)
  end
  after_ticks(180, function()
    local trail = Helpers.count_named(Names.FLAME_TRAIL, spot, 5)
    local fires = Helpers.count_named(Names.TREE_FIRE, spot, 5)
    Helpers.put_out(spot)
    Helpers.destroy_all(trees)
    assert(trail == 0, trail .. " trails")
    assert(fires == 0, fires .. " tree fires")
  end)
end)

test("a flame burst is gone when its hazard ends", function()
  local spot = { 5500.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local flame = surface().create_entity({ name = Names.FLAME, position = Helpers.at(spot) })
  assert(flame and flame.valid, "the flame was not created")
  after_ticks(450, function()
    local mid = Helpers.count_named(Names.FLAME, spot, 3)
    if mid ~= 1 then
      Helpers.put_out(spot)
      error(mid .. " flames after 450 ticks")
    end
    after_ticks(300, function()
      local count = Helpers.count_named(Names.FLAME, spot, 3)
      Helpers.put_out(spot)
      assert(count == 0, count .. " flames after 750 ticks")
    end)
  end)
end)

test("a fire trail hurts a native and spares its pack", function()
  local spot = { 4500.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "flame" })
  local pack = Helpers.still("big-biter", { spot[1] - 0.5, spot[2] }, Names.TAMED)
  local native = Helpers.still("big-biter", { spot[1] + 0.5, spot[2] }, "enemy")
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local result = { native = Helpers.hurt(native), pack = Helpers.hurt(pack) }
  Helpers.unload(biter)
  Helpers.put_out(spot)
  Helpers.destroy_all({ biter, pack, native })
  assert(ok, err)
  assert(result.native, "the trail spared the native")
  assert(not result.pack, "the trail hurt the pack")
end)

test("a slowdown death slows mobile targets and takes no health", function()
  local spot = { 4600.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local native = Helpers.still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local car =
    surface().create_entity({ name = "car", position = { spot[1] - 3, spot[2] }, force = "player" })
  local pack = Helpers.still("big-biter", { spot[1], spot[2] + 2 }, Names.TAMED)
  local spider = surface().create_entity({
    name = "spidertron",
    position = { spot[1] + 3, spot[2] + 3 },
    force = "player",
  })
  local ok, bursts = pcall(Helpers.detonate, spot, { "slowdown" }, function(s)
    return Helpers.count_named(Names.SLOW_BURST, s, 1)
  end)
  local things = { native, car, pack, spider }
  local stickers, full = {}, {}
  for i, entity in ipairs(things) do
    stickers[i], full[i] = Helpers.stickers_of(entity), whole(entity)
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
  local pentapod = Helpers.still("small-strafer-pentapod", { spot[1] + 2, spot[2] }, "enemy")
  local ok, err = pcall(Helpers.detonate, spot, { "slowdown" })
  local count = Helpers.stickers_of(pentapod)
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all({ pentapod })
  assert(ok, err)
  assert(count == 1, count .. " stickers on the pentapod")
end)

test("a slowdown death with no sticker prototype raises no error", function()
  local spot = { 5700.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local native = Helpers.still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local exists = Damage.entity_exists
  ---@diagnostic disable-next-line: duplicate-set-field
  Damage.entity_exists = function(name)
    return name ~= Names.SLOW_STICKER and exists(name)
  end
  local ok, err = pcall(Helpers.detonate, spot, { "slowdown" })
  Damage.entity_exists = exists
  local count = Helpers.stickers_of(native)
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
  local ok, err = pcall(Helpers.detonate, spot, { "slowdown" })
  local counts = { Helpers.stickers_of(tree), Helpers.stickers_of(chest) }
  destroy_named(Names.SLOW_BURST, spot, 6)
  Helpers.destroy_all({ tree, chest })
  assert(ok, err)
  assert(counts[1] == 0, counts[1] .. " stickers on the tree")
  assert(counts[2] == 0, counts[2] .. " stickers on the chest")
end)

test("a slowdown aura slows a native and a player, and spares its pack", function()
  local spot = { 4800.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "slowdown" })
  local pack = Helpers.still("big-biter", { spot[1] - 2, spot[2] }, Names.TAMED)
  local native = Helpers.still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local character = Helpers.character(surface(), { spot[1], spot[2] + 2 })
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local counts = {
    native = Helpers.stickers_of(native),
    character = Helpers.stickers_of(character),
    pack = Helpers.stickers_of(pack),
    puffs = Helpers.count_named(Names.SLOW_PUFF, spot, 1),
  }
  Helpers.unload(biter)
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
    natives[i] = Helpers.still(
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
    if Helpers.hurt(entity) then
      count = count + 1
    end
  end
  return count
end

test("a slowdown aura slows at most 8 targets", function()
  local spot = { 4900.5, 8000.5 }
  Helpers.arena(surface(), spot)
  local biter, entry = Helpers.loaded_biter(spot, { "slowdown" })
  local natives = ring(spot, 12, 2)
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local slowed = 0
  local limit = Balance.payload_damage.slow_aura.max_targets
  for _, native in ipairs(natives) do
    slowed = slowed + math.min(Helpers.stickers_of(native), 1)
  end
  Helpers.unload(biter)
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
  local native = Helpers.still("big-biter", { spot[1] + 2, spot[2] }, "enemy")
  local tree = surface().create_entity({ name = "tree-01", position = { spot[1], spot[2] + 2 } })
  local chest = Helpers.chest(surface(), { spot[1] - 2, spot[2] })
  local nest = surface().create_entity({
    name = "biter-spawner",
    position = { spot[1], spot[2] - 4 },
    force = "enemy",
  })
  local ok, beams = pcall(Helpers.detonate, spot, { "tesla" }, function(s)
    return Helpers.count_named(Names.BEAM, s, 8)
  end)
  local result =
    { Helpers.hurt(native), Helpers.hurt(tree), Helpers.hurt(chest), Helpers.hurt(nest) }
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
  local ok, err = pcall(Helpers.detonate, spot, { "tesla" })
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
  local biter, entry = Helpers.loaded_biter(spot, { "tesla" })
  local pack = Helpers.still("big-biter", { spot[1] - 1, spot[2] }, Names.TAMED)
  local natives = ring(spot, 5, 1.5)
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local count, pack_hurt = count_hurt(natives), Helpers.hurt(pack)
  Helpers.unload(biter)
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
  local biter, entry = Helpers.loaded_biter(spot, { "tesla" })
  local character = Helpers.character(surface(), { spot[1] + 1.5, spot[2] })
  local ok, err = pcall(Damage.live, entry, Names.TAMED)
  local character_hurt = Helpers.hurt(character)
  Helpers.unload(biter)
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
    position = Helpers.at(spot),
    radius = 4,
    payload = "explosive",
    damage = 50,
    force = Names.TAMED,
    beam = { name = "ao-no-such-beam", position = Helpers.at(spot) },
  })
  local chest_hurt = Helpers.hurt(chest)
  Helpers.destroy_all({ chest })
  assert(ok, err)
  assert(chest_hurt, "the hit spared the chest")
end)
