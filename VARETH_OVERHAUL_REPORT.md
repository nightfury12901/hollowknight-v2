# Vareth visual overhaul: report (2026-12-20)

Companion to `VARETH_VISUAL_AUDIT.md`, which holds the audit, the asset inventory, the Blender pipeline check and the optional asset requests. Nothing is committed.

Screenshots in `hollowknight_stage1_wip/shots/vareth/`:
- `forest_v2/sheet_before.jpg` against `forest_v2/sheet.jpg`;
- `forest_v2b/`, `forest_v2c/`;
- `overhaul_a/`, `overhaul_b/`.

## 1. Megascans already downloaded, now reused

| Use | Assets |
|---|---|
| Authored forest arrangements: logs on boulders, half-buried logs with ferns, log piles, broken snags with stumps, moss-swallowed trunks with root patches, fallen trunks bridging the Verdant stream | `large_fallen_tree`, `fallen_pine_tree`, `dead_tree`, `nordic_forest_tree_trunk_spruce_large`, `pine_tree_stump`, `beech_tree_trunk`, `mossy_rock_formation`, `nordic_forest_ground_patch_root`, `lady_fern` |
| Bark (constant-texel UVs) and canopy cards on all v2 trees | Mobile Trees Model textures (bark albedo and normal, leafy-branchlet atlas); converted copies are in `assets/environment/vareth/trees/textures/` |
| Bronze and verdigris on every copper part | `oxidized_copper_sheet`, retoned from neon teal to aged bronze |

Already in use before this pass: the mossy forest floor, rocky forest floor, nordic moss and flagstone surfaces on the terrain, the stone walls and slate on the masonry, and the ground-cover scans.

## 2. Downloaded assets integrated, or rejected

- **Mobile Trees Model:** textures only. Its FBX is ASCII, which Blender cannot import, and the trees are generated instead.
- **RHAUM // The Hellforged Colossus** (CC-BY-4.0): evaluated and **not used**. It is a fiery demon that contradicts the root-and-stone Boss Bible.
- **christmass_trees_pack:** stays a Sanctuary fir pack; it does not suit Vareth's broadleaf forest.

## 3. Blender models created

All are built by background Blender Python; Blender MCP is not connected. Each has a `.blend` source in `assets/blender_sources/vareth/`.

| Kit | Pieces |
|---|---|
| Trees, `build_vareth_forest.py` (15) | giant_a/b/c, elder_beech, tall_a/b, twisted_a/b, mid_a/b, young, partdead_a, dead_blackened, corrupt_a/b |
| Roots, same builder (6) | root_arch, root_bridge, root_wall (now a curtain of roots, not an "X"), root_climb, root_tangle, root_sigil |
| Settlement, `build_vareth_settlement.py` (17) | house_two_storey, workshop, herbalist_hut, storehouse, communal_fire, shrine, barrel, crate, crate_stack, firewood_stack, basket_set, drying_rack, bench_table, water_trough, sack_pile, hand_cart, weapon_rack |
| Aqueduct, `build_vareth_aqueduct.py` (3) | aqueduct_bay v2, aqueduct_broken v2, pier_footing |
| Dungeon, `build_vareth_dungeon.py` (8) | seal_plinth v2, seal_disc v2, hall_pilaster, frieze, rib_arch, brazier, root_curtain, wall_niche |
| Boss, `build_vareth_monarch.py` | monarch.glb, new body on the same rig and clips. The v1 file is backed up as `_backup.../overhaul_20261219/monarch_v1.glb` |

## 4. Models and scenes modified

- **Trees:** `vareth_kit.gd` maps the v1 tree names to the v2 families. Each tree is picked at random from its family, and corrupted variants appear near the corruption centres.
- **Forest layout:** clusters, clearings and understory thickets come from noise. Logs get box colliders.
- **Ground corruption** (`vareth_ground.gdshader`): the uniform purple veins are replaced by a ragged spreading front, surviving moss islands, and sparse cracks. The cracks glow violet, with a few amber hot cores and a slow pulse, and only deep inside the corruption; none on rock faces.
- **Bark shader:** gains a UV mode for the scanned bark. Corruption glows only in sparse patches.
- **Leaf shader:** gains a primary-UV mode and a near-camera dither fade.
- **Hearthward** (`hearthward.gd`): each house spot keeps its NPCs, interactions and quests and gets a fitting building:
  - Aune's spot gets the herbalist hut;
  - Hollis's gets the workshop;
  - Dov's gets the two-storey house;
  - the seed store gets the storehouse.
  It also gains a communal hearth with flickering light and smoke, the shrine, and 18 prop placements (no colliders).
- **Aqueduct** (`aqueduct.gd`): coursed pier footings replace the raw boxes. The colliders stay simple boxes.
- **Sanctum** (`sanctum.gd`): `_dress()` lines S1, S3, S5 and S7 with pilasters clear of the doorways, friezes, vault ribs, warden niches and braziers. Each room's brazier light has its own colour: teal in S1, green-gold in S3, amber in S5, gold in S7. Root curtains hang in S1 and S3. Forest trees are cleared above the shallow halls.
- **Particles:** smoke and waterfall foam use a soft round sprite instead of hard squares.

## 5. Models still needed (optional; see the audit, section 5)

- Plank, thatch and mud surfaces, which would replace the procedural timber, thatch and wet ground.
- Better NPC and enemy bodies. The current ones are primitive.
- A sculpted Monarch: real stone and bark textures and organic forms. The v2 body is still built from primitives.

## 6. Issues fixed

- Smooth plastic trunks and giant ivy-leaf canopies.
- A seven-model forest planted on a grid.
- Crossed "X" root walls.
- The uniform purple corruption carpet.
- Neon copper.
- Identical boxy houses and an empty village.
- Box pier footings.
- Cylinder seals.
- Featureless dungeon rooms.
- The blob Monarch: its body is replaced.
- The camera inside foliage.
- Square smoke and foam.
- Tree buttress roots inside the Sanctum halls.

## 7. Issues remaining

- **Sanctum palette:** the walls and the water-lock door still read too uniformly teal-green.
- **Monarch:** still primitive at close range; the arena's telegraph effects are unchanged.
- **Characters:** NPCs and enemies were not upgraded.
- **Camera against trunks:** it relies on the trunk colliders. There is no extra handling for the buttress flares.
- **Timber:** Hearthward wood is still procedural, pending a plank scan.
- **Sanctum rooms:** the box shells remain, with dressing on top. There are no new balconies or stairs.
- **Renderer:** the brief asks for the Compatibility renderer, but the project stays on Forward+, as decided earlier.

## 8. Scenes and scripts changed

**Scripts and shaders:**
- `scripts/world/vareth/vareth_kit.gd`
- `scripts/world/vareth/locations/{hearthward, aqueduct, sanctum}.gd`
- `assets/shaders/{vareth_bark, vareth_leaf, vareth_ground}.gdshader`

**New:**
- `tools/blender/build_vareth_{forest, settlement, aqueduct, dungeon, monarch}.py`
- `assets/environment/vareth/**`
- `assets/blender_sources/vareth/**`
- `assets/characters/vareth/monarch.glb`, rebuilt

**Backups:** in `_backup_before_sanctuary_20261218/overhaul_20261219/`, with the suffixes `*_pre_forest_v2`, `*_pre_fissures`, `*_pre_settlement_v2`, `*_pre_v2`, `*_pre_dress_v2`, and `monarch_v1.glb`.

## 9. Performance

Measured with `tools/sanctuary/perf.tscn -- --vareth` after the forest pass:
- **Average:** 10.01 ms per frame, against 10.10 ms before.
- **Heaviest areas:** gorge 13.5 ms, river 12.9 ms, canopy 11.7 ms.
- **Build time:** VARETH_BUILD 6.3 s, against 5.4 s before.

After every pass (settlement, aqueduct, dungeon, Monarch):
- **Average:** 10.17 ms per frame.
- **Per area:** gorge 13.5, approach 8.4, canopy 11.1, river 13.5, hearthward 10.3, hollow 6.6, aqueduct 11.2, grove 10.8, riverroad 8.9, sanctum 7.7, basin 10.1 ms.
- **Build time:** VARETH_BUILD 6.5 s.

## 10. Tests

Final results, after all changes:

| Test | Result |
|---|---|
| `parse_check` | 39 files, 0 bad |
| Vareth m1 | 25/25 headless. One windowed run failed "far door opened by taking the Way" while a screenshot render was running in parallel; the check uses fixed timed waits. |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m6 (Monarch) | 45/45 |
| Vareth m7 | 9/9, windowed |
| Vareth save | 5/5 |
| Sanctuary playtest | 106/106 |

Each section was run on its own, because a full run exceeds the 600 s runner limit, and m7 needs a window because its map screenshot waits for a frame draw.
