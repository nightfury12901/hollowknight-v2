# Making the Windows copy

1. Godot 4.8 stable, and its Windows release template (`windows_release_x86_64.exe`, from `Godot_v4.8-stable_export_templates.tpz`).
2. In the project: `python tools/release/make_release.py --godot <Godot.exe> --template <template.exe> --out <folder>`
   It writes `export_presets.cfg`, packs the two models that are read as plain files, leaves tools, documents and older bodies behind, and prints the sizes.
3. Put the files of `docs/release/` and `CREDITS.md` (as `CREDITS.txt`) beside the game.
4. With `--test` it makes `test.pck`, which also holds the test scenes: `Godot.exe --main-pack test.pck res://tools/combat/combat_suite.tscn -- --only=sentinel`.
   `res://tools/release/who_is_here.tscn` lists every body the game can ask for. Run it from the project and from the pack: the two lists must be the same.

The Megascans scans, the Mixamo moves and the recorded sounds are not in this repository, because their licences do not allow it. Without them the game cannot be packed as it is meant to be.

## On a clean computer
- [ ] Unpack the ZIP with Extract all, into a folder with a long name with spaces
- [ ] It starts with no internet and without Godot
- [ ] The title, New journey, the opening, walking, a fight, F5
- [ ] Close it, start it again, Continue
- [ ] Settings: Low, Medium, High, full screen on and off
- [ ] Alt+Tab away and back

Done on the development computer only. The list has not yet been gone through on another one.
