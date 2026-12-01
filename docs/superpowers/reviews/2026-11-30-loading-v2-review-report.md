# Loading for version 2: EGM review

Target: `docs/superpowers/specs/2026-11-30-loading-v2-design.md`.
Reviewers: zoom out, comprehension, design critic and codebase details.

## Round 1

One reviewer found two Blockers:

- The spec called a nest a creature, but no vanilla nest has the
  `breaths-air` flag. So tesla and fallout would skip nests, against the
  spec's own terms. Fixed: a nest is a building, as in 1.0, and the
  choice is call 2 for the maintainer.
- The spec built the look-alikes in `data.lua`. The code builds them in
  `data-final-fixes.lua`, and a test checks that. Fixed in "Prototypes"
  and "Architecture".

The Majors, all fixed:

- **The atomic slowdown.** The live pass renewed a sticker, but the pass
  has no fixed period. Fixed: one sticker for 24 hours when the monster
  appears. The atomic payload has no live effect.
- **Slowdown did not fit a hit.** `Damage.hit` stops without a damage
  type and picks targets by class. Fixed: `Damage.slow`, a path of its
  own with a search by mobile types.
- **Hidden payloads.** Fallout and the cluster's small blasts sat in the
  table that makes items. Fixed: `Payloads.EFFECTS`.
- **The cluster.** The text said "grenade detonations" with other
  numbers, and gave no positions. Fixed: `cluster_blast` and six fixed
  angles.
- **The acid sticker.** The vanilla sticker already slows vehicles.
  Fixed: acid keeps it, and only the mobile set grows.
- **Tesla.** "Nearest" needs an unlimited search and a sort. Its 6-tile
  arc also reached a player before the monster went feral. Fixed: up to
  N creatures in 3 tiles.
- **Budgets.** No time target for the live pass, no budget for atomic
  blasts, no analysis for the fallout. Fixed: goal 7, two probe rows,
  `atomic_batch` and the section "Budgets".
- **Other mods and modes.** Nothing said how the code learns that tesla
  exists. Fixed: `data.lua` passes the payload items that exist, and the
  lookup tables cover every loadout.
- **Names.** Only the item name had a form for two payloads. Fixed: a
  table for the recipe, both effect IDs and the projectile, and the
  spoil path.
- **Locale.** One of six name families was covered. Fixed: built names
  for all of them, and the change to the locale test.
- **`Payloads.live`.** A list is always true in Lua, so every monster
  would join the live pass. Fixed: `Payloads.has_live`.
- **Technologies.** The ward recipes of the new larvae had no
  technology. Fixed: they unlock with their payload. The PR order now
  follows the research tree.
- **The tab.** No names, no order and no rule for the warded items.
  Fixed in "Proposals" and "Prototypes".
- **Wards.** The default contradicts a sentence in `docs/design.md`, and
  goal 3 rested on it. Fixed: goal 3 counts loaded larvae only, and call
  1 names the sentence.
- **The atomic death.** It leaves the rule that the script deals payload
  damage. Fixed: recorded as the one exception, with a small fallback
  and the case of a missing prototype.
- **Alternatives.** The agent's calls had no rejected alternatives.
  Fixed: a table.
- **Clarity.** Two meanings of "blast", undefined ward terms, counts
  with no derivation, numbers missing from the balance table, and calls
  that change 1.0 listed as proposals. Fixed throughout. A probe row for
  a recipe with five ingredients is gone: the slice needs four.

Every count in the spec passed the reviewers' own arithmetic.

## Round 2

The same four reviewers read the new text. They marked 63 of the 68
round 1 findings fixed and 5 partly fixed. One reviewer found a new
Blocker:

- The check for payload items read `data.raw.item`. Eight of the nine
  payload items are `ammo` or `capsule`, and the base game makes the acid
  barrel in a later stage. The check would have left out every loaded
  larva. Fixed: the check reads every item type and never leaves out the
  barrel.

The new Majors, all fixed:

- **The atomic budget.** Waiting atomic detonations would have stayed at
  the head of the queue and held every other death effect. Fixed: a
  queue of their own. The probe now times ten blasts in a row over their
  whole life, not five in one tick.
- **Ward recipes.** Round 1 moved the ward recipes of new larvae to the
  payload's technology. That gave one family two rules, tied `Stasis` to
  the loading technologies, and showed ward recipes to a force with no
  ward. Fixed: back to the version 1 rule, with the cost in "Risks".
- **Ward subgroups.** The naming rule gave one subgroup for two ward
  kinds. Fixed: the three names are in the spec.
- **Nuclear research packs.** The vanilla Atomic bomb research has other
  packs in each mode. Fixed: both lists are in the table.
- **Built names.** "Biter larva rocket" and "Warded biter larva rocket"
  need the species in two forms. Fixed: two species sections and one
  pattern for each family of names.
- **The live pass.** The spec said the pass has no period and also used
  its period. Fixed: 60 ticks and 5 monsters a tick, and what happens
  above 300 monsters.
- **Counts in Risks.** Tesla has eight recipes for two payloads, not
  seven, and one count was for two species. Fixed.

Smaller fixes: the atomic sticker has no picture and the longest
duration, not 24 hours. The stickers no longer depend on a vanilla
prototype. The grenade shows the landing look-alike. The flame copy
clears its pollution. The slowdown burst has a target limit.

## Round 3

A short check by the same four reviewers. Three found no new Blocker or
Major. They confirmed every round 2 fix and every count. One found two
Majors that came from the round 2 fixes, each fixed with a few sentences:

- The landing look-alike plays the larva landing sound, so a grenade
  would have sounded like a landing. Fixed: a second copy of
  `grenade-explosion` that keeps the vanilla sound.
- Only a death put an atomic detonation in the atomic queue. An atomic
  larva that lands in water takes another path. Fixed: `Damage.queue`
  routes both, and the spec names the field for the gap.

The review stops here, because these two fixes are small edits. The
maintainer reads the spec next. A further round can follow the
maintainer's changes.
