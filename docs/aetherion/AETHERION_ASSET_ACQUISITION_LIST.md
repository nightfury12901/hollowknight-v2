# Aetherion: asset acquisition list

25 December 2026. This was a read-only audit. Nothing was downloaded, and no scene, script or model was changed.

**Result: 25 downloads, all free for commercial use, about 583 MB in total.** The first eight (95 MB) make the biggest difference. Most of Aetherion's architecture and all its sky structures can stay. The region mainly needs real surfaces, real plants, real instruments and better room props.

## How this was checked

| Item | What I did |
|---|---|
| Playthrough | Looked at 43 still frames spread across `recordings/aetherion.mp4` (11:15) |
| Project | Listed the 155 `ae_*` models and their Blender sources, `aetherion_art.gd`, shaders, `assets/megascans`, `megascans_inbox`, `megascans_unpacked_1219b`, `AETHERION.md` and the pre-production blueprint. Sources were listed, not opened one by one in Blender |
| Poly Haven, ambientCG | Read each asset's live catalogue entry and page, its file sizes, and the site's licence page |
| Sketchfab | Read each model's live record: creator, licence, downloadable flag, face count, animation count. Looked at its preview picture |

**What I could not check without downloading:** mesh cleanliness, bone names, skin weights, and how each file looks in Godot. Sketchfab sizes are the site's own figures for the glTF archive and may differ from the file you receive.

## Licences

| Licence | Commercial game | Credit |
|---|---|---|
| **CC0** (all of Poly Haven and ambientCG; some museum scans) | Yes | Not required |
| **CC BY 4.0** (Sketchfab "CC Attribution") | Yes. Sketchfab states: "Author must be credited. Commercial use is allowed." | **Required.** I will add each one to `CREDITS.md` |

Licence pages: [Poly Haven](https://polyhaven.com/license), [ambientCG](https://docs.ambientcg.com/license/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## What the footage shows

| Time | Problem | Fix |
|---|---|---|
| 1:10 | Crates, barrel and sacks are the Sanctuary's | Aetherion packing props |
| 1:40, 3:00 | Stone reads as painted; grass is thin and one shade | Real limestone surface, real turf |
| about 3:15 | Orin's workshop has plain blocks for books, in turquoise, red and white | Real books, scrolls and instruments |
| about 4:00–5:30 | Every window is flat navy; gilt bars are thick, with ragged edges | New window model and glass material |
| about 6:00–10:00 | Rooms are large, dark and almost empty | Instruments, shelves, lamps |
| about 8:15 | The bridge winch is a fat, smooth "rope" drum | New winch |
| 11:08 | Gold on the great rings is noisy and yellow, with no wear pattern | Real worn gold and bronze |

---

# 1. Inventory

## Architecture

| Need | Status | Decision |
|---|---|---|
| Limestone houses, towers, gate, rotunda, façade, keep, viaduct | ALREADY AVAILABLE | The `ae_city_*` kit has the right shapes. It needs a new surface, not new models |
| Arches, domes, bridges, piers, stairs, balustrades | ALREADY AVAILABLE | `ae_city_bay_*`, `ae_great_dome`, `ae_city_bridge`, `ae_city_stairs`, `ae_balus` |
| Column shafts | ALREADY AVAILABLE | `ae_city_column` |
| Column capitals | NEEDS REPLACEMENT, DOWNLOAD | Item 12: a real marble Corinthian capital |
| Statues | ALREADY AVAILABLE | `ae_colossus`, `ae_bearer`, `ae_statue_b`, `ae_fallen_head`, and Megascans `roman_statue` |
| Windows and gilt tracery | NEEDS REPLACEMENT, CUSTOM BLENDER | Build 1 |
| Broken walls and rubble | ALREADY AVAILABLE for loose pieces; CUSTOM BLENDER for broken walls | `ae_frag_*`, `ae_shard_*`; build 5 |
| Interior wall and vault detail | NEEDS REPLACEMENT, CUSTOM BLENDER | Build 2 |

## Terrain

| Need | Status | Decision |
|---|---|---|
| Cliff shapes | ALREADY AVAILABLE | Megascans `massive_nordic_coastal_cliff`, `large_coastal_cliff`, `granite_cliff`, `coastal_cliff_pillar` |
| Cliff surface | NEEDS REPLACEMENT, DOWNLOAD | Current rock is made from grey granite scans. Items 1 and 3 are pale |
| Loose rocks | ALREADY AVAILABLE | `lichen_rock`, `small_granite_rock`, `nordic_forest_cluster_rock_small`, recoloured |
| Floating islands, pinnacles | ALREADY AVAILABLE; CUSTOM BLENDER for undersides | `ae_island_*`, `ae_spire_*`; build 4 |
| Ledges at walkable edges | NEEDS REPLACEMENT, CUSTOM BLENDER | Build 4 |
| Ground cover | NEEDS REPLACEMENT, DOWNLOAD | Items 7–10 |

## Observatory

| Need | Status | Decision |
|---|---|---|
| Great orrery, dome, three great glasses, dials | ALREADY AVAILABLE | `ae_ring_*`, `ae_core`, `ae_great_glass`, `ae_dial`. Puzzle pieces: **their shape and position must not change** |
| Room-size armillary sphere | DOWNLOAD | Item 13 |
| Star globe | NEEDS REPLACEMENT, DOWNLOAD | Item 14 replaces `ae_globe` in rooms. The outdoor lamps stay |
| Astrolabe, measuring instrument, telescope | DOWNLOAD | Items 15–17. `ae_quadrant` and `ae_scope` stay for large outdoor use |
| Gears, counterweights, regulators | CUSTOM BLENDER | Build 3. The free gear sets I found are stylised, very heavy or toy-like |

## Sky infrastructure

| Need | Status | Decision |
|---|---|---|
| Floating structures, sky arches, pylons | ALREADY AVAILABLE | `ae_sky_*`, `ae_city_sky_*`, `ae_rib` |
| Suspended bridge, spans | ALREADY AVAILABLE | `ae_span`. Puzzle piece: do not replace |
| Chains | ALREADY AVAILABLE | `ae_link`; it only needs the bronze surface |
| Lifts, cage, headframe, crane | ALREADY AVAILABLE | `ae_cage`, `ae_headframe`, `ae_liftshed`, `ae_crane` |
| Winch and capstan | NEEDS REPLACEMENT, DOWNLOAD plus CUSTOM BLENDER | Item 21 for the dock; build 3 for the bridge winch |

## Materials

| Need | Status | Decision |
|---|---|---|
| City limestone | NEEDS REPLACEMENT, DOWNLOAD | Item 2 |
| Polished hall stone | DOWNLOAD | Item 4 |
| Dark machine-room stone | ALREADY AVAILABLE | Megascans `black_slate`: colour, normal, roughness and AO |
| Outdoor paving | ALREADY AVAILABLE | Megascans `flagstone_mixed`, `flagstone_wall`, `granite_floor_tiles` |
| Gold | NEEDS REPLACEMENT, DOWNLOAD | Item 5 |
| Bronze | NEEDS REPLACEMENT, DOWNLOAD | Item 6 |
| Green weathered metal | ALREADY AVAILABLE | Megascans `oxidized_copper_sheet` |
| Glass | CUSTOM (material) | Build 1. A texture download would not help |

## Environment

| Need | Status | Decision |
|---|---|---|
| Grass, flowers, low shrubs | NEEDS REPLACEMENT, DOWNLOAD | Items 7–10 |
| Mountain tree | DOWNLOAD | Item 11 |
| Crimson and gold wind-bent trees | ALREADY AVAILABLE | `ae_thorn_*` with the leaf materials. They are part of Aetherion's identity |
| Ivy, moss | ALREADY AVAILABLE | Megascans `english_ivy`, `icelandic_moss_clusters`, `nordic_moss` |
| Clouds, cloud sea, light shafts, waterfalls | ALREADY AVAILABLE | `cloud_sea`, `cloud_bank`, `light_shaft` and the water shaders |
| Distant mountains | ALREADY AVAILABLE | Existing terrain and pinnacles, with items 1 and 3 |
| Sky photograph for metal reflections | OPTIONAL | Option D |

## Props

| Need | Status | Decision |
|---|---|---|
| Lanterns, braziers | NEEDS REPLACEMENT, DOWNLOAD | `ae_lamp` is repeated very often. Items 18 and 19 |
| Candles, books, shelves, scrolls | NEEDS REPLACEMENT, DOWNLOAD | Items 20 and 22, plus the shelf and scroll in Set C |
| Desks, benches, chart tables | NEEDS REPLACEMENT, CUSTOM BLENDER | Shared Sanctuary furniture today. Build 6 |
| Banners | ALREADY AVAILABLE; CUSTOM BLENDER variants | Build 6 |
| Crates, barrels | ALREADY AVAILABLE | Usable in small numbers; build 6 adds instrument cases |

---

# 2. Downloads

Item numbers match the inventory. For Sketchfab, sign in with a free account, choose **glTF**, and pick the **2K** version if offered, otherwise the smallest one above 1K.

**Available formats**

| Site | Formats |
|---|---|
| Sketchfab models | glTF, GLB and USDZ, plus the creator's original file. Only the European Dragon's page names its original format (FBX) |
| Poly Haven models | glTF, FBX, Blend, USD |
| Poly Haven textures | JPG, PNG or EXR maps; choose JPG |
| ambientCG textures | JPG or PNG zip; choose JPG |

**Blender work** in the tables means work I do after you deliver the files.

## Set A: surfaces and plants (11 downloads, about 106 MB)

**Texture settings:** Poly Haven: 2K, JPG, with Diffuse, Normal (GL), Rough, AO and Displacement. ambientCG: the `2K-JPG` zip. 
**Model settings:** Poly Haven: glTF, 2K. FBX, Blend and USD are also offered.

| # | Asset and page | Creator | Licence | Resolution, size | Use in Aetherion | Why this one | Blender work |
|---|---|---|---|---|---|---|---|
| 1 | [Marble Cliff 05](https://polyhaven.com/a/marble_cliff_05) | Amal Kumar | CC0 | 2K, 11 MB | Main mountain and island surface | Pale grey-white, and scanned over a 20 m area, so it will not repeat like tiles | None |
| 2 | [Marble Rock 01](https://polyhaven.com/a/marble_rock_01) | Amal Kumar | CC0 | 2K, 12 MB | The face of every limestone block in the city | Pale, pitted and cracked, with **no block lines**, so our own masonry pattern stays | None |
| 3 | [Marble Cliff 01](https://polyhaven.com/a/marble_cliff_01) | Amal Kumar | CC0 | 2K, 10 MB | Steep faces, broken edges, island undersides | Strong vertical splits | None. It is orange, so I cool the colour in the shader |
| 4 | [Travertine 009](https://ambientcg.com/a/Travertine009) | ambientCG | CC0 | 2K, 9 MB | Polished floors and pillars in the Sanctum and Observatory | Cream stone with soft bands; clearly different from the outdoor stone | None |
| 5 | [Metal 048 C](https://ambientcg.com/a/Metal048C) | ambientCG | CC0 | 2K, 13 MB | Orrery, Crown rings, star reliefs, window bars | Gold with worn and dull patches, not mirror-bright | None |
| 6 | [Metal 008](https://ambientcg.com/a/Metal008) | ambientCG | CC0 | 2K, 18 MB | Gears, chains, lifts, gates | Brown bronze with stains, so working metal separates from ceremonial gold | None |
| 7 | [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01) | Rico Cilliers | CC0 | 2K, 5 MB | Short alpine turf | Low and dense. 224,000 polygons for the set | **Yes:** split into clumps, reduce, make far versions |
| 8 | [Flower Empodium](https://polyhaven.com/a/flower_empodium) | Jenelle van Heerden, Rico Cilliers | CC0 | 2K, 2 MB | Low flowers near paths | Only 5,820 polygons | Light: split and recolour to white |
| 9 | [Flower Heliophila](https://polyhaven.com/a/flower_heliophila) | Jenelle van Heerden | CC0 | 2K, 7 MB | Pale blue flower patches | Fits Aetherion's blue and white | **Yes:** 325,000 polygons, must be cut down heavily |
| 10 | [Shrub 04](https://polyhaven.com/a/shrub_04) | Rico Cilliers | CC0 | 2K, 4 MB | Scrub on ledges and ruins | Sparse, woody and dry | Light: split and reduce |
| 11 | [Western Juniper](https://sketchfab.com/3d-models/western-juniper-e5caa88a902a4ad1a75307718fe2a695) | Valery.Li | CC BY 4.0 | 2K, 15 MB | Old single trees on cliffs | A real high-mountain tree with a thick trunk | **Yes:** 180,000 faces; reduce, bend with the wind, make far versions |

## Set B: Observatory and stone detail (6 downloads, about 357 MB)

Five are real historical objects scanned by *Virtual Museums of Małopolska* (Sketchfab account `WirtualneMuzeaMalopolski`), so they share one quality level. The capital comes from the same source.

All of these are very detailed scans. **Every one needs Blender work:** reduce the polygons, bake the detail into a 2K texture, and remove modern museum parts if there are any.

| # | Asset and page | Licence | Faces | Largest texture, size | Use in Aetherion | Why this one |
|---|---|---|---|---|---|---|
| 12 | [Corinthian capital](https://sketchfab.com/3d-models/corinthian-capital-1b61fd199e744afa9bdb8f46cf843e31) | CC0 | 22,297 | 8K, 22 MB | Tops of columns in the halls and on the plaza | Real worn marble. I rebuild its missing edges and pair it with our shaft |
| 13 | [Armillary sphere (1771)](https://sketchfab.com/3d-models/armillary-sphere-1771-41e23659c75241459eec6477d9e77c93) | CC BY 4.0 | 308,898 | 4K, 59 MB | Centrepiece of the House of Charts, Orin's workshop and the reliquary | Rings, wooden stand and carved base are all complete |
| 14 | [Celestial globe](https://sketchfab.com/3d-models/celestial-globe-341fa8a777e94883841409438756f747) | CC0 | 97,116 | 8K, 60 MB | Archive and gallery | Eighteenth-century globe with its stand. Readable real lettering is repainted with our own stars |
| 15 | [Planispheric astrolabe](https://sketchfab.com/3d-models/planispheric-astrolabe-f6dac1748e964711ad4331767317d7b9) | CC BY 4.0 | 32,021 | 4K, 21 MB | Desks, walls and a large wall version | The lightest scan here |
| 16 | [Astronomical quintant](https://sketchfab.com/3d-models/astronomical-quintant-4b8e17593bd5457aaa958a85c1e5440d) | CC BY 4.0 | 263,280 | 8K, 57 MB | Instrument benches in the Observatory | Dense brass engineering that suits the close camera |
| 17 | [Comet seeker](https://sketchfab.com/3d-models/comet-seeker-51fbdc98be7c4c968c43bcc6a7526f7f) | CC BY 4.0 | 276,424 | 8K, 138 MB | Telescopes on the terrace and spiral gallery | Wooden tube on a tall tripod, so it reads from a distance |

**Interchangeable, so skip:** [Armillary sphere (1828)](https://sketchfab.com/3d-models/armillary-sphere-1828-b57c5788aadb426784b30fc9b6d4cd0f) (CC BY 4.0, 35 MB) can replace item 13. [Astrolabe](https://sketchfab.com/3d-models/astrolabe-530bd21edcdf4c4695cc4c8af856d6bf) (CC0, 138 MB, 515,442 faces) can replace item 15 if you prefer no credit line, but it is far heavier.

## Set C: room props (7 files make up items 18–22, about 95 MB)

| # | Asset and page | Creator | Licence | Resolution, size | Use in Aetherion | Why this one | Blender work |
|---|---|---|---|---|---|---|---|
| 18 | [Medieval braziers](https://sketchfab.com/3d-models/medieval-braziers-l-lights-l-enviroment-fc5c7544dd224365b055febee02bb496) | burnedhrum | CC BY 4.0 | 2K, 14 MB | Courts, stairs, arena edge | Two gilt fire bowls on pale stone stands; 4,974 faces for the set | Light: match our stone |
| 19 | [Metal hanging lantern](https://sketchfab.com/3d-models/metal-hanging-lantern-1bdbe7ea2e5242948f6cd7cccfd7206e) | QwertModels | CC BY 4.0 | 2K, 12 MB | Market, docks, stairs, works | 1,460 faces, so it can repeat | Light: recolour to bronze |
| 20 | [Brass Candleholders](https://polyhaven.com/a/brass_candleholders) | Tina | CC0 | 2K, 32 MB | Desks, Sanctum chambers | Three matching sizes in one file | Light: reduce the largest |
| 21 | [Capstan / Anchor Winches](https://sketchfab.com/3d-models/capstan-anchor-winches-e8537c1d32d4401b91d0332107a4560d) | max_imum | CC BY 4.0 | 1K, 5 MB | Suspended District docks | Two believable hand-turned winches. Textures are only 1K in the site's glTF | Light: new bronze and wood surfaces |
| 22a | [Book Encyclopedia Set 01](https://polyhaven.com/a/book_encyclopedia_set_01) | John Malcolm | CC0 | 2K, 5 MB | Every archive shelf | Real leather books | **Yes:** separate, vary heights, remove spine lettering, recolour |
| 22b | [Wooden Bookshelf Worn](https://polyhaven.com/a/wooden_bookshelf_worn) | Ulan Cabanilla | CC0 | 2K, 10 MB | Archives, workshop | Plain, 10,106 polygons, takes any books | Light: darker wood, bronze corners |
| 22c | [Scroll](https://sketchfab.com/3d-models/scroll-7450e494eb654e9b937bb52724220e77) | FlukierJupiter | CC BY 4.0 | 2K, 17 MB | Desks, chart racks | 1,140 faces | None |

**Count:** 11 in Set A, 6 in Set B, 7 in Set C and the dragon make 25 files. If you want fewer, the comet seeker (17) and the candleholders (20) can wait.

## Optional extras

| Option | Asset and page | Creator | Licence | Size | Use | Note |
|---|---|---|---|---|---|---|
| D | [Kloofendal 48d Partly Cloudy (Pure Sky)](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | Greg Zaal, Jarod Guest | CC0 | 2K HDR, 5 MB | Reflections in gold and glass | The visible sky stays ours |
| E | [Rock Face 01](https://polyhaven.com/a/rock_face_01), [Rock Face 02](https://polyhaven.com/a/rock_face_02) | Dario Barresi; and Rico Cilliers for 02 | CC0 | 2K, 10 and 11 MB | Extra cliff shapes beside paths | 20,174 and 29,566 polygons |
| F | [Modular Columns Library](https://sketchfab.com/3d-models/modular-columns-library-c0393908ae8243bfac1ae331e6156cb1) | TotorLeJaune | CC BY 4.0 | 4K, 66 MB | Ruined colonnades, including 8 broken columns | Overlaps our column; useful for ruins |
| G | [Griffon statue in Tbilisi](https://sketchfab.com/3d-models/griffon-statue-in-tbilisi-e9ce19f72e434d3494d364c59246307a) | nikska | CC BY 4.0 | 8K, 68 MB | Stair guardians | A scan of a real public statue. The scan's licence is clear; rights in the statue itself are **not verified** |
| H | [Tabletop clock](https://sketchfab.com/3d-models/tabletop-clock-17-18th-c-b607847af39f4ef5a99f8f341ba480f4) | WirtualneMuzeaMalopolski | CC BY 4.0 | 8K, 103 MB | One hero prop for Orin's desk | 344,581 faces |
| I | [Treasure Chest](https://polyhaven.com/a/treasure_chest) | Rico Cilliers | CC0 | 2K, 13 MB | The region's caches | 103,330 polygons, needs reducing |

---

# 3. The dragon

**What we have already:** `sky_dragon.glb` has 71,742 triangles, 55 bones and 17 clips: Idle, Rest, Wake, Walk, TakeOff, Fly, Glide, Land, Fold, Unfold, Roar, Bite, Breath, TailSweep, Hurt, Stagger and Death.

- **Skeleton, wing rig, tail rig, clips: ALREADY AVAILABLE.** No free dragon I found offers this many clips with a clear licence.
- **Body: NEEDS REPLACEMENT.** The legs are thin, the neck joins the body like a tube, the skull is too smooth and the scales look like one repeated pattern.

**Recommendation:** use a downloaded dragon for anatomy and skin detail, reshape it into the Astral Warden (bone mask, antlers, bronze collar, star-speckled wings), and move it onto our skeleton.

| Rank | Candidate | Creator | Licence | Faces | Textures, size | Clips | Limits |
|---|---|---|---|---|---|---|---|
| **1** | [European Dragon](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87) | ReginaCachoa | CC BY 4.0 | 42,338 | 4K, 25 MB | 5: idle standing, idle sitting, walk, run, fly | **Best match:** front legs, back legs and separate wings, like ours. No take-off, landing, attack, hurt or death. Shown sitting upright, so its body may need reposing |
| 2 | [Zagmatorah](https://sketchfab.com/3d-models/zagmatorah-an-ancient-dragon-19ad6f2e9d384159a6f686115aebf7a0) | Seth7Santos | CC BY 4.0 | 38,378 | 4K, 72 MB | 1 | The author calls it a "simple rig". Tagged as a wyvern, so its wings appear to serve as front legs: our walk would not fit |
| 3 | [Prowler Dragon Variant Rig](https://sketchfab.com/3d-models/prowler-dragon-variant-rig-7ee71aaf323d426bbbdf28d73d55bbd9) | SuperKapoo913 | CC BY 4.0 | 19,766 | 2K, 15 MB | 3 | Walks on its wings; heavy crawling build, wrong for a sky dragon. Good wing-skin reference |

**Not possible to confirm before downloading:** bone counts, jaw, eye, finger and tail-tip bones, and weight quality.

**Added later on 25 December:** ["dragon rigged"](https://sketchfab.com/3d-models/dragon-rigged-eb958a6e66f542cbb1cbabc4d36f34d9) by empire2ofearth (CC BY 4.0, 37,986 faces, 4K, 30 MB) is now the **first choice**, ahead of the European Dragon. Four legs, separate wings and a long neck; sculpted and rigged by its author; no clips, so ours are used.

**Checked and rejected:**

| Model | Reason |
|---|---|
| "Realistic Dragon Textures" (JazzVincent) | The uploader says they do not know who made the model, so the licence cannot be trusted. It is also tagged as made with AI |
| "Animated Dragon Three Motion Loops" (LasquetiSpice) | Listed here at first. The same 19,544-face mesh is on several accounts, so its real maker is unclear |
| "Red / White / Black Dragon" (GadgetHamster) | The author says the designs are another artist's, for Dungeons & Dragons |
| "icy dragon" (chengzijieczj) | No source information, and it closely resembles a known film monster |
| "Tarisland - Dragon", "Silver Dragonkin (Mir4)", "Velkhana", "Elder Scrolls Blades" dragons, "Alduin", "Drogon", "Rathalos" | Named after commercial games or television. The uploader cannot give those rights away |
| "Skeleton Dragon" (LivindorCreation) | 23 clips, but a low-detail glowing skeleton. The same mesh also appears under another account, so its origin is unclear |

---

# 4. Custom Blender work

All built for Aetherion, using the materials above. Every replacement keeps the size, pivot and collision of the piece it replaces, with the old piece kept for rollback.

| Build | Replaces | Exact pieces |
|---|---|---|
| **1. Windows** | Flat navy panes and thick gilt bars | Round-arched frame in a deep stone recess; main bars 6 cm and small bars 2.5 cm; bevelled edges; small star at the crossing; 24–40 separate panes at slightly different angles. Three sizes, plus one broken version. Glass material: sky reflection outside, pale glow inside, dust at the edges |
| **2. Room kit** | Bare walls in puzzle rooms and archives | Barrel-vault bay with ribs; dome ring with round opening; fluted pilaster; wall niche; carved star-chart panel; base and top mouldings; doorway surround; corner piece |
| **3. Machinery** | Smooth winch and plain mechanisms | Gears with cut teeth in 0.5, 1.2 and 3 m sizes with spokes and hubs; axle, bearing block and bracket; escapement wheel; pendulum; counterweight of stacked bronze discs; bridge winch with a grooved drum, individually wound rope, ratchet and pawl. The winch keeps its puzzle position and reach |
| **4. Rock edges** | Stepped terrain edges and flat island bases | Six ledge caps (3–8 m), two overhangs, three island undersides with hanging spurs and roots, one path-edge set |
| **5. Ruins** | Clean walls that simply stop | Three broken wall ends showing rubble core, two half arches, one collapsed vault bay, one fallen cornice, two rubble fans |
| **6. Furniture and daily life** | Shared Sanctuary furniture | Astronomer's desk, sloped chart table, bench, scroll rack, lens-grinding bench, library ladder, padded instrument case (open and shut), three banners (long, torn, tied), awning, washing line |
| **7. Capital and column** | Plain column tops | Item 12 repaired into a full capital, in clean, worn and broken versions, fitted to our shaft |
| **8. Dragon** | Current body | Candidate 1 reshaped as described above, then checked against all 17 clips. **No fight work** |

---

# 5. Considered and left out

| Asset | Reason |
|---|---|
| `noobozkurt` CC0 columns, braziers, lanterns, sextant | Licence is fine, but the column I opened is tagged AI-generated. You asked for a less generated look |
| Fab / Megascans *Sharp Cliff*, *Limestone Slab*, *Limestone Rubble*, *Travertine Marble* | In our own shortlist as free on 19 December. **Not rechecked today**, and the list above does not need them |
| [Orrery](https://sketchfab.com/3d-models/orrery-44849150982d4c228fca951a66df604f) (buttr_toes, CC BY 4.0) | Shows the real solar system; we already have the great orrery |
| Grass Medium 01, Island Tree 02 (Poly Haven, CC0) | 1.6 and 1.8 million polygons; lighter choices are listed |
| [Treadwheel Crane](https://sketchfab.com/3d-models/treadwheel-crane-1129cebe176442d19aee2ef2459e1e1f) (sheffrator, CC BY 4.0) | No textures; `ae_crane` already serves |

---

# 6. Download order

Put everything in `hollowknight_stage1_wip/megascans_inbox/aetherion/`, one folder per asset. Leave the zips zipped if that is easier.

**First: changes every view (70 MB)**
1. [Marble Rock 01](https://polyhaven.com/a/marble_rock_01)
2. [Marble Cliff 05](https://polyhaven.com/a/marble_cliff_05)
3. [Metal 048 C](https://ambientcg.com/a/Metal048C)
4. [Metal 008](https://ambientcg.com/a/Metal008)
5. [Travertine 009](https://ambientcg.com/a/Travertine009)
6. [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01)
7. [Flower Empodium](https://polyhaven.com/a/flower_empodium)

**Second: the dragon (25 MB)**

8. [European Dragon](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87). Please get the **original FBX** as well as the glTF

**Third: the Observatory and rooms (226 MB)**

9. [Armillary sphere (1771)](https://sketchfab.com/3d-models/armillary-sphere-1771-41e23659c75241459eec6477d9e77c93)
10. [Celestial globe](https://sketchfab.com/3d-models/celestial-globe-341fa8a777e94883841409438756f747)
11. [Planispheric astrolabe](https://sketchfab.com/3d-models/planispheric-astrolabe-f6dac1748e964711ad4331767317d7b9)
12. [Astronomical quintant](https://sketchfab.com/3d-models/astronomical-quintant-4b8e17593bd5457aaa958a85c1e5440d)
13. [Book Encyclopedia Set 01](https://polyhaven.com/a/book_encyclopedia_set_01)
14. [Wooden Bookshelf Worn](https://polyhaven.com/a/wooden_bookshelf_worn)
15. [Medieval braziers](https://sketchfab.com/3d-models/medieval-braziers-l-lights-l-enviroment-fc5c7544dd224365b055febee02bb496)

**Fourth: finishing (262 MB)**

16. [Corinthian capital](https://sketchfab.com/3d-models/corinthian-capital-1b61fd199e744afa9bdb8f46cf843e31)
17. [Western Juniper](https://sketchfab.com/3d-models/western-juniper-e5caa88a902a4ad1a75307718fe2a695)
18. [Marble Cliff 01](https://polyhaven.com/a/marble_cliff_01)
19. [Flower Heliophila](https://polyhaven.com/a/flower_heliophila)
20. [Shrub 04](https://polyhaven.com/a/shrub_04)
21. [Metal hanging lantern](https://sketchfab.com/3d-models/metal-hanging-lantern-1bdbe7ea2e5242948f6cd7cccfd7206e)
22. [Scroll](https://sketchfab.com/3d-models/scroll-7450e494eb654e9b937bb52724220e77)
23. [Capstan / Anchor Winches](https://sketchfab.com/3d-models/capstan-anchor-winches-e8537c1d32d4401b91d0332107a4560d)
24. [Brass Candleholders](https://polyhaven.com/a/brass_candleholders)
25. [Comet seeker](https://sketchfab.com/3d-models/comet-seeker-51fbdc98be7c4c968c43bcc6a7526f7f)

If you only do the first eight, the region will already look clearly different. Integration starts only after you have reviewed this list and delivered the files.
