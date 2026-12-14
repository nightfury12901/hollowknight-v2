# The Hollow Crown

A third-person dark fantasy action RPG slice built with Godot 4.8 and GDScript. The Last Sanctuary combines a low-resolution 3D world with a full-screen, colour ASCII glyph pass.

## Run

Open `project.godot` in Godot 4.8 and press **F5** to start at the main menu. Choose **Begin Your Journey** to enter the sanctuary. The vertical slice can also be run directly by opening `scenes/visual_prototype/hollow_crown_pixel_ascii.tscn` and pressing **F6**.

## Controls

- **WASD:** Move relative to the camera
- **Shift:** Sprint
- **Space:** Shadow Step dodge
- **Left mouse:** Sword combo
- **E:** Blade Storm (lands on the crosshair, free to cast, 5 s cooldown)
- **Right mouse:** Umbral Bolt
- **Q:** Shadow Burst
- **Middle mouse drag:** Orbit camera
- **Mouse wheel:** Zoom
- **Escape:** Pause or return to title

## Current slice

The opening area includes Kael, the ruined sanctuary path and landmark, a corrupted sentinel encounter, sword and shadow attacks, dodge, a health HUD, camera orbit and zoom, and a glyph-atlas post process. The environment composition uses authored rubble and vegetation clusters.

This is a playable development slice rather than a finished production game. Persistent saves, additional enemy types, skill trees, narrative progression, audio, and the full corruption system are not implemented yet.

## Project structure

- `scenes/` — menu, gameplay, and prototype scenes
- `scripts/` — application, world, and gameplay scripts
- `systems/` — reusable rendering systems
- `assets/` — shaders and UI textures
