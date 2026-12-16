# Effects rebuild - Phase 1 & Phase 1b (real 3D, ASCII-processed)

All skill/hit/telegraph effects are geometry, particles and lights inside the 3D viewport
(`scripts/visual_prototype/fx3d.gd`), so the ASCII pass converts them to glyphs + bloom like the rest of the world.
The 2D `FxLayer` sprite overlay is gone; `assets/fx/*.png` are no longer loaded (safe to delete).

## Core Rules (Phase 1)
1. Overlay: nothing is drawn on top of the ASCII pass. Stepped + dithered shaders (`assets/shaders/fx_*.gdshader`) give pixel edges.
2. Ground plane: rings, waves, pull fields and danger zones are flat planes just above the floor (`fx_ground`), plus vertical 3D walls/crowns/silhouettes.
3. Scale: visuals use the real gameplay radii (combo 3.3, whirl 3.1, storm 3.2, gravity 3.4, void 3.6, arcane 2.4, blink 3.0);
   Void orb stays ~1-1.5 m wide. Nothing is thinner than ~0.1 m (about 2 ASCII cells).
4. Depth: everything is depth-tested (walls/props hide it), casts OmniLights, and leaves pooled scorch marks.
   Energy Wave and Boomerang stop at walls/props and splash on them (`_clip_projectile`).
5. Palette: Kael = cyan/white (`KAEL_CYAN`, `KAEL_WHITE`), corruption (Arcane, Gravity, Void) = violet (`CORRUPT`, `CORRUPT_HOT`), red = enemy danger telegraph + slam only (`DANGER`, `DANGER_HOT`).

Gameplay timing/hit logic is unchanged; the `FX` table keeps timeline, light envelope and path curves.

## Phase 1b Polish & New Tunables

### Shaders (`assets/shaders/fx_*.gdshader`)
- `fx_glow.gdshader`: added `rim_outline` (crisp stepped `core_tint` rim along leading/outer edges), `glitch` (cell-quantized stepped edge breakup), and `dither_scale` (default `2.0` px blocks so ordered Bayer dither survives the 960x540 ASCII cell downsampler).
- `fx_ground.gdshader`: added cell-scale dither (`2.0` px), `spokes` / `spoke_w` for radiating fissure/rune rays inside polar rings, and animated scrolling hazard chevrons (`hatch_scroll`) + pre-impact flash (`sweep > 0.72`) for danger rectangles.
- `fx_particle.gdshader`: added `shape = 4` (4-point star glint) and `shape = 5` (hollow pixel square), and sharpened velocity `streak` cores.
- `fx_core.gdshader`: added swirling stepped corona teeth (`swirl`) and bright white core-inversion flash (`flash`) on the Void Orb.
- `fx_scorch.gdshader`: added radial ember-glowing ground fracture veins (`cracks`).

### 3D FX Upgrades (`scripts/visual_prototype/fx3d.gd`)
- Shared procedural builders: `_sword_mesh` (bladed silhouette with crossguard + grip), `_kael_echo_mesh` (hat + cloak silhouette), `_spike_crown` (vertical impact spike ring), `_glint_quad` (4-point star glints), and `rig["flash_boost"]` (short light-flash punch on impact beats).
- `hitflash`: 3-frame star+diamond core flash, 6 longer radial glint spikes, taller shock ring with spokes, hang-time damped sparks + streaks, and light-flash punch.
- `slash` & `combo`: vertical outer blade fin, lagged dithered echo arc, sweeping tip glint, tilted/readable overhead chop wall, converging vertical cylinder, and impact spike crown + radial-cracked scorch.
- `whirl`: vertical outer blade walls, spinning sword silhouettes with tip glints, cyclone core cylinder, and final burst embers.
- `blink`: departure and arrival Kael silhouettes, dash-line star glints, rising arrival convergence cylinder, spike crown, and radial scorch.
- `wave`: sharp tilted crescent wall with single top blade wing, separated dithered echo ribs, ground fissure trail, side-spray sparks/streaks, and stronger wall/end splash.
- `boomerang`: crossed 3D sword silhouettes, stepped spin ring, rotation-cadence glints, wider arc curve, turnaround pop, and catch burst at Kael.
- `storm`: varied-scale 3D swords (`_sword_mesh`) with staggered plunge timings + per-blade ground pops, glitch-stepped vertical storm vortex, spike crown, radial ground fissures, and pulsing glints on embedded blades.
- `gravity`: pulsing inward rune ring, converging inward streak particles, glitchy corner pressure beams, heavier hex slab + curtain, spike crown, and lingering upward-floating low-gravity motes.
- `void`: counter-tilted dual accretion rings + 3 spiral inflow arms, inward streak distortion, 0.22 s core implosion crunch + star flare, spike crown detonation, and lingering violet ember field.
- `arcane`: 3D dart heads + star glints, tighter faster spiral weave, continuous per-bolt spark shedding, stronger bolt pops, and impact spike crown.
- `levelup` & `soul`: glitch-textured light shaft + initial shockwave + orbiting diamond motes for level-up; wider spiral wisps with star tips + absorb pulse for soul.
- `slam` & `telegraph`: crimson impact spike crown + star glint + cracked scorch for `slam`; animated chevron hatching, vertical side/front edge curtains, advancing sweep bar, and 4 rising corner pylons with pre-impact pulse for `telegraph`.
