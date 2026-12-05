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

The author made this mod with generative AI. Claude (Anthropic) wrote
the code, the tests, the technical text, and the scripts that made the
mod's pictures and sounds from the assets in the credits. No image or
audio generator made any asset. The author had the idea, made every
design decision, chose each picture and sound, writes the creative
text, and tested the mod in the game.
