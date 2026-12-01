# Third-party code and art

## ste80-humanizer checker

- File: `tools/vendor/ste_check.py`, unchanged
- Source: <https://github.com/Dodaios/ste80-humanizer>, file
  `scripts/ste_check.py` at commit
  `6a69c447a3eb24c7d403aea5fc04f965ad6dafcc`
- Licence: MIT, copyright (c) 2026 Dodaios
- Use: the text check (`tools/text_check.py`). It does not ship in the
  mod.

## factorio-test

- File: `tools/vendor/factorio-test_3.2.0.zip`, unchanged
- Source: <https://mods.factorio.com/mod/factorio-test> by GlassBricks
  (<https://github.com/GlassBricks/FactorioTest>)
- Licence: MIT
- Use: the in-game tests (`make ingame`). It does not ship in the mod.

## Pathogen lab (breeding pod)

- Files: `graphics/entity/breeding-pod/`,
  `graphics/icons/breeding-pod.png` (scaled down from the original icon),
  and the building in `graphics/technology/monster-husbandry.png`
- Source: Hurricane046, "Factorio Buildings"
  (<https://www.figma.com/proto/y1IQG08ZG2jIeJ5sTyF4MP/Factorio-Buildings>),
  as packed in the Mod Framework graphics
  (<https://github.com/SimonBrodtmann/mod-framework>, folder
  `mf-buildings-graphics-1/graphics/pathogen-lab/`)
- Licence: CC BY 4.0
  (<https://creativecommons.org/licenses/by/4.0/>), © Hurricane046. The
  Mod Framework documentation states this licence for the pathogen lab
  (<https://github.com/SimonBrodtmann/mod-framework/blob/main/docs/buildings/pathogen-lab/pathogen-lab.md>).
- Changes: we resized the icon to 64 px. The game shows the building at
  5/7 of its drawn size. We made the rubble,
  `pathogen-lab-remnants.png`, from one frame of the animation: we broke
  it into pieces, burnt and moved them, and added pools of green culture.

## Oxidizer (incubator)

- Files: `graphics/entity/incubator/` and `graphics/icons/incubator.png`
- Source: Hurricane046, "Factorio Buildings" (link above), as split and
  repacked by Nullius: Hurricane Reskins (brickbrycebrick), folder
  `graphics/entity/oxidizer/`
- Licence: CC BY 4.0
  (<https://creativecommons.org/licenses/by/4.0/>), © Hurricane046
- Changes: the repack split the original into base, emission and shadow
  sheets. We resized the icon to 64 px. CC BY 4.0 stays with the art
  through the repack. We made the rubble, `oxidizer-remnants.png`, from
  one frame of the base sheet: we broke it into pieces, and burnt and
  moved them.

## Simulation chamber (loading chamber)

- Files: `graphics/entity/loading-chamber/`,
  `graphics/icons/loading-chamber.png`, `sound/loading-chamber/`, and the
  building in `graphics/technology/ordnance-loading.png`
- Source: snouz, Panglia mods on the Factorio mod portal
  (<https://mods.factorio.com/user/snouz>)
- Licence: MIT, as the mod portal states. The download had no licence
  file, so we take the portal licence as the grant (maintainer,
  2026-11-27). See `LICENSE-third-party-MIT.txt`. The building contains parts of
  Hurricane046's art, so those parts are also under CC BY 4.0
  (<https://creativecommons.org/licenses/by/4.0/>), © Hurricane046.
- Changes: new file names. The game shows the building at 4/6 of its
  drawn size. The sounds have no other change.

## Rocket turret (larva launcher)

- Files: `graphics/entity/larva-launcher/`,
  `graphics/icons/larva-launcher.png`, and the turret in
  `graphics/technology/larva-rockets.png`
- Source: hl-Rocket-turret 0.1.2 by hlittlezero
  (<https://mods.factorio.com/mod/hl-Rocket-turret>)
- Licence: MIT, as the mod portal states. The download had no licence
  file, so we take the portal licence as the grant (maintainer,
  2026-11-27). See `LICENSE-third-party-MIT.txt`.
- Changes: we removed the "Hlittlezero" lettering from every frame of
  the attack sheet. New file names. We resized the icon to 64 px. The
  game shows the turret at 3/4 of its drawn size.

## Machine sounds (breeding pod and incubator)

- Files: `sound/breeding-pod/` and `sound/incubator/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences.
- Licences: CC0 1.0 (<https://creativecommons.org/publicdomain/zero/1.0/>),
  CC BY 3.0 (<https://creativecommons.org/licenses/by/3.0/>) and CC BY 4.0
  (<https://creativecommons.org/licenses/by/4.0/>), as each line says.
- Changes: we cut, slowed, filtered and layered the recordings into
  12-second loops that repeat without a gap. `art/scripts/audio/build_real.py`
  makes them.

### Breeding pod

- [ambient bubbling
  liquid.aif](https://freesound.org/people/plamdi1/sounds/95052/) by plamdi1,
  CC0 1.0
- [air pump drone and
  hum.aif](https://freesound.org/people/Tomlija/sounds/101278/) by Tomlija, CC
  BY 3.0
- [Boiling Water, Large,
  A.wav](https://freesound.org/people/InspectorJ/sounds/412843/) by InspectorJ,
  CC BY 4.0
- [Hot Bubbling Mud](https://freesound.org/people/Breviceps/sounds/456806/) by
  Breviceps, CC0 1.0

### Incubator

- [Refrigerator.wav](https://freesound.org/people/jakobhandersen/sounds/133827/)
  by jakobhandersen, CC0 1.0
- [Glass Knock](https://freesound.org/people/IMALUIGI/sounds/367704/) by
  IMALUIGI, CC0 1.0
- [Eggs' Crackles](https://freesound.org/people/tomattka/sounds/401142/) by
  tomattka, CC0 1.0
- [MACHFan_Fan-Heater_ZOOM-F3_SC140_XY.wav](https://freesound.org/people/DBS_Sounds/sounds/672903/)
  by DBS_Sounds, CC BY 4.0
- [Bucket 0186](https://freesound.org/people/Dreadwolf910/sounds/825183/) by
  Dreadwolf910, CC0 1.0

## Larva launcher sounds (shot and landing)

- Files: `sound/larva-launcher/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences.
- Licences: CC0 1.0, CC BY 3.0 and CC BY 4.0, as each line says. The
  section above links the licence texts.
- Changes: we cut, slowed, filtered and layered the recordings into four
  shots and four landings. `art/scripts/audio/build_shots.py` makes them.

- [20061111AirCompressorRelease.wav](https://freesound.org/people/daveincamas/sounds/25709/)
  by daveincamas, CC BY 4.0
- [splats.wav](https://freesound.org/people/FreqMan/sounds/42962/) by FreqMan,
  CC BY 4.0
- [Huge rocket
  launcher.wav](https://freesound.org/people/CGEffex/sounds/100772/) by CGEffex,
  CC BY 4.0
- [release_air_pffft.wav](https://freesound.org/people/reg7783/sounds/131302/)
  by reg7783, CC0 1.0
- [Splat.wav](https://freesound.org/people/Audionautics/sounds/133968/) by
  Audionautics, CC BY 3.0
- [depressurized and pressurized air tank
  ST.aif](https://freesound.org/people/alexmol/sounds/140578/) by alexmol, CC0
  1.0
- [Grenade Launcher](https://freesound.org/people/LeMudCrab/sounds/163458/) by
  LeMudCrab, CC0 1.0
- [Blood_splat_017a.wav](https://freesound.org/people/AlienXXX/sounds/198829/)
  by AlienXXX, CC BY 4.0
- [Dropping Body in
  Mud.wav](https://freesound.org/people/jjhouse4/sounds/203040/) by jjhouse4, CC
  BY 4.0
- [rpg launcher  three
  shots.wav](https://freesound.org/people/klangfabrik/sounds/249298/) by
  klangfabrik, CC0 1.0
- [Missile](https://freesound.org/people/Jacco18/sounds/428360/) by Jacco18, CC0
  1.0
- [Mud Splat](https://freesound.org/people/Breviceps/sounds/445109/) by
  Breviceps, CC0 1.0
- [Wet Splat](https://freesound.org/people/JustInvoke/sounds/446115/) by
  JustInvoke, CC BY 4.0
- [Step on a slug (Splat!)
  1](https://freesound.org/people/Breviceps/sounds/447929/) by Breviceps, CC0
  1.0
- [Step on a slug (Splat!)
  2](https://freesound.org/people/Breviceps/sounds/447930/) by Breviceps, CC0
  1.0
- [BODY FALL - V HVY -
  DIRT](https://freesound.org/people/leonelmail/sounds/504626/) by leonelmail,
  CC0 1.0
- [Heavy, wet
  impact.wav](https://freesound.org/people/puppetmaster685719/sounds/626405/) by
  puppetmaster685719, CC0 1.0
- [Gore Impact - "LOT OF
  HEART"](https://freesound.org/people/magnuswaker/sounds/641046/) by
  magnuswaker, CC0 1.0
- [Rocket Launch](https://freesound.org/people/qubodup/sounds/840511/) by
  qubodup, CC0 1.0

## Larva flare sounds (remote click, flare landing, burning hiss)

- Files: `sound/larva-flare/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences.
- Licences: CC0 1.0 and CC BY 4.0, as each line says. The machine sounds
  section links the licence texts.
- Changes: we cut, filtered, pitched and layered the recordings into four
  clicks, four landings and four pieces of hiss.
  `art/scripts/audio/build_flare_sounds.py` makes them. Then we put
  0.45 seconds of silence before each landing with ffmpeg
  (`adelay=450`), so the clink comes when the falling stick lands.

- [pen2.wav](https://freesound.org/people/yaron_elh/sounds/85066/) by yaron_elh,
  CC0 1.0
- [oneSparkler.flac](https://freesound.org/people/RytmenPinnen/sounds/102264/)
  by RytmenPinnen, CC0 1.0
- [metal pipe
  foley.wav](https://freesound.org/people/Alternicity/sounds/133101/) by
  Alternicity, CC0 1.0
- [Pen_click_3.wav](https://freesound.org/people/deleted_user_2104797/sounds/164643/)
  by deleted_user_2104797, CC0 1.0
- [Iron Bar Drop onto Wood & Straw
  Floor](https://freesound.org/people/dkudos/sounds/213124/) by dkudos, CC0 1.0
- [Match - Strike and Light
  02.wav](https://freesound.org/people/JarredGibb/sounds/248236/) by JarredGibb,
  CC0 1.0
- [small metal object fall
  ](https://freesound.org/people/nicktermer/sounds/259553/) by nicktermer, CC0
  1.0
- [sparkler_fuse_nm.wav](https://freesound.org/people/Alex_hears_things/sounds/316682/)
  by Alex_hears_things, CC0 1.0
- [Road Flare1](https://freesound.org/people/theshaggyfreak/sounds/317834/) by
  theshaggyfreak, CC BY 4.0
- [ROAD FLARE.wav](https://freesound.org/people/frankelmedico/sounds/348766/) by
  frankelmedico, CC0 1.0
- [road flare ignite
  burns.wav](https://freesound.org/people/frankelmedico/sounds/348767/) by
  frankelmedico, CC0 1.0
- [Metal Rod and Old Tube Contact -
  Snare](https://freesound.org/people/Mrguff/sounds/369708/) by Mrguff, CC0 1.0
- [Pen Click](https://freesound.org/people/LexzachGames/sounds/431492/) by
  LexzachGames, CC0 1.0
- [Clicking a pen](https://freesound.org/people/freemaster2/sounds/487213/) by
  freemaster2, CC0 1.0
- [Match strike](https://freesound.org/people/Bertsz/sounds/524306/) by Bertsz,
  CC0 1.0

## Item sounds (eggs, larvae, loaded larvae, chow)

- Files: `sound/items/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences.
- Licences: CC0 1.0 and CC BY 4.0, as each line says. The machine sounds
  section links the licence texts.
- Changes: we cut, trimmed, pitched and layered the recordings into short
  pick-up and drop sounds. `art/scripts/audio/build_item_sounds.py` makes
  them.

- [metal pipe
  foley.wav](https://freesound.org/people/Alternicity/sounds/133101/) by
  Alternicity, CC0 1.0
- [Jelly Wobbling on Plate
  2.wav](https://freesound.org/people/lolamadeus/sounds/181918/) by lolamadeus,
  CC0 1.0
- [Chicken Meat Slime](https://freesound.org/people/qubodup/sounds/211605/) by
  qubodup, CC0 1.0
- [egg carton open
  140219_0094.wav](https://freesound.org/people/klankbeeld/sounds/249769/) by
  klankbeeld, CC BY 4.0
- [small metal object fall
  ](https://freesound.org/people/nicktermer/sounds/259553/) by nicktermer, CC0
  1.0
- [Tomato
  squish;wet.wav](https://freesound.org/people/HonorHunter/sounds/271666/) by
  HonorHunter, CC0 1.0
- [Glass Knock](https://freesound.org/people/IMALUIGI/sounds/367704/) by
  IMALUIGI, CC0 1.0
- [Eggs' Crackles](https://freesound.org/people/tomattka/sounds/401142/) by
  tomattka, CC0 1.0
- [Mud Splat](https://freesound.org/people/Breviceps/sounds/445109/) by
  Breviceps, CC0 1.0
- [Step on a slug (Splat!)
  1](https://freesound.org/people/Breviceps/sounds/447929/) by Breviceps, CC0
  1.0
- [Step on a slug (Splat!)
  2](https://freesound.org/people/Breviceps/sounds/447930/) by Breviceps, CC0
  1.0
- [Egg carton 1.m4a](https://freesound.org/people/TiidWunduniik/sounds/489547/)
  by TiidWunduniik, CC0 1.0
- [Wet spaghetti being moved around
  FOODIngr.wav](https://freesound.org/people/JoshvanHansen/sounds/538708/) by
  JoshvanHansen, CC0 1.0
- [Falling object 01.wav](https://freesound.org/people/Geenburg/sounds/538859/)
  by Geenburg, CC BY 4.0
- [Touching and stirring wet
  food](https://freesound.org/people/csigusz_foxoup/sounds/711416/) by
  csigusz_foxoup, CC0 1.0

## Sounds of monsters coming out (egg hatch, larva burst)

- Files: `sound/hatching/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences.
- Licences: CC0 1.0 and CC BY 4.0, as each line says. The machine sounds
  section links the licence texts.
- Changes: we cut, pitched and layered the recordings into four egg
  hatches and four larva bursts. `art/scripts/audio/build_hatch_sounds.py`
  makes them.

- [rip_tear FLESH!.wav](https://freesound.org/people/aust_paul/sounds/30931/) by
  aust_paul, CC0 1.0
- [eggs cracking.WAV](https://freesound.org/people/krb21/sounds/118608/) by
  krb21, CC0 1.0
- [Impacts_Slushy_Orange_002.wav](https://freesound.org/people/duckduckpony/sounds/204041/)
  by duckduckpony, CC BY 4.0
- [Egg cracking.wav](https://freesound.org/people/FngerSounds/sounds/250133/) by
  FngerSounds, CC0 1.0
- [Step on a slug (Splat!)
  1](https://freesound.org/people/Breviceps/sounds/447929/) by Breviceps, CC0
  1.0
- [Step on a slug (Splat!)
  2](https://freesound.org/people/Breviceps/sounds/447930/) by Breviceps, CC0
  1.0
- [splash.flac](https://freesound.org/people/drummy/sounds/458894/) by drummy,
  CC0 1.0
- [Pound of Flesh 2](https://freesound.org/people/magnuswaker/sounds/528263/) by
  magnuswaker, CC0 1.0
- [Gut Rip (Unbladed)](https://freesound.org/people/magnuswaker/sounds/530919/)
  by magnuswaker, CC0 1.0
- [Gushing Flesh](https://freesound.org/people/magnuswaker/sounds/563315/) by
  magnuswaker, CC0 1.0
- [Squelching SFX
  [6]](https://freesound.org/people/SoundDesignForYou/sounds/649982/) by
  SoundDesignForYou, CC0 1.0
- [egg hatching
  OWI.wav](https://freesound.org/people/nayahnaidoo/sounds/656049/) by
  nayahnaidoo, CC0 1.0

## Feral sounds (shared warning, biter, spitter)

- Files: `sound/feral/`.
- Source: recordings from Freesound (<https://freesound.org>), listed
  below with their authors and licences. They are animal recordings, with
  no human voices.
- Licences: CC0 1.0 and CC BY 4.0, as each line says. The machine sounds
  section links the licence texts.
- Changes: we cut, slowed, filtered and layered the recordings until they
  no longer sound like the animals. `art/scripts/audio/build_feral_sounds.py`
  makes them.

- [rip_tear FLESH!.wav](https://freesound.org/people/aust_paul/sounds/30931/) by
  aust_paul, CC0 1.0
- [belly_monologue_stereo.wav](https://freesound.org/people/sirplus/sounds/90644/)
  by sirplus, CC0 1.0
- [Dogs growling.wav](https://freesound.org/people/juskiddink/sounds/121565/) by
  juskiddink, CC BY 4.0
- [catHisses1.wav](https://freesound.org/people/Zabuhailo/sounds/146963/) by
  Zabuhailo, CC0 1.0
- [Lion Roar](https://freesound.org/people/qubodup/sounds/212764/) by qubodup,
  CC BY 4.0
- [wolf-growl.wav](https://freesound.org/people/newagesoup/sounds/338674/) by
  newagesoup, CC BY 4.0
- [Chicken Scream - Roar](https://freesound.org/people/Henlord/sounds/413826/)
  by Henlord, CC0 1.0
- [digestion belly stomach
  sounds](https://freesound.org/people/Garuda1982/sounds/523824/) by Garuda1982,
  CC0 1.0
- [Elephant Trumpets
  Growls.flac](https://freesound.org/people/D.jones/sounds/527845/) by D.jones,
  CC0 1.0
- [Pound of Flesh 2](https://freesound.org/people/magnuswaker/sounds/528263/) by
  magnuswaker, CC0 1.0
- [Snake hissing.mp3](https://freesound.org/people/schreibsel/sounds/540162/) by
  schreibsel, CC0 1.0
- [Snake Hiss](https://freesound.org/people/xoiziox/sounds/553374/) by xoiziox,
  CC0 1.0
- [Eagle s.mp3](https://freesound.org/people/GrayEpic/sounds/697363/) by
  GrayEpic, CC0 1.0
- [Angry snake hissing.
  OWI.wav](https://freesound.org/people/JesterWhoo/sounds/706977/) by
  JesterWhoo, CC0 1.0

## Own art

We made the item icons in `graphics/icons/` that the sections above do
not name, and `graphics/technology/stasis-ward.png`, for this mod. We
rendered them in Blender from our own models, with no third-party meshes
or textures. They have the same licence as the mod. The other three
technology icons put a frame of the building art above beside our own
renders. The building in each keeps its own credit and licence.

We also made the larva flare's sprites and smoke in
`graphics/entity/larva-flare/` for this mod. A Python script in
`art/scripts/flare/` drew them, with no third-party art. They have the
same licence as the mod.

## Portal pictures

The pictures in `art/portal/` and `thumbnail.png` are for the mod portal
page and the README. The pictures in `wiki/images/` are smaller copies of
two of them for the wiki. Python scripts in `art/scripts/portal/`
composed them from these sources:

- In-game screenshots that the scenarios in `art/scripts/portal/` took.
  They show Factorio's own art, © Wube Software Ltd. The chosen screenshots
  are in `art/renders/portal-shots/`.
- The mod's own renders and icons, credited above.
- Two fonts under the SIL Open Font Licence 1.1:
  [Big Shoulders](https://github.com/xotypeco/big_shoulders) by Patric
  King (XOtype) and [IBM Plex Mono](https://github.com/IBM/plex) by IBM. The
  pictures contain text set in them. The repository does not ship the
  font files.
