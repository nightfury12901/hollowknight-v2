# Aetherion: region guide

The Crown's sky observatories, on the eastern escarpment above a sea of cloud. Built inside the
existing game: same scene, same Kael, same save file, no loading screen.

World axes: +X is east, -Z is north. Heights are in metres.

## Layout

```
                 Celestial Observatory (374,111,-132)
                          |  stairs, upper terrace
 Crown Aqueduct           |
 (298,74,-100) ....... Orison (360-392, 84-93, -80..20) == raised bridge == Astral Sanctum (455-544,84,-10)
      |                   |                                             |            |
 Cloudfall Expanse ---- market                                 Silverspine Head   Crown platform
 (230-300,57-85)          |                                     (480,72,56)          |
      |             Suspended District                        shut lift to the     Astral Crown / Warden arena
 great gate         (352-396,72-108,45-113)                   Hollow Depths         (544,128,-10)
      |
 Ascendant Approach (138-230,52-66,-4)
      |  causeway
 Silverspine Lift (98,8 to 52,-4)  <- steps from the frozen aqueduct, The Last Sanctuary
```

| Place | What is there |
|---|---|
| A. Ascendant Approach | causeway, arrival court with star floor, giant stair, robed astronomers, the gate |
| B. Cloudfall Expanse | great bridge, the overlook with the three horizons, low ledge, broken crossing, south isle, cistern behind the fall |
| C. Orison | market street, plaza with armillary, canals, House of Charts, workshop, roof path, upper terrace |
| D. Celestial Observatory | orrery hall, three glasses, inspection stage, works below, spiral gallery, upper deck |
| E. Suspended District | dock, garden (72 m), dock (84 m), houses (92 m), tether archive (98 m), hanging stair to the lookout |
| F. Crown Aqueduct | gate house with three working gates, maintenance gallery, dry channel |
| G. Astral Sanctum | forecourt, great hall, north and south chambers, sealed reliquary, Crown Engine |
| H. Astral Warden arena | 30 m clear floor, raised gallery, empty cradle, the Crown above. No boss: environment only |

## How it joins the world

1. **Vareth to Aetherion's key.** After the Rootbound Monarch's choice, the foundry stone in Hearthward
   (-309, -4), in front of the lodge gives up a counterweight core. This starts the quest *Measure the Fall*.
2. **Sanctuary to Aetherion.** Follow the frozen aqueduct's deck east from the Sanctuary to the steps at its end.
   Fit the core at the Silverspine Lift and ride up to the causeway. The lift also comes back down.
3. **Aetherion to the Hollow Depths.** The broken lift at the Silverspine Head is recorded and stays
   shut until the Astral Warden's keystone exists.

## Puzzles

Every puzzle can be undone or retried, saves its state, and marks its answer with shapes, counts or
words as well as colour.

| Puzzle | Where the clue is | Solution | What changes |
|---|---|---|---|
| Celestial Alignment | names of the three horizons at the Cloudfall overlook, and the view from the Observatory terrace | First Glass south-west (5 turns), Second Glass west (2), Third Glass south-east (6) | the orrery turns; the inspection stage unlocks |
| Counterweight | landing marks at the ballast cage | loads 6, 4, 3, 1 stop at 72, 84, 92, 98 m | the cage reaches the garden, dock, houses and archive |
| Broken Constellation | the intact chart in the Observatory gallery | stars from the House of Charts, the workshop and the Observatory gallery, set in the 2nd, 3rd and 7th sockets | the hidden archive opens |
| Suspended Bridge | record beside the drum | brake off; hook and wind each span, far, middle, near; brake on | the bridge to the Sanctum rises |
| Crown's Elevation | load table in the north chamber: low 2, middle 5, high 3 | close the Spill and Orison gates and open the Crown gate; throw the great glass under the orrery; set 2-5-3; pull the lever | the Crown rises; the platform to the arena works |

Smaller locks: both Sanctum bolts (north and south chambers) open the engine doors; a hidden catch
in the north chamber opens the reliquary.

Shortcuts: the Suspended District's call winches, the aqueduct's dry channel, Orison's roof path, and
the two-way Silverspine lift.

## Decisions where the brief and the project disagreed

- **Renderer.** The brief asks for the Compatibility renderer. The project had already moved to Forward+
  with Low/Medium/High presets, by the owner's decision, so Aetherion follows that.
- **Orin Pell, the Astral Warden.** Spaces are ready (workshop, cradle, arena). No dialogue, quest
  outcome or boss was invented.
- **Audio.** Only the game's existing placeholder tones are used. Nothing was composed or downloaded.

## Files

- World code: `scripts/world/aetherion/`, with one script per place in `locations/`
- Text and quests: `data/aetherion/`
- Models: `assets/environments/aetherion/*.glb`; built by `tools/blender/build_aetherion_kit.py`
- Blender sources: `assets/blender_sources/aetherion/*.blend` (git-ignored; they exist on this PC only)
- Terrain: `tools/aetherion/build_terrain.py` writes the height, mask and safe-ground maps
- Surfaces: `aeth_*`, `cloud_sea`, `star_dome`, `star_floor`, `light_shaft` in `assets/shaders/`

## Launch and test

```
Godot --path . res://tools/aetherion/explore.tscn             start in Aetherion, in its own save
Godot --path . res://tools/aetherion/explore.tscn -- --fresh  start that save again
Godot --path .                                                the normal game
Godot --headless --path . res://tools/aetherion/aeth_test.tscn -- --only=road
Godot --path . res://tools/sanctuary/perf.tscn -- --aetherion
```

Test sections: foundry road back heights align stars cage nest water bridge sanctum crown arena links save. Add `--no-squads`: the walker does not fight, and patrols block its way.
Add `-- --no-aetherion` to run the game without the region.

## Results, 24 December 2026

| Check | Result |
|---|---|
| Aetherion test, 15 sections, real key presses | 100 passed, 0 failed |
| Sanctuary playtest, with Aetherion and with `--no-aetherion` | 109 / 109 both ways |
| Save and continue | 4 / 4 |
| Vareth m1, m4, m5, m7, m9, save | all passed |
| Vareth m6 | 44 / 45; "stagger takes double damage" was failing before this work |
| Sentinel fight / Monarch fight | 9 / 9; Monarch run finished without a death |
| Walk test | 3 legs fail; the same 3 failed before this work |
| Camera audit (Sanctuary) | 13 of 294 views flagged, and 13 with Aetherion off |
| Average frame time | Sanctuary 10.6 ms, Vareth 8.0 ms, Aetherion 6.3 ms (slowest spot 9.9 ms) |
| Compatibility renderer | four Aetherion views checked: draws correctly, with harsher light |

Frame times are from the development PC (RTX 4050 laptop), vsync off, default preset.

## Known issues

- Kael can jump some railings. The fall is caught and he is put back on the last safe ground.
- A few old Sanctum camera angles pass through stonework (the 13 flagged views).
- Brass lenses can be collected but nobody trades for them yet.
- The Hollow Depths lift does not open, and the arena has no boss.
- Low and Medium presets were not measured separately in Aetherion.
- The full story route, from a new game through both bosses to Aetherion, was tested in sections, not in one sitting.
