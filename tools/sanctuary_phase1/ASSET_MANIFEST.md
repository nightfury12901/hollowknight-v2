# The Hollow Crown — Last Sanctuary Phase 1 Asset Manifest

Generated with the attached terrain script and the more complete attached environment script (the `(1)` version, renamed to `generate_sanctuary_environment.py`). The smaller vegetation-only duplicate is preserved in `alternates/` for reference but was not used for the main export.

## Build result

- Terrain: 260 m × 260 m glacial valley. Includes terrain mesh, frozen river and ponds, two generated frozen falls, 34 scattered cliff masses plus selected landmarks, and zone empties.
- Environment: 1,146 placed prop/vegetation instances sharing a compact mesh library. Includes pines, dead trees, shrubs, grass, moss rocks, roots, logs, boulders, stone fragments, ruined walls, fallen pillars, ancient stones, paving, cairns, blade graves, plinths, waystones, bridge stub, camp ring and memorial arcs.
- Preview: 1440 × 900 Blender render of both exported GLBs assembled together.
- Asset library: 54 individual GLBs under `output/assets/`.
- Actual export sizes: terrain 4,790,776 bytes; environment 1,115,456 bytes; preview 1,746,004 bytes. Rebuilds may change byte sizes between Blender versions.
- Blender used: 5.3.1. Both GLBs imported back into Blender and rendered together successfully.

## Main files

| File | Contents |
|---|---|
| `generate_sanctuary_terrain.py` | Deterministic heightfield, paths, river, falls, cliffs and markers; exports terrain GLB and layout JSON |
| `generate_sanctuary_environment.py` | Matching heightfield, asset library, authored landmarks and constrained prop/vegetation scatter; exports environment GLB, library GLBs and stats |
| `render_sanctuary_preview.py` | Imports both GLBs, creates a review camera/lighting rig and saves the preview PNG |
| `output/sanctuary_terrain.glb` | Terrain foundation; objects suffixed `-col` are named as collision candidates |
| `output/sanctuary_environment.glb` | Placed environment dressing, shared meshes across instances |
| `output/sanctuary_preview.png` | Review render; not the Godot ASCII post-process output |
| `output/sanctuary_layout.json` | Zone markers, path samples, and Blender-to-Godot coordinate notes |
| `output/environment_stats.json` | Scatter counts and source asset triangle counts |
| `output/assets/*.glb` | Reusable individual vegetation/prop variants |

## Scatter results

The script treats requested scatter counts as upper bounds and honors terrain, slope, water, path and courtyard exclusions. Results: 345 pines, 70 dead trees, 86 shrubs, 280 grass clusters, 85 moss rocks, 3 fallen logs, 6 stump/root clusters plus 42 root flares; 44 boulders, 20 ruined walls, 14 fallen pillars, 8 ancient stones and 110 stone-fragment clusters. It also places named landmark props and cracked paving. Lower-than-requested counts in some categories are expected under the script's clearance rules.

## Coordinate/import notes

Authoring coordinates are Blender X east, Y north, Z up. The terrain JSON records Godot coordinates as `(x, z, -y)` after glTF's Y-up conversion. The scripts suffix collision-intended meshes with `-col`; confirm the project's Godot 4.8 glTF import settings actually generate the desired collision bodies before using them in a level. Keep the landscape and environment transforms aligned at the origin.

## Scope and limitations

This is Phase 1 terrain and environment dressing, not a finished Sanctuary. The central courtyard, western forest area, eastern ravine/aqueduct corridor, northern approach and southern dungeon pad are reserved for later work. The final monastery architecture and dungeon are intentionally absent. Preview lighting is for inspection only. Godot import, gameplay camera fit, collision behavior, performance and ASCII shader readability have not yet been validated in the game.
