# World Map and Connections

**Status:** Proposed geography. The two supplied images are broad references: the Eldria map suggests an annotated parchment map, coast labels and a north compass; the concept sheet suggests legible regional silhouettes and distinct visual panels. Their labels and spatial arrangements are not carried over as canon.

## Schematic map (north up)

```text
                                  FROZEN SEA
       Dreadspire Mts       FROSTBOUND EXPANSE                 SEA OF STORMS
             ╲       [Frostmere]──High Pass──[AETHERION]──Silverspine Range
              ╲             ╲                 │               ╲
 WESTERN       [VARETH]──[LAST SANCTUARY]──Crown Road──[HOLLOW DEPTHS]
 FOREST &             ╲          │  ╲              │              │
 HOLDS             [Solenar basin]──[ASHEN REACH]  ╲──deep shafts──┘
       ENDLESS SEA       │             │
   Shattered Coast──[DROWNED KINGDOM]──Ember coast──BURNING SEA
```

This is a topology diagram, not to scale. The central basin is an upland watershed, not an empire-sized empty plain. Vareth occupies the western rain shadow's wooded highlands; Ashen Reach sits at a southern volcanic arc; the Drowned Kingdom occupies a lower coastal delta west of the volcanic coast. The Hollow Depths are a multi-level underground network beneath the central/eastern ranges, not a surface biome.

## Legend and physical logic

Solid connectors are proposed Ancient Ways; `──` road/bridge/engineered causeway, `╲` pass or descent. Sea and mountain labels are barriers until a specific route is opened. Water flows from northern snowfields down the basin, splitting west to the Drowned delta and south/east around the volcanic arc. Aetherion's floating structures are tethered to an eastern escarpment by broken Crown-era lift pylons; they are not random islands over open water. The Hollow Depths follow limestone strata and old mines. From Sanctuary's ridge, visible landmarks are the eastern Aetherion spires on clear days and the northwestern Dreadspire saddle; no region should be visible through intervening mountains.

## Region nodes and landmarks

| Node | Position and landform | Settlement / long-range landmark |
|---|---|---|
| Last Sanctuary | Central high pass in a glacially carved valley | Fallen citadel and Crown beacon, visible from the approach |
| Vareth | West/northwest wooded plateau, ravines and root-choked river | Hearthward, a living timber-and-stone refuge; canopy monolith |
| Aetherion | East escarpment above storm coast, ridges and suspended ruins | Orison, observatory settlement; three broken sky arches |
| Ashen Reach | South-central volcanic arc, basalt shelves and cooled lava channels | Cinderwake, forge town; caldera rim and black glass cone |
| Drowned Kingdom | Southwest lowlands, tidal estuary, drowned city basin | Bellharbor on high pilings; half-submerged royal dome |
| Frostbound Expanse | Northern basin beyond Dreadspire saddle, glacier and ice karst | Frostmere, cave-mouth hold; blue glacier wall |
| Hollow Depths | Under central/eastern ranges, descending karst and Crown vaults | No permanent town; the inverted Crown Engine is the deep landmark |

## Ancient Ways travel network

| ID | From → to | Route and play experience | Unlock / shortcut / fast travel |
|---|---|---|---|
| W1 | Sanctuary ↔ Vareth | Fallen Order road through a root-cut gorge; first guided outdoor route, ambush and climb | Open after Sentinel; restore west gate for two-way shortcut; beacon travel after personally reaching Hearthward |
| W2 | Sanctuary ↔ Frostbound | Dreadspire switchback, avalanche shelf and wind tunnel | Vareth fragment reveals safe cairns; reopen pass; beacon travel after Frostmere beacon is lit |
| W3 | Sanctuary ↔ Aetherion | Old aqueduct east, then a counterweighted cliff lift and exposed ridge | Vareth opens waterwheel; repair lift; lift becomes shortcut; beacon at Orison |
| W4 | Vareth ↔ Drowned Kingdom | River road into a tidal causeway and ferry chain | Restore a tide lock in Drowned Kingdom; one-way arrival initially, return ferry unlocked by compact quest; beacon at Bellharbor |
| W5 | Sanctuary ↔ Ashen Reach | South road across Solenar basin, then basalt gorge | Obtain heat-shielding route tool from Ash Covenant after Aetherion; cool the pass vents; reopen as shortcut; beacon at Cinderwake |
| W6 | Ashen Reach ↔ Drowned Kingdom | Coastal ferry between black-sand harbor and pilings | Repair ferry and defeat harbor threat; direct shortcut; beacon-to-beacon fast travel once both discovered |
| W7 | Aetherion ↔ Hollow Depths | Broken lift descends through Silverspine mine to the upper karst | Astral Warden's keystone powers lift; descent is physical first, then repeatable lift; beacon at the Depths threshold |
| W8 | Sanctuary ↔ Hollow Depths | Hidden Order stair below the Guardian's chamber | Open after three regional fragments and Guardian testimony; short return stair shortcut; fast travel only after deep beacon reached |
| W9 | Frostbound ↔ Hollow Depths | Ice cave fissure through a meltwater sinkhole to deep aquifer | Frost fragment stabilizes route; optional late-game shortcut; no travel beacon until both ends explored |
| W10 | Ashen Reach ↔ Hollow Depths | Abandoned magma bore with heat shutters and lift counterweight | Ashen fragment cools the bore; physical descent, then lift shortcut; beacon at forge vault |

Fast travel is a late convenience between discovered, restored beacon pairs, after an in-world map/route scene. It cannot skip an undiscovered dungeon, boss gate or narrative handoff. No free map teleport to an unvisited region.

## Connectivity matrix

`P` = physical route proposed; `G` = route gated by story/ability; `—` = no direct connection in this plan.

|  | Sanctuary | Vareth | Aetherion | Ashen | Drowned | Frostbound | Depths |
|---|---:|---:|---:|---:|---:|---:|---:|
| Sanctuary | — | P | P/G | P/G | — | P/G | G |
| Vareth | P | — | — | — | P/G | — | — |
| Aetherion | P/G | — | — | — | — | — | P/G |
| Ashen | P/G | — | — | — | P | — | P/G |
| Drowned | — | P/G | — | P | — | — | — |
| Frostbound | P/G | — | — | — | — | — | P/G |
| Depths | G | — | P/G | P/G | — | P/G | — |

## Progression and dependencies

```mermaid
flowchart TD
 S[Last Sanctuary: Sentinel] --> V[Vareth: growth fragment]
 V --> A[Aetherion: height fragment]
 A --> C{Choose order}
 C --> F[Frostbound: memory]
 C --> R[Ashen Reach: heat]
 C --> D[Drowned Kingdom: tide]
 F --> H[Hollow Depths]
 R --> H
 D --> H
 H --> K[Hollow King / Crown decision]
```

The middle three regions should be order-flexible; design their dialogue to acknowledge zero to two previously restored thresholds. Additional cross-references: [TRAVERSAL_DESIGN.md](TRAVERSAL_DESIGN.md), [QUEST_AND_CHARACTER_BIBLE.md](QUEST_AND_CHARACTER_BIBLE.md).
