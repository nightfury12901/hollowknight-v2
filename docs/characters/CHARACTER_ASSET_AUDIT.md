# Character asset audit

Every character in the game, before and after this pass. Numbers were read from the files by the engine on 25 December 2026.
Triangle counts are the full model; Godot swaps in lighter versions with distance.

## Player

| | Before this pass | Now |
|---|---|---|
| Model | `assets/characters/kael_v3/kael_v3.glb` | `assets/characters/kael_v4/kael_v4.glb` |
| Triangles | 89,636 | 138,845 |
| Bones, clips | 70, 42 | 70, 42 |
| Textures | 4096 outfit, 2048 skin | the same sizes, repainted: engraved plate, stitched leather, worn edges |
| Problems found | plain armour, generic hair, sword with no design of its own | rebuilt; new sword Varynth |
| Priority | Highest | done |

## Bosses, enemies and wildlife

| Character | Type | Region | Was | Problem | Now | Triangles | Bones | Clips | Texture | Priority |
|---|---|---|---|---|---|---|---|---|---|---|
| Hollowed Knight | Enemy, light | Sanctuary | 14,534 tris | Smooth untextured blocks; same body as the captain | Armoured corpse of the Order: closed helm, kite shield with the Seven Blades, torn red tabard | 57,514 | 53 | 10 | 2048 | Medium |
| Frostbound Archer | Enemy, ranged | Sanctuary | 14,906 tris | Untextured; bow did not bend | Hooded, ice through the shoulder, quiver; the string is a bone and draws | 49,704 | 58 | 10 | 2048 | Medium |
| Pale Wraith | Enemy, agile | Sanctuary | 14,972 tris | Untextured sheet shape | Shroud cut into strips, clawed hands, broken halo, no feet | 47,721 | 57 | 9 | 2048 | Medium |
| Oathbreaker Sentinel | Enemy, elite | Sanctuary | 10,692 tris | Untextured blocks | Stone golem of gate masonry | 31,382 | 18 | 9 | 2048 | High |
| Oath-Broken | Enemy, elite pair | Sanctuary | 536 tris | 536 triangles | Heavy black plate, horned helm, light growing out of the back | 69,925 | 57 | 7 | 2048 | High |
| Scavenger Shade | Enemy, light | Sanctuary | primitives | Cylinders, spheres and a box | A looter with nothing in the hood, wearing odd plates from several suits | 49,674 | 57 | 7 | 2048 | Medium |
| Rootbound Stalker | Enemy, beast | Vareth | 10,704 tris | Untextured, tube legs | Bark-hided hunting beast on its own four-legged rig | 44,498 | 21 | 10 | 2048 | Medium |
| Blightmaw | Enemy, beast | Vareth | 14,172 tris | Untextured, no mouth interior | Broad, low, jaw that opens | 41,448 | 21 | 11 | 2048 | High |
| Thornbound | Enemy, large | Vareth | 13,435 tris | Untextured | Four-metre forest guardian: trunk body, antlers of root, moss | 46,383 | 18 | 9 | 2048 | High |
| Blightcaller | Enemy, caster | Vareth | 17,689 tris | Untextured | Antlered hood, moss mantle, lit staff | 50,654 | 57 | 9 | 2048 | Medium |
| Root Husk | Enemy, common | Vareth | 1,060 tris | 1,060 triangles | A drowned-looking worker, bark skin, crown of roots, stoop | 30,234 | 53 | 8 | 2048 | Medium |
| Poacher | Enemy, human | Vareth | 514 tris | 514 triangles | Living man: hood, hooked knife, no corruption | 53,236 | 57 | 8 | 2048 | Medium |
| Briar Stag | Mini-boss | Vareth | 580 tris | 580 triangles | Muscled stag with briar antlers | 35,952 | 14 | 7 | 2048 | High |
| Spore Moth swarm | Enemy, aerial | Vareth | primitives | Nine capsules with square wings | Furred body, eyed wings, lit belly that still warns of the burst | 5,844 each | code | code | 512 | Medium |
| Hollow Acolyte | Enemy, caster | Aetherion | 18,936 tris | Untextured | Robes over nothing: empty hood, broken armillary ring, scythe | 44,380 | 57 | 10 | 2048 | Medium |
| Oathbound Captain | Enemy, elite | Aetherion | 19,030 tris | Untextured; read as the knight again | Blue and gold plate, winged helm, star cape | 69,657 | 57 | 12 | 2048 | High |
| Gate-Breaker | Mini-boss | Sanctuary | 23,848 tris | Untextured | Hunched brute in broken gate iron | 42,440 | 18 | 13 | 2048 | High |
| The Corrupted Sentinel | Main boss | Sanctuary | 44,999 tris | A scanned samurai: well made, wrong world. Halo sat before the face, eyes behind the head | Gatehouse in iron and stone, broken tower shield for a shoulder, barred helm | 56,993 | 19 | code | 2048 | Highest |
| Rootbound Monarch | Main boss | Vareth | 62,636 tris | None that call for a rebuild | Kept untouched, as instructed | 62,636 | code | 13 | yes | Highest |
| The Astral Warden | Main boss | Aetherion | 7,488 tris | Smooth primitives, 7,488 triangles | Same four legs and ring head; plated stone keel, gold ribs, orbital arcs, lens | 117,012 | code | code | 2048 | Highest |
| Deer | Wildlife | Vareth | 404 tris | 404 triangles | Modelled deer | 19,120 | 14 | 5 | 2048 | Low |
| Guardian Ilyra | Named NPC | Sanctuary | 756 tris | 756 triangles | Three-metre stone and gold guardian, halo, spear | 74,437 | 57 | 6 | 2048 | High |

`code` means the parts are moved by script, as before. The Monarch's own rig and clips are unchanged.

## Named people

Before: 18 bones, no textures, no fingers, one body shape in different colours. Now each has their own face, build, age, hair and outfit, 53 or 57 bones with fingers, and 7 clips.

| Name | Region | Before | Now | Height | Priority |
|---|---|---|---|---|---|
| Joric Fen | Sanctuary | 38,894 | 71,548 | 1.80 m | High |
| Nera Vale | Vareth | 37,896 | 57,778 | 1.75 m | High |
| Hollis Brack | Vareth | 34,378 | 46,603 | 1.80 m | High |
| Mother Aune | Vareth | 32,910 | 50,895 | 1.61 m | High |
| Sefa Rook | Vareth | 34,585 | 59,250 | 1.82 m | High |
| Dov Marren | Vareth | 32,394 | 61,456 | 1.75 m | High |
| Old Ketter | Vareth | 38,180 | 59,718 | 1.67 m | High |
| Wren Tallow | Vareth | 32,392 | 46,833 | 1.69 m | High |
| Ama Fennick | Vareth | 35,702 | 43,969 | 1.53 m | High |
| Tobin | Vareth | 33,070 | 67,652 | 1.82 m | High |
| Orin Pell | Aetherion | 34,409 | 71,914 | 1.80 m | High |
| Halden | Aetherion | 40,661 | 64,971 | 1.82 m | High |
| Ione | Aetherion | 31,244 | 51,661 | 1.72 m | High |
| Perrin | Aetherion | 34,675 | 54,834 | 1.70 m | High |
| Cass | Aetherion | 30,427 | 50,645 | 1.82 m | High |

## Townspeople

Before: 7 models, repeated. Now 18, and a crowd takes turns through the versions, so neighbours differ.

| Set | Region | Versions | Triangles |
|---|---|---|---|
| Woodworkers | Vareth | 3 | 49,863, 31,960, 33,169 |
| Weavers | Vareth | 3 | 41,855, 44,083, 43,784 |
| Sweepers | Vareth | 2 | 32,511, 39,523 |
| Children | Vareth | 2 | 32,290, 45,314 |
| Scholars | Aetherion | 3 | 45,975, 46,562, 50,286 |
| Observatory keepers | Aetherion | 2 | 47,194, 52,670 |
| Lift and dock crew | Aetherion | 3 | 37,025, 36,447, 32,994 |

## Files

- New models: `assets/characters/cast/`. Blender files: `assets/blender_sources/cast/`.
- Old models are all still there: `assets/characters/people/`, `enemies/`, `sanctuary/`, `vareth/`. Start the game with `--old-cast` to see them.
- No model needs a purchased or downloaded asset. See the production report for optional ones.
