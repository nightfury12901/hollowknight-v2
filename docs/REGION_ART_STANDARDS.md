# Region Art Standards — Sanctuary and Vareth

The Guardian's Sanctum v4 sets the quality bar. This document gives the audit behind the
region-wide pass (Phase A) and the shared standards it applies (Phase B). Results, screenshots and
the remaining work are in `docs/region_pass/README.md`.

## Phase A — Audit (before the pass)

Shots come from 30 fixed cameras (`tools/sanctuary/region_shots.ps1`) and are saved in `docs/region_pass/before/`.

| Location | Tier | Condition before the pass | Main problems |
|---|---|---|---|
| Guardian's Sanctum | Hero | Benchmark (v4) | — |
| Ruined Courtyard | Hero | Mixed | Box corner towers; flat k.arch road gates; zebra-banded kit arches; blue stone |
| Broken Approach | Hero (arrival) | Mixed | Plain box viaduct piers and outwork tower; blue stone |
| Northern Watchtower | Secondary landmark | Primitive | A hollow box tower in blue-tinted stone |
| Western Bastion | Secondary | Mixed | Box corner tower; strong dark bands on the kit arcades |
| West Gate / Root-Cut Gorge | Traversal | Primitive | 14 m box gate towers; the Ancient Way door is a box and a small arch |
| Woodland Shrine | Secondary (puzzle) | Primitive | Watcher stones are plain obelisks |
| Whispering Woods | Traversal | Acceptable | Natural; the corrupted roots are gameplay and stay |
| Eastern Hospice / Frozen Aqueduct | Secondary | Mixed | Plain room walls; the puzzle board reads flat |
| Sunken Archive | Secondary (interior) | Acceptable | Interiors are already furnished; the camera audit needs work |
| Verdant Approach / Canopy | Traversal | Mixed | Flat olive-yellow haze over everything |
| Hearthward | Hero (settlement) | Mixed | Houses are v2; the east gate was two poles and a beam |
| Overgrown Aqueduct | Hero | Acceptable geometry | Green-black slate trim reads teal |
| Rootbound Sanctum | Hero (interior) | Primitive look | Near-black green walls; the dungeon kit is lost in the dark |
| Monarch arena (Heartwood Basin) | Hero (boss) | Weak | Cliffs show forest-floor pebbles at 20 m scale; nothing around the fight tells the warden's story; the node is bare |
| Grove, River, River Road | Traversal / background | Acceptable | Natural; benefit from the mood work |

## Phase B — Shared standards

### Hierarchy

- **Hero:** individually designed Blender pieces with sculpted detail and a story. Examples: the Sanctum, courtyard gates, the watchtower, the Monarch arena, the Hearthward gate.
- **Secondary:** a parametric kit piece with per-instance variation, such as ruined, crenellated or flat towers, or a broken twin of a gate.
- **Traversal:** natural composition and clear landmarks. No added decoration.
- **Background:** silhouette and atmosphere only.

### Sanctuary language (the Order of Seven Blades)

- Blade arches with crossguard imposts and voussoirs.
- Quoined ashlar, string courses and arrow slits.
- Sevenfold details: seven blade finials, one snapped.
- The Order's mark appears as a blade standing point-down in a slate panel; on ruins the blade is broken.
- Old repairs are iron straps.
- Snow sits on every true ledge. It is modelled drifts plus the `sr_` material's snow top.

### Vareth language (a forest people, not the Order)

- Round arches, never pointed.
- Spiral-and-leaf carving.
- The Growth's three-leaf mark in a ring, cast in verdigris copper.
- Counting in threes, not sevens.
- Living roots bind, split or lift every old structure.
- Hearthward is timber on stone footings, with braces, shingle roofs and carved bargeboards. A young tree grows through the gatehouse: the settlement adapts to the forest rather than clearing it.

### Materials

| Set | Names | Mapping in Godot |
|---|---|---|
| Sanctuary outdoor | `sr_lime`, `sr_lime_dark`, `sr_ashlar`, `sr_slate`, `sr_snow` | Scanned stone plus snow tops, with baked AO and edge-wear vertex colour (`scan_reskin.monument_material`) |
| Sanctum interior | `sv_*` (unchanged) | Scanned stone, moss only on true tops |
| Vareth | `v_civic`, `v_slate`, `v_copper`, `timber`, `timber_dark`, `shingle`, `v_bark`, `v_lamp` | Bound by `vareth_kit.bind()` |

Stone colour is neutral: the cold mood comes from light, sky and snow, not from blue stone. Tints:

| Kit material | Before | After |
|---|---|---|
| Sanctuary granite | #717c92 | #7e7a72 |
| Sanctuary granite_dark | #4e5874 | #57544e |
| Sanctuary paving | #646c80 | #6d6b66 |
| Sanctuary rubble | #62677a | #6b6964 |
| Kit-2 joints | #28304a | #5e5850 |
| Old bronze | teal #4f9e86 | aged #7a7454 |
| Vareth slate | #2e3a36 | #3a3832 |
| Vareth wet stone (Rootbound halls) | black slate #2a302c | coursed flagstone #57544a |

Vareth's terrain rock faces now use layered slate at a 7.5 m tile. Before, they used forest-floor pebbles at 4 m.

### Atmosphere

- **Sanctuary:** cold night and snow outdoors. Warm light only in sacred or inhabited places: the Sanctum shrine, braziers, the lit window of the outworks.
- **Vareth:** less olive haze, cooler fog and deeper shade (outdoor ambient energy cut by about 15%), so the warm canopy light carries the contrast. The sky horizon is shifted from olive to grey-green.

### Budgets

- No hero piece over 25k triangles. Kit pieces range from 2.8k to 10k.
- No new shadowed lights. The only additions are unshadowed warm keys.
- Colliders stay the location scripts' simple boxes. Kit pieces are visual only, so routes, puzzles and the boss arena are unchanged.
- `--no-region-kit` shows the pre-pass architecture, for A/B checks and profiling.

## Stylised overhaul (2026-12-24, Ruined Courtyard benchmark, awaiting approval)

Supersedes the snow and night-light rules above for the Last Sanctuary outdoors.

- Snow only in the high pass (north of about z -60) and on far summits; grass and moss below. The line lives in `scan_triplanar.gdshader` (`snow_line`) and `golden_look.gd` (`SNOW_EDGE`).
- Palette: warm ivory stone, gold, emerald ivy, red-leaved trees, crimson cloth; blue/teal light only on magic.
- Look and presets: `scripts/visual/golden_look.gd` (Low / Medium / High; pause menu, or `--quality=low`).
- Courtyard: `scripts/world/sanctuary/courtyard_art.gd`; kit built by `tools/blender/build_courtyard_overhaul.py`.
- Kael: `scripts/character/kael_look.gd`; parts built by `tools/blender/build_kael_v2.py`.
- Rollback: run with `-- --legacy-look`.

## Two-region finish pass (2026-12-24, awaiting review)

The painted look now covers both regions. `-- --legacy-look` still shows the old one.

- Vareth materials, undergrowth and scan swaps: `scripts/world/vareth/vareth_art.gd`. Moods: `V_MOODS_GOLD` in `vareth_region.gd`; keep fog neutral, the green belongs to the plants.
- Vareth landmarks (bridge, Grove arcade and falls, Hearthward tree-houses, Rootbound tower): `locations/landmarks.gd`. It builds last. Pieces: `tools/blender/build_vareth_overhaul.py`.
- Sanctuary beyond the courtyard (Archive Court, Pilgrims' Round, valley trees, meadow): `scripts/world/sanctuary/outer_art.gd`.
- Cliffs: `hc_cliff` (`strata` in `painted_stone.gdshader`), snow only north of z -58.
- Shader noise: use the `q`-based `hash` now in the shaders. The old `sin()` hash broke into visible square blocks.
- HUD: `scripts/ui/hud.gd`. The prototype readouts show only with `--dev-hud` or the `hollow_crown/debug/dev_hud` project setting.
- After moving anything solid, run `tools/sanctuary/walk_test.tscn`. Do not put a crossing on the gorge road: the rockfall there is deliberate.

## Vareth: a civilisation that grew with its forest (2026-12, awaiting review)

- `scripts/world/vareth/locations/civilisation.gd` builds last and only adds: colossal trees, Hearthward's homes and walkways, the Grove's great arches, terraces and falls, the aqueduct skin, tree gates, the civic arch, the dead giant over the Sanctum. Quests, puzzles and their colliders are untouched.
- Pieces: `tools/blender/build_vareth_civilisation.py` (sources in `assets/blender_sources/vareth_overhaul/`).
- The aqueduct's old bay meshes are hidden, not removed: their colliders are the walkable channel.
- Trunks, roots and planks use the forest's bark shader (`living.call` in `vareth_art.gd`); stone uses `vk_stone`.
- Keep sight lines: `v.clear()` along roads and in front of landmarks. One strong view per place, then dressing.
- Leave a grid margin past any cut face in a sculpted bay (black end faces otherwise).
- Walk routes `tree_up` and `steps` cover the new stairs.

## Two-region completion pass (2026-12-24, awaiting review)

- Interiors: every `kit.room()` in both regions is dressed by `scripts/world/interior_art.gd` (wall bays, door frames, vaults, floors, furniture). Pieces: `tools/blender/build_interior_kit.py`. Per-room options go in `kit.room_opts` just before the call. Vaults only in rooms 4.6 m or taller.
- Outdoor landmarks: `scripts/world/region_landmarks.gd` places the `rl_*` pieces (`tools/blender/build_region_landmarks.py`) and batches crags on ground too steep to walk (no colliders needed there).
- Vareth's additions build last, in `locations/completion.gd`.
- Stone boxes no longer bulge in the painted look (`kit.rough_mesh`): built walls stay true.
- Steep terrain draws bedded rock in `scan_triplanar.gdshader` (Sanctuary) and `vareth_ground.gdshader` (Vareth). Snow lies on ledges only.
- Whispering Woods: no trees or dead wood within 5 m of `WOOD_PATH` (`megascans_dressing.gd`).
- Rollback: `-- --no-landmarks`, `-- --no-interior-kit`, or `-- --legacy-look`.

## Environment overhaul (2026-12-24, awaiting review)

- New hand-sculpted landmarks: Sanctuary in `scripts/world/hero_set.gd` (`tools/blender/build_hero_set.py`), Vareth in `scripts/world/vareth/locations/hero.gd` (`tools/blender/build_hero_vareth.py`). `hero.gd` builds last. Rollback: `-- --no-hero-set`.
- Vareth structures follow one family: stone foot, timber above, flared shingle roof, lit windows, crimson hanging with the gold tree.
- Turn a building with `Land.facing()` toward where the player comes from, and check that no bank stands in front of it.
- After placing anything, run `tools/sanctuary/seat_audit.tscn` (add `-- --vareth` for Vareth): it lists landmarks that are buried or hang in the air. Pieces standing on built floors show as "FLOATS"; that is expected. `point_probe.tscn` names whatever mesh is at a point (run it windowed to include batched rocks and trees).
- Any `v.clear()` reshuffles the forest scatter. Trails that are not terrain roads are kept open by `_open_trails()` in `hero.gd`; rerun `walk_test` afterwards.
- Vareth light: exposure 0.98, saturation 0.93, blue haze, outdoors only (`_update_vareth_light` in `sanctuary_game.gd`). Lamps, banners and corruption carry the colour.
