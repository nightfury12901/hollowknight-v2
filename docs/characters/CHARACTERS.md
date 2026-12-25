# Characters

**Start here:** [production report](CHARACTER_PRODUCTION_REPORT.md), [audit](CHARACTER_ASSET_AUDIT.md), [art bible](CHARACTER_ART_BIBLE.md),
[enemies](ENEMY_ROSTER.md), [bosses](BOSS_VISUAL_BIBLE.md), [people](NPC_VISUAL_BIBLE.md).

What follows is the record of the earlier Kael (v3). He is still in the project (`--kael3`); the current one is `kael_v4`, driven by the
same script and the same clip table. The "rest of the cast" list at the end is finished.

## Record: Kael v3

## Stage 1: Kael Varyn (built, in the game)

| | Old Kael | Now |
|---|---|---|
| Triangles | 501,406 + 46,717 of added head and cape | 89,636, with generated LODs |
| Skeleton | 35 bones, arms and chest only; legs bent in a shader | 70 bones: full body, all fingers, 15 cape bones, a grip socket in each hand |
| Animation | arm angles written in code | 42 clips, fitted to the game's own attack timing |
| Face | fixed | blinks, strains with a heavy blow, winces when hit, eyes close in death |

- Model: `assets/characters/kael_v3/kael_v3.glb`. Outfit textures 4096, skin 2048, GPU-compressed.
- Driver: `scripts/character/kael_model.gd`. It reads what the controller and the combat layer do and poses the
  body once per physics tick. It decides nothing: hit windows, movement, camera and input are as before.
- `--old-kael` brings the old body back. Nothing of it was deleted.

### Which clip plays when
`MOVES` in `kael_model.gd`: attack -> clip, first frame, strike begins, strike ends, last frame. The strike frames are
stretched into the attack's `act` window from `attack_data.gd`, so changing an attack's speed never moves the blade out
of its hit window. To give an attack another animation, change its line there.

| Situation | Clip |
|---|---|
| Standing, walking, running, sprinting | Idle, Walk, Jog, Sprint, blended by real speed |
| Foe near or locked | drops into the sword stance |
| Strafing, stepping back | same gaits, hips turned to the direction of travel, chest and head on the foe |
| Light chain | Sword_Regular A, B, C, then the slam of the Heavy Combo |
| Heavy, charged, whirl | Sword_Attack, Heavy Combo |
| Guard, dodge, second dodge, back-step | Sword_Block, a low dash, a shoulder roll, a low landing |
| Hit, posture broken, thrown down, death | Hit_Chest/Head with a fold away from the blow, Shield_Break, Knockback and get-up, Death |
| Open, take, rest, use, drink | Chest_Open, PickUp, Kneeling, Interact, Consume |
| Ledge, ladder | ClimbUp; hand-over-hand made in code, Varynth on his back |

### Rebuilding him
Everything is made by scripts in `tools/blender/people/` (Blender 5.3):
1. `kael_build.py -- 4096 <folder>`: body, outfit, hair, rig, weights, baked textures -> `kael_v3.blend`
2. `retarget.py -- <anim.blend>`: puts the clips on his skeleton
3. `export_kael.py -- <kael_v3.glb>`
Editable files: `assets/blender_sources/kael_v3/` (`.blend` files stay on this computer; git ignores them).
Needs `megascans_inbox/makehuman` and `megascans_inbox/quaternius`, both CC0.

### Looking at him
`Godot --path . --fixed-fps 60 --resolution 400x225 res://tools/combat/kael_review.tscn -- --only=move --out=<folder>`
Sections: stills move light heavy defence hurt roll world stow; without pictures: cape slip cost.

## The rest of the cast (audited, not started)

| Group | Now | Verdict |
|---|---|---|
| Rootbound Monarch | 62,636 tris, textured, 13 clips | keep model and events |
| 22 townspeople and named NPCs (`people/`) | 28-41k tris, 18 bones, no textures, no fingers, 7 clips | replace, stage 2 |
| 11 enemy types (`enemies/`) | 11-24k tris, 18-21 bones, no textures, 8-13 clips | replace, stages 3 and 4 |
| Corrupted Sentinel | scanned samurai, 44,999 tris, moved in code | keep the armour, needs a real rig and clips, stage 5 |
| Gate-Breaker | 23,848 tris, untextured | rebuild, stage 5 |
| `sanctuary/`, `vareth/` low-poly versions | 400-1,000 tris | superseded; some are still fallbacks, check before removing |

### Exact continuation
1. **Stage 2, named NPCs**, in this order: Guardian Ilyra, Nera Vale, Orin Pell, Tamsin Rook, Sella Marr, Edda Venn,
   Joric Fen. For each: a `MACROS`/`FACE` file like `kael_body.py` (age, build, own face), an outfit file like
   `kael_outfit.py` made with `garments.py`, then the same bake, `retarget.py` and export. Vareth: natural cloth, bark,
   fur. Aetherion: robes and bronze. Sanctuary: worn winter layers, small Order marks. Their 7 clips map to
   Idle_Talking, Idle_FoldArms, Walk_Formal, Fixing_Kneeling and Interact; Sweep, Read and Sit need making.
2. **Stage 3, ordinary enemies**: Hollowed Knight and Hollow Acolyte first (same human base, corrupted), then Archer
   and Wraith. The Stalker and Blightmaw are beasts and need their own rig. Keep clip names and event times.
3. **Stage 4, elites**: Oathbound Captain, Oathbreaker, Thornbound.
4. **Stage 5, bosses**: Sentinel rig and clips, Gate-Breaker, Astral Warden. Monarch stays.
5. Consistency pass: all of them in one picture beside Kael, then the full suites and frame times again.
