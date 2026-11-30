local MODE = "poison"
-- Splash-screen scene: a nest at dusk, a base to the west, one atomic rocket.
local CX, CY = 320, 0 -- nest centre
local BX = CX - 52 -- base line x
local W, H = 110, 60 -- half extents of the cleared stage
local DAYTIME = 0.34
local VIEW = { 316, 0 } -- slightly left of the nest centre

local state = { phase = "init", units = {} }
local log_lines = {}

local function note(s)
  log_lines[#log_lines + 1] = s
  helpers.write_file("ao-splash/log.txt", s .. "\n", true)
end

local function try(desc, f)
  local ok, err = pcall(f)
  if not ok then
    note("FAILED " .. desc .. ": " .. tostring(err))
  end
end

local function shot(tag, zoom, pos)
  game.take_screenshot({
    surface = game.surfaces["nauvis"],
    position = pos or { CX - 22, CY },
    resolution = { 3840, 2160 },
    zoom = zoom,
    path = string.format("ao-splash/frame-%05d-%s-z%s.png", game.tick, tag, tostring(zoom)),
    show_gui = false,
    show_entity_info = false,
    anti_alias = true,
    hide_clouds = true,
    hide_fog = true,
    daytime = DAYTIME,
    force_render = true,
  })
end

local function build()
  local s = game.surfaces["nauvis"]
  s.request_to_generate_chunks({ CX, CY }, 8)
  s.force_generate_chunk_requests()
  s.always_day = false
  s.daytime = DAYTIME
  s.freeze_daytime = true
  s.peaceful_mode = false

  local area = { { CX - W, CY - H }, { CX + W, CY + H } }
  game.forces["player"].chart(s, { { CX - 250, CY - 150 }, { CX + 250, CY + 150 } })

  -- Clear the stage: no water, rocks, cliffs or natives. Trees grow only at the edges.
  local tiles = {}
  for _, t in pairs(s.find_tiles_filtered({ area = area, collision_mask = "water_tile" })) do
    tiles[#tiles + 1] = { name = "grass-1", position = t.position }
  end
  if #tiles > 0 then
    s.set_tiles(tiles, true, true, true)
  end
  for _, e in pairs(s.find_entities_filtered({ area = area })) do
    if e.valid and e.type ~= "character" then
      local p = e.position
      local edge = math.abs(p.x - CX) > W - 15 or math.abs(p.y - CY) > H - 12
      if not (e.type == "tree" and edge) then
        e.destroy({ do_cliff_correction = true })
      end
    end
  end

  local function make(name, x, y, extra)
    local t = extra or {}
    t.name, t.position = name, { x, y }
    t.force = t.force or "enemy"
    local e
    try(name .. " at " .. x .. "," .. y, function()
      e = s.create_entity(t)
    end)
    return e
  end

  -- The nest.
  local spawners = {
    { "biter-spawner", 0, 0 },
    { "spitter-spawner", 8, -7 },
    { "biter-spawner", 9, 7 },
    { "biter-spawner", -7, -9 },
    { "spitter-spawner", -8, 8 },
    { "biter-spawner", 17, -1 },
    { "spitter-spawner", 2, 15 },
    { "biter-spawner", 3, -16 },
    { "spitter-spawner", 18, 12 },
    { "biter-spawner", 16, -13 },
    { "biter-spawner", 25, 4 },
  }
  for _, sp in ipairs(spawners) do
    make(sp[1], CX + sp[2], CY + sp[3])
  end
  local worms = {
    { "behemoth-worm-turret", -14, 0 },
    { "big-worm-turret", -12, -12 },
    { "big-worm-turret", -12, 12 },
    { "medium-worm-turret", -2, -22 },
    { "medium-worm-turret", -2, 22 },
    { "big-worm-turret", 10, -22 },
    { "small-worm-turret", 26, -10 },
    { "medium-worm-turret", 27, 14 },
    { "small-worm-turret", -18, 6 },
  }
  for _, w in ipairs(worms) do
    make(w[1], CX + w[2], CY + w[3])
  end
  local units = {
    "small-biter",
    "medium-biter",
    "big-biter",
    "small-spitter",
    "medium-spitter",
    "behemoth-biter",
  }
  math.randomseed(42)
  for i = 1, 60 do
    local a, r = math.random() * 2 * math.pi, 4 + math.random() * 22
    local e = make(units[(i % #units) + 1], CX + math.cos(a) * r, CY + math.sin(a) * r * 0.8)
    if e and e.valid then
      try("orient", function()
        e.orientation = math.random()
      end)
      try("hold", function()
        e.disabled_by_script = true
      end)
      state.units[#state.units + 1] = e
    end
  end

  -- The base: a wall and turrets facing east.
  for y = -22, 22 do
    make("stone-wall", BX + 6, CY + y, { force = "player" })
  end
  for _, y in ipairs({ -16, -8, 8, 16 }) do
    local g =
      make("gun-turret", BX + 3, CY + y, { force = "player", direction = defines.direction.east })
    if g and g.valid then
      try("ammo", function()
        g.insert({ name = "uranium-rounds-magazine", count = 50 })
      end)
    end
  end
  for _, y in ipairs({ -12, 12 }) do
    make("laser-turret", BX + 3, CY + y, { force = "player", direction = defines.direction.east })
  end
  state.rocket_from = { BX + 1, CY }
  local rt =
    make("rocket-turret", BX + 1, CY, { force = "player", direction = defines.direction.east })
  if rt and rt.valid then
    state.rocket_from = { rt.position.x + 1, rt.position.y }
  end
  make(
    "ao-larva-launcher",
    BX - 6,
    CY - 6,
    { force = "player", direction = defines.direction.east }
  )
  make("radar", BX - 8, CY + 8, { force = "player" })
  make("medium-electric-pole", BX - 2, CY - 4, { force = "player" })
  make("medium-electric-pole", BX - 2, CY + 4, { force = "player" })
  note("built at tick " .. game.tick)
end

script.on_event(defines.events.on_player_created, function(e)
  local p = game.get_player(e.player_index)
  if p and p.character then
    p.character.teleport({ -200, -200 })
  end
end)

local CAPS = {
  { 0, 0 },
  { 8, -6 },
  { 7, 8 },
  { -7, -6 },
  { -6, 9 },
  { 16, 2 },
  { 2, 14 },
  { 3, -14 },
  { 15, -11 },
  { 16, 11 },
}
local NCAPS = (MODE == "combo") and 5 or 10

local function throw(i)
  local c = CAPS[i]
  local from = { BX + 8, CY + (i - 5) * 3 }
  local p
  try("capsule " .. i, function()
    p = game.surfaces["nauvis"].create_entity({
      name = "poison-capsule",
      position = from,
      source = from,
      target = { CX + c[1], CY + c[2] },
      speed = 0.4,
      force = "player",
    })
  end)
  state.caps[#state.caps + 1] = p
end

script.on_event(defines.events.on_tick, function(e)
  local t = e.tick
  if state.phase == "init" then
    try("build", build)
    state.phase = "wait"
    state.launch = t + 150
    state.caps = {}
    return
  end
  if state.phase == "wait" then
    if t == state.launch - 40 or t == state.launch - 6 then
      shot("pre", 0.9, VIEW)
      if MODE == "poison" then
        shot("pre", 1.2, VIEW)
      end
    end
    if t == state.launch then
      for _, x in pairs(game.surfaces["nauvis"].find_entities_filtered({ force = "enemy" })) do
        x.destructible = false
      end
      note("enemies made indestructible")
    end
    if t >= state.launch then
      local i = (t - state.launch) / 4 + 1
      if i == math.floor(i) and i <= NCAPS then
        throw(i)
      end
      if i > NCAPS then
        state.phase = "flight"
        note("all thrown at " .. t)
      end
    end
  end
  if state.phase == "flight" and state.impact == nil then
    for _, p in pairs(state.caps) do
      if not (p and p.valid) then
        state.impact = t
        note("first impact at " .. t)
        break
      end
    end
  end
  if state.impact and MODE == "poison" then
    local d = t - state.impact
    if d % 6 == 0 and d <= 480 then
      shot("poison", 0.9, VIEW)
      shot("poison", 1.2, VIEW)
    end
    if d > 480 and state.phase ~= "done" then
      state.phase = "done"
      note("done at " .. t)
      helpers.write_file("ao-splash/DONE", "done")
    end
  end
  if state.impact and MODE == "combo" then
    local d = t - state.impact
    if d % 12 == 0 and state.rocket == nil then
      shot("fog", 0.9, VIEW)
    end
    if d == 20 then
      try("rocket", function()
        state.rocket = game.surfaces["nauvis"].create_entity({
          name = "atomic-rocket",
          position = state.rocket_from,
          source = state.rocket_from,
          target = { CX + 4, CY },
          speed = 0.3,
          force = "player",
        })
      end)
      note("rocket at " .. t)
    end
    if state.rocket and not state.nuke and not state.rocket.valid then
      state.nuke = t
      note("nuke impact " .. t)
    end
    if state.nuke then
      local n = t - state.nuke
      if n % 3 == 0 and n <= 100 then
        shot("nuke", 0.9, VIEW)
      end
      if n > 100 and state.phase ~= "done" then
        state.phase = "done"
        note("done at " .. t)
        helpers.write_file("ao-splash/DONE", "done")
      end
    end
  end
end)
