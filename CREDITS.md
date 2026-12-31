# Credits

## Third-party models

- **First Varynth (kept, used with `--old-sword`)**: This work is based on "Sword" (https://sketchfab.com/3d-models/sword-39e4920c62a34b37a7b5b2f346210c8f) by vedoxox (https://sketchfab.com/vedoxox) licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/)
  - Files: `assets/weapons/sword_vedoxox/` (licence text in `license.txt`). Rescaled and re-oriented in code to sit in Kael's grip; the mesh itself is unchanged.
- **Sylvaxe (the Corrupted Sentinel's axe)**: "FREE Axe Sylvaxe [Stylized Fantasy]" by Wrotzal, from Fab, under the Fab Standard licence.
  - Files: `assets/weapons/sylvaxe/` (glTF as exported by Fab). Scaled and re-oriented in code (`sentinel_boss.gd`) to sit in the Sentinel's grip at the halberd's reach; the mesh and textures are unchanged.

## Kael Varyn and the human cast
- **Body base, face shapes, skeleton weights, skin, eyes, brows and lashes**: MakeHuman / MPFB system assets and the `skins02` pack (http://static.makehumancommunity.org), CC0 1.0. Reshaped into Kael, the named people, the townspeople and the human-shaped enemies. Outfits, armour, weapons, Varynth (`assets/weapons/varynth/`, `assets/weapons/varynth_v5/`), most hair, and their textures are original, made by `tools/blender/people/`. Beasts, golems, the stag, the moths, the Corrupted Sentinel and the Astral Warden are original sculpts from the same folder. So is everything in the later overhaul: Kael v5 with his scabbard, the sky dragon, every model named `_v2`, the Sentinel's halo and blades, and the Monarch's face, crown and roots (`monarch_growth.glb`). No outside model was used for them.
- **Body animations**: "Universal Animation Library" and "Universal Animation Library 2", Standard editions, by Quaternius (https://quaternius.itch.io), CC0 1.0. Retargeted to each character's skeleton and re-timed to the game's attacks.

## Scanned surfaces and props

- Quixel Megascans assets (via Fab, Megascans licence) under `assets/megascans/` and `assets/vareth/textures/`.

## Rootbound Monarch (humanoid, v3)
The Monarch's body is based on "Forest Guardian Golem - PNG to STL - Snapshapy" (https://sketchfab.com/3d-models/forest-guardian-golem-png-to-stl-snapshapy-c68f456e1a3e4a259fff2a88e5affded) by Bram Mishra (https://sketchfab.com/brammishra43), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Modified: decimated, retextured, re-sculpted with added armour, roots, crown and Growth core, rigged and animated (tools/blender/monarch_golem_prep.py, tools/blender/build_monarch_golem.py). In game its added crown, tubes and gems are now covered by an original second skin on the same skeleton (tools/blender/people/monarch_growth.py).

## Downloaded characters and props (Sketchfab)

Authors, links and licences as written in the `license.txt` of each download. The originals are kept unchanged outside the repository.

- **The Astral Warden (`assets/characters/cast/sky_dragon_v3.glb`)**: based on "European Dragon" (https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87) by Nonexistent 101 (https://sketchfab.com/Nonexistent101), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: repainted, reduced, re-rigged onto the game's dragon skeleton, new animation, horns and collar added.
- **Hollow Acolyte**: based on "Cultist Tpose" (https://sketchfab.com/3d-models/cultist-tpose-4ed6ff150848409b99ef64f6d61310a9) by DJMaesen (https://sketchfab.com/bumstrum), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **The Oath-Broken**: based on "Cursed Knight - UE5 Character (Game Ready)" (https://sketchfab.com/3d-models/cursed-knight-ue5-character-game-ready-f204e0ad3af645bcb0ecffd9e9ae9a15) by Blue Spirit (https://sketchfab.com/Blue-Spirit), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Poacher**: based on "Game ready Pirate Hunter / Viking / Medieval man" (https://sketchfab.com/3d-models/game-ready-pirate-hunter-viking-medieval-man-9f51d396733b451bab550b406b067805) by Chenuka Wijesundara (https://sketchfab.com/ChenukaWijesundara), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Rootbound Stalker**: based on "Infernal Magma Hound - Free Lava Creature Asset" (https://sketchfab.com/3d-models/infernal-magma-hound-free-lava-creature-asset-bd8290074df34eb99f174edb176fcc46) by Yury Misiyuk (https://sketchfab.com/Tim0), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **The Gate-Breaker**: based on "Low-poly orc" (https://sketchfab.com/3d-models/low-poly-orc-62f1637181cb4f6aa38897f5b7ab5edf) by Riltariki (https://sketchfab.com/Riltariki), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Hollowed Knight**: based on "Medieval Knight | Sculpture | Game ready" (https://sketchfab.com/3d-models/medieval-knight-sculpture-game-ready-6cdd055b4afa41eb9360dbbfe75c7f10) by by__Rx (https://sketchfab.com/by__Rx), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Oathbound Captain**: based on "⛨ The Forgotten Knight ⛨" (https://sketchfab.com/3d-models/the-forgotten-knight-d14eb14d83bd4e7ba7cbe443d76a10fd) by dark_igorek (https://sketchfab.com/dark_igorek), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Frostbound Archer**: based on "Warrior - game ready / free / fixed a bug" (https://sketchfab.com/3d-models/warrior-game-ready-free-fixed-a-bug-1b862fe8b5d3449eb928eb49ff093c0e) by Persimon (https://sketchfab.com/persimon), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **Thornbound**: based on "WendigoWolf - The Hunger of the Eternal Winter" (https://sketchfab.com/3d-models/wendigowolf-the-hunger-of-the-eternal-winter-06acb0b2e908471e90a521c94df04d62) by maiacoimbra69 (https://sketchfab.com/maiacoimbra69), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, repainted, re-rigged, animated.
- **`assets/props/armillary.glb`**: based on "Armillary sphere (1771)" (https://sketchfab.com/3d-models/armillary-sphere-1771-41e23659c75241459eec6477d9e77c93) by Virtual Museums of Małopolska (https://sketchfab.com/WirtualneMuzeaMalopolski), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/globe.glb`**: based on "Celestial globe" (https://sketchfab.com/3d-models/celestial-globe-341fa8a777e94883841409438756f747) by Virtual Museums of Małopolska (https://sketchfab.com/WirtualneMuzeaMalopolski), licensed under CC0-1.0 (http://creativecommons.org/publicdomain/zero/1.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/capital.glb`**: based on "Corinthian capital" (https://sketchfab.com/3d-models/corinthian-capital-1b61fd199e744afa9bdb8f46cf843e31) by Virtual Museums of Małopolska (https://sketchfab.com/WirtualneMuzeaMalopolski), licensed under CC0-1.0 (http://creativecommons.org/publicdomain/zero/1.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/braziers.glb`**: based on "Medieval braziers l Lights l Enviroment" (https://sketchfab.com/3d-models/medieval-braziers-l-lights-l-enviroment-fc5c7544dd224365b055febee02bb496) by burnedhrum (https://sketchfab.com/burnedhrum), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/lantern_metal.glb`**: based on "Metal hanging lantern" (https://sketchfab.com/3d-models/metal-hanging-lantern-1bdbe7ea2e5242948f6cd7cccfd7206e) by Irina.Tuchna (https://sketchfab.com/Irina.Tuchna), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/astrolabe.glb`**: based on "Planispheric astrolabe" (https://sketchfab.com/3d-models/planispheric-astrolabe-f6dac1748e964711ad4331767317d7b9) by Virtual Museums of Małopolska (https://sketchfab.com/WirtualneMuzeaMalopolski), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/scroll.glb`**: based on "Scroll" (https://sketchfab.com/3d-models/scroll-7450e494eb654e9b937bb52724220e77) by FlukierJupiter (https://sketchfab.com/FlukierJupiter), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.
- **`assets/props/juniper.glb`**: based on "Western Juniper" (https://sketchfab.com/3d-models/western-juniper-e5caa88a902a4ad1a75307718fe2a695) by Valery.Li (https://sketchfab.com/Valery.Li), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: reduced, scaled, textures shrunk.

## Poly Haven and ambientCG (CC0 1.0, credit not required)

- Grass Medium 01 (https://polyhaven.com/a/grass_medium_01) by Rob Tuytel, Rico Cilliers
- Grass Medium 02 (https://polyhaven.com/a/grass_medium_02) by Rico Cilliers
- Nettle Plant (https://polyhaven.com/a/nettle_plant) by Rob Tuytel, Rico Cilliers
- Shrub 02 (https://polyhaven.com/a/shrub_02) by Rico Cilliers
- Shrub 03 (https://polyhaven.com/a/shrub_03) by Rico Cilliers
- Weed Plant 02 (https://polyhaven.com/a/weed_plant_02) by Rob Tuytel, Rico Cilliers
- Rock Moss Set 01 (https://polyhaven.com/a/rock_moss_set_01) by Kless Gyzen
- Rock Moss Set 02 (https://polyhaven.com/a/rock_moss_set_02) by Kless Gyzen
- Dry Branches Medium 01 (https://polyhaven.com/a/dry_branches_medium_01) by Rico Cilliers
- Tree Small 02 (https://polyhaven.com/a/tree_small_02) by Rico Cilliers
- Forest Leaves 03 (https://polyhaven.com/a/forest_leaves_03) by Rob Tuytel, Dimitrios Savva
- Brown Mud Leaves 01 (https://polyhaven.com/a/brown_mud_leaves_01) by Rob Tuytel
- Mossy Cobblestone (https://polyhaven.com/a/mossy_cobblestone) by Sơn Nguyễn
- Grey Roof Tiles 02 (https://polyhaven.com/a/grey_roof_tiles_02) by Rob Tuytel
- Large Castle Door (https://polyhaven.com/a/large_castle_door) by Tina
- Stone Fire Pit (https://polyhaven.com/a/stone_fire_pit) by Sebastian Platen
- Kite Shield (https://polyhaven.com/a/kite_shield) by Ulan Cabanilla
- Ornate Medieval Mace (https://polyhaven.com/a/ornate_medieval_mace) by Ulan Cabanilla
- Ornate War Hammer (https://polyhaven.com/a/ornate_war_hammer) by James Ray Cock, Ulan Cabanilla
- Antique Estoc (https://polyhaven.com/a/antique_estoc) by James Ray Cock, Ulan Cabanilla
- Gothic Cabinet 01 (https://polyhaven.com/a/GothicCabinet_01) by Kirill Sannikov
- Gothic Bed 01 (https://polyhaven.com/a/GothicBed_01) by Kirill Sannikov
- Pine Bark (https://polyhaven.com/a/pine_bark) by Dimitrios Savva
- Thatch Roof Angled (https://polyhaven.com/a/thatch_roof_angled) by Rob Tuytel, Dimitrios Savva
- Weathered Planks (https://polyhaven.com/a/weathered_planks) by Dario Barresi, Dimitrios Savva
- Wooden Lantern 01 (https://polyhaven.com/a/wooden_lantern_01) by James Ray Cock
- Wicker Basket 01 (https://polyhaven.com/a/wicker_basket_01) by Kuutti Siitonen
- Wooden Bucket 01 (https://polyhaven.com/a/wooden_bucket_01) by James Ray Cock
- Wooden Crate 01 (https://polyhaven.com/a/wooden_crate_01) by James Ray Cock
- Wine Barrel 01 (https://polyhaven.com/a/wine_barrel_01) by James Ray Cock
- Spinning Wheel 01 (https://polyhaven.com/a/spinning_wheel_01) by Sofia Pahaoja
- Treasure Chest (https://polyhaven.com/a/treasure_chest) by Rico Cilliers
- Marble Cliff 05 (https://polyhaven.com/a/marble_cliff_05) by Amal Kumar
- Marble Rock 01 (https://polyhaven.com/a/marble_rock_01) by Amal Kumar
- Marble Cliff 01 (https://polyhaven.com/a/marble_cliff_01) by Amal Kumar
- Grass Bermuda 01 (https://polyhaven.com/a/grass_bermuda_01) by Rico Cilliers
- Flower Empodium (https://polyhaven.com/a/flower_empodium) by Jenelle van Heerden, Rico Cilliers
- Flower Heliophila (https://polyhaven.com/a/flower_heliophila) by Jenelle van Heerden
- Shrub 04 (https://polyhaven.com/a/shrub_04) by Rico Cilliers
- Brass Candleholders (https://polyhaven.com/a/brass_candleholders) by Tina
- Book Encyclopedia Set 01 (https://polyhaven.com/a/book_encyclopedia_set_01) by John Malcolm
- Wooden Bookshelf Worn (https://polyhaven.com/a/wooden_bookshelf_worn) by Ulan Cabanilla
- Travertine009, Metal008, Metal048C: ambientCG (https://ambientcg.com), by Lennart Demes

## Mixamo (Adobe)
Motion capture for enemy attacks, falls, get-ups, flinches and deaths, downloaded by the project owner with their own Adobe account.
Used inside the game under Mixamo's royalty-free terms. The motion files are not redistributed: `assets/characters/mixamo/` is git-ignored.
