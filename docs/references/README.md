# Visual Reference Library: The Hollow Crown

This folder holds the art direction for all seven regions. It is used when building or restyling environments, so every region keeps its own architecture, silhouette, palette, light and landmark, and still reads after the colour-ASCII pass.

Only **The Last Sanctuary** is built. The other six regions are direction only, so nothing in them is implemented yet. Canon comes from `docs/world/` (WORLD_BIBLE, REGION_DESIGN, ENVIRONMENT_ART_BIBLE, BOSS_BIBLE, WORLD_MAP). If this library and those docs disagree, the docs win and the disagreement should be flagged.

## Contents

| File | What it is for |
|---|---|
| [01_last_sanctuary.md](01_last_sanctuary.md) | The built region: eight categories, mapped to what is now in the game |
| [sanctuary_details.md](sanctuary_details.md) | The Guardian, the Seven Blades, bell chamber, inscriptions, gates, aqueduct, courtyard, bastions and hospice: what to build and where it lives in code |
| [02_vareth.md](02_vareth.md) | The Kingdom Reclaimed: forest-swallowed civic stone |
| [03_aetherion.md](03_aetherion.md) | The Kingdom Above: observatories and tethered sky ruins |
| [04_ashen_reach.md](04_ashen_reach.md) | The Kingdom of Embers: managed volcano, forge courts |
| [05_drowned_kingdom.md](05_drowned_kingdom.md) | The Sunken Crown: estuary, bell towers, flooded tiers |
| [06_frostbound_expanse.md](06_frostbound_expanse.md) | The Silent Kingdom: buried cairn holds, blue ice |
| [07_hollow_depths.md](07_hollow_depths.md) | The Kingdom Beneath: karst, Crown foundations, the Engine |
| `images/supplied/` | The six reference images the project lead supplied (see below) |
| `images/sanctuary/` | Blender renders of the new monument kit, in-game hero shots and the ASCII preset comparison |

Every region file uses the same ten headings:

1. Landscape
2. Main landmark
3. Ruins
4. Interiors / dungeons
5. Statues and monuments
6. Boss and arena direction
7. Props, interactables and puzzle mechanisms
8. Materials, lighting and atmosphere
9. Settlement and living spaces
10. NPCs and enemy families

Sections 9 and 10 were added in the Phase 3 pass and are drawn only from `docs/world/` (REGION_DESIGN, QUEST_AND_CHARACTER_BIBLE, BOSS_BIBLE). They add no new lore.

## Supplied images and how they are used

| Image | What we take from it | What we do not take |
|---|---|---|
| `ref_hooded_sword_colossus.webp` | Scale relationship: a hooded figure many times the player's height, both hands on a planted sword. Face hidden in the hood. Weathered stone with darker recesses. This drives the Guardian colossus and the founder statues. | Specific costume details or the exact pose silhouette. Ours are robed Order founders with a mantle and peaked hood. |
| `ref_carved_bell_cave.webp` | Bells as architecture: hung from heavy timber, with carved signs and worn stone around them. Light pools under each bell. This drives the Bell Chamber. | The cave setting. Our chamber is a built Order room in the Sunken Archive. |
| `ref_ruined_gothic_cathedral.webp` | Pointed arches, ribbed columns, buttresses, broken roofs open to the sky and light shafts through ruin. This drives the gothic arch, column and buttress GLBs, the Hall of Arrival colonnade and the Sanctum. | Christian iconography. Order insignia are the seven blades. |
| `ref_forest_shrine_hooded_statues.webp` | Hooded stone figures standing in a ring around a shrine, read as dark silhouettes against light and mist; moss and snow sitting on horizontal surfaces only. This drives founders facing the courtyard monument, the snow drifts and the mist sheets. | The forest setting and the shrine's specific form. |
| `ref_cave_pillars_statues_waterfalls.webp` | Monumental carved pillars with base, shaft and capital at overwhelming scale; statues set between pillars; falling water as vertical light. This drives the Order pillar kit (three variants), the bastion and bell arcades and the Sanctum's blade monuments. | Exact pillar ornament and the waterfall cave. Water features are left for Vareth and the Drowned Kingdom. |
| `ref_temple_turtle_concept.png` | How a concept sheet separates landmark, palette and silhouette per panel. It is the layout model for these documents. | Its East-Asian temple architecture is **not** Sanctuary canon. It may inform Aetherion's terraced observatories at most. |

No images were downloaded from the web for this library. Where a file below says "study", it names a public subject (a real place, a style or a period) to look up by hand. Before any outside image is added to `images/`, record its source and licence next to it.

## The ASCII rule (applies to every region)

The game renders the 3D scene at low resolution and then draws it as coloured glyphs (`assets/shaders/full_ascii.gdshader`, unchanged). The default Sanctuary look is now the **SANCTUARY CLEAN** preset; F1 cycles through the others. Anything built for any region must pass these checks:

- **Silhouette first.** Landmarks must be recognisable as a flat shape against what is behind them. Surface detail smaller than about two glyph cells (roughly 0.5 m at mid-distance) disappears.
- **Value groups.** Keep large areas of one value, with one strong contrast at the landmark. Avoid mid-grey on mid-grey.
- **Colour carries meaning.** Glyphs take the surface colour, so use saturated accents sparingly: warm for safety and fire, teal for water, violet for corruption and the Crown.
- **Darkness on purpose.** Black space is fine, but the floor under the player, enemies and interactables must stay above the dark-glyph threshold (about 26% luminance in CLEAN).
- **Text in the world** uses large unshaded letters on a dark recessed panel (`kit.inscription`); at least 60 px Label3D size for anything the player must read.

## Status

- **Built:** the Last Sanctuary.
- **Not built:** Vareth, Aetherion, Ashen Reach, the Drowned Kingdom, the Frostbound Expanse and the Hollow Depths. Nothing in their files is implemented.
