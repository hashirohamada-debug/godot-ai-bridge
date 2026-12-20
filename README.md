# ABSORPTION — Godot .io

A 3D arena .io game about a living colony of microscopic organisms that absorbs matter, grows, and morphs into what it consumes. The intended scale progression has no designed gameplay cap: tiny matter → creatures/objects → structures → planetary and cosmic forms.

## Current milestone: playable foundation

- Godot 4.8 project, mobile-oriented Compatibility renderer and landscape orientation.
- Top-down 3D arena and camera that zooms out as mass increases.
- Player represented by a living core surrounded by 36 pulsing molecular cells.
- Absorbable objects with different primitive forms and colors.
- Mass-based absorption threshold and visible form inheritance.
- Matter respawns after each successful absorption; new matter scales with the player's current mass.
- Collision proxies are capped independently from visual scale to avoid unbounded physics shapes.
- Vendored Virtual Joystick DX plugin for Android touch controls.
- Keyboard fallback for desktop testing.
- HUD for mass and current form.

## Open in Godot

Open this repository folder as a Godot project. The entry scene is `res://scenes/main.tscn`.

## Design pillars

1. **Absorption is the core loop:** objects that are small enough are consumed on contact.
2. **Mass unlocks scale:** the maximum absorbable mass is derived from the player's current mass.
3. **Morphing is visible:** the colony adopts the silhouette and material identity of the latest absorbed form while retaining its living-organism visual language.
4. **Scale is unbounded in game logic:** rendering and simulation use scale tiers and level-of-detail rather than creating every molecule or cosmic object individually.
5. **.io readability:** clear top-down camera, readable size differences, quick sessions, arena competition.
6. **Android first:** touch controls, low-cost geometry, Compatibility renderer, scalable effects.

## Architecture

- `scripts/game.gd`: arena, spawning, camera and HUD.
- `scripts/player.gd`: movement, growth, absorption, molecular shell and morph state.
- `scripts/absorbable.gd`: collectible object behavior and visual form.
- `addons/virtual_joystick_DX/`: vendored touch joystick plugin (MIT).
- `docs/TEAM_PLAN.md`: ten development workstreams.
- `docs/REPOSITORY_AUDIT.md`: external open-source candidates and integration status.
- `docs/THIRD_PARTY.md`: third-party notices and licenses.

## Controls

- Desktop: arrow keys.
- Android: use the virtual analog stick in the lower-left area.
- Move into a sufficiently small object to absorb it.

## Important

External repositories are evaluated before being vendored. Do not copy code or assets until license, Godot version, platform support, maintenance and integration cost have been checked. The joystick plugin is the first external component copied into this project; its MIT license is preserved.

Literal infinite geometry is not feasible. The game will use logarithmic mass, scale tiers, floating-origin coordinates and hierarchical representations so progression can continue without numerical overflow or millions of active physics objects.
