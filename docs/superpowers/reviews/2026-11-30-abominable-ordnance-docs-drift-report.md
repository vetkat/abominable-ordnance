# Drift report: docs/ before release 1.0.0, third run

Date: 2026-11-30. Main at `89521a3`. Made with `/egm:egm-drift-report docs/`.
The second run on 2026-11-18 checked `591e3bc`. This run checks the
documents that later changes touch: the withdrawal to 0.9.0 (#63), the v1
graphics (#62), the 1.0.0 art and sounds (#72, #74 to #76), the placement
rule (#65), the separate remotes (#64), the CI changes (#59, #68, #79),
and the play test fixes (#77, #80). It also checks the open findings of
the second run. Three read-only checkers did the work. `make check`
passes on the same commit.

## Summary

No finding shows broken code. The pull request with this report fixes
the stale text below. One finding is a design choice for the maintainer:
see "Open for the maintainer".

## docs/design.md

- The launcher entry said that the maintainer dropped the change to the
  vanilla flare. Since #64, `data-final-fixes.lua` gives the vanilla
  flare the artillery shell category. Fixed: a "Separate remotes" entry
  says so.
- The launcher entry did not say where the remote comes from. Fixed: a
  shortcut gives it after the Larva rockets research (#77).
- The roadmap box "Runs on vanilla Factorio 2.1 and with Space Age" was
  open. `ROADMAP.md` ticked it after the play test. Fixed: ticked.
- "Loaded monsters stay tinted vanilla units": the units have no tint.
  Only the icons do. Fixed: "plain vanilla units".
- The open question on feral warnings did not name the screech (#74).
  Fixed.

## docs/architecture.md

- The data-stage example named the centrifuge's sound, which no code
  passes any more. Fixed: `data.lua` passes the vanilla artillery
  projectile to `Ordnance.prototypes`.
- `data.lua` also reads `feature_flags`. Fixed.
- `data-final-fixes.lua` also sets the vanilla flare's category and the
  laser dot's category. Fixed.
- The second run's open finding on `---@param event EventData.<name>` is
  resolved: #57 annotated the named handlers.

## docs/superpowers/specs/2026-11-12-repo-and-ci-design.md

- The `pr` job also checks the review verdicts, with the `no-review`
  label and Dependabot as exceptions. Fixed.
- The PR template's section "Review angles" was missing. Fixed.
- The pinned version said 2.1.24. Fixed: the text no longer names a
  version, because the daily job moves it.
- The cancel rule from #68 and the PR events `edited`, `labeled` and
  `unlabeled` were missing. Fixed.
- The status line said the spec waited for review. Fixed.

## docs/superpowers/specs/2026-11-14-launcher-design.md

- The remote, the flare, the health and resistances, the placement rule,
  the graphics, `min_range` and the fallback through `Damage.queue` all
  changed after the spec. Fixed: a dated section "Update, 2026-11-30"
  lists the changes. The body stays as history.

## docs/superpowers/specs/2026-11-26-v1-graphics-design.md

- The art spec replaced the machine sounds, the corpses and three
  icons, and `Common.icon` takes no tint. Fixed: a dated note under the
  status points to the art spec.

## docs/superpowers/specs/2026-11-28-art-1.0.0-design.md

- The builders still take `corpse`. Only `Common.vanilla_corpse` went.
  Fixed.
- `with_sounds` lives in `Graphics`, not `Common`. Fixed.
- A landing also puts out the ember, within `put_out_radius`. Fixed.
- The click paragraph contradicted the click section: the click plays
  for its user alone, in `shell/launcher.lua`. Fixed.
- `Balance.flare` lacked `smoke_ticks`, `puff_ticks` and
  `put_out_radius`. Fixed.
- The cap of three for the landing and the hiss, and the second
  category fix for the dot in `data-final-fixes.lua`, were missing.
  Fixed.

## docs/superpowers/specs/2026-11-14-feral-design.md

No drift detected.

## docs/superpowers/specs/2026-11-17-poison-aura-design.md

No drift detected.

## Open for the maintainer

- **Artillery from other mods and the vanilla remote.** The launcher spec
  planned to scan every artillery gun's ammo categories before it gave
  the vanilla flare a category, and to log the change. #64 sets
  `artillery-shell` without a scan. So artillery from a mod with its own
  ammo category no longer answers the vanilla remote. #64 recorded this
  as a minor finding. A scan can come back in a later change if a
  player reports it.
- **Helpers without event annotations.** `land`, `nest_loot` and
  `LauncherShell.on_capsule` take an event without
  `---@param event EventData.<name>`. The rule covers only named
  handlers, so this is not drift. It is optional.
