# Quixel Megascans for The Hollow Crown: evaluation

Date: 2026-12-19. Scope: research, renderer comparison, curated library, import pipeline and the Vareth proof of concept. The user accepted the Fab EULA; the 12 Vareth test assets were downloaded (glTF medium tier / 2K surfaces, 192 MB) and processed. See section 8.

## 1. Renderer: should we leave the ASCII SubViewport?

**Current setup** (`project.godot`):
- `rendering_method = gl_compatibility`.
- 3D renders into SubViewport `LowResolution3D` at 960×540 with no MSAA.
- That viewport is drawn full screen through `sanctuary_ascii.gdshader`, fed by a material pass and a figure pass.
- The Compatibility renderer has no SDFGI, SSIL, SSR, SSAO or volumetric fog.

**What was added:** an opt-in conventional presentation, `--present=3d` (`sanctuary_game.gd`, `_apply_present_3d`):
- The glyph material is removed from the display. The viewport renders at window size with 4× MSAA, plus FXAA on Forward+.
- The material and figure passes are switched off, and the tonemapper becomes ACES.
- Under `--rendering-method forward_plus` it also turns on SSAO, SSIL, SSR, SDFGI and volumetric fog.
- ASCII stays the default, and no gameplay path changed.

**Same gameplay scene, same six framings:** `shots/compare3d/ascii_vs_3d.png` (ASCII | 3D Compatibility | 3D Forward+).

**Frame cost** (`tools/sanctuary/perf.tscn`, this machine):

| Mode | courtyard | bastion | woods | sanctum | bells | average |
|---|---|---|---|---|---|---|
| ASCII (current) | 12.24 | 5.11 | 4.05 | 5.33 | 6.74 | **6.69 ms** |
| 3D, Compatibility | 7.92 | 2.97 | 2.50 | 3.54 | 3.65 | **4.12 ms** |
| 3D, Forward+ (SDFGI, SSAO, SSIL, SSR, volumetric fog) | 6.51 | 5.62 | 4.69 | 6.16 | 5.28 | **5.65 ms** |

**Findings:**
- The ASCII pass is not free. Plain 3D is about 40% cheaper, and the full Forward+ effect stack still costs less than ASCII.
- In plain 3D the current Sanctuary reads as a flat-coloured blockout. The kit uses flat albedo colours and no textures, which the glyph pass was hiding. Megascans surfaces would fix exactly that.
- The lighting was tuned for the glyph shader. The Forward+ Bell Chamber is too dark, and outdoor scenes are slightly washed by the snow-white ground. A 3D lighting pass is needed whatever we choose.

**Recommendation:** make conventional 3D on **Forward+** the target presentation for the Megascans direction.
- Megascans quality depends on normal detail, AO and soft GI. ASCII glyphs throw that away, and the Compatibility renderer cannot draw it.
- Keep ASCII as an optional stylised mode for now (as requested, nothing was removed).
- **Switching the project default is a separate, approved step.** It needs `rendering_method = forward_plus` in `project.godot`, a lighting pass, and textured kit materials for the Sanctuary.
- Forward+ needs Vulkan or D3D12 desktop GPUs, so web export would be lost. Mobile would need the Mobile renderer.

## 2. Godot compatibility of Megascans formats

**Format status:**

| Format | Status | Evidence |
|---|---|---|
| glTF (Fab "GLTF" / "Converted files") | **Use this.** Godot's importer maps glTF PBR onto StandardMaterial3D (albedo, normal, roughness/metallic, occlusion) | Stand-in glTF imported with albedo, normal and roughness wired |
| FBX (Fab "FBX") | **Via Blender only.** Godot 4.8 opens the FBX (ufbx), but Fab's FBX holds geometry only, so it arrives untextured, with LODs mixed in and in centimetres | Stand-in FBX imported directly: mesh only, no textures, size 0.02 m. Through `megascans_prepare.py`: all four maps including AO, correct 2.25 m size, LOD1 dropped |
| Texture sets (surfaces) | Fine. JPG/PNG maps import as Godot textures; normal maps are auto-detected | Same imports |
| `.uasset` / Unreal-only listings (Megaplants, some tree packs such as European Beech, "Megascans Sample" environments) | **Not usable** | Listing data: "Included formats: Unreal Engine 5.1–5.6". The prepare script rejects `.uasset` input |

**Conventions to keep:**
- Normal maps are OpenGL (+Y), as Godot expects. If only a DirectX normal is supplied, the script flips green.
- Godot reads Roughness directly; Gloss is inverted when Roughness is missing.
- Displacement, Cavity, Specular, Bump and Fuzz are ignored. StandardMaterial3D has no slot for them, and real-time displacement would need tessellation, which Godot does not have.
- Foliage uses opacity as alpha scissor (`--foliage`).

**LODs:**
- Godot generates mesh LODs on import (`meshes/generate_lods=true`), confirmed on a control mesh.
- It **did not** generate LODs for the stand-in rock. That rock has seam-heavy smart-UVs, and seams lock vertices during simplification.
- Real scans must be checked case by case. Where LODs fail, the fallback is visibility ranges (HLOD) or a Blender decimate step.

## 3. Fab: workflow, formats, resolutions, licence

**Status:** Megascans are free on Fab. The library was re-released free in November 2026, about 23,000 assets.
- Every Quixel listing I sampled is priced Free.
- Each offers two licence tiers, **Personal** and **Professional**, both at price 0; a few add "UEFN – Reference only".

**Download workflow:** listing page → Download → choose format → (first time) accept the Fab EULA → zip.
- The quality tier and default format can be set in Fab settings; Fab in Launcher can also export.
- Downloads need an Epic account. The browser pane is already signed in; I did **not** accept the EULA.

**Formats by kind:**
- 3D assets: FBX, glTF and "Converted files" (glTF/GLB/USDZ), sometimes a ZBrush source.
- Surfaces: a texture set or glTF.

**Resolutions:**
- Scans are around 5,400–6,300 px/m (3D) and 8,192 px/m on a 1×1 m scan (surfaces).
- Fab picks the texture size from the quality tier chosen at download.
- **Download the medium tier, never the high/8K tier,** then cap at 2K/1K/512 in `megascans_prepare.py`.
- Example of what to avoid: the Mossy Chapel Arch ZBrush source is 726 MB. The glTF route is far smaller.

**Licence (Fab Standard License summary):**
- Commercial use is allowed, and use is not limited to Unreal Engine.
- No credit is required.
- Assets can be modified and shipped inside a game.
- Assets must not be redistributed standalone. Sharing with collaborators through a private repository is allowed.

**Consequence for this repo:**
- `.gitignore` now excludes `assets/megascans/**` (except `library.json`) and `megascans_inbox/`. The GitHub repo must not carry the raw or processed asset files.
- For a team, use a private store or Git LFS in a private repository.
- The legal text was not read in full; the facts above come from Fab's summary.

**Scale:** scans are real-world size.
- The Mossy Chapel Arch is 2.5 m and a Beech trunk is 2.9 m.
- Monumental God of War-style scale comes from **uniform** upscaling (×2–4) and kit-bashing, never non-uniform stretching, which smears texel density. Our Order kit stays for designed architecture.

## 4 and 5. Curated library

`assets/megascans/library.json` is the curated shortlist.
- Every entry has a Fab uid, a category (rocks, cliffs, architecture, vegetation, surfaces, ruins, props or details), its use in Eldoria, and its real size and texel density where Fab lists them.
- It came from targeted searches against each region's material language in `ENVIRONMENT_ART_BIBLE.md` and `REGION_DESIGN.md`, not a bulk download.

| Region | Picks | Character |
|---|---|---|
| Vareth (test set) | 12 + 8 later | jungle roots over masonry, fallen tree, beech trunk, chapel arch, church ruin pillars and stairs, mossy rock formation, lady fern, mossy forest floor, black slate, oxidised copper, mossy stump |
| Last Sanctuary | 8 | granite cliffs, scree, snow piles, granite tiles, damaged castle wall (terrain only; Order architecture stays ours) |
| Aetherion | 7 | sharp cliff, limestone slab and rubble, Roman limestone, travertine, white stone wall, statue pillar |
| Ashen Reach | 9 | dolerite and lava cliffs, lava spire and outcrop, lava sand, coal ash, burnt forest floor |
| Drowned Kingdom | 7 | coastal rock formations and shelves, wet stone, broken shells, seaweed cards |
| Frostbound | 6 | ice cliffs, snow hill and piles, glacier surface, volcanic tundra rocks |
| Hollow Depths | 8 | cave columns and eroded stone, cave and mine walls, mine tunnel, mine cart, amethyst and quartz |

Excluded: "Old Mine" and the "Megascans Sample" environments are Unreal project samples, and the European Beech pack is Unreal-only.

## 6. Pipeline and tests

**Files:**
- `tools/blender/megascans_prepare.py`, which:
  - takes one Fab download folder in and writes one GLB out
  - imports the glTF (preferred) or the FBX, keeping LOD0 only
  - wires loose maps, including AO into the glTF occlusion slot
  - applies scale and puts the origin at the bottom centre
  - caps textures (`--tex=`)
  - adds a Godot collision proxy (`-convcolonly` convex hull or `-colonly` decimated trimesh)
  - prints a JSON report
- `tools/megascans/megascans_probe.gd` reports triangles, LODs, PBR maps, alpha mode, collision shapes and real size for every asset under `assets/megascans`.

**Results** (stand-in package: Blender-made rock plus generated maps, laid out like a Fab download; **not a Megascans asset**):

| Path | Tris | Maps | Collision | Size |
|---|---|---|---|---|
| FBX → Godot directly | 20,480 | none | none | 0.02 m (wrong) |
| FBX → `megascans_prepare.py` → GLB | 20,480 | albedo, normal, roughness, AO | ConvexPolygonShape3D | 2.25 × 2.12 × 1.75 m |
| glTF → `megascans_prepare.py` → GLB | 20,480 | albedo, normal, roughness | ConcavePolygonShape3D | 2.25 × 2.12 × 1.75 m |

**Not yet tested with real Megascans:** texture memory, draw calls, LOD generation, frame time with a dressed scene, and lighting response. These are blocked only on downloading.

## 7. Vareth proof of concept

`scenes/vareth_poc/vareth_poc.tscn` is a standalone scene: a forest-swallowed civic gate in a root ravine.
- **Layout:**
  - the chapel arch ×3.6 as the gate
  - church-ruin pillars, with jungle roots pouring over the masonry
  - wet stairs below
  - beech trunks as dark vertical bars
  - mossy rock ravine walls
  - a fallen tree as a root bridge
  - the ring of stumps from the deliberate old clearing
  - a fern MultiMesh
- **Lighting and atmosphere:** a broken canopy for light shafts, warm Hearthward lamps, a copper-green bounce light, and AgX tonemapping. Under Forward+ it adds volumetric fog, SDFGI, SSAO, SSIL and SSR.
- Kael is normalised to 1.85 m for scale.
- Assets are loaded by library id from `assets/megascans/vareth/`.
- Anything missing is drawn as a grey block at the asset's real dimensions, and the frame is stamped "STAND-IN".
- Current render, all stand-ins: `shots/vareth_poc/blockout/_sheet.png`. This proves layout, scale and lighting setup only, not the Megascans look.

## Next step (needs the user)

1. In the browser pane (already signed in to Fab), the user accepts the Fab EULA themselves.
2. Download the 12 Vareth test assets in `library.json` → `regions.vareth.assets`: glTF, medium quality tier, into `hollowknight_stage1_wip/megascans_inbox/<id>/`.
3. Run, for each: `blender -b --factory-startup --python tools/blender/megascans_prepare.py -- megascans_inbox/<id> assets/megascans/vareth/<id>.glb --tex=2048` (add `--foliage --collision=none` for the fern, `--tex=1024` for props).
4. Then run `--import`, the probe, the POC shots under Forward+, and a frame-time pass. Tune the fog, shafts and canopy against real textures.

## 8. Real-asset results (Vareth test set)

**Download format.** Fab's "Converted files → gltf_mid" zip holds `<name>_Mid.gltf` and `.bin`, plus `textures/*_2K_albedo.jpeg`, `*_normal.jpeg` and `*_orm.png` (packed occlusion, roughness and metallic). This is exactly what Godot's glTF importer expects. Exceptions:
- **Lady Fern:** only FBX is offered (9 variants × 3 LODs plus loose maps), so it goes through the Blender route.
- **Surfaces:** these are `_2k.zip` texture sets. `tools/megascans/make_surface_materials.gd` turns each into a triplanar StandardMaterial3D in `assets/megascans/surfaces/<id>.tres`, which can be put on any kit mesh with no UV work.

**Pipeline fix.** Fab's glTF puts a 0.01 scale (centimetres to metres) on a parent node. The first run lost that and produced 100× assets. `megascans_prepare.py` now keeps the world transform.

**Probe** (`megascans_probe.gd`): all 9 meshes pass.

| Asset | Tris (LOD0) | Godot LODs | Maps | Collision | Size (m) |
|---|---|---|---|---|---|
| ancient_temple_jungle_roots | 4,887 | 5 | albedo, normal, roughness, AO | none | 2.33 × 0.39 × 1.31 (flat root mat) |
| beech_tree_trunk | 4,139 | 5 | all | convex | 1.36 × 2.86 × 1.57 |
| lady_fern | 3,064 | 4 | all plus alpha | none | 1.89 × 1.01 × 1.94 |
| large_fallen_tree | 3,944 | 4 | all | trimesh | 6.80 × 1.00 × 3.16 |
| medieval_church_ruin_pillar_01 | 5,564 | 7 | all | convex | 0.68 × 1.00 × 0.67 (modular drum) |
| medieval_church_ruin_stairs_01 | 4,964 | 6 | all | trimesh | 1.19 × 0.80 × 1.49 |
| mossy_chapel_arch | 12,888 | 5 | all | trimesh | 2.49 × 2.56 × 0.83 |
| mossy_rock_formation | 5,088 | 5 | all | trimesh | 3.28 × 1.42 × 1.63 |
| mossy_stump | 6,354 | 5 | all | convex | 2.08 × 0.88 × 1.45 |

- Real scans **do** get automatic LODs. The earlier stand-in failure came from its own UVs.
- The medium tier is light (3–13k triangles), so a full region is affordable.

**Vareth proof of concept.** `shots/vareth_poc/megascans_v2/_sheet.png`, under Forward+:
- 6.0 ms per frame (165 fps)
- 130–220 draw calls
- 0.3–0.5 M primitives
- Godot reports about 1.1 GB of texture memory. That figure includes the SDFGI and volumetric-fog buffers and render targets, not just asset textures.

What works:
- the scanned beech trunks with buttress roots as dark vertical bars
- the photogrammetry arch, stacked pillar drums, stair and stump ring
- the fern MultiMesh

Still to do:
- **Slate walls:** our box walls with the slate surface read as flat grey at this distance. They need real kit geometry (chamfered blocks and trim), or the slate tiled at a larger scale with an albedo boost.
- **Trunk tops:** they show as cut ends. They need the canopy (Vareth's canopy is meant to be broken shafts) or taller trunks hidden by foliage.
- **Ground:** it reads as flat green from distance. It needs a detail texture, vertex/height variation, or Terrain3D.
- **Light shafts:** they are present but weak. The canopy should be leaf cards rather than slabs.
- **Fern backfaces:** close ferns show black backfaces against the sky. The fix is a backlight/translucency material tweak.

## 9. Sanctuary dressing (14 user-downloaded assets)

**Assets.** 12 meshes went to `assets/megascans/sanctuary/`:
- cliffs: granite cliff (29 m), massive Nordic coastal cliff
- rocks: small granite rock, lichen rock, Nordic forest cluster rock
- snow: rocky snow pile, snow embankment
- walls: damaged castle wall, mossy stone wall
- ground cover: Icelandic moss clusters, Nordic forest ground patch root
- English Ivy

Two surfaces were added: granite floor tiles and Nordic moss. All 12 meshes pass the probe, with full PBR maps and 3–7 LODs.

**Package handling:**
- Fab's `_ue_mid` packages ship B/N/ORM textures. For the surfaces, the DirectX normal was converted to OpenGL with a green flip.
- English Ivy uses the bundled `standard/*_nonUE.gltf`. The script now prefers it.

**Placement** (`scripts/world/sanctuary/megascans_dressing.gd`, added after the region is built). About 750 instances, placed by raycasting the real level:
- **Where:** only inside the walkable outdoor zones, at least 2 m outside every `CLEAR_ZONE` and 4.5 m from every interactable. Underground interiors are skipped.
- **Footing:** every spot needs solid ground at the same height all around, so nothing hangs off wall tops.
- **Edge pieces:** snow, rocks, moss, roots, wall fragments and ivy sit only within 2.6 m of a wall, set against it.
- **Open scatter:** small rocks grow in clusters on terrain only, never on paving.
- **Backdrop:** cliffs ring the map rim.
- **Collision:** none on any piece, so no path, puzzle or camera can be blocked.
- **Rendering:** MultiMeshes are split into 24 m chunks so culling, LOD and distance fade work locally.
- **Off switch:** `--no-dressing`.

**3D presentation:** the kit "paving" shader is swapped for the scanned granite tiles on 115 meshes. ASCII mode keeps the procedural shader.

**Checks:**
- parse 0 errors
- playtest 106/106
- continue test 4/4
- camera audit not rerun: the dressing adds no camera-layer collision, which is what the audit measures

**Frame time:**

| Mode | courtyard | bastion | woods | sanctum | bells | average |
|---|---|---|---|---|---|---|
| ASCII, before | 12.24 | 5.11 | 4.05 | 5.33 | 6.74 | 6.69 ms |
| ASCII, dressed | 15.71 | 5.88 | 4.83 | 6.05 | 7.96 | 8.09 ms |
| 3D Forward+, before | 6.51 | 5.62 | 4.69 | 6.16 | 5.28 | 5.65 ms |
| 3D Forward+, dressed | 8.26 | 7.08 | 5.92 | 7.11 | 6.32 | 6.94 ms |

- The first unchunked version cost 10.6 ms (ASCII) and 9.3 ms (3D) on average.
- The ASCII material pass draws the dressing a second time to pick glyph families.

**Shots:**
- 3D: `shots/dressing/3d_final/_sheet.png`
- ASCII before and after: `shots/dressing/ascii_before_after.png`

**Biggest remaining gap:** the photo-scanned dressing next to the flat-colour Order kit. Giving the kit walls and monuments scanned surfaces (and real carved-stone meshes) is the next step for the 3D look.

## 10. Round 3: firs, Order frontage, samurai Sentinel, 3D by default

**User downloads** (23 files; Fénis Castle was not among them):
- 16 Quixel pieces: church-ruin arches 01/02/04, a ruin door, a weathered door frame, an iron gate fence, modular and castle walls, a ruin column, a chapel pillar, a Roman statue, a decorative statue pillar, castle stairs, a spruce trunk, a dead tree, a pine stump, a fallen pine and a cobble.
- Rocky Forest Floor (surface).
- Death Samurai Character (glTF), Ancient Tunnel (`ancient_arch`, glTF), the Fir trees pack (`.blend`) and Mobile Trees Model (FBX, kept for Vareth).

**Processing:**
- Every mesh goes through `megascans_prepare.py`. It gained a `--decimate=` option: the samurai went from 194k to 45k triangles, and the tunnel from 960k to 160k.
- `tools/blender/export_fir_pack.py` exports the 9 firs (LOD0 only, 0.5k–13k triangles). The `.blend` is opened with `--disable-autoexec`, and it contains no scripts.
- Probe: all 41 assets pass.

**Sanctuary** (`megascans_dressing.gd`, about 1,565 instances plus 712 firs):
- **Firs replace the low-poly cone pines tree for tree**, matching position and height. The old trunk colliders and camera columns still fit, and the old batches are hidden rather than deleted.
- **New "facade" role:** arches, doorways, the iron gate, columns and statues are set flush on flat kit walls as blind arcades and carved frontage. Each needs a wall at least as tall as the piece and 7 m spacing from the others.
- **New "woods" role:** spruce trunks, dead trees, pine stumps and fallen pines are placed in the woods, shrine and gorge only.
- **Foliage materials:** per-surface materials are preserved (bark and branches); foliage uses two-sided alpha scissor.
- **Sentinel:** the Corrupted Sentinel wears the samurai armour (`_dress_sentinel_samurai`). It is a static mesh, so the fight's whole-body lean drives it and no rig is needed. `--no-samurai` turns it off.

**Presentation:**
- At the user's request, conventional 3D is now the default and `project.godot` uses **Forward+**.
- ASCII is opt-in with `--ascii`. Its code and files remain until the user confirms deleting them. Backups: `_backup_before_sanctuary_20261218/project_pre_forwardplus.godot` and the matching `*_pre_3d_default.gd` copies.

**Checks:**
- **Parse:** clean.
- **Playtest:** one run had 105/106. The failing check was "arena door opens after the record", underground where there is no dressing. Two reruns, one with and one without dressing, both passed 106/106, so it is an intermittent timing check.
- **Continue test:** 4/4.

**Performance caveat:** late measurements ran while the user's browser (Fab 3D viewers) was loading the machine. ASCII with no dressing and no samurai measured 12.3 ms against the morning's 6.7 ms. The ASCII numbers in that window are therefore not comparable. In 3D the full set measured about 7.5 ms on average, with every view at or above 100 fps.

**Not done:**
- The Ancient Tunnel is processed but not placed. It needs an authored location, its orientation still needs checking, and it is heavy even at 160k triangles.
- Castle stairs and the cobble are processed but not placed.
- Fénis Castle was not downloaded.

## 11. ASCII renderer removed (2026-12-19, user decision)

The ASCII renderer has been removed at the user's request. The game is now conventional 3D only, on Forward+.

**Removed:**
- **Shaders:** `assets/shaders/full_ascii.gdshader` and `sanctuary_ascii.gdshader`.
- **Glyph atlases:** `assets/ui/ascii_glyph_atlas.png` and `sanctuary_glyph_atlas.png`.
- **Atlas builder:** `tools/ascii/`.
- **Old script copy:** the unused duplicate `scenes/visual_prototype/pixel_ascii_game.gd`.
- **Base game class** (`scripts/visual_prototype/pixel_ascii_game.gd`):
  - glyph presets, the F1 preset key and `--preset=`
  - the glyph-grid sizing code
  - the 960×540 low-resolution render
- **Base game class, new render setup:** the world now renders at full window resolution with 4× MSAA, plus FXAA on Forward+.
- **`sanctuary_game.gd`:**
  - the Sanctuary glyph presets and the `--ascii-set` / `--ascii-preset` tuning flags
  - the material and figure passes
  - the per-frame glyph uniforms and the zone colour-grade plumbing
  - the `--ascii` flag
- **Kept:** the 3D look (ACES, glow, SSAO, SSIL, SSR, SDFGI, volumetric fog), now as `_apply_3d_look()`.
- **Dressing:** firs are always used.

**Not changed:**
- **File and scene names** (`pixel_ascii_game.gd`, `hollow_crown_pixel_ascii.tscn`). They are referenced by the menu, the tools and their `.uid` files, and renaming them is a separate low-value risk.
- **Old 2D prototype:** `scenes/world/game.tscn`, `scripts/world/game.gd` and `scripts/world/ascii_world.gd`. Nothing references them.
- **The `kael_*` side-project copies** and the `grade_lo`/`grade_hi` zone data, which is now inert.

**Backups:** `_backup_before_sanctuary_20261218/ascii_removal_20261219/`.

## 12. Underground lighting for 3D (2026-12-19)

**Cause:** SDFGI (Forward+) replaces the ambient term with traced bounce light. The sealed archive and sanctum rooms had almost nothing to bounce. Average screen brightness, out of 255: Counterweight Hall 4, Stacks entrance 5, archive hall 13, Bell Chamber 26. The courtyard measured 99. SSAO and volumetric fog were measured too and are not the cause.

**Fix** (`sanctuary_game.gd` `_update_zone`):
- SDFGI turns off while Kael is underground (`underground_mix` ≥ 0.5).
- Underground ambient light is multiplied by `UNDERGROUND_AMBIENT_3D = 2.6`, eased in with `underground_mix`.

**Results:** Counterweight Hall 47, Stacks entrance 46, archive hall 53, Bell Chamber 69, Sanctum 96. The courtyard is unchanged at 99.

**Checks:** parse clean, playtest 106/106, continue 4/4, average frame time 7.46 ms. Underground rooms got faster (5.3–5.5 ms) because SDFGI is off.

**Shots:** `shots/underground/_before_after.png`.

## 13. Blockout pass and Sentinel boss (2026-12-19)

**Re-skin** (`assets/shaders/scan_triplanar.gdshader`, `scripts/world/sanctuary/scan_reskin.gd`):
- World-space triplanar PBR from the scanned surfaces we have (granite floor tiles, black slate, rocky forest floor, nordic moss).
- Each surface is gain-matched (`albedo_mul` = designed colour / measured scan average), so every place keeps its colour identity.
- Optional moss or snow top layer in noisy patches. Procedural running-bond ashlar (staggered blocks, chipped joints, per-block tone) gives the kit walls real coursing, plus weathering streaks.
- Applied to:
  - all 8 kit stone materials, swapped in place, so draw calls don't change
  - the imported terrain, cliff and ruin materials (245 surfaces)
  - the stone palette of the Blender monuments (`monuments.gd`)
- Roughness and AO read only the dominant projection.

**Statues:** `kit.statue()` pawn figures (cylinder, sphere and prism) are replaced by the scanned Roman statue. Plinths, swords (puzzle clues), names and the cylinder collider are kept.

**Wall feet** (`megascans_dressing.gd` `_wall_feet`):
- Every kit wall is dressed along both faces where it meets the ground.
  - Outdoors: snow banks, snow-capped rubble, lichen rock and moss.
  - Indoors: lichen rock, moss and roots.
- Ivy hangs from tall outdoor walls.
- Pieces hug the face with no collision, skip door jambs, and keep clear of interactables and puzzle zones.
- Free random scatter was cut by about half in favour of this.

**Ancient Tunnel scan:** still unplaced. At 9.3 m wide it would clip the 6 m Ancient Way and the far door.

**Sentinel boss** (`tools/blender/rig_samurai.py`, `scripts/world/sanctuary/sentinel_boss.gd`):
- The Death Samurai is rigged with 19 bones, fitted to its A-pose, and skinned by distance per body region. Output: `death_samurai_rigged.glb`.
- A procedural model-space pose layer gives: guard, overhead wind-up and strike, sweep wind-up and strike, crouch, leap, stagger, kneel, salute, plus a walk cycle and breathing.
- It wields a corrupted nodachi in its right hand.
- Fight:
  - 420 HP, up from 150.
  - Intro address.
  - Phase 1: overhead cleave and wide sweep, each with its own telegraph.
  - Hyper-armour: only a poise break staggers it, for a 1.5 s punish window.
  - Phase 2 below half health: a 2.6 s kneel, then faster wind-ups, a three-strike combo and a leaping slam on Kael's position.
  - Death line.
- Lines are in the Sentinel's existing voice ("keeping its last order"). No new lore.

**Checks:**
- Parse clean.
- Playtest 106/106. The arena-door check now polls for up to 1 s instead of a fixed 3 frames; it had been flaky under load.
- Continue test 4/4.
- Vareth link test passes.

**Perf:** 10.4 ms average, up from 7.5 ms; 78–121 fps. The triplanar sampling is the main cost.
