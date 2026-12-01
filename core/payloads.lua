-- The payloads a larva can carry, and the names of the loaded larvae.
-- Pure data and lookups.
local Balance = require("core.balance")
local Names = require("core.names")
local Species = require("core.species")

local Payloads = {}

-- The target classes of a payload. shell/damage.lua reads the class of
-- an entity from its prototype.
Payloads.CLASSES = { "creature", "plant", "rock", "building" }

Payloads.ALL = {
  {
    name = "explosive",
    tech = Names.ORDNANCE_TECH,
    item = "explosive-rocket",
    icon = "__base__/graphics/icons/explosive-rocket.png",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    -- The explosion shows a picture. The script deals one hit.
    death = { entity = "big-explosion", hit = true },
  },
  {
    name = "grenade",
    tech = Names.MORE_TECH,
    item = "grenade",
    icon = "__base__/graphics/icons/grenade.png",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    -- The look-alike shows the vanilla explosion. The script deals one hit.
    death = { entity = Names.GRENADE_BLAST, hit = true },
  },
  {
    name = "cluster",
    tech = Names.MORE_TECH,
    item = "cluster-grenade",
    icon = "__base__/graphics/icons/cluster-grenade.png",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    -- The death scatters seven cluster_blast detonations.
    death = { scatter = "cluster_blast" },
  },
  {
    name = "acid",
    tech = Names.ORDNANCE_TECH,
    -- Another mod can add this item late, so the data stage never
    -- leaves the payload out.
    late_item = true,
    item = "sulfuric-acid-barrel",
    icon = "__base__/graphics/icons/fluid/sulfuric-acid.png",
    targets = { creature = true, plant = true, building = true },
    damage_type = "acid",
    -- One pool hurts only what stands in it, so the death spreads five
    -- look-alikes. One hazard covers them.
    death = { entity = Names.POOL, spread = true, hazard = true },
    -- Under a live acid monster: a puddle look-alike and a small hit.
    live = { kind = "hit", lookalike = Names.PUDDLE, balance_key = "trail" },
    -- The hazard slows the units and characters it hits.
    sticker = "acid-sticker-big",
  },
  {
    name = "poison",
    tech = Names.ORDNANCE_TECH,
    item = "poison-capsule",
    icon = "__base__/graphics/icons/poison-capsule.png",
    targets = { creature = true, plant = true },
    damage_type = "poison",
    death = { entity = Names.CLOUD, hazard = true },
    -- Around a live poison monster: a puff look-alike and a hit.
    live = { kind = "hit", lookalike = Names.PUFF, balance_key = "aura" },
  },
  {
    name = "slowdown",
    tech = Names.MORE_TECH,
    item = "slowdown-capsule",
    icon = "__base__/graphics/icons/slowdown-capsule.png",
    -- It hurts nothing. It slows mobile targets.
    targets = {},
    death = { entity = Names.SLOW_BURST, slow = true },
    -- Around a live slowdown monster: a puff look-alike and a slow.
    live = { kind = "slow", lookalike = Names.SLOW_PUFF, balance_key = "slow_aura" },
  },
  {
    name = "flame",
    tech = Names.MORE_TECH,
    item = "flamethrower-ammo",
    icon = "__base__/graphics/icons/flamethrower-ammo.png",
    targets = { creature = true, plant = true, building = true },
    damage_type = "fire",
    -- Like acid: five look-alikes and one hazard. It also sets trees alight.
    death = { entity = Names.FLAME, spread = true, hazard = true, ignite = true },
    -- Under a live flame monster: a fire trail and a small hit.
    live = { kind = "hit", lookalike = Names.FLAME_TRAIL, balance_key = "fire_trail" },
  },
  {
    name = "tesla",
    tech = Names.MORE_TECH,
    item = "tesla-ammo",
    icon = "__space-age__/graphics/icons/tesla-ammo.png",
    targets = { creature = true },
    damage_type = "electric",
    -- The script shows a beam to each target and deals the hit.
    death = { hit = true, beams = true },
    -- The icon is a file of Space Age. Without that mod the payload is out.
    needs_mod = "space-age",
    -- A live tesla monster arcs at a few targets. The arc has no look-alike.
    live = { kind = "arc", balance_key = "arc" },
  },
}

-- Effects that no larva carries. A death can scatter them. They have
-- rules and numbers but no item, larva or recipe.
Payloads.EFFECTS = {
  {
    name = "cluster_blast",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    death = { entity = Names.GRENADE_BLAST, hit = true },
  },
}

function Payloads.loaded_name(species, payload)
  return "ao-" .. species.name .. "-larva-" .. payload.name
end

function Payloads.load_recipe(species, payload)
  return "ao-load-" .. species.name .. "-" .. payload.name
end

-- The spoil effect of a loaded larva. Like the egg's ao-hatch-<species>,
-- it names what hatches.
function Payloads.effect_id(species, payload)
  return "ao-hatch-" .. species.name .. "-" .. payload.name
end

-- Every loaded effect ID, built once, to its species and payload.
local BY_EFFECT = {}
for _, species in ipairs(Species.ALL) do
  for _, payload in ipairs(Payloads.ALL) do
    BY_EFFECT[Payloads.effect_id(species, payload)] = { species = species, payload = payload }
  end
end

-- The species and payload of a loaded larva's spoil effect, or nil.
function Payloads.decode(effect_id)
  local entry = BY_EFFECT[effect_id]
  if not entry then
    return nil
  end
  return entry.species, entry.payload
end

-- The effect that a larva rocket runs where it lands.
function Payloads.land_id(species, payload)
  return "ao-land-" .. species.name .. "-" .. payload.name
end

-- The hidden projectile that carries a larva rocket.
function Payloads.projectile_name(species, payload)
  return "ao-larva-projectile-" .. species.name .. "-" .. payload.name
end

-- Every landing effect ID, built once, to its species and payload.
local BY_LAND = {}
for _, species in ipairs(Species.ALL) do
  for _, payload in ipairs(Payloads.ALL) do
    BY_LAND[Payloads.land_id(species, payload)] = { species = species, payload = payload }
  end
end

-- The species and payload of a landing effect, or nil.
function Payloads.decode_land(effect_id)
  local entry = BY_LAND[effect_id]
  if not entry then
    return nil
  end
  return entry.species, entry.payload
end

local BY_NAME = {}
for _, payload in ipairs(Payloads.ALL) do
  BY_NAME[payload.name] = payload
end
for _, effect in ipairs(Payloads.EFFECTS) do
  BY_NAME[effect.name] = effect
end

-- The payloads whose item does not exist, as a set of names. A payload
-- with late_item stays in. item_exists(name) returns a boolean. A
-- payload with needs_mod is out when mod_loaded(name) is false. A nil
-- mod_loaded counts every mod as loaded.
function Payloads.left_out(item_exists, mod_loaded)
  local out = {}
  for _, payload in ipairs(Payloads.ALL) do
    local missing_item = not payload.late_item and not item_exists(payload.item)
    local missing_mod = payload.needs_mod and mod_loaded and not mod_loaded(payload.needs_mod)
    if missing_item or missing_mod then
      out[payload.name] = true
    end
  end
  return out
end

-- The payloads that a larva can carry and that are not left out, in the
-- order of Payloads.ALL.
function Payloads.present(left_out)
  local out = {}
  for _, payload in ipairs(Payloads.ALL) do
    if not left_out[payload.name] then
      out[#out + 1] = payload
    end
  end
  return out
end

-- True when the payload hurts a target of this class. An unknown
-- payload or class hurts nothing.
function Payloads.hits(name, class)
  local payload = BY_NAME[name]
  return payload ~= nil and payload.targets[class] == true
end

-- True when the payload slows mobile targets.
function Payloads.slows(name)
  local payload = BY_NAME[name]
  return payload ~= nil and payload.death.slow == true
end

-- The damage type of a payload, or nil for an unknown one.
function Payloads.damage_type(name)
  local payload = BY_NAME[name]
  return payload and payload.damage_type or nil
end

-- The numbers of a payload in Balance.payload_damage, or nil for an
-- unknown one.
function Payloads.numbers(name)
  return BY_NAME[name] and Balance.payload_damage[name] or nil
end

-- The death spot and, for a spread effect, four spots around it.
local SPREAD = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- The create_entity tables of one death effect, without force or cause.
-- An entity whose prototype fails exists(name) stays out.
local function entities(death, position, exists)
  local out = {}
  if not death.entity or not exists(death.entity) then
    return out
  end
  for _, o in ipairs(death.spread and SPREAD or { { 0, 0 } }) do
    local d = Balance.acid_spread
    out[#out + 1] = {
      name = death.entity,
      position = { x = position.x + o[1] * d, y = position.y + o[2] * d },
    }
  end
  return out
end

-- Unit offsets of the six detonations around the centre of a cluster.
-- The literal is half the square root of 3. A cluster uses no cosine or
-- sine, so every client computes the same positions.
local H = 0.8660254
local RING = { { 1, 0 }, { 0.5, H }, { -0.5, H }, { -1, 0 }, { -0.5, -H }, { 0.5, -H } }

-- The centre and the six ring positions of a scatter.
local function scatter_positions(position, ring)
  local out = { { x = position.x, y = position.y } }
  for _, o in ipairs(RING) do
    out[#out + 1] = { x = position.x + o[1] * ring, y = position.y + o[2] * ring }
  end
  return out
end

-- One plan per payload of a monster that dies at a position. A plan
-- names the payload and lists the entities to create. It also carries
-- what the payload has of these: hit (a script hit), slow, ignite (tree
-- fire), beams, hazard and scatter. A missing prototype takes the entities out, never
-- the damage. An unknown payload gives no plan.
function Payloads.on_death(names, position, exists)
  local out = {}
  for _, name in ipairs(names) do
    local payload = BY_NAME[name]
    if payload then
      local death, n = payload.death, Balance.payload_damage[name]
      local plan = { payload = name, entities = entities(death, position, exists) }
      if death.hit then
        plan.hit = { damage = n.damage, radius = n.radius, limit = n.max_targets }
      end
      if death.slow then
        plan.slow = { radius = n.radius, limit = n.max_targets }
      end
      if death.ignite and exists(Names.TREE_FIRE) then
        plan.ignite = { radius = n.radius, trees = n.trees, entity = Names.TREE_FIRE }
      end
      plan.beams = death.beams
      if death.scatter then
        plan.scatter = {
          payload = death.scatter,
          positions = scatter_positions(position, n.ring),
        }
      end
      if death.hazard then
        plan.hazard = { ticks = n.ticks }
      end
      out[#out + 1] = plan
    end
  end
  return out
end

-- The live effects of a monster's payloads, one entry for each payload
-- that has one, in the order of names: { payload, kind, lookalike,
-- balance_key }. A payload with no live effect and an unknown name give
-- no entry. The list is empty when nothing acts while the monster lives.
-- Each entry is a fresh table, so a caller can change it.
function Payloads.live(names)
  local out = {}
  for _, name in ipairs(names) do
    local payload = BY_NAME[name]
    if payload and payload.live then
      local live = payload.live
      out[#out + 1] = {
        payload = name,
        kind = live.kind,
        lookalike = live.lookalike,
        balance_key = live.balance_key,
      }
    end
  end
  return out
end

-- True if any of the payloads has a live effect.
function Payloads.has_live(names)
  return #Payloads.live(names) > 0
end

-- The sticker that a payload's hazard puts on mobile targets, or nil.
function Payloads.sticker(name)
  local payload = BY_NAME[name]
  return payload and payload.sticker or nil
end

return Payloads
