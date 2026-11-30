# EGM review: the player wiki

Date: 2026-11-30. Target: the pages in `wiki/`, the source of the GitHub
wiki. The maintainer asked for an EGM review of the wiki.

## How the review ran

`/egm:egm-review` is built for design specs. Its zoom-out, design and
implementation readiness stages judge an architecture and a plan, which
a player guide does not have. So this review ran the four reviewers that
fit user documentation, each in a fresh context:

- **Comprehension** (Stage 6): a naive reader with only the pages.
- **Structural** and **Style** (Stage 7): the page split, the order, the
  links and the writing.
- **Codebase details**: every number, name, recipe and behaviour against
  the code.

The codebase reviewer ran three rounds. The others ran one round, and
the rewrite answered their findings.

## Findings and what changed

### Wrong facts (fixed)

- The Cryo ward research also needs space and cryogenic science packs.
- The launcher's 600 health is the mod's own value. Its resistances keep
  only the percentages of the vanilla artillery turret.
- The acid trail and the poison aura spare only the other tamed
  monsters. They hurt your buildings and your character. The 1.0.0
  release notes said the opposite. PR #83 corrects `CHANGELOG.md`.
- Acid pools slow only units and characters.
- A spoiled larva rocket hatches a tamed monster that soon goes feral.
  The first draft said it "spares players".
- The vanilla biter egg comes from a captive biter spawner, not Gleba.

### Gaps (fixed)

- A new page, Spoilage, gathers what spoils, what hatches, on whose
  side, and when nothing hatches.
- A new page, Compatibility, holds Space Age, other mods, saves,
  multiplayer and bug reports.
- Building costs, the feral radius per size, the wander after a failed
  attack, pack and unpack, and the remote's range of 96 and 168 tiles.
- The research table splits prerequisites from science packs.
- More links between pages, and one order in the sidebar and on Home.

### Unverified from the code (softened)

Factorio decides where a spoiled item hatches. The pages say "near where
the item was" and do not name chests, belts or inventories.

### Left open

- The portal page repeats some of the wiki's numbers. The portal page
  changes only in release PRs, so the next one can trim it.
- No test pins the wiki's numbers to `core/balance.lua`. The pages hold
  about 60 numbers in prose, so such a test would be a brittle second
  copy. `CLAUDE.md` asks each PR to update the wiki, and the release runs
  `/egm:egm-drift-report wiki/`.
