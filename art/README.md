# Abominable Ordnance art sources

These files made the v1 graphics in `graphics/`. They come from a
claude.ai cloud session, so the scripts use paths under `/home/claude/`.
Change those paths before you run them.

The scripts record how we made the art. They have no tests. They get
tests when we rebuild the sprite tooling (see the 3.0.0 section of
`ROADMAP.md`). The mod zip does not ship this
folder.

## Scripts

- `scripts/icons/blender_icons.py`: the larva, egg and loaded larva
  (capsule) icons. The `COL` table has the colour per species, and it
  includes `neutral`.
- `scripts/icons/blender_items2.py`: the wards and the larva rocket.
  `rocket-tint` renders the tint layers one at a time. Set `PART` (for
  example `larva`, `band_rear`, `band_front`), `BODY=grey` and
  `BANDW=0.24`. Without `PART` it renders the base layer.
  Example:

  ```sh
  PART=larva BODY=grey BANDW=0.24 PYTHONPATH=. \
    python blender_items2.py rocket-tint neutral out.png
  ```

- `scripts/icons/tint_preview.py`: the species tint palette and the tint
  previews.
- `scripts/icons/*_sheet.py`, `combined.py`, `body_compare.py`: contact
  sheets for the comparisons.
- `scripts/tech/tech.py`: the four 256 px technology icons, built from
  the renders and the building sheets.
- `scripts/detext/detext.py`: removes the "Hlittlezero" lettering from the
  rocket turret frames. It finds the letters with an OpenCV black-hat
  filter and paints over them with OpenCV.
- `scripts/workbench/pack.py`: packs sprite sheets into small WebP files
  for the workbench.

## Requirements

- Python 3.11 or later, with `pip install bpy==5.2.4 pillow numpy`.
  The Blender module (bpy) renders headless with Cycles.
- `opencv-python-headless` for `detext.py`.
- Run the scripts with `PYTHONPATH=.` from their folder, because they
  import each other.

## Renders

The full-size renders. The repository icons are these renders at 64 px:

- `renders/icons/bl/`: larva, egg and capsule for biter and spitter.
- `renders/icons/bl3/`: the stasis ward and cryo ward canisters.
- `renders/icons/bl4/`: the D1 rocket designs.
- `renders/icons/bl7/`: the fixed larva tint layer.
- `renders/final/rocket/`: the four rocket tint layers at 640 px.
- `renders/tech/`: the technology icon options. `final/` has the chosen
  ones.

## Workbench

`workbench-site/` is the source of the "Abominable Ordnance Machines"
workbench page: open `index.html` from a local web server, for example
`python3 -m http.server`.

## Licences

The scripts and own renders have the same licence as the mod. The
workbench assets come from the third-party art in `THIRD_PARTY.md`, with
the same credits and licences.

## Art for release 1.0.0

`art/BRIEF-1.0.0.md` asked for these. The maintainer chose them on
2026-11-28.

- `scripts/icons/blender_brief.py` renders monster chow, spitter chow and
  the larva targeting remote. The chosen ones are `chow-trough`,
  `spitter-trough` and `remote-laser` (a laser pointer, as for cats).
- `scripts/rubble/rubble.py` makes the rubble from a frame of each
  building. The chosen style is `collapsed`, with seed 3.
- `renders/brief/` has the full-size renders, and the options that the
  maintainer did not choose.
- The larva flare gets no icon of its own. It is hidden, and it uses the
  larva targeting remote icon, as the vanilla artillery flare uses the
  vanilla remote icon.

## Larva flare in the world

The maintainer wants the larva flare to show in the world, on the
target cross, for larva launchers only. On 2026-11-28 the maintainer
chose version 3 of these three:

1. **Lure flare.** A slim, grimy flare stick falls onto the target, then
   burns with orange smoke and an orange glow.
2. **Laser dot.** A red dot pulses and twitches on the target, as for
   cats, and singes the ground a little.
3. **Both (chosen).** The dot marks the target, and the flare lands just
   behind it.

The flare keeps burning until the loaded rocket lands on it. The sheets
are in `graphics/entity/larva-flare/`. Version 3 uses all of them.

All sheets are 128 px per tile, for scale 0.25. Each has 16 frames,
4 per line. A shift is in tiles at 128 px per tile.

| File | Frame (px) | Draw as | Shift (tiles) |
| --- | --- | --- | --- |
| `larva-flare-lure-1.png` to `-3.png` | 64 × 96 | normal, 3 variations | (0, -0.28125) |
| `larva-flare-lure-1-shadow.png` to `-3-shadow.png` | 128 × 96 | shadow, one per variation | (0.25, -0.28125) |
| `larva-flare-lure-1-glow.png` to `-3-glow.png` | 64 × 96 | glow, additive | (0, -0.28125) |
| `larva-flare-lure-ground-glow.png` | 384 × 384 | glow, additive | (0, 0) |
| `larva-flare-lure-light.png` | 384 × 384 | light | (0, 0) |
| `larva-flare-smoke.png` | 64 × 64 | a trivial smoke | none |
| `larva-flare-dot.png` | 64 × 64 | glow, additive | (0, 0) |
| `larva-flare-dot-light.png` | 128 × 128 | light | (0, 0) |
| `larva-flare-dot-scorch.png` | 64 × 64 | normal, on the ground | (0, 0) |

`scripts/flare/flare_sheets.py` makes the sheets from the Blender renders
of `scripts/icons/blender_brief.py` (`flare-stick`, with `TILT` for each
variation). `scripts/flare/flare_preview.py` shows the three versions by
day and at night from the sheets. While the lure flare falls, its smoke
must follow it. Each puff starts at the burning tip, at the flare's
height, and hangs there. So the puffs draw a trail.

## Machine sounds

The maintainer chose these on 2026-11-28, from loops made of Freesound
recordings (CC0 and CC BY):

- **Breeding pod:** a bubbling vat. Water on the boil and hot mud, slowed so
  the liquid sounds thick, over an air pump, with a big, slow bubble now
  and then.
- **Incubator:** a breathing heater. A fan heater that swells and falls
  every four seconds, over a fridge hum, with eggshells crackling and a
  few knocks from inside.

Each machine has a working loop and a quieter idle loop, as the loading
chamber has. The working loops are at -30 LUFS and the idle loops at
-36 LUFS, the same as the loading chamber's sounds. The files are in
`sound/breeding-pod/` and `sound/incubator/`.

`scripts/audio/collect.py` searches Freesound for candidates.
`scripts/audio/build_real.py` builds the loops: `pod_a`, `pod_a_idle`,
`inc_c` and `inc_c_idle` are the chosen ones. `scripts/audio/sources.json`
lists the recordings in the chosen loops, with their authors, links and
licences. `THIRD_PARTY.md` has the same list.

## Larva launcher sounds

The maintainer chose these on 2026-11-28: four shots and four landings,
made from Freesound recordings (CC0 and CC BY). The code picks one of the
four at random each time.

- **Shot** (about 2 seconds): a heavy launch thump, a burst of air, a wet
  squelch as the larva leaves the tube, and the rocket's hiss as it flies
  off. It replaces the vanilla artillery cannon sound.
- **Landing** (about half a second): one heavy, wet impact with a splat.
  It plays where the larva lands, before the payload goes off.

The files are in `sound/larva-launcher/`. The shots are at
about -13 dBFS and the landings at about -16 dBFS over their loudest
0.4 seconds, with peaks at -1 dB. Set the final volume in the game,
against the vanilla artillery.

`scripts/audio/build_shots.py` makes them. `scripts/audio/collect2.py`
and `collect3.py` found the candidates. `scripts/audio/sources.json`
lists the recordings.

## Larva flare sounds

The maintainer chose these on 2026-11-28. Each sound has four variations,
and the code picks one at random.

- **Remote click** (`larva-remote-click-*.ogg`, 0.2 seconds): the laser
  pointer's button when the player uses the larva targeting remote.
- **Flare landing** (`larva-flare-landing-*.ogg`, 1.5 seconds): a small
  metal clink, then the flare catches light.
- **Burning hiss** (`larva-flare-hiss-*.ogg`, 1.25 seconds each): pieces
  of hiss with 0.25-second fades. Started once a second, they overlap
  into one steady hiss, within about 3 dB. The hiss ends about a second
  after the last piece starts, so it stops soon after the larva lands.

The files are in `sound/larva-flare/`. Each flare landing there starts
with 0.45 seconds of silence (ffmpeg `adelay=450`), the 27 ticks that the
stick takes to fall, so the clink comes when it lands.
`scripts/audio/build_flare_sounds.py` makes them.

## Item sounds

The maintainer chose these on 2026-11-28. Each item group has a pick-up
sound and a drop sound, with three variations each. When the player
moves an item inside the inventory, the item plays its pick-up sound.

| Group | Pick up | Drop |
| --- | --- | --- |
| Eggs | a light tick of shell on cardboard | a small, hollow shell tap |
| Larvae | a small squelch | a wet plop |
| Loaded larvae | a light metal clink, the larva shifting inside | a dull clunk with a squelch |
| Monster chow and spitter chow | a moist scoop | a sloppy plop |

The files are `<group>-pick-<n>.ogg` and `<group>-drop-<n>.ogg`, with the
groups `egg`, `larva`, `loaded-larva` and `chow`. They are in
`sound/items/`. They are short (0.1 to 0.3 seconds) and quiet:
the loudest 0.1 seconds of each is at -20 dBFS.
`scripts/audio/build_item_sounds.py` makes them.

## Sounds of monsters coming out

The maintainer chose these on 2026-11-28. Each has four variations, and
the code picks one at random.

- **Egg hatch** (`egg-hatch-*.ogg`, about 0.8 seconds): an egg spoils and
  a wild monster comes out. A quick run of shell cracks, then a wet
  membrane tears and something slides out.
- **Larva burst** (`larva-burst-*.ogg`, about 0.6 seconds): a loaded larva
  lands and the loaded monster comes out. A flesh tear, a gush and a
  squelch. It plays just after the landing splat.

The files are in `sound/hatching/`.
`scripts/audio/build_hatch_sounds.py` makes them.

## Feral sounds

The maintainer chose these on 2026-11-28. When a loaded monster goes
feral, a shared warning plays for every species. The species' own voice
plays on top of it, 0.1 seconds later. Each has three variations, and the
code picks one at random.

- **Warning** (`feral-sting-*.ogg`, about 0.6 seconds): a wet snap and a
  short screech that grows louder. The same for every monster, so the
  player knows at once that something went feral.
- **Biter** (`feral-biter-*.ogg`, about 1.6 seconds): a snarl that swells
  into a roar, over a deep rumble.
- **Spitter** (`feral-spitter-*.ogg`, about 1.4 seconds): an angry hiss
  with a hissing attack and a wet gurgle.

The files are in `sound/feral/`.
`scripts/audio/build_feral_sounds.py` makes them.

## Sounds still to make

- **Feral voices for the later species.** Worms, pentapods and the
  demolisher hatchling come in versions 2 and 3, and each needs its own
  feral voice to go on top of the shared warning. Hybrids could use the
  voice of one parent.

## Portal pictures

The pictures in `art/portal/` and the mod's `thumbnail.png` come from
the scripts in `art/scripts/portal/`:

- `scenario-nuke.lua` and `scenario-poison.lua`: scenarios that stage a
  fight in the game and take the screenshots with `game.take_screenshot`.
  The chosen frames are in `art/renders/portal-shots/`.
- `splash.py`, `realnuke.py`, `crest2.py`, `crest3.py` and `abom.py`:
  compose the launch banner, the crest, the thumbnail and "Who's that
  Abomination?!" from the screenshots, the mod's renders and two fonts
  (Big Shoulders and IBM Plex Mono, both under the SIL Open Font
  Licence). Each script's first lines give its arguments. Get the two
  fonts from the links in `THIRD_PARTY.md`. `crest3.py` with no variant
  also makes `fog`, which needs a frame that is not kept: pass `combo`.

The scripts write working names. These became the committed files:

| Script output | Committed as |
| --- | --- |
| `realnuke.py`: `a2-launch-day-ingame-1920x1080.png` | `art/portal/launch-day-1920x1080.png` |
| `realnuke.py`: `a2-launch-day-ingame-square-1080.png` | `art/portal/launch-day-square-1080.png` |
| `realnuke.py`: `a2-launch-day-ingame-thumbnail-144.png` | `thumbnail.png` |
| `crest3.py combo`: `b4-crest-poison-combo-1024.png` | `art/portal/crest-poison-1024.png` |
| `crest3.py combo`: `b4-crest-poison-combo-thumbnail-144.png` | `art/portal/crest-poison-thumbnail-144.png` |
| `abom.py`: `c2-whos-that-ingame-1920x1080.png` | `art/portal/whos-that-abomination-1920x1080.png` |
| `abom.py`: `c2-whos-that-ingame-square-1080.png` | `art/portal/whos-that-abomination-square-1080.png` |

The wiki shows smaller copies of two of these pictures. For
`launch-day` and for `whos-that-abomination`, this command makes the
copy:

```bash
magick art/portal/launch-day-1920x1080.png -resize 1280x720 -strip \
  -quality 85 wiki/images/launch-day.jpg
```

The scripts also make earlier takes (`a-`, `b-`, `b3-`, `c-`) that the
maintainer did not choose.

`art/portal/phone-call.txt` holds the maintainer's flavour text for the
Monster husbandry research.
