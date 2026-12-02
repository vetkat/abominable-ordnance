# Atomic payload for version 2 (PR 4) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps
> use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A larva can carry an atomic bomb. The monster glows and walks
slowly. When it dies, the vanilla atomic blast goes off, and a fallout
hurts living things for three minutes.

**Architecture:** `core/payloads.lua` gets the payload `atomic` and the
effect `fallout`, and two new fields of a death plan: `projectile` and a
payload name in `hazard`. `shell/damage.lua` keeps atomic detonations in
a queue of their own and runs one of them every `Balance.atomic.gap`
ticks.

`core/prototypes/ordnance.lua` builds the damage type of the fallout,
the sticker of an atomic monster and the research Nuclear payload.
`control.lua` gives an atomic monster its light and its sticker.

**Tech Stack:** Factorio 2.1 Lua, busted for the core, factorio-test for
the in-game tests, `make check` for all gates.

**Spec:** `docs/superpowers/specs/2026-11-30-loading-v2-design.md`
(approved 2026-12-01). This plan covers the last of the four PRs in
"Delivery". The probe results are in the table of Task 0 in
`docs/superpowers/plans/2026-12-01-loading-v2-blast-payloads.md`. Two
facts of that probe failed, and "Decisions the plan makes" handles
both.

## Global Constraints

- The target is Factorio 2.1, with and without Space Age.
- `Payloads.ALL` after this PR, in order: explosive, grenade, cluster,
  atomic, acid, poison, slowdown, flame, tesla. The first four are
  blast payloads.
- A species with two slots has 39 loadouts, and 30 without tesla. The
  mod has 78 loaded larvae with Space Age and 60 without.
- The atomic payload hurts all four target classes. Its landing blast
  uses the classes and the damage type of `explosive`, with the amount
  and the radius of `Balance.blast`.
- The fallout hurts creatures and plants. It hurts no rock and no
  building, and a nest is a building. Its damage type is `ao-fallout`,
  which nothing resists.
- The numbers, all in `core/balance.lua`:
  `payload_damage.fallout = { damage = 20, radius = 12, ticks = 10800 }`,
  `payload_damage.atomic_fallback = { damage = 400, radius = 12 }`,
  `nuclear_research = { count = 1000, time = 45 }`, and the table
  `atomic` of the Interfaces block of Task 1.
- An atomic monster has no live effect and stays out of the live pass.
- The research Nuclear payload unlocks every loading recipe with an
  atomic bomb, for one payload and for two. Each loading recipe belongs
  to exactly one research.
- No prototype name of an earlier release changes. `storage` gains
  three fields, and every reader accepts a save that lacks them.
- A core module never names `game`, `storage`, `script`, `defines`,
  `prototypes`, `rendering`, `helpers`, `remote`, `commands`, `rcon`,
  `settings`, `mods` or `data`.
- No file in `core/`, `shell/` or `control.lua` uses `math.random`.
- The names that a player sees are plain placeholders. The maintainer
  writes the final text before the release PR.
- A change to mod code gets a line under Unreleased in `CHANGELOG.md`.
  `mod-description-long.md` and `README.md` do not change.
- Commits: `make format`, `git add <files>` (never `-A`), `make stamp`,
  `git commit`, each as a Bash call of its own.
- Look up each Factorio API name with `make api NAME=<name>` before you
  use it.
- In-game tests destroy what they create before they assert, and give
  every poll an upper bound. The new file `tests/ingame/atomic_test.lua`
  uses the row `y = 10000`, from `x = 4000.5` on, with spots on tile
  centres. A test that sets off the vanilla atomic blast keeps 300
  tiles to the next spot, because the blast reaches 35 tiles and
  changes the ground.

In every step, `BUSTED` stands for
`lua5.2 /usr/lib/luarocks/rocks-5.2/busted/2.3.0-1/bin/busted --lua=lua5.2`.

## Pull request

| PR | Branch | Tasks |
| --- | --- | --- |
| 4. Atomic | `feat/atomic-payload` | 0 to 4 |

`/simplify` and code review get 4 reviewers, by the table in
`CLAUDE.md`. The PR changes `shell/`, `control.lua`, the data stage and
a shared core module.

Each commit of the plan leaves both test suites green. Task 0 commits
only its result in this file. Task 1 and Task 2 share one commit. Run
`make check` before each commit, not only the gates of the git hook.

## Items for each species

| | With Space Age | Without |
| --- | --- | --- |
| Loaded larvae, one payload | 9 | 8 |
| Loaded larvae, two payloads | 30 | 22 |
| Warded larvae (one payload, each ward kind) | 18 | 8 |
| Items after this PR | 57 | 38 |
| Items before this PR | 49 | 32 |

These are the totals of the spec.

## Decisions the plan makes

Two facts of the probe failed. The maintainer decided the first five
calls of this list on 2026-12-02. The last two are the planner's.

- **The atomic blast and friendly fire (probe fact 2).** The vanilla
  rocket spares the monsters of its own force when that force has
  friendly fire off. The mod never turns friendly fire off, so in a
  normal game the blast hurts everything. Decided: the plan keeps the
  vanilla rocket and adds one line to `wiki/Compatibility.md`. The other choice
  is the fallback of the spec for every atomic death: a picture and one
  script hit of 400 damage in 12 tiles. That loses the vanilla ground
  effects, the sound and the 35 tiles of reach.
- **The gap between two atomic blasts (probe fact 3).** Ten blasts on
  ten ticks in a row cost 5.6 to 6.6 ms a tick, above the limit of
  5 ms. The spec's fallback is a larger `atomic.gap`.

  A gap does not make a blast cheaper. One blast costs about 160 to
  185 ms of update time in all, spread over about 278 ticks. The gap
  only spreads the blasts. For the ten blasts of the spec's test, the
  probe numbers give a mean below 5 ms from a gap of 11 ticks on. The
  plan starts from 15 ticks. Ten atomic monsters that die together
  then go off over 135 ticks, a little over 2 seconds.

  With more than about eleven atomic deaths in one wave, the mean goes
  above 5 ms again at a gap of 15: twenty deaths give about 6.6 ms. A
  gap of about 40 ticks keeps any number of deaths below 5 ms, and ten
  monsters then take 6 seconds. A player who fires twenty vanilla
  atomic bombs pays the same cost.

  Decided: the maintainer chooses the gap after the measurement. Task
  0 measures the gaps and the cost of one blast. The build of Tasks 1
  to 4 waits for the maintainer's number.
- **The science packs of Nuclear payload.** The spec lists the packs of
  the vanilla Atomic bomb research for each mode. The plan reads them
  from that research in the data stage, so that they also follow a mod
  that changes it. When the research does not exist, Nuclear payload
  takes the packs of Expand Orifices I.
- **The prerequisites of Nuclear payload.** It needs Expand Orifices I
  and the vanilla Atomic bomb research. When another mod removed one of
  them, it drops that one. Without Expand Orifices I it needs MOAR
  PAYLOADS, and without that Ordnance loading.
- **The placeholder names.** The research is "Nuclear payload", the
  payload label is "atomic bomb", and the damage type is "Fallout".
- **The picture of the fallback.** When another mod removed
  `atomic-rocket`, the death shows the vanilla `nuke-explosion` as it
  is, as the spec says. The mod builds no look-alike for it.
- **Every hazard plan names its payload.** The spec gives the `hazard`
  field a payload name for the fallout. The plan gives it to acid,
  poison and flame too, so that the shell reads one form.

## Review Focus

A player or another mod can cause each case. Each has a test in the
task that owns the code.

1. Another mod removes `atomic-rocket`. An atomic death then deals the
   fallback hit, starts the fallout and raises no error (Task 1, step 1
   and Task 3, step 1).
2. Another mod removes the atomic bomb item or the Atomic bomb
   research. Without the item, the mod has no atomic larva and no
   Nuclear payload. Without the research, Nuclear payload names no
   missing prerequisite and still has science packs (Task 2, step 1).
3. A save from an earlier release has no atomic queue and no last
   tick. The first atomic death after the update queues and goes off,
   also when `on_configuration_changed` did not run (Task 3, step 1).
4. Five atomic monsters and three grenade monsters die in one tick.
   The grenades go off in that tick, and the atomic blasts one in each
   gap (Task 3, step 1).
5. An atomic monster goes feral. It keeps its sticker and its light,
   and its death belongs to the feral force (Task 3, step 1).

---

## Task 0: Measure the gap

This task writes no mod code. It measures in a throwaway copy of the
repository, as Task 0 of the blast payload plan did, and records the
result here.

**Files:**

- Modify: `docs/superpowers/plans/2026-12-02-loading-v2-atomic.md`
  (the table below)

- [ ] **Step 1: Write the probe in a copy**

Copy the repository to a scratch folder, and add an in-game test
there. The test runs once for each gap of 15, 20, 30 and 40 ticks. A
run creates ten `atomic-rocket` projectiles for the force `ao-tamed`,
one every gap ticks. Each has its own spot as target and the speed 1,
and the spots are 100 tiles apart.

A `helpers.create_profiler` runs from the first blast until 278 ticks
after the last. The effects of one blast took that time in check 3 of
the earlier probe. The mean update time is the profiler's time over
the ticks.

- [ ] **Step 2: Run it in both modes**

Run in the copy: `tools/ingame.sh`
Expected: one `probe` line in the log for each gap and mode.

- [ ] **Step 3: Record the result and the value**

| Gap in ticks | Mean in ms, base | Mean in ms, Space Age |
| --- | --- | --- |
| 15 | 2.00 (1.80 to 2.09) | 2.18 (2.04 to 2.82) |
| 20 | 1.44 (1.11 to 3.76) | 1.81 (1.22 to 1.91) |
| 30 | 1.42 (1.23 to 1.58) | 1.13 (0.83 to 1.76) |
| 40 | 1.27 (0.96 to 1.97) | 1.35 (1.27 to 1.44) |

The probe ran on 2026-12-02. Each cell is the median of five runs,
with the lowest and the highest run in brackets. Each value is the
mean update time with the blasts, less the mean of a control window
with no blast. The control window had the same number of ticks on the
same spots, just before the blasts.

The window runs from the first
blast until 278 ticks after the last. At the gap of 15 it has 413
ticks, and at the gap of 40 it has 638 ticks. The control means were
0.2 to 1.5 ms a tick. Every gap of the table keeps the mean below
5 ms.

One blast alone adds 61 ms of update time in the base game (median of
15 runs, from minus 46 to 292 ms). With Space Age it adds 73 ms (47 to
104 ms). The window was 278 ticks.

Larger waves, with the same method and five runs each:

| Blasts and gap | Mean in ms, base | Mean in ms, Space Age |
| --- | --- | --- |
| 20 at 15 ticks | 2.98 (2.67 to 3.82) | 3.45 (2.95 to 4.24) |
| 40 at 15 ticks | 4.87 (4.53 to 7.44) | 5.29 (3.98 to 5.49) |
| 20 at 40 ticks | 1.42 (1.14 to 2.32) | 1.33 (1.23 to 1.63) |
| 40 at 40 ticks | 2.44 (2.23 to 2.48) | 2.07 (1.89 to 2.66) |

The machine: `AMD Ryzen 9 5900X 12-Core Processor`, with Factorio
2.1.25 headless. The game was a new `base/freeplay` map. Each spot was
250 tiles from the next, and 3000 to 9900 tiles from the spawn.

The probe generated 5 by 5 chunks around each spot. It checked each chunk
with `LuaSurface.is_chunk_generated` before the first blast. Within 35
tiles, a spot had a median of 74 trees (0 to 354), 8 native entities
(0 to 55) and 2 rocks. About one spot in five stood on water.

The same ten blasts at the gap of 15 ran on two other grounds. On bare
ground, with every entity within 45 tiles removed, the mean was
1.70 ms (1.57 to 1.76) in the base game and 1.57 ms (1.33 to 1.96) with
Space Age. In a planted forest of 510 to 933 trees a spot, it was
1.68 ms (1.54 to 1.87) and 1.64 ms (1.34 to 1.78). The natural ground
cost more than both. Its natives, rocks and cliffs are a likely cause.

The limits: the profiler gives the mean of a window, not the cost of
the worst tick. The control varies from run to run on this desktop
machine, so a difference below about 0.5 ms between two gaps is noise.
The cost of one blast is within that noise in the base game. A blast
in a large factory or a big nest hits more, and costs more.

Measure one blast alone too, and write the whole update time that it
adds, in ms, for each mode. Take it as the profiler's time over 278
ticks with the blast, less the time of a run with no blast over the
same number of ticks. Write the machine's CPU beside the table.

Then stop and report. The maintainer reads the table and chooses the
gap. `Balance.atomic.gap` in Task 1 is that number, and the value 15
in the Interfaces block of Task 1 stands only until then. If no gap of
the table keeps the mean at 5 ms or below, say so in the report.

- [ ] **Step 4: Commit the table**

```bash
git add docs/superpowers/plans/2026-12-02-loading-v2-atomic.md
make stamp
git commit -m "docs: record the measured gap between atomic blasts"
```

---

## Task 1: The rules of the atomic payload (core)

**Files:**

- Modify: `core/balance.lua`, `core/names.lua`, `core/payloads.lua`
- Test: `spec/core/payloads_spec.lua`

**Interfaces:**

- Produces, in `core/balance.lua`:
   - `payload_damage.fallout` and `payload_damage.atomic_fallback`,
     with the values of the Global Constraints.
   - `nuclear_research = { count = 1000, time = 45 }`.
   - The table `atomic`, with the value of Task 0 for `gap`:

     ```lua
     atomic = {
       gap = 15,
       rocket_speed = 1,
       speed = 0.6,
       sticker_ticks = 4294967295,
       light = {
         sprite = "utility/light_medium",
         scale = 2,
         intensity = 0.6,
         color = { r = 0.3, g = 1, b = 0.3 },
       },
     },
     ```

- Produces, in `core/names.lua`: `NUCLEAR_TECH = "ao-nuclear-payload"`,
  `FALLOUT = "ao-fallout"`, `ATOMIC_STICKER = "ao-atomic-sticker"`,
  `ATOMIC_ROCKET = "atomic-rocket"` and
  `NUKE_EXPLOSION = "nuke-explosion"`.
- Produces, in `core/payloads.lua`:
   - The payload `atomic`, fourth in `Payloads.ALL`: item
     `atomic-bomb`, icon `__base__/graphics/icons/atomic-bomb.png`,
     `kind = "blast"`, all four target classes, damage type
     `explosion`, `tech = Names.NUCLEAR_TECH`, and no live effect. It
     has a `death` table, as every payload has, because
     `Payloads.slows` and `Payloads.on_death` read that table. The
     table names the rocket, the picture of the fallback and the two
     records of `Balance.payload_damage` that the plan reads:
     `atomic_fallback` for the hit and `fallout` for the hazard.
     `Balance.payload_damage` gets no record `atomic`.
   - The effect `fallout` in `Payloads.EFFECTS`: the targets creature
     and plant, the damage type `Names.FALLOUT`, and an empty `death`
     table.
   - `Payloads.tech(loadout)` returns `Names.NUCLEAR_TECH` for every
     loadout that holds `atomic`. The other loadouts keep their
     research.
   - `Payloads.glows(names) -> boolean`: true when a name is `atomic`.
   - `Payloads.own_queue(name) -> boolean`: true for `atomic`. An
     unknown name gives false.
   - The plan of `Payloads.on_death` for `atomic`. When
     `exists(Names.ATOMIC_ROCKET)` is true, it has
     `projectile = { name = Names.ATOMIC_ROCKET, speed = 1 }`, no
     `hit` and no entity. When it is false, it has
     `hit = { damage = 400, radius = 12 }` and the entity
     `Names.NUKE_EXPLOSION` at the death spot, if that exists. In both
     cases it has `hazard = { ticks = 10800, payload = "fallout" }`.
   - Every other plan with a hazard names its own payload:
     `hazard = { ticks = 900, payload = "acid" }`, and the same form
     for poison and flame.

Confirm the icon path in the game's data folder before you use it.

- [ ] **Step 1: Write the failing tests**

In `spec/core/payloads_spec.lua`, the tests that list or count the
payloads and the loadouts get the atomic payload. Find each by what it
asserts:

- The order of `Payloads.ALL` gets `atomic`. So do the maps of the
  kinds, the items and each payload's `tech`, and the table of the
  classes.
- The keys of one slot are nine. With two slots the list has 39 keys:
  `tesla` is the 9th, `explosive-acid` the 10th, `explosive-tesla` the
  14th, `cluster-tesla` the 24th, `atomic-acid` the 25th,
  `atomic-tesla` the 29th, `acid-poison` the 30th and `flame-tesla`
  the 39th.
- With tesla left out, 30 loadouts of two slots are present and 8 of
  one slot.
- Five assertions compare a whole `hazard` of acid, poison or flame
  (near lines 115, 125, 141, 415 and 425). Each expects the payload
  name too.

Add:

```lua
describe("the atomic payload", function()
  local exists = function()
    return true
  end
  local function without(...)
    local gone = {}
    for _, name in ipairs({ ... }) do
      gone[name] = true
    end
    return function(name)
      return not gone[name]
    end
  end

  it("is a blast payload that hurts every class", function()
    for _, class in ipairs(Payloads.CLASSES) do
      assert.is_true(Payloads.hits("atomic", class), class)
    end
    assert.are.equal("explosion", Payloads.damage_type("atomic"))
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      assert.are_not.equal("atomic", loadout[2])
    end
  end)

  it("has no live effect", function()
    assert.are.same({}, Payloads.live({ "atomic" }))
    assert.is_false(Payloads.has_live({ "atomic" }))
    assert.is_true(Payloads.has_live({ "atomic", "acid" }))
  end)

  it("glows, alone and with a second payload", function()
    assert.is_true(Payloads.glows({ "atomic" }))
    assert.is_true(Payloads.glows({ "atomic", "poison" }))
    assert.is_false(Payloads.glows({ "explosive", "poison" }))
    assert.is_false(Payloads.glows({}))
  end)

  it("waits in a queue of its own", function()
    assert.is_true(Payloads.own_queue("atomic"))
    assert.is_false(Payloads.own_queue("grenade"))
    assert.is_false(Payloads.own_queue("fallout"))
    assert.is_false(Payloads.own_queue("glitter"))
  end)

  it("gives every loadout with an atomic bomb to Nuclear payload", function()
    assert.are.equal("ao-nuclear-payload", Names.NUCLEAR_TECH)
    assert.are.equal(Names.NUCLEAR_TECH, Payloads.tech({ "atomic" }))
    assert.are.equal(Names.NUCLEAR_TECH, Payloads.tech({ "atomic", "acid" }))
    assert.are.equal(Names.ORIFICES_TECH, Payloads.tech({ "explosive", "acid" }))
    assert.are.equal(Names.MORE_TECH, Payloads.tech({ "grenade" }))
  end)

  it("fires the vanilla rocket and starts a fallout when it dies", function()
    local plan = Payloads.on_death({ "atomic" }, { x = 1, y = 2 }, exists)[1]
    assert.are.same({ name = "atomic-rocket", speed = 1 }, plan.projectile)
    assert.are.same({ ticks = 10800, payload = "fallout" }, plan.hazard)
    assert.are.same({}, plan.entities)
    assert.is_nil(plan.hit)
  end)

  it("deals one hit with a picture when the rocket is gone", function()
    local plan = Payloads.on_death({ "atomic" }, { x = 1, y = 2 }, without("atomic-rocket"))[1]
    assert.is_nil(plan.projectile)
    assert.are.same({ damage = 400, radius = 12 }, plan.hit)
    assert.are.same({ { name = "nuke-explosion", position = { x = 1, y = 2 } } }, plan.entities)
    assert.are.same({ ticks = 10800, payload = "fallout" }, plan.hazard)
  end)

  it("still deals the hit when the picture is gone too", function()
    local none = without("atomic-rocket", "nuke-explosion")
    local plan = Payloads.on_death({ "atomic" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 400, radius = 12 }, plan.hit)
  end)

  it("gives no other plan a projectile", function()
    for _, name in ipairs({ "explosive", "grenade", "cluster", "acid", "flame", "tesla" }) do
      assert.is_nil(Payloads.on_death({ name }, { x = 0, y = 0 }, exists)[1].projectile, name)
    end
  end)
end)

describe("the fallout", function()
  it("hurts creatures and plants only, with its own damage type", function()
    assert.is_true(Payloads.hits("fallout", "creature"))
    assert.is_true(Payloads.hits("fallout", "plant"))
    assert.is_false(Payloads.hits("fallout", "rock"))
    assert.is_false(Payloads.hits("fallout", "building"))
    assert.are.equal("ao-fallout", Payloads.damage_type("fallout"))
    assert.are.same({ damage = 20, radius = 12, ticks = 10800 }, Payloads.numbers("fallout"))
  end)

  it("is no payload of a larva", function()
    assert.is_nil(Payloads.decode("ao-hatch-biter-fallout"))
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      assert.is_nil(Payloads.key(loadout):find("fallout", 1, true))
    end
  end)

  it("names the payload of each hazard plan", function()
    local exists = function()
      return true
    end
    for _, name in ipairs({ "acid", "poison", "flame" }) do
      local plan = Payloads.on_death({ name }, { x = 0, y = 0 }, exists)[1]
      assert.are.equal(name, plan.hazard.payload)
    end
  end)
end)
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: FAIL. The first failure names the map of the items or the
payload order.

- [ ] **Step 3: Add the numbers, the names and the rules**

Write what the Interfaces block names.

- [ ] **Step 4: Run the tests to see them pass**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: PASS, 0 failures.

- [ ] **Step 5: Do not commit yet**

The whole suite now fails, and the git hook runs the whole suite. The
builders already build a larva for each atomic loadout, and their
recipes have no research. The next task repairs that. Its commit holds
the files of this task too.

---

## Task 2: The larvae, the research and the prototypes (data stage)

**Files:**

- Modify: `core/prototypes/ordnance.lua`, `data.lua`,
  `shell/damage.lua`, `locale/en/locale.cfg`, `spec/support/stubs.lua`,
  `spec/locale_spec.lua`
- Test: `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`,
  `spec/core/prototypes/cryo_spec.lua`, `tests/ingame/content_test.lua`,
  `tests/ingame/ordnance_test.lua`

**Interfaces:**

- Consumes: the payload, the names and the numbers of Task 1.
- Produces, in `core/prototypes/ordnance.lua`:
   - `Ordnance.ATOMIC_TECH = "atomic-bomb"`. `Ordnance.VANILLA_TECHS`
     does not change: MOAR PAYLOADS takes every name of that list as a
     prerequisite, and it must not need the Atomic bomb research.
   - `Ordnance.prototypes(opts)` reads a new field `opts.atomic_packs`,
     a list of science pack names or nil.
   - The technology `Names.NUCLEAR_TECH` unlocks every loading recipe
     of a loadout with `atomic`. It has the icon of Ordnance loading,
     the count 1000 and the time 45. Its packs are `opts.atomic_packs`,
     or the packs of Expand Orifices I when that field is nil. Its
     first prerequisite is `Names.ORIFICES_TECH` when the builder made
     that research, else `Names.MORE_TECH` when it made that one, else
     `Names.ORDNANCE_TECH`. Its second is `Ordnance.ATOMIC_TECH` when
     `opts.technologies` holds it. With no atomic recipe, the builder
     makes no such technology.
   - The prototype list holds `{ type = "damage-type", name =
     Names.FALLOUT }`, also when the atomic payload is left out.
   - `Ordnance.atomic_sticker() -> prototype`: the type `sticker`, the
     name `Names.ATOMIC_STICKER`, `hidden = true`,
     `duration_in_ticks = 4294967295`,
     `target_movement_modifier = 0.6`, no picture and no damage field.
- Produces, in `data.lua`:
   - `technologies` gets an entry for `Ordnance.ATOMIC_TECH`, beside
     the loop over `Ordnance.VANILLA_TECHS`.
   - `atomic_packs` is the list of the pack names in
     `data.raw.technology["atomic-bomb"].unit.ingredients`. It is nil
     when the research or its `unit` does not exist.
   - `data:extend` gets `Ordnance.atomic_sticker()`.
- Produces, in `shell/damage.lua`: `start_hazard` stores
  `plan.hazard.payload` as the payload of the hazard. Until the next
  task, `Damage.detonate` ignores the field `projectile`. So an atomic
  death starts only its fallout, and raises no error.
- `Stubs.ordnance_opts()` gets `technologies["atomic-bomb"] = true` and
  `atomic_packs` with the six packs of the base game: automation,
  logistic, chemical, military, production and utility science pack.

- [ ] **Step 1: Write the failing tests**

Add to `spec/core/prototypes/ordnance_spec.lua`. The helper
`built(left_out)` is local to the describe "the larvae with two
payloads" (near line 847). Copy it into the new describe. The describe
"the blast payload prototypes" has another `built` with another
meaning: do not use that one.

```lua
describe("the atomic prototypes", function()
  it("build 39 loaded larvae for each species", function()
    local by_name, loaded = built()
    assert.are.equal(78, #loaded)
    assert.is_table(by_name["ammo/ao-biter-larva-atomic"])
    assert.is_table(by_name["ammo/ao-spitter-larva-atomic-tesla"])
    assert.is_nil(by_name["ammo/ao-biter-larva-explosive-atomic"])
    assert.are.equal("004", by_name["ammo/ao-biter-larva-atomic"].order)
    assert.are.equal("009", by_name["ammo/ao-biter-larva-tesla"].order)
  end)

  it("unlock every atomic recipe with Nuclear payload", function()
    local by_name = built()
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.equal(12, #tech.effects)
    assert.are.same({ Names.ORIFICES_TECH, "atomic-bomb" }, tech.prerequisites)
    assert.are.equal(1000, tech.unit.count)
    assert.are.equal(45, tech.unit.time)
    assert.are.same({
      { "automation-science-pack", 1 },
      { "logistic-science-pack", 1 },
      { "chemical-science-pack", 1 },
      { "military-science-pack", 1 },
      { "production-science-pack", 1 },
      { "utility-science-pack", 1 },
    }, tech.unit.ingredients)
  end)

  it("give each loading recipe to exactly one of the four researches", function()
    local by_name = built()
    local owners = {}
    local techs = { Names.ORDNANCE_TECH, Names.MORE_TECH, Names.ORIFICES_TECH, Names.NUCLEAR_TECH }
    for _, name in ipairs(techs) do
      for _, effect in ipairs(by_name["technology/" .. name].effects) do
        owners[effect.recipe] = (owners[effect.recipe] or 0) + 1
      end
    end
    local recipes = 0
    for key, p in pairs(by_name) do
      if key:find("^recipe/ao%-load%-") then
        recipes = recipes + 1
        assert.are.equal(1, owners[p.name], p.name)
      end
    end
    assert.are.equal(78, recipes)
    assert.are.equal(50, #by_name["technology/" .. Names.ORIFICES_TECH].effects)
  end)

  it("build nothing atomic when the atomic bomb is left out", function()
    local by_name, loaded = built({ atomic = true })
    assert.are.equal(66, #loaded)
    assert.is_nil(by_name["technology/" .. Names.NUCLEAR_TECH])
    assert.is_nil(by_name["ammo/ao-biter-larva-atomic"])
  end)

  it("keep the prerequisites of MOAR PAYLOADS", function()
    local tech = built()["technology/" .. Names.MORE_TECH]
    assert.are.same({ Names.ORDNANCE_TECH, "military-4", "flamethrower" }, tech.prerequisites)
  end)

  it("drop the Atomic bomb research when it does not exist", function()
    local opts = Stubs.ordnance_opts()
    opts.technologies["atomic-bomb"] = nil
    opts.atomic_packs = nil
    local tech = Stubs.by_name((Ordnance.prototypes(opts)))["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.ORIFICES_TECH }, tech.prerequisites)
    local orifices = built()["technology/" .. Names.ORIFICES_TECH]
    assert.are.same(orifices.unit.ingredients, tech.unit.ingredients)
  end)

  it("need MOAR PAYLOADS when Expand Orifices I does not exist", function()
    local glands = { acid = true, poison = true, slowdown = true, flame = true, tesla = true }
    local by_name = built(glands)
    assert.is_nil(by_name["technology/" .. Names.ORIFICES_TECH])
    local tech = by_name["technology/" .. Names.NUCLEAR_TECH]
    assert.are.same({ Names.MORE_TECH, "atomic-bomb" }, tech.prerequisites)
    assert.are.equal(2, #tech.effects)
  end)

  it("build the damage type of the fallout", function()
    assert.is_table(built()["damage-type/" .. Names.FALLOUT])
  end)

  it("build the sticker of an atomic monster from the balance numbers", function()
    local s = Ordnance.atomic_sticker()
    assert.are.equal("sticker", s.type)
    assert.are.equal(Names.ATOMIC_STICKER, s.name)
    assert.are.equal(4294967295, s.duration_in_ticks)
    assert.are.equal(0.6, s.target_movement_modifier)
    assert.is_true(s.hidden)
    assert.is_nil(s.animation)
    assert.is_nil(s.damage_per_tick)
  end)
end)
```

The builders read the set `left_out` as it is. So a test can leave out
acid, although `data.lua` never does.

These assertions count content. Find each by what it counts:

| File | Now | Becomes | What it counts |
| --- | --- | --- | --- |
| `ordnance_spec.lua` | 66 | 78 | the records of the loaded larvae, each place |
| `ordnance_spec.lua` | 16 | 18 | the larva names with one payload |
| `ordnance_spec.lua` | 50 | 60 | the records with tesla left out, and with flame left out. The 50 effects of Expand Orifices I stay |
| `ordnance_spec.lua` | 54 | 66 | the records with grenade left out |
| `ordnance_spec.lua` | `"008"`, `"014"` | `"009"`, `"015"` | the `order` of the tesla larva and of grenade with acid |
| `ordnance_spec.lua` | `loaded[66]` | `loaded[78]` | the last record, still `ao-spitter-larva-flame-tesla` |
| `stasis_spec.lua` | 20 | 22 | lifecycle items, two places |
| `stasis_spec.lua` | 16 | 18 | the larvae that a ward holds (near line 581) |
| `stasis_spec.lua` | 41 | 45 | effects of the ward research |
| `stasis_spec.lua` | 66 | 72 | prototypes of the base kind |
| `cryo_spec.lua` | 131 | 143 | prototypes of both kinds |
| `cryo_spec.lua` | 41 | 45 | effects of each ward research |

The test "give each loading recipe to exactly one research" of the
describe "the larvae with two payloads" goes: the new test above
replaces it. The test of Expand Orifices I in that describe keeps its
50 effects.

In `spec/locale_spec.lua`, `SECTION` gets
`["damage-type"] = "damage-type-name"`.

The in-game tests that this task must keep green:

- `tests/ingame/content_test.lua`: the count of loaded larvae is 78
  with Space Age and 60 without. Add the names
  `ao-biter-larva-atomic` and `ao-spitter-larva-atomic-acid`, and the
  warded item `ao-warded-biter-larva-atomic`. Add a test that the
  damage type `ao-fallout` and the sticker `ao-atomic-sticker` exist.
  Add a test that `ao-nuclear-payload` has the same science packs as
  the vanilla research `atomic-bomb`. It reads
  `research_unit_ingredients` of both and compares the names as sets.
  It runs in both modes.
- `tests/ingame/ordnance_test.lua`, "every payload effect entity
  exists": the death of the atomic payload has no field `entity`, and
  neither has the effect `fallout`. The loops skip a payload or an
  effect with no `death.entity`. Check that `atomic-rocket` and
  `nuke-explosion` exist in `prototypes.entity`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/prototypes`
Expected: FAIL. The builders fail on a recipe with no research.

- [ ] **Step 3: Build the research, the damage type and the sticker**

Write what the Interfaces block names.

- [ ] **Step 4: Wire the data stage and the hazard payload**

`data.lua` passes the packs and extends the game with the sticker.
`start_hazard` in `shell/damage.lua` reads the payload of the plan's
hazard.

The new in-game test of the science packs can fail with Space Age.
Then Space Age changes the Atomic bomb research in a later stage than
the mod's `data.lua`. In that case set
the packs of
Nuclear payload in `data-final-fixes.lua`, from the research as it
stands there, and say so in the report. The patch copies the list. It
keeps the packs of the data stage when the research or its `unit` does
not exist. `opts.atomic_packs` and its unit tests stay.

- [ ] **Step 5: Add the placeholder names**

In `locale/en/locale.cfg`. The first three sections exist: add each
key to its section. Only `[damage-type-name]` is new.

```ini
[ao-payload]
atomic=atomic bomb

[technology-name]
ao-nuclear-payload=Nuclear payload

[technology-description]
ao-nuclear-payload=Load larvae with an atomic bomb. The monster glows and walks slowly. When it dies, the bomb goes off and leaves a fallout.

[damage-type-name]
ao-fallout=Fallout
```

The sticker is hidden. Give it a key only if `spec/locale_spec.lua`
asks for one.

- [ ] **Step 6: Run the tests to see them pass**

Run: `make check`
Expected: PASS for the gates and for the in-game tests in both modes.

- [ ] **Step 7: Commit**

```bash
make format
git add core/balance.lua core/names.lua core/payloads.lua \
  core/prototypes/ordnance.lua data.lua shell/damage.lua \
  locale/en/locale.cfg spec tests/ingame CHANGELOG.md
make stamp
git commit -m "feat: add the atomic larvae and the research Nuclear payload"
```

`CHANGELOG.md` gets one line under Unreleased / Added in this commit:
the atomic bomb payload and the research Nuclear payload. Task 3 adds
what the bomb does.

---

## Task 3: The blast, the queue and the atomic monster (shell)

**Files:**

- Modify: `shell/damage.lua`, `control.lua`,
  `tests/ingame/helpers.lua`
- Test: `tests/ingame/atomic_test.lua` (new),
  `tests/ingame/launcher_test.lua`

**Interfaces:**

- Consumes: `Payloads.own_queue`, `Payloads.glows`, the plan fields
  `projectile` and `hazard.payload`, `Balance.atomic` and the names.
- Produces, in `shell/damage.lua`:
   - `Damage.ensure_storage()` also creates
     `storage.atomic_detonations` (a table) and
     `storage.atomic_counter` (0). No code creates
     `storage.atomic_last_tick`: each reader takes 0 when it is nil.
   - `Damage.queue(surface, position, payloads, force)` puts a payload
     with `Payloads.own_queue` in `storage.atomic_detonations`, in the
     form of the other detonations. Every other payload goes where it
     goes now.
   - `Damage.run_atomic(tick)`. It does nothing when the queue is
     empty or when `tick - (storage.atomic_last_tick or 0)` is below
     `Balance.atomic.gap`. Else it takes one detonation out of the
     queue, sets `storage.atomic_last_tick = tick` and runs
     `Damage.detonate`. A drained queue starts again as a fresh table,
     as the other queue does.
   - `Damage.detonate(d)` runs the field `projectile`: it creates the
     projectile at the position of `d`, with that position as target,
     the speed of the plan and the force of `d`.
- Produces, in `control.lua`:
   - The handler of `on_tick` calls `Damage.run_atomic(event.tick)`
     after `Damage.run_detonations()`.
   - `load_monster` gives a monster whose payloads glow one light and
     one sticker. The light comes from `rendering.draw_light` with the
     monster as target and the numbers of `Balance.atomic.light`. The
     sticker is `Names.ATOMIC_STICKER` on the monster.
- Produces, in `tests/ingame/helpers.lua`:
  `Helpers.detonate(spot, payloads, read, opts)`. It also takes
  `atomic_detonations`, `atomic_counter` and `atomic_last_tick` out of
  `storage` for its run, and calls `Damage.run_atomic(game.tick)`
  after `Damage.run_detonations()`. So one call sets off one atomic
  detonation of the test and none of another test.

  `opts` can be nil. `opts.force` is the force name of the
  detonation, `ao-tamed` when it is nil. With
  `opts.no_hazards = true` the helper runs no hazard pass. The present
  callers pass no `opts` and change in nothing.
- The sticker of an atomic monster has the force of the monster.
  `load_monster` checks no prototype: the sticker is the mod's own.

- [ ] **Step 1: Write the failing in-game tests**

Create `tests/ingame/atomic_test.lua` and add it to the test list in
`control.lua`. The tests use the helpers of
`tests/ingame/helpers.lua`: `at`, `hurt`, `still`, `detonate`,
`add_hazard`, `without`, `spill`, `spoil` and `tamed_units`.

A test with "blast" in its set-up sets off the vanilla atomic blast.
Its effects run for about 280 ticks. Such a test reads its result
after `after_ticks(300, ...)` and keeps 300 tiles to the next spot.

It clears an arena of 48 tiles with `Helpers.arena`, because the blast
reaches 35 tiles. A native nest in reach would drop eggs and send
natives into other tests. It passes `no_hazards = true`, because the
fallout alone would hurt the two biters and hide a blast that spares
them. Give natives the command to stand still, as `Helpers.still`
does.

Details of the helpers that the tests need:

- `FeralShell.go_feral(entry, tick)` needs the tick.
- `Helpers.tamed_units` does not find a feral monster. Keep the unit
  in a local before it goes feral.
- `Helpers.stickers_of` counts only the slow sticker. Read
  `LuaEntity.stickers` for the atomic sticker.
- `Helpers.add_hazard` needs a position `{ x, y }` and a
  `storage.hazard_counter` that exists.
- A nest in a test gets `disabled_by_script = true`, as the nest near
  line 364 of `launcher_test.lua` has.
- The force of the research test needs a name of its own, such as
  `ao-nuclear-test`.

| Test | Set-up | Assertions |
| --- | --- | --- |
| an atomic death hurts everything near it (blast) | A native biter, a chest of the force `player`, a tamed biter and a rock within 5 tiles. `Helpers.detonate` with `{ "atomic" }` and `{ no_hazards = true }`. Read after 300 ticks | Each of the four lost health or is gone |
| a feral atomic death hurts the same targets (blast) | The same, with `{ force = "ao-feral", no_hazards = true }` and a feral biter in place of the tamed one | Each of the four lost health or is gone |
| an atomic death starts a fallout | Wrap `Damage.entity_exists` so that it returns false for `atomic-rocket` and `nuke-explosion`, and restore it at the end. Then no blast goes off. `Helpers.detonate` with `{ "atomic" }`. Read `storage.hazards` inside the private table of the helper | One hazard with the payload `fallout` and an end tick 10800 ticks after the detonation |
| an atomic death with no rocket deals the fallback hit (a guard for the picture) | The same wrap. A chest within 10 tiles and a chest at 14 tiles | The near chest lost health. The far chest lost none. The call raises no error |
| a fallout hurts creatures and plants only | `Helpers.add_hazard` for the payload `fallout`. A native biter, a tree, a chest and a nest within 10 tiles. One hazard pass on the private table | The biter and the tree lost health. The chest and the nest lost none |
| atomic blasts wait for the gap, and grenades do not wait | In a `Helpers.without` block for both queues and the last tick, wrap `Damage.detonate` to record the payload of each call. Queue five times `{ "atomic" }` and three times `{ "grenade" }`. Call `Damage.run_detonations()` and `Damage.run_atomic(t)` for `t = 1000`. Then call `Damage.run_atomic` for each tick up to `1000 + 4 * gap` | After the first tick: three grenades and one atomic. One more atomic at each `1000 + n * gap`, and none on a tick between. Five atomic in all |
| the atomic queue works in a save that lacks its fields | In a `Helpers.without` block for `atomic_detonations`, `atomic_counter` and `atomic_last_tick`, wrap `Damage.detonate` to record. `Damage.queue` with `{ "atomic" }`, then `Damage.run_atomic(game.tick)` | One recorded call. No error |
| an atomic monster glows, walks slowly and stays out of the live pass | Spill and spoil the item `ao-biter-larva-atomic`, as the spoil test of `loadout_test.lua` does | The monster has one sticker `ao-atomic-sticker`. One light of the mod has the monster as target. The monster is not in `storage.trails` |
| an atomic monster walks slower than the same unit (a guard) | Two `medium-biter` of the force `ao-tamed` at the same `x`, 6 tiles apart in `y`, in an arena of 48 tiles. The test puts the sticker `ao-atomic-sticker` on one. Each gets the command to go 30 tiles east, with `distraction = defines.distraction.none`. Read after 120 ticks. If water or a cliff blocks a path, lay plain ground tiles under both paths first | The unit with the sticker moved less than 0.8 times the distance of the other |
| a monster with an atomic bomb and acid glows and leaves a trail | Spill and spoil `ao-biter-larva-atomic-acid` | The monster has the sticker and is in `storage.trails` |
| an atomic monster keeps its sticker and its light when it goes feral | The monster of the spoil path. `FeralShell.go_feral` for its entry | The monster has the force `ao-feral`, the sticker, and a light with it as target |
| Nuclear payload unlocks the atomic larvae | A new force with `ao-ordnance-loading`, `ao-more-payloads` and `ao-expand-orifices-1` researched | `ao-load-biter-atomic` and `ao-load-biter-atomic-acid` are not enabled. After `ao-nuclear-payload` both are. Merge the force into `player` at the end, also when a read fails |

Read the lights of the mod with the rendering API. Look up
`LuaRendering.get_all_objects` and the fields of a render object with
`make api`.

The rows with "(a guard)" can pass before the code of this task: the
sticker and the fallback plan come from the commit of Task 2. The
fallout tests and the feral test can pass before it too. Note in the
report which tests passed first.

Add to `tests/ingame/launcher_test.lua`: "an atomic larva lands with
the landing blast of an explosive rocket". It uses the helper
`landing(y, projectile, rule)` of the file on the row `y = 1540`. The
projectile is `ao-larva-projectile-biter-atomic`. The rule is that of
the explosive payload: every target is hurt, the rock too.

The helper destroys the hatched monster, and a destroyed monster sets
off nothing. So no atomic death follows.

Each test that hatches an atomic monster removes its entry from
`storage.loaded` before it destroys the monster. So no atomic blast
goes off after the test.

- [ ] **Step 2: Run them to see them fail**

Run: `make ingame`
Expected: FAIL. The blast tests find no damage, the queue test finds
`Damage.run_atomic` missing, and the monster tests find no sticker.
Note which tests pass before the change.

- [ ] **Step 3: Write the shell code**

Write what the Interfaces block names. Three facts from the probe bind
the code:

- A script creates `atomic-rocket` with `surface.create_entity`, the
  position as its own target and the speed 1. Its blast then goes off
  at once.
- A light from `rendering.draw_light` with an entity as target ends
  with that entity. So no code removes it.
- A sticker with the duration 4294967295 loads and slows a unit.

The comment above `Damage.run_detonations` says what the queue holds.
Add the atomic queue to it, and say why it is a queue of its own. An
atomic detonation that waits must not hold the other death effects.

- [ ] **Step 4: Run all tests in both modes**

Run: `make check`
Expected: PASS for `fast`, `gates` and `ingame` in both modes.

- [ ] **Step 5: Commit**

```bash
make format
git add shell/damage.lua control.lua tests/ingame CHANGELOG.md
make stamp
git commit -m "feat: set off the atomic blast and its fallout"
```

`CHANGELOG.md` gets its lines under Unreleased / Added in this commit.
An atomic monster glows and walks slowly. Its death sets off the
vanilla atomic blast, and a fallout then hurts living things for three
minutes. Several atomic deaths go off one after the other.

---

## Task 4: The docs

**Files:**

- Modify: `CHANGELOG.md`, `wiki/Loading-and-payloads.md`,
  `wiki/First-steps.md`, `wiki/Home.md`, `wiki/Wards.md`,
  `wiki/Compatibility.md`, `docs/design.md`, `docs/architecture.md`

- [ ] **Step 1: Update the texts**

Read each fact from the code, not from this plan.

- `CHANGELOG.md`, under Unreleased / Added: check the lines of Tasks
  2 and 3 against the code. Each fact stands once.
- `wiki/Loading-and-payloads.md`: a row for the atomic bomb in the
  form of the rows that exist. State that the blast hurts everything,
  the player's base too, and changes the ground. State what the
  fallout hurts and what it spares, its radius and its time. State
  that an atomic bomb goes only in the first slot. Update the counts
  of loaded larvae: 39 for each species with Space Age and 30 without.
- `wiki/First-steps.md`: the table of researches names Nuclear
  payload, with what it needs.
- `wiki/Home.md`: the list of payloads (near line 25) names the
  atomic bomb.
- `wiki/Wards.md`: if it lists the payloads that a ward holds, it
  names the atomic bomb.
- `wiki/Compatibility.md`: one line. If another mod turns friendly
  fire off for the force of the monsters, an atomic blast spares the
  monsters of that force.
- `docs/design.md`: the technical notes on the atomic blast. It uses
  the vanilla rocket, with a fallback when another mod removed it. The
  fallout has its own damage type. Atomic detonations have their own
  queue.
- `docs/architecture.md`: where it names the fields of a death plan,
  the queues or the fields of `storage`, name the new ones.

Run `/ste80-humanizer` in British English on the changed text.

- [ ] **Step 2: Run the text gates**

Run: `make text`
Expected: PASS.

- [ ] **Step 3: Commit**

```bash
git add CHANGELOG.md wiki docs/design.md docs/architecture.md
make stamp
git commit -m "docs: describe the atomic payload"
```

The controller pushes the branch and opens the PR, with the title
`feat: add the atomic payload`. The PR description lists the decisions
of "Decisions the plan makes" and the measured gap.

## Spec coverage

| Spec item of PR 4 | Task |
| --- | --- |
| The atomic payload in the payload table, as a blast payload | 1, 2 |
| The atomic death uses the vanilla rocket, with a fallback | 1, 3 |
| The fallout: its classes, its own damage type, 3 minutes in 12 tiles | 1, 2, 3 |
| Atomic detonations have their own queue, with `atomic.gap` | 0, 3 |
| The atomic monster glows and walks slowly, and has no live effect | 1, 2, 3 |
| The landing blast of an atomic larva uses the rules of `explosive` | 1, 3 |
| Nuclear payload, and each recipe in exactly one of four researches | 1, 2 |
| 39 loaded larvae for each species, 30 without Space Age | 2 |
| A save from an earlier release loads | 3 |
| The wiki, the changelog and the technical notes of `docs/design.md` | 4 |

After this PR the loading slice of version 2 is complete. The play
test of the slice and the maintainer's final names come before the
release PR.
