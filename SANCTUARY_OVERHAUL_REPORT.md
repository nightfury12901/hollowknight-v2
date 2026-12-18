# Sanctuary Visual Overhaul: Report

The project builds the Sanctuary only; the other six regions are reference direction (`docs/references/`). Nothing is committed or pushed. Backups are in `../_backup_before_sanctuary_20261218/`:
- `kit`, `sanctuary_environment`, `west`, `sanctum`, `archive`, `lore` (all `*_pre_overhaul`)
- the full `project_snapshot.tar`

## Before / after
- `shots/overhaul/before_after.png`: all 13 fixed camera positions, before (left) and after (right).
- `shots/overhaul/before/_sheet.png` and `after/_sheet.png`: contact sheets.
- `shots/overhaul/hero/_sheet.png`: Gate of Arrival, Court of Blades, Sanctum colossus, Vigil tablet, bells and courtyard. Captured with the earlier COLOUR preset.
- `shots/overhaul/clean/_compare.png`: the three ASCII settings compared.
- To reproduce: `tools/sanctuary/overhaul_shots.ps1 -Out <name>`.

## Changes

### Readability: ASCII and colour
- **New default preset, SANCTUARY CLEAN:**
  - 56 rows (larger cells)
  - edge-line glyphs off
  - glyphs drawn only on lit surfaces (dark threshold 0.26)
  - the smooth image shows under the glyphs (cell fill 0.7)
  - thinner ink
  - the scrolling-letter layer is off
- This fixes the "cluttered and unreadable" look without touching the shader. F1 still cycles through SANCTUARY COLOUR, FINE, CLASSIC (ORIGINAL) and PIXEL ONLY; every preset now sets all its keys, so cycling no longer leaks settings.
- **Colour:**
  - Environment GLBs are tinted per material (they had white albedo): pine green, bone stone, slate cliffs, ice blue.
  - The kit palette was reworked to cold slate, bone granite, bronze, teal water and red/violet cloth.
  - There is a sky with a cold horizon and a warm dawn rim light.

### Camera
- The camera never actually collided before, because the sub-viewport's own world returned a null physics space. It now sphere-casts against the world and against camera-only blockers on rocks, walls and trees.
- It tries higher pitches before pulling in close, and eases back out.
- Per-zone pitch limits: the gorge has a minimum, and the Sanctum has a maximum of 5°, so it frames the colossus.
- The Western Bastion gate moved from z 32 to z 26. The camera used to end up inside the courtyard's south-west tower there.

### Darkness
- Per-zone moods (ambient colour and strength plus fog) for the archive, bells, vault, sanctum, woods and gorge. Dark places are tinted, never black.
- The courtyard's black roof slab is gone, replaced by the open Hall of Arrival.

### UI
- Notifications moved from mid-screen right to the **bottom-right**: smaller, at most three at a time, quest toasts one line.
- The interaction prompt is smaller and lower.
- The location title card is higher, smaller and shorter.

### Monuments (Blender, `tools/blender/build_sanctuary_monuments.py`)
Nine new GLBs:
- three hooded founders: planted, salute, kneel
- a carved pedestal
- the 19 m Guardian colossus, with chains and a crown of seven blades
- the Order bell
- a gothic arch, a ribbed column and a buttress

The colliders are simple shapes, and the originals are untouched.

### Locations
| Location | What changed |
|---|---|
| **Approach** | New Gate of Arrival: a great arch over the road, saluting founders on pedestals, banners and the inscription "ENTER AS ONE WHO KEEPS". |
| **Courtyard** | The roofless Hall of Arrival: ribbed columns (two broken), an architrave, a pointed arch and a fallen column. |
| **Western Bastion** | Now the **Court of the Seven Blades**: 9 m founders on carved, inscribed pedestals around a stepped compass dais, armory under an awning, the vault door under an arch, and the **Vault of the Seven** crypt below. The puzzle logic, flags and rewards are unchanged. |
| **Guardian's Sanctum** | Rebuilt as a 30 × 40 × 20 m hall: the **18 m colossus** behind Ilyra's dais, Order columns for the seven trial pillars (names carved at eye level, arranged to leave the processional axis open), blind gothic arcades, buttresses, a seven-blade frieze, an oculus with light shafts, bronze processional rings and fallen masonry. Every interactable is kept. |
| **Bell Chamber** | Rebuilt around the **Vigil tablet**: seven verses carved into the south wall, each beginning with its bell's symbol. Real bell GLBs on a timber yoke, carved symbol plaques replacing the floating labels, ribbons, braziers and a saluting founder. The tablet order is checked against `VIGIL_ORDER` in the playtest. |
| **Ancient Way and Waygate** | An Order arch, inscriptions and braziers on the gorge portal. The Waygate is framed by an arch and two planted founders. Roots moved onto the gorge walls. |
| **Hospice** | Lantern porch, sills, herb beds and drying linen: a compact warm block. |

### Reference library
`docs/references/` contains:
- a README covering how each supplied image is used and the ASCII rules
- seven region files with eight categories each
- `sanctuary_details.md`
- `images/` (supplied references, Blender renders and in-game shots)

No web images were downloaded.

## Tests run, with results
| Check | Result |
|---|---|
| Parse check (all scripts) | `bad=0` |
| Playtest | **102/102 pass**. The 5 new checks cover: founder monuments with blades, solved blades glow, vault crypt down and back, tablet order matches the puzzle. |
| Continue/save test | Pass |
| ASCII shots, all 13 positions plus hero and gorge probes | Captured and reviewed |

## Known problems and not done
- **Root-Cut Gorge / Waygate framing is still poor.** The gorge is a very narrow slot in the terrain GLB, so the camera can only look steeply down it. A real fix means widening the gorge in the terrain asset and re-exporting it. I did not do this, because it touches the shared terrain.
- **Whispering Woods** is still the darkest exterior, readable but heavy.
- **Not done:**
  - small courtyard statues are not yet replaced by founders
  - no extra arch rhythm under the aqueduct
  - no inspect zoom on the Vigil tablet (reading it uses the record screen)
- The hero shots were captured before the CLEAN preset became the default.
- The 77 s demo video (`shots/sanctuary_demo.mp4`) predates the overhaul and has not been re-recorded.
- **Not tested by hand:** real-time play feel of the new camera pitch limits and the denser Sanctum at full frame rate. All checks above are scripted.
