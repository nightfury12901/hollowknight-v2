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
