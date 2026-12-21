# Gorilla Tag Mobile

Standalone Android-first Godot 4.8 game project. This repository contains a fresh game identity, scene entry point, scripts and touch UI for a non-VR gorilla-tag-inspired experience.

## Project layout

- `project.godot` — standalone game configuration.
- `scenes/gorilla_tag_world.tscn` — game entry scene.
- `scripts/gorilla_game.gd` — world, round loop, arena and local test bots.
- `scripts/gorilla_player.gd` — first-person player avatar and hand input response.
- `scripts/touch_controls.gd` — dual-thumb controls, look gesture and jump button.
- `docs/GORILLA_TAG_REFERENCE.md` — public gameplay research and Android adaptation notes.
- `docs/TEAM_PLAN.md` — implementation roadmap.

## Current state

A first playable prototype foundation is committed: landscape mobile configuration, first-person gorilla placeholder, two touch zones, look gesture, jump action, procedural forest blockout, local pursuit bots and a timed survival round.

The game is a new implementation using original GDScript and placeholder geometry. It does not include proprietary Gorilla Tag source code or extracted assets. The GitHub repository also carries the Godot AI Bridge integration under `addons/godot_ai_bridge/`; that is development/synchronization infrastructure, not game content.

## Validation

Open this project with Godot 4.8, run `scenes/gorilla_tag_world.tscn`, and validate touch behavior on an Android device. Parser/runtime validation has not yet been performed in the editor.
