# Gland payloads for version 2 (PR 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps
> use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A larva can carry a slowdown capsule, flamethrower ammo or,
with Space Age, tesla ammo. Each payload hurts the target classes of the
spec, and the classes creature and plant replace organic.

**Architecture:** `core/payloads.lua` gets the three payloads, the four
target classes, a `kind` for each live effect and three death plan
fields: `slow`, `ignite` and `beams`. `shell/damage.lua` reads the new
classes from the prototypes, slows mobile targets through a new
`Damage.slow`, and runs each kind of live effect and each new plan
field. `core/prototypes/ordnance.lua` builds the slow sticker and four
look-alikes.

**Tech Stack:** Factorio 2.1 Lua, busted for the core, factorio-test for
the in-game tests, `make check` for all gates.

**Spec:** `docs/superpowers/specs/2026-11-30-loading-v2-design.md`
(approved 2026-12-01). This plan covers the second of the four PRs in
"Delivery". The probe results are in the table of Task 0 in
`docs/superpowers/plans/2026-12-01-loading-v2-blast-payloads.md`.

## Global Constraints

- The target is Factorio 2.1, with and without Space Age.
- Every number lives in `core/balance.lua`, under
  `Balance.payload_damage`. The Interfaces block of Task 1 lists the new
  ones, with the values of the spec.
- The target classes are `creature`, `plant`, `rock` and `building`. A
  plant has the `breaths-air` flag and the type `tree` or `plant`. A
  creature has the flag and another type. A nest is a building.
- What each payload hurts: explosive, grenade, cluster and
  `cluster_blast` hurt all four classes. Acid and flame hurt creatures,
  plants and buildings. Poison hurts creatures and plants. Tesla hurts
  creatures. Slowdown hurts nothing, and slows mobile targets.
- The damage types: flame `fire`, tesla `electric`. Slowdown has none.
- A mobile target has the type `unit`, `character`, `spider-unit`, `car`
  or `spider-vehicle`. Acid pools and slowdown use the same list.
- `Payloads.ALL` in this PR, in order: explosive, grenade, cluster,
  acid, poison, slowdown, flame, tesla.
- Each live effect spares the whole force of its monster. A death
  effect and a landing spare nobody.
- A flame landing sets no tree alight. A slowdown landing slows in the
  radius of the landing blast and deals no damage.
- `Payloads.live` still returns one live effect. A monster has one
  payload until PR 3.
- No prototype name of an earlier release changes. The form of
  `storage` does not change.
- A core module never names `game`, `storage`, `script`, `defines`,
  `prototypes`, `rendering`, `helpers`, `remote`, `commands`, `rcon`,
  `settings`, `mods` or `data`.
- No file in `core/`, `shell/` or `control.lua` uses `math.random`.
- The names of the new larvae and recipes are plain placeholders in
  `locale/en/locale.cfg`. The maintainer writes the final text.
- A change to mod code gets a line under Unreleased in `CHANGELOG.md`.
  `mod-description-long.md` and `README.md` do not change.
- Commits: `make format`, `git add <files>` (never `-A`), `make stamp`,
  `git commit`, each as a Bash call of its own.
- Look up each Factorio API name with `make api NAME=<name>` before you
  use it.
- In-game tests destroy what they create before they assert, and give
  every poll an upper bound. The new file `tests/ingame/gland_test.lua`
  uses the row `y = 8000`, from `x = 4000.5` on, with spots on tile
  centres and at least 100 tiles apart.

In every step, `BUSTED` stands for
`lua5.2 /usr/lib/luarocks/rocks-5.2/busted/2.3.0-1/bin/busted --lua=lua5.2`.

## Pull request

| PR | Branch | Tasks |
| --- | --- | --- |
| 2. Gland payloads | `feat/gland-payloads` | 0 to 4 |

`/simplify` and code review get 4 reviewers, by the table in
`CLAUDE.md`. The PR changes `shell/`, `control.lua`, the data stage and
a shared core module.

Each commit of the plan leaves both test suites green. Task 0 is a
commit of its own. Task 1 and Task 2 share one commit. Run `make check`
before each commit, not only the gates of the git hook.

## Decisions the plan makes

The spec leaves these open. The maintainer decided each on 2026-12-01.

- **Two flame look-alikes.** `ao-flame` shows the burst and lasts as
  long as its hazard, 600 ticks. `ao-flame-trail` shows the trail and
  lasts 60 ticks. The spec names one look-alike with the trail's
  lifetime. A burst that shows fire for one second and burns for ten
  would mislead the player. Acid has two look-alikes in the same way.
- **The slowdown aura shows a puff.** A live slowdown monster shows
  `ao-slowdown-puff` at each visit of the live pass, as a poison monster
  shows its puff. The spec gives the aura no picture. With the puff, a
  player can tell a slowdown monster from the others. The puff is a
  copy of the vanilla slowdown explosion with no sound.
- **The tree fire test does not wait for the spread.** The probe showed
  that the spread is random. The test asserts that a tree in the burst
  burns, and not that the fire reaches a second tree.
- **Acid pools slow vehicles and pentapods from this PR on.** This is
  call 3 of the spec. The maintainer confirmed it for this PR.

The planner made one more call. `Damage.hit` shows a beam to each
target before it deals the damage, because a dead target has no entity
to aim at.

## Review Focus

A player or another mod can cause each case. Each has a test in the
task that owns the code.

1. Another mod removes `slowdown-sticker`. The mod's own sticker must
   still exist and slow, with no picture (Task 2, step 1).
2. Another mod removes `fire-flame-on-tree` or `fire-flame`. A fire
   burst must still deal its damage, and raise no error (Task 1, step 1
   and Task 3, step 1).
3. A tree and a chest stand in a slowdown burst. The burst must slow
   neither and raise no error: the game raises an error for a sticker
   on a tree (Task 3, step 1).
4. The game runs without Space Age. No tesla larva exists, and no code
   path fails for the missing beam (Task 2, step 1 and Task 3, step 1).
5. A save from release 1.0.2 has an acid pool and a poison cloud that
   still burn. Both keep their targets under the new classes (Task 0,
   step 1), and the acid pool now also slows a car (Task 3, step 1).

---

## Task 0: The creature and plant classes (core and shell)

This task changes no behaviour. The five payloads of the earlier PRs
hurt what they hurt before, under the new class names.

**Files:**

- Modify: `core/payloads.lua`, `shell/damage.lua`
- Test: `spec/core/payloads_spec.lua`, `tests/ingame/damage_test.lua`

**Interfaces:**

- Produces, in `core/payloads.lua`:
  `Payloads.CLASSES = { "creature", "plant", "rock", "building" }`. The
  `targets` of explosive, grenade, cluster and `cluster_blast` name all
  four. Acid names creature, plant and building. Poison names creature
  and plant.
- Produces, in `shell/damage.lua`: `Damage.class_of(entity)` returns
  `rock`, `creature`, `plant` or `building`. A plant has the
  `breaths-air` flag and the type `tree` or `plant`. A creature has the
  flag and another type. The search types of a payload follow its
  classes.

- [ ] **Step 1: Write the failing tests**

In `spec/core/payloads_spec.lua`, the tests that name the class
`organic` (near lines 69 to 82) name the new classes. Add:

```lua
it("split the organic class into creatures and plants", function()
  assert.are.same({ "creature", "plant", "rock", "building" }, Payloads.CLASSES)
  assert.is_true(Payloads.hits("poison", "creature"))
  assert.is_true(Payloads.hits("poison", "plant"))
  assert.is_false(Payloads.hits("poison", "building"))
  assert.is_false(Payloads.hits("acid", "rock"))
  assert.is_true(Payloads.hits("cluster_blast", "plant"))
  assert.is_false(Payloads.hits("poison", "organic"))
end)
```

In `tests/ingame/damage_test.lua`, change the test of
`Damage.class_of` (near line 17). A biter is a creature and a tree is a
plant. A rock is a rock. A nest and a chest are buildings.

Add one test, "a poison cloud from an old save keeps its targets". Put
a hazard for the payload `poison` in a private hazard table, as the
hazard tests of the file do. A native biter, a tree, a chest and a nest
stand in its radius. After one hazard pass, the biter and the tree lost
health. The chest and the nest lost none.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/payloads_spec.lua`, then `make ingame MODE=base`
Expected: FAIL on the class names. The old-save test passes already. It
guards the change.

- [ ] **Step 3: Rename the classes in the core and the shell**

`build_classes` in `shell/damage.lua` keeps one name set for creatures
and one for plants, and the sorted types of each. `build_search` adds
the types of each class that the payload hurts.

- [ ] **Step 4: Run all tests in both modes**

Run: `make check`
Expected: PASS. No other in-game test changes its result.

- [ ] **Step 5: Commit**

```bash
make format
git add core/payloads.lua shell/damage.lua spec/core/payloads_spec.lua tests/ingame/damage_test.lua
make stamp
git commit -m "refactor: split the organic class into creatures and plants"
```

---

## Task 1: The rules of the gland payloads (core)

**Files:**

- Modify: `core/balance.lua`, `core/names.lua`, `core/payloads.lua`
- Test: `spec/core/payloads_spec.lua`

**Interfaces:**

- Produces, in `core/balance.lua`, under `payload_damage`:
  `slowdown = { radius = 9, max_targets = 50 }`,
  `slow_aura = { radius = 4, max_targets = 8 }`,
  `flame = { damage = 15, radius = 3, ticks = 600, trees = 10 }`,
  `fire_trail = { damage = 8, radius = 1 }`,
  `tesla = { damage = 120, radius = 8, max_targets = 10 }`,
  `arc = { damage = 12, radius = 3, max_targets = 3 }`,
  `slow_sticker = { ticks = 1800, movement = 0.25, vehicle_speed = 0.25 }`.
- Produces, in `core/names.lua`: `SLOW_STICKER = "ao-slow-sticker"`,
  `SLOW_BURST = "ao-slowdown-burst"`, `FLAME = "ao-flame"`,
  `FLAME_TRAIL = "ao-flame-trail"`, `SLOW_PUFF = "ao-slowdown-puff"`,
  `BEAM = "ao-tesla-beam"`,
  `TREE_FIRE = "fire-flame-on-tree"`.
- Produces, in `core/payloads.lua`:
   - `slowdown`: item `slowdown-capsule`, icon
     `__base__/graphics/icons/slowdown-capsule.png`, `targets = {}`,
     no damage type, `slows = true`,
     `death = { entity = Names.SLOW_BURST, slow = true }`,
     `live = { kind = "slow", lookalike = Names.SLOW_PUFF,
     balance_key = "slow_aura" }`.
   - `flame`: item `flamethrower-ammo`, icon
     `__base__/graphics/icons/flamethrower-ammo.png`, the targets
     creature, plant and building, damage type `fire`. Its death is
     `{ entity = Names.FLAME, spread = true, hazard = true, ignite = true }`.
     Its live effect has `kind = "hit"`,
     `lookalike = Names.FLAME_TRAIL` and `balance_key = "fire_trail"`.
   - `tesla`: item `tesla-ammo`, icon
     `__space-age__/graphics/icons/tesla-ammo.png`, the target
     creature, damage type `electric`, `death = { hit = true, beams = true }`,
     `live = { kind = "arc", balance_key = "arc" }`.
   - All three have `tech = Names.MORE_TECH`. The live effects of acid
     and poison get `kind = "hit"`.
   - `Payloads.slows(name) -> boolean`: true for a payload with
     `slows`.
   - A plan of `Payloads.on_death` can have
     `slow = { radius = n, limit = n }`,
     `ignite = { radius = n, trees = n, entity = Names.TREE_FIRE }` and
     `beams = true`. A `hit` can have `limit`. The `ignite` field is
     missing when `exists(Names.TREE_FIRE)` is false.

Confirm the three icon paths in the game's data folder before you use
them.

- [ ] **Step 1: Write the failing tests**

Add to `spec/core/payloads_spec.lua`. Five tests of the file break,
and each gets its new value:

- The map of the payload items (near line 17) gets three more items.
- The two tests that compare a whole live effect (near lines 189 and
  195) expect `kind = "hit"` too.
- The map of each payload's `tech` (near line 304) gets three entries
  with `Names.MORE_TECH`.
- The list of the payloads that are present (near line 335) ends with
  `"slowdown", "flame", "tesla"`.
- The test "list five payloads in the order of the spec" goes. The
  test below replaces it.

```lua
describe("the gland payloads", function()
  local exists = function()
    return true
  end

  it("list eight payloads in the order of the spec", function()
    local names = {}
    for _, p in ipairs(Payloads.ALL) do
      names[#names + 1] = p.name
    end
    assert.are.same(
      { "explosive", "grenade", "cluster", "acid", "poison", "slowdown", "flame", "tesla" },
      names
    )
  end)

  it("hurt the classes of the spec", function()
    local rule = {
      explosive = { creature = true, plant = true, rock = true, building = true },
      grenade = { creature = true, plant = true, rock = true, building = true },
      cluster = { creature = true, plant = true, rock = true, building = true },
      cluster_blast = { creature = true, plant = true, rock = true, building = true },
      acid = { creature = true, plant = true, building = true },
      flame = { creature = true, plant = true, building = true },
      poison = { creature = true, plant = true },
      tesla = { creature = true },
      slowdown = {},
    }
    for name, classes in pairs(rule) do
      for _, class in ipairs(Payloads.CLASSES) do
        assert.are.equal(classes[class] == true, Payloads.hits(name, class), name .. " " .. class)
      end
    end
  end)

  it("give flame and tesla their damage types, and slowdown none", function()
    assert.are.equal("fire", Payloads.damage_type("flame"))
    assert.are.equal("electric", Payloads.damage_type("tesla"))
    assert.is_nil(Payloads.damage_type("slowdown"))
  end)

  it("say that only slowdown slows", function()
    assert.is_true(Payloads.slows("slowdown"))
    assert.is_false(Payloads.slows("acid"))
    assert.is_false(Payloads.slows("no-such-payload"))
  end)

  it("give each live effect its kind", function()
    local kinds = {}
    for _, name in ipairs({ "acid", "poison", "slowdown", "flame", "tesla" }) do
      local live, payload = Payloads.live({ name })
      assert.are.equal(name, payload)
      kinds[name] = live.kind
    end
    assert.are.same(
      { acid = "hit", poison = "hit", slowdown = "slow", flame = "hit", tesla = "arc" },
      kinds
    )
  end)

  it("give the flame trail and the slowdown aura a look-alike, and the arc none", function()
    assert.are.equal(Names.FLAME_TRAIL, (Payloads.live({ "flame" })).lookalike)
    assert.are.equal(Names.SLOW_PUFF, (Payloads.live({ "slowdown" })).lookalike)
    assert.is_nil((Payloads.live({ "tesla" })).lookalike)
  end)

  it("slow in 9 tiles, at most 50 targets, when a slowdown monster dies", function()
    local plan = Payloads.on_death({ "slowdown" }, { x = 1, y = 2 }, exists)[1]
    assert.are.same({ { name = Names.SLOW_BURST, position = { x = 1, y = 2 } } }, plan.entities)
    assert.are.same({ radius = 9, limit = 50 }, plan.slow)
    assert.is_nil(plan.hit)
    assert.is_nil(plan.hazard)
  end)

  it("spread five flames with a hazard and a tree fire when a flame monster dies", function()
    local plan = Payloads.on_death({ "flame" }, { x = 0, y = 0 }, exists)[1]
    assert.are.equal(5, #plan.entities)
    assert.are.equal(Names.FLAME, plan.entities[1].name)
    assert.are.same({ ticks = 600 }, plan.hazard)
    assert.are.same({ radius = 3, trees = 10, entity = Names.TREE_FIRE }, plan.ignite)
  end)

  it("keep the flame hazard and drop the tree fire when its prototype is missing", function()
    local none = function()
      return false
    end
    local plan = Payloads.on_death({ "flame" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ ticks = 600 }, plan.hazard)
    assert.is_nil(plan.ignite)
  end)

  it("hit at most 10 creatures with beams when a tesla monster dies", function()
    local plan = Payloads.on_death({ "tesla" }, { x = 0, y = 0 }, exists)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 120, radius = 8, limit = 10 }, plan.hit)
    assert.is_true(plan.beams)
  end)

  it("give the earlier plans no new field", function()
    for _, name in ipairs({ "explosive", "grenade", "acid", "poison" }) do
      local plan = Payloads.on_death({ name }, { x = 0, y = 0 }, exists)[1]
      assert.is_nil(plan.slow)
      assert.is_nil(plan.ignite)
      assert.is_nil(plan.beams)
    end
  end)

  it("give only acid a hazard sticker", function()
    assert.are.equal("acid-sticker-big", Payloads.sticker("acid"))
    assert.is_nil(Payloads.sticker("slowdown"))
    assert.is_nil(Payloads.sticker("flame"))
  end)
end)
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: FAIL. The first failure names the payload order or a class.

- [ ] **Step 3: Add the numbers, the names and the rules**

Write what the Interfaces block names. An explosive hit keeps the form
`{ damage, radius }` with no `limit`.

- [ ] **Step 4: Run the tests to see them pass**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: PASS, 0 failures.

- [ ] **Step 5: Do not commit yet**

The whole suite now fails, and the git hook runs the whole suite. The
builders already build a larva for each new payload. The tests that
count content fail, and `spec/locale_spec.lua` lacks the new keys. The
next task repairs both. Its commit holds the files of this task too.

---

## Task 2: The larvae, the sticker and the look-alikes (data stage)

**Files:**

- Modify: `core/prototypes/ordnance.lua`, `data.lua`,
  `data-final-fixes.lua`, `locale/en/locale.cfg`,
  `spec/support/stubs.lua`, `shell/damage.lua`
- Test: `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`,
  `spec/core/prototypes/cryo_spec.lua`,
  `tests/ingame/content_test.lua`, `tests/ingame/ordnance_test.lua`,
  `tests/ingame/gland_test.lua` (new)

**Interfaces:**

- Consumes: the three payloads of Task 1, the names and
  `Balance.payload_damage.slow_sticker`.
- Produces:
   - `Ordnance.slow_sticker(vanilla) -> prototype`. `vanilla` is the
     vanilla `slowdown-sticker` or nil. The result has the type
     `sticker`, the name `Names.SLOW_STICKER`, `hidden = true`,
     `duration_in_ticks = 1800`, `target_movement_modifier = 0.25` and
     `vehicle_speed_modifier = 0.25`. It copies only the picture field
     of `vanilla`, and has no picture when `vanilla` is nil. It has no
     damage field.
   - `data.lua` extends the game with `Ordnance.slow_sticker` and the
     vanilla sticker of `data.raw`.
   - `Ordnance.lookalikes(opts)` reads three new fields and returns up
     to five more prototypes. `opts.flame` is the vanilla `fire` named
     `fire-flame`. `opts.slow_burst` is the vanilla `explosion` named
     `slowdown-capsule-explosion`. `opts.beam` is the vanilla `beam`
     named `chain-tesla-gun-beam-start`. A nil field gives no
     look-alike.
   - `ao-flame` and `ao-flame-trail` come from `puddle()`. The burst
     lasts `Balance.payload_damage.flame.ticks` (600). The trail lasts
     `Balance.acid_trail_ticks` (60). Each has no pollution: the copy
     clears `emissions_per_second`.
   - The vanilla flame fades in for 30 ticks and out for 60, which is
     longer than the trail lasts. `ao-flame-trail` gets
     `fade_in_duration = 10` and `fade_out_duration = 20`. Look both
     up with `make api NAME=FireFlamePrototype.fade_in_duration`.
   - `Damage.live` in `shell/damage.lua` creates no look-alike for a
     live effect that has none. Until the next task it runs only the
     kind `hit`. So a slowdown or tesla monster deals nothing while it
     lives, and raises no error.
   - `ao-slowdown-burst` comes from `landing()` and keeps the vanilla
     sound. `ao-slowdown-puff` is the same copy with no sound: a monster
     shows it once a second.
   - `ao-tesla-beam` is a copy of `opts.beam` with the name
     `Names.BEAM`, `hidden = true` and no `action`.

- [ ] **Step 1: Write the failing tests**

In `spec/support/stubs.lua`, `Stubs.lookalike_opts()` gets the three new
sources:

```lua
flame = {
  type = "fire",
  name = "fire-flame",
  damage_per_tick = { amount = 13 / 60, type = "fire" },
  spawn_entity = "fire-flame-on-tree",
  maximum_spread_count = 100,
  emissions_per_second = { pollution = 0.005 },
  initial_lifetime = 120,
},
slow_burst = {
  type = "explosion",
  name = "slowdown-capsule-explosion",
  animations = { { filename = "puff.png", frame_count = 8 } },
  sound = { filename = "puff.ogg" },
  created_effect = { type = "direct" },
},
beam = {
  type = "beam",
  name = "chain-tesla-gun-beam-start",
  action = { type = "direct" },
  graphics_set = { beam = { body = { filename = "beam.png" } } },
},
```

Add to `spec/core/prototypes/ordnance_spec.lua`. `Stubs.by_name` gives
each prototype the key `type/name`.

```lua
describe("the gland payload prototypes", function()
  it("build a larva and a loading recipe for each new payload", function()
    local protos, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
    local by_name = Stubs.by_name(protos)
    for _, payload in ipairs({ "slowdown", "flame", "tesla" }) do
      assert.is_table(by_name["ammo/ao-biter-larva-" .. payload])
      assert.is_table(by_name["recipe/ao-load-spitter-" .. payload])
    end
    assert.are.equal(16, #loaded)
  end)

  it("give MOAR PAYLOADS the recipes of five payloads", function()
    local protos = Ordnance.prototypes(Stubs.ordnance_opts())
    local tech = Stubs.by_name(protos)["technology/" .. Names.MORE_TECH]
    assert.are.equal(10, #tech.effects)
  end)

  it("build no tesla larva when tesla ammo is left out", function()
    local opts = Stubs.ordnance_opts()
    opts.left_out = { tesla = true }
    local protos, _, loaded = Ordnance.prototypes(opts)
    local by_name = Stubs.by_name(protos)
    assert.is_nil(by_name["ammo/ao-biter-larva-tesla"])
    assert.is_table(by_name["ammo/ao-biter-larva-flame"])
    assert.are.equal(14, #loaded)
  end)

  it("build the slow sticker from the balance numbers", function()
    local picture = { filename = "slow.png" }
    local s = Ordnance.slow_sticker({ type = "sticker", animation = picture, damage_per_tick = { amount = 1, type = "fire" } })
    assert.are.equal("sticker", s.type)
    assert.are.equal(Names.SLOW_STICKER, s.name)
    assert.are.equal(1800, s.duration_in_ticks)
    assert.are.equal(0.25, s.target_movement_modifier)
    assert.are.equal(0.25, s.vehicle_speed_modifier)
    assert.are.same(picture, s.animation)
    assert.is_nil(s.damage_per_tick)
  end)

  it("build the slow sticker with no picture when the vanilla one is gone", function()
    local s = Ordnance.slow_sticker(nil)
    assert.are.equal(Names.SLOW_STICKER, s.name)
    assert.are.equal(1800, s.duration_in_ticks)
    assert.is_nil(s.animation)
  end)

  it("copy the flame twice, with no damage, no spread and no pollution", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local lifetime = { [Names.FLAME] = 600, [Names.FLAME_TRAIL] = 60 }
    for name, ticks in pairs(lifetime) do
      local flame = by_name["fire/" .. name]
      assert.are.equal(0, flame.damage_per_tick.amount)
      assert.is_nil(flame.spawn_entity)
      assert.are.equal(0, flame.maximum_spread_count)
      assert.is_nil(flame.emissions_per_second)
      assert.are.equal(ticks, flame.initial_lifetime)
      assert.is_true(flame.hidden)
    end
    local trail = by_name["fire/" .. Names.FLAME_TRAIL]
    assert.are.equal(10, trail.fade_in_duration)
    assert.are.equal(20, trail.fade_out_duration)
  end)

  it("copy the slowdown burst with its sound and no effect", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local burst = by_name["explosion/" .. Names.SLOW_BURST]
    assert.is_nil(burst.created_effect)
    assert.are.same({ filename = "puff.ogg" }, burst.sound)
  end)

  it("copy the slowdown puff with no sound and no effect", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local puff = by_name["explosion/" .. Names.SLOW_PUFF]
    assert.is_nil(puff.created_effect)
    assert.is_nil(puff.sound)
    assert.is_true(puff.hidden)
  end)

  it("copy the tesla beam with no action", function()
    local by_name = Stubs.by_name(Ordnance.lookalikes(Stubs.lookalike_opts()))
    local beam = by_name["beam/" .. Names.BEAM]
    assert.is_nil(beam.action)
    assert.is_true(beam.hidden)
    assert.is_table(beam.graphics_set)
  end)

  it("make no look-alike for a source that is gone", function()
    local opts = Stubs.lookalike_opts()
    opts.flame, opts.slow_burst, opts.beam = nil, nil, nil
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    assert.is_nil(by_name["fire/" .. Names.FLAME])
    assert.is_nil(by_name["fire/" .. Names.FLAME_TRAIL])
    assert.is_nil(by_name["explosion/" .. Names.SLOW_BURST])
    assert.is_nil(by_name["explosion/" .. Names.SLOW_PUFF])
    assert.is_nil(by_name["beam/" .. Names.BEAM])
    assert.is_table(by_name["explosion/" .. Names.LANDING])
  end)
end)
```

The picture field of a sticker has the name that
`make api NAME=StickerPrototype.animation` confirms. If the game uses
another name, use that name in the test and the code.

The test in `ordnance_spec.lua` that lists the look-alikes in name
order gets the five new names at their places. Build each at that
place in `Ordnance.lookalikes`.

These assertions count content. Find each by its number and change it:

| File | Now | Becomes | What it counts |
| --- | --- | --- | --- |
| `ordnance_spec.lua` | 10 | 16 | loaded larvae, two places (near lines 172 and 547) |
| `ordnance_spec.lua` | 4 names | 10 names | the recipes of `ao-more-payloads` (near line 579) |
| `ordnance_spec.lua` | 8 and 2 | 14 and 8 | larvae and recipes with grenade left out (near line 617) |
| `stasis_spec.lua` | 14 | 20 | lifecycle items, two places |
| `stasis_spec.lua` | 29 | 41 | effects of the ward research |
| `stasis_spec.lua` | 46 | 64 | prototypes of the base kind |
| `cryo_spec.lua` | 91 | 127 | prototypes of both kinds |
| `cryo_spec.lua` | 29 | 41 | effects of each ward research, two places |

The test "leave out More payloads when it has no recipe" (near line
627) leaves out all five payloads of the research.

The in-game tests that this task must keep green:

- `tests/ingame/content_test.lua`: the count of loaded larvae is 16
  with Space Age and 14 without. The test reads
  `script.active_mods["space-age"]`.
- `tests/ingame/ordnance_test.lua`, "every payload effect entity
  exists": check a live look-alike only when the effect has one, and
  skip a payload whose larva is not in `prototypes.item`.
- Create `tests/ingame/gland_test.lua` with one test, and add the file
  to the test list in `control.lua`: "a live effect with no look-alike
  raises no error". A tamed biter gets an entry in `storage.loaded`
  with `payloads = { "tesla" }`, and one `Damage.live`. The call raises
  no error and creates no entity at the spot. The test is a guard: it
  can pass before the change. It needs no tesla item, so it runs in
  both modes.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/prototypes`
Expected: FAIL. The new tests fail on a missing function or prototype.

- [ ] **Step 3: Build the sticker and the look-alikes**

Write what the Interfaces block names. `puddle()` gets one more step:
it clears `emissions_per_second`. The acid look-alikes keep their
result, because the vanilla acid has none.

- [ ] **Step 4: Wire the data stage**

`data.lua` extends the game with the slow sticker.
`data-final-fixes.lua` passes the three new sources to
`Ordnance.lookalikes`.

- [ ] **Step 5: Add the placeholder names**

In `locale/en/locale.cfg`, add a key for each new prototype, in the
form of the grenade keys. The payload labels are "slowdown", "flame"
and "tesla". The five look-alikes and the sticker are hidden. Give
each a key only if `spec/locale_spec.lua` asks for one.

The description of `ao-more-payloads` becomes one plain sentence that
names all five payloads of the research.

- [ ] **Step 6: Run the tests to see them pass**

Run: `make check`
Expected: PASS for the gates and for the in-game tests in both modes.

- [ ] **Step 7: Commit**

```bash
make format
git add core/balance.lua core/names.lua core/payloads.lua \
  core/prototypes/ordnance.lua data.lua data-final-fixes.lua \
  locale/en/locale.cfg spec/support/stubs.lua spec/core \
  shell/damage.lua control.lua tests/ingame
make stamp
git commit -m "feat: add the slowdown, flame and tesla larvae"
```

---

## Task 3: The classes, the slow sticker and the new effects (shell)

**Files:**

- Modify: `core/balance.lua`, `shell/damage.lua`, `control.lua`,
  `tests/ingame/helpers.lua`, `tests/ingame/damage_test.lua`,
  `tests/ingame/launcher_test.lua`, `tests/ingame/gland_test.lua`

**Interfaces:**

- Consumes: the classes, `Payloads.slows`, the live `kind`, and the
  plan fields `slow`, `ignite`, `beams` and `hit.limit`.
- Produces, in `shell/damage.lua`:
   - `Damage.MOBILE`: the set of the five mobile types. The acid
     sticker of a hazard uses it too.
   - `Damage.slow(opts) -> number`. `opts` has `surface`, `position`,
     `radius`, `force` (a force name) and can have `limit` and
     `spare_force`. It searches only the mobile types, so the limit
     counts only mobile targets. It puts `Names.SLOW_STICKER` on each
     valid target and returns the number of stickers. It deals no
     damage. It does nothing when the sticker prototype is missing.
   - `Damage.hit(hit)` takes an optional `hit.beam`:
     `{ name = string, source = LuaEntity or nil, position = position }`.
     Before it damages a target, it creates one beam from the source
     entity, or from the position, to the target. It creates none when
     the beam prototype is missing.
   - `Damage.detonate(d)` runs the new plan fields. `slow` calls
     `Damage.slow` with no spared force. `ignite` creates
     `ignite.entity` on up to `ignite.trees` trees in `ignite.radius`,
     for the force of `d`. `beams` gives the hit a beam from the
     position of `d`. A hit passes `hit.limit` on.
   - `Damage.live(entry, force)` runs the live effect by its `kind`.
     Each kind shows the look-alike of its effect at the monster, when
     the effect has one. `hit` works as now. `slow` calls
     `Damage.slow` with the monster's force spared.
     `arc` is a hit with a limit, a beam from the monster and the
     monster's force spared.
- Produces, in `control.lua`: the landing blast of a payload that
  slows calls `Damage.slow` in `Balance.blast.radius`, with no limit
  and no spared force. Every other landing blast works as now.

- [ ] **Step 1: Write the failing in-game tests**

Change the tests that exist:

- `tests/ingame/damage_test.lua`, "an acid pool ... does not slow a
  car" (near line 871): the pool now slows the car. Change the title
  and the assertion to one sticker `acid-sticker-big` on the car.
- Move the hazard helpers of `damage_test.lua` (`without`,
  `HAZARD_FIELDS` and `add_hazard`) to `tests/ingame/helpers.lua`, so
  that the new file can run a hazard pass on a private table. One pass
  on the shared `storage.hazards` serves other tests' hazards first.
- `tests/ingame/launcher_test.lua` gets three landing tests:
   - Row `y = 1420`: the flame projectile of the biter. The rock is not
     hurt, and every other target is. No `fire-flame-on-tree` exists at
     the spot after the landing. The helper
     `landing(y, projectile, rule)` gets an optional fourth argument
     for this: a function that runs before `settle_blast` and asserts.
   - Row `y = 1460`, with the tag `space-age`: the tesla projectile of
     the biter, with the helper as it stands. The native, the tamed
     monster and the character are hurt. The tree, the chest and the
     rock are not.
   - Row `y = 1500`: "a slowdown landing slows and takes no health".
     Write it by hand, as the test near line 196 of the file does. It
     places a native biter and a car within 3 tiles, and fires the
     slowdown projectile of the biter. It reads the stickers and the
     health inside the callback of `once_landed`, then destroys what it
     made. Both have the sticker and full health.
   - The slowdown test replaces `Damage.live` with an empty function
     for its ticks, as the test near line 272 replaces `Damage.queue`.
     So the hatched monster's aura cannot slow the targets. Restore the
     function in the callback, and when `fire` fails.

Add these tests to `tests/ingame/gland_test.lua`, in the style of
`tests/ingame/blast_test.lua`. A test for Space Age has the tag
`space-age`, as the tests of `cryo_test.lua` have. Do not return early
from such a test: a test that returns counts as passed.

Each flame test destroys every `fire-flame-on-tree`, `ao-flame` and
`ao-flame-trail` within 6 tiles and removes its hazard, in the tick of
the effect and before it asserts. A tree fire that stays would spread at
random into later tests. A detonation stores its hazard when it
runs. So run the detonation inside the private hazard table too. Read
no damage amount from a chest: a steel
chest resists 90 % of fire damage. Assert only that it lost health.

| Test | Set-up | Assertions |
| --- | --- | --- |
| a flame death burns creatures, plants and buildings, and no rock | `Damage.queue` with `{ "flame" }` for `ao-tamed`, then one `Damage.run_detonations()` and one hazard pass on a private table. A native biter, a tree, a chest and a rock within 2 tiles | The biter, the tree and the chest lost health or died. The rock lost none. Five `ao-flame` exist at the spot |
| a flame death sets a tree alight | The same detonation, with three trees within 2 tiles | At least one `fire-flame-on-tree` exists within 3 tiles |
| a flame death burns with no tree fire prototype (a guard) | Wrap `Damage.entity_exists` so that it returns false for `fire-flame-on-tree` and for `ao-flame`. Run the same detonation and one hazard pass. Three trees and a chest within 2 tiles | The chest lost health. No `fire-flame-on-tree` and no `ao-flame` exist at the spot |
| a fire trail does not spread (a guard) | A tamed flame monster among trees. Call `Damage.live` for its entry once, destroy the monster, and wait with `after_ticks(180, ...)` | No `ao-flame-trail` and no `fire-flame-on-tree` exist within 5 tiles |
| a fire trail hurts a native and spares its pack | A tamed flame monster, a second tamed biter and a native biter within 1 tile. One `Damage.live` | The native lost health. The tamed biter lost none |
| a slowdown death slows mobile targets and takes no health | `Damage.queue` with `{ "slowdown" }`, then one `Damage.run_detonations()`. A native biter, a car and a tamed biter within 5 tiles | Each has one sticker `ao-slow-sticker` in `LuaEntity.stickers`. Each has full health. One `ao-slowdown-burst` exists at the spot |
| a slowdown death spares what cannot move | The same detonation, with a tree and a chest within 5 tiles | The detonation raises no error. Neither has a sticker |
| a slowdown aura slows a native and a player, and spares its pack | A tamed slowdown monster, a second tamed biter, a native biter and a character of the force `player` within 3 tiles. One `Damage.live` | The native and the character have the sticker. The tamed biter has none. One `ao-slowdown-puff` exists at the monster |
| a slowdown aura slows at most 8 targets | A tamed slowdown monster and 12 native biters within 3 tiles. One `Damage.live` | Exactly 8 natives have the sticker |
| Space Age: a tesla death hurts creatures only | `Damage.queue` with `{ "tesla" }`, then one `Damage.run_detonations()`. A native biter, a tree, a chest and a nest within 5 tiles | The biter lost health or died. The other three lost none. At least one `ao-tesla-beam` exists within 8 tiles |
| Space Age: a tesla death hits at most 10 creatures | The same, with 14 native biters within 5 tiles | Exactly 10 lost health or died |
| Space Age: a tesla arc hits at most 3 creatures and spares its pack | A tamed tesla monster, a second tamed biter and 5 native biters within 2 tiles. One `Damage.live` | Exactly 3 natives lost health. The tamed biter lost none |
| Space Age: a tesla arc reaches a player | A tamed tesla monster and a character of the force `player` within 2 tiles. One `Damage.live` | The character lost health |
| a hit with a missing beam raises no error (a guard) | Call `Damage.hit` with the payload `explosive` and a `beam` that names `ao-no-such-beam` | A chest in the radius lost health. The call raises no error |

A native biter attacks what stands near it. Read each health in the
tick of the effect. Or give the natives the command to stand still, as
the tests of `damage_test.lua` do.

The rows with "(a guard)" can pass before the code of this task. Each
keeps a case of Review Focus from a later change.

- [ ] **Step 2: Run them to see them fail**

Run: `make ingame`
Expected: FAIL. The tests of the slow sticker, the tree fire, the arc
and the beam fail. A flame death burns already, through the hazard
pass. Note which tests pass before the change.

- [ ] **Step 3: Write the shell code**

Write what the Interfaces block names. Three facts from the probe
bind the code:

- `create_entity` with a sticker raises an error for a target that
  cannot take one. So `Damage.slow` filters its search by the mobile
  types and never tries another entity.
- A second sticker of the same prototype replaces the first. So
  `Damage.slow` does not look for an old sticker.
- `LuaEntity.damage` raises an error on an entity without health.
  `Damage.targets` already checks `is_entity_with_health`.

The comment on `MOBILE` in `shell/damage.lua` says that vehicles get no
slowdown. Replace it with the new rule.

A beam needs a duration. Look up `LuaSurface.create_entity` and the
beam fields with `make api`, and give the beam the duration 20 ticks
from a new number `Balance.payload_damage.beam_ticks`.

- [ ] **Step 4: Run all tests in both modes**

Run: `make check`
Expected: PASS for `fast`, `gates` and `ingame` in both modes.

- [ ] **Step 5: Commit**

```bash
make format
git add core/balance.lua shell/damage.lua control.lua tests/ingame
make stamp
git commit -m "feat: slow, burn and arc with the gland payloads"
```

---

## Task 4: The docs

**Files:**

- Modify: `CHANGELOG.md`, `wiki/Loading-and-payloads.md`,
  `wiki/First-steps.md`, `wiki/Home.md`, `docs/architecture.md`

- [ ] **Step 1: Update the texts**

Read each fact from the code, not from this plan.

- `CHANGELOG.md`, under Unreleased. Added: slowdown capsule,
  flamethrower ammo and, with Space Age, tesla ammo as payloads.
  Changed: an acid pool also slows vehicles and pentapods.
- `wiki/Loading-and-payloads.md`: a row for each new payload in the
  form of the rows that exist. For each: the item, what the monster
  does while it lives, what happens when it dies, and what it hurts.
  State that a fire burst can start a forest fire, that a slowdown
  payload deals no damage, and that the tesla payload needs Space Age.
  Update the text on what a payload hurts where it says "living
  things" in a way that the new classes change.
- `wiki/First-steps.md` and `wiki/Home.md`: each list of payloads and
  the row of `MOAR PAYLOADS` name the new payloads.
- `docs/architecture.md`: where it names the target classes or the
  fields of a plan, name the new ones.

Run `/ste80-humanizer` in British English on the changed text.

- [ ] **Step 2: Run the text gates**

Run: `make text`
Expected: PASS.

- [ ] **Step 3: Commit**

```bash
git add CHANGELOG.md wiki docs/architecture.md
make stamp
git commit -m "docs: describe the slowdown, flame and tesla payloads"
```

The controller pushes the branch and opens the PR, with the title
`feat: add the slowdown, flame and tesla payloads`. The PR description
says that the PR has two flame look-alikes and a puff for the slowdown
aura, where the spec names one look-alike and no puff. The maintainer
decided both on 2026-12-01.

## Spec coverage

| Spec item of PR 2 | Task |
| --- | --- |
| Slowdown, flame and tesla in the payload table, as single payloads | 1, 2 |
| The classes creature and plant, and the table of what each payload hurts | 0, 1 |
| The numbers of the gland payloads | 1 |
| The mobile set, also for acid (call 3) | 3 |
| `Damage.slow`, with a search by the mobile types | 3 |
| A sticker of the mod's own, built in `data.lua` | 2 |
| Flame is a trail and a burst. The burst sets up to 10 trees alight (call 6) | 1, 2, 3 |
| Tesla arcs to up to 3 creatures in 3 tiles, and hits up to 10 when it dies | 1, 3 |
| Live effects spare their own force and reach a player (call 5) | 3 |
| Nests are buildings (call 2), and acid keeps its hold on plants (call 4) | 0 |
| A slowdown landing slows and deals no damage. A flame landing sets no tree alight | 3 |
| Look-alikes for the flame, the slowdown burst and the tesla beam | 2 |
| Tesla has no larva without Space Age | 2 |
| The wiki and the changelog | 4 |

Not in this PR, by the spec's delivery order: two payloads in one
larva, `Payloads.live` as a list, built names, the tab and Expand
Orifices I (PR 3). The atomic payload (PR 4).
