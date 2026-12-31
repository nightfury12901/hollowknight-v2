# The boss encounters

Every boss here is meant to be its own event. The shared pieces are small: `boss_base.gd` (states, stance, posture,
last stand), `boss_camera.gd` (framing and staged shots) and `KaelCombat`. What each boss *does* belongs to it alone.

| Boss | Script | Phases | The one thing only this fight has |
| --- | --- | --- | --- |
| Hollow Sentinel | `world/sanctuary/sentinel_boss.gd` | 66 %, 42 %, kneels at 14 % | "The Last Order": seven blades planted round the court. Strings aimed at Kael, a shoulder rush (bait it into a statue), a whirl (parry a turn to throw it), a grab by the throat, and from 42 % a chain that drags him in under the halberd |
| Gate-Breaker | `combat/gate_breaker.gd` | 62 %, 30 % | It charges. Put a wall behind you and the wall breaks it; later the walls drop stones |
| Oath-Broken | `combat/oath_broken.gd` | three | Fought by the graves of the other oath-takers. It kneels and waits to be finished; leave it and it rises |
| Guardian Ilyra | `combat/guardian_ilyra.gd` | Form 77 %, Light 53 %, Stillness | The bell. While it rings, moving hurts and standing still is the answer. Her blades of light can be sent back. She never kills Kael |
| Rootbound Monarch | `world/vareth/monarch_boss.gd` | 70 %, 40 %, 15 %, last root cut | It fights in strings aimed at Kael (punches, sweeps, a pounce, a charge that can be baited into the ruins, a fist). Rooted, it sends roots hunting him under the floor while he breaks three growths. Its crown opens, and the last root is cut by hand |
| Astral Warden | `combat/astral_warden.gd`, `combat/storm.gd` | 66 %, 30 %, last blow | It shuts the sky and fights with golden lightning: breath, bolts, wings. Star shards left on the floor can be thrown into its open mouth, or charged by a bolt first. The Crown's own ring pins it for the end |

## What every boss can use

- `combat/clash.gd`: `hurl()` throws Kael across the ground, `lock()` is the blade lock ([LMB] to win it, the winner
  throws the loser), `scene()` is the beat between phases, `upheave()` breaks the arena floor. A boss answers with
  `fling()` (how far it can be thrown), `drops()`, `throws_kael()` and `breaks_ground()`.
- `visual/boss_mood.gd`: the light of a boss fight. One entry per encounter in `LOOK`; two rim lights that reach only
  the fighters; and the weather, for a boss that has `storm_want()`. `--no-boss-mood` turns it off.
- `clash.seize(boss, grip, label)`: something has hold of Kael; [LMB] frees him. The boss stands in state "hold" (or answers
  `holding()`) and gets `let_go(won)`.
- `world/vareth/monarch_grove.gd`: `sprout([[x, z, heading, length, thickness, lean, bend, delay], ...])` with `live_mat()` is a
  root that grows, whips and withdraws in the shader (`assets/shaders/root_grow.gdshader`); drive it with `_born(node, grow, lash)`.
- `world/vareth/monarch_rig.gd`: recoil, gaze and a procedural run laid over the clips (`pace`, `crouch`, `kick()`).
- `combat/storm.gd`: `mark(p)` for a bolt that is shown on the floor before it lands, `bolt(a, b, ...)` for a loose arc.

## Trying one

    godot --path . res://tools/combat/combat_suite.tscn -- --only=sentinel|gate|warden --miss=0.08
    godot --path . res://tools/combat/combat_suite.tscn -- --only=duel --who=oathbroken|ilyra --miss=0.06
    godot --path . res://tools/vareth/monarch_playtest.tscn -- --choice=offer|sever --seed=4

`--smove=rush` (Sentinel) and `--move=pounce` (Monarch) make every choice that one. `tools/combat/motion_strip.tscn` films any
motion from the side, frame by frame.

`--miss` is how often the bot fails to answer a blow. Add `--shots=<dir>` for stills and `--part=N` to give parallel
runs their own save. `--show` leaves the opening scenes in.

## Rules when changing one

- Never take Kael's health directly: use `boss_blow()`, so guard, parry and dodge all count.
- A clip borrowed from another model goes in `lend_moves()`, which runs before the impact events are installed.
- An animation event must check the state it belongs to. Ilyra's bell once restarted its own toll and never ended.
- Everything a boss spawns is freed in its `free_fx()`, on victory, on death and on a retry.
- A boss that kneels must have a way on if the player does nothing.

## The final pass (26 December 2026)

**Play any boss at once:** `godot --path . res://tools/combat/practice.tscn` (1 to 6 picks, F9 returns). It has its own save slot.

- **Camera:** `boss_camera.gd` PROFILES, one per boss, solved so that the boss's head and Kael's feet are both in the picture. A boss may
  define `head_point()`, `view_point()` (where to look when what is struck is not the boss) and `view_bias()` (metres wider or closer).
  When a wall pushes the lens in, the tilt is worked out for the distance there really is.
- **Clear view:** `clear_view.gd` thins what stands before Kael or the boss, and never the boss's own `body_root`.
- **Being hit:** `hit_rig.gd` for man-shaped bosses, `monarch_rig.gd` and `dragon_rig.gd` for the two giants (`jolt("yaw|nod|wing_l|wing_r|tail")`).
- **Finishers and blood:** `finisher.gd` plays a boss's `rites()`; `gore.gd` leaves blood; Settings, Combat, Blood turns it off.
- **Oath-Broken:** fights in a hall of his own (22 by 25 m, `archive.gd` `_build_rest_hall`), reached through his old room. He counts what Kael
  does (`_mind`, `_reads`): the third light cut running is parried and answered, repeated heavy blows are stepped off, drinking is punished,
  some swings are feints. A changed rhythm, a heavy blow, or a parry of his riposte gets through.
- **Ilyra:** three spells, each seen being cast, then where it will fall, then falling. A hit while she casts breaks the spell.
- **Gate-Breaker:** gear and war paint from `gate_breaker_dress.gd` (`--plain-breaker` turns it off).
- **Monarch:** `monarch_rig.gd` `_ground()` keeps his soles on the floor. `combat_suite --only=soles` measures it.
- Further checks: `--only=resthall` (the way into the hall on foot), `ritelab` (a finisher), `pushlab`, `walllab`, `gatelab`.
- Moves from Mixamo (`assets/characters/mixamo/`) stay out of git; `--no-mixamo` runs without them.

## How a fight feels: feel.gd (all six bosses)
- Every number is in `scripts/combat/feel.gd`. A fight uses it when its encounter id is in `ROLLED`. `--old-feel` turns it off.
- **Contact:** `ctl.touch(hilt, tip)` gives the nearest point on the body; no damage until the blade is within `TOUCH`. `ctl.struck_at()` moves the part that was hit.
- **Warnings:** `scripts/combat/ground_tell.gd` + `assets/shaders/fx_tell.gdshader`, thrown onto the visible ground through the depth buffer. Gold = parry, red = dodge.
- **Paired moves:** `scripts/combat/paired.gd`. The boss supplies `grab_move()` and `kill_move()`: Kael's feet, clip, hand and foot marks, one continuous view, and timed beats. Take the boss's facing from his shoulders (`_chest_frame()`), not his node: a kneeling clip can be turned 60 degrees.
- **Armour that comes off:** `tools/blender/people/sentinel_parts.py` splits the GLB into `part_*` meshes; `shed(name, dir)`.
- **Sound:** `render_viewport.audio_listener_enable_3d` must be on or no 3D sound is heard. Files come from `tools/audio/make_combat_sounds.py` (synthesised stand-ins); `<name>_<n>.wav` in `assets/audio/combat` replaces any of them.
- **Kael's kit** (buffer, dodge-cancel, tap/double-tap, last blows) is under "Kael's own hands and feet" in feel.gd.
- **Tests:** `--only=kit` (28 checks), `--only=sentinel`, and stills of one moment with `--only=sentlab --do=intro|first|grab|kill|parry|tells|hits --stills=<folder>`.

### Bringing a boss up to that standard

A boss_base fight joins by adding its encounter id to `ROLLED` in `feel.gd`. From then on `boss_base.gd` does this for it:
a held, paced wind-up with one colour at the weapon (`_rate`, `_cue`); the blow lowered on to Kael and tested for contact
(`_aim_blow`, `_reaches`); reactions by direction and weight (`struck_at`, `knocked`); warnings on the ground (`floor_mark`);
music by phase. What is his own has to be written for him: `grab_move`, `kill_move`, the entrance and the death.
The pose that is drawn is in `boss_body.seen`; `Skeleton3D.get_bone_global_pose` does not contain it.

**Gate-Breaker.** `gate_yard.gd` builds his barred gate and three wall stubs from loose pieces (`breakable.gd`), and restores them
for each attempt. Entrance: two rams, through the gate, roar (skippable). While Kael is down he advances, taunts, or tears up a rock.
Grab at a stance break: his head goes into the nearest wall, which falls. Finisher: hook the knee, climb, drive, he
reaches for Kael, second drive, he topples toward the most open ground (`_open_way`), two seconds held.
Test: `combat_suite.tscn -- --only=gate --part=62`, stills: `--only=gblab --do=intro|grab|kill|tells|parry|hits|press`.

**Oath-Broken, last fixes.** Two tombs stand either side of his altar so nobody is thrown in behind it. The death shot picks its own side
(`kill_move`, `lie_`); `--only=oblab --do=views` checks it from 146 places. Wall cracks are cut to the stone they are on (`rubble.gd`), and no
blood is put on pillars the view may see through (`gore.gd`).

**Oath-Broken.** All his scenes are at the end of `oath_broken.gd`. His sword is cut out of his body mesh at load (`_cut_sword`) into
`sword` (in his hand) and `loose` (anywhere else: `_arm`, `_sword_at`). Entrance `_enter`, vulnerable pose `_tick_open`,
disarm `grab_move` then `_fetch` (he has to pick the sword up), finisher `kill_move`, body `_lie`, candles `_gutter`.
Blade-lock: `clash.gd` keeps the score, `lock_move` holds both bodies to one crossing of the blades (`paired.gd`, `"hud": true`).
His skeleton has other bone names and axes than the first two bosses: `boss_body.gd` `ALIAS`, `boss_pose.gd` `own`.
Test: `combat_suite.tscn -- --only=duel --part=73 --who=oathbroken`, stills: `--only=oblab --do=intro|lockwin|locklose|grab|kill|tells|parry|hits|echo|gone`.

**When Kael is thrown down** with something behind him, the lens rises over him (`boss_camera.lying()`), and goes round him faster. Interaction markers are hidden while a boss is up: they used to freeze in the air where they were when the fight began.

**Guardian Ilyra.** What two scene-heavy bosses share (cutting the weapon out of the mesh, holding it in a scene, the key light, the name card)
moved from `oath_broken.gd` to `boss_scene.gd`; both extend it. Her body and clothes are untouched: her moves are lent, her staff is weighted to
the hand. The halo is geometry (`_light_blade`, `fx_lightblade`), dim while she is open. The bell is light thrown on the floor by reading the
depth (`fx_toll`): a shader that adds light to what is already drawn must say `fog_disabled`, or it adds the hall's haze a second time and shows as
a grey sheet. She guards with the staff (`guards()`, `wards`): one or two cuts
are met on the shaft and the last is turned over and answered; a heavy blow throws her arms wide and leaves her open.
She is never killed. `grab_move()` ends in `_glide()` or, near the end, in `yield_move(true)`; `yield_now()` begins `yield_move(false)`. The
scene leaves two notes on the game: `ilyra_stands` (where the story figure takes over) and `ilyra_talk` (the view the talk begins from), so
nothing jumps. `sanctum.gd` hides the story figure for as long as the fight is on, and walks her home when the talk is over.
Look at one piece at a time: `--only=illab --do=intro|guard|hits|parry|tells|glide|bell|spells|grab|yield|yieldgrab`.

**Camera, for every boss.** Thrown down, Kael is given more room and the view aims at where he lies (`downed()` in `boss_camera.gd`). Slim
now means under 3.9 m, so the founders' pillars no longer press the lens into him. Anything as small as a candle stand fades out altogether:
at nine tenths its flames were left hanging in the air.

**Rootbound Monarch.** `world/vareth/monarch_fight.gd` over `monarch_boss.gd` (`--monarch-v1` brings the old fight back). Three acts: he fights
on foot; he roots himself and sends the ground (glowing growths, two blows each); he goes up the great tree and Kael climbs after him (`climb_move`), cuts the last growth
out of the bark (`node_move`) and falls with him. Grab: an antler or a branch is torn off (`_tear`, pieces from `monarch_pieces.gd`). End: he kneels,
the root is hacked through (`kill_move`), the shell opens. The last growth stands on `GROW`: the bark is three metres out from the old `NODE`, which is
inside the trunk. A giant bends to reach (`boss_pose.gd` `bend`).
Stills: `--only=monlab --do=intro|antler|branch|roots|climb|node|kill|tree|exit|<attack>`.

**Astral Warden.** Entrance under its shadow, chain drag, star shard down the throat, ride to the neck, full collapse: all in `astral_warden.gd`. Stills: `--only=wardlab`.

**Cuts that stay.** `combat/wounds.gd` + `fx_wounds.gdshader`: up to ten, on the nearest bone; flesh, sap or ichor; none on stone. Follows the Blood setting.

**Clear view, additions.** The great tree is a batch, not a mesh, and its box covers the basin: `_great_tree()` fades it by distance from its axis.
Tall climbs (`vareth_kit.gd` `climb_root` over 10 m) stack the root instead of scaling it, show the first 5.5 m and fade to the rim.
