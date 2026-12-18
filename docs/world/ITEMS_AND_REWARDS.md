# Items and Rewards

Reward design is authored and purposeful: a chest communicates a local promise, and a major upgrade is placed behind a route, puzzle, boss or character decision. No random gear-score treadmill. All content below is proposed; inventory, chests, crafting, equipment, skills and persistent saves are not present in the inspected slice. See [PUZZLE_DESIGN.md](PUZZLE_DESIGN.md) and [QUEST_AND_CHARACTER_BIBLE.md](QUEST_AND_CHARACTER_BIBLE.md).

## Containers and placement

| Container | Tell / access | Typical reward |
|---|---|---|
| Field cache | Visible latch, locally plausible hiding place | Healing resource, currency-equivalent salvage, basic craft stock |
| Sealed Order coffer | Seven-blade stamp, requires Varynth interaction or key record | Skill fragment, Order account, Sanctuary upgrade component |
| Puzzle reliquary | Integrated in architecture; rule visible nearby | Relic or traversal/weapon component; no arbitrary gold pile |
| Ancient record vessel | Distinctive Crown-metal cradle; often optional route | Historical record, map annotation, faction evidence |
| Legendary vault | Multi-room route plus optional boss or multi-family puzzle | Unique relic/armor appearance and substantial mastery reward |
| Hidden room | Environmental clue and a believable entrance | Secret record, cosmetic variant, rare material; never mandatory fragment |

Each major region targets a small authored set: one main-path cache, one puzzle chest, one sealed/record container, one optional vault and visible-but-later revisit reward. Exact counts wait for level blockout; do not treat this as a collectible quota.

## Item categories

| Category | Purpose / acquisition | Upgrade and rarity | Mandatory? / region distribution |
|---|---|---|---|
| Varynth components | Change one combat property or unlock a move; bosses, vaults, smiths | Named tiers, scarce; smith uses region materials | Core blade path may be required for story socket; advanced moves optional |
| Armor pieces | Defensive tradeoff and silhouette; quests/vaults | Fixed set bonuses only after authored set completion; common to legendary | Optional; distinct regional materials |
| Relics | Modify one rule (parry window, healing, shadow cost); unique authored finds | Equip limited slots; rare, no duplicate rolls | Optional; one per region plus secret |
| Skill fragments | Purchase/unlock skills from master spec trees | Fixed point value, predictable; enemy/quest/vault | Some core movement upgrade may be gated through main quest; most combat talents optional |
| Crown fragments | Stabilize threshold and open a route; main regional boss/story | Unique, one per threshold | Mandatory for main route; never sold or farmed |
| Healing resources | Restore health at rest/refuge; caches and vendors | Common, capped carrying capacity proposed | Needed for pacing, never a progression key |
| Craft materials | Upgrade blade/armor at named NPC workstations | Region-specific, bounded recipes | Some upgrade paths optional; no grinding loops |
| Lore records | Evidence, maps, quest context; exploration and NPCs | Unique collectible; journal organizes by place and disputed claim | Optional, but some unlock secret quest and ending context |
| Mastery / experience | Character growth; encounters and discovery | Awarded once per authored objective | No enemy respawn exploit as primary source |

## Region reward identity

Sanctuary: Order seals, basic healing and first Varynth fitting. Vareth: root resin, bark-woven light armor and Growth relic. Aetherion: brass lenses, fall-control relic and observatory records. Ashen: ceramic alloy, heat-scarred blade component and forge armor. Drowned: tideglass, bell-records and water-resistance relic (only if water systems exist). Frostbound: preserved steel, chime record and stamina/poise relic. Depths: corrupted Crown-metal, rare shadow upgrade and historical evidence; make its risk legible. Optional dragon cache yields an aerial-destruction trophy, not a mandatory fragment.

## Economy and anti-grind rules

Use one primary upgrade material per region plus a small shared common stock; vendors sell recovery and basic craft resources, not unique boss rewards. Every equipment choice is inspectable before purchase. Major upgrades are fixed locations with clear silhouettes; duplicate discoveries convert to a known material only if duplicates are later introduced. No randomized stats, regional enemy farming requirement, missable mandatory upgrade or penalty that permanently removes progression. A full reward map follows level blockout in production; implementation dependencies are recorded in [WORLD_IMPLEMENTATION_PLAN.md](WORLD_IMPLEMENTATION_PLAN.md).
