# CHANGES: Kael procedural animation, glow cut, grey-white ASCII look

## Latest: night sanctuary visual pass (2026-12-17)

This section records the current visual-overhaul pass and supersedes the earlier lighting/grass/ASCII values below.
The previous “nothing here has been run in Godot” note describes the earlier pass only. During this pass the Godot
4.8 editor window was present, but the screenshot bridge returned the Codex desktop rather than the game view. No
before/after game screenshots were captured and this pass is not visually verified. `git diff --check` completed cleanly.

### Implemented

1. **Night lighting and shadows:** background/fog `#020306`, fog density `0.03`, ambient `#2a3340` at `0.16`, moon
   `#a9b8d8` at `2.2` with rotation `(-34, -52, 0)`, max shadow distance `60`, blur `0.15`, and local warm fill
   `0.9` / range `4.5`. Cyan fill is now `#8494b0` at `0.2`. Glow is intensity `0.12`, bloom `0`, strength `0.8`,
   threshold `1.5`. Kael rim light is `0.35` / range `3.2`, and blade light is `0.35` / range `2.5`.
   Compatibility directional shadows use 4096 resolution and filter quality 2. Soft ground pools
   were added under trees and the hall.
2. **Palette and grass:** ground and stone shader defaults were darkened; tree tint is `#1d2f26`; lantern/window
   emission is `0.8`; crystal lights are subdued and the sentinel purple light is `0.3`. Grass now uses one MultiMesh
   with an exported `grass_blade_count` target of `50000`, 2–4 blades per tuft, 0.35–0.7 height, noise clumping,
   brighter muted-green instance colours, clear path/arena/hall zones, and shorter path-edge blades. Wind stays enabled;
   `tip_darken` is `0.45` and `grass_ambient` is `0.09` so blades remain visible under low ambient light.
3. **ASCII treatment:** default is FINE at 120 rows. Each preset has color intensity `1.0` and cell fill `0.75`.
   Shader defaults are saturation `0.35`, accent saturation `1.0`, grass saturation `0.55`, background
   `(0.004, 0.005, 0.008)`, ink floor `(0.004, 0.005, 0.007)`, vignette `0.5`, grass glyph mask `0.35`, and dark
   glyph threshold `0.12`. Glyph coverage falls away in dark zones; grass coverage is reduced. Scrolling text is
   enabled at `0.045`, restricted to sparse columns and rare cells in dark pixels rather than a fixed corner block.
   Film grain defaults to `0.002`.
4. **HUD:** panel is 300×116 at 60% opacity with 12 px labels and slim health/target/XP bars. Skill cooldowns are
   only listed while active. Bottom messages fade after two seconds.

### Files touched in this pass

- `assets/shaders/full_ascii.gdshader`
- `assets/shaders/grass_sway.gdshader`
- `assets/shaders/sanctuary_ground.gdshader`
- `assets/shaders/weathered_stone.gdshader`
- `assets/shaders/shadow_pool.gdshader` (new)
- `project.godot`
- `scripts/visual_prototype/pixel_ascii_game.gd`
- `CHANGES.md`

The Kael skin shader and camera constants were not edited in this pass. Gameplay, attacks, aiming, cooldown rules,
and collision code were not intentionally changed. The grass cap/placement, shader compilation, lighting balance,
and HUD layout still need in-game confirmation. No files were committed or pushed.

### Follow-up from the first in-game preview

The first preview showed a full-screen dotted glyph field and nearly invisible grass. The dots came from applying the
scrolling-text overlay to every dark screen cell (the dark night background covers most of the frame). Its strength is
now `0.045`, with scrolling limited to about 1.5% of columns and 4% of cells in those columns. Grain was lowered from
`0.012` to `0.002`. Ground shader colours were raised to turf dark `(0.025, 0.04, 0.032)`, turf light
`(0.08, 0.12, 0.085)`, moss `(0.045, 0.075, 0.047)`, and `ground_dim=0.1`; grass instance greens were raised and
emission increased from `0.04` to `0.09`, to retain the night palette while making the turf visible.

## Follow-up: character and lighting retune

The latest prototype changes disable vertex-level limb deformation for the unrigged GLB and return locomotion to a
subtle whole-body gait. `kael_skin.gdshader` remains responsible for the surface appearance and glints; the detailed
vertex-pose notes below describe the earlier experiment and no longer match the active animation path. The sword,
environment lighting, grass placement, and effect glow were also retuned. Treat the current script and shader defaults as
the source of truth for those values.

> **Read this first: nothing here has been run in Godot.**
> The environment I worked in had no Godot binary and no network, so I could not launch the project,
> compile the shaders or take screenshots. Everything below was written against the code and checked by
> reading it, by a line-by-line numpy port of the vertex shader run on the real GLB vertices
> (`docs/kael_pose_simulation.png`, `docs/kael_skin_weights.png`), and by static lint of the GDScript.
> Those two images are **simulations of the mesh deformation, not game screenshots**.
> See "Not verified" at the bottom, and run `tools/kael_shots.tscn` to produce the real before/after shots.

Character is unchanged: `dark knight 3d model.glb` is still Kael (same mesh, same textures, same 1.85 scale).

## Files

| File | Change |
|---|---|
| `assets/shaders/kael_skin.gdshader` | **new**: vertex-weight skin: legs, arms, cloak hem, body; grey albedo cap; blue glints |
| `assets/shaders/grass_sway.gdshader` | **new**: wind-swaying thin blades, colour from MultiMesh custom data |
| `assets/shaders/full_ascii.gdshader` | dark background, low base saturation with blue/grass exceptions, scrolling letter block |
| `assets/shaders/sanctuary_ground.gdshader` | near-neutral dark palette |
| `scripts/visual_prototype/pixel_ascii_game.gd` | exports, skin material, `_animate_kael` rewrite, glow cuts, world colours, grass |
| `tools/kael_shots.gd` / `.tscn` | **new**: captures idle / walking / running / attacking shots (works before and after) |

## TASK 1: Walking / movement

How it works: `_tune_kael_glb_materials()` swaps the GLB's material for a `ShaderMaterial` using `kael_skin.gdshader`
(same albedo and normal textures). The shader works in raw mesh space (model 1.0 tall, feet at y=0, faces +Z) and moves
vertices with smooth weights from position:

* **Legs**: weight = 1 below the hip, smoothly 0 by `hip_y + 0.08`; side = smoothstep across the centre line, so
  the two legs get opposite angles (`+sin(phase)` / `-sin(phase)`) and the cloak front in between blends to ~0. Rotation about
  the hip pivot, plus a small foot lift for the swinging foot. Amplitude is eased to 0 at idle, so legs return to standing.
* **Arms**: weight = outer columns (`|x - centre| > arm_split_x`) x height band around the shoulder, rotated about the
  shoulder pivot, opposite to the leg on the same side. Action offsets are added on top: slash (sword arm pulls back,
  swings through, returns; off-hand counters), combo (both arms overhead, then slam), whirlwind (arms out), cast (both forward),
  dodge (both pulled back), hurt (flung out a little). While `attack_cooldown > 0` the sword arm holds a guard pose
  instead of swinging with the stride.
* **Cloak / robe hem**: weight = back and flank vertices below `cloak_top`, strongest at the lowest hem. Offset
  opposite to the movement direction (velocity in Kael's local frame), plus flutter at idle (small) and while moving, plus
  a swish tied to the stride.
* **Body**: bob (`|sin(phase)|`), forward lean about the feet (more when sprinting), idle breathing (chest scale).
  The sword is parented to the body node, not the mesh, so `_animate_kael` gives it the same lean/bob.
* **Easing**: every value goes through `lerpf(a, b, 1.0 - exp(-delta * k))` before it reaches the shader
  (`kael_ease_rate`, `kael_action_ease_rate`, `kael_trail_ease_rate`; the old body twist keeps its k = 16).
* **Driven by existing state**: `speed_ratio` -> `run` / `moving`, `walk_phase`, `kael_action`, `kael_whirl_t`, `attack_cooldown`.
* **Removed**: the whole-body walk rotation (`ry`/`rz` sway), walk lean/bob on `kael_body`, and the idle whole-body
  scale "breathing". `kael_body` is now only moved by the action choreography (twist, lunge, squash) that was already there.

### Tunables, all `@export` at the top of `pixel_ascii_game.gd` (just above `const RENDER_SIZE`)

| Export | Default | Meaning |
|---|---|---|
| `kael_stride_base_speed` / `kael_stride_speed_per_run` | 6.2 / 6.5 | stride phase speed (rad/s) = base + per_run x speed ratio (same formula as before) |
| `kael_leg_swing_walk` / `_run` | 0.55 / 0.95 | hip swing amplitude (rad) |
| `kael_arm_swing_walk` / `_run` | 0.45 / 0.80 | arm swing amplitude (rad) |
| `kael_foot_lift` | 0.035 | foot lift (model units; x1.6 when sprinting) |
| `kael_sprint_lean` / `kael_walk_lean` | 0.16 / 0.03 | forward lean (rad) |
| `kael_bob_height` | 0.018 | bob amplitude (model units) |
| `kael_breath_amount` | 0.012 | idle breathing |
| `kael_cloak_trail` / `_flutter` / `_idle_flutter` / `_walk_sway` | 0.10 / 0.012 / 0.006 / 0.012 | hem behaviour (model units) |
| `kael_sword_arm_windup` / `_swing` | 0.75 / 1.35 | sword-arm slash angles (rad) |
| `kael_combo_arm_raise` | 1.7 | arms overhead for the combo finisher |
| `kael_dodge_arm_pull` | 0.8 | arms pulled back in a dodge |
| `kael_ease_rate` / `kael_action_ease_rate` / `kael_trail_ease_rate` | 10 / 22 / 5 | easing k |
| `kael_center_x`, `kael_hip_height`, `kael_hip_z` | 0.01, 0.33, 0.07 | leg pivot / split (mesh space) |
| `kael_shoulder_height`, `kael_shoulder_x`, `kael_shoulder_z` | 0.74, 0.17, 0.09 | arm pivot |
| `kael_arm_split_x`, `kael_cloak_top` | 0.15, 0.55 | region limits |

Pivots and limits were read off the GLB bounds and front/side silhouettes (mesh AABB x +-0.274, y 0..1, z +-0.239).
They are also the shader uniform defaults in `kael_skin.gdshader`, and `_push_kael_skin()` sets them every frame,
so you can tweak them live in the inspector.

The "split the mesh into separate parts" fallback you described was **not** built: the shader path is the only one, and if it looks bad that fallback is the next thing to try. The old procedural stand-in model (used only if the GLB is missing) is untouched.

## TASK 2: Over-glow

| Item | Before | After | Where |
|---|---|---|---|
| Body material | albedo x1.42-1.62, emission #3b78bd x0.26 | shader soft-clip, **albedo <= 0.7** (`albedo_max`), **no emission** except glints | `kael_skin.gdshader` uniforms; fallback in `_tune_kael_glb_materials` |
| `KaelRimLight` energy / range | 2.0 / 6.5 | **0.4 / 2.8** | exports `kael_rim_light_energy`, `kael_rim_light_range` |
| Ground ring | present | **removed** | `_build_player` |
| Blade light energy / range | 1.3 / 4.0 | **0.39 / 2.5** (-70 %) | exports `kael_blade_light_energy`, `kael_blade_light_range` |
| Sword | blade emission 2.4, flame box 0.2x0.12x1.25 at alpha 0.5, fat tongues | emission 0.5, flame box **0.035x0.05x1.22** at alpha 0.3, tiny tongues, pommel emission 4.2 -> 1.0 | `_build_player` |
| `glow_intensity` / `glow_bloom` | 0.5 / 0.08 | **0.15 / 0.0** | `_build_lighting` |
| Ambient energy / colour | 0.62 / #566a8e | **0.26** / #4a5160 | `_build_lighting` |
| Background + fog colour | #0a1322 | **#010206** | `_build_lighting` |
| Cyan sanctuary light | #5fd8ff x1.1 | #8da0c0 x0.5 | `_build_lighting` |

## TASK 3: Look

* **`full_ascii.gdshader`**: `background_color` (0.003, 0.004, 0.007); `saturation` 1.15 -> **0.3**; new `accent_saturation` 1.15
  (bright blue pixels keep colour), `grass_saturation` 0.85 (green pixels keep colour), `ink_floor` (0.006, 0.007, 0.01)
  replacing the hard-coded bluish +(0.02, 0.03, 0.045). Accent / grass masks are computed per cell from the source colour
  (`blue_accent`, `grass`), so tune their `smoothstep` thresholds there if grass desaturates in the dark.
* **Scrolling letters** (top-right): `scroll_text_strength` 0.3 (0 = off), `scroll_text_rect` (0.70, 0, 1.0, 0.30),
  `scroll_text_fade` 0.07, `scroll_text_speed` 1.0, `scroll_text_first_glyph` 32 and `scroll_text_glyph_count` 30
  (atlas indices of the letters / digits / `#`). Random per-cell letters, per-column scroll speed, faded at all edges.
* **Kael**: grey-white from the shader (`body_saturation` 0.2, `albedo_gain` 2.4, `albedo_max` 0.7). Tiny blue glints
  (`glint_color`, `glint_energy` 1.2, `glint_amount` 0.05, `glint_density` 220, `head_glow` 0.22) only in the hood opening,
  at the hands and along the hem; masks are in the fragment function of `kael_skin.gdshader`.
* **Trees / buildings / sky**: tree tints #4a5a6e / #2c3a48 / #2f3f4d (were teal), leaf emission 0.3 -> 0.05, bark #26282e;
  hall walls #2a2f3c, plinth #323847, steps #414757, roofs #141824 / #272f42, ridge #30384c, boundary wall #232834,
  lantern / gravestone / kerb / pillar / path-slab stones darkened; window emission 2.6 -> 1.6; crystal emission 2.2 -> 1.0
  and their lights 0.8 -> 0.4. All in `_build_architecture`, `_build_tree`, `_build_vegetation`, `_build_ground`,
  `_build_path_dressing`, `_build_gravestone`, `_build_lantern`, `_build_crystals`.
* **Ground**: `sanctuary_ground.gdshader` palette (`turf_dark`, `turf_light`, `moss_tint`, `earth`, `flagstone`) is now
  near-neutral and very dark, new `ground_dim` 0.8; the pale-green tuft colour is dimmed. The ASCII pass therefore draws
  only sparse, dim glyphs there.
* **Grass**: blades are thinner (0.06 -> 0.035 wide), slanted (tilt +-0.3 -> +-0.6 rad), muted green, and sway via
  `grass_sway.gdshader`: `wind_strength` 0.16 m, `wind_speed` 1.2, `wind_dir` (1, 0.35), `gust_scale` 0.32,
  `flutter_strength` 0.035, `tip_darken` 0.65. Colour is stored per instance in MultiMesh **custom data**
  (`use_custom_data`), not instance colour.

## Before / after screenshots

Not produced, see the top of this file. To capture them:

```
# AFTER (this version)
godot --path . res://tools/kael_shots.tscn -- --out=/tmp/shots --tag=after
# BEFORE: restore the original project (your zip), then run the same command with --tag=before
```

Output: `<tag>_idle.png`, `<tag>_walking_0/1.png`, `<tag>_running_0/1.png`, `<tag>_attacking.png`, `<tag>_combo_0/1.png`.
Needs a window or xvfb with GL (`--headless` renders nothing). The tool drives `_animate_kael` by hand with the physics loop frozen.

## Not verified (everything that needs Godot)

1. **None of the GDScript or the three shaders has been compiled or run.** A typo or a stricter-than-expected
   shader-language rule would show up as an error on first launch.
2. **Real screenshots**: none. I have not seen how any of this reads through the ASCII pass.
3. **Tangents / normal map**: the skin shader uses `NORMAL_MAP`. I rely on the glTF importer having generated tangents
   (it does for materials with a normal texture); if the mesh has none, set `normal_strength` to 0.
4. **Weights are approximations from silhouettes.** The numpy port shows plausible leg / arm / hem motion, but the
   cloak overlaps the sword-side arm, so that arm may drag a bit of cloak, and large arm angles (combo raise 1.7 rad)
   will stretch the shoulder. Reduce `kael_combo_arm_raise` or widen the shoulder fade if it looks bad.
5. **Which arm is the sword arm** is derived from the GLB node rotation (model -X ends up on Kael's right, where the sword
   pivot sits). If the slash swings the wrong arm, swap `arm_pitch_a/b` in `_animate_kael`.
6. **Glints** use UV-cell hashing on masks tuned by eye from the silhouettes; head / hand / hem positions are estimates.
7. **Look balance**: with ambient 0.26 and darker albedo the scene may now be too dark, or the grass colour mask may
   fail in the dark (lower the thresholds on the `grass` line of `full_ascii.gdshader`, or raise the grass colours in
   `_build_vegetation`). Kael's pale look depends on `albedo_gain` and the lights; I could not tune it by eye.
8. **ASCII presets** (F1) override `contrast`, `brightness`, `gamma`, `color_intensity`, `cell_fill`, `edge_strength`,
   `effect_strength`; they do not touch the new uniforms, but they do affect the final look.
9. **Wind phase** uses engine `TIME`, so grass keeps moving while the game is paused.
10. **Gameplay**: no combat, aim, camera, cooldown or collision code was touched. The only gameplay-adjacent change
    is that `sword_pivot.position` is now set every frame (lean / bob follow), where it was previously set once. I have not
    played it.
