# Loading and payloads

## The loading chamber

The Ordnance loading research unlocks the loading chamber, a 4×4
building that uses 250 kW. It costs 10 steel plates, 5 advanced circuits
and 10 iron gear wheels.

Each species and payload has its own recipe. A load with one payload
takes 5 seconds and needs 1 larva, 1 payload and 1 larva rocket casing.
The result is a larva rocket, the ammo of the
[larva launcher](Larva-launcher). The section Two payloads below covers
a load with two payloads.

The loaded larvae and their recipes have a tab of their own, named
Loaded larvae.

A larva rocket casing takes 2 steel plates, 1 explosives and 1
electronic circuit.

A larva rocket spoils in 5 minutes. [Spoilage](Spoilage) says what
happens then.

## The payloads

The Ordnance loading research gives the explosive, acid and poison
loads. The MOAR PAYLOADS research gives the grenade, cluster, slowdown
and flame loads, and with Space Age the tesla load. It needs Ordnance
loading, Military 4 and Flamethrower. It costs 500 units of 30 seconds,
with automation, logistic, military, chemical and utility science packs.

The Nuclear payload research gives the atomic bomb load. It needs
Expand Orifices 1 and the vanilla Atomic bomb research. It costs 1000
units of 45 seconds, with the science packs of the Atomic bomb research.

| Payload | Loaded with | Hurts | When the monster dies | While it lives |
| --- | --- | --- | --- | --- |
| Explosive | Explosive rocket | Everything, rocks included | One blast of 150 explosion damage within 4 tiles | Nothing |
| Acid | Sulfuric acid barrel | Everything except rocks | Acid pools for 15 s: 10 acid damage every 0.5 s within 3 tiles. They slow the mobile targets they hit: units, characters, cars, tanks, spidertrons and pentapods | A trail: 5 acid damage within 1 tile, once a second |
| Grenade | Grenade | Everything, rocks included | One blast of 60 explosion damage within 6.5 tiles | Nothing |
| Cluster | Cluster grenade | Everything, rocks included | Seven blasts of 35 explosion damage within 6.5 tiles each: one where it dies and six on a ring of 4 tiles around it | Nothing |
| Atomic bomb | Atomic bomb | The blast: everything, rocks included, and your base too. It changes the ground. The fallout: creatures and plants only. It spares rocks and buildings, nests included | The vanilla atomic blast. Then a fallout for 3 minutes: 20 fallout damage every 0.5 s within 12 tiles | It glows and walks at 60% of normal speed |
| Poison | Poison capsule | Creatures and plants only: units, characters, trees and more. Not nests or worms | A poison cloud for 20 s: 8 poison damage every 0.5 s within 11 tiles | An aura: 3 poison damage within 3 tiles, once a second, to at most 8 targets |
| Slowdown | Slowdown capsule | Nothing. It deals no damage | A slowing burst: it slows up to 50 mobile targets within 9 tiles | A puff: it slows up to 8 mobile targets within 4 tiles, once a second |
| Flame | Flamethrower ammo | Everything except rocks | A patch of fire for 10 s: 15 fire damage every 0.5 s within 3 tiles. Up to 10 trees in it catch fire | A fire trail: 8 fire damage within 1 tile, once a second |
| Tesla (Space Age) | Tesla ammo | Creatures only. Not trees, buildings or nests | Arcs that hit up to 10 creatures within 8 tiles for 120 electric damage each | Arcs at up to 3 creatures within 3 tiles: 12 electric damage each, once a second |

A payload hurts your side too. An explosive, grenade, cluster or atomic
death next to your wall damages the wall. What a monster does while it lives
(trail, aura, puff, fire trail and arcs) spares the other tamed monsters
and reaches natives, feral monsters and you. The acid and fire trails
hurt your buildings, and the aura and the arcs hurt your character. A
death effect and a landing spare nobody.

A nest counts as a building. Poison, tesla and the fallout do not hurt it.

Several atomic monsters that die together go off at almost the same
moment, one on each game tick. Many blasts at once can slow the game
while they run. No vanilla entity resists fallout damage.

A slowdown works on biters, spitters, characters, cars, tanks,
spidertrons and pentapods. It does not work on trains, worms or
buildings. The slowdown payload's slow lasts 30 seconds and cuts
movement to a quarter.

Fire hurts creatures, trees, plants and buildings, and not rocks. A
flame death sets up to 10 trees alight with real fire. That fire can
spread into a forest fire. A flame landing sets no tree alight.

The ward recipes of the larvae of MOAR PAYLOADS come with the Stasis
ward and Cryo ward researches, as for the other larvae.

With very many monsters that act while they live, each one hits less
often.

## Two payloads

The Expand Orifices 1 research lets a larva carry two payloads. It needs
MOAR PAYLOADS. It costs 750 units of 30 seconds, with automation,
logistic, military, chemical and utility science packs.

A pair holds at most one of the explosive, grenade, cluster and atomic
payloads. Its other payload is acid, poison, slowdown, flame or, with
Space Age, tesla. No payload goes in twice, and the order does not
matter. So explosive with acid is one larva, and acid with poison is
another. Explosive with grenade does not exist. An atomic bomb goes
only in the first slot.

A recipe for two payloads needs 1 larva, 1 item for each payload and 1
larva rocket casing. It takes 5 seconds for each payload, so 10 seconds
for two.

With two payloads, the monster does what each payload does. When it
dies, both death effects fire. While it lives, the live effect of each
payload runs. Explosive, grenade, cluster and atomic have no live effect, so a
pair with one of them has one live effect. Each species has 39 loaded
larvae with Space Age and 30 without it.

A monster with two payloads goes feral sooner: see
[Feral monsters](Feral-monsters).

## When a rocket lands

A larva rocket lands with a blast of 35 damage within 3.5 tiles. The
blast has its payload's damage type and hurts what that payload hurts,
your own things included. A larva with two payloads lands with one such
blast for each payload. A slowdown landing deals no damage and slows
within the same radius.

The monster then bursts out at the nearest free spot within 8 tiles.
With no free spot, for example in water, each payload of the larva goes
off on the spot. An atomic bomb can wait its turn, one game tick for
each atomic blast before it.

Loaded monsters can attack you: see [Feral monsters](Feral-monsters).
