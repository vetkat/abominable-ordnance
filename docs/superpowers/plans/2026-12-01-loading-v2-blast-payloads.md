# Blast payloads for version 2 (PR 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps
> use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A larva can carry a grenade or a cluster grenade. The new
technology More payloads gives their loading recipes. A probe also
settles the engine facts that the later PRs of the slice need.

**Architecture:** `core/payloads.lua` gets the two payloads, a table
`EFFECTS` for the rule `cluster_blast`, and a death plan field
`scatter`. `shell/damage.lua` runs `scatter`: it adds seven detonations
to the queue. `core/prototypes/ordnance.lua` builds a larva only for a
payload whose item exists, splits the loading recipes over two
technologies and adds a grenade look-alike. `core/prototypes/stasis.lua`
gets the list of loaded larvae from its caller.

**Tech Stack:** Factorio 2.1 Lua, busted for the core, factorio-test for
the in-game tests, `make check` for all gates.

**Spec:** `docs/superpowers/specs/2026-11-30-loading-v2-design.md`
(approved 2026-12-01). The maintainer decided each of its ten calls as
the spec proposed. This plan covers the probe and the first of the four
PRs in "Delivery". Each later PR gets a plan of its own, after the
probe.

## Global Constraints

- The target is Factorio 2.1, with and without Space Age.
- Every number lives in `core/balance.lua`. The new ones: `grenade` 60
  damage in 6.5 tiles, `cluster` ring 4 tiles, `cluster_blast` 35 damage
  in 6.5 tiles, More payloads 500 × 30 s.
- Grenade, cluster and `cluster_blast` hurt every class, with the damage
  type `explosion`.
- `Payloads.ALL` holds only payloads that a larva can carry. Its order
  in this PR is explosive, grenade, cluster, acid, poison.
- The version 1 names do not change: items, recipes, effect IDs and
  projectiles. The form of `storage.loaded` does not change.
- The class `organic` stays in this PR. PR 2 replaces it.
- A core module never names `game`, `storage`, `script`, `defines`,
  `prototypes`, `rendering`, `helpers`, `remote`, `commands`, `rcon`,
  `settings`, `mods` or `data`. `spec/architecture_spec.lua` enforces
  this.
- No file in `core/`, `shell/` or `control.lua` uses `math.random`.
- The names of the new larvae, recipes and the technology are plain
  placeholders in `locale/en/locale.cfg`. The maintainer writes the
  final text. Do not write a description for More payloads beyond one
  plain sentence.
- A change to mod code gets a line under Unreleased in `CHANGELOG.md`.
  `mod-description-long.md` does not change before the release PR.
- Commits: `make format`, `git add <files>` (never `-A`), `make stamp`,
  `git commit`, each as a Bash call of its own. `/ste80-humanizer`
  (British English) and `/simplify` run before `git add`.
- Look up each Factorio API name with `make api NAME=<name>` before you
  use it.
- In-game tests destroy what they create before they assert, and give
  every poll an upper bound. The new file `tests/ingame/blast_test.lua`
  uses the row `y = 7000`, from `x = 4000` on. The probe uses the row
  `y = 9000`.

In every step, `BUSTED` stands for
`lua5.2 /usr/lib/luarocks/rocks-5.2/busted/2.3.0-1/bin/busted --lua=lua5.2`.

## Pull request

| PR | Branch | Tasks |
| --- | --- | --- |
| 1. Blast payloads | `feat/blast-payloads` | 1 to 4 |

Task 0 makes no PR. Its results go into this file, in the table of Task
0, with a commit on the plan's branch.

`/simplify` and code review get 4 reviewers, by the table in
`CLAUDE.md`. The PR changes `shell/`, the data stage and a shared core
module.

## Review Focus

These cases follow from the spec, and a player or another mod can cause
each one. Each has a test in the task that owns the code.

1. Another mod removes the item `grenade` or `cluster-grenade`. The mod
   must load, with no larva, recipe or ward item for that payload (Task
   2, step 1).
2. Another mod removes the technology `military-4` or `flamethrower`.
   More payloads must load without that prerequisite (Task 2, step 1).
3. Another mod removes `grenade-explosion`. A grenade death must still
   deal its damage, with no picture (Task 1, step 1 and Task 3, step 1).
4. A cluster monster dies, and its force goes away before the seven
   blasts run. The blasts must do nothing and leave the queue (Task 3,
   step 1).
5. A 1.0 save gets this version. Its loaded monsters keep their
   payloads, and a force that has Ordnance loading keeps exactly its
   six loading recipes (Task 3, step 1).

---

## Task 0: The probe

The spec asks for a throwaway probe before the build. This PR needs none
of its facts. PR 2 to PR 4 need them, so their plans wait for this
table.

**Files:**

- Create (in the throwaway copy only): `tests/ingame/probe_test.lua`
- Modify (in the throwaway copy only): `data.lua`, `control.lua`
- Modify: this file, the table below

**Method:** As Task 0 of
`docs/superpowers/plans/2026-11-15-payload-damage.md`, steps 1 to 5.
Copy the repository to your temporary folder with `rsync`. Add the
probe prototypes to the copy's `data.lua`, and the probe test to the
copy's test list. Run `tools/ingame.sh` in the copy for both modes.

Each
check writes one line `probe <n> <label>: PASS` or `FAIL` to the log,
with the numbers it read. Delete the copy at the end.

The probe ran on 2026-12-01, on Factorio 2.1.25 headless with the CPU
`AMD Ryzen 9 5900X`. The table has its results. The facts 2 and 3 failed. Both
matter only for the atomic payload of PR 4.

What the probe showed beside the facts, for the plans of PR 2 to PR 4:

- A test of the tree fire needs at least 12 pairs of trees and 900
  ticks, and must accept that not every pair burns.
- `LuaEntity.damage` raises an error on an entity without health.
- A search with no `type` filter returns sticker entities, and a new
  sticker makes the old one invalid. Filter a search by type.
- `create_entity` with a sticker raises an error when its target is a
  tree. It does not return nil.
- factorio-test stops a test after 3600 ticks. A longer test needs
  `async` with a higher limit.
- The effects of ten atomic blasts last 278 ticks. The probe measured
  the mean, not the highest cost of one tick.

The maintainer named the technology of this PR `MOAR PAYLOADS` on
2026-12-01. The prototype keeps the name `ao-more-payloads`.

- [ ] **Step 1: Write the probe test and its prototypes**

One check for each row. The prototypes that a check needs are in the
row.

| # | The check | Result |
| --- | --- | --- |
| 1 | Create `fire-flame-on-tree` on a tree by script, for the force `ao-tamed`. After 600 ticks a second tree 3 tiles away burns or is dead | PASS. The spread is random: of 12 pairs, about half spread by tick 600 and 8 to 11 by tick 900 |
| 2 | Create the projectile `atomic-rocket` by script at a position, with that position as target and speed 1, once for `ao-tamed` and once for `ao-feral`. A native biter, a player chest, a tamed biter and a rock within 5 tiles lose health or die. Run it again with friendly fire off for the force | FAIL with friendly fire off: the force's own monsters take no damage. With friendly fire on, all five targets die for both forces. The mod never turns friendly fire off. The plan of PR 4 decides between the fallback and a note in Risks |
| 3 | Ten `atomic-rocket` blasts on ten ticks in a row. A `helpers.create_profiler` around the ticks until the last blast's effects end gives the mean update time. The fact holds at 5 ms or less | FAIL. The mean is 5.6 to 6.0 ms in the base game and 6.3 to 6.6 ms with Space Age, over 278 ticks. Fallback: a larger `atomic.gap` |
| 4 | A sticker `ao-probe-slow` (a copy of `slowdown-sticker` with `vehicle_speed_modifier = 0.25` and `vehicle_friction_modifier` as `acid-sticker-big` has it) on a `car`, a `tank`, a `spidertron` and, with Space Age, a `small-strafer-pentapod`. Each moves a shorter distance in 120 ticks than one without it | PASS. In 120 ticks: car 13.2 tiles against 26.9, tank 6.1 against 12.5, `spidertron` 4.6 against 24.8, pentapod 3.5 against 27.3. `acid-sticker-big` has no `vehicle_friction_modifier`, so the probe sticker had none |
| 5 | A second `ao-probe-slow` on a unit that has one. The unit then has one sticker in `LuaEntity.stickers`, and it ends later than the first would | PASS. The new sticker replaces the old entity. The unit keeps one sticker with the full duration |
| 6 | A sticker `ao-probe-long` with `duration_in_ticks = 4294967295`, no picture and `target_movement_modifier = 0.6` loads. A biter with it moves a shorter distance in 120 ticks, and shows no sprite | PASS. The biter moves 10.7 tiles against 25.9. The prototype has no picture. A headless server cannot show that none appears |
| 7 | `rendering.draw_light` with a biter as target. The object is valid while the biter moves, and not valid one tick after the biter dies | PASS. The light is not valid at once after `die()` and after `destroy()` |
| 8 | A beam `ao-probe-beam` (a copy of `chain-tesla-gun-beam-start` with no `action`, Space Age only) between two biters by script. Neither loses health | PASS with Space Age. A control copy that keeps its action kills a biter |
| 9 | An `ammo` item with the subgroup `ao-probe-rows` in a new item group loads into the larva launcher by `LuaEntity.insert` and by an inserter | PASS, by hand and by inserter |
| 10 | 300 tamed biters, half at a nest and half in a forest. Each visit does two `find_entities_filtered` searches of 3 and 4 tiles with a limit of 8, one `damage` call for each of 3 targets and one sticker for each of 8. With 5 visits in a tick, the profiler gives the mean cost of a tick. The fact holds at 1 ms or less | PASS. 0.12 to 0.30 ms in the base game, 0.15 to 0.32 ms with Space Age |
| 11 | A `fire` copy with no damage and no pollution (`puddle()` on `fire-flame`, with `emissions_per_second` cleared). 300 of them for 600 ticks add no measurable mean update time | PASS. 0.267 ms against 0.262 to 0.277 ms without the fires |
| 12 | An item with `factoriopedia_alternative` set to another item loads. `prototypes.item[name].factoriopedia_alternative` returns that item | PASS. The field returns the other item. A headless server cannot show that the item has no page of its own |

- [ ] **Step 2: Run it in both modes**

Run in the copy: `tools/ingame.sh`
Expected: the log holds one `probe` line for each check and mode.

- [ ] **Step 3: Record the results**

Write `PASS` or `FAIL` and the numbers in the Result column. For each
`FAIL`, name the fallback from the table in "Facts found during design"
of the spec. Checks 3, 10 and 11 give numbers from a headless server on
this machine. Write the machine's CPU beside them.

- [ ] **Step 4: Commit the table**

```bash
git add docs/superpowers/plans/2026-12-01-loading-v2-blast-payloads.md
make stamp
git commit -m "docs: record the probe results for loading in version 2"
```

---

## Task 1: The rules of grenade and cluster (core)

**Files:**

- Modify: `core/balance.lua`, `core/names.lua`, `core/payloads.lua`
- Test: `spec/core/payloads_spec.lua`

**Interfaces:**

- Produces, in `core/balance.lua`:
  `Balance.payload_damage.grenade = { damage = 60, radius = 6.5 }`,
  `Balance.payload_damage.cluster = { ring = 4 }`,
  `Balance.payload_damage.cluster_blast = { damage = 35, radius = 6.5 }`,
  `Balance.more_payloads_research = { count = 500, time = 30 }`.
- Produces, in `core/names.lua`: `MORE_TECH = "ao-more-payloads"`,
  `GRENADE_BLAST = "ao-grenade-blast"`.
- Produces, in `core/payloads.lua`:
   - Each entry of `Payloads.ALL` has `tech`: `Names.ORDNANCE_TECH` for
     explosive, acid and poison, `Names.MORE_TECH` for grenade and
     cluster. Acid has `late_item = true`.
   - `grenade`: item `grenade`, icon
     `__base__/graphics/icons/grenade.png`, all three classes,
     `explosion`, `death = { entity = Names.GRENADE_BLAST, hit = true }`.
   - `cluster`: item `cluster-grenade`, icon
     `__base__/graphics/icons/cluster-grenade.png`, all three classes,
     `explosion`, `death = { scatter = "cluster_blast" }`.
   - `Payloads.EFFECTS`: a list with one entry, `cluster_blast`, with the
     fields `name`, `targets`, `damage_type` and
     `death = { entity = Names.GRENADE_BLAST, hit = true }`.
   - `Payloads.hits`, `damage_type`, `numbers`, `sticker` and `on_death`
     find a name in `ALL` and in `EFFECTS`.
   - A plan of `Payloads.on_death` can have
     `scatter = { payload = string, positions = { { x = n, y = n }, ... } }`.
   - `Payloads.left_out(item_exists) -> { [payload name] = true }`.
     `item_exists(name)` returns a boolean.
   - `Payloads.present(left_out) -> list of payload entries`, in the
     order of `ALL`.

- [ ] **Step 1: Write the failing tests**

Add to `spec/core/payloads_spec.lua`, with
`local Names = require("core.names")` at its top. Change the test "lists
explosive, acid and poison, with their items" to the new order and
items. The tests at lines 18 and 33 of the file take acid as
`Payloads.ALL[2]`. Make them find acid by its name.

```lua
describe("the blast payloads", function()
  local exists = function()
    return true
  end

  it("list five payloads in the order of the spec", function()
    local names = {}
    for _, p in ipairs(Payloads.ALL) do
      names[#names + 1] = p.name
    end
    assert.are.same({ "explosive", "grenade", "cluster", "acid", "poison" }, names)
  end)

  it("let grenade, cluster and cluster_blast hurt every class", function()
    for _, name in ipairs({ "grenade", "cluster", "cluster_blast" }) do
      for _, class in ipairs(Payloads.CLASSES) do
        assert.is_true(Payloads.hits(name, class))
      end
      assert.are.equal("explosion", Payloads.damage_type(name))
    end
  end)

  it("keep cluster_blast out of the payloads a larva carries", function()
    for _, p in ipairs(Payloads.ALL) do
      assert.are_not.equal("cluster_blast", p.name)
    end
    assert.is_nil(Payloads.decode("ao-hatch-biter-cluster_blast"))
  end)

  it("give the numbers of the spec", function()
    assert.are.same({ damage = 60, radius = 6.5 }, Payloads.numbers("grenade"))
    assert.are.same({ ring = 4 }, Payloads.numbers("cluster"))
    assert.are.same({ damage = 35, radius = 6.5 }, Payloads.numbers("cluster_blast"))
  end)

  it("show the grenade look-alike and deal one hit for a grenade", function()
    local plan = Payloads.on_death({ "grenade" }, { x = 10, y = 20 }, exists)[1]
    assert.are.same({ { name = Names.GRENADE_BLAST, position = { x = 10, y = 20 } } }, plan.entities)
    assert.are.same({ damage = 60, radius = 6.5 }, plan.hit)
    assert.is_nil(plan.scatter)
  end)

  it("scatter seven cluster_blast detonations for a cluster", function()
    local plan = Payloads.on_death({ "cluster" }, { x = 10, y = 20 }, exists)[1]
    assert.are.same({}, plan.entities)
    assert.is_nil(plan.hit)
    assert.are.equal("cluster_blast", plan.scatter.payload)
    local h = 4 * 0.8660254
    assert.are.same({
      { x = 10, y = 20 },
      { x = 14, y = 20 },
      { x = 12, y = 20 + h },
      { x = 8, y = 20 + h },
      { x = 6, y = 20 },
      { x = 8, y = 20 - h },
      { x = 12, y = 20 - h },
    }, plan.scatter.positions)
  end)

  it("give a cluster_blast one hit and no scatter", function()
    local plan = Payloads.on_death({ "cluster_blast" }, { x = 0, y = 0 }, exists)[1]
    assert.are.same({ damage = 35, radius = 6.5 }, plan.hit)
    assert.is_nil(plan.scatter)
  end)

  it("keep the grenade hit when the look-alike is missing", function()
    local none = function()
      return false
    end
    local plan = Payloads.on_death({ "grenade" }, { x = 0, y = 0 }, none)[1]
    assert.are.same({}, plan.entities)
    assert.are.same({ damage = 60, radius = 6.5 }, plan.hit)
  end)

  it("give grenade and cluster no live effect and no sticker", function()
    assert.is_nil(Payloads.live({ "grenade", "cluster" }))
    assert.is_nil(Payloads.sticker("grenade"))
    assert.is_nil(Payloads.sticker("cluster_blast"))
  end)

  it("name the technology of each payload", function()
    local tech = {}
    for _, p in ipairs(Payloads.ALL) do
      tech[p.name] = p.tech
    end
    assert.are.same({
      explosive = Names.ORDNANCE_TECH,
      acid = Names.ORDNANCE_TECH,
      poison = Names.ORDNANCE_TECH,
      grenade = Names.MORE_TECH,
      cluster = Names.MORE_TECH,
    }, tech)
  end)
end)

describe("the payloads to leave out", function()
  it("leave out a payload whose item does not exist", function()
    local left = Payloads.left_out(function(name)
      return name ~= "grenade"
    end)
    assert.are.same({ grenade = true }, left)
  end)

  it("never leave out the acid barrel", function()
    local left = Payloads.left_out(function()
      return false
    end)
    assert.is_nil(left.acid)
    assert.is_true(left.explosive)
  end)

  it("list the payloads that are present, in order", function()
    local names = {}
    for _, p in ipairs(Payloads.present({ grenade = true })) do
      names[#names + 1] = p.name
    end
    assert.are.same({ "explosive", "cluster", "acid", "poison" }, names)
  end)
end)
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: FAIL. The first failure names `grenade` or `GRENADE_BLAST`.

- [ ] **Step 3: Add the numbers, the names and the rules**

Write the code that the Interfaces block names. The ring positions come
from a constant list of unit offsets, with the literal `0.8660254` for
half the square root of 3. Use no `math.cos` and no `math.sin`: every
client must compute the same positions.

```lua
local H = 0.8660254
local RING = { { 1, 0 }, { 0.5, H }, { -0.5, H }, { -1, 0 }, { -0.5, -H }, { 0.5, -H } }
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `BUSTED spec/core/payloads_spec.lua`
Expected: PASS, 0 failures.

- [ ] **Step 5: Do not commit yet**

The whole suite now fails, and the git hook runs the whole suite. The
builders already loop over `Payloads.ALL`, so they build the new larvae.
The tests that count version 1 content fail, and `spec/locale_spec.lua`
lacks the keys of the new prototypes. Task 2 repairs both. Its commit
holds the files of this task too.

---

## Task 2: The larvae, the technology and the look-alike (data stage)

**Files:**

- Modify: `core/prototypes/ordnance.lua`, `core/prototypes/stasis.lua`,
  `data.lua`, `data-final-fixes.lua`, `locale/en/locale.cfg`,
  `spec/support/stubs.lua`
- Test: `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`,
  `spec/core/prototypes/cryo_spec.lua`, `spec/locale_spec.lua`,
  `spec/graphics_files_spec.lua`

**Interfaces:**

- Consumes: `Payloads.present`, `Payloads.left_out`, each payload's
  `tech`, `Names.MORE_TECH`, `Names.GRENADE_BLAST`,
  `Balance.more_payloads_research`.
- Produces:
   - `Ordnance.prototypes(opts)` reads two new fields. `opts.left_out` is
     the set from `Payloads.left_out`, and a missing field means no
     payload is left out. `opts.technologies` is a set of the names of
     the vanilla technologies that exist. It returns three values: the
     prototypes, the names of the recipes of Monster husbandry, and the
     names of the loaded larvae that it built, in build order.
   - `Ordnance.VANILLA_TECHS = { "military-4", "flamethrower" }`: the
     names that `data.lua` looks up.
   - `Ordnance.lookalikes(opts)` also returns `ao-grenade-blast`, a copy
     of `opts.explosion` that keeps the vanilla sound. With no
     `opts.explosion` it returns no such prototype.
   - `Stasis.lifecycle_names(loaded)` and
     `Stasis.prototypes(sources, kinds, loaded)` take the list of loaded
     larva names. `Stasis.lifecycle_names` no longer reads
     `Payloads.ALL`. Both raise an error for a nil list, as
     `Stasis.prototypes` does for a missing `kinds`.
   - Ordnance loading keeps its prerequisite `explosive-rocketry` with
     no check, as in version 1. Only the new technology drops a missing
     prerequisite.

- [ ] **Step 1: Write the failing tests**

In `spec/support/stubs.lua`, `Stubs.ordnance_opts()` gets
`technologies = { ["military-4"] = true, flamethrower = true }`.

Add to `spec/core/prototypes/ordnance_spec.lua`. `Stubs.by_name` gives
each prototype the key `type/name`, for example
`ammo/ao-biter-larva-grenade`.

```lua
describe("the blast payload prototypes", function()
  local function build(change)
    local opts = Stubs.ordnance_opts()
    for key, value in pairs(change or {}) do
      opts[key] = value
    end
    local protos, _, loaded = Ordnance.prototypes(opts)
    return Stubs.by_name(protos), loaded
  end

  it("build a larva, a projectile and a recipe for each new payload", function()
    local by_name, loaded = build()
    for _, species in ipairs({ "biter", "spitter" }) do
      for _, payload in ipairs({ "grenade", "cluster" }) do
        assert.is_table(by_name["ammo/ao-" .. species .. "-larva-" .. payload])
        assert.is_table(by_name["artillery-projectile/ao-larva-projectile-" .. species .. "-" .. payload])
        assert.is_table(by_name["recipe/ao-load-" .. species .. "-" .. payload])
      end
    end
    assert.are.equal(10, #loaded)
    assert.are.equal("ao-biter-larva-explosive", loaded[1])
  end)

  it("load a grenade larva from a larva, a grenade and a casing", function()
    local recipe = build()["recipe/ao-load-biter-grenade"]
    assert.are.same({
      { type = "item", name = "ao-biter-larva", amount = 1 },
      { type = "item", name = "grenade", amount = 1 },
      { type = "item", name = Names.CASING, amount = 1 },
    }, recipe.ingredients)
    assert.are.equal(5, recipe.energy_required)
  end)

  it("hide every loading recipe from the player's crafting screen", function()
    local by_name, loaded = build()
    for _, name in ipairs(loaded) do
      local recipe = by_name["recipe/" .. (name:gsub("%-larva%-", "-"):gsub("^ao%-", "ao-load-"))]
      assert.is_true(recipe.hide_from_player_crafting)
    end
    assert.is_nil(by_name["recipe/" .. Names.CASING].hide_from_player_crafting)
  end)

  local function unlocks(tech)
    local out = {}
    for _, effect in ipairs(tech.effects) do
      out[#out + 1] = effect.recipe
    end
    table.sort(out)
    return out
  end

  it("give More payloads the four new loading recipes", function()
    local tech = build()["technology/" .. Names.MORE_TECH]
    assert.are.same({
      "ao-load-biter-cluster",
      "ao-load-biter-grenade",
      "ao-load-spitter-cluster",
      "ao-load-spitter-grenade",
    }, unlocks(tech))
    assert.are.same({ Names.ORDNANCE_TECH, "military-4", "flamethrower" }, tech.prerequisites)
    assert.are.equal(500, tech.unit.count)
    assert.are.equal(30, tech.unit.time)
    local packs = {}
    for _, pack in ipairs(tech.unit.ingredients) do
      packs[#packs + 1] = pack[1]
    end
    assert.are.same({
      "automation-science-pack",
      "logistic-science-pack",
      "military-science-pack",
      "chemical-science-pack",
      "utility-science-pack",
    }, packs)
  end)

  it("keep the version 1 recipes of Ordnance loading", function()
    local names = unlocks(build()["technology/" .. Names.ORDNANCE_TECH])
    assert.are.equal(8, #names)
    for _, name in ipairs(names) do
      assert.is_nil(name:find("grenade"))
      assert.is_nil(name:find("cluster"))
    end
  end)

  it("drop a prerequisite that does not exist", function()
    local tech = build({ technologies = { flamethrower = true } })["technology/" .. Names.MORE_TECH]
    assert.are.same({ Names.ORDNANCE_TECH, "flamethrower" }, tech.prerequisites)
  end)

  it("build nothing for a payload that is left out", function()
    local by_name, loaded = build({ left_out = { grenade = true } })
    assert.is_nil(by_name["ammo/ao-biter-larva-grenade"])
    assert.is_nil(by_name["recipe/ao-load-biter-grenade"])
    assert.is_nil(by_name["artillery-projectile/ao-larva-projectile-biter-grenade"])
    assert.is_table(by_name["ammo/ao-biter-larva-cluster"])
    assert.are.equal(8, #loaded)
    assert.are.equal(2, #unlocks(by_name["technology/" .. Names.MORE_TECH]))
  end)

  it("leave out More payloads when it has no recipe", function()
    local by_name = build({ left_out = { grenade = true, cluster = true } })
    assert.is_nil(by_name["technology/" .. Names.MORE_TECH])
    assert.is_table(by_name["technology/" .. Names.ORDNANCE_TECH])
  end)

  it("copy the grenade explosion with its sound and no effect", function()
    local opts = Stubs.lookalike_opts()
    opts.explosion.created_effect = { type = "direct" }
    local blast = Stubs.by_name(Ordnance.lookalikes(opts))["explosion/" .. Names.GRENADE_BLAST]
    assert.are.equal("explosion", blast.type)
    assert.is_true(blast.hidden)
    assert.is_nil(blast.created_effect)
    assert.are.same({ filename = "boom.ogg" }, blast.sound)
  end)

  it("make no grenade look-alike without the vanilla explosion", function()
    local opts = Stubs.lookalike_opts()
    opts.explosion = nil
    local by_name = Stubs.by_name(Ordnance.lookalikes(opts))
    assert.is_nil(by_name["explosion/" .. Names.GRENADE_BLAST])
    assert.is_table(by_name["explosion/" .. Names.LANDING])
  end)
end)
```

The count 8 for Ordnance loading is the casing, the six loading recipes
and the chamber. Confirm it against the test that exists in the file,
and use that test's number if it differs.

Add to `spec/core/prototypes/stasis_spec.lua`:

```lua
describe("the loaded larvae that Stasis gets", function()
  it("wards exactly the eggs, the larvae and the list it gets", function()
    local names = Stasis.lifecycle_names({ "ao-biter-larva-grenade" })
    assert.are.same({
      "ao-biter-egg",
      "ao-biter-larva",
      "ao-spitter-egg",
      "ao-spitter-larva",
      "ao-biter-larva-grenade",
    }, names)
  end)

  it("makes no ward item for a payload that is left out", function()
    local opts = Stubs.ordnance_opts()
    opts.left_out = { grenade = true }
    local ordnance, _, loaded = Ordnance.prototypes(opts)
    local sources = Lifecycle.prototypes(Stubs.lifecycle_opts())
    for _, p in ipairs(ordnance) do
      sources[#sources + 1] = p
    end
    local by_name = Stubs.by_name(Stasis.prototypes(sources, Stasis.kinds({}), loaded))
    assert.is_nil(by_name["item/ao-warded-biter-larva-grenade"])
    assert.is_table(by_name["item/ao-warded-biter-larva-cluster"])
    assert.is_nil(by_name["recipe/ao-ward-biter-larva-cluster"].hide_from_player_crafting)
  end)
end)
```

Use the spec file's own way to build `sources` and `kinds` if it has
one.

Every caller of `Stasis.lifecycle_names` and `Stasis.prototypes` in
`spec/` passes the third return value of `Ordnance.prototypes`:
`stasis_spec.lua`, `cryo_spec.lua`, `spec/locale_spec.lua` (line 71) and
`spec/graphics_files_spec.lua` (line 44).

These assertions count version 1 content. Change each number:

| File and line | Now | Becomes |
| --- | --- | --- |
| `spec/core/prototypes/ordnance_spec.lua:183` | 6 | 10 |
| `spec/core/prototypes/stasis_spec.lua:70` and `:95` | 10 | 14 |
| `spec/core/prototypes/stasis_spec.lua:262` | 21 | 29 |
| `spec/core/prototypes/stasis_spec.lua:305` | 34 | 46 |
| `spec/core/prototypes/cryo_spec.lua:153` | 67 | 91 |
| `spec/core/prototypes/cryo_spec.lua:285` and `:295` | 21 | 29 |

The test at `ordnance_spec.lua:509` lists the look-alikes in name
order. Add `ao-grenade-blast` between `ao-acid-puddle` and
`ao-larva-landing`, and build it at that place in `Ordnance.lookalikes`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core/prototypes`
Expected: FAIL. The new tests fail on a missing prototype or a nil
third return value.

- [ ] **Step 3: Build the larvae and split the recipes**

In `core/prototypes/ordnance.lua`:

- `loading(opts)` loops over `Payloads.present(opts.left_out or {})`.
  It sets `hide_from_player_crafting = true` on each loading recipe.
- It collects the loading recipes by `payload.tech`. Ordnance loading
  keeps the casing and the chamber. A function `more_payloads(recipes,
  technologies)` builds `ao-more-payloads` with the icon of Ordnance
  loading, and returns nil for an empty recipe list. Its prerequisites
  are `Names.ORDNANCE_TECH`, then each name of `Ordnance.VANILLA_TECHS`
  that `technologies` holds.
- `landing(explosion)` becomes a function that takes the name and the
  sound. With a nil sound it keeps the sound of the copy. The grenade
  look-alike is nil when `opts.explosion` is nil.

- [ ] **Step 4: Give Stasis the list**

In `core/prototypes/stasis.lua`, `lifecycle_names(loaded)` returns the
eggs and larvae, then `loaded`. `kind_prototypes` and
`Stasis.prototypes` pass the list through. Remove the `require` of
`core.payloads` if nothing else in the file uses it.

- [ ] **Step 5: Wire the data stage**

In `data.lua`:

- Build `left_out` with `Payloads.left_out`. Its `item_exists` reads
  every item type: loop over `defines.prototypes.item` and look up
  `data.raw[kind][name]`, as `entity_exists` in `data-final-fixes.lua`
  does for entities.
- Build `technologies` from `Ordnance.VANILLA_TECHS` and
  `data.raw.technology`.
- Pass both to `Ordnance.prototypes`, and pass its third return value
  to `Stasis.prototypes`.

`data-final-fixes.lua` needs no change: `opts.explosion` is already the
vanilla `grenade-explosion`.

- [ ] **Step 6: Add the placeholder names**

In `locale/en/locale.cfg`, add a key for each new prototype, in the
form of the version 1 keys beside it. The payload labels are "grenade"
and "cluster grenade". For example:

```ini
ao-biter-larva-grenade=Biter larva rocket (grenade)
ao-load-biter-cluster=Load a biter larva rocket (cluster grenade)
ao-larva-projectile-biter-grenade=Larva rocket
ao-warded-biter-larva-grenade=Warded biter larva rocket (grenade)
ao-cryo-unward-biter-larva-grenade=Unpack a cryo-warded biter larva rocket (grenade)
```

Under `[technology-name]`: `ao-more-payloads=More payloads`. Under
`[technology-description]`:
`ao-more-payloads=Load larvae with grenades and cluster grenades.`

- [ ] **Step 7: Run the tests to see them pass**

Run: `BUSTED`
Expected: PASS, 0 failures. `spec/locale_spec.lua` names each key that
is still missing.

- [ ] **Step 8: Commit**

```bash
make format
git add core/balance.lua core/names.lua core/payloads.lua \
  core/prototypes/ordnance.lua core/prototypes/stasis.lua data.lua \
  locale/en/locale.cfg spec/support/stubs.lua spec/core \
  spec/locale_spec.lua spec/graphics_files_spec.lua
make stamp
git commit -m "feat: add the grenade and cluster larvae and More payloads"
```

---

## Task 3: The cluster scatter and the in-game tests (shell)

**Files:**

- Modify: `shell/damage.lua`, `control.lua` (the test list),
  `tests/ingame/helpers.lua`, `tests/ingame/content_test.lua`,
  `tests/ingame/ordnance_test.lua`, `tests/ingame/launcher_test.lua`,
  `tests/ingame/stasis_test.lua`, `tests/ingame/cryo_test.lua`
- Create: `tests/ingame/blast_test.lua`

**Interfaces:**

- Consumes: the plan field `scatter` of `Payloads.on_death`.
- Produces: `Damage.detonate(d)` adds one detonation to the queue for
  each position of `plan.scatter`, with the payload `scatter.payload`
  and the force of `d`. It calls `Damage.queue`, so a scatter never
  runs a detonation inside a detonation.
- Produces: `Helpers.loaded_names()` in `tests/ingame/helpers.lua`. It
  returns `Payloads.loaded_name` for each species and each entry of
  `Payloads.ALL` whose loaded larva is in `prototypes.item`.

- [ ] **Step 1: Write the failing in-game tests**

Repair the tests that exist:

- `tests/ingame/stasis_test.lua` (line 246) and
  `tests/ingame/cryo_test.lua` (lines 11 and 200) call
  `Stasis.lifecycle_names()`. Pass `Helpers.loaded_names()`.
- `tests/ingame/ordnance_test.lua`, "every payload effect entity
  exists": skip the entity check for a payload with no `death.entity`,
  and check `death.entity` of each entry of `Payloads.EFFECTS`.
- `tests/ingame/launcher_test.lua`: add a landing test for
  `ao-larva-projectile-biter-grenade` and one for
  `ao-larva-projectile-biter-cluster`, with the file's helper
  `landing(y, projectile, rule)`, on the rows `y = 1340` and
  `y = 1380`. The rule is true for each target of `blast_targets`.
- `tests/ingame/content_test.lua`: a new test asserts
  `prototypes.item[name]` for the ten names
  `ao-<species>-larva-<payload>`, and that
  `#Helpers.loaded_names()` is 10.

Create `tests/ingame/blast_test.lua` in the style of
`tests/ingame/damage_test.lua`. Each test uses a spot of its own on the
row `y = 7000`, at least 100 tiles from the next. Add the file to the
test list in `control.lua`. A test that counts detonations counts only
those at its own spot, as `hazards_at` in `damage_test.lua` does for
hazards.

| Test | Set-up | Assertions |
| --- | --- | --- |
| a grenade death deals 60 in 6.5 tiles | `Damage.queue` with `{ "grenade" }` for `ao-tamed`, then `Damage.run_detonations()`. A chest at 6 tiles and a chest at 8 tiles. A control chest far away takes `damage(60, "enemy", "explosion")` | The near chest has the health of the control chest. The far chest lost nothing |
| a grenade death shows its look-alike | The same detonation, then a search for `ao-grenade-blast` at the spot in the same tick | One exists |
| a cluster death goes through the queue | `Damage.queue` with `{ "cluster" }`, then one `Damage.run_detonations()`. A chest at 3 tiles | Seven detonations wait at the spots of the ring, and the chest lost no health. After two more calls none waits, and the chest lost health |
| a cluster death reaches past the ring | A chest at 9 tiles and a chest at 12 tiles. Queue `{ "cluster" }` and wait with `after_ticks(4, ...)` while `on_tick` drains the queue | The near chest lost health and the far chest lost none |
| a cluster's blasts do nothing without their force | Create a force, queue `{ "cluster" }` for it, run one `Damage.run_detonations()`, call `game.merge_forces` into `player`, then wait with `after_ticks(4, ...)` | No detonation waits at the spot, and a chest there lost no health |
| a grenade death deals its damage without the look-alike | Wrap `Damage.entity_exists` so that it returns false for `ao-grenade-blast`, as `damage_test.lua` does near line 982. Run a real detonation and restore the function | A chest at 3 tiles lost health, and no `ao-grenade-blast` exists |
| More payloads gives the four recipes, and Ordnance loading does not | A new force with Ordnance loading researched. Assert, then research More payloads and assert again | First `force.recipes["ao-load-biter-grenade"].enabled` is false and `ao-load-biter-explosive` is true. Then the four new recipes are enabled |
| a loaded monster from version 1 keeps its payload | A new force with only Ordnance loading researched. `storage.loaded` gets an entry in the version 1 form for a tamed biter. Call `Setup.on_configuration_changed()`. Read the entry and the force's recipes, then remove the entry and the biter, as `forget` in `damage_test.lua` does | The entry had `payloads = { "explosive" }`. The force's enabled loading recipes are the six of version 1 |

Each test that makes a force gives it a name of its own and merges it
into `player` at its end. The merge takes effect some ticks later, so
no two tests share a force name.

The game can hide an explosion entity from a script's search. If the
search for `ao-grenade-blast` finds nothing for that reason, remove
that row. Remove the second assertion of the row "without the
look-alike" too. The unit test of the plan and the test "every payload
effect entity exists" then cover the look-alike.

- [ ] **Step 2: Run them to see them fail**

Run: `make ingame MODE=base`
Expected: FAIL. "a cluster death goes through the queue" fails with a
detonation count of 0.

The landing tests, the grenade death tests and the recipe test pass
already. `Damage.detonate` runs a plan's hit today, and the first two
tasks made the rest true. Note which ones pass.

- [ ] **Step 3: Run the scatter in `Damage.detonate`**

After the hit and the hazard of a plan, `Damage.detonate` queues the
scatter. `Damage.queue` takes the surface object and a list of
payloads.

- [ ] **Step 4: Run all tests in both modes**

Run: `make check`
Expected: PASS for `fast`, `gates` and `ingame` in both modes.

- [ ] **Step 5: Commit**

```bash
make format
git add shell/damage.lua control.lua tests/ingame
make stamp
git commit -m "feat: scatter the cluster payload through the detonation queue"
```

---

## Task 4: The docs and the PR

**Files:**

- Modify: `CHANGELOG.md`, `wiki/Loading-and-payloads.md`,
  `docs/architecture.md`

- [ ] **Step 1: Update the texts**

- `CHANGELOG.md`, under Unreleased, Added: "Grenade and cluster grenade
  payloads, with the research More payloads."
- `wiki/Loading-and-payloads.md`: a row for each new payload in the
  page's payload table, with the item, what it hurts and its numbers.
  A grenade monster deals 60 explosion damage in 6.5 tiles when it
  dies. A cluster monster sets off seven blasts of 35 damage in 6.5
  tiles: one where it dies and six on a ring of 4 tiles. Name More
  payloads and its prerequisites where the page names Ordnance loading.
- `docs/architecture.md`: the section with the excerpt of
  `Payloads.on_death` says what a plan holds. Add that a plan can also
  scatter more detonations, which the shell puts in the queue.

Run `/ste80-humanizer` in British English on the changed text.

- [ ] **Step 2: Run the text gates**

Run: `make text`
Expected: PASS.

- [ ] **Step 3: Commit, push and open the PR**

```bash
git add CHANGELOG.md wiki/Loading-and-payloads.md docs/architecture.md
make stamp
git commit -m "docs: describe the grenade and cluster payloads"
git push -u origin feat/blast-payloads
```

The PR title is `feat: add the grenade and cluster payloads`. The body
follows `.github/pull_request_template.md`. Four reviewers check the
diff by the angles of `CLAUDE.md`: multiplayer safety and save
compatibility (`shell/damage.lua`), mod compatibility (the left-out set
and the technology), performance (the queue), and test quality. Fix
each Critical and Important finding with a test that fails first. Then
give one verdict for each angle and run `gh pr merge --auto --squash`.

## Spec coverage

| Spec item of PR 1 | Task |
| --- | --- |
| Grenade and cluster in the payload table | 1 |
| `Payloads.EFFECTS` with `cluster_blast` | 1 |
| The cluster makes seven small detonations, at fixed offsets | 1, 3 |
| The left-out set from `data.lua`, every item type, the barrel exempt | 1, 2 |
| A technology drops a missing prerequisite, and is left out with no recipe | 2 |
| More payloads: 500 × 30 s, the packs of Ordnance loading and utility science | 2 |
| A second look-alike of `grenade-explosion` with the vanilla sound | 2 |
| `Stasis` gets the list of larvae and gives each new larva its ward recipes | 2 |
| Call 1: loading recipes hidden from the crafting screen, ward recipes not | 2 |
| Placeholder names, larvae stay in the subgroup `ammo` until PR 3 | 2 |
| A cluster death takes 8 places in the queue, with no recursion | 3 |
| A 1.0 save loads | 3 |
| The wiki and the changelog | 4 |

Not in this PR, by the spec's delivery order: the creature and plant
classes, slowdown, flame and tesla (PR 2). Two payloads, built names, the
tab, the Factoriopedia rule and Expand Orifices I (PR 3). The atomic
payload (PR 4).
