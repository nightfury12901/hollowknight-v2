# Blender Execution

## Tested build

Blender 5.3.1 on Windows successfully ran the terrain generator, the complete environment generator, re-imported both GLBs and rendered a combined preview. The project itself targets Godot 4.8; Godot import and the in-game ASCII render path were not part of this build.

## Rebuild everything

Open PowerShell and run:

```powershell
$blender = 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe'
Set-Location 'C:\path\to\hollowknight\tools\sanctuary_phase1'
& $blender -b --python generate_sanctuary_terrain.py
& $blender -b --python generate_sanctuary_environment.py
& $blender -b --python render_sanctuary_preview.py
```

All generated files are written under `output/`; reusable mesh variants go under `output/assets/`. The environment script imports `generate_sanctuary_terrain.py`, so keep these scripts side-by-side. Both scripts accept Blender's `-- --out <directory>` argument; use the same output directory for terrain and environment so they align and the preview can find them.

## Optional output location

```powershell
$out = 'D:\SanctuaryBuild'
& $blender -b --python generate_sanctuary_terrain.py -- --out $out
& $blender -b --python generate_sanctuary_environment.py -- --out $out
```

Then copy `render_sanctuary_preview.py` beside the scripts and run it from that folder, or update its `OUT` path to the selected output directory.

## Notes

- Blender printed a cache-permission warning for the user's roaming Blender configuration folder, but both exports and the preview completed successfully.
- Blender 5.3.1 printed a `Material.use_nodes` deprecation warning from the terrain script. It did not prevent export.
- Existing script comments mention Godot `-col` naming. Check the actual Godot importer behavior and generated collision nodes before gameplay use.
- To preview without Blender, open `output/sanctuary_preview.png`. To inspect the GLBs in Blender, import `sanctuary_terrain.glb` and `sanctuary_environment.glb` together at origin.
