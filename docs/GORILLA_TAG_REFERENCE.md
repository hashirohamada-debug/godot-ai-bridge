# Gorilla Tag — public gameplay research and Android adaptation

Research date: 2026-12-21.

## Primary public references

- Steam store description: https://store.steampowered.com/app/1533390/Gorilla_Tag/
- Meta Quest store description: https://www.meta.com/experiences/gorilla-tag/4979055762136823/

These public descriptions identify the defining loop and features:
- Locomotion driven by hands and arms rather than conventional walking controls.
- Pushing against surfaces to move and jumping; squeezing/gripping surfaces to climb.
- Tag and Infection pursuit gameplay.
- Parkour across trees and cliff faces.
- Social public play and private rooms.
- Traversal variations described publicly include swimming, sliding, ropes, ziplines, hang gliders and hoverboards.
- Publicly named environments include Forest, Canyon, Mountain and Beach; other experiences include caves and additional experimental activities.
- A rotating cosmetic store and player expression through wearable items.

## Android adaptation

VR hand tracking is unavailable on an ordinary phone. The project therefore maps the two tracked hands to two simultaneous thumb-controlled touch zones, with a separate look gesture and jump action. This is an adaptation of the control method, not a literal reproduction of VR tracking.

## Feature parity checklist

| Feature | Android implementation target | Current state |
|---|---|---|
| Hand-driven locomotion | Two independent touch-controlled hands; surface contact generates movement | Basic dual-touch movement prototype |
| Jumping | Touch action plus velocity impulse | Basic jump action |
| Climbing | Hand contact/grip against tree trunks and walls | Not implemented |
| Tag / Infection | Tag state, infection propagation, round timer and reset | Pursuit bots and basic round end only |
| Public/private rooms | Networked matchmaking and room codes | Not implemented |
| Gorilla avatar | Original gorilla model/rig and animation | Primitive placeholder avatar |
| Forest | Original forest environment with traversal routes | Procedural blockout |
| Canyon/Mountain/Beach/Caves | Separate original environments | Not implemented |
| Ropes, ziplines, swimming, gliders, hoverboards | Mobile traversal systems | Not implemented |
| Cosmetics/store | Original cosmetics, inventory and shop | Not implemented |
| Social features | Names, emotes, voice/text options and moderation | Not implemented |

## Asset and implementation policy

Use original code, original models, original textures and original audio. Do not copy Gorilla Tag's proprietary source code, extracted game assets, exact map files, logos or music. Public descriptions and gameplay concepts are research references, not permission to redistribute protected content.
