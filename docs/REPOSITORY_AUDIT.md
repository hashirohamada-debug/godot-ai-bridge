# External repository research and integration audit

Research date: 2026-12-19. These are candidate sources, not claims that all are integrated. Compatibility, license and platform constraints are recorded below.

## Integrated into this repository

| Component | Source | License | Compatibility | Integration |
|---|---|---|---|---|
| Virtual joystick | [Repechul/Virtual-Joystick-DX](https://github.com/Repechul/Virtual-Joystick-DX) | MIT | Godot 4.6+, tested upstream on 4.7; our target is 4.8 | Source scripts, plugin config, icon and MIT notice copied to `addons/virtual_joystick_DX/`; wired into game HUD |

The joystick plugin is included as source. The current touch input wiring still requires an editor/device test on Godot 4.8 before it can be called fully validated.

## Evaluated candidates

| Area | Repository | Findings | Decision |
|---|---|---|---|
| Visual effects | [marinho/godot-visual-effects](https://github.com/marinho/godot-visual-effects) | Useful particle and camera-effect examples. Root LICENSE file was not found in the inspected paths; README warns that some textures are third-party assets. | Study techniques only until asset licensing is resolved. |
| Voxel terrain | [EmberNoGlow/Godot-Procedural-VOXEL-Terrain](https://github.com/EmberNoGlow/Godot-Procedural-VOXEL-Terrain) | Godot 4.4 simple draft; CC0. README warns large terrain is expensive and lacks UVs. | Keep as a lightweight experiment, not production terrain. |
| Voxel world | [Zylann/godot_voxel](https://github.com/Zylann/godot_voxel) | Chunked voxel terrain, streaming, collision and LOD; GDExtension edition is documented for Godot 4.4.1+. | Strong candidate for later world tiers; native Android builds and performance must be tested. |
| Multiplayer | [CodingQuests/godot-multiplayer-starter](https://github.com/CodingQuests/godot-multiplayer-starter) | MIT, Godot 4.7+, plain ENet, server-authoritative movement, prediction and interpolation. | Strong candidate; adapt networking architecture after local gameplay is stable. |
| Procedural animation | [BaconEggsRL/procedural-animation](https://github.com/BaconEggsRL/procedural-animation) | MIT, Godot 4.7, chain-driven snake/fish/lizard examples. Curved rendering depends on a native GDExtension with prebuilt Windows libraries. | Study GDScript chain/FABRIK ideas; do not copy the Windows-only native dependency into Android. |
| Mobile controls | [Repechul/Virtual-Joystick-DX](https://github.com/Repechul/Virtual-Joystick-DX) | MIT, Godot 4.6+, tested on 4.7, analog/D-pad modes and haptics. | Vendored and wired; validate in Godot 4.8 on Android. |
| Physics | [godot-jolt/godot-jolt](https://github.com/godot-jolt/godot-jolt) | MIT, but upstream currently lists support through Godot 4.6; Godot has built-in Jolt integration from 4.4. | Do not add the extension to the 4.8 project; use built-in physics unless a measured need appears. |
| Procedural scene layout | [RodZill4/godot-procedural3d](https://github.com/RodZill4/godot-procedural3d) | Modular procedural 3D scene generation. | Possible later use for arena set dressing; not required for first playable slice. |
| General discovery | [Calinou/awesome-godot](https://github.com/Calinou/awesome-godot) | Curated index of Godot tools, plugins, demos and templates. | Discovery index only; evaluate each project separately. |

## Integration policy

- Prefer small, isolated plugins over copying an entire game.
- Keep third-party code under `addons/<vendor_or_project>/` and preserve its license and attribution.
- Do not import large model packs or high-cost shaders into the Android build without a performance test.
- Avoid per-cell rigid bodies for the colony. Use a small set of visual particles/instances and a stable collision proxy.
- Do not promise literal infinite geometry. Use logarithmic mass, scale tiers, floating-origin coordinates and hierarchical representations to avoid numeric overflow.

## Current repository state

The game repository was reset to a clean slate before this implementation. The first playable foundation and the Virtual Joystick DX source have now been committed. Other repositories remain research candidates, not downloaded dependencies.
