# Character production report

25 December 2026. Nothing is committed or pushed.

## What changed
- **Kael** has a new body, outfit, hair and sword (Varynth). Same controls, attacks, timings and camera.
- **Fifteen named people** and **Guardian Ilyra** each have their own face, build and clothes.
- **Eighteen townspeople** replace seven repeated ones. Neighbours are never the same person.
- **Seventeen kinds of enemy and one deer** have new textured bodies. The ten people-shaped ones have proper sword, bow or staff clips; beasts keep their own rigs and clips.
- **The Corrupted Sentinel** is now a stone and iron gatekeeper. **The Astral Warden** has a new body on its old walk.
- **The Rootbound Monarch** was left alone.

## Faults found on the way, now fixed
| Fault | Fix |
|---|---|
| Cloaks stood up like a board when the wearer bent: 60% of the cloth followed no bone | weights corrected in `wardrobe.py`; the builder now reports any loose cloth |
| Several enemies stared at the ground | heads now level out toward Kael |
| The Sentinel's halo sat in front of its face and its eyes behind its head (older fault) | both moved |
| People turned almost black in shade | `cast_look.gd` sets how their materials take light |
| Kael's hair shone grey and its shadow looked like soot on his face | new hair material, no fringe shadow |
| Scavenger Shades were still made of cylinders and boxes | new model |
| The Astral Warden could not be seen at any of its three appearances: it walked under the clouds, on a hidden peak and behind an arcade (older fault) | three new walks in plain view; it waits until Kael looks its way, for up to 45 seconds |
| Now and then Kael ran on the spot on flat ground, held by a seam in the terrain (older fault) | the game notices and lifts Kael clear (`_free_from_seam`) |

## Tests
All run on the finished build, without a window, by scripts that press the real keys.

| Check | Result |
|---|---|
| Combat suite, 12 sections | 157 of 157 |
| Sanctuary playthrough, with and without Aetherion | 109 of 109, twice |
| Vareth sections m1, m4, m5 and save | 55 of 55 |
| Vareth m6 (Monarch) | 44 of 45, or 43 on some runs; the misses are "stagger takes double damage" and sometimes "overextends after the sweep" |
| Aetherion, all 15 sections | all pass, with `--no-squads` |
| Continue from a save | 4 of 4 |
| Scripts load | no errors |

The Monarch misses are older than this work and also happen with `--old-cast`. The picture check was done by eye: every character in the
showcase, the people where they stand, each enemy in a fight. The Compatibility renderer was checked with six characters in the showcase only.

## Speed
Same laptop, 1280x720, average over the test spots, Vareth and Sanctuary measured before the Scavenger Shade and the last two fixes:

| Region | New cast | Old cast |
|---|---|---|
| Vareth, 11 spots | 6.74 ms | 6.71 ms |
| Sanctuary, 5 spots | 9.76 ms | 9.75 ms |
| Aetherion, 10 spots (measured last) | 6.20 ms | 6.26 ms |

The heaviest spot is the courtyard at 15.7 ms with either cast.

## Look at them
- All characters: `Godot --path . res://scenes/showcase/character_showcase.tscn`. Left and right change character, up and down change group, 1 to 6 change view, Tab changes animation, L shows the whole group beside Kael.
- Pictures from the game: `docs/characters/ingame/`. From the showcase: `docs/characters/showcase/`.
- To retake them: `tools/combat/cast_scenes.tscn` (people where they stand) and `tools/combat/foe_shots.tscn` (fights).

## Going back
| Flag | Brings back |
|---|---|
| `--old-cast` | every earlier person, enemy, Sentinel, Warden and moth |
| `--kael3`, `--old-kael` | earlier Kaels |
| `--old-sword` | the earlier sword |

No old model was deleted. A full copy from before this pass is in `../_backup_before_character_pass2/`.

## Known limits
- The Astral Warden can be seen walking, but there is no fight with it yet.
- Joric still has ten fingers; the story says eight.
- Beards look stringy from very close.
- A full play-through by a person has not been done; the checks are scripted.
- The Sentinel's skirt and cloak follow the hips and chest; they do not swing by themselves.
- The new files are large: 1.6 GB in `assets/characters/cast/`. About half of that is textures the engine unpacks again on import. Decide what to track before the next commit.

## Asset requests
None are needed. Everything was made here or comes from CC0 packs you already have. These would help, in this order:

| Wanted | Why | Format | Budget | Rigged | Licence | Search for |
|---|---|---|---|---|---|---|
| Four-legged animal animation set (wolf or stag: walk, trot, run, attack, death) | the stag, deer, stalker and blightmaw still use clips made in code | FBX or GLB, 30 fps | any | yes | CC0 or CC-BY | "quadruped animation pack CC0", "Quaternius animals" |
| Beard and hair card textures | better close-ups in conversations | PNG with alpha, 2K or 4K | none | no | CC0 or CC-BY | "hair cards texture CC0" |
| Bow and spear animation set | the archer and spear bearers use adapted sword and spell clips | FBX or GLB, humanoid | any | yes | CC0 | "archer animation pack CC0" |
