# Abominable Ordnance

You breed the planet's monsters in your base, stuff them with ordnance,
and fire them at the natives. A biter loaded with an explosive rocket
blows up on death.

> **Warning:** Until version 3.0.0, an update can break your saves. A new
> version can change buildings, items and recipes without a migration for
> old saves.

## What the mod does

- **Eggs.** With the Monster husbandry research, native biter and spitter
  spawners that you destroy drop eggs. A breeding pod feeds an egg with
  chow and gives you more eggs. With Space Age, it also adopts the
  vanilla biter egg.
- **Larvae.** An incubator makes a larva from eggs. Eggs and larvae
  spoil. Spoiled eggs and larvae hatch wild monsters that attack your
  base.
- **Larva rockets.** The loading chamber loads a larva with an explosive
  rocket, a sulfuric acid barrel or a poison capsule.
- **The larva launcher.** It fires larva rockets at nests and worms in
  range, and at spots that you mark with the larva targeting remote. The
  monster lands, fights the natives and spares players. When it dies, its
  payload goes off.
- **Feral monsters.** A loaded monster goes feral when you stand too
  close, when it has nothing to fight for too long, or by chance. Then it
  attacks you and your buildings.
- **Wards.** A stasis ward makes an egg, a larva or a larva rocket spoil
  much more slowly. With Space Age, a cryo ward slows it even more.

The mod runs in Factorio 2.1. You must own the Space Age expansion,
because the mod uses spoilage. You do not have to enable Space Age in
your game. Its buildings cannot stand on Aquilo or on space platforms.

The [player's guide](https://github.com/vetkat/abominable-ordnance/wiki)
has the numbers, the research order and a first setup.

## Links

- [Player's guide](https://github.com/vetkat/abominable-ordnance/wiki)
- [Source code and issues](https://github.com/vetkat/abominable-ordnance)
- [Changelog](https://github.com/vetkat/abominable-ordnance/blob/main/CHANGELOG.md)
- [Roadmap](https://github.com/vetkat/abominable-ordnance/blob/main/ROADMAP.md)

## Credits

Other people made the art and the sounds that this mod starts from.

- **Building sprites.** Artists drew them, and other mods published them
  under open licences: Hurricane046 (CC BY 4.0), snouz (MIT) and
  hlittlezero (MIT).
- **Sounds.** People recorded them, and Freesound publishes them under
  CC0 1.0, CC BY 3.0 or CC BY 4.0. The loading chamber's sounds come from
  snouz's mod (MIT).
- **Portal pictures.** The in-game screenshots show Factorio's own art,
  by Wube Software. The two fonts are under the SIL Open Font Licence.

`THIRD_PARTY.md` in the repository names each source, its author,
its licence and the changes.

## Use of generative AI

The author made this mod with generative AI. This section says what a
model made, what the author did, and what the scripts did to each
asset. The Credits section above says where the assets come from.

**What a model made.** Claude (Anthropic), through Claude Code and the
Claude app, wrote:

- the code: the Lua of the mod, its tests, and the build and CI tools
- the technical text: the specs, the plans, the changelog and the
  README
- the first draft of the design document, which the author then edited
  heavily
- the names and descriptions in the game so far
- the scripts that made the mod's own pictures and sounds (see below)

**What the author did.** The author:

- had the idea for the mod
- made every design decision and shaped the design document
- chose each picture and sound from the options a model offered
- set the rules that the work follows
- read and approved part of the changes
- tested the mod in the game

**Who reviewed the rest.** Claude reviewed the changes that the author
did not read. Fresh Claude subagents, without the earlier context,
checked each code change. Each one checked the rules for the files it
changed: multiplayer safety, save compatibility, mod compatibility,
performance (UPS), test quality and security. Small documentation
changes got a single review.

The design document, the specs and the plans also went through the
Elephant-Goldfish Model. Google publishes this open-source review
method, but it is not an officially supported Google product. It runs
as a Claude Code plugin, so its reviewers ran on Claude too.

**Creative text.** The author writes the creative text, such as flavour
text in the game. A model may polish the wording.

**What the scripts did.**

- **Building sprites.** Scripts that a model wrote resized the sprites of
  the artists in the credits, removed a name lettering, and made the
  rubble from them.
- **Icons and technology icons.** Blender scripts that a model wrote
  rendered them from models that the scripts build. No third-party
  meshes or textures went into them. Three technology icons also show a
  frame of a building sprite above.
- **The larva flare.** A Python script that a model wrote drew its
  sprites and its smoke. No third-party art went into them.
- **Portal pictures.** Python scripts that a model wrote composed them
  from in-game screenshots, the mod's own renders and two fonts.
- **Sounds.** Scripts that a model wrote cut, slowed, filtered and
  layered the recordings in the credits.
- **No generated images or audio.** No image or audio generator made any
  asset.

The scripts are in `art/`.

**How you can check it.** Generated code can make claims that nobody
checked. So the mod does not ask you to trust it:

- Tests outside the game cover the mod's rules, such as what hatches, how
  far a launcher reaches and what a payload hits. The build fails when
  these tests cover less than 90% of the rule code.
- A test checks that the rule code never names the game's API, so it
  runs in plain Lua outside the game. The tests above run the real
  rules, not a copy of them.
- Tests in a headless Factorio 2.1 build the machines, hatch the
  monsters and fire the launchers, with and without Space Age.
- Every change must pass all of these checks on GitHub before it reaches
  the main branch.
- The code, the tests, the specs and the Elephant-Goldfish review
  reports are [on GitHub](https://github.com/vetkat/abominable-ordnance).
  The code is under the MIT licence. The art and the sounds keep the
  licences in `THIRD_PARTY.md`.
- The reports record what each review of a spec found, and most record
  what changed. Each pull request records the code review's verdict for
  each rule.

None of this makes the mod correct, but you can check it. Multiplayer has
no test yet, and no test loads a save from an older version. If you try
either, report what happens.
