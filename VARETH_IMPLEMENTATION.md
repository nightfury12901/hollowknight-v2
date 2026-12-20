# Vareth: implementation (as built)

Build of the Vareth region. Started and brought to this state on 2026-12-20. Canon sources: `docs/world/*`, `docs/references/02_vareth.md`.

Decisions the user confirmed on 2026-12-20:
- **Rootbound Monarch:** follows the Boss Bible:
  - a low quadruped root-and-stone mass with a seed-pod crown;
  - phase 2 climbs the heart-trunk;
  - the end offers the sap core back or severs the bindings.
  It also adds the brief's root traps, ground eruptions and arena changes.
- **Enemies:** canon roster. Root husks, spore moths, displaced poachers and the Briar Stag (elite).
- **Kael's sword:** replaced by Sketchfab "Sword" by vedoxox (CC-BY-4.0). The credit is in `CREDITS.md`.

Nothing in this build is committed. Backups of every pre-existing file changed are in `../_backup_before_sanctuary_20261218/overhaul_20261219/`.

## Physical connection
- The Sanctuary's Ancient Way tunnel (`sanctuary/locations/west.gd`) ends at the far door (x -150), which sinks open once Kael takes the Way.
- Vareth lives in the **same scene and world space**, west of x -131, so the transition is a walk, not a load. Returning is the same walk back east.
- The Sanctuary's west map wall has a gap at the tunnel.
- Lighting, sky, fog and SDFGI blend across the seam (`sanctuary_game.gd::_update_vareth_light`). Each region hides when Kael is deep in the other.

## Areas
| # | Area | Script | Where (x, z) | Landmark / content |
|---|---|---|---|---|
| 1 | Root-Cut Gorge: Lower Falls | `locations/gorge.gd` | -150..-200, -12 | falls, root arch, rockfall with ledge bypass, threshold marker; **hidden cave behind the falls** |
| 2 | Verdant Approach | `locations/approach.gd` | -200..-270, -5 | Rootbound Gate (P1), watch post, tree-platform path, Briar Stag clearing |
| 3 | Whispering Canopy | `locations/canopy.gd` | -219..-240, -66..-118 | deck route with false spans (P2), Elder Beech crown, Ama's ledge |
| 4 | River of Returning | `locations/river.gd` | -260..-310, 95..170 | regulator sluices (P3), waterwheel, rising causeway, culvert, Tobin's camp |
| 5 | Hollow Roots | `locations/hollow_roots.gd` | -247..-295, -40 (y -18) | sinkhole shaft, root vault, Wren's room, map vault, root lift |
| 6 | Overgrown Aqueduct | `locations/aqueduct.gd` | x -350, z 44..170 | 11 bays, tower, diverter / plug / crane (P5), oath relief, kick-down ladder |
| 7 | Hearthward | `locations/hearthward.gd` | -320, 10 | monolith, houses, palisade, market, 8 NPCs with routines, beacon |
| 8 | Forgotten Grove | `locations/grove.gd` | -415, -120 | stump ring shrine (side quest choice), hollow stump chamber |
| 9 | Rootbound Sanctum (8 sections) | `locations/sanctum.gd` | -420..-455, 30..-34 (y -4 to -24) | water-lock, root gallery, Three Living Seals (P4), moth descent, Forgotten Archives, collapsing root chasm, Heartwood shaft (P6) |
| 10 | Heartwood Basin | `locations/sanctum.gd` + `monarch_boss.gd` | -440, -40 (y -24) | Monarch arena: buttress roots, great trunk, root network to the growth node |
| 11 | The River Road | `locations/river_road.gd` | -446, 168 | sealed gate toward the Drowned Kingdom (W4), not opened in this build |
| - | Life layer | `locations/life.gd` | everywhere | area ambience, deer herds, bird flocks |

## Systems
- **Terrain:** `vareth_terrain.gd`.
  - Analytic height function, 2 m render grid, 1 m collision.
  - Vertex masks: road, wet, corruption.
  - Ground shader `vareth_ground.gdshader`, with heal zones for world-state changes.
- **Kit:** `vareth_kit.gd`.
  - Materials, trees, scatter, MultiMesh chunks, water, roots, arch pieces, caches, levers.
  - **Canopy shadow proxies:** leaf cards cast no shadow. A low-poly blob proxy per tree type casts it instead, which cut frame time from about 31 ms to about 10 ms.
- **Characters:** `tools/blender/build_vareth_characters.py` builds rigged GLBs in `assets/characters/vareth/`:
  - NPCs: Nera, Hollis, Aune, Sefa, Dov, Ketter, Wren, Ama, Tobin.
  - Enemies and creatures: root husk, poacher, Briar Stag, deer, Monarch.
  - Clips: Idle, Talk, Walk, Attack, Hurt, Death. The Stag adds Charge and Stuck; the Monarch adds Sweep, Erupt, Climb and Stagger.
  - They are registered in `character_model.gd`.
- **Enemies:** `vareth_foe.gd`.
  - Root husk: shared melee AI on the rigged model.
  - Poacher: ambush from the ferns.
  - Spore moths: a swarm with a glowing tell, then a spore burst (damage and a little corruption).
  - Briar Stag: circles, lowers its antlers (tell and ground line), then charges in a line. If it hits a trunk its antlers catch and it takes double damage.
- **Boss:** `monarch_boss.gd`.
  - P1 (100–60%): sweep (1.1 s tell), then an overextension that takes double damage; root eruptions under Kael; root rings.
  - P2 (60–25%): climbs the trunk. The hit target moves to the growth node, reached by the root network. Eruption waves and falling seed pods.
  - P3 (25–0%): falls and fights faster.
  - At 0 it **yields** rather than dying. The `monarch_choice` dialogue (offer the sap core back / sever the bindings) runs `monarch_resolve`, which gives the Growth Relic and changes the basin.
- **Encounters:** `VARETH_ENCOUNTERS` in `sanctuary_game.gd`, active only in Vareth:
  - `v_husk_gate`, `v_briar_stag`, `v_poacher_canopy`, `v_poacher_river`;
  - `v_moth_hollow`, `v_husk_sanctum`, `v_moth_sanctum`;
  - `monarch`.
- **Data:** `data/vareth/` (items, lore, quests with per-stage `map` markers, dialogue). It merges into ContentDB through `EXTRA_DIRS`.
- **Rewards:**
  - Bark-Woven Mantle: +20 max health.
  - Growth Relic: healing out of combat.
  - Waterworks map, gate gear, sanctum sigil, watch lens and chain, seed stores.
  - 12 caches, XP per puzzle and quest.
- **Map (M):** `scripts/ui/map_ui.gd`.
  - Shows discovered zones (fog of war by zone flag), roads, the river and stream, waystones, Kael, and a marker for each active quest.
  - The main quest is gold; side quests are pale green.
- **Audio:** `locations/life.gd` synthesizes five loops (forest, water, settlement, under, basin) and cross-fades them by area. The project has no audio assets.
- **Sword:** `sanctuary_game.gd::_dress_varynth` puts the vedoxox mesh in Kael's grip. The primitive blade stays as a fallback; run with `--primitive-sword` to use it.

## Traversal
- **Shortcuts:**
  1. Elder Beech scarred root, from the canopy crown to the floor.
  2. Aqueduct kick-down ladder, from the channel to the river terraces.
  3. Hollow Roots root lift, from the undercroft to the ground by Hearthward.
  4. Heartwood waystone, to rest before the boss.
- **Elevated optional paths:**
  1. Approach tree platforms (cache `v_approach_canopy`).
  2. Hearthward raised walkway (cache `v_hearth_platform`).
  3. Watch post on the Warden Ridge.
  4. The canopy deck route itself.
- **Hidden areas:**
  1. Behind the falls: scarred root to the pool shelf, then through the falls (cache `v_falls_cave`).
  2. Hollow Roots cracked wall alcove (cache `v_hollow_alcove`).
  3. Hollow stump chamber in the Grove (cache `v_grove_stump`).

## World-state changes
- **Gate:** the corruption on the gate recedes once it opens.
- **River:** the causeway rises.
- **Aqueduct:** water runs the conduit and lifts the Sanctum water-lock.
- **Hearthward:**
  - Folk shelter appears when the river folk are welcomed (debt choice "share").
  - Wren and Ama come home after their stories.
  - The beacon is lit.
- **Basin:**
  - Corruption recedes fully when the sap core is offered, 60% when the bindings are severed.
  - The exit roots rise once the choice is made.

## Flags
- `zone.vareth.*` (discoveries), `puzzle.v_*` (see `VARETH_PUZZLES.md`), `cache.<id>.opened`, `enc.v_*.defeated`, `npc.*`, `vareth.*` (world state).
- Boss flags: `boss.monarch.defeated`, `boss.monarch.choice` = offer | sever, `boss.monarch.offered` / `.severed`, `boss.monarch.choice_made`.

## Tests and measurements
- **`tools/vareth/vareth_test.tscn`:** the real game scene and real controller. Sections: m1 world, m4 puzzles, m5 quests, m6 combat and boss, m7 cave / wildlife / map, save.
- **`tools/vareth/parse_check.tscn`:** loads every Vareth, Sanctuary and autoload script.
- **`tools/vareth/perf_probe.tscn`:** frame-time probe that toggles one rendering feature at a time.
- **`tools/sanctuary/perf.tscn -- --vareth`:** frame time for each Vareth area.

## Not done / known limits
- The canopy false spans are not walked by the automated test; only the crown plate is used.
- Quests are tested by setting their stage flags, not by playing each conversation through.
- Ambience is synthesized and placeholder in quality. Real recorded ambience would be better.
- The River Road gate is sealed by design: it's the W4 route to the Drowned Kingdom.
