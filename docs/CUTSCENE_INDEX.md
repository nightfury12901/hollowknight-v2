# Cutscene index

Every full scene, in the order of the story. Each one lives in `scripts/story/chapterN.gd` under the name given here. Seconds are as measured by the test player.
All can be skipped with Esc. The boss fights also have an entrance and a finish of their own, in their fight scripts.

Checked on 1 January 2027: every scene below was run from start to end without a window; each started, ended, gave control back, and was not shown twice. Chapters 6 to 9 were also looked at as still pictures; the earlier chapters were looked at when they were built.

## Chapter 1

| Scene | What happens | Seconds |
|---|---|---|
| `opening` | Kael climbs out of the snow | 32 |
| `meet_gatebreaker` | The Gate-Breaker comes through its gate | 8 |
| `ilyra` | Ilyra asks what he promised | 22 |
| `promise` | The Last Night, as far as he can remember it | 20 |
| `leaving` | Leaving the Sanctuary | 28 |
| `water` | The fountain runs | 12 |
| `candles` | The grave in the woods | 12 |

## Chapter 2

| Scene | What happens | Seconds |
|---|---|---|
| `bread` | Sefa shares bread | 16 |
| `canopy_woman` | She stands at the far end of the span, her back to them | 6 |
| `wrist` | The plank gives way, and a hand catches him | 16 |
| `wall` | They sit with their legs over the edge | 14 |
| `meet_monarch` | The Rootbound Monarch wakes | 12 |
| `core_offer` | What he chose (the heart given back). "Well done." | 10 |
| `core_sever` | What he chose (the heart cut). "Well done." | 10 |
| `vareth_leaving` | The last post, and half a loaf | 25 |

## Chapter 3

| Scene | What happens | Seconds |
|---|---|---|
| `above_cloud` | Above the cloud | 16 |
| `throne` | A chair in the great rings, and Kael in it | 22 |
| `the_man` | A tired man seen from behind, and what he could not go on carrying | 25 |
| `warden_end` | Vaelthar falls | 25 |
| `starfall` | Starfall | 10 |
| `drawing` | Ione's drawing | 30 |

## Chapter 4

| Scene | What happens | Seconds |
|---|---|---|
| `sorn_asks` | "How many did you bring out?" | 36 |
| `bexa_join` | Bexa joins the blade | 28 |
| `smiling` | The burned, smiling. "You were so brave." | 19 |
| `meet_tyrant` | The Tyrant walks in through the smoke | 41 |
| `tyrant_end` | Sorn kneels: finish him or spare him | 32 |
| `sorn_given` | Sorn spared: "Put it by the door. There's room." | 14 |
| `sorn_left` | Sorn left: "You're a cruel boy." | 11 |
| `ember_edge` | Ember Edge | 25 |
| `name_cutting` | Names cut in the floor | 28 |

## Chapter 5

| Scene | What happens | Seconds |
|---|---|---|
| `lantern_night` | The night of the lanterns | 40 |
| `second_time` | The second time under | 26 |
| `queens_mercy` | The Queen's mercy | 40 |
| `bargain` | The bargain over the pages | 68 |
| `meet_maris` | Queen Maris | 28 |
| `maris_end` | The dance stops | 64 |
| `undertow` | Undertow | 27 |

## Chapter 6

| Scene | What happens | Seconds |
|---|---|---|
| `night_one` | The Last Night, first part | 33 |
| `wrong_road` | The voice points the wrong way | 13 |
| `night_two` | The Last Night, second part | 40 |
| `meet_memory_warden` | The Memory Warden | 25 |
| `night_three` | The Last Night, whole | 51 |
| `aera_lake` | The white lake | 73 |
| `her_name` | He says her name | 74 |
| `echo_given` | Echo | 21 |

## Chapter 7

| Scene | What happens | Seconds |
|---|---|---|
| `going_down` | Under the seal | 50 |
| `seven_lights` | The seven lights | 29 |
| `meet_hollow_king` | The Hollow King | 37 |
| `empty_seat` | The empty seat | 35 |

## Chapter 8

| Scene | What happens | Seconds |
|---|---|---|
| `there_he_is` | The first Kael: "There he is." | 11 |
| `washing_line` | After the credits of the true ending: the island | 9 |

## Chapter 9

| Scene | What happens | Seconds |
|---|---|---|
| `end_guardian` | Ending 1: he sits | 71 |
| `end_broken` | Ending 2: he strikes | 22 |
| `end_stair_empty` | Ending 2: the stair | 36 |
| `end_hollow` | Ending 3: he cuts the lines | 87 |
| `end_daylight` | Ending 3: daylight | 68 |
| `end_last` | Ending 3: the last scene | 54 |

About 29 minutes in all.

To look at one: `godot --path . res://tools/story/story_lab.tscn -- --cinematics --story --do=<name>`
