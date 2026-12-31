# The Drowned Kingdom: how it is built

Built by code inside the running game (`scenes/visual_prototype/hollow_crown_pixel_ascii.tscn`), world z 1500 to 2020. It opens
when Kael comes near and is put away when he goes. No separate player controller: `sanctuary_game.gd` asks the water first.

| File | Part |
|---|---|
| `scripts/world/drowned/water.gd` | bodies of water with a level, swimming, breath, currents, underwater veil, dulled hearing |
| `scripts/world/drowned/drowned_region.gd` | the tide (`set_tide`, `ring_tide`, `low()`), bells, light, doors, safe return, encounters |
| `gate, district, cathedral, gardens, aqueduct, palace, beach, scenery, foes .gd` | one file a place |
| `scripts/world/far/*.gd` | shared with Ashen Reach: terrain, stone kit, loading, map, chests that need a power |
| `scripts/combat/drowned_sovereign.gd` | the boss |
| `scripts/combat/powers.gd` | Undertow and Ember Edge |
| `scripts/character/kael_model.gd` (`_swim`) | the swimming pose |
| `scripts/story/chapter5.gd` | seven cutscenes, lines on the way, two sightings |
| `data/drowned/*.json` | 10 quests, 15 notes, 5 items, 6 conversations |
| `assets/shaders/tide, underwater, sea_wall, water_wave, undertow .gdshader` | water |
| `assets/environments/drowned/` | 30-odd stone and bronze pieces (`tools/blender/build_far_kits.py`), height and mask maps (`tools/far/build_terrain.py`) |

## Water, for whoever builds with it next
`water.put(id, rect, level, bed)` adds a body. `water.to(id, level, secs, done)` moves it. `water.surface(p)` says where it stands.
`water.pushes` holds currents. Levels are rebuilt from flags, not saved as numbers.

## What is saved
All flags: `tide.low`, `gate.open`, `lantern.seen`, `lantern.low`, `nave.1/2/3`, `nave.crank`, `garden.*`, `aq.*`, `aqueduct.wheel`,
`c5.bargain`, `palace.light`, `boss.sovereign.defeated`, `ione.told` or `ione.spared`, `ability.undertow`, `bell.*`, `kept.*`, `chapter5.done`.

## Undertow
`Q + X`. The last three seconds are drawn back out: enemies near him are dragged to where they stood, shots turn round, half of the
health he lost comes back. Costs Umbra, no corruption, 9 s to return. In the world it brings back what the sea took: a chest on the
beach, a dowry chest by the east quay. Anything can join: group `undertow_things`, meta `pull` (a Callable), optional `reach`.

## Tests
`res://tools/far/far_lab.tscn --headless -- --land=drowned --play=gate|mile|nave|garden|aq|slip|palace|sides|after|bell|drown|undertow|save`
