# The Hollow Crown: visual audit and art direction (Stage 1)

Date: 2026-12-20. Scope: the whole game (Sanctuary and Vareth). The benchmark chamber is the Guardian's Sanctum. Its before shots are in `docs/visual_benchmark/before/`. The camera positions are listed at the end of this file.

## 1. How the world is built today

| Layer | What it is | Verdict |
|---|---|---|
| Region scripts (`scripts/world/sanctuary/locations/*.gd`, `scripts/world/vareth/locations/*.gd`) | Rooms, walls, floors, plinths, steps, signs and trim are built at runtime from `kit.box` / `kit.cyl`. There are about 250 primitive calls in the Sanctuary and about 130 in Vareth. | **The core problem.** Every room shell is six boxes. Walls have no thickness change, plinth, cornice or recess. |
| Blender monuments (`tools/blender/build_sanctuary_monuments.py`, `kit2`, `kit3`) | Founders, blade monuments, bells, colossus, portal, arch, buttress, vault bay, pillars, stele, citadel. | **Keep and upgrade.** These are real models, but they are built from extruded boxes and lathes with almost no bevel or moulding. They read as "detailed blocks". |
| Vareth Blender kits (`build_vareth_arch.py`, `build_vareth_forest.py`, `build_vareth_dungeon.py`) | Aqueduct bays, gate frame, housings, gears, trees (bmesh tubes with scanned bark), roots. | **Keep.** The trees are the best-made assets in the game. The architecture has the same "boxes with trim" problem. |
| Megascans | Rocks, cliffs, logs, ferns, moss, columns, arches, statues, and 2K tiling surfaces. | **Keep for nature.** For architecture, a scan is only the surface on top of geometry; it doesn't replace modelling. |
| Materials (`scan_triplanar.gdshader`) | World-space triplanar scans with gain-matched colour, procedural ashlar, grime streaks, moss/snow on top. | **Good base.** Missing: edge wear, cavity darkening and per-asset variation. Every wall uses the same three surfaces, so every structure looks alike. |
| Lighting | One moon, ambient tuned per zone mood, sparse omni lights, two spot shafts in the Sanctum. | **Flat.** Interiors are lit by ambient light, so forms don't separate. There is almost no warm/cool contrast. |
| Renderer | Desktop runs **Forward+** (`project.godot` sets only `rendering_method.mobile="gl_compatibility"`). TOOLKIT_GUIDE.md still says Compatibility. | New work is checked in Forward+ (what you play). Shaders avoid Forward+-only features, so the mobile/Compatibility fallback still renders. |

## 2. The biggest problems, ranked

1. **Room shells are boxes.** Walls, floors and ceilings come from `kit.room` and have no architectural layers (plinth, dado, pilaster, recess, string course, cornice). This affects every interior: archive, Sanctum, bastion, hospice, watchtower and Vareth Sanctum.
2. **Ornament is flat strips.** Arches are thin extruded bands, vault ribs are flat bars, and the "carvings" are text labels on boxes.
3. **One stone, one tone, everywhere.** `granite_dark` covers whole halls, and the same tiling scan sits on every wall. There is no edge wear, no cavity, no damp at the base and no variation between blocks.
4. **Labels on boxes stand in for objects.** Puzzle plinths are boxes with names printed on them, and mechanisms are cylinders and torus rings.
5. **Lighting doesn't compose.** There is no focal hierarchy, the interiors are a single blue cast, and the fog is used as a tint rather than as depth.
6. **Nature and architecture don't meet.** Roots and moss sit next to masonry instead of growing over and through it. (Fixed this round: the flat root-patch "slabs" and the stilted root curtains.)
7. **Terrain cliffs.** Low-poly cliff meshes. Fixed this round: they now use a slate rock surface with snow on ledges only. They still need sculpted cliff geometry.

## 3. Assets to keep

- Trees and the root pieces (rebuilt this round).
- The guardian colossus, founder statues (now with seven distinct swords), bells and blade monuments.
- Megascans rocks, cliffs, logs, ferns and moss, the scanned columns and arches, and all scan surfaces.
- `scan_triplanar.gdshader` (to be extended, not replaced).
- Every gameplay system, collider layout, puzzle and door: the visual overhaul replaces meshes, not the logic behind them.

## 4. Visual direction

**One idea per region, each with its own architectural language:**

| Region | Language | Stone and metal | Light |
|---|---|---|---|
| Broken Approach and Courtyard | Fortified Order: battered walls, crenellations, heavy round arches | Grey-blue granite, iron | Cold moonlight, a warm beacon |
| Guardian's Sanctum (benchmark) | Sacred Order: clustered columns, ribbed vaults, deep lancet recesses, bronze mechanism | Pale limestone with darker plinths, aged bronze | Cool oculus shaft on the colossus, warm braziers at human height |
| Sunken Archive | Scholarly: timber stacks, low groin vaults, damp | Ochre sandstone, dark oak | Candle and lamp pools in darkness |
| Western Bastion and Woods | Military ruin overtaken by forest | Mossed granite | Green-gold daylight |
| Eastern Hospice | Domestic and charitable: plaster, timber, small arches | Lime-washed stone | Warm, low |
| Northern Watchtower | Vertical: a stair tower, iron balconies | Dark slate | Wind, cold rim light |
| Vareth forest and Hearthward | Living timber: carved posts, woven roofs | Oak, wicker, river stone | Dappled green-gold |
| Overgrown Aqueduct | Engineering: arcade piers, voussoirs, channel cornice | Green-grey ashlar, copper | Late sun through the arcade |
| Rootbound Sanctum and Monarch arena | Stone swallowed by roots: masonry pushed apart from inside | Ashlar and bark, amber sap | Amber sap glow against violet corruption |

**Rules for every important structure:**

- Silhouettes need three layers: base (plinth, footing), body (shaft or wall with recesses) and crown (capital, cornice, parapet).
- Every edge is bevelled or chamfered. Mouldings are real profiles swept along the edge, never flat strips.
- Depth beats texture. A 40 cm recess with a shadow inside it does more than a 4K texture.
- Materials: a scan surface, plus per-vertex cavity darkening and edge wear baked in Blender, plus damp at the base and moss only where water collects.
- Lighting: one focal point per room, warm against cool, with fog giving depth behind the subject, not hiding it.
- Budget: hero pieces up to about 60k triangles, repeated modules up to 8k, and LODs for anything seen from more than 40 m.

## 5. Benchmark plan (Stages 2 to 4): the Guardian's Sanctum

Keep the location, the 30 × 40 m footprint, the collision of the floor and doors, the seven trial pillars (blade monuments), the floor-seal interaction, Ilyra's dais, the lift, and the Ancient Way door and its tunnel.

Rebuild:

- **Wall bays.** A new Blender module (`tools/blender/build_sanctum_v2.py`) 10 m wide and 14 m tall: moulded plinth, recessed lancet bay with jambs and voussoirs, clustered engaged columns with bases and carved capitals, a string course, a clerestory recess, and a corbelled cornice.
- **Ribbed vault.** A quadripartite vault with diagonal and transverse ribs and carved bosses, replacing the flat-rib bays.
- **Central shrine.** A stepped and moulded throne dais under the colossus, with a carved front relief and bronze braziers.
- **Floor medallion.** Real inlay geometry: concentric moulded rings, a raised bronze seven-pointed star with the eighth ray broken, and segmented stones.
- **Mechanism.** A toothed bronze ring around the seal, pawls, and chains running into the floor.
- **West portal.** A deep doorway with receding arches around the Ancient Way door.
- **Lighting.** A cold oculus on the colossus, warm braziers on the dais and at the trial pillars, and a darker periphery.

The before and after shots use the same camera positions (the `shots` tool):

| Shot | Position, yaw, pitch, distance |
|---|---|
| s1_entrance | `-5,-23,13 : 0 : -6 : 6` |
| s2_side | `10,-23,6 : 40 : -8 : 6` |
| s3_seal | `0,-23,7 : 0 : -40 : 9` |
| s4_westdoor | `-10,-23,4 : 90 : -8 : 5` |
| s5_vault | `0,-23,8 : 0 : 35 : 4` |
| s6_colossus | `0,-23,-4 : 0 : -2 : 5` |

Stage 5 (propagating to the other regions) starts only after the benchmark is approved.
