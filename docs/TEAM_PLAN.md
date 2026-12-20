# Ten workstreams — ABSORPTION

These are coordinated development roles, not ten separate autonomous model sessions. Each workstream has a defined output and integration boundary.

| Agent | Area | Repository / technology to evaluate | Deliverables | Priority |
|---|---|---|---|---|
| 01 | Art direction and VFX | [marinho/godot-visual-effects](https://github.com/marinho/godot-visual-effects) | Visual bible, palette, absorption effects, readable scale cues | P0 |
| 02 | Creature skins and models | [godotengine/godot-demo-projects](https://github.com/godotengine/godot-demo-projects) | Organic creature silhouettes, material and model pipeline | P0 |
| 03 | Absorption and morphing | [BaconEggsRL/procedural-animation](https://github.com/BaconEggsRL/procedural-animation) | Form inheritance, procedural body chains, mutation transitions | P0 |
| 04 | Physics | Godot 4.8 built-in 3D physics; evaluate [godot-jolt/godot-jolt](https://github.com/godot-jolt/godot-jolt) only if compatible | Mass rules, stable collision proxy, soft deformation | P0 |
| 05 | Animation | [BaconEggsRL/procedural-animation](https://github.com/BaconEggsRL/procedural-animation) | Idle pulse, locomotion wobble, tendrils and morph transitions | P1 |
| 06 | Mobile controls | [Repechul/Virtual-Joystick-DX](https://github.com/Repechul/Virtual-Joystick-DX) | Touch joystick, action zones, haptics, safe areas | P0 — vendored |
| 07 | Camera | [godotengine/godot-demo-projects](https://github.com/godotengine/godot-demo-projects) | Top-down .io framing, zoom tiers, large-scale transitions | P0 |
| 08 | World generation | [Zylann/godot_voxel](https://github.com/Zylann/godot_voxel) | Arena biomes, resource distribution and later world tiers | P1 |
| 09 | Multiplayer | [CodingQuests/godot-multiplayer-starter](https://github.com/CodingQuests/godot-multiplayer-starter) | Server authority, prediction, interpolation and anti-cheat | P1 |
| 10 | Performance and QA | [godotengine/godot](https://github.com/godotengine/godot) | Profiling, LOD, object pooling and Android test matrix | P0 |

## Integration order

1. Establish a stable single-player loop: move → find → absorb → grow → morph.
2. Make the colony visually organic and readable at small and large sizes.
3. Implement scale tiers and camera adaptation.
4. Add world variety and larger matter classes.
5. Add multiplayer after authoritative absorption rules are stable.
6. Profile on Android before increasing entity counts or shader complexity.

## Definition of done for the first playable slice

- Project opens in Godot 4.8.
- Player moves with keyboard and virtual joystick.
- A smaller object is consumed; a larger object is not.
- Mass increases after absorption.
- The player visibly changes form and size.
- HUD reflects current mass and form.
- No unbounded per-frame allocations or per-molecule physics bodies.

## Agent execution note

The ten roles are a structured development plan coordinated in this repository. They are not ten independent background AI processes.
