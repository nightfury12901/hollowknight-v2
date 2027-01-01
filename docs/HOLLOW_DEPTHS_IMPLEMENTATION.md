# The Hollow Depths: how it is built

Region code: `scripts/world/depths/`. World z = local z + 3100. Data: `data/depths/`. Models: `assets/environment/far/`, made by the scripts in `tools/blender/`.

| File | Part |
|---|---|
| `depths_region.gd` | zones, light and fog for each zone, encounters |
| `descent.gd`, `mine.gd`, `city.gd`, `archive.gd`, `root.gd`, `walk.gd`, `throne.gd`, `island.gd` | the areas |
| `scenery.gd` | the citadel, the hanging ring and the light, arcades, rock overhead, black water |
| `osric.gd`, `crown.gd`, `bits.gd` | the old man, the Crown, small things |
| `foes.gd` | who stands where |
| `scripts/story/chapter7.gd`, `chapter8.gd`, `chapter9.gd` | what is said, the scenes, the endings |
| `scripts/combat/last_king.gd`, `first_kael.gd` | the two fights |

- What is walked on is simple hidden collision under sculpted pieces, so the look can change without changing the way.
- The door to the Last Hall opens on `depths.walked`. It once stayed shut until the game was reloaded; fixed on 1 January 2027, and the `door` test guards it.
- Fog in the first zone was too thick to see the city through. Thinned on 1 January 2027.
- Play it by hand: `godot --path . res://tools/far/visit.tscn -- --land=depths`
