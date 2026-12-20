# External repository research and integration audit

Research date: 2026-12-19. These are candidate sources, not claims that code has already been imported. Every candidate must be checked for license, Godot version, maintenance, Android compatibility and dependency cost before vendoring.

## Catalogs and references

- [Calinou/awesome-godot](https://github.com/Calinou/awesome-godot) — broad index of Godot plugins, demos, templates and tools. Use as discovery index, not as a runtime dependency.
- [Godngine/awesome-godot](https://github.com/Godngine/awesome-godot) — alternate curated catalog.

## Candidate modules

| Area | Repository | Intended evaluation | Status |
|---|---|---|---|
| Visual effects | [marinho/godot-visual-effects](https://github.com/marinho/godot-visual-effects) | Reusable VFX techniques and shader patterns | Candidate; not vendored |
| Voxel terrain | [EmberNoGlow/Godot-Procedural-VOXEL-Terrain](https://github.com/EmberNoGlow/Godot-Procedural-VOXEL-Terrain) | Chunked terrain ideas for later world tiers | Candidate; not vendored |
| Voxel terrain | [TsokasGit/primitive-voxels-godot](https://github.com/TsokasGit/primitive-voxels-godot) | Lightweight voxel representation experiments | Candidate; not vendored |
| Multiplayer | [CodingQuests/godot-multiplayer-starter](https://github.com/CodingQuests/godot-multiplayer-starter) | Server authority, prediction and interpolation patterns | Candidate; not vendored |
| Mobile controller | [kast-hub/character-controller-3D-TPS-Godot-4.8-mobile](https://github.com/kast-hub/character-controller-3D-TPS-Godot-4.8-mobile) | Touch input and mobile movement reference | Candidate; not vendored |
| VFX library | [Lehu7682/GODOT-VFX-LIBRARY](https://github.com/Lehu7682/GODOT-VFX-LIBRARY) | Effects that can be adapted to absorption and morphing | Candidate; not vendored |
| Terrain toolkit | [willcliffy/godot-terrain-toolkit](https://github.com/willcliffy/godot-terrain-toolkit) | Terrain authoring and environment tooling | Candidate; not vendored |

## Integration policy

- Prefer small, isolated plugins over copying an entire game.
- Keep third-party code under `addons/<vendor_or_project>/` and preserve its license and attribution.
- Do not import large model packs or high-cost shaders into the Android build without a performance test.
- Avoid per-cell rigid bodies for the colony. Use a small set of visual particles/instances and a stable collision proxy.
- Do not promise literal infinite geometry. Use logarithmic mass, scale tiers, floating-origin coordinates and hierarchical representations so game progression can continue without numerical overflow.

## Current repository state

The repository was reset to a clean slate by the preceding commit. This commit establishes a fresh Godot project and documents the candidate ecosystem. No external repository has yet been vendored into the project.
