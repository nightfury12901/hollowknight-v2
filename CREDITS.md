# Credits

## Third-party models

- **First Varynth (kept, used with `--old-sword`)**: This work is based on "Sword" (https://sketchfab.com/3d-models/sword-39e4920c62a34b37a7b5b2f346210c8f) by vedoxox (https://sketchfab.com/vedoxox) licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/)
  - Files: `assets/weapons/sword_vedoxox/` (licence text in `license.txt`). Rescaled and re-oriented in code to sit in Kael's grip; the mesh itself is unchanged.
- **Sylvaxe (the Corrupted Sentinel's axe)**: "FREE Axe Sylvaxe [Stylized Fantasy]" by Wrotzal, from Fab, under the Fab Standard licence.
  - Files: `assets/weapons/sylvaxe/` (glTF as exported by Fab). Scaled and re-oriented in code (`sentinel_boss.gd`) to sit in the Sentinel's grip at the halberd's reach; the mesh and textures are unchanged.

## Kael Varyn and the human cast
- **Body base, face shapes, skeleton weights, skin, eyes, brows and lashes**: MakeHuman / MPFB system assets and the `skins02` pack (http://static.makehumancommunity.org), CC0 1.0. Reshaped into Kael, the named people, the townspeople and the human-shaped enemies. Outfits, armour, weapons, the current Varynth (`assets/weapons/varynth/`), most hair, and their textures are original, made by `tools/blender/people/`. Beasts, golems, the stag, the moths, the Corrupted Sentinel and the Astral Warden are original sculpts from the same folder.
- **Body animations**: "Universal Animation Library" and "Universal Animation Library 2", Standard editions, by Quaternius (https://quaternius.itch.io), CC0 1.0. Retargeted to each character's skeleton and re-timed to the game's attacks.

## Scanned surfaces and props

- Quixel Megascans assets (via Fab, Megascans licence) under `assets/megascans/` and `assets/vareth/textures/`.

## Rootbound Monarch (humanoid, v3)
The Monarch's body is based on "Forest Guardian Golem - PNG to STL - Snapshapy" (https://sketchfab.com/3d-models/forest-guardian-golem-png-to-stl-snapshapy-c68f456e1a3e4a259fff2a88e5affded) by Bram Mishra (https://sketchfab.com/brammishra43), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Modified: decimated, retextured, re-sculpted with added armour, roots, crown and Growth core, rigged and animated (tools/blender/monarch_golem_prep.py, tools/blender/build_monarch_golem.py).
