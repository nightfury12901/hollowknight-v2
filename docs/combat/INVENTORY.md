# Combat: what existed, what was kept, what changed

Taken before the overhaul (2026-12-24). The files as they were are in `../_backup_before_combat_overhaul/`.

| System before | Decision | Now |
|---|---|---|
| Kael's sword (`kael_combat.gd`, 3 lights, 2 heavies, one charge) | improved in place | 18 sword moves as data in `attack_data.gd`, buffering, cancels, moving hitbox along the blade |
| Guard and parry | improved | posture, deflecting whole chains, tap to parry, mashing punished |
| **Bosses' blows** went straight to Kael's health; block, parry and perfect dodge never applied to them | **fixed** | every blow goes through `sanctuary_game.boss_blow()` and `kael_combat.receive_attack()` |
| Dodge | reworked | Shadow Step: four directions, 0.28 s safe window, slow time on a late dodge, passing through red attacks |
| Lock-on | improved | switching, line of sight, distance, death of the target |
| Eight enemy types (`foe.gd`, `enemy_data.gd`) | kept, extended | poise, flinch and answer, launch, knockdown, guard break, delayed blows; two new types |
| Enemies waited out of reach for Kael to come | **fixed** | the one whose turn it is walks in |
| Severance (V) | kept, renamed Hollow Release | adds halved costs and the "Hollow Answers" upgrade |
| Void Slash, Shadow Burst | reworked | Severing Wave and Shadow Burst; Umbral Grasp is new; all cost Umbra and feed the fragment |
| Corruption 0 to 100, possession, endings | kept untouched | combat can add to it (never past 95) and reads it for power and looks |
| Rootbound Monarch v3 | **kept** | its attacks, phases, climb, yield and choice are the same; its blows can now be blocked, parried or dodged, and its stance can be broken in the ground phases |
| Corrupted Sentinel | **kept** | the same two connections |
| Older single enemies (shades, husk, stag, moth, poacher, Oath-Broken, Ilyra) | kept | the same two connections |
| Techniques by level | replaced by the skill tree | old saves keep what they had |
| Saves | same version | new state is stored as flags |
| Sound | not worked on, as asked | new moves reuse the existing sound names |
