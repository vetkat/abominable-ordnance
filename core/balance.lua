-- Every balance number of the mod. All values are first guesses.
local MINUTE = 60 * 60

return {
  egg_spoil_ticks = 30 * MINUTE,
  egg_stack = 100,
  chow_stack = 100,
  hatch_ratio = 10,
  hatch_search_radius = 8,
  hatch_attack_radius = 32,
  loot_min = 1,
  loot_max = 3,
  loot_offset = 1.5,
  loot_label_ticks = 5 * 60,
  monster_chow = { time = 2, coal = 1, sulfur = 1, water = 20, result = 2 },
  spitter_chow = { time = 2, chow = 1, acid = 10, result = 1 },
  breed = { time = 15, chow = 5, result = 2 },
  adopt = { time = 5, chow = 1 },
  pod = {
    crafting_speed = 1,
    energy_usage = "150kW",
    pollution = 4,
    max_health = 350,
    mining_time = 0.2,
    stack = 10,
    recipe = { time = 5, iron = 10, steel = 5, pipe = 5, circuit = 5 },
  },
  research = { count = 150, time = 30 },
  larva = { stack = 20, spoil_ticks = 10 * MINUTE },
  incubate = { time = 10, eggs = 10 },
  incubator = {
    crafting_speed = 1,
    energy_usage = "200kW",
    pollution = 4,
    max_health = 350,
    mining_time = 0.2,
    stack = 10,
    recipe = { time = 5, steel = 10, circuit = 10, pipe = 10 },
  },
  loaded = { stack = 10, spoil_ticks = 5 * MINUTE },
  load = { time = 5 },
  chamber = {
    crafting_speed = 1,
    energy_usage = "250kW",
    pollution = 2,
    max_health = 400,
    mining_time = 0.2,
    stack = 10,
    recipe = { time = 5, steel = 10, advanced = 5, gear = 10 },
  },
  ordnance_research = { count = 250, time = 30 },
  more_payloads_research = { count = 500, time = 30 },
  orifices_research = { count = 750, time = 30 },
  nuclear_research = { count = 1000, time = 45 },
  atomic = {
    -- Ticks between two atomic blasts. With 1, the atomic deaths of one
    -- moment go off on ticks in a row, and a player sees one moment. The
    -- maintainer chose 1 in the play test of 2026-12-29 and accepts the
    -- cost: a wave of blasts slows the game while its effects run.
    gap = 1,
    rocket_speed = 1,
    -- The movement modifier of an atomic monster.
    speed = 0.6,
    -- The sticker of an atomic monster lasts until it dies.
    sticker_ticks = 4294967295,
    -- The glow around an atomic monster.
    light = {
      sprite = "utility/light_medium",
      scale = 2,
      intensity = 0.6,
      color = { r = 0.3, g = 1, b = 0.3 },
    },
  },
  acid_spread = 1.5,
  -- The trail pass runs every live effect, not only acid. The name
  -- stays for old saves.
  acid_trail_ticks = 60,
  trail_batch = 5,
  casing = { stack = 50, time = 5, steel = 2, explosives = 1, circuit = 1 },
  launcher = {
    range = 64,
    range_step = 16,
    max_level = 3,
    manual_range_modifier = 1.5,
    cooldown = 300,
    min_range = 8,
    ammo = 5,
    max_health = 600,
    mining_time = 0.5,
    stack = 10,
    recipe = { time = 10, steel = 20, gear = 10, advanced = 10, pipe = 5 },
  },
  blast = { damage = 35, radius = 3.5 },
  payload_damage = {
    explosive = { damage = 150, radius = 4 },
    grenade = { damage = 60, radius = 6.5 },
    -- A cluster scatters seven cluster_blast detonations: one at the
    -- death spot and six on a ring of this many tiles.
    cluster = { ring = 4 },
    cluster_blast = { damage = 35, radius = 6.5 },
    poison = { damage = 8, radius = 11, ticks = 1200 },
    acid = { damage = 10, radius = 3, ticks = 900 },
    trail = { damage = 5, radius = 1 },
    -- The poison aura: one hit a second around a live poison monster.
    -- max_targets caps the entities that one hit finds.
    aura = { damage = 3, radius = 3, max_targets = 8 },
    -- The slowdown capsule slows every mobile target in its radius once.
    -- The aura slows the targets around a live slowdown monster.
    slowdown = { radius = 9, max_targets = 50 },
    slow_aura = { radius = 4, max_targets = 8 },
    -- Flame: one hit for the burst, set trees alight, and a hazard.
    flame = { damage = 15, radius = 3, ticks = 600, trees = 10 },
    fire_trail = { damage = 8, radius = 1 },
    -- Tesla: one arc at each creature near the death spot.
    tesla = { damage = 120, radius = 8, max_targets = 10 },
    -- The atomic bomb has no record of its own. Its blast is the vanilla
    -- atomic rocket. Without that rocket, one hit of atomic_fallback
    -- stands in. The fallout is the hazard that stays after the blast.
    atomic_fallback = { damage = 400, radius = 12 },
    fallout = { damage = 20, radius = 12, ticks = 10800 },
    arc = { damage = 12, radius = 3, max_targets = 3 },
    -- How long a beam that shows an arc stays, in ticks.
    beam_ticks = 20,
    -- The sticker that a slowdown puts on a target.
    slow_sticker = { ticks = 1800, movement = 0.25, vehicle_speed = 0.25 },
    hazard_interval = 30,
    hazard_hits = 10,
    hazard_targets = 200,
    hazard_visits = 50,
    detonation_batch = 5,
  },
  rockets_research = { count = 200, time = 30 },
  upgrade_research = { counts = { 150, 250, 400 }, time = 30, speed = 0.2 },
  stasis = {
    factor = 20,
    pack_time = 1,
    ward = { stack = 50, time = 2, plastic = 2, steel = 1, circuit = 1 },
    research = { count = 150, time = 30 },
  },
  cryo = {
    factor = 100,
    pack_time = 1,
    ward = { stack = 50, time = 4, lithium = 2, cold = 10, hot = 5 },
    -- The fallback when the data stage cannot read the pressure of Aquilo.
    pressure = 300,
    research = { count = 500, time = 60 },
  },
  feral = {
    radius = 5,
    per_payload = 2,
    per_size = 1,
    max_payloads = 2,
    scan_ticks = 30,
    idle_ticks = 5 * MINUTE,
    pass_ticks = 600,
    batch = 5,
    search_radius = 32,
    seek_distance = 64,
    rewander_ticks = 600,
    retry_wanders = 5,
    unstable_per_minute = 0.002,
    warning_ticks = 180,
  },
  -- The larva flare, in tiles and ticks. A stick dropped from
  -- initial_height with no vertical speed lands after fall_ticks (an
  -- in-game probe, 2026-11-29). The game counts early_death_ticks from
  -- the shot, so it must outlast the longest flight. life_time ends a
  -- flare that no launcher shoots.
  flare = {
    initial_height = 1.5,
    initial_vertical_speed = 0,
    fall_ticks = 27,
    early_death_ticks = 600,
    life_time = 3600,
    smoke_ticks = 75,
    -- Each puff starts at the burning tip of the stick on the ground.
    smoke_height = 0.5,
    -- The ember puffs and hisses once in this many ticks.
    puff_ticks = 60,
    -- A landing puts out the sticks, dots and embers this close to it.
    put_out_radius = 0.2,
  },
  -- The volume of each of the mod's own sounds. The maintainer tunes them
  -- in the game against the vanilla sounds.
  sound = {
    machine = 0.7,
    shot = 0.7,
    landing = 0.7,
    item = 0.5,
    hatch = 0.7,
    burst = 0.7,
    feral = 0.8,
    click = 0.5,
    -- How much further than other sounds players hear the feral warning.
    feral_distance = 1.5,
    flare_landing = 0.6,
    hiss = 0.4,
  },
}
