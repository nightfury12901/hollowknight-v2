# Guardian's Sanctum: visual benchmark (Stages 2 to 4)

The before and after shots were taken in the real game through `tools/sanctuary/shots.tscn`, from
the same six cameras listed in `docs/VISUAL_AUDIT_AND_DIRECTION.md`:

- `before/`, `before_sheet.jpg`: the hall as it was.
- `after/`, `after_sheet.jpg`: the v2 hall.

## What changed

| Element | Before | After (v2) |
|---|---|---|
| Walls | Flat kit boxes, strip "arches" and buttresses | Wall bays built in Blender (`sv_bay`, 10 x 14 m). Each bay has a moulded plinth and clustered piers with bases, annulets and foliate capitals. Inside the recess are voussoir arches with a hood moulding, twin-lancet blind tracery with an oculus, and a dado arcade. Above run a string course, a quatrefoil clerestory band and a corbelled cornice. |
| Ancient Way door | Box frame | `sv_bay_door`: a doorway with three receding orders inside the bay. |
| Ceiling | Flat vault caps | `sv_vault`: quadripartite rib vaults with roll-moulded ribs and a carved boss. |
| Trial pillars | Box plinths, flat blade cut-outs, flat names | `sv_blade_plinth`: a moulded plinth with inset name panels. Each founder's own sword is planted in it point-down (the same seven designs as the courtyard statues). |
| Seal | Flat ring decals | `sv_medallion`: a segmented stone field, a bronze eight-ray star (the eighth ray broken), a toothed mechanism ring with pawls, a central seven-point seal and chains. |
| Throne | A flat disc | `sv_dais`: two moulded tiers, a frieze of the seven blades, and two bronze braziers that are lit. |
| Lighting | One strong blue ambient fill | A dimmer neutral ambient. The cold oculus shaft contrasts with warm brazier and recess lamps. |
| Material | Even, clean tiling | Weathering baked into the mesh colour attribute: occlusion (R), worn arrises (G) and damp feet (B). The `scan_triplanar` shader reads it through `vcol_weather` on the `sv_*` materials only. |

## How it is built

- Builder: `tools/blender/build_sanctum_v2.py`. It writes the GLBs to `assets/environments/sanctuary_monuments/sv_*.glb` and the sources to `assets/blender_sources/sanctum_v2/`.
- Every piece is bevelled. Ambient occlusion is baked with Cycles into vertex colours.
- Triangles per piece:

  | Piece | Triangles |
  |---|---|
  | Wall bay | about 15.6k |
  | Door bay | about 18.7k |
  | Vault | about 13.3k |
  | Medallion | about 13.8k |
  | Dais | about 1.8k |
  | Blade plinth | about 0.9k |

- Wiring:
  - `sanctum.gd` `_build_hall_v2()` places the pieces; `V2()` is the switch. Pass `--no-sanctum-v2` to show the old hall for comparison.
  - The old kit room stays behind the new pieces as backing and collision.
  - Every interaction is unchanged: the pillar trials, the seal, Ilyra, the lift, the Ancient Way door and the tunnel.
- Colliders: `monuments.gd` `_add_colliders` gives the bays, piers, plinths and dais simple boxes, with no camera hulls.

## Known weaknesses

- The old kit wall faces still show in the corners and between the bay tops and the vaults.
- The floor is still the old blue flagstone. It should become a warmer, worn paving that matches the walls.
- The planted swords read dark against the dark bays, so they need rim or accent light.
- The grass patches on the hall floor pre-date this work and look out of place.

## v3: the Sworn Architecture

The concept is in `docs/SANCTUM_ARCHITECTURE_CONCEPT.md`. The shots are in `v3/`, with `v3_sheet.jpg`
for all cameras and `before_v2_v3.jpg` for the three-way comparison.

- **Builder:** `tools/blender/build_sanctum_v3.py` writes 19 pieces (`sv3_*.glb`):
  - three-tier wall bays of four kinds (candle niche, seven-light tracery, door, tower) in five widths;
  - the sheathed pier;
  - the Oath Screen with its rose of seven blades;
  - the Portal of Orders;
  - the south lunette;
  - three coffered vault bays (plain, oculus, broken);
  - modelled paving, the heptagonal candle plinth and the root breach.
- **Godot:** `sanctum.gd` `_build_hall_v3()`, `_build_root_breach()`, `_light_hall_v3()`. Flags:
  - `--no-sanctum-v3` shows v2;
  - `--no-sanctum-v2` shows the original hall.
- **Lighting:**
  - a cold key light through the north window (shadowed and volumetric);
  - a volumetric oculus shaft and a cold light through the root breach;
  - warm candle and brazier pools;
  - a fog volume for depth.
- **Tests:** Sanctuary playtest 106/106.
- **Frame time** (`perf.tscn`, Sanctum spot, same run):

  | Hall | ms per frame |
  |---|---|
  | Original | 8.1 |
  | v2 | 10.6 |
  | v3 | 11.3 |

  v3 is 3.2 ms over the original, more than the 2.5 ms budget. The scene is about 480k triangles against the planned 350k.
- **Open points:**
  - Simpler versions for distant views (LODs), or merged wall bays.
  - The planted swords still read as thin dark verticals from a distance.
  - The waystone's blue base clashes with the new floor.
  - The north window's backlight is subtle in the default camera.
