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
    kind = "blast",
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
    kind = "blast",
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
    kind = "blast",
    tech = Names.MORE_TECH,
    item = "cluster-grenade",
    icon = "__base__/graphics/icons/cluster-grenade.png",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    -- The death scatters seven cluster_blast detonations.
    death = { scatter = "cluster_blast" },
  },
  {
    name = "atomic",
    kind = "blast",
    tech = Names.NUCLEAR_TECH,
    item = "atomic-bomb",
    icon = "__base__/graphics/icons/atomic-bomb.png",
    targets = { creature = true, plant = true, rock = true, building = true },
    damage_type = "explosion",
    -- The monster glows, and its blasts wait in a queue of their own.
    glow = true,
    own_queue = true,
    -- The death fires the vanilla atomic rocket. Without that rocket,
    -- one hit of the record fallback and the picture stand in. The
    -- hazard is the fallout.
    death = {
      rocket = Names.ATOMIC_ROCKET,
      picture = Names.NUKE_EXPLOSION,
      fallback = "atomic_fallback",
      hazard = "fallout",
    },
  },
  {
    name = "acid",
    kind = "gland",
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
    kind = "gland",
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
    kind = "gland",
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
    kind = "gland",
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
    kind = "gland",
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
  {
    name = "fallout",
    targets = { creature = true, plant = true },
    damage_type = Names.FALLOUT,
    death = {},
  },
}

-- A fresh list with the names of the loadout.
function Payloads.copy(loadout)
  local out = {}
  for i, name in ipairs(loadout) do
    out[i] = name
  end
  return out
end

-- The loadouts of a larva with this many slots. A loadout is a list of
-- payload names: one payload, or one payload and a gland payload that
-- comes later in Payloads.ALL. The loadouts of one payload come first,
-- then those of two, and so on. Each call returns fresh tables.
function Payloads.loadouts(slots)
  local out, last = {}, {}
  for i, payload in ipairs(Payloads.ALL) do
    last[#last + 1] = { i, { payload.name } }
  end
  for _ = 1, slots do
    local next_level = {}
    for _, entry in ipairs(last) do
      out[#out + 1] = entry[2]
      for j = entry[1] + 1, #Payloads.ALL do
        if Payloads.ALL[j].kind == "gland" then
          local loadout = Payloads.copy(entry[2])
          loadout[#loadout + 1] = Payloads.ALL[j].name
          next_level[#next_level + 1] = { j, loadout }
        end
      end
    end
    last = next_level
  end
  return out
end

-- True when no payload of the loadout is in the set left_out.
function Payloads.present(loadout, left_out)
  for _, name in ipairs(loadout) do
    if left_out[name] then
      return false
    end
  end
  return true
end

-- The key of a loadout: its payload names joined by a hyphen.
function Payloads.key(loadout)
  return table.concat(loadout, "-")
end

function Payloads.loaded_name(species, loadout)
  return "ao-" .. species.name .. "-larva-" .. Payloads.key(loadout)
end

function Payloads.load_recipe(species, loadout)
  return "ao-load-" .. species.name .. "-" .. Payloads.key(loadout)
end

-- The spoil effect of a loaded larva. Like the egg's ao-hatch-<species>,
-- it names what hatches.
function Payloads.effect_id(species, loadout)
  return "ao-hatch-" .. species.name .. "-" .. Payloads.key(loadout)
end

-- The effect that a larva rocket runs where it lands.
function Payloads.land_id(species, loadout)
  return "ao-land-" .. species.name .. "-" .. Payloads.key(loadout)
end

-- The hidden projectile that carries a larva rocket.
function Payloads.projectile_name(species, loadout)
  return "ao-larva-projectile-" .. species.name .. "-" .. Payloads.key(loadout)
end

-- Every ID that id_of builds, for every species and every loadout of two
-- slots, to its species and loadout. The tables do not depend on the
-- slots of a species.
local function decoder(id_of)
  local by_id = {}
  for _, species in ipairs(Species.ALL) do
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      by_id[id_of(species, loadout)] = { species = species, loadout = loadout }
    end
  end
  return function(effect_id)
    local entry = by_id[effect_id]
    if not entry then
      return nil
    end
    return entry.species, entry.loadout
  end
end

-- The species and loadout of a loaded larva's spoil effect, or nil. The
-- caller must not change the loadout.
Payloads.decode = decoder(Payloads.effect_id)

-- The species and loadout of a landing effect, or nil. The caller must
-- not change the loadout.
Payloads.decode_land = decoder(Payloads.land_id)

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

-- The research that unlocks the recipe of a loadout: Nuclear payload for
-- a loadout with an atomic bomb, else the research of its payload for
-- one payload, and the orifice research for more. It is nil for an empty
-- loadout or an unknown payload.
function Payloads.tech(loadout)
  for _, name in ipairs(loadout) do
    if name == "atomic" then
      return Names.NUCLEAR_TECH
    end
  end
  if #loadout > 1 then
    return Names.ORIFICES_TECH
  end
  local payload = BY_NAME[loadout[1]]
  return payload and payload.tech
end

-- The field of each payload of a loadout, in its order. An unknown name
-- gives nothing.
local function field_of(loadout, field)
  local out = {}
  for _, name in ipairs(loadout) do
    local payload = BY_NAME[name]
    if payload then
      out[#out + 1] = payload[field]
    end
  end
  return out
end

-- The item of each payload of a loadout, in its order.
function Payloads.items(loadout)
  return field_of(loadout, "item")
end

-- The icon path of each payload of a loadout, in its order.
function Payloads.icons(loadout)
  return field_of(loadout, "icon")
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

-- True when a payload of the loadout makes its monster glow.
function Payloads.glows(names)
  for _, name in ipairs(names) do
    local payload = BY_NAME[name]
    if payload and payload.glow then
      return true
    end
  end
  return false
end

-- True when the blasts of the payload wait in a queue of their own. An
-- unknown name gives false.
function Payloads.own_queue(name)
  local payload = BY_NAME[name]
  return payload ~= nil and payload.own_queue == true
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

-- What an atomic death does at a position: it fires the rocket when
-- that exists. Otherwise it deals the fallback hit and shows the picture,
-- if that exists.
local function blast(death, position, exists)
  if exists(death.rocket) then
    return { projectile = { name = death.rocket, speed = Balance.atomic.rocket_speed } }
  end
  local n = Balance.payload_damage[death.fallback]
  return {
    hit = { damage = n.damage, radius = n.radius },
    entities = exists(death.picture) and { { name = death.picture, position = position } } or {},
  }
end

-- One plan per payload of a monster that dies at a position. A plan
-- names the payload and lists the entities to create. It also carries
-- what the payload has of these: hit (a script hit), slow, ignite (tree
-- fire), beams, hazard, scatter and projectile. A missing prototype
-- takes the entities out, never the damage. An unknown payload gives no
-- plan.
function Payloads.on_death(names, position, exists)
  local out = {}
  for _, name in ipairs(names) do
    local payload = BY_NAME[name]
    if payload then
      local death, n = payload.death, Balance.payload_damage[name]
      local plan = { payload = name, entities = entities(death, position, exists) }
      if death.rocket then
        local landing = blast(death, position, exists)
        plan.projectile = landing.projectile
        plan.hit = landing.hit
        plan.entities = landing.entities or plan.entities
      end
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
        -- A hazard of true uses the numbers of the payload itself.
        local hazard = death.hazard == true and name or death.hazard
        plan.hazard = { ticks = Balance.payload_damage[hazard].ticks, payload = hazard }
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
