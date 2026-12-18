# The Last Sanctuary — Implementation Report

Godot 4.8, gl_compatibility. Everything renders through the existing 960×540 `SubViewport` and the `full_ascii.gdshader` post-process; the shader was not replaced. Kael's controller, combat, camera, ASCII renderer and the Corrupted Sentinel are all kept. The new region is built on top of them by subclassing (`sanctuary_game.gd` → `kael_rigged_game.gd` → `pixel_ascii_game.gd`).

Nothing has been committed or pushed. A backup taken before any change is at `../_backup_before_sanctuary_20261218/project_snapshot.tar`.

---

## 1. How to play and test

| What | How |
|---|---|
| Play | Run the project (main menu → **NEW GAME** / **CONTINUE**), or open `scenes/visual_prototype/hollow_crown_pixel_ascii.tscn` |
| Controls | WASD move · **Space jump** · **C Shadow Step** · **F interact** · J journal · H draught · F5 save · F9 reload. Attacks unchanged: LMB slash, Shift+LMB blink, RMB arcane, E storm, Q boomerang, R wave, X gravity, Z void, Esc pause |
| Automated playthrough | `res://tools/sanctuary/playtest.tscn` (prints `PT PASS/FAIL` lines and a summary) |
| Save → Continue test | `res://tools/sanctuary/continue_test.tscn` (run after the playtest) |
| Parse and data check | `res://tools/sanctuary/parse_check.tscn` |
| Character model check | `res://tools/sanctuary/model_check.tscn` |
| Screenshots | `res://tools/sanctuary/shots.tscn -- --out=DIR --shot=name:x,y\|g,z:yaw:pitch[:dist] [--raw]` |
| Gameplay recording | `--write-movie shots/sanctuary_demo.avi --fixed-fps 30 res://tools/sanctuary/demo.tscn` |
| Rebuild characters | `blender --background --factory-startup --python tools/blender/build_sanctuary_characters.py -- assets/characters/sanctuary`, then `godot --headless --import` |

Always run Godot with a hard timeout. If a tool scene's script fails to parse, the scene is left empty and never quits; that is what caused the earlier recording that never finished.

---

## 2. What was built

### Locations
Each location is its own script under `scripts/world/sanctuary/locations/`.

| Location | Contents |
|---|---|
| **Broken Approach** (`approach.gd`) | Waking shrine and waystone. Dreadspire ice seal: the Frostbound route, sealed. Broken viaduct with a jumpable fallen span, plus mantle fallbacks. Lantern road. **Northern Watchtower**: a ladder to the top platform, a brazier, a lookout and a Maren note |
| **Ruined Courtyard** (`courtyard.gd`) | Perimeter walls, corner towers and four gate arches. Monument with seven founder statues and a beacon. Existing Sentinel arena. Waystone. Lift down to the Sanctum, released by the trial |
| **Whispering Woods + Western Bastion** (`west.gd`) | **Woods**: root-blocked shrine, three watcher stones, the Seventh Blade altar and a shade encounter. **Bastion**: curtain walls, watch tower, keep, compass-rose hall, the **Seven Blades** statues, a vault holding Joric's insignia and the Oathsteel Fitting, and an armory. **West Gate**: needs the Sigil. Root-cut gorge, the Ancient Way portal and the **Vareth Waygate** |
| **Eastern Hospice + Frozen Aqueduct** (`east.gd`) | **Hospice**: Joric Fen, cots, hearth, graves, waystone, and a cellar behind a key. **Aqueduct**: ice dam, three three-position gates, flow visuals, waterwheel, ravine lift and a culvert shortcut into the Archive. **Markers**: the Aetherion lift (gated) and the Ashen door (gated) |
| **Sunken Archive** (`archive.gd`) | Entrance hall. Flooded gallery that drains via the aqueduct; there is no swimming, and it is blocked until drained. Stacks with a timed corruption seam. Counterweight hall. **Seven-Bell chamber**. Hidden records room. Oath-Broken arena (the climax fight). **Antechamber of Shadows** |
| **Guardian's Sanctum** (`sanctum.gd`) | Seven named pillars, Ilyra on a dais, a threshold mechanism, a floor seal (the Depths route, sealed), the Ancient Way west to the gorge, and a lift up to the courtyard |

Scale of the build: 6 locations, 20 named zones with title cards, 104 interactables, 77 lights, 124 static collision batches. Sanctuary environment dressing was cleared from 143 spots where new architecture now stands.

### Puzzles

| Puzzle | Rule | Fallback for readability |
|---|---|---|
| **Seven Blades** | Turn each founder statue so its blade points to its compass direction. Clues are in the reliefs lectern. The seventh statue needs the Seventh Blade from the woods | Blades glow gold when correct; compass letters are inlaid on the floor |
| **Frozen Aqueduct** | Break the ice dam, then set gates A, B and C to route water to the wheel. That drains the Archive gallery and opens the ravine lift | Water segments visibly fill or empty; the wheel turns |
| **Seven-Bell Vigil** | Ring the bells in the order the mural shows, read right to left from the founder's hand. A wrong bell resets with a clash | Each bell has a symbol label and a coloured flash; candles show progress; the order is recorded in the journal |
| **Counterweight** (extra) | Load the cage to exactly 6. Overweight drops everything | A gauge needle |
| **Shadow of the Oath** | Turn four statues so each blade shadow falls on the opposite ray of the star | Visualised shadow decals and glowing sockets, as the brief allowed |

### Systems

| System | Where | What it does |
|---|---|---|
| Interactions | `scripts/interactions/interactable.gd`, `world_door.gd` | Facing-aware focus, prompts, conditions and blocked text, one-shot and consumed flags, persistent doors |
| Dialogue | `scripts/dialogue/dialogue_ui.gd` + `data/sanctuary/dialogue.json` | Branching nodes with conditions, choices, flags, item give/take, XP, corruption and callbacks. Covers 9 speakers: Ilyra, Joric and the seven pillars |
| Quests | `scripts/quests/quest_system.gd` + `quests.json` | Data-driven stages advanced by flags. Main quest **The Unfinished Vigil**, plus four optional quests: Quartermaster's Ledger, The Seventh Place, Frozen Aqueduct and Sister Maren |
| Journal | `scripts/ui/journal_ui.gd` + `lore.json` | 27 lore records, quest log and inventory tabs |
| Inventory and rewards | `items.json`, `game_state.gd` | Ember draughts (healing), relics (Pine Charm, Quartermaster's Knot = more max HP), Varynth upgrade (Oathsteel Fitting = more damage), keys, Sigil, testimony, XP |
| Saves | `scripts/autoload/game_state.gd` | Versioned JSON with stable flag and item IDs. Atomic write with a `.bak`. Checkpoints at waystones, F5 / F9, and main-menu CONTINUE |
| Encounters | `sanctuary_game.gd` | Area-triggered fights that are authored, not respawning: Sentinel, two shades, the Oath-Broken, and Ilyra (non-lethal) |
| Hazards and audio | `sanctuary_game.gd`, `tone_synth.gd` | Corruption seam and wisps. Bells, chimes and rumbles are synthesised at runtime, so the game ships no audio files |

### NPCs
- **Guardian Ilyra.** She holds a trial and is not a boss. Talking to her offers two paths:
  - Sheathe your sword: answer the seven pillars honestly or evasively, which moves corruption.
  - Defy her: fight a non-lethal duel in which she yields at 30% health and Kael cannot die.

  Either way, her verdict ends with the question "What did you promise?" Answering it gives you her testimony and opens the Ancient Way, the Waygate and the courtyard lift.
- **Joric Fen** (Hospice quartermaster). He gives starter draughts and comments on the Sentinel. His optional quest is to recover his insignia from the Bastion vault; the reward is the cellar key and the Quartermaster's Knot.

### Characters (Blender → Godot)
The script `tools/blender/build_sanctuary_characters.py` runs headless in Blender 5.3. It builds low-poly, hard-silhouette meshes, rigidly skinned to a 15-bone humanoid rig, with keyed clips:

| Character | Clips | Height |
|---|---|---|
| Ilyra | Idle, Talk, Attack, Hurt, Yield | ~3.3 m including the glaive |
| Joric | Idle, Talk | 1.95 m |
| Oath-Broken | Idle, Walk, Attack, Hurt, Death | ~3.0 m |

How they were checked:
- **In Godot 4.8** (`model_check.tscn`): all clips load, the mesh is skinned, and every clip moves bones.
- **Through the ASCII pass**: all three read clearly in screenshots (`shots/chars/`).

`character_model.gd` drives the clips: Talk plays while a conversation is open, and the enemy state machine is mapped to Idle, Walk, Attack and Hurt. If a model file is missing, the old primitive figure is used instead.

**Tool choice.** The local repos have no rigging or animation tools; the integration roadmap's own conclusion agrees (GameDev-References has Effekseer, Jolt, Recast, Terrain3D and Voxel). Mixamo-style services would need an account, so Blender's Python API was the right fit: it is scriptable, reproducible, already installed, and exports GLB that Godot imports natively.

---

## 3. Test results

| Test | Result |
|---|---|
| Parse and data check (19 scripts, 4 JSON files) | **Pass**, 0 errors |
| Automated playthrough (`playtest.tscn`) in the real game scene | **97 / 97 pass**, after the raycast fix |
| Continue from save (`continue_test.tscn`) | **Pass**: position at the checkpoint, flags, doors and puzzle state restored |
| Character model check | **Pass**: 3 models, 12 clips, all animate |
| ASCII screenshots of every location | Taken and reviewed; underground lighting and the camera were fixed as a result (see §4) |
| Gameplay recording | `shots/sanctuary_demo.mp4`: 77 s, 30 fps, with audio |

The automated playthrough covers:
- jump height and landing, Shadow Step on C, and the viaduct mantle points
- zone and quest stage changes
- gates that stay sealed without the right item: the West Gate, the Archive door, the Waygate and the courtyard lift
- the Sentinel kill, the Sigil drop, and the Sentinel staying dead
- XP, draught healing, and the effects of the relics and the Varynth upgrade
- every puzzle, including wrong-move resets
- every lift, door and shortcut
- the cellar transition
- both Ilyra paths: the non-lethal duel clamp and the pillars
- reaching Vareth, the region-complete flag, and the four future-route markers
- a full save → reset → load round trip

The recording drives real input events: WASD, Space, C, F, mouse clicks and number keys, all through the game's own input handling. The Sentinel is beaten with real attacks; the statues, bells and Ilyra's conversation are all done with F and the number keys. Two caveats about it:
- Kael is invulnerable for the whole take.
- It cuts between six scenes, and at each cut it sets the progress a player would have earned off-camera. The quest tracker text is sometimes one step behind because of that.

---

## 4. Bugs found and fixed along the way

- **Raycasts never worked in the original game.** The render SubViewport uses `own_world_3d`, so `render_viewport.world_3d` is null, and `_get_direct_space_state()` always returned null. As a result, camera wall collision, Blink stopping at walls, and projectiles hitting walls never ran. The fix is an override in `sanctuary_game.gd` that uses `find_world_3d()`. The base file is unchanged, so the older prototype scenes still have this bug.
- **Underground rooms showed as solid black through the ASCII pass.** Underground ambient light is now raised while the player is below the terrain.
- **Door rumble on load.** Doors restored from a save no longer play their opening sound.
- Assorted GDScript type-inference and scope issues; the parse check now guards against these.

---

## 5. World-map conflicts and decisions to review

These are places where the docs in `docs/world/` and the build differ, or where I made a call:

1. **Vareth route needs two keys.** The West Gate opens with the Sentinel's Sigil, but the final Waygate opens only after Ilyra's trial. WORLD_MAP says the route opens after the Sentinel; I read the trial as the real threshold.
2. **Bell puzzle variant.** PUZZLE_DESIGN describes a wind-damper version; I built the mural-order version, with sound plus a visual fallback and a journal hint, as the brief asked.
3. **Kael's arrival** comes down from the north pass via the Broken Approach. That pass is not drawn on the map.
4. **Ashen route** is a sealed tunnel portal at the southern cliff, not an open road or vent.
5. **Underground access uses fades.** The terrain is one continuous collision mesh with no holes. So the Archive, the cellar, the culvert, both lifts and the Ancient Way all use short fade-to-black transitions instead of walkable tunnels. Real tunnels would need terrain holes.
6. **The Vareth exit is a stub.** Using the Waygate sets `zone.vareth_gorge.reached` and `region.sanctuary.complete`, shows a completion card and saves. There is no Vareth region, per the instruction not to build other regions.
7. **`GameState.current_region` still defaults to "Vareth"**, a value from an earlier stage. I left it as it was.
8. **Future routes** all have a world location, a gate flag and a marker in `sanctuary_region.gd`, and all stay sealed: Frostbound (ice seal), Aetherion (counterweighted lift), Ashen (door) and Depths (floor seal).

---

## 6. Not verified / known gaps

- **Performance.** Not measured. The region adds 77 lights in gl_compatibility; these need a profiler pass on target hardware.
- **Collision gaps.** No human has played it for long, free-roaming sessions. Because tests teleport between areas, gaps where Kael can slip through walls or get stuck have not been ruled out everywhere.
- **Combat balance.** Encounter health, damage and difficulty are first-pass numbers, and duel tuning is not playtested.
- **Death clip unused.** The Oath-Broken's Death clip is never played: the base game frees the enemy the moment it dies.
- **Statues, bells and waterwheel** are still built from kit primitives, not Blender models.
- **Shutdown leak warnings.** Texture and font RID leaks are reported at exit; they are the same kind as before these changes and were not investigated.
- **Stale session in the editor.** A game session started before `lore.json` and `dialogue.json` existed reports them missing; restarting the game clears it.

---

## 7. Changed and added files

**New**
- `scripts/world/sanctuary/`: `sanctuary_game.gd`, `sanctuary_region.gd`, `kit.gd`, `height_field.gd`, `tone_synth.gd`, `character_model.gd`, and `locations/*.gd` (6 files)
- `scripts/interactions/`, `scripts/dialogue/`, `scripts/quests/`, `scripts/ui/journal_ui.gd`, `scripts/autoload/content_db.gd`
- `data/sanctuary/`: `items.json`, `quests.json`, `lore.json`, `dialogue.json`
- `assets/characters/sanctuary/`: `ilyra.glb`, `joric.glb`, `oathbroken.glb`
- `tools/blender/build_sanctuary_characters.py`
- `tools/sanctuary/`: playtest, continue_test, parse_check, model_check, shots, demo, terrain/site probes

**Modified**
- `scripts/autoload/game_state.gd`: rewritten for flags, inventory, quests, journal and saves
- `scripts/world/sanctuary_environment.gd`: clear zones for the new architecture
- `scripts/main/main_menu.gd`: CONTINUE / NEW GAME
- `project.godot`: ContentDB and Quests autoloads
- `scenes/visual_prototype/hollow_crown_pixel_ascii.tscn`: now uses `sanctuary_game.gd`

Some modified files in `git status` predate this work and are not mine: shader uids, `player.gd`, `pixel_ascii_game.gd`, the `kael_*` tools and the Phase 1 assets.

**Outputs:** `../shots/` holds the screenshot sets, `sanctuary_demo.mp4`, `sanctuary_demo.avi` and `demo_contact.png`.
