# Vareth visual audit and asset inventory (2026-12-20)

Sources:
- the walkthrough `shots/vareth_demo.mp4` (frames in `shots/vareth/audit/`);
- the area shots in `shots/vareth/areas/`;
- the scripts, GLBs and shaders in the repository.

Solution codes:
- **E**: existing local asset.
- **D**: new download.
- **B**: Blender modelling.
- **G**: Godot change.

## 1. Prioritised visual audit

| P | Location | What is wrong | Why it looks wrong | Replace / improve with | Code |
|---|---|---|---|---|---|
| 1 | All forest (`build_vareth_trees.py` trees, `vareth_bark.gdshader`) | Trunks are smooth brown tubes with no bark detail. The canopy is made of single ivy-leaf cards. | The procedural bark has no texture detail at play distance. Ivy leaves on 30 m trees read as giant plastic leaves. | Rebuild the trees with the scanned bark (Mobile Trees trunk texture, beech-trunk scan) and the leafy-branchlet card atlas from Mobile Trees. Make more limbs, real forks and five families. | E + B |
| 1 | All forest | Only 7 tree models. Mid-size trees repeat in the same silhouette. | Too few silhouettes, so the forest reads like a grid. | Add tall-narrow, twisted-old, part-dead and corrupted families. Plant in clusters with clearings, add background silhouettes. | B + G |
| 1 | All forest, Canopy, Stag clearing | The camera goes inside trunks, roots and foliage (audit frames f_030, f_052, f_076). | The camera collides with nothing that belongs to the vegetation. | Spring-arm collision against trunks and architecture; fade foliage near the camera. | G |
| 1 | Gate, basin, root pieces (`vareth_bark` corrupt seams, ground shader B mask) | Purple vein lines across whole walls, roots and the entire basin floor. | One shader effect repeated at one intensity over everything. It sits on top of the world. | Ground corruption becomes a sparse fissure pattern that grades by intensity. Add blackened root growth geometry, cracked-stone patches, amber/violet glows only in fissures, and black-sap pools. | B + G |
| 1 | Root pieces (`root_arch/wall/tangle/bridge/climb`) | Smooth cylinders, often crossed as an "X" (basin fence, aqueduct, river road). | Primitive tubes with no taper detail, and repeated with the same rotation. | Use the scanned roots (`ancient_temple_jungle_roots`, `nordic_forest_ground_patch_root`) and rebuild the root GLBs with bark texture, taper and flare. Remove the X-fences. | E + B |
| 2 | Rootbound Gate | The housings are flat neon-green boxes and the gear is a flat disc. | The copper material is unlit-looking saturated green with no metal response. | Use the scanned oxidized copper surface on the copper material; bevelled, toothed gear and housing geometry. | E + B |
| 2 | River regulator, aqueduct, river road walls | Box masonry with a tiled triplanar texture and no trim or mouldings. | Large flat faces with no edges, so the scale is unreadable. | Build masonry kit pieces with plinths, cornices, voussoir arches and buttresses (Blender), dressed with the scanned stone surfaces and ruins. | B + E |
| 2 | Overgrown Aqueduct | Plain box piers, no capitals or arch rings. Root X-braces. | Not readable as engineering. | Monumental arcade piece: piers with bases and capitals, voussoir arches, channel cornice, broken spans, roots growing over it. Use the scanned church columns and arches at ground level. | B + E |
| 2 | Hearthward | Same house mesh repeated; few props. | One silhouette repeated, and the village has nothing in it. | Three new house types, a workshop, herbalist shelter, communal fire, stalls and a prop set (barrels, crates, firewood, baskets, racks, benches), plus logs from the scans. | B + E |
| 2 | Rootbound Sanctum | Black rooms with flat walls; primitive pink bars and cyan cylinder levers. | No architecture, and lighting is the only thing defining the space. | Pilastered walls, a vaulted ceiling with ribs, carved reliefs, root curtains, real lever and gate models, warm braziers per room, a distinct look for each room. | B + G |
| 2 | Three Living Seals | Cylinders with glowing rings. | Reads as UI, not as an artefact. | Carved bronze-and-stone seal mechanism: toothed rings, pointer, root sockets, a central coupling gear. | B |
| 3 | Rootbound Monarch | Blobby low-poly spheres, cream balls, a box head. | Primitive, so it doesn't read as stone-and-root. | Rebuild in Blender: stone body plates, root limbs, bark texture, crown of copper and seed pods, warden helm; keep the rig and clips. | B |
| 3 | Basin arena | Purple floor everywhere; crossed root fences. | Same as the corruption item. | Buttress-root walls from the rebuilt roots, sparse fissures, a Heartwood glow. | B + G |
| 3 | Terrain | Uniform moss ground, stretched on steep faces (Hollow shaft, gorge walls). | One surface and planar projection on slopes. | The ground shader blends moss, forest floor, mud and rock by slope and noise; triplanar on steep slopes; cliff scans over steep terrain. | E + G |
| 3 | Fallen logs and rocks | Mostly the same `large_fallen_tree` and `mossy_rock_formation`. | Few variants. | Add the unused scans (`fallen_pine`, `dead_tree`, `spruce_trunk`, `pine_stump`, `beech_tree_trunk`, `granite_cliff`, coastal cliffs) and authored log arrangements: across the stream, against rocks, half-buried. | E |
| 4 | Enemies and NPCs | Simple box-and-cone humanoids. | Built as placeholders. | A pass over proportions and materials (cloth and leather texture). Deeper work only for the Monarch. | B |

## 2. Downloaded asset inventory

Format column: "glTF mid" means a Megascans glTF, medium tier, 2K maps (albedo, normal, ORM). UE surfaces are 2K, split into B, N and ORM.

| Asset | Format | Maps | Imported | Intended Vareth use |
|---|---|---|---|---|
| ancient_temple_jungle_roots | glTF mid | 2K albedo/normal/ORM | `megascans/vareth` | roots over masonry (gate, aqueduct, Sanctum) |
| beech_tree_trunk | glTF mid | 2K | `megascans/vareth` | hero trunks and snags; bark reference |
| large_fallen_tree | glTF mid | 2K | `megascans/vareth` | fallen logs, bridges |
| fallen_pine_tree | glTF mid | 2K | `megascans/sanctuary/fallen_pine` | fallen logs (2nd silhouette) |
| dead_tree | glTF mid | 2K | `megascans/sanctuary` | part-dead trees, corrupted zones |
| nordic_forest_tree_trunk_spruce_large | glTF mid | 2K | `megascans/sanctuary/spruce_trunk` | standing dead snags |
| pine_tree_stump, mossy_stump | glTF mid | 2K | yes | stumps, grove, settlement |
| mossy_rock_formation, lichen_rock, small_granite_rock, nordic_forest_cluster_rock_small | glTF mid | 2K | yes | rocks and boulders |
| granite_cliff; large, massive and other nordic coastal cliffs | glTF mid | 2K | yes | cliff faces over steep terrain |
| nordic_forest_ground_patch_root | glTF mid | 2K | yes | exposed root patches |
| icelandic_moss_clusters, lady_fern, english_ivy | glTF / FBX | 2K | yes | ground cover, ivy on stone |
| castle_wall, damaged_castle_wall, modular_stone_wall, mossy_stone_wall | glTF mid | 2K | yes | masonry ruins |
| castle_stairs, medieval_church_ruin_stairs_01 | glTF mid | 2K | yes | stairs |
| chapel_pillar, church columns 01/02, ruin column, medieval_church_ruin_pillar_01, decorative_statue_pillar | glTF mid | 2K | yes | columns (aqueduct base, Sanctum) |
| ruin arches 01/02/04, mossy_chapel_arch, ruin door, door_frame_weathered, iron gate fence | glTF mid | 2K | yes | arches, doors, gates |
| roman_statue | glTF mid | 2K | yes | statues (Sanctum, aqueduct) |
| urban cobblestone kerb | glTF mid | 2K | yes | road edges |
| ancient_arch (ancient_tunnel) | glTF | 2K | `sanctuary` | Sanctuary tunnel (used) |
| Surfaces: mossy_forest_floor, rocky_forest_floor, nordic_moss, black_slate, oxidized_copper_sheet, granite_floor_tiles, flagstone ×3, old/stone walls, snow ×2 | 2K | B/N/ORM | `megascans/surfaces` | terrain, masonry, copper |
| Mobile Trees Model (accepted earlier, kept for Vareth) | ASCII FBX + TGA | 2K leafy-branchlet card, 2K bark + normal | **not yet** | tree bark and canopy cards |
| christmass_trees_pack (firs) | .blend | 2K | `megascans/trees` | Sanctuary firs; not suited to Vareth broadleaf |
| RHAUM // The Hellforged Colossus (Sketchfab, CC-BY-4.0) | glTF | 2K | no | evaluated for the Monarch: a fiery humanoid demon that clashes with the root-and-stone Boss Bible, so **not used** |
| death_samurai | glTF | 2K | yes | Sanctuary Sentinel (not Vareth) |
| sword.zip (vedoxox, CC-BY) | glTF | 1K | yes | Kael's sword |
| fantasy_gradient_sword, swords_set | FBX, .blend | - | no | spare; not needed |

## 3. Blender pipeline

- **Blender MCP:** not connected in this session; no Blender MCP tools are available.
- **Blender 5.3:** installed at `C:/Program Files/Blender Foundation/Blender 5.3/blender.exe`. Background Python works (`-b --factory-startup --python`).
- **Existing automation:**
  - `tools/blender/build_vareth_trees.py`, `build_vareth_arch.py`, `build_vareth_characters.py`;
  - `build_sanctuary_characters.py`;
  - `megascans_prepare.py`;
  - `rig_samurai.py`.
- **Decision:** use background Blender Python (the fallback the brief allows). No second integration is installed.
- **Sources:** `.blend` sources are saved beside the exports in `assets/blender_sources/vareth/`.

## 4. Renderer note

The brief asks for Compatibility-renderer support. The project runs on **Forward+**, and the user already decided this. Nothing here changes the renderer.

## 5. Asset requests (optional; nothing is blocked on these)

Save each download unrenamed into `hollowknight_stage1_wip\megascans_inbox\`.

| # | Search on fab.com (seller: Quixel Megascans) | File to take | Use | Destination after processing |
|---|---|---|---|---|
| 1 | "Wooden Planks" or "Old Wood Planks" (surface) | `_2k` surface zip | real plank texture for Hearthward timber (currently procedural) | `assets/megascans/surfaces/` |
| 2 | "Thatch" or "Straw Roof" (surface) | `_2k` surface zip | herbalist hut and store roofs | `assets/megascans/surfaces/` |
| 3 | "Forest Mud" or "Wet Mud" (surface) | `_2k` surface zip | riverbanks and the stream margins (currently darkened moss) | `assets/megascans/surfaces/` |
| 4 | "Tree Roots" (3D, e.g. "Mossy Tree Roots") | `_gltf_mid.zip` | extra exposed-root variants by trunks | `assets/megascans/vareth/` |
| 5 | "Wooden Barrel" / "Wooden Crate" (3D) | `_gltf_mid.zip` | hero props beside the modelled ones | `assets/megascans/vareth/` |

Not needed: tree models. The v2 trees are generated in Blender with the Mobile Trees bark and branchlet textures you already downloaded.
