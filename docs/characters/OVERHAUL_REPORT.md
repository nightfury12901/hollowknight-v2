# Character, boss and creature overhaul: what was built

25 December 2026. Pictures: `docs/characters/overhaul_review/`. Everything is original work made by `tools/blender/people/`
on the skeletons the game already used, so clips, hit windows, bosses' mechanics, saves and quests are unchanged.
Villagers and story characters were not touched.

## Kael
- New face (older, scarred, natural brows), tied-back hair, a new outfit with one heavy shoulder, less gold and more worn steel.
- Varynth: old steel with cut runes, dark until the fragment wakes. A real scabbard on the left hip; he draws and sheathes it.
- Corruption in four steps (normal, subtle, strong, near-possession) on arm, neck, chest, eyes and blade.

## Bosses
| Boss | Change | Kept |
|---|---|---|
| Corrupted Sentinel | gate-tower helm with its left half torn open to the light, broader breast, a broken wrought ring with six swords standing out of it (the ones he throws), iron-coloured axe | rig, attacks, chains |
| Gate-Breaker | boar's head in an iron muzzle, long tusks, the portcullis as a breastplate, oak gate leaf on one shoulder, chains | maul, hands, clips |
| Rootbound Monarch | v3's stone body and masonry stay; a second skin adds a carved king's face, root beard and horns, thin broken crown, caged heart, taloned hand | v3 model, clips, fight |

## The sky dragon (the Astral Warden)
Ivory, silver and deep blue, a broken ring of horn over the brow, half a collar. 72,000 triangles, 17 clips: Idle, Rest, Wake,
Unfold, Fold, Walk, Fly, Glide, TakeOff, Land, Roar, Bite, TailSweep, Breath, Hurt, Stagger, Death. It flies in, lands, watches Kael
and leaves at the three old Warden sightings, and circles the Astral Crown, where it lands and roars once.
**There is no fight.** The attack, hurt and death clips exist but nothing in the game plays them yet.

## Enemies and wildlife
Knight: pointed visor, roots through the split helm. Archer: ice crown, half-mask, no hood. Captain: crowned tower helm and halo.
Oath-Broken: one curled horn, the other snapped. Poacher: trapper's hat, trophies. Shade, Pale Wraith, Root Husk, Blightcaller and
Hollow Acolyte are new designs. Stalker: skull and open ribs. Blightmaw: tusks, extra eyes, spined back. Thornbound: hollow
trunk for a face. Oathbreaker: a broken arch on its back. Stag, deer and Spore Moth: new anatomy, antlers, wings.
The Oathbreaker's old blow lifted both feet off the floor; the lower foot is now held down (`foe.gd`, `_plant`).

## Going back
| Flag | Brings back |
|---|---|
| `--cast1` | the earlier enemies, bosses, wildlife and bare Monarch v3 |
| `--old-warden` | the walking Warden |
| `--kael4`, `--kael3`, `--old-kael`, `--old-sword` | earlier Kaels and swords |

Old models are still in place. Changed scripts were first copied to `../_backup_before_creature_overhaul/`.

## Left open
- Four-legged creatures still move on clips made in code. They read well at play distance; hand-made ones would be better.
- Oath-Broken, Thornbound and Oathbreaker changed least.
- `assets/characters/cast` is large (about 2.5 GB with re-extracted textures). Decide what to track before any commit.
