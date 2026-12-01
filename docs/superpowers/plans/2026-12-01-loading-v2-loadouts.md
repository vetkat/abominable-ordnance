# Loadouts for version 2 (PR 3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps
> use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After the research Expand Orifices I, the loading chamber
makes larvae with two payloads. Every loaded larva sits in a tab of the
mod's own, and the data stage builds its name.

**Architecture:** A loadout is a list of payload names.
`core/payloads.lua` lists the allowed loadouts and builds every name
and effect ID from a loadout. `Payloads.live` returns a list, and the
shell runs each entry.

`core/prototypes/ordnance.lua` builds one larva,
projectile and recipe for each loadout, in rows of a new item group. A
new module `core/prototypes/labels.lua` builds the names that the
player sees. `core/prototypes/stasis.lua` wards only the larvae with
one payload.

**Tech Stack:** Factorio 2.1 Lua, busted for the core, factorio-test for
the in-game tests, `make check` for all gates.

**Spec:** `docs/superpowers/specs/2026-11-30-loading-v2-design.md`
(approved 2026-12-01). This plan covers the third of the four PRs in
"Delivery". The probe results are in the table of Task 0 in
`docs/superpowers/plans/2026-12-01-loading-v2-blast-payloads.md`.

## Global Constraints

- The target is Factorio 2.1, with and without Space Age.
- `Payloads.ALL` in this PR, in order: explosive, grenade, cluster,
  acid, poison, slowdown, flame, tesla. The atomic payload comes in
  PR 4. So a species with two slots has 33 loadouts in this PR (25
  without tesla), where the spec counts 39 (30).
- The blast payloads are explosive, grenade and cluster. The gland
  payloads are acid, poison, slowdown, flame and tesla.
- A loadout is one payload, or one payload and a gland payload that
  comes later in the order of `Payloads.ALL`. No loadout holds the same
  payload twice.
- The key of a loadout is its payload names joined by a hyphen. The
  names: item `ao-<species>-larva-<key>`, recipe
  `ao-load-<species>-<key>`, effect IDs `ao-hatch-<species>-<key>` and
  `ao-land-<species>-<key>`, projectile
  `ao-larva-projectile-<species>-<key>`.
- No prototype name of an earlier release changes. The form of
  `storage` does not change.
- A loading recipe takes the larva, one item for each payload and one
  casing. It takes `Balance.load.time` (5 s) for each payload.
- Only a larva with one payload gets warded versions.
- Each live effect spares the whole force of its monster. A death
  effect and a landing spare nobody.
- A landing deals one landing blast for each payload, each with the
  amount and the radius of `Balance.blast`.
- Every number lives in `core/balance.lua`.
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
  every poll an upper bound. The new file
  `tests/ingame/loadout_test.lua` uses the row `y = 9000`, from
  `x = 4000.5` on, with spots on tile centres and at least 100 tiles
  apart.

In every step, `BUSTED` stands for
`lua5.2 /usr/lib/luarocks/rocks-5.2/busted/2.3.0-1/bin/busted --lua=lua5.2`.

## Pull request

| PR | Branch | Tasks |
| --- | --- | --- |
| 3. Loadouts | `feat/loadouts` | 1 to 5 |

`/simplify` and code review get 4 reviewers, by the table in
`CLAUDE.md`. The PR changes `shell/`, `control.lua`, the data stage and
a shared core module.

Each task is one commit, and each commit leaves both test suites
green. Run `make check` before each commit, not only the gates of the
git hook. Tasks 2 and 3 change no content: until Task 4 each species
has one slot.

## Items for each species

| | With Space Age | Without |
| --- | --- | --- |
| Loaded larvae, one payload | 8 | 7 |
| Loaded larvae, two payloads | 25 | 18 |
| Warded larvae (one payload, each ward kind) | 16 | 7 |
| Items in this PR | 49 | 32 |
| Items after PR 4, as in the spec | 57 | 38 |

The mod has two species, so this PR brings it to 66 loaded larvae with
Space Age and 50 without.

## Decisions the plan makes

The spec leaves these open. The maintainer decided the first five on
2026-12-01.

- **Which warded items fold in Factoriopedia.** Only a warded loaded
  larva shows the page of its larva. A warded egg and a warded plain
  larva keep their own pages, as in 1.0. The spec says "a warded larva
  shows the page of its larva" and does not say which larvae.
- **Expand Orifices I without MOAR PAYLOADS.** When another mod removed
  all five payload items of MOAR PAYLOADS, that research does not
  exist. Expand Orifices I then needs Ordnance loading.
- **The limit of a target search stays as it is.** `Damage.targets`
  applies its limit before it filters by class. A modded building of a
  creature type can then use up the targets of an arc. The 1.0 poison
  aura has the same fault. A fix needs a search by entity names, and no
  probe timed such a search.

  This PR does not change the code. It adds one line on this to
  `wiki/Compatibility.md`.
- **The placeholder names.** The tab is "Loaded larvae". The rows have
  the names of Task 3, step 4, and the research has the text of Task 4,
  step 4. A player sees a row name only in a mod that shows subgroups.
  The maintainer replaces every placeholder before the release PR.
- **Ward recipes of loaded larvae move to the tab.** The pack and
  unpack recipes of a loaded larva sit in the row of their warded
  larva. The recipes of eggs and plain larvae stay in the stasis row of
  the intermediate products.

The planner made three more calls, which change nothing that a player
sees.

- **`Payloads.loadouts` has one rule for any slot count.** Each further
  slot takes a gland payload that comes later in the order than the
  payload before it. The tests cover one and two slots. The pentapod
  slice decides the rule for a third slot.
- **`Graphics.loaded_larva` takes icon paths.** The spec says that it
  takes a loadout. With a list of icon paths, the graphics module does
  not need the payload table.
- **Each loading recipe has the `order` of its larva.** The API files
  do not say that a recipe with no `order` sorts by its product. With
  the explicit `order`, the recipe picker of the chamber shows the
  recipes in the order of the items.

## Review Focus

A player or another mod can cause each case. Each has a test in the
task that owns the code.

1. A save from release 1.0.2 holds loaded monsters and loaded larvae.
   The item names and effect IDs of one payload stay the same (Task 2,
   step 1). The rebuild of the live list keeps an acid monster and
   skips an explosive one (Task 1, step 1).
2. Another mod's damage handler destroys a monster between its two live
   effects. The second effect must not run and must raise no error
   (Task 1, step 1).
3. Another mod removes one payload item, such as flamethrower ammo. No
   loadout with that payload has a larva or a recipe, no technology
   names a missing recipe, and no larva names a missing Factoriopedia
   page (Task 4, step 1).
4. Another mod removes all five payload items of MOAR PAYLOADS. Expand
   Orifices I still exists and names no missing prerequisite (Task 4,
   step 1).
5. Another mod raises a script trigger with an ID such as
   `ao-hatch-biter-acid-acid` or `ao-land-biter-poison-acid`. The ID
   decodes to nothing and the handler returns (Task 2, step 1).

---

## Task 1: A monster with two payloads (core and shell)

This task makes the runtime ready. No larva has two payloads yet, so
the in-game tests write the entry in `storage.loaded` by hand.

**Files:**

- Modify: `core/payloads.lua`, `core/balance.lua`, `shell/damage.lua`,
  `shell/setup.lua`, `control.lua`, `tests/ingame/helpers.lua`,
  `tests/ingame/gland_test.lua`
- Test: `spec/core/payloads_spec.lua`, `spec/core/feral_spec.lua`,
  `tests/ingame/loadout_test.lua` (new)

**Interfaces:**

- Produces, in `core/payloads.lua`:
   - `Payloads.live(names) -> list`. One entry for each payload of
     `names` that has a live effect, in the order of `names`. An entry
     is `{ payload = string, kind = string, lookalike = string or nil,
     balance_key = string }`. The list is empty when no payload acts.
     An unknown name gives no entry. The second return value goes.
   - `Payloads.has_live(names) -> boolean`.
- Produces, in `core/balance.lua`: `feral.max_payloads = 2`.
- Produces, in `shell/damage.lua`: `Damage.live(entry, force)` runs
  every entry of `Payloads.live(entry.payloads)`. Before each one it
  checks `entry.unit.valid` and stops when the unit is not valid.
- `load_monster` in `control.lua` and `rebuild_trails` in
  `shell/setup.lua` call `Payloads.has_live`.
- Produces, in `tests/ingame/helpers.lua`, the helpers that are local
  to `tests/ingame/gland_test.lua` today. Each keeps its body, and
  reads the surface as the local `surface()` of that file does. The
  file now requires `shell.damage`.
   - `Helpers.at(spot)`, `Helpers.hurt(entity)`,
     `Helpers.put_out(spot)`, `Helpers.still(name, position, force)`,
     `Helpers.unload(biter)`, `Helpers.stickers_of(entity)` and
     `Helpers.count_named(name, spot, radius)`, with the parameters
     that they have now.
   - `Helpers.loaded_biter(spot, payloads, unit_name)`, the helper
     `loaded` of today. `payloads` is a list. `unit_name` can be nil,
     and then the unit is the one that the helper makes today.
   - `Helpers.detonate(spot, payloads, read)`. `payloads` is a list.

- [ ] **Step 1: Write the failing tests**

In `spec/core/payloads_spec.lua`, every test that reads the two return
values of `Payloads.live` (near lines 206 to 223, 307 and 433 to 446)
reads the list. Add:

```lua
describe("the live effects of a loadout", function()
  it("return every live effect, in the order of the payloads", function()
    assert.are.same({
      { payload = "acid", kind = "hit", lookalike = Names.PUDDLE, balance_key = "trail" },
      { payload = "flame", kind = "hit", lookalike = Names.FLAME_TRAIL, balance_key = "fire_trail" },
    }, Payloads.live({ "acid", "flame" }))
  end)

  it("skip a payload with no live effect and an unknown one", function()
    local live = Payloads.live({ "explosive", "glitter", "tesla" })
    assert.are.equal(1, #live)
    assert.are.same({ payload = "tesla", kind = "arc", balance_key = "arc" }, live[1])
  end)

  it("return an empty list when nothing acts", function()
    assert.are.same({}, Payloads.live({ "explosive" }))
    assert.are.same({}, Payloads.live({}))
  end)

  it("say if a monster joins the live pass", function()
    assert.is_true(Payloads.has_live({ "grenade", "poison" }))
    assert.is_false(Payloads.has_live({ "grenade" }))
    assert.is_false(Payloads.has_live({ "glitter" }))
    assert.is_false(Payloads.has_live({}))
  end)

  it("return a list that the caller can change safely", function()
    local first = Payloads.live({ "acid" })
    first[1].kind = "changed"
    assert.are.equal("hit", Payloads.live({ "acid" })[1].kind)
  end)
end)
```

In `spec/core/feral_spec.lua`, add:

```lua
it("widen the largest radius for a second payload", function()
  assert.are.equal(2, Balance.feral.max_payloads)
  assert.are.equal(Feral.radius("behemoth-biter", 2), Feral.largest_radius())
end)
```

Create `tests/ingame/loadout_test.lua` and add it to the test list in
`control.lua`. Each test makes a tamed biter and writes its entry in
`storage.loaded` with `Helpers.loaded_biter`. Only the rebuild test writes
`storage.trails`. With an entry there, the live pass of the game would
run the effects of the test monster a second time.

Move the helpers of the Interfaces block from `gland_test.lua` to
`tests/ingame/helpers.lua` first. `gland_test.lua` then calls them
through `Helpers`, and passes a list where it passed one payload. Its
tests change in nothing else.

| Test | Set-up | Assertions |
| --- | --- | --- |
| a monster with acid and flame leaves both trails | A tamed biter with `payloads = { "acid", "flame" }`, a second tamed biter and a native biter within 1 tile. One `Damage.live` | One `ao-acid-puddle` and one `ao-flame-trail` exist at the monster. The native lost health. The tamed biter lost none |
| a monster with slowdown and tesla slows and arcs (tag `space-age`) | A tamed biter with `payloads = { "slowdown", "tesla" }` and a native biter within 2 tiles. One `Damage.live` | The native has the sticker `ao-slow-sticker` and lost health |
| a monster that dies between two live effects raises no error (a guard) | A tamed biter with `payloads = { "acid", "flame" }`. Wrap `Damage.hit` so that the first call destroys the monster. One `Damage.live`. Restore `Damage.hit`, also when the call fails | The call raises no error. No `ao-flame-trail` exists at the spot |
| a monster with two payloads dies with both death effects (a guard) | `Helpers.detonate` with `{ "explosive", "slowdown" }`, which keeps the shared queue out of the test. A chest and a car within 3 tiles | The chest lost health. The car has the sticker |
| a monster with two payloads goes feral 2 tiles further out | Two tamed `behemoth-biter` from `Helpers.loaded_biter`, one with `{ "acid" }` and one with `{ "acid", "flame" }`. A character stands between them, `Feral.radius("behemoth-biter", 2) - 0.5` tiles from each. That is 9.5 tiles: outside the radius of one payload (8) and inside that of two (10). The scan reaches 8 tiles before this task. One `FeralShell.scan_player`, with the player that the tests of `feral_test.lua` use | The monster with two payloads is feral. The other is not |
| the rebuild of the live list reads every payload (a guard) | Entries with `{ "explosive" }`, `{ "acid" }` and `{ "grenade", "poison" }`, and an empty `storage.trails` in a `Helpers.without` block. One `Setup.on_configuration_changed()` | The second and the third are in `storage.trails`. The first is not |

`Damage.live` calls `Damage.hit` through the module table, or the wrap
of the third test has no effect. If it calls a local function, change
the call.

The rows with "(a guard)" can pass before the code of this task.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec/core`, then `make ingame MODE=base`
Expected: FAIL. The unit tests fail on the list. In the game, the first
test finds no flame trail and the feral test finds a tame monster.

The second test has the tag `space-age`. It fails in `make ingame`,
where it finds no hurt native.

- [ ] **Step 3: Write the code**

Write what the Interfaces block names. `run_live` in `shell/damage.lua`
takes the entry of the list, the unit and the force, and reads the
payload name from the entry.

The comment above `Payloads.live` and the comment above `Damage.live`
describe the list.

- [ ] **Step 4: Run all tests in both modes**

Run: `make check`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
make format
git add core/payloads.lua core/balance.lua shell/damage.lua shell/setup.lua \
  control.lua spec/core tests/ingame
make stamp
git commit -m "feat: run every live effect of a monster"
```

---

## Task 2: Names and effect IDs from a loadout (core, data stage, shell)

This task changes no content. Each species has one slot, so the game
has the same larvae with the same names.

**Files:**

- Modify: `core/payloads.lua`, `core/species.lua`, `core/names.lua`,
  `core/prototypes/ordnance.lua`, `core/prototypes/graphics.lua`,
  `core/prototypes/stasis.lua`, `control.lua`,
  `spec/support/stubs.lua`, `tests/ingame/helpers.lua`
- Test: `spec/core/payloads_spec.lua`, `spec/core/species_spec.lua`,
  `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/graphics_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`,
  `spec/core/prototypes/cryo_spec.lua`, `tests/ingame/*.lua`

**Interfaces:**

- Produces, in `core/species.lua`: `slots = 1` for each species.
- Produces, in `core/names.lua`:
  `ORIFICES_TECH = "ao-expand-orifices-1"`.
- Produces, in `core/payloads.lua`:
   - Each payload has `kind = "blast"` or `kind = "gland"`.
   - `Payloads.loadouts(slots) -> list of loadouts`. A loadout is a
     list of payload names. The list holds the loadouts of one payload
     first, in the order of `Payloads.ALL`, then those of two, and so
     on. Within one length, the order follows the first payload, then
     the second. A slot count below 1 gives an empty list.
   - `Payloads.present_loadouts(slots, left_out) -> list of loadouts`.
     The loadouts of which no payload is in the set `left_out`, in the
     same order.
   - `Payloads.key(loadout) -> string`.
   - `Payloads.loaded_name(species, loadout)`,
     `Payloads.load_recipe(species, loadout)`,
     `Payloads.effect_id(species, loadout)`,
     `Payloads.land_id(species, loadout)` and
     `Payloads.projectile_name(species, loadout)` take a loadout where
     they took a payload.
   - `Payloads.decode(effect_id)` and `Payloads.decode_land(effect_id)`
     return the species and a loadout, or nil. Their tables hold every
     loadout of `Payloads.loadouts(2)` for every species, whatever
     `slots` says. The caller must not change the loadout.
   - `Payloads.tech(loadout) -> string`. For one payload, the `tech` of
     that payload. For more, `Names.ORIFICES_TECH`.
   - `Payloads.items(loadout) -> list of item names` and
     `Payloads.icons(loadout) -> list of icon paths`, in the order of
     the loadout.
   - `Payloads.present` goes, with its test.
- Produces, in `core/prototypes/graphics.lua`:
  `Graphics.loaded_larva(species, badges)`. `badges` is a list of icon
  paths. The first badge sits at the bottom right, with the shift
  `{ 8, 8 }`. The second sits at the bottom left, with `{ -8, 8 }`.
- Produces, in `core/prototypes/ordnance.lua`: the builders loop over
  `Payloads.present_loadouts(species.slots, left_out)`. The third
  return value of `Ordnance.prototypes` is a list of records
  `{ name = string, species = string, loadout = list }`, in build
  order. `species` is the species name.
- Produces, in `core/prototypes/stasis.lua`:
  `Stasis.lifecycle_names(loaded)` and `Stasis.prototypes(sources,
  kinds, loaded)` take that list of records. `Stasis.lifecycle_names`
  still returns a list of names.
- Produces, in `control.lua`: `load_monster(monster, loadout)` stores a
  copy of the loadout in `payloads`. `land(event, species, loadout)`
  deals one landing blast for each payload, then creates the monster.
  With no free spot, it queues the whole loadout. The handler of
  `on_script_trigger_effect` passes the loadout of both decoders.
- Produces, in `tests/ingame/helpers.lua`: `Helpers.loaded()` returns
  the records of the larvae that exist as items, for
  `Payloads.loadouts(species.slots)` of each species.
  `Helpers.loaded_names()` returns their names.

- [ ] **Step 1: Write the failing tests**

In `spec/core/payloads_spec.lua`, the tests that pass a payload table
to a name function pass a loadout, such as `{ "acid" }`. The tests of
the decoders compare the second value with a loadout. Add:

```lua
describe("the loadouts", function()
  local function keys(slots)
    local out = {}
    for _, loadout in ipairs(Payloads.loadouts(slots)) do
      out[#out + 1] = Payloads.key(loadout)
    end
    return out
  end

  it("give each payload its kind", function()
    local kinds = {}
    for _, p in ipairs(Payloads.ALL) do
      kinds[p.name] = p.kind
    end
    assert.are.same({
      explosive = "blast", grenade = "blast", cluster = "blast",
      acid = "gland", poison = "gland", slowdown = "gland", flame = "gland", tesla = "gland",
    }, kinds)
  end)

  it("list one loadout for each payload with one slot", function()
    assert.are.same(
      { "explosive", "grenade", "cluster", "acid", "poison", "slowdown", "flame", "tesla" },
      keys(1)
    )
    assert.are.same({}, keys(0))
  end)

  it("list the single loadouts, then the double ones, with two slots", function()
    local k = keys(2)
    assert.are.equal(33, #k)
    assert.are.equal("tesla", k[8])
    assert.are.equal("explosive-acid", k[9])
    assert.are.equal("explosive-tesla", k[13])
    assert.are.equal("cluster-tesla", k[23])
    assert.are.equal("acid-poison", k[24])
    assert.are.equal("flame-tesla", k[33])
  end)

  it("put only a later gland payload in the second slot", function()
    local index, kind = {}, {}
    for i, p in ipairs(Payloads.ALL) do
      index[p.name], kind[p.name] = i, p.kind
    end
    for _, loadout in ipairs(Payloads.loadouts(2)) do
      if loadout[2] then
        assert.are.equal("gland", kind[loadout[2]], Payloads.key(loadout))
        assert.is_true(index[loadout[1]] < index[loadout[2]], Payloads.key(loadout))
      end
    end
  end)

  it("leave out each loadout with a payload that is left out", function()
    local present = Payloads.present_loadouts(2, { tesla = true })
    assert.are.equal(25, #present)
    for _, loadout in ipairs(present) do
      assert.is_nil(Payloads.key(loadout):find("tesla", 1, true))
    end
    assert.are.equal(7, #Payloads.present_loadouts(1, { tesla = true }))
  end)

  it("keep the names of version 1 for one payload", function()
    assert.are.equal("ao-biter-larva-explosive", Payloads.loaded_name(BITER, { "explosive" }))
    assert.are.equal("ao-load-spitter-acid", Payloads.load_recipe(SPITTER, { "acid" }))
    assert.are.equal("ao-hatch-biter-poison", Payloads.effect_id(BITER, { "poison" }))
    assert.are.equal("ao-land-biter-poison", Payloads.land_id(BITER, { "poison" }))
    assert.are.equal(
      "ao-larva-projectile-spitter-acid",
      Payloads.projectile_name(SPITTER, { "acid" })
    )
  end)

  it("join the payloads of a loadout with a hyphen", function()
    local loadout = { "grenade", "flame" }
    assert.are.equal("grenade-flame", Payloads.key(loadout))
    assert.are.equal("ao-biter-larva-grenade-flame", Payloads.loaded_name(BITER, loadout))
    assert.are.equal("ao-load-biter-grenade-flame", Payloads.load_recipe(BITER, loadout))
  end)

  it("decode both effect IDs of every loadout to its species and loadout", function()
    for _, species in ipairs(Species.ALL) do
      for _, loadout in ipairs(Payloads.loadouts(2)) do
        local s, l = Payloads.decode(Payloads.effect_id(species, loadout))
        assert.are.equal(species, s)
        assert.are.same(loadout, l)
        s, l = Payloads.decode_land(Payloads.land_id(species, loadout))
        assert.are.equal(species, s)
        assert.are.same(loadout, l)
      end
    end
  end)

  it("decode no ID that is not a loadout", function()
    for _, id in ipairs({
      "ao-hatch-biter-acid-acid",
      "ao-hatch-biter-poison-acid",
      "ao-hatch-biter-explosive-grenade",
      "ao-hatch-biter-acid-poison-flame",
      "ao-hatch-biter-",
      "ao-hatch-worm-acid",
    }) do
      assert.is_nil(Payloads.decode(id), id)
      assert.is_nil(Payloads.decode_land((id:gsub("hatch", "land"))), id)
    end
  end)

  it("give a loadout the research that unlocks its recipe", function()
    assert.are.equal(Names.ORDNANCE_TECH, Payloads.tech({ "acid" }))
    assert.are.equal(Names.MORE_TECH, Payloads.tech({ "flame" }))
    assert.are.equal(Names.ORIFICES_TECH, Payloads.tech({ "explosive", "acid" }))
    assert.are.equal("ao-expand-orifices-1", Names.ORIFICES_TECH)
  end)

  it("list the items and the icons of a loadout", function()
    assert.are.same(
      { "grenade", "sulfuric-acid-barrel" },
      Payloads.items({ "grenade", "acid" })
    )
    assert.are.same({
      "__base__/graphics/icons/grenade.png",
      "__base__/graphics/icons/fluid/sulfuric-acid.png",
    }, Payloads.icons({ "grenade", "acid" }))
  end)
end)
```

`BITER` and `SPITTER` are the species tables that the file already
uses. If it has only one of them, add the other.

In `spec/core/species_spec.lua`, add a test that each species has
`slots = 1`. Task 4 changes the number.

In `spec/core/prototypes/graphics_spec.lua`, the test of
`Graphics.loaded_larva` (near line 238) passes a list of one icon path.
Add:

```lua
it("put the second payload badge at the bottom left", function()
  local biter = Species.ALL[1]
  local icons = Graphics.loaded_larva(biter, { "a.png", "b.png" })
  assert.are.equal(6, #icons)
  assert.are.same({ icon = "a.png", icon_size = 64, scale = 0.25, shift = { 8, 8 } }, icons[5])
  assert.are.same({ icon = "b.png", icon_size = 64, scale = 0.25, shift = { -8, 8 } }, icons[6])
end)
```

In `spec/core/prototypes/ordnance_spec.lua`, add:

```lua
it("return a record for each loaded larva, in build order", function()
  local _, _, loaded = Ordnance.prototypes(Stubs.ordnance_opts())
  assert.are.equal(16, #loaded)
  assert.are.same(
    { name = "ao-biter-larva-explosive", species = "biter", loadout = { "explosive" } },
    loaded[1]
  )
  assert.are.equal("ao-spitter-larva-tesla", loaded[16].name)
end)
```

Some other tests of the prototype specs pass a payload table to a name
function, or read the third return value as a list of names. Change
each to the new forms. `Stubs.loaded()` returns the records. The test
of `Stasis.lifecycle_names` (near line 492 of `stasis_spec.lua`) passes
one record.

The in-game tests that call `Payloads.loaded_name` or
`Helpers.loaded_names` (in `ordnance_test.lua`, `content_test.lua`,
`stasis_test.lua` and `cryo_test.lua`) use the new forms.
`Stasis.lifecycle_names` gets `Helpers.loaded()`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec`
Expected: FAIL. The first failure names `Payloads.loadouts` or a kind.

- [ ] **Step 3: Write the core code**

Write what the Interfaces block names for `core/`. The builders in
`core/prototypes/ordnance.lua` group each recipe by
`Payloads.tech(loadout)`. A recipe whose research this PR does not
build yet cannot occur, because each species has one slot.

- [ ] **Step 4: Write the shell code**

Write what the Interfaces block names for `control.lua`. `blast` takes
a payload name.

- [ ] **Step 5: Run all tests in both modes**

Run: `make check`
Expected: PASS. The in-game tests find the same larvae as before.

- [ ] **Step 6: Commit**

```bash
make format
git add core control.lua spec tests/ingame
make stamp
git commit -m "refactor: build the names of a loaded larva from its loadout"
```

---

## Task 3: Built names, the tab and the Factoriopedia pages (data stage)

**Files:**

- Create: `core/prototypes/labels.lua`,
  `spec/core/prototypes/labels_spec.lua`
- Modify: `core/names.lua`, `core/prototypes/common.lua`,
  `core/prototypes/ordnance.lua`, `core/prototypes/stasis.lua`,
  `locale/en/locale.cfg`, `spec/support/locale.lua`
- Test: `spec/locale_spec.lua`,
  `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`,
  `spec/core/prototypes/cryo_spec.lua`, `tests/ingame/content_test.lua`

**Interfaces:**

- Consumes: the records of Task 2 and `Payloads.loadouts`.
- Produces, in `core/names.lua`: `LOADED_GROUP = "ao-loaded-larvae"`
  and `LOADED_ROW = "ao-loaded-"`.
- Produces, in `core/prototypes/labels.lua`:
   - `Labels.loadout(pattern, species_name, loadout, capital)` returns
     a localised string. Its first element is
     `"ao-name.<pattern>-<number of payloads>"`. The second is
     `{ "ao-species-capital.<species>" }` when `capital` is true, and
     `{ "ao-species.<species>" }` when it is not. Then comes one
     `{ "ao-payload.<name>" }` for each payload.
   - `Labels.PROJECTILE = { "ao-name.projectile" }`.
- Produces, in `core/prototypes/common.lua`:
  `Common.row_order(species_index, row) -> string`, which is
  `string.format("%02d-%d", species_index, row)`. Row 0 holds the
  loaded larvae of a species. Row `k` holds the warded larvae of the
  ward kind with the index `k`.
- Produces, in `core/prototypes/ordnance.lua`:
   - One `item-group` with the name `Names.LOADED_GROUP`, the order
     `z[ao]` and the icons of the biter larva with the explosive badge.
   - One `item-subgroup` for each species, with the name
     `Names.LOADED_ROW .. species.name`, the group above and the order
     `Common.row_order(i, 0)`.
   - Each loaded larva has that subgroup. Its `order` is
     `string.format("%03d", n)`, where `n` is the place of its loadout
     in `Payloads.loadouts(2)`.
   - Each loaded larva has `localised_name =
     Labels.loadout("loaded", species.name, loadout, true)`. Its
     loading recipe has `Labels.loadout("load", species.name, loadout,
     false)`. Its projectile has `Labels.PROJECTILE`.
   - Each loading recipe has the `order` of its larva.
   - A loaded larva with more than one payload has
     `factoriopedia_alternative`, the name of the larva of the same
     species with only its first payload.
- Produces, in `core/prototypes/stasis.lua`, for each ward kind with
  the index `k` in `kinds`:
   - One `item-subgroup` for each species, with the name
     `kind.warded .. "loaded-" .. species.name`, the group
     `Names.LOADED_GROUP` and the order `Common.row_order(i, k)`.
   - The warded version of a loaded larva has that subgroup, the
     `order` of its larva and `factoriopedia_alternative`, the name of
     its larva. Its pack and unpack recipes have the same subgroup.
   - The pattern of a kind's prefix is the prefix without `ao-` and
     without the last hyphen: `warded`, `ward`, `unward`,
     `cryo-warded`, `cryo-ward` and `cryo-unward`. The warded larva,
     its pack recipe and its unpack recipe each have `localised_name =
     Labels.loadout(<pattern>, record.species, record.loadout, false)`.
   - A warded egg and a warded plain larva change in nothing.

Confirm `factoriopedia_alternative`, `localised_name` and the icon
fields of an item group with `make api` before you use them.

- [ ] **Step 1: Write the failing tests**

Create `spec/core/prototypes/labels_spec.lua`:

```lua
local Labels = require("core.prototypes.labels")

describe("the built names", function()
  it("name a larva with one payload", function()
    assert.are.same(
      { "ao-name.loaded-1", { "ao-species-capital.biter" }, { "ao-payload.acid" } },
      Labels.loadout("loaded", "biter", { "acid" }, true)
    )
  end)

  it("name a recipe for two payloads in lower case", function()
    assert.are.same({
      "ao-name.load-2",
      { "ao-species.spitter" },
      { "ao-payload.grenade" },
      { "ao-payload.flame" },
    }, Labels.loadout("load", "spitter", { "grenade", "flame" }, false))
  end)

  it("name every projectile the same", function()
    assert.are.same({ "ao-name.projectile" }, Labels.PROJECTILE)
  end)
end)
```

In `spec/support/locale.lua`, add `M.keys(localised)`. It returns a
list of `{ section, key }` for a localised string. The first element
gives one pair, split at its first full stop. Each element that is a
table gives its own pairs. A string element after the first gives no
pair. Add to the first `describe` of `spec/locale_spec.lua`:

```lua
it("list the keys of a localised string", function()
  assert.are.same(
    { { "ao-name", "loaded-1" }, { "ao-species", "biter" }, { "ao-payload", "acid" } },
    L.keys({ "ao-name.loaded-1", { "ao-species.biter" }, "text", { "ao-payload.acid" } })
  )
end)
```

Change the test "names every prototype" of `spec/locale_spec.lua`:

- `SECTION` gets `["item-group"] = "item-group-name"`.
- For a prototype with `localised_name`, the test asserts a value for
  each pair of `L.keys(p.localised_name)`. It also asserts that the
  file has no value for the section and name of the prototype itself.
  It skips that second assertion for a type with no entry in
  `SECTION`, such as the corpses.
- For every other prototype the test works as now.
- Until Task 4 no prototype uses the patterns for two payloads. So the
  test also asserts a value for `ao-name.loaded-2` and
  `ao-name.load-2` by name.

Add to `spec/core/prototypes/ordnance_spec.lua`:

```lua
describe("the tab of the loaded larvae", function()
  local protos = Ordnance.prototypes(Stubs.ordnance_opts())
  local by_name = Stubs.by_name(protos)

  it("build the group and one row for each species", function()
    local group = by_name["item-group/" .. Names.LOADED_GROUP]
    assert.are.equal("z[ao]", group.order)
    assert.is_table(group.icons)
    local biter = by_name["item-subgroup/ao-loaded-biter"]
    local spitter = by_name["item-subgroup/ao-loaded-spitter"]
    assert.are.equal(Names.LOADED_GROUP, biter.group)
    assert.are.equal("01-0", biter.order)
    assert.are.equal("02-0", spitter.order)
  end)

  it("put each loaded larva in the row of its species, in loadout order", function()
    local explosive = by_name["ammo/ao-biter-larva-explosive"]
    local tesla = by_name["ammo/ao-biter-larva-tesla"]
    assert.are.equal("ao-loaded-biter", explosive.subgroup)
    assert.are.equal("001", explosive.order)
    assert.are.equal("008", tesla.order)
    assert.are.equal("008", by_name["recipe/ao-load-biter-tesla"].order)
    assert.are.equal("ao-loaded-spitter", by_name["ammo/ao-spitter-larva-acid"].subgroup)
  end)

  it("build the names of a larva, its recipe and its projectile", function()
    assert.are.same(
      { "ao-name.loaded-1", { "ao-species-capital.biter" }, { "ao-payload.acid" } },
      by_name["ammo/ao-biter-larva-acid"].localised_name
    )
    assert.are.same(
      { "ao-name.load-1", { "ao-species.biter" }, { "ao-payload.acid" } },
      by_name["recipe/ao-load-biter-acid"].localised_name
    )
    assert.are.same(
      { "ao-name.projectile" },
      by_name["artillery-projectile/ao-larva-projectile-biter-acid"].localised_name
    )
  end)

  it("give a larva with one payload a page of its own", function()
    assert.is_nil(by_name["ammo/ao-biter-larva-acid"].factoriopedia_alternative)
  end)
end)
```

Add to `spec/core/prototypes/stasis_spec.lua`, with the helpers of that
file:

- "build a row for each species and ward kind": with the base kind,
  `item-subgroup/ao-warded-loaded-biter` has the group
  `Names.LOADED_GROUP` and the order `01-1`, and the spitter row has
  `02-1`. With the base and the cryo kind,
  `item-subgroup/ao-cryo-warded-loaded-biter` has the order `01-2`.
- "put a warded loaded larva and its recipes in its row": the item
  `ao-warded-biter-larva-acid` and the recipes
  `ao-ward-biter-larva-acid` and `ao-unward-biter-larva-acid` have the
  subgroup `ao-warded-loaded-biter`. The item has the `order` of
  `ao-biter-larva-acid`.
- "keep a warded egg and a warded larva in the stasis row": the item
  `ao-warded-biter-egg` and the recipe `ao-ward-biter-larva` have the
  subgroup `Stasis.SUBGROUP` and no `localised_name`.
- "build the names of a warded loaded larva and its recipes": the item
  has `{ "ao-name.warded-1", { "ao-species.biter" }, { "ao-payload.acid" } }`.
  The pack recipe has the pattern `ward-1` and the unpack recipe
  `unward-1`. With the cryo kind, the three patterns are
  `cryo-warded-1`, `cryo-ward-1` and `cryo-unward-1`.
- "show the page of the larva for a warded loaded larva":
  `ao-warded-biter-larva-acid` has `factoriopedia_alternative =
  "ao-biter-larva-acid"`. `ao-warded-biter-larva` has none.

These assertions count content. Find each by its number and change it:

| File | Now | Becomes | What it counts |
| --- | --- | --- | --- |
| `stasis_spec.lua` | 64 | 66 | prototypes of the base kind |
| `stasis_spec.lua` | 1 | 3, and 5 for two kinds | subgroups (near lines 304 to 320) |
| `cryo_spec.lua` | 127 | 131 | prototypes of both kinds |

The tests of `stasis_spec.lua` and `cryo_spec.lua` that expect the
subgroup `Stasis.SUBGROUP` for every warded item and recipe expect the
row for a loaded larva.

Add to `tests/ingame/content_test.lua`:

- "the loaded larvae sit in the mod's own tab": the item
  `ao-biter-larva-acid` has the group `ao-loaded-larvae` and the
  subgroup `ao-loaded-biter`. The item `ao-warded-biter-larva-acid` has
  the subgroup `ao-warded-loaded-biter`.
- "a warded loaded larva shows the page of its larva":
  `prototypes.item["ao-warded-biter-larva-acid"].factoriopedia_alternative`
  has the name `ao-biter-larva-acid`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec`
Expected: FAIL. The first failure names `core.prototypes.labels`.

- [ ] **Step 3: Build the labels, the tab and the rows**

Write what the Interfaces block names. `Stasis.prototypes` keeps the
records by name, so that the builder of a kind can tell a loaded larva
from an egg.

- [ ] **Step 4: Replace the listed names**

In `locale/en/locale.cfg`:

- Delete every key of a loaded larva, its projectile, its loading
  recipe, its warded versions and their pack and unpack recipes. The
  keys of eggs, plain larvae and their wards stay.
- Add:

```ini
[item-group-name]
ao-loaded-larvae=Loaded larvae

[ao-name]
loaded-1=__1__ larva rocket (__2__)
loaded-2=__1__ larva rocket (__2__, __3__)
load-1=Load a __1__ larva rocket (__2__)
load-2=Load a __1__ larva rocket (__2__, __3__)
warded-1=Warded __1__ larva rocket (__2__)
ward-1=Ward a __1__ larva rocket (__2__)
unward-1=Unpack a warded __1__ larva rocket (__2__)
cryo-warded-1=Cryo-warded __1__ larva rocket (__2__)
cryo-ward-1=Cryo-ward a __1__ larva rocket (__2__)
cryo-unward-1=Unpack a cryo-warded __1__ larva rocket (__2__)
projectile=Larva rocket

[ao-species]
biter=biter
spitter=spitter

[ao-species-capital]
biter=Biter
spitter=Spitter

[ao-payload]
explosive=explosive
grenade=grenade
cluster=cluster grenade
acid=acid
poison=poison
slowdown=slowdown
flame=flame
tesla=tesla
```

- Add to `[item-subgroup-name]`: `ao-loaded-biter=Loaded biter larvae`,
  `ao-loaded-spitter=Loaded spitter larvae`,
  `ao-warded-loaded-biter=Warded loaded biter larvae`,
  `ao-warded-loaded-spitter=Warded loaded spitter larvae`,
  `ao-cryo-warded-loaded-biter=Cryo-warded loaded biter larvae` and
  `ao-cryo-warded-loaded-spitter=Cryo-warded loaded spitter larvae`.

Each name of one payload reads as it did before this task.

- [ ] **Step 5: Run all tests in both modes**

Run: `make check`
Expected: PASS.

- [ ] **Step 6: Check the result in the game**

Start the game with the mod, with Space Age. Open the crafting screen
with every research done. The tab "Loaded larvae" shows the ward
recipes in two rows for each species.

Open the loading chamber: its
recipe picker shows the tab with one row of larvae for each species.
Each name reads "Biter larva rocket (acid)" or the like, with no raw
key. If the machine has no display, say so in the task report. The
maintainer then checks it in the play test.

- [ ] **Step 7: Commit**

```bash
make format
git add core locale/en/locale.cfg spec tests/ingame/content_test.lua
make stamp
git commit -m "feat: give the loaded larvae a tab and built names"
```

---

## Task 4: Two slots and Expand Orifices I

**Files:**

- Modify: `core/species.lua`, `core/balance.lua`,
  `core/prototypes/ordnance.lua`, `data.lua`,
  `locale/en/locale.cfg`, `spec/support/stubs.lua`
- Test: `spec/core/species_spec.lua`,
  `spec/core/prototypes/ordnance_spec.lua`,
  `spec/core/prototypes/stasis_spec.lua`, `spec/locale_spec.lua`,
  `tests/ingame/content_test.lua`, `tests/ingame/loadout_test.lua`,
  `tests/ingame/launcher_test.lua`, `tests/ingame/helpers.lua`,
  `tests/ingame/stasis_test.lua`, `tests/ingame/cryo_test.lua`

**Interfaces:**

- Consumes: everything of Tasks 1 to 3.
- Produces, in `core/species.lua`: `slots = 2` for each species.
- Produces, in `core/balance.lua`:
  `orifices_research = { count = 750, time = 30 }`.
- Produces, in `core/prototypes/ordnance.lua`:
   - A loading recipe takes the larva, each item of
     `Payloads.items(loadout)` and one casing, in that order. Its time
     is `Balance.load.time` for each payload.
   - The technology `Names.ORIFICES_TECH` unlocks every loading recipe
     of two payloads. It has the icon, the science packs and the form
     of MOAR PAYLOADS, with the count and the time of
     `Balance.orifices_research`. Its prerequisite is `Names.MORE_TECH`
     when the builder made that technology, and `Names.ORDNANCE_TECH`
     when it did not. With no recipe of two payloads, the builder makes
     no such technology.
   - `Ordnance.wardable(loaded) -> list`: the records with one payload,
     in the same order.
- Produces, in `data.lua`: `Stasis.prototypes` gets
  `Ordnance.wardable(loaded)`.
- `Stubs.loaded()` returns `Ordnance.wardable` of the records.
- Produces, in `tests/ingame/helpers.lua`: `Helpers.wardable()`, the
  records of `Helpers.loaded()` with one payload. Also `Helpers.fire`,
  `Helpers.tamed_units` and `Helpers.once_landed`, which Step 1
  describes.

- [ ] **Step 1: Write the failing tests**

In `spec/core/species_spec.lua`, each species has `slots = 2`.

Add to `spec/core/prototypes/ordnance_spec.lua`:

```lua
describe("the larvae with two payloads", function()
  local function build(left_out)
    local opts = Stubs.ordnance_opts()
    opts.left_out = left_out
    local protos, _, loaded = Ordnance.prototypes(opts)
    return Stubs.by_name(protos), loaded
  end

  it("build 33 loaded larvae for each species", function()
    local by_name, loaded = build()
    assert.are.equal(66, #loaded)
    assert.is_table(by_name["ammo/ao-biter-larva-explosive-acid"])
    assert.is_table(by_name["artillery-projectile/ao-larva-projectile-spitter-flame-tesla"])
    assert.is_nil(by_name["ammo/ao-biter-larva-explosive-grenade"])
    assert.is_nil(by_name["ammo/ao-biter-larva-acid-acid"])
  end)

  it("load two payloads in 10 seconds, from four ingredients", function()
    local recipe = build()["recipe/ao-load-biter-grenade-acid"]
    assert.are.equal(10, recipe.energy_required)
    assert.are.same({
      { type = "item", name = "ao-biter-larva", amount = 1 },
      { type = "item", name = "grenade", amount = 1 },
      { type = "item", name = "sulfuric-acid-barrel", amount = 1 },
      { type = "item", name = Names.CASING, amount = 1 },
    }, recipe.ingredients)
    assert.is_true(recipe.hide_from_player_crafting)
    assert.are.equal(5, build()["recipe/ao-load-biter-grenade"].energy_required)
  end)

  it("spoil into the effect of the whole loadout", function()
    local item = build()["ammo/ao-biter-larva-acid-flame"]
    assert.are.equal(
      "ao-hatch-biter-acid-flame",
      item.spoil_to_trigger_result.trigger.action_delivery.source_effects[1].effect_id
    )
  end)

  it("show both badges, and the page of the larva with the first payload", function()
    local item = build()["ammo/ao-biter-larva-grenade-acid"]
    assert.are.equal(6, #item.icons)
    assert.are.equal("ao-biter-larva-grenade", item.factoriopedia_alternative)
    assert.are.equal("ao-loaded-biter", item.subgroup)
    assert.are.equal("014", item.order)
    assert.are.same({
      "ao-name.loaded-2",
      { "ao-species-capital.biter" },
      { "ao-payload.grenade" },
      { "ao-payload.acid" },
    }, item.localised_name)
  end)

  it("unlock every recipe of two payloads with Expand Orifices I", function()
    local by_name = build()
    local tech = by_name["technology/" .. Names.ORIFICES_TECH]
    assert.are.equal(50, #tech.effects)
    assert.are.same({ Names.MORE_TECH }, tech.prerequisites)
    assert.are.equal(750, tech.unit.count)
    assert.are.equal(30, tech.unit.time)
    assert.are.same(
      by_name["technology/" .. Names.MORE_TECH].unit.ingredients,
      tech.unit.ingredients
    )
  end)

  it("give each loading recipe to exactly one research", function()
    local by_name = build()
    local owners = {}
    for _, name in ipairs({ Names.ORDNANCE_TECH, Names.MORE_TECH, Names.ORIFICES_TECH }) do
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
    assert.are.equal(66, recipes)
    assert.are.equal(10, #by_name["technology/" .. Names.MORE_TECH].effects)
  end)

  it("build nothing with a payload that is left out", function()
    local by_name, loaded = build({ flame = true })
    assert.are.equal(50, #loaded)
    local exists = {}
    for _, record in ipairs(loaded) do
      exists[record.name] = true
      assert.is_nil(record.name:find("flame", 1, true))
    end
    for _, effect in ipairs(by_name["technology/" .. Names.ORIFICES_TECH].effects) do
      assert.is_table(by_name["recipe/" .. effect.recipe], effect.recipe)
    end
    for _, record in ipairs(loaded) do
      local alternative = by_name["ammo/" .. record.name].factoriopedia_alternative
      assert.is_true(alternative == nil or exists[alternative] == true, record.name)
    end
  end)

  it("need Ordnance loading when MOAR PAYLOADS does not exist", function()
    local by_name = build({ grenade = true, cluster = true, slowdown = true, flame = true, tesla = true })
    assert.is_nil(by_name["technology/" .. Names.MORE_TECH])
    local tech = by_name["technology/" .. Names.ORIFICES_TECH]
    assert.are.same({ Names.ORDNANCE_TECH }, tech.prerequisites)
    assert.are.equal(6, #tech.effects)
  end)

  it("build no Expand Orifices I with no recipe of two payloads", function()
    local by_name = build({ acid = true, poison = true, slowdown = true, flame = true, tesla = true })
    assert.is_nil(by_name["technology/" .. Names.ORIFICES_TECH])
  end)

  it("ward only the larvae with one payload", function()
    local _, loaded = build()
    local wardable = Ordnance.wardable(loaded)
    assert.are.equal(16, #wardable)
    for _, record in ipairs(wardable) do
      assert.are.equal(1, #record.loadout)
    end
    assert.are.same(loaded[1], wardable[1])
  end)
end)
```

The numbers come from the rule. With flame left out a species has 7
single loadouts, 3 × 4 with a blast payload and 6 pairs of gland
payloads: 25. With only explosive, acid and poison left, a species has
the pairs explosive-acid, explosive-poison and acid-poison: 3 for each
species.

These assertions count content. Find each by its number and change it:

| Place in `ordnance_spec.lua` | Now | Becomes | What it counts |
| --- | --- | --- | --- |
| near lines 552 and 688 | 16 | 66 | the records of the loaded larvae |
| the test of Task 2, "return a record for each loaded larva" | 16 | 66 | the same. Its last assertion becomes `loaded[66].name == "ao-spitter-larva-flame-tesla"` |
| the test "build no tesla larva when tesla ammo is left out" | 14 | 50 | the records with tesla left out |
| near line 634 | 14 | 54 | the records with grenade left out |

Two numbers stay. The 16 near line 184 counts the names that match a
pattern for one payload, so the test title gets "with one payload".
The 8 near line 635 counts the effects of MOAR PAYLOADS.

The counts of `stasis_spec.lua` and `cryo_spec.lua` do not change,
because `Stubs.loaded()` returns the larvae that a ward can hold. Add
one test to `stasis_spec.lua`: with the stub records, no prototype of
`Stasis.prototypes` has a name that holds `explosive-acid`. The test
near line 510 of that file passes the third return value of
`Ordnance.prototypes` to `Stasis.prototypes`. Wrap that value in
`Ordnance.wardable`.

In `spec/locale_spec.lua`, the test "names every prototype" passes the
records of `Ordnance.wardable` to `Stasis.prototypes`. The two
assertions by name of Task 3 go, because the prototypes now use both
patterns.

In `tests/ingame/content_test.lua`, the test of the loaded larvae
counts 66 with Space Age and 50 without, and checks one name of each
kind: `ao-biter-larva-explosive-acid` and `ao-spitter-larva-acid-flame`
in both modes, `ao-biter-larva-flame-tesla` only with Space Age. Add
"no larva with two payloads has a warded version": no item prototype
has the name `ao-warded-biter-larva-explosive-acid`.

`Helpers.loaded()` now also returns the larvae with two payloads, and
no ward holds those. Three tests read a warded item for each name of
`Stasis.lifecycle_names(Helpers.loaded())`: one in
`tests/ingame/stasis_test.lua` (near line 246) and two in
`tests/ingame/cryo_test.lua` (near lines 11 and 200). Each passes
`Helpers.wardable()`.

The helpers `fire`, `tamed_units` and `once_landed` are local to
`tests/ingame/launcher_test.lua`. Move them to
`tests/ingame/helpers.lua` as `Helpers.fire`, `Helpers.tamed_units`
and `Helpers.once_landed`, with the parameters that they have now.
Each reads the surface as the local `surface()` of that file does.
`launcher_test.lua` calls them through `Helpers`.

Add to `tests/ingame/loadout_test.lua`:

| Test | Set-up | Assertions |
| --- | --- | --- |
| a larva with two payloads lands with both landing blasts | Replace `Damage.live` with an empty function, as the slowdown landing test of `launcher_test.lua` does. A rock and a car within 3 tiles. Fire the projectile `ao-larva-projectile-biter-explosive-slowdown`, and read the result in the callback of `once_landed` | The rock lost health. The car has the sticker `ao-slow-sticker`. The entry of the new monster has `payloads = { "explosive", "slowdown" }` |
| a landing with no free spot sets off both payloads | The same projectile at a spot in water wider than `Balance.hatch_search_radius`. Replace `Damage.queue` with a function that records its arguments, as the test near line 356 of `launcher_test.lua` does | One call, with the payloads `{ "explosive", "slowdown" }` |
| a larva with two payloads spoils into a monster with both | Spill the item `ao-biter-larva-acid-flame` with `Helpers.spill` and spoil it with `Helpers.spoil`, as the test near line 90 of `ordnance_test.lua` does | The new monster is of the force `ao-tamed`, has `payloads = { "acid", "flame" }` and is in `storage.trails` |
| the monster does not share its loadout table with another | Two monsters from two items of the same larva | `storage.loaded[a].payloads ~= storage.loaded[b].payloads`, compared as tables by identity |
| Expand Orifices I unlocks the larvae with two payloads | A new force. Research `ao-ordnance-loading` and `ao-more-payloads` on it | The recipe `ao-load-biter-explosive-acid` is not enabled. After `ao-expand-orifices-1` it is enabled. `ao-load-biter-acid` was enabled before. Merge the force into `player` at the end |

Add to `tests/ingame/launcher_test.lua`: "the larva launcher fires a
larva with two payloads". It works as the test of that file that
inserts a larva rocket and waits for the shot, with the item
`ao-biter-larva-acid-poison`.

- [ ] **Step 2: Run the tests to see them fail**

Run: `BUSTED spec`, then `make ingame MODE=base`
Expected: FAIL. The first failure names the slot count.

- [ ] **Step 3: Give each species two slots, and build the research**

Write what the Interfaces block names.

- [ ] **Step 4: Add the placeholder text of the research**

In `locale/en/locale.cfg`. The key has no level, because the game shows
a technology with a level under the name without it.

```ini
[technology-name]
ao-expand-orifices=Expand Orifices

[technology-description]
ao-expand-orifices=Load a larva with two payloads. The second payload is sulfuric acid, a poison capsule, a slowdown capsule, flamethrower ammo or tesla ammo.
```

- [ ] **Step 5: Run all tests in both modes**

Run: `make check`
Expected: PASS.

- [ ] **Step 6: Check the result in the game**

Start the game with Space Age and with every research done. The
chamber shows 33 larvae in the row of each species, the single ones
first. A larva with two payloads shows two badges that do not
cover each other, and its name reads "Biter larva rocket (grenade,
acid)". Factoriopedia shows no page for a larva with two payloads or
for a warded loaded larva. If the machine has no display, say so in
the task report. The maintainer then checks it in the play test.

- [ ] **Step 7: Commit**

```bash
make format
git add core data.lua locale/en/locale.cfg spec tests/ingame
make stamp
git commit -m "feat: load a larva with two payloads after Expand Orifices I"
```

---

## Task 5: The docs

**Files:**

- Modify: `CHANGELOG.md`, `wiki/Loading-and-payloads.md`,
  `wiki/Wards.md`, `wiki/Feral-monsters.md`, `wiki/First-steps.md`,
  `wiki/Compatibility.md`, `docs/design.md`, `docs/architecture.md`

- [ ] **Step 1: Update the texts**

Read each fact from the code, not from this plan.

- `CHANGELOG.md`, under Unreleased. Added: the research Expand
  Orifices I and larvae with two payloads, with the rule for the second
  payload. Changed: the loaded larvae and their ward recipes have a tab
  of their own.
- `wiki/Loading-and-payloads.md`: a section on two payloads. It gives
  the rule for the second payload and the time that a recipe takes.
  The landing deals one blast for each payload. Both live effects run,
  and both death effects fire. The list has 33 larvae for each species
  with Space Age and 25 without.
- `wiki/Wards.md`: only a larva with one payload has a warded version.
  To move a larva with two payloads far, ship warded plain larvae and
  the payloads, and load them near the launcher.
- `wiki/Feral-monsters.md`: a monster with two payloads goes feral 2
  tiles further out, and turns unstable twice as fast. Read both
  numbers from `core/balance.lua` and `core/feral.lua`.
- `wiki/First-steps.md`: the table of researches names Expand
  Orifices I.
- `wiki/Compatibility.md`: one line. A tesla arc and a poison aura
  each reach a set number of targets. A building from
  another mod that has the type of a creature can take one of those
  places, and the effect then reaches fewer creatures.
- `docs/design.md`: the two ward sentences that call 1 of the spec
  names. "A stasis ward can hold any item in this table" and "Each
  lifecycle item has a warded version" except a larva with two
  payloads.
- `docs/architecture.md`: where it describes a loaded larva, its names
  or `Payloads.live`, describe the loadout, the labels module and the
  list.

`ROADMAP.md` does not change: its line names Expand Orifices I and II
together, and II is not built.

Run `/ste80-humanizer` in British English on the changed text.

- [ ] **Step 2: Run the text gates**

Run: `make text`
Expected: PASS.

- [ ] **Step 3: Commit**

```bash
git add CHANGELOG.md wiki docs/design.md docs/architecture.md
make stamp
git commit -m "docs: describe larvae with two payloads"
```

The controller pushes the branch and opens the PR, with the title
`feat: load larvae with two payloads`. The PR description lists the
decisions of "Decisions the plan makes".

## Spec coverage

| Spec item of PR 3 | Task |
| --- | --- |
| `Payloads.loadouts`, the slot rule and `slots` for each species | 2, 4 |
| The names, the effect IDs and both decoders for a loadout | 2 |
| `Payloads.live` as a list, and `Payloads.has_live` | 1 |
| The landing and the spoil handler carry the whole loadout. One landing blast for each payload (call 9) | 2, 4 |
| The live pass runs every live effect | 1 |
| `feral.max_payloads` is 2 | 1 |
| One loading recipe for each loaded larva, 5 s for each payload | 4 |
| Expand Orifices I, and each recipe in exactly one research | 2, 4 |
| The data stage leaves out what does not exist | 2, 4 |
| Built names and the locale test | 3 |
| Two badges | 2, 4 |
| The tab, its rows and the explicit `order` | 3 |
| Wards only for a larva with one payload (call 1) | 4 |
| `factoriopedia_alternative` (call 1) | 3, 4 |
| A 1.0 save loads | 1, 2 |
| The wiki, the changelog and the two ward sentences of `docs/design.md` | 5 |

Already on `main`: `hide_from_player_crafting` on each loading recipe.

PR 4 brings the rest, by the spec's delivery order: the atomic payload,
the fallout, the atomic queue and Nuclear payload. It also brings the
light and the sticker of an atomic monster.
