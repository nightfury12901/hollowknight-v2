# Region pass — Sanctuary and Vareth

The standards and the audit are in `docs/REGION_ART_STANDARDS.md`.

## Before and after

- 30 fixed cameras (`tools/sanctuary/region_shots.ps1`), identical before and after. Images are in `before/` and `after/`.
  - `sa_before_after.jpg`: the Sanctuary, 16 locations.
  - `va_before_after.jpg`: Vareth, 14 locations.
  - `new_landmarks.jpg`: extra after-only views of the Hearthward gatehouse, the basin ruins, the growth node and the watcher stones.
- The "before" images were shot on the original scripts. Four cameras were corrected after the first audit (Hospice, Frozen Aqueduct, Gorge, Ancient Way); their before images were reshot with the original scripts restored.
- `--no-region-kit` hides the new architecture for A/B checks. It does not revert the palette or the mood changes.

## New assets

All of these have Blender sources under `assets/blender_sources/region_*`.

| Asset | Triangles | Where |
|---|---|---|
| `sr_tower_5x8b` / `sr_tower_5x8c` | 3.9k / 6.9k | Courtyard corner towers (ruined / crenellated) |
| `sr_tower_5x10f` | 5.8k | Western Bastion watch tower |
| `sr_tower_4x14c` | 7.4k | West Gate towers |
| `sr_tower_6x12b` | 5.2k | Broken Approach outwork tower |
| `sr_via_pier` | 5.4k | Broken Approach viaduct piers |
| `sr_road_gate` (+ `_broken`, built but not yet placed) | 9.1k | Courtyard road gates (west, south, east) |
| `sr_watch_dress` | 7.5k | Northern Watchtower exterior |
| `sr_way_portal` | 9.8k | Ancient Way door in the Root-Cut Gorge |
| `sr_watcher` | 2.8k | Woodland Shrine watcher stones (puzzle unchanged) |
| `vr_hearth_gate` | 6.0k | Hearthward east gatehouse |
| `vr_warden_arch` | 12.8k | Heartwood Basin rim (×2) |
| `vr_warden_colonnade` | 10.7k | Heartwood Basin rim (×2) |
| `vr_warden_statue` | 9.2k | The ancient warden, facing the node |
| `vr_growth_cradle` | 24.4k | Ribs and roots round the Monarch's growth node |

Builders: `tools/blender/build_region_sanctuary.py` and `tools/blender/build_region_vareth.py`.

## Modified files

Backups are in `../_backup_before_sanctuary_20261218/region_pass_20261221/`.

- `scan_reskin.gd`, `kit.gd`, `monuments.gd`: neutral stone palette and the `sr_` materials. `monuments.gd` also adds the `SR()` switch.
- `courtyard.gd`, `approach.gd`, `west.gd`: kit placements. The old boxes are hidden but kept as colliders.
- `vareth_kit.gd`: lookup for the region pieces, the slate and wet-stone tints, and slate cliff rock.
- `vareth_region.gd`, `sanctuary_game.gd`: Vareth mood (fog, ambient, sky horizon, fill light).
- `hearthward.gd`: the gatehouse. `vareth/locations/sanctum.gd`: `_arena_ruins()`, which is visual only.

## Performance

| Region | Kit on | Kit off (`--no-region-kit`) |
|---|---|---|
| Sanctuary, average of 5 spots | 10.14 ms | 10.12 ms |
| Vareth, average of 11 spots | 6.71 ms | 6.62 ms |
| Vareth, Monarch basin | 6.19 ms | 5.80 ms |

## Regression tests

| Test | Result |
|---|---|
| Parse checks | 0 bad (Sanctuary and Vareth, 47 files) |
| Sanctuary playtest | 106/106 |
| Vareth m1 | 25/25 |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m9 | 79/79 |
| Vareth save | 5/5 |
| Vareth m7 | All checks printed PASS; no summary line, as before in headless runs |
| Monarch bot (offer, seed 3) | Yield at 79 s, 15/15 telegraphs avoided, 0 deaths |
| Vareth m6 | 44/45 |

The m6 failure is "stagger takes double damage". It fails identically with the kit off, and its value varies between runs (24, then 36; the test expects at least 39). It comes from the earlier Monarch difficulty scaling, not from this pass. A second check ("overextends after the sweep") failed once and then passed, so it is flaky.

## Still needing work

- **Eastern Hospice and Frozen Aqueduct:** room walls and the Seven puzzle board are still plain.
- **Sunken Archive:** interiors were left alone. The audit camera for the entrance hall faces a wall.
- **Whispering Woods, Canopy, River and Grove:** only atmosphere and material changes. There are no new tree silhouettes or forest-floor compositions.
- **Overgrown Aqueduct:** palette only. No new water-control mechanism or waterfall work.
- **Rootbound Sanctum interiors:** material and light only. No custom root-and-stone hero pieces in the halls.
- **Distant citadel and courtyard great portal:** kit-2/kit-3 pieces. The bands are softened but still strong.
- **Monarch basin cliffs:** they now read as dark layered slate. They could use a lighter, warmer tint.
- **Broken road gate:** `sr_road_gate_broken` is built but not yet placed.
