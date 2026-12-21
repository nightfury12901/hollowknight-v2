# Rootbound Monarch v3: production pass

Date: 2026-12-20. Nothing is committed or pushed.

## Outcome

Monarch v3 is now the default boss, and it was switched only after the checks below passed. The v1 quadruped is kept as a rollback, with two ways to restore it:

- Launch the game with `--monarch-v1`.
- Or set `DEFAULT_MODEL := "monarch"` in `scripts/world/vareth/monarch_boss.gd`.

Saves hold only flags, never a model reference, so any save loads with either model.

## 1. Animation-driven combat

At setup, `monarch_boss.gd` adds a method track to each attack clip. The track calls `MonarchAnimEvents.fire(event)` on the impact frames (`scripts/world/vareth/monarch_anim_events.gd`). The event times live in the `EVENTS` table; Blender frame f lands at f / 24 s, which I verified in Godot with `tools/vareth/anim_probe.gd`.

**Timing**

- Each attack has a designed tell length. The clip plays at whatever speed puts its impact event exactly at the end of that tell. In phase 3, every tell is divided by 1.35.
- The telegraph fills with the clip's own playback position toward the impact event, so the warning cannot drift from the hit.

**Hitboxes**

- A hitbox opens on the clip's "on" event and closes on its "off" event.
- Each hitbox is a box in the Monarch's frame, and the telegraph is drawn from that same box, so the warned area is exactly the area that gets hit.
- A floor-height check stops the hitboxes reaching the root deck.
- Each swing can damage Kael once at most. The hit only counts once his health actually drops, so a swing he dodges with i-frames can still hit him later in the same window.

**Watchdog**

- If an event never arrives (a missing clip or a stalled player), the impact is forced 0.5 s late and a warning is logged.
- If an off event never arrives, the hitbox closes 0.6 s after the impact.
- The tests check that every impact came from the animation, not the watchdog.

**Interruption**

- A phase threshold reached mid-attack closes the hitbox, hides the telegraph and drops any eruptions still waiting for an event. Stray events from the clip as it blends out are ignored.
- Kael's hits make the boss flinch (the Hurt clip) only out of an attack. Mid-swing it has the weight to swing through a sword.

**Existing architecture kept**

The following are all unchanged:

- the single enemy slot and the separate body;
- `damage_scale`;
- the yield instead of death, and the offer/sever choice;
- the phase-2 climb, the growth node and the seed pods;
- the state names `sweep_tell`, `sweep` and `stagger`;
- the overextend stagger after the sweep.

Phase-2 floor waves and seed pods stay on arena timers, because the body is clinging to the trunk then and has no strike animation.

## 2. Grab, RootSlam and Phase

The ground moveset is chosen by range. Each ground phase opens with the sweep (it teaches the stagger window), and the boss closes in before using it. An attack is only chosen when the model has both its clip and that clip's impact event.

| Attack | Clip | Tell | Hitbox (forward, half width) | Damage (phase 1 / 3) | Notes |
|---|---|---|---|---|---|
| Sweep | Sweep | 1.1 s | -0.5..7.5 m, 5.3 m | 26 / 32 | Overextends into a stagger: double damage |
| Bash | Attack | 0.8 s | 0..4.6 m, 1.9 m | 20 / 24 | Stone arm, close range |
| Root slam | RootSlam | 1.2 s | 1.5..5.5 m, 1.6 m | 24 / 28 | Then a line of 4 roots bursts outward (6.5–13.7 m) |
| Root grab | Grab | 0.9 s | 1..7.4 m, 1.4 m | 12 / 14 | A caught Kael is ringed by six closing roots (1.4 s to step out) |
| Eruption | Erupt | event at 0.92 s | squares under Kael | 18 | Squares fill with the clip and burst 0.25 s after the slam |

- Bash, slam and grab turn toward Kael at up to 100° a second through the first half of the wind-up, then commit. Stepping round the boss after that avoids them.
- **Phase:** the roar plays at the intro, at the 60% transition (shielded, then the climb), and when the boss rises after its fall into phase 3. The roar event shakes the camera and plays the rumble.
- **Death:** on the sever path, the Death clip starts from its kneeling frame, so the body doesn't snap upright first. On the offer path it stays down on one knee and slows. The old code stood it back up into Idle, which contradicted "lowers itself and is still".
- **Blends:** locomotion 0.3 s, attack start 0.2 s, stagger 0.3 s, stagger to idle 0.45 s, phase 0.3–0.35 s. Every one-shot clip starts and ends at the rest pose.

## 3. Close-up geometry

The added parts are built from bmesh helpers in `tools/blender/build_monarch_golem.py`:

- **Stone blocks:** bevels of varied width; chips knocked off corners and edges (a jittered plane cut, then capped); carved inset borders; moss on the upward faces; flat shading.
- **Pauldron:** three overlapping lames stepping down the shoulder, each with its own chips and a carved border.
- **Column:** a fluted drum with a jagged, slanted break, strapped down by two riveted bronze bands, with its broken capital (abacus and echinus) beside it.
- **Arches:** the voussoirs are now wedge-shaped, with carved faces and chips. The back arch still has its keystone missing.
- **Talons:** hooked, with a knuckle knot at each root and blackened hardened tips. Two still carry corroded bronze rings from the warden's old gauntlet.
- **Shield:** a chipped slab with a broken corner, a sunk carved panel, a verdigris roundel with rivets, six leaf petals and a bronze boss.
- **Crown:** a riveted band with a snapped gap, four-sided spikes (one snapped short), two set emerald gems and a grooved brow plate.
- **Growth core:** a riveted outer frame, a verdigris inner ring, six brackets, and three bronze claws gripping a faceted sap-gold crystal.
- **Materials:** stone in two tones, textured moss, bronze and verdigris.
- **Kept as before:** the asymmetric design (architectural pauldron and stone arm on the left; root crown, root arm and talons on the right).

**Budget**

- 62,636 triangles, 20 bones, 12 materials, 16.7 MB GLB (2K body textures).
- The parts added this pass cost about 2,000 triangles.

**Emission changes:** in Godot, the glyphs, Growth core and blight nodules read near-white, so I reduced them at the source:

- glyph map ×0.55;
- core emission 0.4 with a darker base colour;
- nodule and gem emission 0.25–0.35.

## 4. Performance (measured, not estimated)

`tools/vareth/monarch_bench.tscn -- --perf`, run windowed at 1280×720 with vsync off in the real game. Each row is a 4–8 s sample after a 0.8 s warm-up. GPU and CPU-render are the 3D viewport's measured render times.

| Scenario | v3 avg ms (FPS) | p95 / max ms | GPU ms | Draws | v1 avg ms (FPS) |
|---|---|---|---|---|---|
| Idle, close (5 m) | 9.78 (102) | 11.05 / 11.45 | 9.37 | 433 | 8.34 (120) |
| Idle, gameplay (8 m) | 10.12 (99) | 12.38 / 13.15 | 9.68 | 377 | 9.64 (104) |
| Same view, model hidden | 9.51 (105) | 10.90 / 11.24 | 9.07 | 353 | 10.18 (98) |
| Full arena (18 m, high camera) | 8.29 (121) | 11.98 / 13.35 | 7.85 | 249 | 8.35 (120) |
| Attacks (forced back-to-back) | 8.21 (122) | 9.59 / 11.17 | 7.76 | 440 | 5.53 (181) |
| Phase 1→2 (roar and climb) | 7.06 (142) | 8.27 / 12.68 | 6.62 | 438 | 7.34 (136) |
| Phase 2, clinging | 5.60 (179) | 7.04 / 10.43 | 5.10 | 196 | 6.74 (148) |
| Heavy roots (wave every 0.7 s, 49 hazards live) | 5.70 (175) | 7.61 / 11.70 | 5.23 | 316 | 6.91 (145) |
| Phase 3 fall and rise | 9.13 (110) | 11.96 / 13.75 | 8.67 | 377 | 9.92 (101) |

**What this shows**

- The basin is GPU-bound by the environment. CPU render time is under 0.8 ms everywhere.
- **The v3 model:** hiding it at gameplay distance saves 0.61 ms, 24 draw calls and about 620k primitives. The primitives are its 62k triangles drawn in the colour pass and the shadow cascades.
  - For scale: across runs, the v1 rows differ by up to about ±0.5 ms. In the v1 run, hiding the model even measured slower than showing it.
  - So the model's cost is at about the noise level.
- **Hazards:** the root eruptions and telegraphs are cheap. Forty-nine live hazards add no measurable cost over clinging alone.
- **Rows aren't paired:** the boss walks, so the camera framing differs between runs and scenarios. The v1 "attacks" row was mostly eruptions with a different view. Read the v1 column as a rough comparison, not a paired A/B.
- **Expensive items:**
  - the v3 body mesh's shadow passes (its 2K material is one surface);
  - otherwise the environment, not the boss.
- **No action needed:** about 100 FPS or more holds everywhere on this machine. If it ever were needed, the first steps would be:
  - turn off shadow casting on the small parts (rivets, nodules);
  - or rely on Godot's automatic mesh LODs, which are left at the import default.

## 5. Visual validation

PNGs are in `hollowknight_stage1_wip/shots/vareth/monarch_v3d/`. Godot close-ups (free camera in the Monarch's frame) cover:

- the pauldron;
- the crown and head;
- the Growth core;
- the shield arm;
- the root talons;
- the back arch.

Further shots cover: gameplay and full-arena distance; tell and impact frames for the sweep, slam, grab and bash; the phase roar; the climb (from the floor and from the root deck); the phase-3 rise; and the stagger, from the side and front.

**Findings and fixes**

- **Climb position:** the v3 body was clinging inside the trunk. The trunk's collision surface is 5.35 m from its centre, which I measured with rays. It now hangs on the bark beside the growth node, with its feet above the node, so the node stays visible.
- **Kneel:** the kneel sank the feet about 0.3 m into the floor, so the root drop was eased from 1.0 to 0.82.
- **Emission:** reduced, as described in section 3. The core now reads as a pale sap-gold crystal, not a light source.
- **Moss:** was flat green; it now has a texture.
- **Stone:** was lighter than the body; the texture is now darker and has more contrast.

## 6–7. Regression

All runs below use v3 as the default unless stated.

| Suite | Result |
|---|---|
| parse_check | 44 files, 0 bad |
| Vareth m1 world | 25/25 |
| Vareth m4 puzzles | 14/14 |
| Vareth m5 quests | 11/11 |
| Vareth m6 combat (the existing Monarch test, offer path) | 45/45 |
| Vareth save | 5/5 |
| Vareth m9 Monarch, new | 74/74 |
| Vareth m7 world (windowed) | 9/9 |
| Sanctuary playtest | 106/106 |
| Rollback: m6 with `--monarch-v1` | 45/45 |
| Rollback: m9 with `--monarch-v1` | 33/33 (slam, grab and bash skipped: v1 has no events for them) |

m9 covers, for every attack:

- the impact comes from the animation event;
- the telegraph shows during the wind-up;
- the impact lands at the end of the telegraph, within 0.15 s;
- there's no damage before the impact;
- the attack hits exactly once, with i-frames forced off every frame;
- the hitbox closes after the swing;
- it misses when Kael is behind, or has stepped round after the commit.

It also covers:

- a grab that catches Kael rings him with roots;
- the eruption under Kael lands;
- a threshold crossed mid-attack cancels cleanly and the cancelled swing does no damage;
- the Phase roar plays, is shielded and fires its event;
- the climb, and the phase-3 rise;
- Kael's hits damage the boss, and the Hurt reaction plays;
- the yield, then the sever choice (flag, Growth Relic, Death clip);
- the basin exit roots open;
- a full reload: the game instance is freed, the save is loaded into a new instance, the Monarch flags and relic survive, the beaten Monarch doesn't return, and the exit roots stay open.

Test change: the existing m6 now waits until the Monarch is clinging (up to 8 s) instead of a fixed 3 s, because the roar now comes before the climb.

Vareth perf (`perf.tscn -- --vareth`): average 10.26 ms over the 11 areas (10.17 ms after the visual overhaul); the basin is 10.38 ms (10.1 before). The difference is within run-to-run noise.

## Files

**New**

- `scripts/world/vareth/monarch_anim_events.gd`
- `tools/vareth/monarch_bench.gd` and `.tscn`
- `tools/vareth/anim_probe.gd`, `pose_probe.gd`, `glb_emission.gd`
- `assets/characters/vareth/monarch_tex/{moss_albedo,stone_albedo_dark}.png`
- `MONARCH_V3_REPORT.md`

**Changed**

- `scripts/world/vareth/monarch_boss.gd`: rewritten around the events, with the same public interface.
- `scripts/world/sanctuary/character_model.gd`: `play()` gains an optional `speed`.
- `scripts/world/sanctuary/sanctuary_game.gd`: calls `monarch.on_hurt()` when the boss takes damage, and `monarch_resolve` uses `resolve_pose()`.
- `tools/vareth/vareth_test.gd`: adds the m9 section; changes the m6 wait; adds an `allow_damage` switch.
- `tools/blender/build_monarch_golem.py`: geometry, materials and clip timings.
- `assets/characters/vareth/monarch_v3.glb`
- `assets/blender_sources/vareth/monarch/monarch_v3.blend`
- `stone_albedo.png` and `monarch_body_emission.png` (regraded)

**Backups** are in `_backup_before_sanctuary_20261218/overhaul_20261219/`:

- `monarch_boss_v3_optin.gd`
- `sanctuary_game_pre_monarch_events.gd`
- `vareth_test_pre_monarch_events.gd`
- `build_monarch_golem_v3a.py`
- `monarch_v3a.glb`
- `monarch_stone_albedo_v3a.png`
- `monarch_body_emission_v3a.png`

## Final hands-on validation and polish (2026-12-20)

### Fights played with the real controls
`tools/vareth/monarch_playtest.tscn` plays the fight through real input: W/A/S/D and Shift, mouse-look yaw and pitch, C to dodge, LMB to strike, F to interact, 1/2 for the choice, and H to drink. It reacts 0.3 s after a telegraph appears. It reads only what a player sees: the red area and the boss's position.

| Run | Result |
|---|---|
| v3, offer (seeds 1, 3) | All three phases, yield, offer, exit climb. 4–6 telegraphs, all dodged; 32 HP taken, all from phase-2 root waves. Yield at 44–45 s. |
| v3, sever (seeds 2, 4) | Same flow; 48 HP taken (three phase-2 waves). Yield at 45–46 s. |
| v1 rollback, offer | Completed; the old sweep box hit Kael twice (90 HP taken, one draught). |

**Found only by playing:**
- **Blocking bug, fixed.** Kael could not walk up to the growth node in phase 2. The last root ramp ran under the deck and ended at a 1.6 m step. The bot stood under the node for 9 minutes; m6 never caught it because it teleports Kael. The root spans now run on one straight line (a bend left a lip Kael could not step over) and meet the deck's rim flush (deck radius 2.2 m). `--path-only` walks the route on its own.
- **Phase 2 deals almost all the damage.** On the deck there is little room to step out of the root waves while striking the node.
- **The fight is short for a skilled reader.** Yield comes at about 45 s and the arm attacks never landed on the bot. A human reacts later than 0.3 s, so take these numbers as a floor on difficulty, not a balance verdict.
- **After Sever, the Death clip ends and holds its last pose.** `current_animation` becomes empty, and the floor-level render confirms the pose holds.

### Death pose no longer sinks
- `ground_clip()` in the builder evaluates the deformed stone body at every Death and Stagger key and moves the root so its lowest point sits on the floor. Once the body is down, it also rests it on the floor.
- Only the scan body counts: the added roots and talons may dig into the soil.
- The 3 m sink tween on Sever now runs only for the v1 model; the v3 body lies on the basin floor. Both outcomes keep their flags, relic, dialogue and exit (m9 and the bots).
- Checked with floor-level renders `18_severed_floor_level`, `19_severed_above` and `20_offered_floor_level` from the bench.

### Phase 2: a living cling
- A new looping `Cling` clip (96 frames) plays once the Monarch is on the trunk: two slow breaths, weight shifting leg to leg, alternating grip tension in the hands, root talons clenching, and the head turning down to watch the floor.
- A slow sway against the bark rides on top: sideways and outward, never over the node.
- The growth node stays visible (shot `14b`).

### Hitboxes follow the arms
- **Arm attacks.** The damage area of sweep, bash, slam and grab is now the animated limb, elbow to talon tip. It's projected to the floor and tested every frame while the hit window is open, with a half-width of 0.95–1.2 m.
- **Telegraph.** It's drawn from the same limb, sampled 11 times across the window, as one merged outline (a polygon union) with the usual sweeping fill and rising rim.
- **Aim.** Tracking attacks aim the striking limb at Kael, not the body centre. The boss picks an attack only if Kael is within that limb's reach.
- **Unchanged.** No physics shapes are attached to bones. Eruptions, the slam's root line and the trap keep their area hazards. The v1 model keeps its boxes.
- **Measured reach.**

  | Attack | Reach | Angle |
  |---|---|---|
  | sweep | 1.8–4.8 m | straight ahead |
  | bash | 0.6–4.1 m | 40° off-axis |
  | slam | 0.3–4.3 m | −33° |
  | grab | 1.5–5.1 m | −9° |

  The old boxes reached 7.5 m (sweep) and 7.4 m (grab), well past the arm, so the attacks are now tighter and honest.
- **Proof (m9).** For every arm attack, Kael stands still at 10 scattered spots. Wherever the drawn area, shrunk by 0.3 m, covers Kael, the swing hits. Wherever the area grown by 0.3 m does not, it misses. A counter of hits landing outside the drawn area stays at 0.

### Materials
- **Fixed a builder bug.** Pieces built from scratch (the back voussoirs, all bronze bands) had lost their UVs, so they rendered as flat colour. Their UV layer was named "Float2" and was dropped when joined into the body.
- **Stone.** It now has large-scale weathering: tonal blotches, vertical rain staining (UV V is height on side faces), pale worn patches and darker stains. Roughness follows the stains (0.62–0.97). The grey-olive palette is kept.
- **Moss.** It gathers on ledges, bevels and chips; broad faces take it at a fifth of the old chance, and the texture has patchy dry and damp variation.
- **Bronze.** Worn bronze and verdigris textures with roughness and metal maps.
- The silhouette and palette are unchanged (62,636 triangles, 12 materials).

### Repository hygiene
- **Untouched originals.** `megascans_inbox/forest_guardian_golem_...zip` (06:19) and the extracted `_work/golem_src/license.txt` are intact. The CC-BY credit is in `CREDITS.md`.
- **Fab textures.** Converted textures (`assets/environment/vareth/trees/textures/`, the Mobile Trees bark and branchlet; `assets/vareth/textures/`, the Megascans leaf atlas) are now git-ignored like `assets/megascans`. They stay on disk; a fresh clone needs them copied in.
- **Ignored.** `*.bak`, `*.orig` and `*.blend.import`. The `.blend` sources were already local-only, so their import stubs are too.
- **Stray outputs moved, not deleted.** Thirteen tree and root GLBs that an early build wrote into the project root (unreferenced duplicates) and an orphan `.uid` went to `_backup_before_sanctuary_20261218/overhaul_20261219/stray_root_build_outputs/`.
- **No `.gdignore` added.** Godot imports the `.blend` sources locally (each has an import stub). Nothing references them, and they're absent from git. Hiding them would change the project's import workflow, so it's left as it is.

### Final regression (all run after the last model rebuild)

| Check | Result |
|---|---|
| parse | 45 files, 0 bad |
| m1 / m4 / m5 / m6 / save | 25 / 14 / 11 / 45 / 5, all passed |
| m9 (attacks, telegraph fidelity, sever, reload) | 79 / 79 |
| m7, windowed | 9 / 9 |
| v1 rollback m6 / m9 | 45 / 45, 34 / 34 |
| Sanctuary playtest | 106 / 106 |
| Vareth perf average | 10.21 ms (basin 10.17, sanctum 7.71) |
| Real-input fights | offer, sever, v1 offer: all completed |

Monarch bench (ms avg / p95):

| Scenario | avg | p95 |
|---|---|---|
| idle close | 9.73 | 11.05 |
| gameplay | 10.01 | 12.43 |
| arena | 8.24 | 11.99 |
| attacks | 8.24 | 9.48 |
| phase 1→2 | 7.27 | 8.52 |
| clinging | 5.77 | 7.01 |
| 49 hazards | 6.03 | 7.97 |
| phase 3 | 9.07 | 12.85 |

These match the previous pass within noise.

## Remaining limitations

- **Events live in a table.** glTF can't carry method tracks, so retiming a clip in Blender means updating `EVENTS`. m9 catches a mismatch: the impact would come from the watchdog.
- **The body is still the base scan.** Its texture is the regraded 2K map. Up close, the added stone and bronze are stylised next to it.
- **The play-test bot is a strong player.** Its runs prove the flow works end to end, not the balance. The hand-played session by the user is still to come.
- **Phase 2 on the deck is cramped.** The root waves hit almost every time while Kael strikes the node. This is the existing design, and it's flagged for the user's playthrough.
- **Fab textures are local-only.** A fresh clone needs them copied in.
