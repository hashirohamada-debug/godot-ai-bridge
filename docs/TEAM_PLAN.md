# Gorilla Run Mobile — development plan

This is a coordinated implementation plan for an Android touchscreen game inspired by the public mechanics of Gorilla Tag. It is not a claim that the original game's proprietary code or assets are being copied.

| Workstream | Deliverable | Priority | Status |
|---|---|---:|---|
| 01 — Touch locomotion | Two hand controls, push-off feel, jump, camera look | P0 | First prototype committed; tune on device |
| 02 — Gorilla avatar | First-person hands/arms and readable gorilla body | P0 | Placeholder avatar committed |
| 03 — Forest map | Traversable trees, platforms, rocks and landmarks | P0 | Procedural blockout committed |
| 04 — Tag rules | Infection state, tagging, round reset and win conditions | P0 | Basic pursuit round placeholder |
| 05 — Performance | Android Compatibility renderer, object and draw-call budget | P0 | Mobile renderer configured |
| 06 — Multiplayer | Rooms, player replication, authoritative tag state | P1 | Not implemented |
| 07 — Additional environments | Canyon, mountain, beach and cave-inspired original maps | P1 | Not implemented |
| 08 — Modes | Casual, Infection, Hunt and original minigames | P1 | Infection prototype only |
| 09 — Social and cosmetics | Names, room codes, cosmetics and shop UI | P2 | Not implemented |
| 10 — QA and APK | Godot 4.8 parser check, Android device tests and signed APK | P0 | Pending editor/device validation |

## Next implementation order

1. Validate the current scripts in Godot 4.8 and fix parser/runtime errors.
2. Tune the two-thumb movement model until it feels responsive on Android.
3. Implement reliable hand contact and push-off behavior against floors, walls and tree trunks.
4. Add a proper gorilla-tag round state machine and reset flow.
5. Build more original maps and traversal objects.
6. Add networked multiplayer only after local movement and tag rules are stable.
7. Profile on the target Android device and prepare APK export.

## Definition of done for the first mobile slice

- Project opens without parse errors in Godot 4.8.
- Both touch controls respond simultaneously.
- Player can look, move and jump in landscape orientation.
- Forest collision works and bots can navigate without falling through the floor.
- Tag state and round end are readable.
- The project remains lightweight enough for Android testing.
