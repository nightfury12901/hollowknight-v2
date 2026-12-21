# Region pass — Sanctuary and Vareth (pass 2)

The standards and the original audit are in `docs/REGION_ART_STANDARDS.md`. The pass 1 report is `README_pass1.md`; its work is included in everything below.

## Screenshots

All before and after pairs use identical cameras.

- **`sa_before_after.jpg` (22 views) and `va_before_after.jpg` (19 views):**
  - 30 audit cameras, set in `tools/sanctuary/region_shots.ps1`;
  - 11 extra cameras added in this pass (`sx_*`, `vx_*`).
- **Before images** were shot on the original scripts. For the extra cameras, the original scripts were restored from the backup folder, shot, and the current scripts put back.
- **Folders:** raw images are in `before/` and `after/`.

## Per location

**G** means the geometry and silhouette changed. **M** means only materials or lighting changed. "Unfinished" means it still needs real work.

### Sanctuary

| Location | Kind | What actually changed |
|---|---|---|
| Ruined Courtyard | **G** | Great north portal rebuilt (`sr_portal`, 7k → 20k triangles): towers with statue niches and buttresses, five receding orders, a tympanum of the Seven, gable with a blade finial, crenellated tops with snow. Every perimeter wall replaced by curtain modules (buttresses, crenels, slits, breaches, fallen blocks) with snow drifts at their feet. Corner towers and road gates from pass 1. |
| Broken Approach | **G** | Viaduct piers and outwork tower (pass 1), the rebuilt `sr_arch` gate, breached ramparts on the slopes (pass 2). Pass 4: a ruined cottage and a wayshrine by the road. These read weakly from the road camera. |
| Northern Watchtower | **G** | Exterior rebuilt in pass 1. Pass 4: the garrison quarters lie ruined around it (two ruined cottages, with colliders). |
| Western Bastion | **G** | Curtain walls and crenels replaced by modules. Both gate arches are now Order arches. The arcade spans and pillars are rebuilt: clustered shafts, seven roll mouldings, carved capitals, and one snapped pillar with its drums fallen. |
| Eastern Hospice | **G** | New exterior: buttresses, a slate roof with snow on it, a bell-cote with its bell, and an arched porch. Interior and the Seven puzzle board unchanged. |
| Whispering Woods | **G** | Pass 2: a ruined hermit's chapel. Pass 4: an abandoned hamlet: two roofless snowbound cottages (one gable with its chimney standing, one corner ruin with a fallen roof slab), with colliders, and two Order wayshrines on the path. The scanned dressing is kept off them. **Still weak from the audit camera:** the fir cover hides most of it, and the trees themselves are unchanged. |
| Woodland Shrine | **G** | Watcher stones rebuilt (pass 1). |
| West Gate / Root-Cut Gorge | **G** | Gate towers and the Ancient Way portal (pass 1). The gorge terrain is unchanged. |
| Ancient Way | **G** | Tunnel and gate arches are the rebuilt `sr_arch`. Pass 4: the tunnel walls get Order pilasters and pointed ribs. **Not visible in the audit camera**, which stands on the snow path outside the gate. |
| Sunken Archive | **G** | Pilasters and pointed ribs in every room. Pass 3: the Bell Chamber gains timber ringing galleries on stone corbels along both side walls, a rose window over the south door and an iron candle crown; the Stacks gain candle crowns, reading lecterns and an inlaid floor rose. Pass 4: every bookcase row gets a carved cornice with the Order's blade medallions and end pilasters with bronze finials. **Still unchanged:** the floors (apart from the rose) and the other archive rooms beyond pilasters and ribs. |
| Guardian's Sanctum | **G** | v4 (previous task). |

### Vareth

| Location | Kind | What actually changed |
|---|---|---|
| Hearthward | **G** | Pass 2 rebuilt every building at the same footprint. Pass 4 changes the layout: three outlying thatched cottages with fenced kitchen gardens and woodpiles beyond the palisade (north and south roads), and a roofed well with a windlass by the hearth. The beacon tower is rebuilt: coursed stone, set-offs, a timber gallery ring, a crenellated top with a hoist arm. The watchtower is a braced timber tower with a railed deck and a shingle roof. Rope bridges run from the tower gallery to the watchtower and on to the gatehouse. **Still missing:** ground-level walkways, and any building inside the palisade beyond the original five. |
| Forest (Approach, Canopy, River, Hearthward edges) | **G** | Six new tree species with distinct silhouettes (spreading oak, leaning beech, broken snag, coppice, columnar ash, buttress giant). Denser canopy (spacing 13 → 10.5 m). 45% more authored features, two new kinds: root arches over boulders with ferns, and fallen giants beside their broken stumps. |
| Overgrown Aqueduct | **G** | Pass 2 footings; pass 3 cutwaters, spouts, keystones, vines, roots, the carved junction tower with its copper pavilion, and the fallen bay's wreckage. Pass 4: water seeps over the broken lip as a fall, and the tower outlet pours into the west conduit once the puzzle is solved. **Still unchanged:** the bay arches. |
| River of Returning | **G** | The culvert's flat 16 m walls and gate block are now Vareth retaining walls: blind round arcade, carved buttress, roots over the top. |
| River Road | **G** | The two flat 26 m gate walls replaced by the same retaining walls. |
| Rootbound Sanctum | **G** | Every hall's dungeon kit rebuilt: pilasters split by roots, round ribs with roots, niches with a kneeling warden relief, the Growth frieze, spiral columns, root curtains. A retaining wall over the water-lock door. |
| Monarch arena | **G** | Pass 1 ruins, warden statue and node cradle. Pass 4: five great roots rise behind the Growth Node and arch over it, with hanging tendrils and glowing pods. Visual only, high overhead. The Monarch fight is untouched. |
| Forgotten Grove | **G** | The cut stumps no longer glow white. Pass 4: the clearing is ringed by its ancient boundary, seven warden colonnade bays (spiral-carved columns, round arches, the Growth keystone). Some stand and some are fallen, roots run through all of them, the columns have colliders, and the two old path sides are left open. |
| Hollow Roots | **G** | Pass 4: every room (landing, vault, Wren's rooms, lift) gets root-split pilasters along the walls and round ribs across the ceiling, through the same room hook as the Archive. Visual only. The Spore Moths fight is unchanged. |
| Root-Cut Gorge (Vareth side) | **G (partial)** | Pass 4: the exit door's frame is the Order's carved gate arch (the boxes stay as colliders). Both abutments of the fallen bridge are carved piers with cutwaters, with the deck's broken end and arch springer. The gorge walls are unchanged, and the audit camera barely shows the change. |

## New assets in this pass

Blender sources are under `assets/blender_sources/region_*`.

**Sanctuary** (`build_region_sanctuary2.py`):

| Asset | Triangles |
|---|---|
| `sr_arch` | 8.5k |
| `sr_arch_span` | 6.6k |
| `sr_pillar_a` | 2.7k |
| `sr_pillar_c` | 1.4k |
| `sr_portal` | 20k |
| `sr_curtain` / `sr_curtain_broken` | 0.7k each |
| `sr_drift_a` / `sr_drift_b` | 1k each |
| `sr_pilaster` | 0.3k |
| `sr_rib` | 1.2k |
| `sr_hospice_dress` | 3.2k |
| `sr_hermitage` | 3.5k |

**Vareth** (`build_region_vareth2.py`):

| Asset | Triangles |
|---|---|
| `herbalist_hut` | 13k |
| `house_long` | 20k |
| `workshop` | 6.8k |
| `storehouse` | 7.2k |
| `palisade_segment` | 1.8k |
| `market_stall` | 0.6k |
| `hall_pilaster` | 2k |
| `rib_arch` | 4.6k |
| `wall_niche` | 5.3k |
| `frieze` | 2.1k |
| `column_capital` | 5.1k |
| `root_curtain` | 2.1k |
| `pier_footing` | 1.8k |
| `vr_wall` | 10.7k |

These keep the original names and live in `assets/environment/vareth/region/`, which `vareth_kit.arch()` searches first.

**Trees** (`build_vareth_forest.py`):

| Asset | Triangles |
|---|---|
| `oak_wide` | 6.0k |
| `beech_lean` | 4.5k |
| `snag_broken` | 2.2k |
| `coppice` | 5.0k |
| `column_ash` | 5.7k |
| `buttress_giant` | 7.1k |

**New script:** `scripts/world/sanctuary/region_dress.gd`.

## Modified files (this pass)

Backups are in `../_backup_before_sanctuary_20261218/region_pass_20261221/`.

| File | Change |
|---|---|
| `monuments.gd` | `REGION_FILES` overrides |
| `kit.gd` | `room_hook` |
| `courtyard.gd`, `west.gd`, `approach.gd`, `east.gd`, `archive.gd` | Placements |
| `vareth_kit.gd` | Tree families, features, `wall_run`, scar colour |
| `river.gd`, `river_road.gd`, `vareth/locations/sanctum.gd` | Retaining walls |
| `vareth/locations/approach.gd`, `canopy.gd`, `hearthward.gd` | Forest spacing |
| `build_sanctum_v2.py` | Optional bevel |
| `build_vareth_forest.py` | New species |

## Performance

| Region | Now | Comparison |
|---|---|---|
| Sanctuary, average of 5 spots | 10.63 ms | 10.19 ms with `--no-region-kit` |
| Bastion | 10.87 ms | 10.10 ms |
| Woods | 9.12 ms | 8.55 ms |
| Vareth, average of 11 spots | 6.90 ms | 6.71 ms after pass 1 |

The Vareth kit flag does not remove the overridden pieces, the trees or the features.

## Regression tests (pass 2)

| Test | Result |
|---|---|
| Parse checks | 0 bad (Sanctuary; Vareth 48 files) |
| Sanctuary playtest | 106/106 |
| Vareth m1 | 25/25 |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m9 | 79/79 |
| Vareth save | 5/5 |
| Monarch bot (offer, seed 3) | Yield at 89 s, 22/24 telegraphs avoided, 0 deaths |
| Vareth m6 | 44/45 |

The m6 failure is "stagger takes double damage". It is the same failure as in pass 1: it fails with the kit off too, and it comes from the earlier Monarch difficulty scaling.

Not run in this pass: m7 (windowed ambience checks).

## Pass 3 — aqueduct and archive

- **Sheet:** `pass3_aqueduct_archive.jpg` (raw images in `pass3_before/` and `after/`).
  - "Before" is the state after pass 2.
  - For the four new cameras (`sx_bells_south`, `sx_stacks_aisle`, `vx_aq_tower`, `vx_aq_piers`), "before" was shot with the eleven new GLBs moved out of the project, which makes every pass 3 placement fall away.
  - `vx_aq_tower` is badly framed and does not show the tower.
- **New assets** (`tools/blender/build_region_pass3.py`):

  | Asset | Triangles |
  |---|---|
  | `vr_aq_cutwater` | 0.3k |
  | `vr_aq_dress_a` / `b` / `c` | 4.1–4.5k each |
  | `vr_junction_tower` | 12k |
  | `vr_aq_wreck` | 2.8k |
  | `sr_rose` | 2.5k |
  | `sr_gallery` | 1.4k |
  | `sr_chandelier` | 1.4k |
  | `sr_lectern` | 0.1k |
  | `sr_floor_rose` | 1.1k |

- **Code changes:**
  - `vareth/locations/aqueduct.gd`: dressing in `_bays()`, tower body in `_tower()` (box hidden, collider kept), new `_wreck()`.
  - `archive.gd`: new `_region_interiors()`.
  - Everything is visual only (no colliders), and gated by the files existing plus `--no-region-kit`.
- **Tests:**

  | Test | Result |
  |---|---|
  | Parse checks | 0 bad |
  | Sanctuary playtest | 106/106 |
  | Vareth m4 | 14/14 |
  | Vareth m5 | 11/11 |
  | Vareth m9 | 79/79 |
  | Vareth save | 5/5 |

  Not re-run in pass 3: m1, m6, m7 and the Monarch bot (none of their locations changed).
- **Performance:**

  | Spot | Pass 3 | Before pass 3 |
  |---|---|---|
  | Bell Chamber | 8.04 ms | 8.17 ms |
  | Sanctuary average | 10.45 ms | 10.63 ms |
  | Aqueduct | 7.85 ms | 7.75 ms |
  | Vareth average | 6.87 ms | 6.90 ms |

## Pass 4 — all remaining weak locations

- **Sheets:**
  - `pass4_locations.jpg`: original vs now, for the cameras on the locations pass 4 changed.
  - `sa_before_after.jpg` and `va_before_after.jpg`: rebuilt from the full re-shoot.
- **New assets** (`tools/blender/build_region_pass4.py`):

  | Asset | Triangles | Notes |
  |---|---|---|
  | `canopy_monolith` | 3.8k | Override of Hearthward's beacon tower (was 1.0k) |
  | `watch_platform` | 1.1k | Override; now a braced timber watchtower |
  | `vr_rope_bridge` | 1.0k | |
  | `vr_cottage` | 16.8k | |
  | `vr_well` | 0.3k | |
  | `vr_abut_pier` | 0.8k | |
  | `vr_abut_deck` | 1.4k | |
  | `vr_root_crown` | 6.0k | |
  | `vr_grove_arc_a` / `b` | 3.5k / 3.2k | |
  | `sr_ruin_house_a` / `b` | 2.5k / 1.4k | |
  | `sr_wayshrine` | 0.8k | |
  | `sr_case_crown` | 0.3k | |
  | `sr_case_end` | 0.1k | |

  The aqueduct falls use the existing `vareth_kit.waterfall()`, not a mesh.
- **Code changes:**

  | File | Change |
  |---|---|
  | `vareth_kit.gd` | `dress_room()`, `span_piece()` |
  | `hearthward.gd` | `_region_layout()` |
  | `aqueduct.gd` | Falls |
  | `gorge.gd` | Gate arch, abutments |
  | `grove.gd` | `_region_colonnade()` |
  | `vareth/locations/sanctum.gd` | Root crown |
  | `hollow_roots.gd` | Room hook |
  | `kit.gd` | `bookcase_hook` |
  | `region_dress.gd` | `dress_case()`, `ruin_house()`, `wayshrine()` |
  | `archive.gd` | Bookcase hook |
  | `west.gd` | Woods hamlet, Ancient Way vault |
  | `approach.gd` | Watchtower ruins, road ruin, wayshrine |
  | `sanctuary_region.gd` | Six dressing clear zones around the ruins |

  Backups of every file touched are in `../_backup_before_sanctuary_20261218/region_pass_20261221/pass4/`.
- **Colliders:**
  - **Mesh colliders that changed shape:** the overridden monolith and watch platform get mesh colliders from their new mesh, as their call sites ask.
  - **New colliders:** the ruined cottages, wayshrines and grove columns.
  - Everything else is visual only.

### Still unfinished, honestly

- **Woods, Approach and Ancient Way:** the new geometry is real but the audit cameras barely show it (trees, distance, or a camera outside the tunnel).
- **Hearthward:** no ground-level walkways, and no new buildings inside the palisade.
- **Aqueduct:** the bay arches are unchanged.
- **Root-Cut Gorge:** the gorge walls and terrain transitions are unchanged.
- **Snowy exteriors:** the terrain itself is unchanged in both regions. No new terrain transitions were authored; all the changes are architecture and set-pieces.
- **Sanctuary forest:** the trees are the existing scanned firs, unchanged.

### Pass 4 tests and performance

| Test | Result |
|---|---|
| Parse checks | 0 bad (both regions) |
| Sanctuary playtest | 106/106 |
| Vareth m1 | 25/25 |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m9 | 79/79 |
| Vareth save | 5/5 |
| Monarch bot (offer, seed 3) | Yield at 100 s, 23/23 telegraphs avoided, 0 deaths |
| Vareth m6 | 43/45 |

The two m6 failures:
- "stagger takes double damage" is the known failure from the earlier Monarch difficulty change.
- "Monarch overextends after the sweep chase" was flaky in earlier passes; it passed in pass 2.

Both fail the same way with `--no-region-kit`, which removes the arena pieces. They don't come from the art work.

| Region | Pass 4 | Before pass 4 |
|---|---|---|
| Sanctuary average | 10.42 ms | 10.45 ms |
| Vareth average | 7.00 ms | 6.87 ms |
| Hearthward | 7.83 ms | 7.54 ms |
| Hollow Roots | 6.04 ms | 5.79 ms |
| Grove | 5.98 ms | 5.73 ms |
