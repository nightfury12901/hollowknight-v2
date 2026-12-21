# Preparing the next region

This is the working method that the Sanctuary and Vareth region passes settled on. Start a new region from here. Standards are in `docs/REGION_ART_STANDARDS.md`; the per-location history is in `docs/region_pass/README.md`.

## 1. Composition first, then hero geometry

- Block the region's spaces with the existing kit (`kit.gd` rooms, boxes, stairs; `vareth_kit.gd` terrain, forest, cover) until gameplay, colliders and quests work.
- Then replace the primitives that the player looks at with Blender hero pieces:
  - keep the primitive as the collider and hide its mesh (`mesh.visible = false`);
  - place the piece over it.
- Do not add colliders to pure dressing that sits out of reach (bridges overhead, roots above an arena, spouts on an aqueduct).

## 2. Blender builders

All builders are under `tools/blender/` and run headless:

```
blender -b --factory-startup --python tools/blender/<builder>.py -- [piece,piece,...]
```

| Builder | Contents |
|---|---|
| `build_sanctum_v2.py` / `v3` | Mesh builder (`MB`: box, lathe, limb, ball, torus, prism), materials, `finish_objs` (join, weld, bevel, vertex-colour weathering, glTF export, `.blend` source) |
| `build_region_vareth.py` / `2` | Vareth helpers: `root()`, `spiral_carving()`, `growth_mark()`, `round_arch()`, `coursed()`, the timber `house()` generator |
| `build_region_sanctuary.py` / `2` | Sanctuary helpers: `snow()`, `jagged()`, `quoins()`, `slit()`, curtain and pilaster modules |
| `build_region_pass3.py`, `4`, `5` | Pass pieces. They show how to import the helper modules (strip `sys.argv` before importing, see pass 4) |

- **Material names bind in Godot by name:**
  - `sr_*` / `sv_*` → `scan_reskin.gd` / `monuments.gd`;
  - `v_*`, `timber*`, `shingle`, `thatch` → `vareth_kit.bind()`.
- **For a new region:** add its material prefix and a `bind()` entry first. Unknown names keep the flat Blender colour.
- **Front convention:** Blender +Y is Godot −Z at yaw 0; Blender Z rotation equals Godot yaw.
- **Triangle budget used so far:**

  | Piece type | Triangles |
  |---|---|
  | Modules | 0.3k–5k |
  | Buildings | 7k–20k |
  | Landmark portals and towers | 12k–20k |

  With these, the frame time held at about 10.4 ms (Sanctuary) and about 7 ms (Vareth).

## 3. Placement and override mechanisms

- **Overrides by name:**
  - `vareth_kit.ARCH2` searches `assets/environment/vareth/region/` first, so a GLB there with an existing piece's name replaces it everywhere.
  - Sanctuary does the same through `Monuments.REGION_FILES`.
- **Gating:**
  - every region-pass addition checks `has_region_piece()` / `Monuments.SR()`, which require the file to exist and no `--no-region-kit` flag;
  - this gives an A/B switch for performance and regression checks.
- **Room hooks:**
  - `kit.room_hook` and `kit.bookcase_hook` let a location dress every room or bookcase it builds;
  - Sanctuary uses `RegionDress.dress_room` / `dress_case`; Vareth uses `vareth_kit.dress_room`;
  - set the hook before building the rooms and clear it after.
- **Helpers:**
  - `RegionDress.curtain_run` (wall modules along a line);
  - `ruin_house`, `wayshrine`;
  - `vareth_kit.wall_run` (retaining walls over a primitive box);
  - `span_piece` (a piece stretched between two points: bridges);
  - `waterfall` (sheet and foam).
- **Scanned dressing:** keep it off new set-pieces with `sanctuary_region.CLEAR_ZONES` (Sanctuary) or `v.clear()` before `v.forest()` (Vareth).

## 4. Quality-control loop (run it for every location)

1. **Shoot identical before/after cameras:** `tools/sanctuary/region_shots.ps1`. Add the new region's cameras to its lists and shoot the "before" set on the unmodified scripts first.
2. **QC sweep:** at least two extra angles per location, through `res://tools/sanctuary/shots.tscn` with `--shot=name:x,y,z:yaw:pitch:dist`.
   - Yaw 0 faces −Z and 90 faces −X; a positive pitch looks down; `g` seats the camera on the ground.
3. **Identify a mesh:** `--pick=fx,fy` lists the meshes and materials under a screen point. This is how the Sanctuary's cyan river was traced to an imported `RiverIce` mesh.
4. **Check list:**
   - primitive shapes in view;
   - flat untextured materials (emissive "flat" colours);
   - repeated modules;
   - floating or buried pieces (`k.seat()` and terrain height);
   - dressing hidden by trees;
   - cameras that cannot see what they are meant to show.
5. **Regression:**
   - the Sanctuary playtest;
   - Vareth m1, m4, m5, m6, m7, m9 and save;
   - the Monarch bot;
   - perf with and without `--no-region-kit`;
   - both parse checks.

   Known pre-existing m6 failures are documented in `docs/region_pass/README.md`.

## 5. What to watch for

- **Shared random sequences:** forest and feature placement in `vareth_kit` draw from one random sequence, and the colliders placed from it are part of the level. A new scatter pass must use its own `RandomNumberGenerator`, or it moves every feature after it. This broke a route test in pass 5.

- **Mesh colliders:** a piece placed with collide `"mesh"` gets a trimesh collider from its new geometry. Keep ground-level roots and porches low, or use `"box"`.
- **Imported scans:** the forest-floor and moss tints can dominate. `vareth_ground.gdshader` now has `floor_detail` (leaf litter, earth, tone); reuse that approach for new terrain.
- **Dense canopies hide set-pieces:** place landmarks where a route camera can see them, and confirm with a shot.
- **Assets from Fab:** the user downloads them. Never use the browser for Fab, never accept its EULA, and never use Personal-licence assets.
