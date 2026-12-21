# Repository architecture audit

## Project identity

This repository now contains the standalone **Gorilla Tag Mobile** Godot 4.8 game project. Its game entry point is `scenes/gorilla_tag_world.tscn`; its game logic lives in `scripts/gorilla_game.gd`, `scripts/gorilla_player.gd` and `scripts/touch_controls.gd`.

## Development infrastructure

`addons/godot_ai_bridge/` is retained solely as the editor-to-GitHub synchronization tool used to update this project. It is not part of the shipped game experience and should remain available to the developer during iteration.

## Game dependencies

The game currently uses built-in Godot nodes, GDScript, primitive meshes and built-in physics. No third-party game plugin is required by the current prototype. Touchscreen controls are implemented directly in `scripts/touch_controls.gd`.

## Current validation status

The project files and main scene have been created in the repository. Godot 4.8 editor parsing, Android runtime behavior, input multitouch behavior and APK export still require validation on the target device.

## Next technical steps

1. Run a Godot 4.8 parse/import check.
2. Tune simultaneous touch input and camera look on Android.
3. Replace velocity approximation with hand-surface contact and physical push-off locomotion.
4. Implement climbing, infection state transitions and round reset.
5. Add online networking only after local movement is stable.
