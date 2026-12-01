# Roadmap

Each release ships one design version from
[the design document](docs/design.md). The agent keeps this file up to
date.

## 0.1.0: repository and CI

- [x] The design document in Markdown
- [x] An empty mod that loads in Factorio 2.1, with and without Space Age
- [x] Every gate runs locally and in CI
- [x] A release dry run builds a zip that loads

## 1.0.0: design version 1

Slices 1 (lifecycle) and 2 (ordnance) ship in this release. A first
1.0.0 came out on 2026-11-18. The maintainer withdrew it on 2026-11-27,
because each major release now ships with its own graphics. Release
1.0.0 came out again on 2026-11-30, with them.

- [x] Breeding pod (slice 1) and incubator (slice 2) for biters and
  spitters ([design][lifecycle])

- [x] Loading chamber with three payloads: explosive rocket, sulfuric acid,
  poison capsule ([design][ordnance-loading])
- [x] Generated items for each species and payload. Loaded monsters are
  vanilla units ([design][technical])
- [x] Death effects for the three payloads, and the acid trail and the
  poison aura while alive
  ([design][ordnance-loading])
- [x] Larva rockets and the larva launcher, in both modes
  ([design][logistics-and-delivery])
- [x] Feral behaviour: too close, idle, or by a chance per payload
  ([design][feral-behaviour-and-risks])
- [x] Poison aura: a poison-loaded monster has a small poison aura while
  it lives ([design][ordnance-loading])
- [x] Payload damage follows the payload: explosive hurts everything,
  poison living things, acid everything except rocks
  ([design][ordnance-loading])
- [x] Spoil outcomes: eggs hatch wild, loaded larvae become loaded monsters
  ([design][lifecycle])
- [x] Stasis ward that slows the spoil timer 20 times
  ([design][logistics-and-delivery])
- [x] Cryo ward (Space Age): made on Aquilo, slows the spoil timer 100
  times ([design][logistics-and-delivery])
- [x] The first four research techs ([design][research-tree])
- [x] Runs in Factorio 2.1 with Space Age off and on. The player must
  own the expansion, because the mod uses spoilage
  ([design][version-1-feature-list])
- [x] Graphics from openly licensed mods for the breeding pod,
  incubator, loading chamber and larva launcher ([spec][v1-graphics])
- [x] Own icons for eggs, larvae, loaded larvae, wards, larva rockets and
  the four technologies. The mod tints the larva rocket icon per species
  ([spec][v1-graphics])
- [x] Icons for the larva rocket casing and the launcher upgrade
  technologies
- [x] The vanilla payload icons as badges on loaded larvae
- [x] An icon for the larva targeting remote, which the larva flare shares
- [x] Icons for monster chow and spitter chow
- [x] Own rubble for the breeding pod, the incubator and the loading
  chamber
- [x] With Space Age, the mod's buildings stay off Aquilo and space
  platforms, so they need no frozen art
- [x] A play test of the graphics, with and without Space Age
- [x] A statement on the use of generative AI in the README
- [x] First upload to the Factorio mod portal, with the AI statement on
  its page. Then add the key and `MOD_ON_PORTAL`, and send the page with
  `description.yml` (see `CLAUDE.md`). Done on 2026-11-30.

Loaded monsters stay plain vanilla units until version 3.

## 2.0.0: design version 2

- [ ] Expand Orifices I and II ([design][ordnance-loading])
- [ ] Worms and pentapods ([design][monsters])
- [ ] The remaining payloads: grenades, slowdown, flamethrower, tesla, atomic
  bomb ([design][ordnance-loading])
- [ ] Artillery shells for loaded larvae ([design][logistics-and-delivery])
- [ ] Extractor, embryos, jazz pods with the smooth jazz, and the first
  hybrids ([design][crossbreeding])
- [ ] Facehuggers on enemies
  ([design][facehuggers])
- [ ] Graphics and sounds for the new buildings, items and technologies
  of design version 2

## 3.0.0: design version 3

- [ ] Demolisher hatchlings and heated pods ([design][monsters])
- [ ] The remaining hybrids, and the Abomination with its launcher
  ([design][crossbreeding])
- [ ] Pheromone dampener research and the pacifier facehugger
  ([design][feral-behaviour-and-risks])
- [ ] Facehuggers on players ([design][facehuggers])
- [ ] PvP setting for multiplayer ([design][concept])
- [ ] Custom graphics and sounds for every building, item and monster
  that does not have them yet, loaded monsters included, with tooling
  to make the sprites and the sounds. The scripts in `art/` get tests
  then.
- [ ] An art and sound style of the mod's own, with a heavy influence
  from the Zerg of StarCraft I and II and from Doom I and II. The work
  is original: it copies no art and no sound of those games. The posters
  follow the same style and keep their Factorio parts.

Each major release ships with graphics and sounds for its new content. We make
them just before the release. Art from other mods is fine, edited or
not, when its licence allows it. `THIRD_PARTY.md` credits it.

Until version 3, the mod does not keep old saves working, on GitHub or
on the mod portal. A change needs no migration unless a load would crash without
it. The mod description warns players about this.

[lifecycle]: docs/design.md#lifecycle-eggs-embryos-and-larvae
[ordnance-loading]: docs/design.md#ordnance-loading
[technical]: docs/design.md#technical-notes-factorio-21--space-age
[logistics-and-delivery]: docs/design.md#logistics-and-delivery
[feral-behaviour-and-risks]: docs/design.md#feral-behaviour-and-risks
[research-tree]: docs/design.md#research-tree
[version-1-feature-list]: docs/design.md#feature-roadmap
[monsters]: docs/design.md#monsters
[crossbreeding]: docs/design.md#crossbreeding
[facehuggers]: docs/design.md#facehuggers
[concept]: docs/design.md#concept
[v1-graphics]: docs/superpowers/specs/2026-11-26-v1-graphics-design.md
