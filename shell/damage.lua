-- Deals the payload damage in the game: the class of a target, the
-- targets of a payload in an area, one hit, the detonation queues and
-- the hazards.
-- This module is shell: it reads and writes the game. control.lua calls
-- it, and so do the in-game tests. The rules live in core/payloads.lua.
local Balance = require("core.balance")
local Forces = require("core.forces")
local Hazards = require("core.hazards")
local Names = require("core.names")
local Payloads = require("core.payloads")
local Trail = require("core.trail")

local Damage = {}

-- True when a prototype with this name exists. Another mod can remove
-- one.
function Damage.entity_exists(name)
  return prototypes.entity[name] ~= nil
end

-- The class sets, built once per load from the prototypes. Every client
-- builds the same sets from the same prototypes. The only later change
-- adds a payload's search types, which come from the same sets. So this
-- cache never differs between clients.
local classes

-- The creature names, the plant names, the rock names and the sorted
-- types of the creatures and of the plants. A rock is a simple-entity
-- with the rock flag of the deconstruction filter. A living entity
-- breathes air. A plant has the type tree or plant. A creature has any
-- other type.
local function build_classes()
  local creature, plant, rock = {}, {}, {}
  local creature_types, plant_types, seen = {}, {}, {}
  for name, proto in pairs(prototypes.entity) do
    if proto.type == "simple-entity" and proto.count_as_rock_for_filtered_deconstruction then
      rock[name] = true
    elseif proto.has_flag("breaths-air") then
      local is_plant = proto.type == "tree" or proto.type == "plant"
      if is_plant then
        plant[name] = true
      else
        creature[name] = true
      end
      if not seen[proto.type] then
        seen[proto.type] = true
        local types = is_plant and plant_types or creature_types
        types[#types + 1] = proto.type
      end
    end
  end
  table.sort(creature_types)
  table.sort(plant_types)
  return {
    creature = creature,
    plant = plant,
    rock = rock,
    creature_types = creature_types,
    plant_types = plant_types,
    search = {},
  }
end

local function class_sets()
  classes = classes or build_classes()
  return classes
end

-- The target class of an entity: creature, plant, rock or building.
---@param entity LuaEntity
function Damage.class_of(entity)
  local c = class_sets()
  if c.rock[entity.name] then
    return "rock"
  end
  if c.creature[entity.name] then
    return "creature"
  end
  if c.plant[entity.name] then
    return "plant"
  end
  return "building"
end

-- The type filter of a payload's search, or false to search everything.
-- A payload that hurts buildings searches everything, because a
-- building is any other entity. The others search their classes' types.
local function build_search(payload, c)
  if Payloads.hits(payload, "building") then
    return false
  end
  local types = {}
  if Payloads.hits(payload, "creature") then
    for _, t in ipairs(c.creature_types) do
      types[#types + 1] = t
    end
  end
  if Payloads.hits(payload, "plant") then
    for _, t in ipairs(c.plant_types) do
      types[#types + 1] = t
    end
  end
  if Payloads.hits(payload, "rock") then
    types[#types + 1] = "simple-entity"
  end
  return types
end

-- The type filter of a payload's search, or nil to search everything.
-- Each payload's filter is built once. The search only reads it.
local function search_types(payload)
  local c = class_sets()
  if c.search[payload] == nil then
    c.search[payload] = build_search(payload, c)
  end
  return c.search[payload] or nil
end

-- Every force but spare, in the game's own order, or nil when there is
-- no force to spare.
local function forces_but(spare)
  if not spare then
    return nil
  end
  local out = {}
  for name in pairs(game.forces) do
    if name ~= spare then
      out[#out + 1] = name
    end
  end
  return out
end

-- The entities with health within radius of a position that the
-- payload hurts. The search leaves out the entities of spare_force.
-- With a limit, it finds at most that many entities, so the spared
-- force never uses up the limit. The payload's rule filters them after.
function Damage.targets(surface, position, radius, payload, limit, spare_force)
  local types = search_types(payload)
  if types and #types == 0 then
    return {}
  end
  local out = {}
  local found = surface.find_entities_filtered({
    position = position,
    radius = radius,
    type = types,
    force = forces_but(spare_force),
    limit = limit,
  })
  for _, entity in pairs(found) do
    if entity.is_entity_with_health and Payloads.hits(payload, Damage.class_of(entity)) then
      out[#out + 1] = entity
    end
  end
  return out
end

-- The damage type of a payload, or nil when the payload is unknown or
-- another mod removed its damage type from damage_prototypes.
function Damage.damage_type(payload, damage_prototypes)
  local kind = Payloads.damage_type(payload)
  if kind and damage_prototypes[kind] then
    return kind
  end
  return nil
end

-- The mobile types: the entities that move and take a sticker. A
-- slowdown and an acid pool slow them. A sticker on any other type
-- raises an error, so a search for stickers names these types.
local MOBILE_TYPES = { "unit", "character", "spider-unit", "car", "spider-vehicle" }
local MOBILE = {}
for _, t in ipairs(MOBILE_TYPES) do
  MOBILE[t] = true
end

-- The sticker of a payload, or nil when it has none or entity_prototypes
-- lacks it as a sticker. Another mod can remove it or reuse its name.
function Damage.sticker(payload, entity_prototypes)
  local name = Payloads.sticker(payload)
  local proto = name and entity_prototypes[name]
  return proto and proto.type == "sticker" and name or nil
end

-- The force that deals an effect to a target. It is the dealing force,
-- or the neutral one when the target's friendly fire is off. The cache
-- holds one answer for each target force.
local function attacker_of(cache, dealer, target)
  local force = target.force
  local attacker = cache[force.name]
  if not attacker then
    attacker = Forces.attacker(dealer, force.name, force.friendly_fire)
    cache[force.name] = attacker
  end
  return attacker
end

-- Puts a sticker on a target and returns 1, or 0 when the game makes
-- none.
local function put_sticker(surface, name, target, force)
  local sticker = surface.create_entity({
    name = name,
    position = target.position,
    target = target,
    force = force,
  })
  return sticker and 1 or 0
end

-- Puts the slow sticker on each mobile target in a radius and returns
-- the number of stickers. opts has surface, position, radius and force
-- (a force name). It can have limit (the most targets) and spare_force
-- (a force name whose entities it spares). It deals no damage. It
-- does nothing when the sticker prototype is missing or not a sticker.
-- A second sticker replaces the first, so it never looks for one.
function Damage.slow(opts)
  local proto = Damage.entity_exists(Names.SLOW_STICKER) and prototypes.entity[Names.SLOW_STICKER]
  if not (proto and proto.type == "sticker") then
    return 0
  end
  local count = 0
  local attackers = {}
  local found = opts.surface.find_entities_filtered({
    position = opts.position,
    radius = opts.radius,
    type = MOBILE_TYPES,
    force = forces_but(opts.spare_force),
    limit = opts.limit,
  })
  for _, target in pairs(found) do
    if target.valid then
      count = count
        + put_sticker(
          opts.surface,
          Names.SLOW_STICKER,
          target,
          attacker_of(attackers, opts.force, target)
        )
    end
  end
  return count
end

-- Shows a beam from the source entity, or from the position, to a
-- target. It shows none when the prototype is missing.
local function show_beam(surface, beam, target)
  local source = beam.source and beam.source.valid and beam.source or nil
  surface.create_entity({
    name = beam.name,
    position = beam.position,
    source = source,
    source_position = not source and beam.position or nil,
    target = target,
    duration = Balance.payload_damage.beam_ticks,
  })
end

-- One hit of a payload. hit has surface, position, radius, payload,
-- damage and force (a force name). It may have cause (the entity that
-- set it off), skip (an entity the hit spares), spare_force (a force
-- name whose entities the hit spares), limit (the most entities its
-- search finds), sticker (a sticker name for each mobile survivor) and
-- beam (name, position and optional source entity: a beam from the
-- source or position to each target, before the damage).
-- A sticker takes the force that dealt the hit. The hit checks each
-- target first, because an earlier target's death can take a later one
-- with it, and another mod's death handler can destroy the cause. It
-- returns the targets that still exist, and the number of targets it
-- damaged plus the stickers it created, for the target budget. When
-- another mod removed the damage type, the hit deals no damage.
--
-- The natives may deal the hit for a force with friendly fire off. Then
-- the hit has no cause, because a cause from another force would
-- mislead.
function Damage.hit(hit)
  local kind = Damage.damage_type(hit.payload, prototypes.damage)
  if not kind then
    return {}, 0
  end
  local survivors, dealt = {}, 0
  -- A beam whose prototype is missing shows nothing.
  local beam = hit.beam and Damage.entity_exists(hit.beam.name) and hit.beam or nil
  -- The attacker for each target force, read once per hit.
  local attackers = {}
  local targets =
    Damage.targets(hit.surface, hit.position, hit.radius, hit.payload, hit.limit, hit.spare_force)
  for _, target in ipairs(targets) do
    if target.valid and target ~= hit.skip then
      local attacker = attacker_of(attackers, hit.force, target)
      local cause = hit.cause and hit.cause.valid and attacker == hit.force and hit.cause or nil
      if beam then
        show_beam(hit.surface, beam, target)
      end
      target.damage(hit.damage, attacker, kind, nil, cause)
      dealt = dealt + 1
      if target.valid then
        survivors[#survivors + 1] = target
        if hit.sticker and MOBILE[target.type] then
          dealt = dealt + put_sticker(hit.surface, hit.sticker, target, attacker)
        end
      end
    end
  end
  return survivors, dealt
end

-- Creates the fields of the queues and the hazards that are missing.
-- Setup.on_init calls it. A save from before the queues or the hazards
-- lacks them, and a mod update with the same version never runs
-- on_configuration_changed. So the queues and the hazard pass call it
-- too. No code creates storage.atomic_last_tick: each reader takes 0
-- when it is nil.
function Damage.ensure_storage()
  storage.detonations = storage.detonations or {}
  storage.detonation_counter = storage.detonation_counter or 0
  storage.atomic_detonations = storage.atomic_detonations or {}
  storage.atomic_counter = storage.atomic_counter or 0
  storage.hazards = storage.hazards or {}
  storage.hazard_counter = storage.hazard_counter or 0
end

-- Adds one detonation per payload to the queue. A payload with a queue
-- of its own, the atomic bomb, goes to the atomic queue. force is a
-- force name.
function Damage.queue(surface, position, payloads, force)
  Damage.ensure_storage()
  for _, payload in ipairs(payloads) do
    local d = {
      surface = surface.index,
      position = { x = position.x, y = position.y },
      payload = payload,
      force = force,
    }
    if Payloads.own_queue(payload) then
      storage.atomic_counter = storage.atomic_counter + 1
      storage.atomic_detonations[storage.atomic_counter] = d
    else
      storage.detonation_counter = storage.detonation_counter + 1
      storage.detonations[storage.detonation_counter] = d
    end
  end
end

-- Stores the hazard of a plan. Its first hit is due at once, so the
-- hazard pass deals it within its budget.
local function start_hazard(d, plan)
  Damage.ensure_storage()
  storage.hazard_counter = storage.hazard_counter + 1
  storage.hazards[storage.hazard_counter] = Hazards.new(
    d.surface,
    d.position,
    plan.hazard.payload,
    d.force,
    game.tick,
    plan.hazard.ticks,
    Balance.payload_damage.hazard_interval
  )
end

-- Sets up to ignite.trees trees alight within ignite.radius, for the
-- force of the detonation. The parameter ignite is plan.ignite.
local function ignite(surface, d, ignite_plan)
  local trees = surface.find_entities_filtered({
    position = d.position,
    radius = ignite_plan.radius,
    type = "tree",
    limit = ignite_plan.trees,
  })
  for _, tree in pairs(trees) do
    if tree.valid then
      surface.create_entity({
        name = ignite_plan.entity,
        position = tree.position,
        force = d.force,
      })
    end
  end
end

-- Runs one detonation: the death effect of one payload. A detonation
-- does nothing when its surface or force no longer exists. A hit has no
-- cause, because the monster no longer exists.
function Damage.detonate(d)
  local surface = game.get_surface(d.surface)
  -- When its force no longer exists, the queue drops the detonation.
  if not (surface and game.forces[d.force]) then
    return
  end
  for _, plan in ipairs(Payloads.on_death({ d.payload }, d.position, Damage.entity_exists)) do
    for _, entity in ipairs(plan.entities) do
      entity.force = d.force
      surface.create_entity(entity)
    end
    if plan.projectile then
      -- A projectile with its own position as target goes off at once.
      surface.create_entity({
        name = plan.projectile.name,
        position = d.position,
        target = d.position,
        speed = plan.projectile.speed,
        force = d.force,
      })
    end
    if plan.hit then
      Damage.hit({
        surface = surface,
        position = d.position,
        radius = plan.hit.radius,
        payload = plan.payload,
        damage = plan.hit.damage,
        force = d.force,
        limit = plan.hit.limit,
        beam = plan.beams and { name = Names.BEAM, position = d.position } or nil,
      })
    end
    if plan.slow then
      Damage.slow({
        surface = surface,
        position = d.position,
        radius = plan.slow.radius,
        force = d.force,
        limit = plan.slow.limit,
      })
    end
    if plan.ignite then
      ignite(surface, d, plan.ignite)
    end
    if plan.hazard then
      start_hazard(d, plan)
    end
    if plan.scatter then
      -- The queue runs each blast later, so a blast never runs inside
      -- another detonation.
      for _, position in ipairs(plan.scatter.positions) do
        Damage.queue(surface, position, { plan.scatter.payload }, d.force)
      end
    end
  end
end

-- Runs up to detonation_batch detonations. Each one leaves the queue
-- before it runs, so a detonation that kills more loaded monsters only
-- adds to the queue and never recurses. The order within a tick follows
-- next(), not the counter. An empty queue costs one lookup. A drained
-- queue starts again as a fresh table. Then the next() of an idle tick
-- does not scan the empty slots of a large backlog.
--
-- The atomic detonations wait in a queue of their own, which
-- Damage.run_atomic runs. An atomic blast is costly, so one goes off at
-- most once per Balance.atomic.gap ticks. A waiting atomic blast must
-- not hold up the other death effects, so they keep this queue.
function Damage.run_detonations()
  Damage.ensure_storage()
  if next(storage.detonations) == nil then
    return
  end
  local ids = Trail.batch(storage.detonations, nil, Balance.payload_damage.detonation_batch)
  for _, id in ipairs(ids) do
    local d = storage.detonations[id]
    storage.detonations[id] = nil
    Damage.detonate(d)
  end
  if next(storage.detonations) == nil then
    storage.detonations = {}
  end
end

-- Runs one atomic detonation when the queue holds one and the last one
-- went off at least Balance.atomic.gap ticks ago. The detonation leaves
-- the queue before it runs, as in Damage.run_detonations, and a drained
-- queue starts again as a fresh table.
function Damage.run_atomic(tick)
  Damage.ensure_storage()
  local id, d = next(storage.atomic_detonations)
  if id == nil or tick - (storage.atomic_last_tick or 0) < Balance.atomic.gap then
    return
  end
  storage.atomic_detonations[id] = nil
  storage.atomic_last_tick = tick
  Damage.detonate(d)
  if next(storage.atomic_detonations) == nil then
    storage.atomic_detonations = {}
  end
end

-- Deals the summed hits of one hazard visit. Returns false when the
-- hazard's surface, force or payload no longer exists. Then the hazard
-- must leave. Also returns the number of targets it damaged plus the
-- stickers it created.
local function hazard_hit(hazard, count)
  local surface = game.get_surface(hazard.surface)
  local n = Payloads.numbers(hazard.payload)
  if not (surface and game.forces[hazard.force] and n) then
    return false, 0
  end
  local _, dealt = Damage.hit({
    surface = surface,
    position = hazard.position,
    radius = n.radius,
    payload = hazard.payload,
    damage = n.damage * count,
    force = hazard.force,
    sticker = Damage.sticker(hazard.payload, prototypes.entity),
  })
  return true, dealt
end

local function remove_hazard(id)
  if storage.hazards[id] then
    storage.hazard_cursor = Trail.forget(storage.hazards, storage.hazard_cursor, id)
    storage.hazards[id] = nil
  end
end

-- One tick of the hazard pass. core/hazards.lua picks the visits and
-- the hits within the budget. This function deals the hits until the
-- targets it damaged reach hazard_targets, then removes the hazards that
-- end. It checks the target budget before each hit, so one tick can go
-- over it by the targets of one hit. A hit that does not run keeps its
-- last hit, so the hazard catches up later. A drained table starts
-- again as a fresh table, like the queue. A hit only adds to the queue,
-- so the table gains no key while the pass walks it.
function Damage.run_hazards(tick)
  Damage.ensure_storage()
  if next(storage.hazards) == nil then
    return
  end
  local numbers = Balance.payload_damage
  local plan = Hazards.plan(storage.hazards, storage.hazard_cursor, tick, numbers)
  local ran, dealt, gone = 0, 0, {}
  for _, h in ipairs(plan.hits) do
    if dealt >= numbers.hazard_targets then
      break
    end
    local hazard = storage.hazards[h.id]
    hazard.last_hit = h.last_hit
    local ok, targets = hazard_hit(hazard, h.count)
    if not ok then
      gone[#gone + 1] = h.id
    end
    ran, dealt = ran + 1, dealt + targets
  end
  local rest = Hazards.cut(plan, ran)
  storage.hazard_cursor = rest.cursor
  for _, list in ipairs({ gone, rest.done }) do
    for _, id in ipairs(list) do
      remove_hazard(id)
    end
  end
  if next(storage.hazards) == nil then
    storage.hazards = {}
    storage.hazard_cursor = nil
  end
end

-- Shows the look-alike of a live effect, then runs its slow or its hit.
local function run_live(live, unit, force)
  local surface, position = unit.surface, unit.position
  if live.lookalike and Damage.entity_exists(live.lookalike) then
    surface.create_entity({ name = live.lookalike, position = position, force = force })
  end
  local n = Balance.payload_damage[live.balance_key]
  if live.kind == "slow" then
    Damage.slow({
      surface = surface,
      position = position,
      radius = n.radius,
      force = force,
      limit = n.max_targets,
      spare_force = unit.force.name,
    })
  else
    Damage.hit({
      surface = surface,
      position = position,
      radius = n.radius,
      payload = live.payload,
      damage = n.damage,
      force = force,
      cause = unit,
      limit = n.max_targets,
      spare_force = unit.force.name,
      beam = live.kind == "arc" and { name = Names.BEAM, position = position, source = unit }
        or nil,
    })
  end
end

-- One step of a monster's live effects. Each payload with a live effect
-- gets its look-alike at the monster and one hit, slow or arc around it,
-- in the order of the payloads. Each hit spares the monster's whole
-- force, read from the unit, so a pack never hurts itself while it
-- lives. An earlier effect can kill the monster, so each step checks the
-- unit first.
-- The hit applies even when another mod removed the look-alike's
-- vanilla source.
function Damage.live(entry, force)
  for _, live in ipairs(Payloads.live(entry.payloads)) do
    if not entry.unit.valid then
      return
    end
    run_live(live, entry.unit, force)
  end
end

return Damage
