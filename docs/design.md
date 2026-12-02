# Abominable Ordnance: Factorio mod design doc

11 Nov 2026 · @Mark

## Concept

You breed the planet's monsters in your base, stuff them with ordnance, and
fire them at the natives. A biter loaded with an explosive rocket blows up on
death. A pentapod loaded with a nuke becomes an atomic bomb with legs. Late
game, you crossbreed everything into one final Abomination.

The mod is PvE by default: loaded monsters fight native enemies. With a PvP
setting, players can fire them at other players' bases in multiplayer.

### Design pillars

- **Ordnance with legs.** Every monster is a delivery system. Its payload
  decides what happens while it lives and when it dies.
- **Dangerous to handle.** A loaded larva that spoils turns into its full
  monster on the spot, and a loaded monster goes feral when you stand too
  close. The factory has to keep larvae moving and monsters at a distance.
- **Biology as a production chain.** Breed, load and crossbreed are
  machines and recipes, so you can automate the whole thing.
- **Absurd on purpose.** Smooth jazz in the jazz pods, an "Expand
  Orifices" research, facehuggers. The tone is a joke, but the systems are
  played straight.

### Non-goals

- Full control of a monster by the player. A facehugger on a player swaps
  the character's skin and stats only (see [Facehuggers](#facehuggers)).
- Full-size demolishers as ammunition. The mod adds a small hatchling
  species instead.
- The Space Age rocket turret as a larva launcher. One larva launcher fires
  larvae in both modes.
- Payloads outside the table in [Ordnance loading](#ordnance-loading).

## Core loop

The loop runs from a captured egg to a detonation in enemy territory. Every
step after Capture is a machine or a recipe, so you can automate it.

1. **Capture.** Get eggs from native nests and, in Space Age, captive spawners
   and pentapod egg farms. A nest drops eggs only for a force with the Monster
   husbandry research. Catch worms and demolisher hatchlings in the field.
2. **Breed.** Breeding pods turn eggs and feed into more eggs. An extractor
   turns one egg into an embryo, with an x% chance of an egg back.
3. **Load.** An incubator turns ten eggs into a larva. A loading chamber then
   fills the larva with one to three ordnance items. Only larvae can be
   loaded.
4. **Crossbreed (optional).** Jazz pods combine two embryos of different
   species into a hybrid egg, which goes to the incubator like any other
   egg.
5. **Store and ship.** Stasis wards slow the spoil timer 20 times on the way.
   With Space Age, a cryo ward made on Aquilo slows it 100 times (see
   [Logistics and delivery](#logistics-and-delivery)).
6. **Fire.** The larva launcher and artillery fire loaded larvae as
   long-range ammo. The larva turns into its full monster where it lands.
7. **Detonate.** The monster attacks the area where it lands, applies its
   live effect (an acid trail or a poison aura), and triggers its payload on
   death.

## Lifecycle: eggs, embryos and larvae

Each stage has one job and its own risk: eggs keep the population going,
embryos carry genetics, and larvae are the ammunition. Risk rises from embryo
(safe) to egg and larva (they hatch when they spoil) to loaded larva
(explosive).

Eggs breed, embryos cross, larvae fly:

```mermaid
flowchart TD
    pod["Breeding pod<br/>Egg + feed"]
    nests["Native nests, captive spawners<br/>Steal or adopt eggs"]
    egg(["Egg<br/>Spoils into monster"])
    extractor["Extractor<br/>x% egg returned"]
    embryo(["Embryo<br/>Spoils: dies"])
    jazz["Jazz pod<br/>2 embryos to hybrid egg"]
    lab["Facehugger lab<br/>Embryo + catalyst"]
    hugger(["Facehugger<br/>Converts enemies"])
    incubator["Incubator<br/>Egg to larva"]
    larva(["Larva<br/>Spoils into monster"])
    chamber["Loading chamber<br/>+ 1 to 3 ordnance"]
    loaded(["Loaded larva<br/>Spoils: loaded monster"])
    launcher["Larva launcher / artillery<br/>Long-range ammo"]
    monster{{"Loaded monster<br/>Detonates on death"}}

    pod --> egg
    egg --> pod
    nests --> egg
    egg --> extractor --> embryo
    embryo --> jazz --> incubator
    converted{{"Converted enemy<br/>Fights for you"}}
    embryo --> lab --> hugger --> launcher --> converted
    egg --> incubator --> larva --> chamber --> loaded --> launcher --> monster
```

Rounded boxes are items, and square boxes are machines. The last box is a
live monster in the field.

The main chain is egg, incubator, larva, loading chamber, launcher. Embryos
branch off it for hybrids and facehuggers.

| Stage | Made by | Used for | When it spoils |
| --- | --- | --- | --- |
| Egg | Breeding pod (egg + feed), native nests, captive spawners (Space Age) | Breeding more eggs, extractor input, incubator input | Hatches a wild, unloaded, hostile monster |
| Embryo | Extractor: uses up one egg, with an x% chance of an egg back | Crossbreeding in jazz pods, the facehugger lab, shipping a species between planets | Dies. Safe to put on a rocket |
| Hybrid egg | Jazz pod: two embryos of different species | Incubator, or the Abomination fusion. It can't breed, so every hybrid needs a fresh cross | Hatches a wild hybrid |
| Larva | Incubator: ten eggs, also for hybrid eggs | Loading chamber input | Becomes a wild, unloaded monster |
| Loaded larva | Loading chamber: larva + 1 to 3 ordnance + 1 larva rocket casing | Larva rockets and artillery shells | Becomes its full loaded monster on the spot |
| Facehugger | Facehugger lab: embryo + catalyst | Converting enemies. The embryo's species decides what the host becomes | Dies |

The feed is monster chow, and spitters need spitter chow. A chemical plant
makes both. A stasis ward can hold any item in this table, except a
loaded larva with two payloads.

## Monsters

There are five breedable species. Four are vanilla enemy families. The
fifth, the demolisher hatchling, is the mod's small stand-in for the
demolisher. Each species has a base role that carries over into hybrids.

| Species | Planet | How you get it | Base role |
| --- | --- | --- | --- |
| Biter | Nauvis | Nest loot and the breeding pod. In Space Age also the captive biter spawner | Fast, cheap melee carrier |
| Spitter | Nauvis | Nest loot and the breeding pod | Ranged. Its payload lands at the target |
| Worm | Nauvis | Capture net on a small worm, then a worm pit, the worm's breeding pod | Stationary. It roots where it lands and fights as a worm turret |
| Pentapod | Gleba | Space Age's own pentapod eggs and their biochamber recipe | Tanky, long reach, crosses obstacles |
| Demolisher hatchling | Vulcanus | Capture net on a hatchling near demolisher territory | Heavy, slow, huge payload capacity |

Full-size demolishers are too large to launch, so the mod adds a small
"hatchling" species. A hatchling is not a larva: larvae are the ammo stage of
every species. Hatchling eggs breed only in heated pods. The heat comes from
Vulcanus lava, or from heating towers or a nuclear reactor.

**Without Space Age**, the mod has biters, spitters and worms, every payload
except tesla ammo, the Nauvis hybrids (Crawling worm and Spitworm),
facehuggers and the stasis ward. Pentapods, hatchlings, their hybrids and the
Abomination need Space Age.

## Ordnance loading

Each payload gives a live effect while the monster lives and a death effect
when it dies. Ordnance goes into larvae only. The payloads are the nine items
in this table.

| Payload item | While alive | On death |
| --- | --- | --- |
| Explosive rocket | None | Rocket-sized explosion |
| Grenade | None | Grenade blast |
| Cluster grenade | None | Cluster scatter |
| Sulfuric acid (barrel) | Acid trail: small acid puddles under it, spares its own side | Large acid pool |
| Poison capsule | Small poison aura: hurts living things nearby, spares its own side | Poison cloud |
| Slowdown capsule | Slows what comes near, spares its own side | Slowdown burst |
| Flamethrower ammo | Leaves a fire trail | Fire burst |
| Atomic bomb | Glows, moves slowly | Nuclear explosion |
| Tesla ammo (Space Age) | Arcs to creatures nearby, spares its own side | Chain-lightning burst |

**What each payload hurts.** A payload decides what its landing blast and
its death effect hurt, and each uses its own damage type (decided
2026-11-15, see `docs/superpowers/specs/2026-11-15-payload-damage-design.md`):

- Explosive rocket: everything, rocks included.
- Poison capsule: living things only (natives, players, tamed monsters,
  trees).
- Sulfuric acid: everything except rocks.

**Own side.** A live effect spares every monster of its own side. A
death effect hurts the whole pack, so an explosive death can set off
the pack's other explosive monsters (decided 2026-11-18, after the play
test). The play test build tried a rule that spared monsters with the
same payload. We dropped it: with Expand Orifices, a pack that carries
every payload would spare itself in each death.

The version 2 payloads follow the same idea (decided 2026-11-30, see
`docs/superpowers/specs/2026-11-30-loading-v2-design.md`):

- Grenade and cluster grenade: everything, rocks included.
- Slowdown capsule: it slows natives, players, tamed monsters and
  vehicles, and deals no damage. It does not slow trains, demolishers or
  flying robots.
- Flamethrower ammo: everything except rocks. The fire burst sets trees
  alight. The fire trail does not spread.
- Tesla ammo: creatures only (natives, players, tamed monsters).
- Atomic bomb: everything, rocks included. Its fallout lingers for a few
  minutes and hurts living things only.

**Expand Orifices.** By default a monster holds one payload. The Expand
Orifices I research adds a second slot, and Expand Orifices II adds a third.
Live effects run side by side and death effects fire together.

**Blasts and glands.** The item lists must stay short, so the slots have
a rule (decided 2026-11-30). Four payloads are blasts: explosive rocket,
grenade, cluster grenade and atomic bomb. Five are glands: sulfuric
acid, poison capsule, slowdown capsule, flamethrower ammo and tesla ammo.

The first slot takes any payload. A slot from Expand Orifices takes a
gland only, and no monster holds the same payload twice. A two-slot
species then has 39 loaded larvae, not 53. "Blast" and "gland" are
working words.

Balance rules for stacking:

- Only one atomic bomb per monster, whatever the slot count. The slot
  rule gives this for free: a blast goes only in the first slot.
- Each extra slot raises the feral radius (see
  [Feral behaviour and risks](#feral-behaviour-and-risks)) and the loading
  time.
- Slot caps: biters, spitters and worms max 2. Pentapods, hatchlings and the
  Abomination max 3. A hybrid takes the higher cap of its parents. No
  monster ever holds more than 3.

## Crossbreeding

Jazz pods combine two embryos of different species into a hybrid egg that
keeps one trait from each parent. Hybrid eggs can't breed: each one needs a
fresh cross, then goes through the incubator and loading chamber like any
other egg. We agreed on the
benefits below as starting points. Test games will tune the numbers.

| Hybrid | Parents | Benefit |
| --- | --- | --- |
| Skitterpod | Biter × pentapod | Fast and long-legged. Walks over walls and cliffs |
| Crawling worm | Biter × worm | A worm that walks toward enemies, then roots and fires |
| Spitpod | Spitter × pentapod | Ranged attack with long reach. Its payload hits the target directly |
| Spitworm | Spitter × worm | Artillery-range acid spit from a rooted position |
| Magma biter | Biter × demolisher hatchling | Leaves a lava trail and is fire-immune |
| Lavapod | Pentapod × demolisher hatchling | Very tanky. Holds one more payload than the research allows, up to the cap of 3 |
| Burrower | Worm × demolisher hatchling | Tunnels underground, surfaces under the target |

Biter × spitter has no hybrid, because the two species are too alike. The
other pairs with no hybrid can follow later.

**Jazz pods.** Jazz pods play a smooth jazz loop when you stand within 5
tiles. The sound radius is short, so a full breeding hall turns into a
lounge, not a wall of noise. A setting turns it off.

**The Abomination.** The final form fuses all five species. A jazz pod fuses
three hybrid eggs into one Abomination egg: a Magma biter, a Spitworm and a
Lavapod. Together these three hybrids cover all five species. The fusion also
needs a final research. The Abomination egg goes through the incubator and
the loading chamber like any hybrid egg.

The Abomination has 3 payload slots and the traits of its three hybrids: a
lava trail with fire immunity, artillery-range acid spit, and huge health.
It is too big for the larva launcher or an artillery shell, so it fires only
from the Abomination launcher. It goes feral like any loaded monster, but
its feral radius is the largest in the mod (see
[Feral behaviour and risks](#feral-behaviour-and-risks)).

## Facehuggers

Facehuggers convert enemy monsters in the field into your species. They are
made in a facehugger lab from an embryo plus a catalyst. The embryo's species
decides what the host turns into.

- **Delivery.** Fired as a larva rocket like a loaded larva, or thrown by
  hand as a capsule.
- **Effect.** The facehugger latches on to the nearest enemy. After 5
  seconds the host turns into the target species and fights on your side. If
  the host dies first, the conversion fails.
- **Limits.** At first, a facehugger converts only small and medium enemies.
  Big and behemoth hosts need a later research. A facehugger can't convert a
  demolisher.
- **Converted units carry no payload.** Their feral radius depends on
  their size only. They fight until they die. They go
  feral when you come too close or when they stay idle, but never by the
  unstable rule, which needs a payload.

**On players: both a bonus and a punishment.** The simplest version swaps the
player's character for a monster-skinned character with different speed and
health. You get the bonus by throwing a facehugger capsule at your own feet.
Natives treat a transformed player as one of their own, so you can walk into
a nest and steal eggs. Turning back (healing or eating a fish) sets up a
surprise attack from inside their base. An enemy facehugger landing on you is
the punishment version: you lose your weapons until you turn back.

**Pacifier facehugger.** A facehugger variant that re-tames a feral monster
instead of converting an enemy. The point is to save the payload: a tamed
feral nuke-pentapod is still a nuke-pentapod on your side.

## Feral behaviour and risks

A loaded monster starts on your side: it fights the natives and does not
attack your buildings. Its acid trail, its poison aura and its death
effect still hurt what stands near it. A loaded
monster goes feral in three ways:

- **Too close.** A player stands inside its feral radius.
- **Idle.** It has had nothing to fight for 5 minutes, for example after it
  cleared a nest or landed on a planet with no natives. Idle means no entity
  of the natives within 32 tiles.
- **Unstable.** Every minute it has a small chance to go feral, and the
  chance grows with each payload it carries.

Feral monsters attack the nearest target, including you and your buildings,
and their payload still goes off when they die. A feral monster joins its own
force, which is hostile to every force except neutral, so the natives fight
it too. It leaves trees and rocks alone. A feral
monster hunts the nearest enemy within 64 tiles. A failed hunt makes it
wander for about 50 s before it hunts again.

- **Feral radius.** Grows with payload count and monster size. For a
  one-slot biter it is around 5 tiles. For the Abomination it is around 20.
  It grows by 1 tile per size step.
- **Spoiled larvae.** A loaded larva that spoils, warded or not, becomes
  its full monster at once, already loaded. A nuke larva that spoils on a belt
  is a serious risk. Spoiled eggs hatch a wild, unloaded
  monster. Spoiled embryos die.
- **Calming research.** Pheromone dampeners shrink the feral radius by a
  percentage per level. They never remove it entirely.
- **Balance levers.** Breeding time, feed cost, spoil time, payload cap per
  species, and the one-nuke-per-monster rule.

The larva targeting remote's flare could release pollution at the target
and draw native attacks, as a pheromone flare. An open question for a later
version.

Feral monsters can be re-tamed with a pacifier facehugger (see
[Facehuggers](#facehuggers)), which brings them back with their payload
intact.

## Logistics and delivery

The stasis ward keeps lifecycle items from spoiling on the way. The larva
launcher and artillery fire loaded larvae.

- **Stasis ward.** Each lifecycle item has a warded version with a very long
  spoil time, for example "warded biter egg", except a loaded larva
  with two payloads. An assembler packs an item and one ward into
  its warded version, and unpacking gives the ward back. A recipe's output
  keeps its ingredients' freshness, so the warded item starts at the same
  spoil progress, and its timer runs 20 times more slowly. The probe
  confirmed this for assembler packs and unpacks and for hand-craft packs.
  Warded items stack and travel by belt, train or rocket.
- **Cryo ward (Space Age).** A cryogenic plant on Aquilo makes a cryo ward
  from lithium plates and cold fluoroketone. It slows the spoil timer 100
  times and ships to any planet.
- **Larva launcher.** One new artillery turret fires loaded larvae as
  ammo, with and without Space Age. The loading chamber packs each larva
  with a shared larva rocket casing, so no larva needs a separate rocket
  item. It fires at nests and worms, and at spots that the larva targeting
  remote marks. After the Larva rockets research, a shortcut gives the
  remote, as with the vanilla remote.
- **Separate remotes.** The vanilla artillery remote does not fire the
  larva launcher. Without a category, the vanilla flare would call every
  artillery turret, the larva launcher included. So `data-final-fixes.lua`
  gives it the artillery shell category when it has none (#64, see the
  [launcher spec](superpowers/specs/2026-11-14-launcher-design.md)).
- **Artillery shells.** Loaded larvae packed into an artillery shell for long
  range. Every species except the Abomination fits.
- **Abomination launcher.** A large dedicated launcher for the final form,
  with artillery range.

## Research tree

Each of the four version 1 techs heads one of four branches. Larva rockets and
Stasis ward need Ordnance loading. The launcher has nothing to fire without
loaded larvae. The ward's pack recipes for loaded larvae need those items to
exist first.

The Breeding and Loading branches meet at the Abomination. Science packs are
proposals: Nauvis packs for the core of each branch, planet packs for the
planet species. The planet techs sit on side branches, so the core of every
branch works without Space Age.

Research tree, 4 branches and 18 techs. The top row is version 1. The tree
leaves out the three speed and three range upgrades of the larva launcher. It
also leaves out the Cryo ward tech of Space Age, which needs Stasis ward and
the cryogenic science pack:

```mermaid
flowchart TD
    subgraph breeding [Breeding]
        husbandry["Monster husbandry<br/>Pod + incubator<br/>Military + chemical"]
        worm["Worm capture<br/>Capture net, worm pit<br/>+ Production science"]
        interbreeding["Interbreeding<br/>Extractor, jazz pods<br/>+ Utility science"]
        pentapod["Pentapod breeding<br/>Breed Gleba eggs<br/>+ Agricultural science"]
        hatchlings["Demolisher hatchlings<br/>Heated pods<br/>+ Metallurgic science"]
        husbandry --> worm --> interbreeding
        husbandry --> pentapod
        husbandry --> hatchlings
    end
    subgraph loading [Loading]
        ordnance["Ordnance loading<br/>Loading chamber<br/>Needs Explosive rocketry"]
        payloads["More payloads<br/>Grenade, fire, slow, tesla<br/>+ Utility science"]
        orifices1["Expand Orifices I<br/>2nd payload slot<br/>+ Utility science"]
        nuclear["Nuclear payload<br/>Atomic bomb loading<br/>Needs Atomic bomb"]
        orifices2["Expand Orifices II<br/>3rd payload slot<br/>+ Space science"]
        ordnance --> payloads --> orifices1 --> nuclear --> orifices2
    end
    subgraph delivery [Delivery]
        rockets["Larva rockets<br/>Larva launcher<br/>Needs Rocketry"]
        artillery["Larva artillery<br/>Larva artillery shells<br/>Needs Artillery"]
        rockets --> artillery
    end
    subgraph control [Control]
        stasis["Stasis ward<br/>Slows spoiling<br/>Military + chemical"]
        facehuggers["Facehuggers<br/>Convert enemies<br/>+ Utility science"]
        pheromones["Pheromones<br/>Smaller feral radius, pacifier<br/>+ Utility science"]
        hosts["Bigger hosts<br/>Big + behemoth hosts<br/>+ Space science"]
        players["Player facehuggers<br/>Disguise, infiltrate<br/>+ Space science"]
        stasis --> facehuggers --> pheromones --> hosts --> players
    end
    interbreeding --> facehuggers
    abomination{{"The Abomination<br/>Abomination launcher<br/>All planet packs"}}
    interbreeding --> abomination
    pentapod --> abomination
    hatchlings --> abomination
    orifices2 --> abomination
    ordnance --> rockets
    ordnance --> stasis
```

The Abomination needs Interbreeding, Pentapod breeding, Demolisher
hatchlings and Expand Orifices II. The Delivery and Control branches are
side paths. They make the Abomination safer and easier to use, but they
don't gate it.

## Feature roadmap

Version 1 is Nauvis-only: biters and spitters, three payloads, one launcher.
It proves the core loop before adding planets. Ticked items are in the mod.

### Version 1 (MVP)

- [x] Breeding pod (eggs) and incubator (larvae) for biters and spitters
- [x] Loading chamber with three payloads: explosive rocket, sulfuric acid,
  poison capsule
- [x] One generated item for each species × payload larva
- [x] Death effects for all three payloads, plus the acid trail and the
  poison aura while alive
- [x] Larva rockets and the larva launcher. The monster appears where it
  lands.
- [x] Feral behaviour: monsters attack everything when a player comes too
  close, when they stay idle, or by a chance per payload
- [x] Spoil outcomes: eggs hatch wild, loaded larvae become loaded monsters
- [x] Stasis ward that slows the spoil timer 20 times
- [x] First four research techs (all four are in the mod)
- [x] Runs in Factorio 2.1 with Space Age off and on. The player must
  own the expansion, because the mod uses spoilage

### Version 2

- [ ] Expand Orifices I and II (multi-slot loading)
- [ ] Worms and pentapods, plus the remaining payloads (grenades, slowdown,
  flamethrower, tesla, atomic bomb)
- [ ] Artillery shells for loaded larvae
- [ ] Extractor, embryos, jazz pods and the first hybrids
- [ ] Facehuggers on enemies

### Version 3

- [ ] Demolisher hatchlings and heated pods (lava, heating towers, reactors)
- [ ] Remaining hybrids and the Abomination with its launcher
- [ ] Pheromone dampener research and the pacifier facehugger
- [ ] Bigger hosts, and facehuggers on players (disguise, infiltrate, turn
  back)
- [ ] PvP setting for multiplayer

## Technical notes (Factorio 2.1 / Space Age)

Ordinary prototypes plus a small control script can do most of the mod. The
hard parts are prototype count, demolishers and the player transformation.

- **Graphics.** Version 1 content gets openly licensed art in release
  1.0.0 (see the
  [graphics spec](superpowers/specs/2026-11-26-v1-graphics-design.md)).
  Machines are at most 5×5: the breeding pod is 5×5, and the incubator
  and the loading chamber are 4×4. The loaded-larva icon is pale layers
  that the mod tints per species, so a new species needs no new art for
  it. Eggs and larvae have one coloured icon per species. Loaded monsters
  stay plain vanilla units until version 3.
- **Placement.** With Space Age, the breeding pod, incubator, loading
  chamber and larva launcher need a pressure of at least 400. That keeps
  them off Aquilo and space platforms, so they need no heat and no frozen
  art.
- **Loaded larvae as items.** Version 1 generates one item per species ×
  payload in `data.lua`. Loaded monsters are vanilla units that the script
  tracks, so version 1 generates no entity prototypes for them. Hybrids and
  hatchlings need their own unit prototypes.
- **Spoiling and hatching.** Use the 2.1 spoilage system (`spoil_ticks`
  plus a spoil trigger). The trigger runs a `script` effect, and a core
  module picks the unit from the enemy evolution. With Space Age off, the
  mod enables spoilage itself with `"spoiling_required": true` in its
  info.json. That flag needs a player who owns the Space Age expansion,
  so the mod portal labels the mod "Space Age Mod". "Without Space Age"
  in this document means that the Space Age mod is off.
- **Launching.** Larva rockets and artillery shells whose projectile runs
  the loaded larva's `script` effect on impact. The script spawns the
  loaded unit at the landing spot and records its payload, which a
  `create-entity` trigger cannot do. A landing runs its own
  `ao-land-<species>-<payload>` effect, which reads `target_position`. The
  spoil effect stays `ao-hatch-`. The script deals the blast, with the
  payload's targets and damage type.
- **Live and death effects.** Track loaded units in `storage`. Live effects run
  from `on_tick` in batches: a cursor visits a few units each tick, and a pass
  starts once per interval. Death effects come from `on_entity_died`. It shows
  a look-alike explosion, cloud or puddles, and the script deals the damage by
  the payload's target rule. Lingering clouds and pools are hazards in a
  batched pass.
- **Atomic blast.** The death of an atomic monster launches the vanilla
  `atomic-rocket` at its own spot, so the engine deals the blast and
  changes the ground. When another mod removes that rocket, one script hit
  of `payload_damage.atomic_fallback` and the vanilla `nuke-explosion`
  picture stand in. The fallout is a hazard with its own damage type,
  `ao-fallout`, which hurts creatures and plants and no rock or building.
  Atomic detonations have their own queue, and one goes off at most once
  in `Balance.atomic.gap` ticks.
  The glow is a light on the unit, and the slow is a sticker that lasts
  until the unit dies.
- **Forces.** Loaded monsters join an allied force that is hostile to the
  natives. Going feral moves the unit to a separate feral force that is
  hostile to every force except neutral. With PvP on, each player force
  gets its own allied monster force.
- **Feral check.** Every 30 ticks as a starting value, search around each
  player with the largest feral radius and check the matches against
  `storage`. The too-close scan uses the character's position, and only
  players with a character count. A batched pass runs the idle and unstable
  checks.
- **Jazz.** A `working_sound` on the jazz pod with a short
  `audible_distance_modifier`.
- **Demolisher hatchlings.** A full demolisher is a chain of linked
  entities, so the hatchling should be a new, ordinary unit with demolisher
  graphics.
- **Facehugger on players.** Create a new character entity with a
  monster-skinned prototype, move the inventory over, and attach it to the
  player. Reverse it on healing, a fish, or death.
- **Extractor egg return.** A recipe result with a `probability` of x gives
  the chance of getting an egg back.
- **Stasis ward.** Plain recipes. A recipe result takes its freshness from
  the ingredients unless the product sets `always_fresh`, so packing and
  unpacking keep the spoil progress with no script.

### Technical risks

- **Warded items on a space platform.** A warded item that spoils on a
  space platform is lost with its ward. The mod's spoil handlers do nothing
  on a platform, so no monster hatches. It affects only items that wait on
  a platform for a long time.
- **Item count.** With one slot, 13 loadable kinds (5 species, 7 hybrids and
  the Abomination) × 9 payloads make about 117 loaded-larva items. Multiple
  slots make thousands. The loading spec of 2026-11-30 chose a short list
  of allowed combinations: the slot rule in "Ordnance loading". The other
  choice was one `item-with-tags` per species. Tagged items don't stack,
  and normal recipes can't make them.
- **Ammo count.** Larva rockets are the loaded larvae, so the launcher adds
  no item for each larva. Only the warded version and an artillery shell
  could still add items.
- **Hybrid mechanics.** The engine has no unit that walks over walls,
  tunnels, or turns from a unit into a turret. The Skitterpod, Burrower and
  Crawling worm need script work or a simpler trait. In Space Age, pentapods
  are `spider-unit` entities, not plain units.
- **Feral check cost.** Checking every unit against every player grows with
  units × players. A search around each player grows with players only.
- **`storage` cleanup.** A unit can vanish without `on_entity_died`, for
  example when a script or another mod destroys it. The mod registers each
  unit with `script.register_on_object_destroyed` and removes its record
  then.
- **Old saves.** A change to `storage` or to the techs needs a migration or
  `on_configuration_changed` code, so an old save keeps working.
- **Multiplayer.** All state lives in `storage`, and the script uses only
  the game's own random generator, so every client computes the same game.
- **Force limit.** Factorio allows 64 forces. With PvP, each player force
  adds an allied monster force, and the mod adds one feral force.

## Decisions and rejected alternatives

Each slice spec lists its own alternatives. These are the decisions that
shape the whole mod.

| Decision | Rejected alternative | Reason |
| --- | --- | --- |
| One larva launcher in both modes | Space Age rocket turret, or gun-turret ammo | One delivery path halves the test matrix |
| Spawn loaded monsters from a `script` effect | A `create-entity` trigger | Only the script can record the payload |
| Hatchlings as plain units | Linked-chain demolishers | A chain of linked entities is too large to launch |
| The loaded larva is the launcher's ammo, with a shared casing | A separate rocket item per larva, or one generic rocket | A rocket per larva doubles the items. A generic rocket can't carry which larva is inside |
| Range upgrades swap the launcher prototype | The `artillery-range` research effect | That effect also extends vanilla artillery |
| A landing has its own `ao-land-` effect ID | The spoil effect `ao-hatch-` | A landing reads the target position and needs a fallback when no spot is free |
| Stasis ward from plain recipes | A script-managed container or tags | Recipes keep freshness and need no script, and the warded items stack |
| One item per species and loadout, with the slot rule (version 1, and again for version 2 on 2026-11-30) | One `item-with-tags` per species | Tagged items don't stack, and a machine cannot write tags on its products |

## Open questions

Answered:

- [x] Final hybrid benefits: are the proposals in Crossbreeding the right
  direction? As proposed.
- [x] Facehuggers on players: a bonus, a punishment, or both? Both.
- [x] Can feral monsters be re-tamed, or are they lost for good? Yes, through
  the pacifier facehugger.
- [x] Is the mod Space Age-only, or should a Nauvis-only mode work without
  the expansion? Both vanilla and Space Age.
- [x] Mod name: is "Abominable Ordnance" only a working title? The name
  stays.
- [x] Jazz: commission or find a royalty-free track (license must allow
  redistribution in a mod)? Sascha Ende's "Sexy Scene Instrumentals"
  volumes 4, 9 and 10 (CC BY 4.0), one track per machine. The music starts
  with the jazz pods in version 2.
- [x] Loot eggs: nest loot is 1 to 3 eggs, below the ten eggs a larva needs.
  Should left-behind loot eggs hatch? Every left-behind loot pile hatches
  one monster.
- [x] Vanilla launcher: a new building, or long-range ammo for the gun
  turret? A new building, the larva launcher, used in both modes.
- [x] Hybrid larvae: how many hybrid eggs make one larva? Ten, the same as
  for plain eggs. A hybrid larva then costs 20 embryos.
- [x] Stasis ward materials: two wards. The base ward stays the same in
  both modes. Space Age adds a cryo ward made on Aquilo from cold
  fluoroketone and lithium plates, which slows spoiling 100 times
  (`docs/superpowers/specs/2026-11-15-cryo-ward-design.md`).
- [x] Captive spawners: they give Space Age's `biter-egg`. An adopt recipe
  turns one `biter-egg` and monster chow into the mod's biter egg.
- [x] Version 2 payload targets: as the draft of 2026-11-15, with three
  changes. Slowdown slows vehicles, not "moving buildings". The fire
  trail does not spread, and the fire burst does. The fallout hurts
  living things only. See "Ordnance loading".
- [x] Version 2: acid pools hurt trees and Gleba plants, as the acid rule
  says. Keep that, or spare plants? Keep it.
- [x] Version 2: acid pools slow only units and characters. Should they
  also slow spider-units, such as pentapods, and vehicles? Yes.
- [x] Version 2: a nest has no `breaths-air` flag, so poison, tesla and
  fallout do not hurt it. Keep that, or count nests as living things?
  Keep it.
- [x] Version 2: do larvae with two payloads get warded versions? No. A
  chest or a wagon that stops spoiling is an idea for the ward slice.

Open:

- [ ] Version 2: which rule does the third slot of a pentapod get? With
  the rule of the two-slot species, a pentapod has 89 loaded larvae. A
  two-slot species has 39. Version 2 then has 5 × 39 + 3 × 89 = 462
  loaded larvae with Space Age. Decide this before the pentapod slice
  starts.
- [ ] Version 2: a blueprint or a script can set the cryo ward recipe off
  Aquilo, and the game then crafts it. Does the cryo ward need a script
  guard?
- [ ] Pheromone flare: should the remote's flare release pollution to
  draw native attacks?
- [ ] Do feral monsters warn the player, and how? Slice 4 shows "Feral!"
  above the monster for 3 s, and 1.0.0 adds a screech in the species'
  voice.
- [ ] Artillery shells (version 2): larva rockets are already artillery
  ammo. Should artillery shells reuse them, with no new item per larva?
- [ ] Spoiled loaded larvae: does the monster start on your side, as
  slice 2 builds it, or start feral?
- [ ] Captured worms and hatchlings: how does a caught animal become the
  first egg?
- [ ] Shipped embryos: which recipe turns an embryo back into an egg on
  another planet?
- [ ] Warded items: what does a warded item become when its own long spoil
  timer runs out?
- [ ] Extractor egg-return chance: what value for x (20 to 30% as a
  starting point)?
- [ ] PvP rules: can loaded monsters be re-tamed by the enemy player, and do
  facehuggers work on enemy players?
- [ ] Facehugger catalyst: which item, and does it differ per planet?
