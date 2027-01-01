# Final game audit, 1 January 2027

"Passed" means the test was run on this date with the present files and its output was read. Tests are played by a test player through the keys and mouse. Nobody but the owner has played the game by hand.

## What is in the game

| Part | State |
|---|---|
| Seven regions | Sanctuary, Vareth, Aetherion, Ashen Reach, Drowned Kingdom, Frostbound Expanse, Hollow Depths: all can be walked and finished |
| Story | Chapters 1 to 9, 55 full scenes, about 29 minutes. See `docs/CUTSCENE_INDEX.md` |
| Endings | Three, with credits, and play goes on afterwards. See `docs/ENDING_FLOW.md` |
| Boss fights | Gate-Breaker, Sentinel, Oath-Broken, Ilyra, Monarch, Vaelthar, Tyrant, Sovereign, Memory Warden, Aera, Hollow King, First Kael |
| Sound | Recorded effects (97 sounds, 196 takes) and music in every land. No spoken voices yet |
| Windows build | 0.9.0, a test copy. Tried on this computer only |

## Passed today

| Area | Result |
|---|---|
| Sanctuary playthrough | 116 of 116 |
| Continue after saving | All |
| Vareth | 25, 14, 11, 52, 9 and 5 of the same |
| Aetherion | 101 of 101 |
| Frostbound, Depths, Drowned, Ashen, by region | All of the 514 checks in 64 tests, crowd at the stair 6 of 6 |
| Every scene in chapters 1 to 9 starts, ends and gives control back | All |
| Player combat: moves, defence, reactions, arts, camera, skills, upgrades, kit | 20, 20, 19, 21, 11, 10, 17, 28 of the same |
| Every enemy type spawns, attacks and dies; enemy groups | All |
| Full-health fights: Gate-Breaker, Sentinel, Oath-Broken, Ilyra, Tyrant, Sovereign, Memory Warden, Hollow King, First Kael | All won by the test player |
| Vaelthar | 24 of 24 on the second run. On the first run the player won before four moves had been seen |
| Rootbound Monarch, whole fight to the choice | Finished, no deaths, stance broken twice |
| Camera on foot in five regions | One jump, 1.06 m, in Aetherion |

## Found and fixed today
1. Knocked off the First Kael's island, the player fell for ever. He now stays on the island, and any second fall in a row puts him on firm ground.
2. A script error when the First Kael called the bout off.
3. The Monarch's basin stopped the game for up to 1.5 seconds. It is now made a little at a time; the longest stop is about 0.14 seconds.
4. The first view in the Hollow Depths was nearly black from thick fog. The whole city can be seen now.
5. From the island, the citadel was a flat pale shape. It is stone again.

Fixed just before: the door to the Last Hall stayed shut until reloading; no enemies after Continue in the last four regions; a sluice nobody could reach; missing bridge arches; an enemy group falling off a ledge.

## Speed, 1280x720, High

| Region | Normal renderer, average | Compatibility, average |
|---|---|---|
| Sanctuary | 99 fps | 99 fps, 45 at the start |
| Vareth | 144 | 143 |
| Aetherion | 154 (31 Dec) | 133 (31 Dec) |
| Ashen Reach | 79 (31 Dec) | 67 |
| Drowned Kingdom | 73 (31 Dec) | 62 (31 Dec) |
| Frostbound | 80 | 72 |
| Hollow Depths | 80 | 70 |

Measured on this computer only. It uses about 2.1 GB of memory and 2.7 GB of video memory, and loads in about 22 seconds.

## Not tested, or known
- One unbroken playthrough from the first region to the last. That is the recording.
- Any other computer, above all an ordinary laptop with little video memory.
- The Compatibility renderer was measured and looked at in stills; fights were not played in it. It prints one harmless message about fog.
- The last blow on the Hollow King with the player speaking his name.
- One old check of the Monarch's stance fails because its test player is too timid; the full fight breaks the stance.
- The old Monarch behind `--monarch-v1` does not pass its old test. It is only a rollback.
