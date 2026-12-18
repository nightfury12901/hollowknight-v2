# Quest and Character Bible

All people and questlines below are proposals. Kael and the established canon named in [WORLD_BIBLE.md](WORLD_BIBLE.md) remain fixed. Characters recur with changed circumstances; quests are authored arcs, not map-marker errands. No dialogue, quest log, companion, NPC interaction or save-backed quest state exists in the inspected slice.

## Core cast

| Name | Appearance / voice | Background and motive | Location / Kael relationship / arc |
|---|---|---|---|
| Kael Varyn | Order-worn dark armor, restrained speech; practical, guarded | Last swordmaster; wants truth and control of the Hollow King fragment | Player; choices expose whether duty or consent guides him |
| Guardian Ilyra | Broad stone-and-bronze oath shell with worn human inscriptions; speaks in conditional vows | Keeper of Sanctuary and the last Order record; wants Kael to understand cost before leaving | Sanctuary; tests rather than attacks; later returns as witness, may relinquish the gate |
| Nera Vale | Forest guide with bark-dyed cloak and pruning hook; dry, observant | Vareth root-warden who maps safe growth and protects displaced families | Hearthward; distrusts Order restoration; travels to Sanctuary if Vareth route is reopened |
| Orin Pell | Brass lens harness, ink-stained gloves; rapid, self-correcting speech | Aetherion observatory mechanic seeking to restart a weather instrument without repeating Crown control | Orison; offers a route, disputes Nera's localism; later builds communal beacon network |
| Tamsin Rook | Soot veil and ceramic forearm guard; blunt humor | Ash Covenant vent keeper, responsible for a failing settlement heat system | Cinderwake; needs Ashen Tyrant's pressure core, refuses to call it a relic |
| Sella Marr | Salt-braided hair, bell tokens; calm, communal phrasing | Tidebound Compact ferrymaster; protects access to submerged public spaces | Bellharbor; carries evacuation records, challenges salvage claims |
| Edda Venn | Heavy white felt, cairn chimes; patient, precise | Frostmere memory-keeper who catalogs disputed accounts preserved in ice | Frostmere; asks Kael to distinguish evidence from inherited myth |
| Vey | Shifting shadow with a human silhouette only in reflected water; uses Kael's own words | Hollow King's shard-memory, not a separate trustworthy companion; wants the Crown rebuilt around Kael | Appears at thresholds; dialogue responds to Corruption and prior fragment choices |
| Joric Fen | Former Order quartermaster, missing two fingers; economical speech | Escaped Sanctuary before the battle and has hidden supplies for survivors | Wanders the Ancient Ways; optional character quest reveals Order concealment |

## Factions and choices

| Faction | Crown position | Costly disagreement |
|---|---|---|
| Remnant Order | Restore the Crown under trained custodians | Preserves boundary but reinstates hierarchy and secrecy |
| Free Holds | Keep each threshold locally governed | Slow coordination; regions may prioritize themselves |
| Tidebound Compact | Public, shared stewardship of routes and waterworks | Exposes dangerous systems to more people |
| Ash Covenant | Maintain only what keeps people alive | Rejects a grand restoration, risks cross-region instability |
| Quiet Cartographers | Preserve routes and evidence without ruling | Knowledge may outlast but fail to prevent immediate harm |
| Crownless Pilgrims | Destroy fragments and accept uncertainty | Ends centralized control but may open the boundary |

## Main and regional quest progression

```mermaid
flowchart TD
 I[Sanctuary: The Unfinished Vigil] --> S[Sentinel: breach the gate]
 S --> V[Vareth: A Root Remembers]
 V --> A[Aetherion: Measure the Fall]
 A --> F[Frostbound: Names Under Ice]
 A --> D[Drowned: Bells Below Water]
 A --> R[Ashen Reach: A Furnace Shared]
 F --> X[Guardian testimony / Depths descent]
 D --> X
 R --> X
 X --> H[The Hollow Crown: choose stewardship]
 J[Joric: The Quartermaster's Ledger] -. evidence .-> X
 Vey[Vey's threshold conversations] -. corruption .-> H
```

Middle region sequence is flexible. Each region script variant acknowledges which records Kael has; the final testimony requires any two outer fragments, while the Hollow Depths route requires all three. Regional names in quest titles and location ownership align with [WORLD_MAP.md](WORLD_MAP.md).

### Main quest beats

- **The Unfinished Vigil:** wake in Sanctuary, learn route-reading, survive Sentinel. Reward: west gate access; Guardian keeps the Crown's purpose secret until evidence gathered.
- **A Root Remembers:** recover Vareth fragment and reconcile Nera's land claim with displaced survivors. Choice affects where a later refuge is built, not access to main story.
- **Measure the Fall:** power Aetherion observatory and choose between restoring a predictive instrument or dismantling its control lens. Unlocks an Ancient Way lift.
- **Names Under Ice / Bells Below Water / A Furnace Shared:** acquire the three threshold records/fragments in flexible order; regional outcomes alter beacon condition and later NPC presence.
- **The Unfinished Order:** optional Joric ledger and Guardian chamber reveal the Order used Kael as a vessel candidate; not every survivor agrees on what happened.
- **The Hollow Crown:** confront the Hollow King and decide boundary stewardship. Ending variation reflects fragment order, faction promises and Corruption; progression is preserved through all outcomes.

## Optional arcs and settlements

Nera's **A Living Boundary** helps relocate a Vareth hamlet without cutting a sacred root road. Orin's **Weather Without a Master** exposes that Aetherion prediction can help settlements yet enables centralized control. Sella's **The Salvage Bell** decides which drowned records are public and which remain a memorial. Edda's **Two Accounts, One Winter** resolves a contradictory battle record by finding physical evidence rather than selecting a favored story. Tamsin's **Heat for the Living** stabilizes Cinderwake without claiming the Ashen Tyrant's forge as property. Joric's **Quartermaster's Ledger** unlocks a sealed Sanctuary supply room and a confession. Secret quest **The Seventh Place** pieces together the vacant mural figure and opens an optional Crownless chamber.

Quest consequence policy: alter dialogue, refuge state, route convenience, a recruit's presence, a record's availability or one ending condition. Avoid binary quest failure from a missed optional NPC or forced moral virtue scoring. Journal entries state observed facts separately from Kael's interpretation.
