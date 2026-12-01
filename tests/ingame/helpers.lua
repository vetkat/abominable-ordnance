-- Shared set-up for the in-game tests.
local Balance = require("core.balance")
local Hazards = require("core.hazards")
local Names = require("core.names")
local Payloads = require("core.payloads")
local Species = require("core.species")

local Helpers = {}

function Helpers.spoil(stack)
  stack.spoil()
end

local function area(position, radius)
  local x, y = position[1], position[2]
  return { { x - radius, y - radius }, { x + radius, y + radius } }
end

-- Generates the chunks around a test position and removes every enemy
-- within radius tiles (24 by default), so that native nests cannot
-- change a count. A firing test passes 96, the area that
-- Helpers.launcher charts.
function Helpers.arena(surface, position, radius)
  radius = radius or 24
  surface.request_to_generate_chunks(position, math.ceil(radius / 32))
  surface.force_generate_chunk_requests()
  for _, entity in
    pairs(surface.find_entities_filtered({
      area = area(position, radius),
      force = "enemy",
    }))
  do
    entity.destroy()
  end
end

-- Gives the player force a technology, or takes it away. The default is
-- Monster husbandry.
function Helpers.research(done, tech)
  game.forces["player"].technologies[tech or Names.TECH].researched = done
end

-- A machine with power from an electric energy interface. The force
-- gets Monster husbandry, so it can use the mod's recipes.
function Helpers.powered_machine(surface, position, name)
  local x, y = position[1], position[2]
  Helpers.research(true)
  local machine = surface.create_entity({
    name = name,
    position = { x, y },
    force = "player",
  })
  surface.create_entity({
    name = "small-electric-pole",
    position = { x + 2.5, y },
    force = "player",
  })
  surface.create_entity({
    name = "electric-energy-interface",
    position = { x + 4.5, y },
    force = "player",
  })
  return machine
end

function Helpers.powered_pod(surface, position)
  return Helpers.powered_machine(surface, position, Names.POD)
end

-- A steel chest of the player force at a position.
function Helpers.chest(surface, position)
  return surface.create_entity({
    name = "steel-chest",
    position = position,
    force = "player",
  })
end

-- A character of a force at a position.
function Helpers.character(surface, position, force)
  return surface.create_entity({
    name = "character",
    position = position,
    force = force or "player",
  })
end

-- Spills a stack on the ground as one pile and returns the pile's stack.
function Helpers.spill(surface, position, name, count)
  surface.spill_item_stack({
    position = position,
    stack = { name = name, count = count },
    drop_full_stack = true,
  })
  local piles = surface.find_entities_filtered({
    name = "item-on-ground",
    area = area(position, 5),
  })
  assert(#piles == 1, "the items did not land as one pile")
  return piles[1].stack
end

-- The units of some names, or of a force, near a position.
function Helpers.find_units(surface, position, filter)
  filter.area = area(position, 12)
  filter.type = "unit"
  return surface.find_entities_filtered(filter)
end

function Helpers.count_units(surface, position, names)
  return #Helpers.find_units(surface, position, { name = names, force = "enemy" })
end

-- The number of items of one name on the ground near a position.
function Helpers.count_items(surface, position, name)
  local count = 0
  local items = surface.find_entities_filtered({
    area = area(position, 6),
    name = "item-on-ground",
  })
  for _, item in pairs(items) do
    if item.stack.name == name then
      count = count + item.stack.count
    end
  end
  return count
end

-- An artillery turret of the player force with some ammo, at a
-- position. The force sees the area, because artillery only fires on
-- its own at what the force can see. The chart covers only 96 tiles
-- around the turret. The test clears the enemies of that area first
-- with Helpers.arena(surface, position, 96). The force (default
-- "player") and the quality (the game's default) are optional.
function Helpers.launcher(surface, position, name, ammo, force, quality)
  force = force or "player"
  local turret = surface.create_entity({
    name = name,
    position = position,
    force = force,
    quality = quality,
  })
  if ammo then
    turret.insert(ammo)
  end
  game.forces[force].chart(surface, area(position, 96))
  return turret
end

-- The number of items left in an artillery turret.
function Helpers.ammo(turret)
  return turret.get_inventory(defines.inventory.artillery_turret_ammo).get_item_count()
end

-- Hatches one small loaded biter at a position and passes its entry
-- to after(entry) a tick later. Evolution 0 makes it a small biter.
-- The unit stands still, so a test controls what happens to it.
function Helpers.loaded_entry(surface, position, item, after)
  Helpers.arena(surface, position, 40)
  game.forces["enemy"].set_evolution_factor(0, surface)
  Helpers.spoil(Helpers.spill(surface, position, item, 1))
  after_ticks(1, function()
    local units = Helpers.find_units(surface, position, { force = Names.TAMED })
    assert(#units == 1, #units .. " tamed units")
    local entry = storage.loaded[units[1].unit_number]
    assert(entry, "no loaded entry")
    entry.unit.disabled_by_script = true
    after(entry)
  end)
end

-- The names of the loaded larvae that the game has, one for each species
-- and each payload. Ordnance.prototypes gives the same list at the data
-- stage.
function Helpers.loaded_names()
  local names = {}
  for _, species in ipairs(Species.ALL) do
    for _, payload in ipairs(Payloads.ALL) do
      local name = Payloads.loaded_name(species, payload)
      if prototypes.item[name] then
        names[#names + 1] = name
      end
    end
  end
  return names
end

-- Destroys each entity of a list that is still valid.
function Helpers.destroy_all(entities)
  for _, entity in ipairs(entities) do
    if entity.valid then
      entity.destroy()
    end
  end
end

-- Runs body with these storage fields taken out, and puts them back
-- before it re-raises an error of body.
function Helpers.without(fields, body)
  local saved = {}
  for _, field in ipairs(fields) do
    saved[field] = storage[field]
    storage[field] = nil
  end
  local ok, result = pcall(body)
  for _, field in ipairs(fields) do
    storage[field] = saved[field]
  end
  if not ok then
    error(result)
  end
  return result
end

Helpers.HAZARD_FIELDS = { "hazards", "hazard_counter", "hazard_cursor" }

-- Adds a hazard to storage as a detonation would, and returns its id.
function Helpers.add_hazard(spot, payload, ticks)
  local d = Balance.payload_damage
  storage.hazard_counter = storage.hazard_counter + 1
  local id = storage.hazard_counter
  storage.hazards[id] = Hazards.new(
    game.surfaces[1].index,
    spot,
    payload,
    Names.TAMED,
    game.tick,
    ticks,
    d.hazard_interval
  )
  return id
end

return Helpers
