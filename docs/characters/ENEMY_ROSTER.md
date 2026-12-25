# Enemy roster

Entity ids, health, damage, attacks and AI are as they were. Only the bodies, and the clips that move them, are new.
Each type's model and the moments its blows land are listed in `data/combat/models.json`.

## Sanctuary
| Enemy | Role | Tell it apart by | How it moves |
|---|---|---|---|
| Hollowed Knight `hollowed_knight` | light, shield | kite shield, closed helm, red tabard | guarded sword stance, peers over the shield |
| Frostbound Archer `frostbound_archer` | ranged | hood, tall bow, ice through one shoulder | draws a real string; the arm holds before release |
| Pale Wraith `pale_wraith` | agile | broken halo, shroud in strips, no feet | bent forward, clawed hands ahead of it |
| Scavenger Shade `shade` | light | empty hood, one stolen shoulder plate, rusted sword | stooped, sudden two-step cut |
| Oath-Broken `oathbroken` | elite, in pairs | horns, corrupted greatsword | wide stance, two-handed blows |
| Oathbreaker Sentinel `oathbreaker_sentinel` | elite, 4 m | body of gate masonry | slow, whole-body swings |
| Gate-Breaker `gate_breaker` | mini-boss, 3 m | hunch, broken gate iron | charge, slam, grab, throw |

## Vareth
| Enemy | Role | Tell it apart by | How it moves |
|---|---|---|---|
| Root Husk `root_husk` | common | crown of roots, deep stoop | drags a root blade |
| Rootbound Stalker `rootbound_stalker` | beast, ambush | low bark back | four-legged; hides, leaps |
| Blightmaw `blightmaw` | large beast | mouth as wide as its body | charge, roar |
| Thornbound `thornbound` | guardian, 4.4 m | root antlers, moss shoulders | slow arms, ground slam |
| Blightcaller `blightcaller` | caster | antlered hood, lit staff | plants the staff to cast |
| Poacher `poacher` | human | hood, hooked knife, no glow | crouched; surrenders and talks |
| Spore Moths `spore_moth` | aerial swarm | nine moths, lit bellies | bellies brighten before the burst |
| Briar Stag `briar_stag` | mini-boss | briar antlers | charges, gets stuck on trees |

## Aetherion
| Enemy | Role | Tell it apart by | How it moves |
|---|---|---|---|
| Hollow Acolyte `hollow_acolyte` | caster | empty hood, broken ring, scythe | wide slow arcs, raised hand to cast |
| Oathbound Captain `oathbound_captain` | elite | winged helm, blue star cape | sword forward, leap |

## Not in the game yet
The world bible names more Aetherion foes: observatory constructs, storm wraiths, cliff raiders and the Lenskeeper. They have no
AI or place in the game, so no models were made. The Astral Warden's stone, gold and dark-glass kit is the starting point for
the constructs. Families for the four later regions follow the rules in the art bible.
