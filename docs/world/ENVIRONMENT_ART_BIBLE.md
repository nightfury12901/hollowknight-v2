# Environment Art Bible

**Art objective:** each place reads in a conventional view and after the existing low-resolution colour ASCII post-process. Preserve silhouettes, large value groups and navigation landmarks; surface micro-detail is secondary. The concept reference supports distinct regional panels and contrast; the parchment reference supports map ornament and labeling only.

## Shared world rules

- Shape language: old mortal construction is irregular and repairable; Crown infrastructure is precise, repeated and mechanically legible; corruption interrupts those patterns with asymmetry and discontinuity.
- Place the next landmark above or beyond the route, with one strong value contrast. Frame paths with rock, canopy, arch, water edge or light rather than arrows.
- Use three main value masses per view (near/mid/far). Keep interactables brighter or more geometrically regular than background dressing. Do not let foliage, snow particles, ash or glyph noise erase hazards.
- Camera/renderer fact: active 3D prototype captures a 960×540 SubViewport and applies `full_ascii.gdshader`; project renderer is Godot 4.8 `gl_compatibility`. Confirm future work in that path, not a vendor preview. Current 2D scene also exists but is not the current visual prototype.
- Shared corruption cue: fractured violet-black seams with a thin warm-white edge; reserve saturated violet for interactive corruption and boss tells. It must remain distinguishable from Ashen lava and Aetherion sky-blue.

## Palette, light and material targets

| Region | Dominant values / palette | Key light | Weather / materials | ASCII readability rule |
|---|---|---|---|---|
| Sanctuary | slate, bone granite, muted pine, restrained violet | cold dawn rim; warm hospice | sleet, wind; rough granite, iron, old wool | black doorway against pale ruin; warm safe zone is a compact block |
| Vareth | deep green, moss, wet umber, copper | broken canopy shafts | mist, drizzle; bark, moss, oxidized bronze | trunks make vertical dark bars; bright shafts point to climb route |
| Aetherion | chalk, brass, cloud blue, charcoal glass | hard overhead sun / storm flash | gust, rain; limestone, bronze, glass | suspended bridges need continuous readable underside silhouette |
| Ashen Reach | soot, basalt, ember orange, ash grey | lava uplight plus low sun | ash fall, heat shimmer; basalt, obsidian, ceramic | keep lava banks broad; hazards outlined by pale cooled crust |
| Drowned | deep teal, silver, silt brown, lamp gold | surface caustics, dark depth | bubbles, current, suspended silt; eroded stone, shell | strong depth bands; bubbles/air pocket as bright persistent beacon |
| Frostbound | snow white, ice blue, rock charcoal, aurora green | diffuse sky, low sun | spindrift, whiteout; snow, clear/milky ice | dark route stones at regular visual rhythm; no white-on-white hazard |
| Depths | near-black, calcite, fungal cyan, corruption violet | local glows, small high contrast | dust, drip, spores; limestone, black glass, mineral | platform edge and enemy outline require separate value bands |

Lighting direction, weather intensity and interior/exterior exposure change by level beat, not continuous simulation. Use fog to separate layers without washing out ASCII contrast. Particles are sparse, slow and region-coded. The Sanctuary's existing night lighting and custom effects are local references, not global defaults.

## ASCII review checklist

1. Downsample/capture the final camera frame through the actual glyph shader.
2. At gameplay resolution, identify player, nearest enemy, interactable, path and landmark in two seconds.
3. Check monochrome/value-only readability; colour cannot be the only clue for wet, hot, safe or corrupted surfaces.
4. Check effects and dense geometry do not create glyph flicker, moiré or unreadable grain. Reduce repeated thin geometry before lowering character contrast.
5. Test interior/exterior transitions, bright snow, dark Depths and overlapping boss telegraphs.
6. Every special particle/effect must be visible in the captured SubViewport.

## Production guardrails

Favor authored set pieces and region-specific ground/material groups over one global terrain texture. Keep weather as local emitters/volumes, not a costly world-wide effect. Allow high-value silhouettes and skyline landmarks to survive fog. Limit animated foliage to foreground framing; broad tree canopies should remain stable in the glyph pass. Refer to [REGION_DESIGN.md](REGION_DESIGN.md) for narrative staging and [WORLD_IMPLEMENTATION_PLAN.md](WORLD_IMPLEMENTATION_PLAN.md) for actual pipeline constraints.
