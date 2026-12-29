# Abominable Ordnance: loading for version 2

Date: 2026-11-30. Status: draft after three rounds of EGM review (the
Elephant-Goldfish Model). It waits for the maintainer's approval.

The maintainer made the decisions in "Answers" in a brainstorm with the
agent on 2026-11-30. The agent wrote this spec from them. The review
report is [here](../reviews/2026-11-30-loading-v2-review-report.md).

"Answers" lists the maintainer's decisions. "Proposals" lists the agent's
own calls. "Calls for the maintainer" lists the calls that change how the
game feels, each with the maintainer's decision.

## Purpose

Design version 1 loads a larva with one of three payloads. Design version
2 adds six payloads and lets a monster carry more than one. This is the
first slice of design version 2. It keeps the two species of version 1,
biters and spitters, and adds no building.

The maintainer set one limit: the item lists must stay short. Take a free
choice of payloads: any payloads in any slot, the same payload more than
once, and at most one atomic bomb. With Space Age that gives 53 loaded
larvae for a species with two slots and 209 for a species with three. So
this slice also sets the rule that keeps the count low.

Goals:

1. The loading chamber loads six more payloads: grenade, cluster grenade,
   slowdown capsule, flamethrower ammo, atomic bomb and, with Space Age,
   tesla ammo.
2. After the research Expand Orifices I, the loading chamber makes larvae
   with two payloads.
3. A species with two slots has at most 39 loaded larvae.
4. Each new payload hurts the targets that the maintainer decided, at the
   landing and at the death.
5. The live effects of a monster run side by side. Its death effects fire
   together.
6. Each species has its own rows of loaded larvae, in a fixed order.
7. The live pass stays within 1 ms a tick with 300 loaded monsters, the
   target of the poison aura spec. The pass visits 5 monsters a tick, so
   with 300 monsters each has its turn once in 60 ticks.
8. Everything works with and without Space Age, in multiplayer and with
   other mods. Tesla ammo needs Space Age.

## Terms

The earlier specs define most terms:
[ordnance](2026-11-14-ordnance-design.md),
[payload damage](2026-11-15-payload-damage-design.md),
[poison aura](2026-11-17-poison-aura-design.md),
[feral](2026-11-14-feral-design.md),
[stasis ward](2026-11-15-stasis-design.md) and
[cryo ward](2026-11-15-cryo-ward-design.md). The short versions:

- **Tamed force.** The force of every loaded monster. It is not the
  player's force, and the two have a cease-fire. A monster that goes
  feral moves to the feral force.
- **Casing.** The larva rocket casing, an ingredient of every loading
  recipe.
- **Landing blast.** The hit that a loaded larva deals where it lands,
  before its monster appears: 35 damage in 3.5 tiles (`Balance.blast`).
- **Effect ID.** The name of a script trigger. A loaded larva has two:
  `ao-hatch-…` when it spoils and `ao-land-…` when it lands.
- **Look-alike.** A copy of a vanilla effect prototype that shows the
  same picture but deals no damage of its own.
- **Hazard.** A long-lasting damage area in `storage`, such as a poison
  cloud. A batched pass deals its hits within a budget for each tick.
- **Detonation.** One death effect that waits in the detonation queue.
- **Live pass.** The batched pass that runs the live effects. The code
  calls it the trail pass.
- **Organic.** An entity whose prototype has the `breaths-air` flag.
- **Ward kind.** The stasis ward, and with Space Age also the cryo ward.
  Each kind gives an item a warded version, with a pack and an unpack
  recipe.
- **Both modes.** The game with and without Space Age.

New terms:

- **Blast payload.** Explosive rocket, grenade, cluster grenade and
  atomic bomb. The list defines the term.
- **Gland payload.** Sulfuric acid, poison capsule, slowdown capsule,
  flamethrower ammo and tesla ammo. Only a gland payload fits a slot from
  Expand Orifices. The words "blast" and "gland" are placeholders. The
  maintainer writes the names that players see.
- **Loadout.** The set of payloads in one loaded larva. The spec writes a
  loadout in the order of the payload table in "Game content", and "the
  first payload" means the first in that order.
- **Plant.** An organic whose prototype type is `tree` or `plant`.
- **Creature.** An organic that is not a plant: a unit, a character, a
  worm, a pentapod body or a demolisher. A nest is not a creature,
  because no vanilla nest has the `breaths-air` flag. A nest is a
  building, as in version 1.
- **Mobile target.** An entity of type `unit`, `character`,
  `spider-unit`, `car` or `spider-vehicle`. A tank is a `car`. Version 1
  counted only units and characters.
- **Not mobile targets.** Trains, demolishers and flying robots stay
  out on purpose. A train on its rails and a demolisher are too large to
  stop. A sticker on each robot costs too much.

## Facts found during design

The agent checked these in the code on `main`, with `make api`, and in
the vanilla 2.1.25 data:

- Version 1 makes one `ammo` item, one `artillery-projectile` and one
  loading recipe for each species and payload, in the subgroup `ammo`.
  `Stasis` adds a warded item for each ward kind, with a pack and an
  unpack recipe.
- A loaded larva must be an item of its own. A machine cannot write tags
  on its products, so one tagged item for each species does not work. A
  `furnace` picks its recipe from its input, but its
  `source_inventory_size` is "not more than 1", so a chamber without a
  recipe picker does not work either.
- `storage.loaded[unit_number].payloads` is already a list of payload
  names. `Payloads.on_death` and `Damage.queue` take a list.
- `Payloads.live` returns only the first live effect. Three callers read
  it: `load_monster` in `control.lua`, `rebuild_trails` in
  `shell/setup.lua` and `Damage.live`.
- `Feral.radius` adds `Balance.feral.per_payload` (2 tiles) for each
  payload after the first. `Feral.unstable_chance` multiplies the chance
  for each minute by the number of payloads. `Balance.feral.max_payloads`
  is 1. The smallest feral radius is 5 tiles.
- `Damage.hit` returns before it reads any target when the payload has no
  damage type. It gives a sticker only after it dealt damage.
  `Damage.targets` passes its `limit` to the search before it filters by
  class.
- `data-final-fixes.lua` builds the look-alikes from vanilla sources, and
  a test checks that `data.lua` does not.
- `puddle()` in `core/prototypes/ordnance.lua` already copies a vanilla
  `fire` entity with no damage, no `spawn_entity` and a set lifetime. The
  acid puddles show that such a copy does not spread.
- The vanilla payload items are `grenade`, `cluster-grenade`,
  `slowdown-capsule`, `flamethrower-ammo`, `atomic-bomb` and, in Space
  Age, `tesla-ammo`.
- The vanilla grenade deals 35 `explosion` damage in 6.5 tiles. A cluster
  grenade throws 7 grenades about 4 tiles from its centre, at random.
- The vanilla `slowdown-sticker` lasts 30 s, has
  `target_movement_modifier` 0.25 and has no vehicle modifier. The
  vanilla `acid-sticker-big` already has vehicle modifiers. Vehicles get
  no acid slowdown today only because `MOBILE` in `shell/damage.lua`
  holds units and characters.
- The vanilla `fire-flame` deals `fire` damage in each tick to every
  force. Its `spawn_entity` sets trees alight with `fire-flame-on-tree`,
  which spreads.
- The vanilla `atomic-rocket` is a `projectile`. It deals 400 `explosion`
  damage at its target, and nested area effects reach 35 tiles. It also
  destroys cliffs and decoratives, changes tiles, shakes the camera and
  plays a sound.
- Tesla ammo deals `electric` damage through a chain trigger and the beam
  `chain-tesla-gun-beam-start`. The damage type `electric` exists in both
  modes.
- `Common.item` gives each item an alphabetical `order`.
- `spec/locale_spec.lua` asserts a `locale.cfg` key for every item,
  recipe, projectile, technology and subgroup that the builders return.

The probe in "Delivery" must confirm the facts in this table. Each has a
fallback:

| Fact to confirm | Fallback |
| --- | --- |
| A script can create `fire-flame-on-tree` on a tree, and the fire then spreads by the vanilla rules | The fire burst deals its hits to the trees and sets none alight |
| A script can create `atomic-rocket` at a position for the tamed force and for the feral force. Its blast hurts natives, players, the monsters of its own force and rocks, also with friendly fire off | The vanilla `nuke-explosion` as a picture, and one script hit with the `atomic_fallback` numbers, the classes of `explosive` and `explosion` damage |
| Ten atomic blasts on ten ticks in a row add at most 5 ms to the mean update time, measured until the last blast's effects end | `atomic.gap` rises until the mean is below 5 ms. The probe failed, and the maintainer chose 30. In the play test of 2026-12-29 the maintainer chose 1 and accepted the cost |
| The mod's slow sticker slows a car, a tank, a spider-vehicle and a spider-unit | Slow only the mobile targets that the probe shows slower. Record the rest in Risks |
| A second sticker of the same prototype on one target renews the first and adds no entity | The slow aura skips a target that already has the sticker |
| A sticker with the longest duration that the field takes (4 294 967 295 ticks) keeps a unit slow, and shows no picture when it has none | Renew a shorter sticker in the feral batch check, which already visits every loaded monster |
| `rendering.draw_light` with an entity target follows the unit and ends with it | Draw the light again in the feral batch check |
| A look-alike beam with no action, made by a script between two entities, shows the arc and deals no damage | Show a small look-alike explosion on each target |
| An `ammo` item in a subgroup of the mod's own tab still loads into the larva launcher by inserter and by hand | Keep the subgroup `ammo` and give the larvae an `order` that groups them |
| With 300 monsters that each carry two gland payloads, the live pass costs at most 1 ms a tick. The probe measures poison with tesla at a nest, and flame with slowdown in a forest | Lower `max_targets` of the auras, then lengthen the pass period |
| A `fire` look-alike with no damage and no pollution costs no time in each tick | Draw the flame with `rendering.draw_animation` |
| An item with `factoriopedia_alternative` shows the page of the item that the field names, and has no page of its own | Give the item `hidden_in_factoriopedia` |

## Answers

The maintainer decided these on 2026-11-30:

- **Loading comes first in version 2.** The new payloads and Expand
  Orifices share one spec.
- **Fewer loadouts by rule.** The first slot takes any payload. A slot
  from Expand Orifices takes a gland payload only. No loadout holds the
  same payload twice.
- **Expand Orifices II moves to the pentapod slice.** No species in this
  slice has three slots, so the research would do nothing here.
- **What each new payload hurts.** The rules apply to the landing blast,
  the live effect and the death effect:

| Payload | Hurts | Damage type |
| --- | --- | --- |
| Grenade, cluster grenade | Everything, rocks included, like the explosive rocket | `explosion` |
| Slowdown capsule | It slows what moves: natives, players, tamed monsters and vehicles. It deals no damage | none |
| Flamethrower ammo | Everything except rocks. The fire burst sets trees alight. The fire trail does not spread | `fire` |
| Tesla ammo | Creatures only: natives, players, tamed monsters | `electric` |
| Atomic bomb | Everything, rocks included. Its fallout lingers for a few minutes and hurts living things only | `explosion`, then the fallout's own type |

"Natives" and "living things" in this table do not include nests. The
maintainer decided that in call 2.

The rule "one atomic bomb per monster" from `docs/design.md` needs no
code: a blast payload goes only in the first slot.

## Approaches

The agent showed the maintainer three ways to keep the lists short, in
the brainstorm of 2026-11-30. That brainstorm has no record other than
this spec. The maintainer chose the first. The counts
are for a species with two slots, with Space Age.

| Approach | Loaded larvae | Trade-off |
| --- | --- | --- |
| **Fewer loadouts by rule (chosen)** | 39 | No script and no new screen. No double explosive rocket, and no explosive rocket with a grenade |
| Every loadout, shown only after the player designs it on a new screen | 53 | Full freedom. A new screen, state for each force, and about 890 loaded larvae in the prototypes at the end of version 2 |
| Every loadout, always visible, in the mod's own tab | 53 | The least work. A wall of icons, against the limit in "Purpose" |

"About 890" counts the species and hybrids that `docs/design.md` plans
for version 2: five kinds with two slots (biter, spitter, worm, Crawling
worm, Spitworm) and three with three slots (pentapod, Skitterpod,
Spitpod). That is 5 × 53 + 3 × 209 = 892.

## Alternatives considered

The agent weighed these for its own calls:

| Choice | Rejected alternative | Why rejected |
| --- | --- | --- |
| One item for each loadout | One `item-with-tags` for each species | A machine cannot write tags on its products, and tagged items do not stack |
| One loading recipe for each loaded larva | A recipe that adds a gland payload to a loaded larva | A loadout of two gland payloads would then have two recipes, and the picker would no longer match the item list |
| A tab of the mod's own | An `order` string inside the vanilla `ammo` subgroup | 78 larvae would sit between the vanilla ammo in the combat tab |
| The atomic blast from the vanilla `atomic-rocket` | Script hits and a look-alike, as for the other payloads | The vanilla blast already hurts every force and rocks, so it matches the rule. It also brings the ground effects and the sound. This is the one exception to the rule that the script deals payload damage. If the probe fails, the script deals it |
| An own damage type for the fallout | `poison` damage | Poison resistance would then decide who survives a nuclear fallout, and other mods give that resistance for other reasons |
| One lasting sticker on an atomic monster | A sticker that the live pass renews | With more than 300 monsters in the pass, a monster's turn comes later than 60 ticks, so a short sticker leaves gaps. It would also put a monster with no live effect in the live pass |
| One lasting sticker on an atomic monster | A slower copy of each unit prototype | Loaded monsters stay plain vanilla units until design version 3 |
| The cluster as seven small detonations | One large hit | The cluster's look is a scatter. The detonation queue already spreads the cost |
| A shell function of its own for slowing | A hit with zero damage through `Damage.hit` | A hit picks its targets by class, picks an attacker and gives kill credit. Slowing needs none of these and a different target set |
| Effect-only rules in their own table | Hidden entries in `Payloads.ALL` | Every loop over `Payloads.ALL` makes items, so each would need a filter |
| "Up to N creatures in the radius" for tesla | The nearest N creatures | The nearest needs an unlimited search and a sort on each visit. The poison aura needed the limit to reach its time target |
| Stasis ward and Cryo ward unlock every ward recipe, as in version 1 | The ward recipes of a loaded larva unlock with its payload | One family of recipes would have two rules, and `Stasis` would have to know the loading technologies. A force with More payloads and no ward would see ward recipes |
| A queue of its own for atomic detonations | A limit inside the one queue | Waiting atomic detonations would stay at the head of the queue and hold every other death effect behind them |
| A look-alike of `grenade-explosion` for the grenade and the cluster | The vanilla `grenade-explosion` as it is | Another mod can give the vanilla explosion an effect that hurts. Version 1 copies it for the landing for the same reason |
| A second look-alike of `grenade-explosion` | The landing look-alike of version 1 | That copy plays the larva landing sound. A grenade must sound like a grenade |

## Proposals

The agent made these calls:

- **Loadouts come from one pure function.** `Payloads.loadouts(slots)`
  returns every allowed loadout as a list of payload names, in the order
  of the payload table. It takes no fact from the game. The lookup tables
  for names and effect IDs cover every loadout of every payload, so the
  runtime needs no list of what exists.
- **The data stage leaves out what does not exist.** `data.lua` passes
  the set of payloads to leave out, and the set of vanilla technologies
  that exist. A payload is left out when its item exists in no item
  table of `data.raw`. The payload items have the types `ammo` and
  `capsule`, so the check reads every item type, as
  `data-final-fixes.lua` does for entities. The acid barrel is never
  left out: the base game makes barrel items in its `data-updates`
  stage, after this check, and version 1 does not check it either.

  The builders make a loaded larva only when none of its payloads is left
  out, and pass the same list to `Stasis`. So tesla has no larva without
  Space Age, and a mod that removes a payload item before this mod loads
  removes only its larvae. A technology drops a prerequisite that does
  not exist, and a technology with no recipe is left out.
- **Each species has a slot count.** `core/species.lua` gives biters and
  spitters `slots = 2`.
- **Names keep the version 1 form.** A loadout's key is its payload
  names joined by a hyphen. No payload name has a hyphen. With `<key>`
  for that, the names are:

  | Thing | Name |
  | --- | --- |
  | Loaded larva (item) | `ao-<species>-larva-<key>` |
  | Loading recipe | `ao-load-<species>-<key>` |
  | Effect ID when it spoils | `ao-hatch-<species>-<key>` |
  | Effect ID when it lands | `ao-land-<species>-<key>` |
  | Projectile | as now, with `<key>` for the payload name |

  The version 1 names do not change, so a 1.0 save keeps its larvae.
- **One loading recipe for each loaded larva.** The larva, each payload
  and one casing go into the loading chamber together: four ingredients
  at most. No loading recipe takes a loaded larva.
- **Loading time grows with the payloads.** A recipe takes
  `Balance.load.time` (5 s) for each payload.
- **One landing blast for each payload.** Each uses its payload's targets
  and damage type, with the version 1 amount and radius. A slowdown
  payload slows in that radius and deals no damage. A flame landing sets
  no tree alight.
- **A spoiled larva carries its whole loadout.** The spoil handler and
  the landing both give the loadout to `load_monster`, which records
  every payload.
- **The live pass runs every live effect.** `Payloads.live` returns a
  list of all live effects of a monster, empty when it has none. Each
  entry has a `kind`: `hit`, `slow` or `arc`. A new function
  `Payloads.has_live` tells the callers if a monster joins the live
  pass, because an empty list is true in Lua.
- **Slowing has its own path.** `Damage.slow` in `shell/damage.lua` puts
  a sticker on the mobile targets in a radius. Its search filters by the
  mobile types, so its limit counts only mobile targets. It deals no
  damage, picks no attacker and gives no kill credit. The slowdown
  payload hurts no class: `Payloads.hits("slowdown", class)` is false
  for every class.
- **Slowdown gets a sticker of the mod's own.** `data.lua` builds it
  from the balance numbers, with vehicle modifiers, and copies the
  picture of the vanilla `slowdown-sticker` when that exists. So the
  payload still slows when another mod removed the vanilla sticker. Acid
  keeps the vanilla `acid-sticker-big`, which already slows vehicles.
- **Flame is a trail and a burst.** The trail drops a look-alike flame
  and deals one hit, as the acid trail does. The look-alike lasts
  `Balance.acid_trail_ticks` (60 ticks), the shortest time between two
  visits of the live pass. The copy clears the pollution of the vanilla
  flame.

  The burst spreads five look-alike
  flames at the fixed offsets of the acid pool and adds a hazard. It
  also sets trees alight: the first `flame.trees` trees that the search
  in its radius returns. The tree fire belongs to the monster's force, so
  that force gets its kills.
- **Tesla arcs to creatures in reach.** The live effect hits up to
  `arc.max_targets` creatures in its radius and shows a look-alike beam
  to each. The radius is 3 tiles, below the smallest feral radius, as
  the poison aura's is. The death hits up to `tesla.max_targets`
  creatures once.
- **The cluster makes seven small detonations.** The cluster detonation
  adds seven `cluster_blast` detonations to the queue. One is at the
  death spot. Six are on a ring of `cluster.ring` tiles, at 0°, 60°,
  120°, 180°, 240° and 300°. The offsets never change, and no random
  number sets them. A `cluster_blast` deals one hit and scatters no
  further.
- **Effect-only rules have their own table.** `Payloads.EFFECTS` holds
  `cluster_blast` and `fallout`: their targets, damage type and numbers.
  `Payloads.hits`, `damage_type`, `numbers` and `sticker` read both
  tables. `Payloads.ALL` stays the nine payloads that a larva can carry.
- **The atomic death uses the vanilla rocket.** The detonation creates
  `atomic-rocket` at the death spot for the monster's force, tamed or
  feral. Its target is the death spot, and its speed lands it at once.
  Then it adds the fallout hazard. If the prototype does not
  exist, the detonation uses the fallback of the probe table.
- **Atomic detonations have their own queue.** `Damage.queue` puts an
  atomic detonation in `storage.atomic_detonations`, for a death and
  for a landing with no free spot. The pass runs one of them every
  `atomic.gap` ticks, and keeps the tick of the last one in
  `storage.atomic_last_tick`. So waiting atomic detonations never hold
  the other death effects.
- **The fallout has its own damage type.** `ao-fallout` is a damage type
  that nothing resists.
- **The atomic monster glows and walks slowly.** `load_monster` draws one
  light on the monster and gives it one sticker of the mod's own, with
  no picture and the longest duration that the field takes. Both end
  with the monster. The atomic payload has no live effect and stays out
  of the live pass.
- **Plants and creatures replace organics.** `Damage.class_of` returns
  `creature`, `plant`, `rock` or `building`. The table in "Game content"
  gives each payload's classes.
- **Research follows the tree in `docs/design.md`.** Four technologies
  own the loading recipes: Ordnance loading (version 1), More payloads,
  Expand Orifices I and Nuclear payload. They form a chain, so each
  recipe belongs to exactly one. Tesla needs no technology of its own: a
  recipe with tesla ammo is of no use until the force can make tesla
  ammo.
- **Ward recipes stay with the wards.** The technologies Stasis ward and
  Cryo ward give the pack and unpack recipes of every larva with one
  payload, as in version 1. "Risks" gives the cost.
- **Names in the game are built, not listed.** The data stage sets
  `localised_name` on each loaded larva, its projectile, its loading
  recipe, its warded versions and their pack and unpack recipes. A new
  locale section `[ao-name]` holds one pattern for each family of names
  and number of payloads, such as `loaded-1`, `loaded-2`, `load-1`,
  `warded-1` and `unward-1`. The sections `[ao-species]` and
  `[ao-species-capital]` hold each species in lower case and with a
  capital, because "Biter larva rocket" and "Warded biter larva rocket"
  need both. `[ao-payload]` holds the payload labels.

  Each loaded larva
  carries its species and its loadout as data, so that `Stasis` can
  build the names of its warded versions. The version 1 names read the
  same as before. The locale test checks the pattern key of a prototype
  that has `localised_name`, and gets an entry for item groups.
- **Two badges.** `Graphics.loaded_larva` takes a loadout. The icon of a
  larva with two payloads shows the first payload's badge at the bottom
  right, as now, and the second at the bottom left.
- **A tab of the mod's own.** A new item group `ao-loaded-larvae` holds
  the loaded larvae and their warded versions, with their recipes. Each
  species has one row for its loaded larvae and one row for each ward
  kind: `ao-loaded-<species>`, `ao-warded-loaded-<species>` and
  `ao-cryo-warded-loaded-<species>`. The rows follow the order of
  `Species.ALL`, and within a species the order above.

  An explicit
  `order` lists the single loadouts first, then the double ones, each in
  the order of the payload table. The other items of the mod stay where
  they are.
- **Feral numbers stay.** `Balance.feral.max_payloads` becomes 2. The
  code already adds 2 tiles to the feral radius for the second payload
  and doubles the unstable chance for each minute.

## Calls for the maintainer

The maintainer decided each call on 2026-12-01, in a talk with the
agent. Each decision is the default that the agent proposed. Call 1 also
got the two rules that hide the larvae.

1. **Wards for larvae with two payloads.** Decided: none. Only larvae
   with one payload get warded versions, as in 1.0. To move a larva
   with two payloads far, the player ships warded plain larvae and the
   payloads, and loads them near the launcher.

   This decision changes two
   sentences in `docs/design.md`: "Each lifecycle item has a warded
   version" and "A stasis ward can hold any item in this table". The
   items for one species:

   | Option | With Space Age | Without |
   | --- | --- | --- |
   | Wards for larvae with one payload only (decided) | 39 loaded + 18 warded = 57 | 30 loaded + 8 warded = 38 |
   | Wards for every loaded larva | 39 loaded + 78 warded = 117 | 30 loaded + 30 warded = 60 |

   With Space Age, a species has two ward kinds. Without it, one.

   The maintainer also wants the larvae out of the way in the lists:

   - Each loading recipe has `hide_from_player_crafting`. The player's
     crafting screen then does not show it. A player cannot load by hand
     in version 1 either, because only the loading chamber has the
     recipe category.
   - In Factoriopedia, a larva with two payloads shows the page of the
     larva with its first payload, and a warded larva shows the page of
     its larva. The field is `factoriopedia_alternative`. Which page a
     larva points to is the agent's call.
   - The ward recipes stay on the crafting screen. Version 1 lets a
     player pack and unpack by hand, and the wiki says so. To hide them
     would take that away. This is the agent's call.

   The maintainer parked one more idea for the ward slice: a chest or a
   wagon that stops spoiling, so that no larva needs a warded version.
2. **Nests do not count as living things.** Decided: tesla and fallout do not
   hurt a nest, as poison does not in 1.0. The game gives a nest no
   `breaths-air` flag. The other choice counts every nest as a creature.
   Then poison hurts nests too, which changes 1.0.
3. **Acid slows vehicles and pentapods.** Decided: yes. Acid pools and
   slowdown then slow the same mobile targets. In 1.0 an acid pool slows
   only units and characters.
4. **Acid keeps hurting plants.** Decided: yes, as in 1.0.
5. **Live effects reach the player.** Decided: a tamed monster's
   slowdown aura and tesla arc reach a player who comes within their
   radius, as the poison aura does in 1.0. Both radii are below the feral
   radius, so a monster mostly goes feral before a player on foot is in
   reach. The feral scan runs every 30 ticks and counts only a player
   with a character. So a tame monster can slow a parked car inside its
   radius and stay tame.
6. **The fire burst sets trees alight.** Decided: at most `flame.trees`
   (10) trees for each burst. The vanilla tree fire then spreads by its
   own rules, so one burst in a forest can burn a large area.
7. **Fallout.** Decided: 3 minutes, in 12 tiles, and it kills trees. A
   feral atomic monster near a base then leaves a dead zone for that
   time.
8. **The atomic blast changes the ground.** Decided: yes, as the vanilla
   bomb does. It destroys cliffs and leaves scorched tiles.
9. **The landing of a larva with two payloads.** Decided: two landing
   blasts, one for each payload, each with the version 1 amount.
10. **Names.** The item, recipe and technology names in this slice are
    plain placeholders, such as "Biter larva rocket (explosive, acid)".
    The maintainer writes the final names and the descriptions. The
    description of Ordnance loading, which lists the three version 1
    payloads, stays as the maintainer wrote it. Decided: the build
    uses the placeholders, and the maintainer replaces them before the
    release PR.

## Game content

### Payloads

`Payloads.ALL` holds these nine, in this order:

| Name | Item | Kind | Mode |
| --- | --- | --- | --- |
| `explosive` | `explosive-rocket` | blast | both |
| `grenade` | `grenade` | blast | both |
| `cluster` | `cluster-grenade` | blast | both |
| `atomic` | `atomic-bomb` | blast | both |
| `acid` | `sulfuric-acid-barrel` | gland | both |
| `poison` | `poison-capsule` | gland | both |
| `slowdown` | `slowdown-capsule` | gland | both |
| `flame` | `flamethrower-ammo` | gland | both |
| `tesla` | `tesla-ammo` | gland | Space Age |

A loadout is one payload, or one payload and a gland payload that comes
later in the order. This gives:

| | With Space Age | Without |
| --- | --- | --- |
| One payload | 9 | 8 |
| A blast payload and a gland payload | 4 × 5 = 20 | 4 × 4 = 16 |
| Two gland payloads | 10 | 6 |
| Loaded larvae for each species | 39 | 30 |

With two species, the mod then has 78 loaded larvae with Space Age and
60 without. Version 1 has 6. Each loaded larva has one item, one
projectile and one recipe.

### What each payload and effect hurts

| Name | Creature | Plant | Rock | Building | Damage type |
| --- | --- | --- | --- | --- | --- |
| `explosive`, `grenade`, `cluster`, `cluster_blast` | yes | yes | yes | yes | `explosion` |
| `atomic` (the vanilla blast) | yes | yes | yes | yes | as vanilla |
| `fallout` | yes | yes | no | no | `ao-fallout` |
| `acid`, `flame` | yes | yes | no | yes | `acid`, `fire` |
| `poison` | yes | yes | no | no | `poison` |
| `tesla` | yes | no | no | no | `electric` |
| `slowdown` | no | no | no | no | none. It slows mobile targets |

The landing blast of an atomic payload uses the classes and the damage
type of `explosive`.

### Numbers

All numbers go in `core/balance.lua`. A name that starts with `atomic.`
or `feral.` and the three research rows are tables of `Balance` itself.
Every other row is in `Balance.payload_damage`. The play test starts
from these values. A hazard deals its damage once in each
`hazard_interval` (30 ticks).

| Number | Value | Notes |
| --- | --- | --- |
| `grenade` | 60 damage, 6.5 tiles | One hit on death |
| `cluster` | `ring` 4 tiles | Seven detonations |
| `cluster_blast` | 35 damage, 6.5 tiles | One hit for each of the seven |
| `fallout` | 20 damage, 12 tiles, 10 800 ticks | A hazard |
| `atomic_fallback` | 400 damage, 12 tiles | Only if the probe fails |
| `atomic.gap` | 1 | Ticks between two atomic detonations |
| `slowdown` | 9 tiles, `max_targets` 50 | The burst on death |
| `slow_aura` | 4 tiles, 8 targets | The live effect |
| `flame` | 15 damage, 3 tiles, 600 ticks, `trees` 10 | The burst hazard |
| `fire_trail` | 8 damage, 1 tile | One hit for each flame |
| `tesla` | 120 damage, 8 tiles, `max_targets` 10 | One hit on death |
| `arc` | 12 damage, 3 tiles, `max_targets` 3 | The live effect |
| `slow_sticker` | 30 s, movement 0.25, vehicle speed 0.25 | As the vanilla sticker, with the vehicle modifier |
| `atomic.speed` | 0.6 | The walking speed of an atomic monster, as a factor |
| `atomic.sticker_ticks` | 4 294 967 295 | The longest duration the field takes, about 2 years of play |
| `atomic.light` | `utility/light_medium`, scale 2, intensity 0.6, green | The glow |
| `feral.max_payloads` | 2 | Was 1 |
| `more_payloads_research` | 500 × 30 s | The packs of Ordnance loading and utility science |
| `orifices_research` | 750 × 30 s | The same packs |
| `nuclear_research` | 1000 × 45 s | The packs of the vanilla Atomic bomb research in that mode. Without Space Age: automation, logistic, chemical, military, production and utility. With Space Age: automation, logistic, chemical, military, utility and space |

The explosive, acid and poison numbers do not change.

### Technologies

| Technology | Prototype | Needs | Unlocks |
| --- | --- | --- | --- |
| More payloads | `ao-more-payloads` | Ordnance loading, Military 4, Flamethrower | The recipes for one payload: grenade, cluster, slowdown, flame, tesla |
| Expand Orifices I | `ao-expand-orifices-1` | More payloads | Every recipe for two payloads without an atomic bomb |
| Nuclear payload | `ao-nuclear-payload` | Expand Orifices I, Atomic bomb | The atomic recipes, for one payload and for two |

The game shows a technology with a level in its name under the name
without the level. So the locale key of `ao-expand-orifices-1` is
`ao-expand-orifices`, and Expand Orifices II can share it later.

The three technologies and the new tab use placeholder icons until the
art for version 2. The technologies use the icon of Ordnance loading.
The tab uses the icon of the biter larva rocket. The slowdown burst
shows the vanilla `slowdown-capsule-explosion`, which is only two puffs
of smoke, until that art.

### Prototypes

`data.lua` adds:

- the loaded larvae, their projectiles and their recipes
- the damage type `ao-fallout`
- the three technologies
- the slow sticker and the atomic monster's sticker
- the item group `ao-loaded-larvae` and its subgroups

`data-final-fixes.lua` adds what copies a vanilla prototype, as it does
for the version 1 look-alikes:

- look-alikes: a flame (through `puddle()`), a grenade explosion
  (through `landing()`), a slowdown burst (from
  `slowdown-capsule-explosion`) and a tesla beam (from
  `chain-tesla-gun-beam-start`)

The grenade and the cluster show a second copy of `grenade-explosion`.
`landing()` in `core/prototypes/ordnance.lua` already makes such a copy
with no effect, for the landing. It gets a name and a sound as
parameters. The new copy keeps the vanilla sound.

If another mod removed a vanilla source, the build skips that
look-alike, and the effect shows nothing. The damage still applies, as
in version 1. The atomic blast is the exception: without `atomic-rocket`
it uses the fallback. A mod that removes a payload item or a technology
in a later stage still breaks the load, as in version 1.

## Runtime behaviour

### Landing and spoiling

The handler of `on_script_trigger_effect` decodes the effect ID into the
species and the loadout, for a landing and for a spoiled larva. `land`
deals one landing blast for each payload, then creates the monster.
`load_monster` records every payload, adds the monster to the live pass
when `Payloads.has_live` says so, and gives an atomic monster its light
and its sticker. With no free spot at a landing, every payload goes into
the detonation queue, as in version 1.

### Live effects

One visit of the live pass runs each live effect of the monster:

| Payload | Kind | Live effect |
| --- | --- | --- |
| `acid` | `hit` | A look-alike puddle and one hit, as in version 1 |
| `poison` | `hit` | A look-alike puff and one hit, as in version 1 |
| `flame` | `hit` | A look-alike flame and one `fire` hit |
| `slowdown` | `slow` | The slow sticker on up to `slow_aura` mobile targets in the radius |
| `tesla` | `arc` | One `electric` hit on up to `arc.max_targets` creatures in the radius, with a beam to each |

Each live effect spares the whole force of the monster. So a tamed
monster's effect spares every tamed monster, and it reaches natives,
feral monsters and players.

A pass starts at most once in `Balance.acid_trail_ticks` (60 ticks) and
visits `Balance.trail_batch` (5) monsters in a tick. So with up to 300
monsters, each has its turn once in 60 ticks. With more, each turn comes
later, and a trail then has gaps. A monster with two live effects costs
two searches in its visit. Goal 7 holds this to 1 ms a tick with 300
monsters, and the probe measures it.

### Death

`set_off` adds one detonation for each payload, as now. New plans:

- **Grenade.** The grenade look-alike and one hit.
- **Cluster.** Seven `cluster_blast` detonations go into the queue. Each
  shows the grenade look-alike and deals one hit.
- **Slowdown.** A look-alike burst, and the slow sticker on up to
  `slowdown.max_targets` mobile targets in the radius. The burst slows the
  monster's own side too,
  because a death effect reaches everyone.
- **Flame.** Five look-alike flames, a hazard, and the tree fire.
- **Tesla.** One hit on up to `tesla.max_targets` creatures, with a beam
  to each.
- **Atomic.** The vanilla atomic rocket at the death spot, then the
  fallout hazard.

A death plan is data. It has the fields of version 1 (`entities`, `hit`,
`hazard`) and new ones: `scatter` (a payload name and positions for more
detonations), `slow` (a radius), `ignite` (a radius and a tree count),
`beams` (true for tesla) and `projectile` (the atomic rocket, with its
target and speed). The `hazard` field gets a payload name, so that the
atomic plan
starts a `fallout` hazard.

### Budgets

- **Detonations.** The queue runs 5 detonations in a tick. The atomic
  queue runs one more every `atomic.gap` ticks. A cluster death takes 8
  places: its own and seven.
  If 50 cluster monsters die at once, the last blast runs about 1.3 s
  later. The spec accepts this delay.
- **Wide hits.** A grenade hit searches 6.5 tiles with no limit, about
  2.6 times the area of the explosive hit. A detonation has no target
  budget in version 1 either. The queue limits how many run in a tick.
- **Hazards.** Flame and fallout use the hazard pass of version 1:
  10 hits and 200 damaged targets in a tick. With the interval of 30
  ticks the pass serves 300 hazards with no delay.
- **Long fallout.** A fallout lasts 3 minutes, 9 times as long as a
  poison cloud. One fallout in a forest can use the 200 targets of a
  tick alone. Then the other hazards wait, and each still deals its full
  damage by its end, as in version 1.

### Feral behaviour

Nothing changes in the rules. A monster with two payloads has a feral
radius 2 tiles wider, and its unstable chance for each minute is twice
as high.

### Old saves

`ROADMAP.md` says that the mod does not keep old saves working until
release 3.0.0. `docs/architecture.md` asks for more, and this slice
meets it for a 1.0 save. Such a save loads: the version 1 item names and the
form of `storage.loaded` do not change. `on_configuration_changed`
already resets the technology effects and rebuilds the live list. Its
rebuild calls `Payloads.has_live`. `Damage.ensure_storage` creates the
atomic queue, and each reader of `storage.atomic_last_tick` takes 0
when the field is missing.

Saves from a build between two PRs of this slice are not supported.

## Architecture

| Module | Layer | Job |
| --- | --- | --- |
| `core/payloads.lua` | core | The nine payloads with their kind, classes and effects. `EFFECTS`. `CLASSES` with creature and plant. `loadouts`. The names, effect IDs and both decoders for a loadout. `live` as a list, `has_live`, and the new death plans |
| `core/species.lua` | core | `slots` for each species |
| `core/names.lua` | core | The names of the technologies, the group, the look-alikes, the stickers and the damage type |
| `core/balance.lua` | core | The numbers above |
| `core/feral.lua` | core | No change in code |
| `core/prototypes/ordnance.lua` | core | Loaded larvae, projectiles and recipes for each loadout that exists. The recipes split over four technologies. The look-alikes, the stickers, the damage type, the technologies, the tab and the `order` of each larva |
| `core/prototypes/graphics.lua` | core | `loaded_larva` for a loadout, with two badges |
| `core/prototypes/stasis.lua` | core | Warded versions for the list of larvae it gets, not for a loop over `Payloads.ALL`. Their subgroups and their built names |
| `shell/damage.lua` | shell | The creature and plant classes and their search types, the wider mobile set, `Damage.slow`, each kind of live effect, beams, the tree fire, the atomic rocket and the atomic queue |
| `shell/setup.lua` | shell | The rebuild of the live list calls `Payloads.has_live` |
| `control.lua` | shell | The loadout in the landing and in the spoil handler, and the light and the sticker of an atomic monster. Any new in-game test file in its test list |
| `data.lua` | shell | Passes the payloads to leave out and the vanilla technologies that exist. The picture for the slow sticker |
| `data-final-fixes.lua` | shell | Picks the vanilla sources for the new look-alikes |
| `locale/en/locale.cfg` | text | The patterns, the labels for species and payloads, and the names of the technologies, the group and the subgroups |

The core modules stay pure. The shell runs each plan.

## Testing

### Unit tests (busted)

- `Payloads.loadouts(2)` gives 39 loadouts and `Payloads.loadouts(1)`
  gives 9. The builders make 30 loaded larvae for a species when tesla
  is left out. No loadout has two
  blast payloads or the same payload twice.
- The item name and both effect IDs of each loadout decode to the same
  species and loadout. The version 1 names do not change.
- `Payloads.hits` for each row of the class table and each class.
- `Payloads.live` returns every live effect of a loadout with its kind,
  and an empty list for an atomic loadout. `Payloads.has_live` is false
  for it.
- `Payloads.on_death` returns the right plan for each new payload. The
  cluster plan gives seven fixed positions and the payload
  `cluster_blast`, and the `cluster_blast` plan scatters nothing.
- Each loading recipe has the larva, its payloads and one casing, and
  takes 5 s for each payload.
- Every loading recipe is an effect of exactly one of the four
  technologies. Every ward recipe is an effect of its ward's technology.
- For a payload that is left out, the builders make no larva, recipe or
  ward item, and the technologies name no missing prerequisite.
- Only larvae with one payload get warded versions.
- Each loading recipe has `hide_from_player_crafting`, and no ward
  recipe has it.
- A larva with two payloads names the larva with its first payload in
  `factoriopedia_alternative`. A warded larva names its larva.
- The look-alike prototypes deal no damage and do not spread.
- The locale test passes for built names and listed names.

The change also updates the tests that count version 1 content: the
three payloads, the six loaded larvae, the lifecycle items of `Stasis`
and the class `organic`. `spec/support/stubs.lua` gets the left-out set and
the new vanilla sources.

### In-game tests (factorio-test, both modes)

- `Damage.class_of` puts a biter in creatures, a tree in plants and a
  nest in buildings.
- For each new payload: a landing hurts the targets of its rule and
  spares the others.
- A slowdown landing slows a native unit and a car, and takes no health.
- A larva with two payloads lands with both landing blasts, and the
  monster has both payloads. The same larva, left to spoil, gives a
  monster with both payloads.
- A monster with acid and flame leaves both trails. Neither hurts its
  own force.
- A fire trail in a forest does not spread after the monster leaves. A
  fire burst sets a tree alight.
- An atomic monster walks slower than the same unit without a payload,
  and is not in the live pass.
- An atomic death hurts a native, a player chest, a tamed monster and a
  rock, for a tamed and for a feral monster. Its fallout then hurts a
  native and a tree, and not a chest or a nest.
- Two atomic deaths in one tick run in two ticks. Grenade deaths in the
  same tick do not wait for them.
- Every loaded larva of the tables in "Game content" exists as an item:
  39 for each species with Space Age and 30 without.
- A cluster death runs through the queue with no recursion.
- A monster with two payloads dies with both death effects.
- A monster with two payloads goes feral 2 tiles further out than a
  monster with one.
- A force with only More payloads cannot craft a larva with two
  payloads, and a force without Nuclear payload cannot craft an atomic
  one.
- The larva launcher fires a larva with two payloads.
- Space Age only: tesla hurts a native and not a tree, a chest or a
  nest.

## Delivery

### Probe

Before the build, a throwaway probe checks the facts in the table in
"Facts found during design". The plan follows the fallback for each fact
that fails.

### Pull requests

The order follows the research tree, so no technology changes its
prerequisites between two PRs.

1. **Blast payloads.** Grenade and cluster, `Payloads.EFFECTS`, the
   left-out set from `data.lua`, and More payloads.
2. **Gland payloads.** Slowdown, flame and tesla as single payloads, the
   creature and plant classes, the mobile set and `Damage.slow`.
3. **Loadouts.** `Payloads.loadouts`, the names and the decoders. The
   landing, the spoil handler and the live pass for two payloads. The
   built names, the tab, the two badges and Expand Orifices I.
4. **Atomic.** The atomic payload, the fallout, the atomic queue and
   Nuclear payload.

Until PR 3, the new larvae get listed placeholder names and stay in the
subgroup `ammo`. PR 3 moves every loaded larva to the tab and to built
names. `Stasis` gives each new larva its ward recipes in the PR that
adds the larva.

Each PR leaves the mod in a playable state, updates `CHANGELOG.md` and
the wiki pages, and passes the in-game tests in both modes.

## Risks

- **Fire and UPS.** A fire burst in a forest starts a vanilla forest
  fire. Large fires cost UPS, as they do in vanilla.
- **The atomic blast.** The vanilla rocket runs nested area effects out
  to 35 tiles. The atomic queue spreads several blasts over several
  ticks, and the probe times ten in a row.
- **A lasting sticker.** If the probe shows that the longest sticker
  ends early, an atomic monster walks at full speed after that time.
- **Vanilla damage for the atomic blast.** The script does not deal this
  blast, so the kill credit and the amounts follow the vanilla rocket,
  or another mod's version of it.
- **Stacked live effects.** A pack of monsters with two gland payloads
  doubles the searches of the live pass. The pass keeps its limit of
  monsters in a tick, so with more monsters each effect runs less often.
- **Recipes that show early.** With Space Age, each species has nine
  tesla recipes: one for one payload, seven for two with Expand Orifices
  I, and one with the atomic bomb. They show before the force can make
  tesla ammo. Expand Orifices I lists 25 recipes for each species.
- **Ward recipes that show early.** Stasis ward and Cryo ward each list
  the pack and unpack recipes of all nine single payloads for each
  species. Some of those payloads the force cannot load yet. All of
  this makes lists longer than the goal wants.
- **The tab.** The probe may show that a larva outside the `ammo`
  subgroup does not load into the launcher. Then the larvae stay in the
  combat tab, in the order of their `order` strings.
- **Resistances.** Vanilla resistances still apply. Many buildings resist
  fire, so a fire trail hurts them less.
- **Other mods.** A modded creature without `breaths-air` counts as a
  building, so tesla and fallout skip it.
- **The count grows later.** Pentapods bring a third slot. With this rule
  a species with three slots has 89 loaded larvae with Space Age. The
  pentapod slice must decide if that is still short enough.

## Changes to `docs/design.md` and `ROADMAP.md`

The PR for this spec already makes these edits to `docs/design.md`, for
the maintainer's decisions:

- "Ordnance loading": the rule for slots, the target rules of the new
  payloads, and the note that the slot rule gives "one atomic bomb per
  monster". The "While alive" cells of slowdown and tesla say "spares its
  own side", not "enemies".
- "Decisions and rejected alternatives": one item for each loadout stays,
  with the slot rule. The "Item count" risk says the same.
- "Open questions": the version 2 target rules move to "Answered", and
  so do the four questions that calls 1 to 4 decide.

The build PRs make the edits that depend on a call: the two ward
sentences (call 1) and the technical notes on the atomic blast.

`ROADMAP.md` does not change: Expand Orifices II stays in version 2.

## Out of scope

- Expand Orifices II and species with three slots. They belong to the
  pentapod slice.
- Worms, pentapods, artillery shells, hybrids and facehuggers.
- The art and the sounds for version 2. They come just before the
  release.
- A screen to design loadouts.
- A script guard for the cryo ward recipe, which is an open question in
  `docs/design.md`.
- Changes to the three version 1 payloads, apart from the plant class
  and the wider mobile set.
