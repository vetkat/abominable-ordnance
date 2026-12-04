# Abominable Ordnance

![Abominable Ordnance](art/portal/launch-day-1920x1080.png)

A Factorio mod. You breed the planet's monsters in your base, stuff them
with ordnance, and fire them at the natives. A biter loaded with an
explosive rocket blows up on death. In a later version, you crossbreed
everything into one final Abomination.

## Status

Release 1.0.0 ships design version 1. It has its own icons and sounds,
and building graphics from openly licensed mods.

You breed eggs and larvae, load them with three payloads, and fire them
from the larva launcher. Loaded monsters can go feral. The stasis and cryo
wards slow the spoil timer. The mod runs in Factorio 2.1. You must own the
Space Age expansion, but you can play with Space Age off. See the
[roadmap](ROADMAP.md) for later versions.

> **Warning:** Until version 3.0.0, an update can break your saves. A new
> version can change buildings, items and recipes without a migration for
> old saves.

## Install

Install the mod from the mod portal in the game. You can also download
the zip from the [GitHub releases][releases] and put it in your Factorio
`mods` folder. The mod needs Factorio 2.1 and the Space Age expansion:
it uses spoilage, which is part of the expansion. You do not have to
enable Space Age in your game.

[releases]: https://github.com/vetkat/abominable-ordnance/releases

## Development

The tools, on Arch Linux:

```bash
sudo pacman -S lua52 lua52-busted luacheck luarocks lychee lua-language-server
sudo pacman -S ruby nodejs npm python-pytest python-pytest-xdist python-yaml poppler
gem install mdl
luarocks --lua-version 5.2 install --local luacov
npm ci
make setup
```

`make setup` turns on the git hook in `.githooks/`, which runs
`make fast` before each commit.

Optional, for Claude Code: [Serena](https://github.com/oraios/serena)
lets an agent read Lua code by symbol, which uses fewer tokens.

```bash
uv tool install git+https://github.com/oraios/serena
serena setup claude-code
serena project create --language lua --index .
```

| Target | What it runs | When it runs |
| --- | --- | --- |
| `make setup` | Sets `core.hooksPath` to `.githooks` | once, after a clone |
| `make text` | mdl, the text check, lychee in offline mode | in `make fast`, CI job `text` |
| `make lua` | luacheck, StyLua, LuaLS (after it builds the API folder if needed), busted under Lua 5.2 | in `make fast`, CI job `lua` |
| `make coverage` | busted again with coverage, then the coverage floor | in `make check`, CI job `lua` |
| `make tools` | pytest on all cores without the gate tests, `check_version.py` without a tag | in `make fast`, CI job `tools` |
| `make gates` | The gate tests that need LuaLS, StyLua and the API folder | in `make check`, CI job `lua` |
| `make api NAME=<name>` | Prints one Factorio API entry, or the closest names | before you use an API name |
| `make format` | Rewrites the Lua files in the repository's format | before you stage Lua |
| `make fast` | Each step of `make text`, `make lua` and `make tools`, at the same time | every commit (git hook) |
| `make ingame` | The in-game tests in the headless server, base game only and with Space Age | CI job `ingame`, by hand |
| `make check` | `make fast`, `make gates`, `make coverage`, `make ingame` | before a PR |
| `make stamp` | Writes the review stamp for the staged files | after the review skills |
| `make package` | Generates `changelog.txt` and builds the zip in `build/` | release |

`make lua` builds `.factorio-api/` the first time, and again after a
change to `.factorio-version` or `package-lock.json`. That needs the
network. The folder holds the Factorio API JSON for the pinned version
and the type library that FMTK builds from it.

For VS Code, the FMTK extension (Factorio Modding Tool Kit) gives a
debugger and a profiler for the running game. If it offers to write
`.luarc.json`, keep the committed file.

`.luarc.json` holds the settings for the editor. It reads `spec/`, so a
search for references finds the calls in the specs. `make lua` does not
check `spec/`: it writes its own settings to `build/luarc.check.json`
with `tools/luals_config.py`. So an editor shows about 1,000 problems
in `spec/`, most of them on the busted assertions. Expect them, and do
not fix them.

To move to a new FMTK version:

1. Change the version of `factoriomod-debug` in `package.json`.
2. Run `npm install`, then `make lua`.
3. Compare the `settings` object in
   `.factorio-api/factorio/config.json` with `.luarc.json`. Copy any
   change.

After a factorio-test upgrade, compare its globals in `.luacheckrc` with
`diagnostics.globals` in `.luarc.json` in the same way.

The in-game tests use the `factorio-test` mod. Its zip is in
`tools/vendor/`, because the mod portal needs a login to download it.
`THIRD_PARTY.md` lists its source and licence.

## Documents

- [The wiki](https://github.com/vetkat/abominable-ordnance/wiki), the
  player's guide. Its source is in `wiki/`.
- [The design document](docs/design.md)
- [The architecture rules](docs/architecture.md)
- [The changelog](CHANGELOG.md) and [the roadmap](ROADMAP.md)
- [The repository and CI spec][ci-spec]

[ci-spec]: docs/superpowers/specs/2026-11-12-repo-and-ci-design.md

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
