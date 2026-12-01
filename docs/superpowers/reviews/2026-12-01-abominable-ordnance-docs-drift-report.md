# Drift report: docs/ and wiki/ before release 1.0.2

Date: 2026-12-01. Commit `7bca43c`, branch `chore/release-1.0.2`.

## Summary

The wiki matches `core/balance.lua`, the prototypes and the locale file.
It names no version 2 content as available. The Geneva checklist entry in
`CHANGELOG.md` matches the locale text. Four small findings remain in
`docs/design.md` and `ROADMAP.md`. None of them blocks the release.

The pull request with this report fixes two of them: the text on a loaded
monster and your buildings, and the two lists that left out the poison
aura. The others wait for the next change to `docs/design.md`.

## docs/design.md

- Lines 284 and 285 say that a loaded monster "leaves your buildings
  alone". The acid trail hurts your buildings and the poison aura hurts
  your character (`core/payloads.lua`, the
  `targets` fields). `wiki/Loading-and-payloads.md` lines 27 to 30 say so.
- Lines 152, 153, 154 and 157 say that a live effect "spares its own
  side". The code spares only other tamed monsters. A reader can take
  "side" to include your buildings and your character.
- Lines 144 and 145 say that the payloads are the nine items in the
  table. Lines 111 and 84 say "1 to 3 ordnance". Line 293 says that the
  feral chance grows with each payload. Version 1 has three payloads,
  one slot and a flat chance (`core/balance.lua`, `feral` and
  `unstable_per_minute`). No sentence in this section says that the
  table is the plan for versions 1 to 3.
- Line 429 lists "the acid trail while alive" as the only live effect.
  The poison aura is in the mod since 1.0.0 (`core/balance.lua`,
  `aura`). `ROADMAP.md` line 28 has the same gap.
- Line 484 says that the mod portal labels the mod "Space Age Mod". The
  repository cannot show this. `info.json` sets only
  `"spoiling_required": true`.

## docs/architecture.md

No drift detected.

## README.md

No drift detected. The sections "Credits" and "Use of generative AI"
match `mod-description-long.md` word for word, in the same order.

## ROADMAP.md

- Line 28 names only the acid trail as a live effect. The mod also has
  the poison aura (`core/balance.lua`, `aura`).

## mod-description-long.md

No drift detected.

## CHANGELOG.md

No drift detected. The entry under `## [1.0.2]` matches the added text
in `locale/en/locale.cfg` line 143.

## wiki/

No drift detected. I checked every number on the pages against
`core/balance.lua`, every research against the prerequisites in
`core/prototypes/`, and the building sizes against `Graphics.SIZE`.
`wiki/Home.md` line 53 says that a later version adds the Abomination.
It does not present it as available.
