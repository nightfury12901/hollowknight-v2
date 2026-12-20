# Sanctuary: Colour, Architecture and Puzzle-Artefact Pass (Report)

Nothing here is committed. Backups of overwritten files are in `../_backup_before_sanctuary_20261218/`, with names ending in `_pre_phase4`.

## Why everything looked grey

- **The ASCII shader washed colour out.**
  - Ink colour went through `1 − exp(−x)` per RGB channel, so every bright channel converged on white.
  - Natural materials were also desaturated to 0.72.
- **The materials were neutral.**
  - Granite, paving and the whole Blender kit were grey.
  - Outdoor light was one dark blue-grey everywhere.

## Changes

- **Shader** (`assets/shaders/sanctuary_ascii.gdshader`):
  - The tone curve now compresses luminance only and keeps the hue.
  - A per-zone split-tone grade (`grade_shadow`, `grade_high`, `grade_strength`) tints shadows and highlights separately.
  - Saturation went from 0.72 to 0.9, and accent saturation from 1.35 to 1.5.
- **Colour identity per place** (`sanctuary_region.gd`, MOODS `grade_lo` / `grade_hi`). The grade runs at half strength, so identity comes from contrast and accents rather than a full-frame wash.

  | Place | Identity |
  |---|---|
  | Broken Approach | sapphire night, amber lanterns |
  | Courtyard | blue moonlight, bone stone, gold beacon |
  | Western Bastion | aged bronze and amber against blue shadow |
  | Woods | emerald |
  | Woodland Shrine | emerald and violet |
  | Root-Cut Gorge | deep violet |
  | Frozen Aqueduct | glacial turquoise |
  | Hospice | warm gold |
  | Archive | amber over cool shadow |
  | Flooded Gallery | turquoise |
  | Bell Chamber | bronze and gold over blue-violet |
  | Sanctum | deep violet vaults, cold oculus, gold dais |

- **Materials:**
  - Kit stones are now blue slate, warm bone and deep blue-slate.
  - Monument GLBs are recoloured when placed (`monuments.gd`, `PALETTE`): bone stone with deep-blue joints, blued steel, aged bronze, verdigris trim and bell bands, blue citadel slate.
  - New emissive materials: `rune_teal`, `rune_violet`, `verdigris`, `gold_leaf`.
- **Kit 3** (`tools/blender/build_sanctuary_kit3.py`, 5 GLBs):
  - **grand_portal:** three recessed pointed orders with colonnettes and bronze capitals, alternating voussoirs, a gold keystone, statue niches with founders and gold rings, a carved frieze with the seven-blade mark, a gable with bronze finials, and turquoise rune channels.
  - **relief_wall:** a carved mural of six founders in low relief and the vacant seventh place, ringed in gold.
  - **mechanism_ring:** a bronze toothed turntable around a carved compass disc with rune inlays.
  - **watcher_stone:** a carved stele with a bronze eye socket and rune channels.
  - **order_stele:** a tall marker stele.
- **Placement:**
  - Great portals at the courtyard's north road (1.35×), the bastion vault door (0.75×) and the Sanctum entrance (0.55×).
  - Murals on three courtyard walls and the Sanctum's east wall.
  - Rune steles flanking the courtyard monument.
  - Teal and amber accent lights at the portals; emerald light at the woods shrine.
- **Puzzles as engineered artefacts** (logic unchanged):
  - **Seven Blades:** each founder stands on a bronze gear turntable that turns with it; its runes light turquoise when the founder faces the right road.
  - **Woods shrine:** the watcher stones are carved steles whose rune channels light emerald when their gaze is right.
  - **Seven Bells:** the ritual platform's inlays burn in each bell's colour as the vigil is rung in order.

## Tests run, with results

| Check | Result |
|---|---|
| Parse check | `bad=0` |
| Playtest | **106 passed, 0 failed** |
| Save / continue test | 4 of 4 pass |
| Camera audit | All 294 cases run once. That run flagged a mural placed across the bastion approach; the mural was moved and the 288 sweep cases were re-run: 2 flagged, both known (the Sanctum blade-plinth view and the dark arena frame) |
| Performance (ms/frame) | courtyard 11.32, bastion 5.02, woods 4.08, sanctum 5.65, bells 4.69; average **6.15** (last pass 6.87) |
| Matching before/after | `shots/overhaul/phase4_before_after.png` (13 framings) |

## Known problems

- The "after" shots show an "ARCANE MISSILES" cooldown in the HUD that the "before" set does not. Nothing in this pass touches input or skills. The most likely cause is keystrokes reaching the shot window while it had focus; this is not proven.
- The overall frame is still dark, by design for night. The richest colour is in the accents and interiors.
- `C:\shots\phase4\portal.png` is a stray Blender preview written outside the project. Deleting it was blocked by a safety check, so it is still there and can be deleted by hand.
- No new gameplay video was recorded in this pass.
