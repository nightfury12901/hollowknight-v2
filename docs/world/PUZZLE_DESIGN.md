# Puzzle Design Catalogue

Puzzle principles: show the rule in the architecture before asking the player to combine it; let observation be a valid solution path; failure should cost time/position, not obscure progress; hint through world response, then a companion/NPC line if present. Avoid repeated rotation of identical pillars. Puzzles use distinct visual state silhouettes readable through the ASCII pass. Traversal dependencies are in [TRAVERSAL_DESIGN.md](TRAVERSAL_DESIGN.md).

## Reusable families

| Family | Core loop and communication | Progression / failure / reward | Required systems and anti-repetition |
|---|---|---|---|
| Mechanical | Trace power from source to receiver; gears, counterweights, shutters visibly move when engaged | Start with one link, then split/sequence; reset to last stable state; opens shortcut or chest | Interactables and persistent state. Vary device shape and player route, not just order |
| Light/reflection | Redirect a beam using mirrors, lenses or polished water to illuminate a receiver | Teach one reflection, then multiple heights/occlusion; beam harmlessly resets; lore alcove or route | Ray/beam visualization and state; ensure beam is thick/high contrast at target resolution |
| Rune/symbol | Match a local inscription to architecture, burial order or star chart | Observation in one room, application elsewhere; wrong input gives clue pulse, no punishment; record/fragment | Readable lore UI and persistent input. No arbitrary symbol memorization |
| Water/environment | Change flow, tide or pressure to alter access | Dry route then two-stage flow; safe overflow and reset valve; chest/shortcut | Stateful water gates; swimming only for optional chambers unless movement system is built |
| Shadow | Align Kael's or a fixed light's shadow with a marked Crown seam | Teach silhouette, then moving source or changing height; reset with light cue; relic or sealed record | Lighting/occlusion stability and interactable feedback; never require pixel-perfect glyph matching |
| Sound/timing | Use bells, echoes, footsteps or vents to infer interval/order | One clear rhythm, later environmental beat; miss returns to start with audible feedback; safe traversal window | Audio/telegraph dependency; provide visual fallback and adjustable timing |
| Observation | Compare environmental evidence: erosion, tracks, architecture, mural breaks | Evidence gathered before choice; wrong choice yields an extra clue or route, not hard lock; story/lore | World clues and choice state. Avoid invisible hotspot pixel hunts |
| Physical/trap | Read trap cycle and cross/use cover/redirect hazard | Slow safe rhythm then combined encounter; damage is recoverable, checkpoints nearby; upgrade cache | Movement and telegraphs; no instant deaths or unmarked hitboxes |

## Regional examples

| Region | Puzzle | Family and solution logic | Reward / story |
|---|---|---|---|
| Sanctuary | Seven-Bell Vigil | Sound: wind makes six notes; compare missing seventh with cracked mural, then damp the discordant bell using cloth found nearby | Opens Guardian's testimony chamber; confirms Order omitted a keystone |
| Vareth | The Root's Borrowed Light | Shadow/observation: expose a root-window to afternoon shaft, match the branching shadow to living root forks | Canopy shortcut and growth lore; no rotating pillar |
| Aetherion | Observatory of Three Horizons | Light/mechanical: align star instruments by horizon not glyph order; ruined bridge shows correct elevation | Astral Warden arena access and map annotation |
| Ashen Reach | Vent Choir | Sound/timing/physical: listen to three vent pulses; route ceramic plates so pressure vents away from bridge | Safe return path, forging material; optional timing aid from Ash Covenant |
| Drowned Kingdom | The City's Second Tide | Water/observation: compare waterline marks on bells, divert a small canal to expose a dry counterweight | Ferry chain restored; evacuation history record |
| Frostbound Expanse | Cairns Beneath the Whiteout | Observation/sound: follow stone cairns whose lee-side chimes ring in crosswind; shelter when notes disappear | Safe pass and preserved caravan cache |
| Hollow Depths | The Crown's Load | Mechanical/shadow: reroute three counterweights by matching load-bearing shadows on a wall diagram; player can inspect fractures first | Stable descent, fragment chamber, evidence of Crown system design |

## Difficulty and hint policy

One room teaches one rule; one later room combines two known rules; optional vaults combine families or offer a combat complication. A puzzle can be solved with observation and action, not hidden stat checks. Provide three hint levels: environmental cue (light/sound/state), optional companion/NPC prompt, then journal restatement after repeated failures. Hints can be disabled; no timer should continue while reading the journal. Reward and region ownership are cross-referenced in [ITEMS_AND_REWARDS.md](ITEMS_AND_REWARDS.md) and [QUEST_AND_CHARACTER_BIBLE.md](QUEST_AND_CHARACTER_BIBLE.md).
