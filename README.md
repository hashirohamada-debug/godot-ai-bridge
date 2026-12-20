# ABSORPTION — Godot .io

A 3D arena .io game about a living colony of microscopic organisms that absorbs matter, grows, and morphs into what it consumes. The intended scale progression has no designed gameplay cap: tiny matter → creatures/objects → structures → planetary and cosmic forms.

## Current milestone: playable foundation

- Godot 4.8 project, mobile-oriented Compatibility renderer.
- Top-down 3D arena and follow camera.
- Organic colony player with mass-based growth.
- Absorbable objects with different primitive forms and colors.
- Touch-drag movement on the left side of the screen; keyboard fallback.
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
- `scripts/player.gd`: movement, growth, absorption and morph state.
- `scripts/absorbable.gd`: collectible object behavior and visual form.
- `docs/TEAM_PLAN.md`: ten development workstreams.
- `docs/REPOSITORY_AUDIT.md`: external open-source candidates and integration status.

## Important

External repositories are evaluated before being vendored. Do not copy code or assets until license, Godot version, platform support, maintenance and integration cost have been checked. See `docs/REPOSITORY_AUDIT.md`.

## Controls

- Desktop: WASD / arrow keys.
- Android: touch and drag on the left half of the screen.
- Move into a sufficiently small object to absorb it.
