# Ten workstreams — ABSORPTION

These are coordinated development roles, not ten separate autonomous model sessions. Each workstream has a defined output and integration boundary.

| Agent | Area | Deliverables | Priority |
|---|---|---|---|
| 01 | Art direction | Visual bible, palette, readability, UI language | P0 |
| 02 | Creature/skins | Modular colony anatomy, morph silhouettes, procedural skins | P0 |
| 03 | Absorption gameplay | Eligibility, intake, mass economy, form inheritance | P0 |
| 04 | Physics | Soft-body feel, blob cohesion, collision and scale stability | P0 |
| 05 | Animation | Idle pulse, locomotion wobble, tendrils, morph transitions | P1 |
| 06 | Mobile controls | Touch joystick, action buttons, safe areas, haptics | P0 |
| 07 | Camera | Top-down .io framing, zoom tiers, scale transitions | P0 |
| 08 | World generation | Arena biomes, resource distribution, large-scale environments | P1 |
| 09 | Multiplayer | Server authority, prediction, interpolation, anti-cheat | P1 |
| 10 | Performance/QA | Profiling, LOD, object pooling, Android test matrix | P0 |

## Integration order

1. Establish a stable single-player loop: move → find → absorb → grow → morph.
2. Make the colony visually organic and readable at small and large sizes.
3. Implement scale tiers and camera adaptation.
4. Add world variety and larger matter classes.
5. Add multiplayer after the authoritative absorption rules are stable.
6. Profile on Android before increasing entity counts or shader complexity.

## Definition of done for the first playable slice

- Project opens in Godot 4.8.
- Player moves with keyboard and touch drag.
- A smaller object is consumed; a larger object is not.
- Mass increases after absorption.
- The player visibly changes form and size.
- HUD reflects current mass and form.
- No unbounded per-frame allocations or per-molecule physics bodies.
