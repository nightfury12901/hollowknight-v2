# Combat: test, playtest and performance report (2026-12-25)

## Quality upgrade, same day: what was checked

Changes are listed in [COMBAT.md](../../COMBAT.md). Everything below was run on the upgraded code. The frame rates and the
knight, stalker and Sentinel fights were run just before the last small fixes (terrace edges, F near inscriptions).

| Checks | Result |
|---|---|
| All combat sections (the table further down) | pass, defence now 20/20 |
| New `upgrade` section: rhythm, body, recoil, armour, shoulder, camera, places round Kael, giving ground | 8/8 and 9/9 |
| Enemies thrown about the captain's terrace (`ledge`) | 3/3; without the safeguard 5 of 12 throws lost the enemy over the edge |
| Full fights: knight, stalker, Sentinel | 15/15, 10/10, 9/9 |
| Sanctuary playthrough, with and without Aetherion | 109/109 both |
| Vareth m1 / m4 / m5 / save, continue from a save | 25 / 14 / 11 / 5, pass |
| Vareth m6 (Monarch) | 43 or 44 of 45. "Stagger takes double damage" always fails (see below). "Overextends after the sweep chase" fails now and then: half his sweeps leave no opening by design |

**Two knights and an archer** (the Vanguard knight near by often joins in). The test program does not always win, and did not before either. Ten runs each:

| | Kael died | Average damage taken |
|---|---|---|
| Before the upgrade | 3 of 9 (one run did not finish) | 99 |
| After | 3 of 10 | 87 |

The earlier note "no deaths in the last four runs" was too small a sample. The fight is no harder than it was, but it is
the one most worth judging by hand.

**Found by playing it, and fixed:** F is both the finisher and "interact", so a finisher pressed a moment late near an
inscription opened a reading panel and froze the fight; interacting now waits until no enemy is within 9 m. An enemy knocked off a terrace fell out of reach and the fight never ended; it now
catches itself at the edge, or comes back to the last ground it stood on. A blow from the side went past a raised guard while Kael was locked on another foe.
Black pine twigs were left across the camera. Kael slid off the bottom of the picture when something pushed the camera in.

**Speed at 1920x1080:** three-enemy fight 9.6 ms (Forward+) and 7.6 ms (Compatibility). Sanctuary average 9.5 ms in
both; its courtyard is 15.8 ms and 17.1 ms, so Compatibility still sits just under 60 there, as before.

**Not checked:** no person and no gamepad. The Aetherion and world walks were not repeated, only Aetherion's fights.

## How it was tested

Two test programs play the real game by sending the same key and mouse events a player would.
**No person has played this build yet, and no gamepad was used (there is no gamepad support).** The programs
have fast, steady reactions, so they show that things work and roughly how long fights last. They cannot judge
how the combat feels. That needs your hands.

## Automated checks

| Checks | Result |
|---|---|
| Moves: every attack, chain, cancel, reach, walls | 20/20 |
| Defence: guard, parry, posture, step, red attacks | 19/19 |
| Reactions: flinch, launch, finishers, deflected chains | 19/19 |
| Powers and corruption | 21/21 |
| Camera and lock-on, reduced shake | 11/11 |
| All ten enemy types | 20/20 |
| Gate-Breaker: full fight, and each attack alone | 7/7, 14/14 |
| Rootbound Monarch with the new defence | 5/5 |
| Aetherion squads | 10/10 |
| Skill tree, saving, old saves | 10/10 |
| Model swap, quest marker, Ilyra's line, thrown orbs | 5/5, 4/4, 4/4, 2/2 |
| Full fights: knight, stalker, squad, Sentinel | 15/15, 10/10, 11/11, 9/9 |

Run one section: `godot --headless --path . res://tools/combat/combat_suite.tscn -- --only=defence`
(leave out `--headless` and add `--shots=DIR` for pictures). Use separate runs per section; they can run side by side.

## The rest of the game after the overhaul

| Checks | Result |
|---|---|
| Sanctuary playthrough | 109/109 |
| Vareth m1 / m4 / m5 / save | 25 / 14 / 11 / 5, all pass |
| Vareth m6 (Monarch) | 44/45. "Stagger takes double damage" fails. The test and `MONARCH_V3_REPORT.md` say 2x, the committed Monarch code says 1.5x. He was to be preserved, so neither was changed |
| Continue from a save | pass |
| World: data, UI, people, dialogue, light, travel, keep, old saves | all ten sections pass |
| Aetherion, 15 sections | pass. The Sanctum walk is run with `--no-squads`: the test walker does not fight, and a captain now guards that door |

## Playtest notes

| Situation | What happened |
|---|---|
| Knight, one on one | 6 to 11 s; parry, deflected chains, combos and finisher all come up naturally |
| Stalker (agile) | ambush, two perfect steps, opening after the pounce |
| Two knights and an archer | 20 to 45 s; the program loses about three in ten (see the top of this report); never more than two swing at once |
| Gate-Breaker | about 33 s for a program that reads it well, 0 to 75 health lost. A person will take longer |
| Rootbound Monarch | parried, stepped around, stance broken, finishing blow |
| Aetherion courts | captain with acolyte beaten; Kael lost about 105 over both courts, with health restored between them |
| Wall at Kael's back | the camera comes in to 1.5 m and stays in front of the wall |

### Found by playing, and fixed

- Bosses' blows ignored the guard, the parry and the step.
- A finishing blow could be repeated without end on a boss.
- Enemies stood out of reach and waited for Kael.
- F pressed during a swing was lost. V pressed during a finishing blow was lost.
- Two heavies in a row never gave the second heavy.
- The camera could end up inside a tree by the west wall.
- Enemies were too dark to read; the dust was solid white; the acolyte's orb was a flat disc.
- Archers shot while a knight was mid-swing, so one move could not answer both. Shots now wait their turn.
- One deflected chain nearly broke a knight by itself; it is now a little under half its posture.
- Pine branches could cover Kael; needles near the camera now thin out.
- Falling snow was drawn as grey squares.
- The quest marker and "strikes" messages were drawn over the fight.

### Known limits

- With his back in a corner, the locked camera can show mostly wall.
- Kael's legs do not animate properly: his model has no working leg skeleton. See [MISSING_ASSETS.md](MISSING_ASSETS.md).
- Finishers are two separate animations timed together, not one paired animation.
- Fight difficulty is set by numbers and a program's results. Expect to tune it after you play.

## Performance (RTX 4050 Laptop, one copy running alone)

| Scene | High (Forward+) | Low | Compatibility |
|---|---|---|---|
| Sanctuary average | 9.7 ms | 5.8 ms | 9.1 ms |
| Sanctuary courtyard (heaviest spot) | 15.9 ms | 9.5 ms | 17.1 ms (59 fps) |
| Vareth average | 6.7 ms | not measured | 6.9 ms |
| Aetherion average | 6.3 ms | not measured | 6.0 ms |
| Three-enemy fight, 1920x1080, new effects | 9.8 ms | not measured | 9.7 ms |

Where a figure from before the overhaul exists (Sanctuary in all three modes, Vareth and Aetherion in Compatibility), it is within 0.3 ms.

60 frames a second needs 16.7 ms or less. No weaker machine was available to test.

`media/combat_upgrade.mp4` and `media/combat_before_after.mp4` show the upgrade; `media/combat_highlights.mp4` is from before it. All are test-program play and not tracked by git.
