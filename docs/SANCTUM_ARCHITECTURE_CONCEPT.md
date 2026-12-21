# The Guardian's Sanctum: architectural concept (v3)

This document sets out how the Guardian's Sanctum is designed and built. It is the benchmark for the
visual overhaul (`docs/VISUAL_AUDIT_AND_DIRECTION.md`). The v2 pass (`docs/visual_benchmark/`) made
the walls three-dimensional, but in the game it still read as one modular bay repeated around a box
room under flat light. v3 gives the Order of Seven Blades an architecture of its own, designed as a
single building.

## 1. What the references teach

These are the construction principles taken from the references, not their designs.

| Reference | Principle we take | What we do not take |
|---|---|---|
| Dark Souls III, Firelink Shrine | The room tells one story through hierarchy: a ring of seats around one focus. Warm candle pools sit low; the vault stays dark. Romanesque arches with deep, layered voussoirs. | The ring of thrones, the rotunda, the rubble-and-wax look. |
| Lies of P, cathedral | Strong verticals made of clustered pier masses. Light comes from below and the side, on the piers' faces only. The axis leads to one silhouetted statue. A polished, wet-looking floor reflects the warm light. | The Belle Époque detailing, the curtains, the candelabra props. |
| Elden Ring, Leyndell | Roman (round arch, coffers, dome) combined with organic intrusion: one great root breaks through the architecture and hangs into the room. The stone is pale, the atmosphere hazy. | The domes and gold, the Erdtree itself. |
| Bloodborne, Yharnam | Silhouette: many vertical layers, and repeated rhythm broken by variety. | The spires, the Victorian ironwork. |
| God of War, Tyr's Temple | Monumental doorways framed by many receding orders. Each order carries its own ornament. | The Norse knotwork and the gold. |
| Dragon Age: Inquisition | A nave read as tiers: arcade, gallery, clerestory. Backlit lancet windows behind the focal statue. Torches pull the eye along the axis. | The banners and the scaffolding props. |

## 2. Identity: the Sworn Architecture of the Order

The Order built in the shape of its oath: seven founders, seven blades. Every form below derives from
the blade.

1. **The blade arch.** Every opening is a steep lancet (radius 1.6 × the half-span) whose apex comes to a sword point. At the springing, a projecting impost block runs across the jamb like a sword's crossguard. This "crossguard impost" is the Order's signature and appears nowhere else in the game.
2. **The sheathed pier.** Piers are not round Gothic clusters. Each is a square core with chamfered corners, a fuller groove cut down each face (the groove on a blade) and two engaged half-shafts. The capital is a heptagonal "pommel" block.
3. **Sevenfold geometry.** The floor seal, the rose of seven blades on the north wall, the plinths of the trial and the vault boss are all heptagonal.
4. **Roman mass, Gothic line.** The ceiling is one great Roman coffered barrel vault. It spans the hall wall to wall, is pierced by the oculus and is carried on transverse ribs. The walls below it are Gothic: blade lancets in three tiers. The heavy vault over the lifted walls is what makes the Order's buildings feel older and stranger than the Gothic castle above.

## 3. The chamber as one building

```
                 N  (the Oath Screen: triple blade window, rose of seven blades in the lunette)
   +----------------------------------------------------------+
   |  pier | niche bay | pier | tracery | pier | niche | pier |   east and west walls:
   |       ( colossus on its dais, backlit by the window )    |   3 tiers, bays alternate
   |                         oculus                            |   (niche, seven-lancet tracery)
   |   blade plinth ·         · blade plinth                   |
 W door (Ancient Way) ·    seal    · (root breach, east)      |
   |   blade plinth ·         · blade plinth                   |
   |                  processional runner                      |
   |                   ( the Portal of Orders )                 |
   +----------------------------------------------------------+
                 S  (entrance from the archive stair)
```

| Element | Design | Purpose |
|---|---|---|
| Oath Screen (north wall, one piece, 28.4 m) | A triple blade window, 10, 12 and 10 m tall, with cold light behind the glass; the colossus stands silhouetted against it. Above it, in the vault's lunette, a stone rose of seven blades. Stepped buttress-piers flank it, with blind arcading on the wings. | The focal point. The brightest values in the room sit here. |
| Long walls (east and west) | Three tiers. The arcade (0 to 7.5 m) alternates two bay types. The triforium (8 to 10.5 m) is a gallery of small paired blade arches with real darkness behind them. The clerestory (11 to 13.2 m) holds a single small lancet. A cornice runs above. | Gives the hall vertical depth and rhythm. No arch is repeated without variation. |
| Bay type A: candle niche | A deep blade niche. A worn ledge carries the founders' candles, and a standing blade is carved in relief at the back. | Warm light pools at human scale. |
| Bay type B: seven-lancet tracery | Inside the big arch, seven narrow lights of graded height, rising to the centre like a fan of planted swords. | The Order's motif carried in stone, not in a texture. |
| Door bay (west, z = 4) | The niche bay opened into the Ancient Way door, with three receding orders. | Gameplay landmark. |
| Portal of Orders (south) | An 18 m façade around the entrance stair. Five receding orders, each carved differently (roll, chevron of blade points, beads, a plain chamfer, crossguard voussoirs), with a tympanum of seven blades in relief. | The entrance is monumental. It is the first frame the player sees when looking back. |
| Coffered vault | Four bays, each 28.4 × 10 m: a segmental barrel springing at 13.8 m with its crown at 19.6 m. Sunken coffers with rosettes, a heavy transverse rib over each pier, and an oculus ring cut through bay 2. Bay 3 is broken on the east side, where the root breach comes through. | One roof over the whole hall, holding the space together. |
| Floor | Worn limestone. A processional runner of long slabs leads from the stair to the dais. Around the seal, slabs are laid in heptagonal rings; elsewhere they are coursed. A slate border runs along the walls. Some slabs are cracked or sunk, with moss in the joints. The floor has a slight sheen. | Leads the eye along the axis and reflects the warm light. |
| Trial plinths (×7) | Heptagonal moulded plinths. The founder's name is cut into the stone of the face, with no black screen panel. Wax candles cluster on the upper step, and the founder's sword is planted in the top. | Each founder gets a small, warm shrine, not a box with a label. |
| Root breach | Roots of the world above burst through the broken vault bay, pull voussoirs out of place and pour down the east wall to a heap of fallen masonry. Ivy and moss follow the water. | Storytelling: the Sanctum is ancient and the world is taking it back. The axis Ilyra tends stays clean. |

## 4. Materials

| Material | Use | Treatment |
|---|---|---|
| `sv_lime` (warm pale limestone) | Mouldings, ribs, tracery, voussoirs | Baked ambient occlusion and edge wear. Soot above candle niches. |
| `sv_ashlar` (mid limestone, coursed) | Wall fields, coffers | Ashlar coursing from the shader; damp at the base. |
| `sv_lime_dark` (aged limestone) | Plinths, bases, the floor runner | Darker, polished by feet. |
| `sv_slate` | Bands, the floor border, the seal field, the dark behind the triforium | Cool counterweight. |
| `sv_floor` | Paving | Megascans flagstone/ashlar textures, roughness lowered to about 0.55 for the sheen. |
| Bronze | Only the seal, the brazier bowls, the sword guards and the oculus ring | Kept scarce. No gold. |
| Window glass | The north triple window and the clerestory lancets | A dim, cold emissive behind real recesses. Nothing else glows. |
| Megascans | Roots (`ancient_temple_jungle_roots`), ivy, moss, fallen rubble | Supporting only. The architecture is modelled. |

## 5. Lighting composition

1. **The cold key (focal).** Light from the north window falls on the colossus's back and throws long shafts through the volumetric fog. The oculus shaft falls on the seal. These are the brightest values in the room.
2. **Warm human light.** Candle clusters on the seven plinths, the niche candles and the two dais braziers. These are low, warm pools on the floor and the lower wall.
3. **Darkness has a place.** The vault crown, the triforium galleries and the corners fall into darkness. Rib edges catch a little light.
4. **Haze.** A fog volume fills the hall to give it depth. The far end reads cooler and softer than the near end.
5. **No even fill.** The hall's ambient light is cut to a low, neutral level, so form comes from directional light.

## 6. Budgets

- **Architecture:** about 350k triangles in total. Large pieces are single meshes.
- **Lights:** at most about 20 in the hall, with shadows only on the north key light.
- **Frame time:** at most 2.5 ms more than the old hall at the same `perf.tscn` spot.

## 7. Implementation map

- Builder: `tools/blender/build_sanctum_v3.py`. It reuses the v2 helpers and writes `sv3_*.glb`.
- Godot: `sanctum.gd`. The `V3()` path replaces the v2 dressing; `--no-sanctum-v3` falls back to v2 and `--no-sanctum-v2` to the original hall.
- Gameplay is unchanged: pillar interactions, the seal, Ilyra, the trial wisps, the lift, the Ancient Way door and tunnel, the portal stair and the waystone.

## 8. v4: the identity pass

v3 stays the baseline. v4 builds the symbolism of the Seven Blades into the construction itself.
It is built by `tools/blender/build_sanctum_v4.py`; `--no-sanctum-v4` shows v3.

- **Seven founder piers** (`sv4_founder_0..6`). The vault ribs land on six of the structural piers plus the south pier. Each one carries a carved swordmaster holding a stone blade, standing on a podium with the founder's name cut into it. No two are alike:

  | Founder | Pose | Canopy | Shaft | Capital |
  |---|---|---|---|---|
  | Arden | Blade planted | Pointed | Fluted | Heptagonal pommel |
  | Tamsin | Salute | Trefoil | Spiral | Crown of blade points |
  | Hesk | Hooded, blade planted | Gable | Banded | Volutes |
  | Orrel | Kneeling | Round | Chevron | Cushion |
  | Corvane | Salute | Crocketed | Octagonal | Fan of seven blades |
  | Liss | Bare-headed, blade planted | Ogee | Clustered | Leaf |
  | The Seventh | Defaced: robe and a hacked stump, blade snapped, upper half at the feet | Hacked away | Ancient repair: iron straps, re-set darker blocks, a crack | Sheared |

  Each founder stands behind their own trial plinth.
- **Trial plinths** (`sv4_plinth`). They become altars with an offering fire. The swords no longer stand on them: each founder's blade is held by their statue and inlaid in the floor beneath their plinth (`sv4_inlays`), with the pommel at the medallion and the point toward the pier. The Seventh's inlay is broken.
- **Shrine** (`sv4_shrine`):
  - a three-tier heptagonal platform under the colossus;
  - carved inscription strokes on the risers, with the oath cut into the middle riser;
  - candles crowding the top tier, two heptagonal lampstands, and two kneeling swordmasters facing the Guardian;
  - the Oath Arch behind the colossus, with seven stone blades hanging on iron from its intrados, graded from the centre.

  The oculus light falls on the shrine.
- **Floor medallion** (`sv4_medallion`), sevenfold:
  - an inscription band in a slate ring;
  - seven sectors, each with a founder's mark in bronze. One sector is cracked, missing a shard and pinned with iron butterfly cramps (an ancient repair).
  - a sunken channel with a bronze lip;
  - a raised ring crossed by seven bronze rays, the seventh broken;
  - the heptagonal seal with a seven-point star and seven sockets.
- **Reliefs.** The four niche bays each carry a carved scene in place of the repeated blade:

  | Bay | Scene |
  |---|---|
  | East 1 | The oath: seven salute |
  | East 3 | The sealing: figures round the seal |
  | West 2 | The vigil: six kneel round a flame |
  | South | The Seventh: six stand together, one walks away, a broken blade left behind |
- **Bay variation.** Each bay has its own arch ratio (1.35 to 1.75), impost (crossguard or block and roll), voussoirs (two-tone or plain) and hood.
- **Ceiling.** Heptafoil rosettes in the coffers of three bays. A hanging heptagonal keystone carved with blades on every rib. A ring of seven stone blades around the oculus.

**Performance** (`perf.tscn`, Sanctum spot, this machine):

| Stage | ms per frame | fps |
|---|---|---|
| v3 | 11.4 | |
| v4 before light clean-up | 11.6 | |
| v4 | 11.1 | about 90 |
| Original hall | 8.2 | |

The light clean-up: answered-pillar lights are hidden until lit, the 26 m cold fill light is dropped, the brazier shadow is dropped, and candle light ranges are shorter.

Profiling switches: `--sanctum-hide=<prefix>`, `--sanctum-no-omni`, `--sanctum-no-fogvol` and `--sanctum-no-keyshadow`. No single piece family dominates. All the new architecture together costs about 2 ms and the small lights about 0.5 ms.
