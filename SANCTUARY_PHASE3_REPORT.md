# Sanctuary: Camera, Renderer and Geometry Pass (Report)

This pass followed the brief's order: reproduce the camera and shader problems first, fix them, and only then rebuild geometry. Nothing is committed or pushed. Backups of every overwritten file are in `../_backup_before_sanctuary_20261218/`, with names ending in `_pre_phase2` or `_pre_phase3`.

## What the 80 s demo actually showed (audit)

| Time | Reported | Cause found |
|---|---|---|
| 0–10 s | Opening very dark | Outdoor ambient was `#2e3648`. Faces turned from the moon went to void, and the steep terrain in the pass had baked vertex colours below 0.2 luminance (366 of 504 vertices sampled) |
| 20–28 s | Pillars like stretched cylinders | These were the founders' robes and pedestals seen from too close. HESK and ORREL were pedestal name panels floating 0.3 m in front of the shaft, with bright unshaded text, so they read as UI labels |
| 32–40 s | Bell wall is a row of symbols and labels | Bells on one timber yoke at one height, with tall plaques of coloured words behind them |
| 44–72 s | Sanctum empty and repetitive | Seven identical columns, flat ceiling, nothing between the dais and the walls |
| 74–76 s | Black screen | The camera was inside the Gothic arch at 74 s, then the old `_leave_for_vareth` held a 1.4 s fade |
| 77–80 s | Camera inside geometry | Camera jammed against the arch and a founder at the Waygate |

## Camera and black screen (fixed)

- Reworked `_update_camera` in `scripts/world/sanctuary/sanctuary_game.gd`:
  - The pivot moves from the head toward the body if the head overlaps geometry.
  - An escape search tries higher or side angles only when the free distance falls below `min(0.6 × full, 2.2 m)`.
  - The chosen offset is smoothed.
  - A final sweep runs with no 0.5 m floor.
  - The terrain clamp lifts the camera by at most 1.6 m.
- Monuments get trimesh camera hulls on layer 2 (`monuments.gd`, `_add_camera_hull`).
- Zones can now set the camera shoulder offset (`shoulder`): 0 in the gorge, 0.3 in the Ancient Way.
- **The Ancient Way** (`west.gd`, `_build_waygate`) is now a real descent:
  - approach stairs, then a monumental gate with "THE WAY TO VARETH" and founders on either side
  - a tunnel stair down 3.6 m, five arch bays with braziers
  - a green-lit bronze far door marked "VARETH"
- Kael walks through the gate (`_walk_into_way`), and the region completes inside the tunnel with no fade.
- `tools/sanctuary/cam_audit.gd` replays every demo cut and 8-direction sweeps at 37 spots. It flags wall-filling frames, dark frames and a camera behind geometry.
  - Before the fixes: 14 of 262 bad.
  - Now: **3 of 294 bad**:
    - a camera looking over a blade plinth in the Sanctum
    - two frames inside the dark Oath-Broken arena, which is lit that way on purpose

## ASCII renderer (new shader, original kept)

- New `assets/shaders/sanctuary_ascii.gdshader` and a new atlas `assets/ui/sanctuary_glyph_atlas.png` (built by `tools/ascii/build_sanctuary_atlas.py`).
  - Glyphs come from per-material families with 8 luminance bands each: stone, marble, metal, wood, ice, snow, foliage, water, magic, corruption, emissive and figure.
  - Bands use a soft highlight knee, and the same input always gives the same glyph, so there is no flicker.
- An unshaded material pass gives each cell its true surface colour, for classification and silhouette strokes.
- A figure pass (layer 20) keeps Kael and enemies in the figure family, so they never dissolve into a wall.
- The preset menu now starts with SANCTUARY. Index 1 is "SANCTUARY CLEAN (ORIGINAL SHADER)", and the original `full_ascii.gdshader` is untouched.

## Geometry (kit 2, built in Blender)

`tools/blender/build_sanctuary_kit2.py` builds 24 new GLBs. Placement is documented in `docs/references/sanctuary_details.md`.

- **Broken Approach** (`approach.gd`):
  - The Fallen Citadel and its Crown beacon stand on the far ridge, 1.55× scale, exempt from fog with a fixed haze.
  - Viaduct arch remnants and broken pillars.
  - One founder toppled into a drift, one half-buried, one keeping watch on the east shoulder.
  - A broken outwork tower with a lit window, and an arcade fragment.
  - Snow drifts and ground mist.
- **Ruined Courtyard** (`courtyard.gd`):
  - The Monument of the Seven replaces the obelisk: tiers, a relief drum, a stele with the mark, six blades and an empty seventh socket.
  - Four founders on pedestals face the monument; the north half is left open as the Sentinel's ground.
  - East and west colonnades of three pillar variants with arches, some broken, with fallen capitals.
  - A seven-blade relief screen over the south gate.
  - Storytelling: broken swords, a torn and a fallen banner, an overturned brazier and bowls, and the Sentinel's gouges and violet scorch leading from its plinth.
- **Western Bastion** (`west.gd`):
  - Founder names are now pale stone tablets with dark lettering set into the pedestals, so they read as carving.
  - Engaged Order arcades along both curtain walls. The south arcade stops at the armory and the north arcade leaves the gate open.
- **Bell Chamber** (`archive.gd`):
  - An arcade of eight pillars with arches.
  - Seven distinct bronze bells on iron chains, no two at the same height.
  - Carved steps carry each sign, and a ritual platform has seven inlays plus a "Look up" interaction.
  - A frieze of seven relief panels with kneeling figures over the Vigil tablet.
  - Strike feedback is now a swing, a dimmer colour flash and dust falling from the arch, with no floating text.
  - The puzzle is unchanged: same order, same `bell:<SYM>` ids, same `_ring`.
- **Guardian's Sanctum** (`sanctum.gd`):
  - The trial pillars are now the seven founder blades (13 m, each with its own guard and pommel; the Seventh is broken), with names cut into the plinths and a cold uplight on each.
  - Colossus v2 sits on a stepped throne platform.
  - Groin-vaulted ceiling bays, with the nave bays left open for the oculus shafts.
  - Red and violet banners, and a seven-point floor inlay.

## Light, weather and UI

- Raised the outdoor night ambient to `#56627a` (energy at least 0.95), so faces turned from the moon keep a readable value in ASCII.
- Added a shadowless cold sky fill opposite the moon.
- Steep terrain vertex colours are lifted toward frost-rock grey at load (`sanctuary_environment.gd`, `rock_floor`).
- Wind-driven snow: 220 CPU particles around the camera, outdoors only.
- New `snow` and `frost` materials.
- The dialogue box is now a compact subtitle strip: 740 px wide instead of 940, grows upward to fit, smaller type, 78% opacity.

## Reference library

`docs/references/`:
- Every region now has 10 categories. "Settlement and living spaces" and "NPCs and enemy families" were added, and "Enemy and boss direction" became "Boss and arena direction".
- The new sections draw only from `docs/world/` and add no new lore.
- The two new supplied images are in `images/supplied/`, with a note on what is and isn't taken from each.

AGENTS.md asks agents to load a `router` skill first. That skill isn't available in this environment, so it was not loaded.

## Tests run, with results

| Check | Result |
|---|---|
| Parse check (all scripts) | `PARSE_CHECK_DONE bad=0` |
| Full playtest (`tools/sanctuary/playtest.tscn`) after all geometry and lighting changes | **106 passed, 0 failed**. Includes the Seven Blades, Seven-Bell Vigil, trial, walking through the Waygate, no black screen on the Vareth exit, camera clear in the Ancient Way, and the far door present |
| Save / continue test (`continue_test.tscn`) | 4 of 4 pass: player at checkpoint, region flag, solved statue restored, door flags |
| Camera audit | 3 of 294 flagged (explained above) |
| Performance (`tools/sanctuary/perf.tscn`, vsync off, ms/frame) | courtyard 12.50, bastion 5.10, woods 4.50, sanctum 5.46, bells 6.79; **average 6.87** (original shader 3.82; new shader before the geometry pass 6.07) |
| Matching before/after shots | `shots/overhaul/phase3_before_after.png`: 13 identical framings, Phase 2 against this pass |
| Gameplay recording | `shots/sanctuary_phase3_demo.mp4`: 83.7 s, recorded by the real game through `tools/sanctuary/demo.tscn`. Its log reports `vareth reached=true`. The contact sheet (`shots/phase3/video/_contact.png`) shows no black frames and ends inside the Ancient Way facing the far door |

## Known problems and not done

- The courtyard is now the most expensive view at 12.5 ms per frame (80 fps on this machine), up from 10 ms. The extra colonnades, the monument, the lights and the snow add up. It has not been optimised.
- The opening frame is lighter but still a dark, steep pass. The left wall now reads as grey stone glyphs rather than black.
- The Sanctum's steel blades are still darker than their pale plinths in ASCII.
- The bell "Look up" interaction turns the camera once. It is not a dedicated inspect camera.
- The other six regions are direction only, as the brief required.
