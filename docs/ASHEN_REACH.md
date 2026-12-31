# Ashen Reach: what was built

Region 4, the kingdom of Heat, Chapter 4. Reached by the vent road in the south-east of the Sanctuary once the Astral Warden is
beaten. It lives in the same running game: world z 700 to about 1170, opened when Kael gets near it and put away when he leaves.
Names follow the region brief; the town in Emberfall Valley is still called Hearth, and the Hearth of the Fallen is its memorial.

## 1. Scenes
No new `.tscn` for the region: it is built by code like the other three, inside `scenes/visual_prototype/hollow_crown_pixel_ascii.tscn`. Added for testing only:
`tools/far/far_lab.tscn` (tests) and `tools/far/visit.tscn` (play it by hand).

## 2. Scripts
| File | What it does |
|---|---|
| `scripts/world/far/far_region.gd`, `far_terrain.gd`, `far_art.gd`, `far_mats.gd`, `flame.gd`, `kept.gd`, `far_chart.gd` | shared by both new regions: terrain, loading, light, stone kit, fire, chests that need a power, map |
| `scripts/world/ashen/ashen_region.gd` | the region: weather, doors, encounters, ash and later snow |
| `scenery, approach, emberfall, hearth_fire, anvil, fallen, villages, depths, citadel, foes .gd` (same folder) | one file a place |
| `scripts/combat/ashen_tyrant.gd` | Hadric Sorn |
| `scripts/combat/powers.gd` | Ember Edge and Undertow |
| `scripts/story/chapter4.gd` | the cutscenes |
| `data/ashen/*.json` | quests, notes, items, conversations |

Changed: `sanctuary_game.gd`, `combat_director.gd`, `kael_combat.gd`, `foe.gd`, `enemy_data.gd`, `feel.gd`, `duel.gd`, `boss_camera.gd`,
`story.gd`, `actor.gd`, `bend.gd`, the map, journal and route screens, `content_db.gd`, and the Sanctuary's east side for the door.

## 3. Assets
All made for this project: basalt and iron architecture kit (`assets/environments/ashen/as_*.glb`, source in
`tools/blender/build_far_kits.py`), terrain height and mask maps (`tools/far/build_terrain.py`), shaders (`far_ground`, `lava`, `plume`,
`hot_floor`, `hot_armour`, `cut_names`, `far_stone`), and the cast (Sorn, Sorn without his armour, Dov, Perrin, Bexa, the elder, the bellows-men,
ash soldiers, slag hound, two of the Smiling). 
Added in the art pass from the owner's downloads (CC0 and CC BY, every maker in `assets/environments/found/CREDITS.md`): burned ground,
volcanic tiles and herringbone, cliffs, the cart, bellows, grindstone, tools, hammer and lava rock. Nothing was bought.

## 4. The way through
Vent road, Cinder Approach, Emberfall Valley and Hearth, the Black Anvil and its three forges, the villages (Cairn, High Step, Low
Harrow), the bridgehead lift, Furnace Depths, the lift under the citadel, the Hall of Names. Side ways: the Hearth of the Fallen, three
watch-fires, three name-slates, two chests under slag that only Ember Edge opens.

## 5. The three forges
1. **The Weight**: ore loaded on a scale lifts its own platform, and the platform is the only way up.
2. **The Flow**: one stream of fire, three turning stones, and a door that stays open only while it is hot.
3. **The Tempering**: three bellows that die down by themselves, a hammer that does not care who is under it, and company.
Each one changes the works for good and is kept in the save. Then Varynth is made whole.

## 6. The burning settlement
Sleep at the inn after meeting its people. The town burns with Kael in it: there is a clock, four people can be got out, some of
them only by one road. Who lived changes what is said later and which faces are in High Step.

## 7. Hadric Sorn, the Ashen Tyrant
- **The Furnace**: his plate is hot and the sword skids off; lead him through a quench trough.
- **The Collapse**: the floor goes ring by ring; he leaves the fight to shield his wall of names.
- From 1.6 to 5.6 m he can seize Kael (red mark: dodge it, or strike to break loose). When his guard breaks, Kael climbs him.
- **The Last Stand**: no armour, one island, and he runs out of breath.
Then a choice, spare or finish. He is a man who burned three towns to save forty and counted them all.

## 8. Ember Edge
`Q + R`, after the furnace behind the throne. Ten seconds of fire (fifteen once Bexa improves it): wounds go on burning, plate breaks
sooner, heavy blows spread. Outside a fight it opens what slag has closed. Costs Umbra, no corruption.

## 9. Speed
1280x720, High, Forward+, on the owner's laptop, after the art pass (`tools/sanctuary/perf.tscn -- --ashen`): gate 13.8 ms, town 12.9,
town square 13.0, anvil 12.8, Hearth of the Fallen 10.7, citadel 11.1. Average 12.4 ms (12.0 before the art pass), 73 to 93 frames a second.
Compatibility was run through the whole tour: nothing missing, a little brighter, lava glow harder.

## 10. Known rough spots
- Sorn walks in at the fire; the script had him on a horse and we have none.
- No new sounds or music.
- The table laid in the street at Low Harrow is plain boards on posts.

## 11. To see it
```powershell
& "C:\Users\CHINMAY MISHRA\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "C:\Users\CHINMAY MISHRA\Downloads\hollowknight_stage1_wip\hollowknight" res://tools/combat/practice.tscn -- --boss=tyrant
```
starts his fight. To walk the region from its first step (saves in a slot of its own, your game is not touched):
```powershell
& "C:\Users\CHINMAY MISHRA\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "C:\Users\CHINMAY MISHRA\Downloads\hollowknight_stage1_wip\hollowknight" res://tools/far/visit.tscn -- --land=ashen
```
Add `--on` to carry on where you left it. In the real game: beat the Astral Warden, then take the vent road.
Tests: `res://tools/far/far_lab.tscn`, `--headless`, `-- --land=ashen --play=road|names|ways|fire|weight|flow|temper|silent|depths|citadel|after|ember|save`.
