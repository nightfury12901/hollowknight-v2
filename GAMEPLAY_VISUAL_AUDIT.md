# The Hollow Crown: gameplay and visual audit

31 December 2026. Every line in "Found" was measured by a tool in this repo, read in the code, or seen in a still or film taken from the
running game. How it was checked is named each time. Audio was left out on the owner's instruction.

Importance: 1 = a player notices it within a minute, 3 = polish. Difficulty: S, M, L.

## Ranked

| # | Found | How it was checked | Imp. | Diff. | State |
|---|---|---|---|---|---|
| 1 | The camera jumps toward Kael in one frame whenever something is behind him | `cam_feel.tscn`, all five regions: 110 jumps in 245 s, worst 3.7 m | 1 | M | Improved, see below |
| 2 | Hits on ordinary enemies weigh nothing: light hits hold 2 frames, no shake; flesh, plate and stone all feel the same | `kael_combat.gd _apply_hit`, `attack_data.gd` | 1 | S | Changed |
| 3 | Circling a locked foe is a run with twisted hips | `kael_model.gd _locomotion` | 1 | M | Changed |
| 4 | Two flinches in turn whatever side the blow comes from; one death | `kael_model.gd _action` | 2 | S | Changed |
| 5 | A blocked blow does not move the guard | `kael_model.gd`: the guard was one held pose | 2 | S | Changed |
| 6 | On light hits the ink stroke is broader than both fighters | film of the Tyrant fight | 2 | S | Changed |
| 7 | Camera shake is a new random place every frame | `sanctuary_game.gd _update_camera` | 2 | S | Changed |
| 8 | The wheel does nothing when there is nobody further that way | `--only=camera`, the check failed before this pass too | 3 | S | Fixed |
| 9 | The Sentinel's chains look like thin rods | stills from the running fight | 1 | M | Rebuilt: heavy links that hang, drag and pull taut |
| 10 | The two newest bosses only trade blows; the older six have two-body moves | code of both, films of all eight | 1 | L | Added: one critical and one breakable seizure each |
| 11 | Cliffs in the Sanctuary are smooth slopes with drawn lines | stills | 1 | M | Changed: photographed rock, two sizes, no visible repeat |
| 12 | Ashen cliffs are ruled into even stripes, like a curtain | stills, both renderers | 1 | S | Changed |
| 13 | The two new regions have one plain stone each and bare walls | stills | 1 | L | Changed: second stones, bays, doors, corals, wrecks, tools from the 27 downloads |
| 14 | Kael can be stranded on a rock flank in the Furnace Depths | playtest `depths`, stuck at y -43 | 1 | S | Fixed |
| 15 | Vareth's river is chalk white in sun | still | 2 | S | Changed: the sky is reflected, not lit |
| 16 | Aetherion's great falls are flat torn shapes up close | still | 2 | S | Changed: many strands, thickness in metres |
| 17 | Hadric Sorn's head tips far back while he speaks at the end | story lab frames | 2 | S | Fixed |
| 18 | Ash flakes against the lens show as pale squares | tour still | 3 | S | Fixed: they fade near the camera |
| 19 | Maris's water spouts look like icebergs and can fill the screen | film of the whole fight | 1 | S | Fixed: threads of water, faded near the lens |
| 20 | At the start of Maris's last phase the camera watches an empty wall for two seconds | same film | 1 | S | Fixed: both fighters stay in the picture |

## The camera (row 1)
`cam_rig.gd` now eases in when something is behind Kael and eases out more slowly. `--old-camera` brings the old one back for comparison.
Measured again at the end with the same runs: jumps of more than 0.25 m in one frame went from 110 to 34 over 245 s, the worst from
3.7 m to 2.8 m. By region: Sanctuary 11, Vareth 6, Aetherion 5, Ashen 4, Drowned 8. The Sanctuary's halls are still the hardest place:
there the lens touches a wall in 192 of about 3,400 frames.

## Looked at and left as they were
- Kael's grip, wrists and fingers on the hilt, guard, death and dodge: seen close in review sheets, no fault worth a change.
- Vaelthar stays one boss. No boss's health, old damage or story text was changed.
- Exploration: the new regions have their side paths, puzzles and power-locked chests. No new ones were added to the first three regions;
  their existing ones were replayed by the test player.
- The menus and the HUD were not redesigned. Audio was not touched.

## Going back
`--old-camera --old-weight --old-steps --old-feel --old-far-look --old-cliffs --no-ink --no-mixamo`, each by itself.

## What was run at the end
Every fight, region test, older-region test and all cutscenes (185 of 185 checks). Numbers are in `DEVELOPMENT_STATUS.md`.

## Still open
A weak old graphics card has not been tried, only this laptop. The Compatibility renderer was looked at in the two new regions, not played
from start to finish. A horse for Sorn is missing. Taste is for the owner to judge.
