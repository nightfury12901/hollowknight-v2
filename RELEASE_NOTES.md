# The Hollow Crown 0.9.1, 1 January 2027

- Stops of about a second: enemies and bosses are now loaded before you reach them (`scripts/world/ahead.gd`, `--no-ahead` to switch off; the list is made by `tools/world/ahead_list.tscn` and `ahead_join.py`, run them again when a squad or boss gets a new body). The engine's own pipeline cache is switched off, because writing it stopped the game for 1 to 1.7 s each time; the graphics driver keeps one of its own.
- In a 45 s walk through the Sanctuary: 1.3 to 5.8 s stood still before (three runs), 0.4 and 0.5 s after (two runs, longest 0.18 s). Start of the Sentinel: 0.84 s before, 0.11 s after.
- The mouse works in the Journal and in conversations.
- C is shadow travel: Kael sinks into the ground and comes up behind the nearest or locked foe; with a direction he runs that way instead. Nothing blocks him or touches him on the way, so it also gets him out of corners. `scripts/combat/shadow_travel.gd`, `--old-dodge` for the old step.
- A good parry throws its owner open, every boss and every enemy, in the middle of a string too: 1.6 s on Balanced, 2 s on Story. On Hard it is as it was (last blow of a string, 0.8 s). `--old-parry` for the old rule.
- The Sentinel, the first boss, is easier and ends the tutorial: his blows cost a quarter less, he stands open 0.4 s longer, and he takes longer over his blows until one gold blow has been parried and one red one left in time. A last card closes the lessons when he falls. Not on Hard.
- Q answers in the middle of Kael's own swing (not on Hard); before, he was hit.
- A new start screen: the giant's sword over the Sanctuary.
- The readme gives the true memory use: about 10 GB asked for, not 2.

# The Hollow Crown 0.9.0, 1 January 2027

A test copy for Windows, 64-bit. Not the finished game.

## In it
- Seven lands and the whole story, chapters 1 to 9, with three endings.
- Every boss fight, from the Gate-Breaker to the last ones.
- Music in every land, and recorded sounds for blows, steps, voices and weather.

## New since the last push
- The Frostbound Expanse and the Hollow Depths, with chapters 6 to 9.
- New bodies for Ilyra, the Oath-Broken, Queen Maris, the Ashen Tyrant, the Memory Warden and the Hollow King. Aera and Ravenyth are new.
- A circle with the key to press over Kael: gold to parry (Q), red to dodge (C). Each new power is explained when it comes.
- Full screen, and a picture quality chosen from the graphics card.
- The stone giant over the Sanctuary.

## Not in it
Spoken voices, gamepad support, other languages. Known faults: `docs/release/KNOWN_ISSUES.txt`.
