# Feral monsters

A tamed monster fights the natives for you until it goes feral.

## When a monster goes feral

- **You come too close.** A player with a character counts when they
  come within the monster's feral radius. In a vehicle, the vehicle's
  position counts.
- **It has nothing to fight.** It goes feral after 5 minutes with no
  natives within 32 tiles.
- **By chance.** Each minute, a 0.2% chance for each payload.

| Monster size | Feral radius |
| --- | --- |
| Small | 5 tiles |
| Medium | 6 tiles |
| Big | 7 tiles |
| Behemoth | 8 tiles |

A monster with two payloads has a radius 2 tiles larger, and its chance
of going feral by itself is twice as high.

A monster that goes feral shows "Feral!" for 3 seconds and screeches a
warning in the voice of its species.

## What a feral monster does

A feral monster joins the feral force, which all feral monsters share.
It is at war with everyone except neutral things such as trees and
rocks: the natives, you, and your tamed monsters. It hunts the nearest
enemy within 64 tiles. If an attack fails, it wanders for about 50
seconds and then hunts again.

Its payload still goes off when it dies, and its live effects (trail,
aura, fire trail or arcs) now hurt your tamed monsters too. Its slowdown
aura slows them. Spawners that feral monsters
destroy drop no eggs.

Keep your distance from your own monsters, and fire them where the
natives are with the [larva launcher](Larva-launcher).
