# Gorilla Run Mobile — Godot 4.8

A mobile-first, non-VR gorilla-tag-inspired prototype for Android. This project adapts hand-driven locomotion to two simultaneous touchscreen hand controls.

## Current playable foundation

- Godot 4.8, landscape orientation and Compatibility renderer.
- First-person gorilla avatar with visible arms and hands.
- Two independent touch zones for left/right hand input.
- Touch-drag look control and on-screen jump action.
- Procedurally assembled forest arena with climbable-looking trunks, rocks, stump and raised platforms.
- Local pursuit bots and a timed survival round.
- Android-oriented HUD and low-cost primitive geometry.

## Controls

- Bottom-left touch pad: left hand.
- Bottom-right touch pad: right hand.
- Drag in the upper area: look around.
- Jump button: jump.
- Desktop keyboard support is not yet implemented in this mobile prototype.

## Current limitations

This is the first Android gameplay foundation, not a complete online recreation of Gorilla Tag. The current bots are local AI placeholders; online rooms, authoritative multiplayer, matchmaking, voice chat, cosmetics inventory, additional maps and the full set of game modes remain future work. The touchscreen controls approximate two-hand locomotion and still need hands-on tuning in Godot 4.8 on a real Android device.

## Reference and originality

The project studies the public gameplay description of Gorilla Tag: hand-driven locomotion, pushing off surfaces, climbing, tag/infection, parkour and social play. It uses original GDScript, procedural primitive geometry and original placeholder visuals. It does not include proprietary Gorilla Tag code, maps, models, sounds, logos or other protected game assets.

See `docs/GORILLA_TAG_REFERENCE.md` for the research notes and adaptation plan.
