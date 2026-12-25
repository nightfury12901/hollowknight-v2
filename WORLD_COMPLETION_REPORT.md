# World completion report: Sanctuary, Vareth, Aetherion

24 December 2026. Non-combat pass. Nothing was committed or pushed.
Working checklist: `docs/world_completion/CHECKLIST.md`. Combat hand-over: `COMBAT_INTEGRATION_READINESS.md`.

## What was added in this pass

**All regions**
- Journal with seven sections: quests, clues, people, places, codex, records, belongings. Pages appear only once discovered.
- World map plus one map per region, with settlements, deep places, landmarks, roads, waystones, beacons, shortcuts and current tasks.
- Travel between kindled waystones, only after that region's route beacon is restored.
- Title screen, settings (volume, camera, reading, hints, graphics), rebuilt pause menu, new-journey confirmation.
- Dialogue with a live portrait, a log of what was said, text speed and size, and different lines on later visits.
- 22 modelled people replacing the older villagers, and background residents who walk, work and sit.

**Sanctuary (Stillness)**
- New cut-stone architecture: 25 pieces covering the north portal, Gate of Arrival, watchtower, road gates, curtain walls with watcher niches, corner towers, cloister arcades, aqueduct, colonnade, pillars, arches and terrace. They stand where older pieces stood, so no wall or route moved.
- Candles, abandoned arms and stores around the site.
- The watchtower signal lamp as route beacon. A hidden room, the Seventh Place.
- Joric and Ilyra now respond to what happens in Vareth and Aetherion.

**Vareth (Growth)**
- The Root's Borrowed Light, a mirror puzzle in the Canopy. Background life in Hearthward. More lines for its people.

**Aetherion (Height)**
- Five speaking residents: Orin Pell, Halden, Ione, Perrin and Cass. Four side quests.
- Three weather-glasses, which give the brass lenses a use. Three winches that open a basket shortcut from the lookout to the plaza.
- The Astral Warden, seen three times at a distance. It does not fight.

## Contents by region

| | Sanctuary | Vareth | Aetherion |
|---|---|---|---|
| Quests | 5 | 10 | 7 |
| Speaking characters | 2, and seven pillars | 9 | 5 |
| Records to find | 29 | 21 | 39 |
| Items and relics | 10 | 10 | 5 |

Codex: 17 concept pages, 18 people, 30 places, 13 puzzle clue pages.

**Locations.** Sanctuary: Broken Approach, Ruined Courtyard, Whispering Woods, Western Bastion, Eastern Hospice, Northern Watchtower, Frozen Aqueduct, Sunken Archive, Guardian's Sanctum, Ancient Way, Seventh Place. Vareth: Root-Cut Gorge, Verdant Approach, Hearthward, Whispering Canopy, River of Returning, Overgrown Aqueduct, Hollow Roots, Rootbound Sanctum, Heartwood Basin. Aetherion: Ascendant Approach, Cloudfall Expanse, Orison, Celestial Observatory, Suspended District, Crown Aqueduct, the Sanctum with its Crown Engine, Astral Crown, the depths.

**Puzzles.** Each is solved from start to finish by an automated player.
- Sanctuary: Seven Blades, Frozen Aqueduct, Seven-Bell Vigil (each bell also has a sign and a light), Shadow of the Oath, the counterweight cage, the woodland stones.
- Vareth: Rootbound Gate, river sluices, aqueduct, canopy, three seals, heartwood, Borrowed Light.
- Aetherion: Three Horizons, the constellation, ballast cage, suspended bridge, raising the Crown, weather-glasses, tether winches.

**Shortcuts.** Courtyard lift, ravine lift, Archive gates and culvert, the basin's risen roots, the lookout basket.

## Test results

All run on this machine after the last change to the area they cover.

| Check | Result |
|---|---|
| Sanctuary playthrough, with and without Aetherion | 109 of 109, both |
| Vareth sections 1, 4, 5, 7 and save | 25, 14, 11, 9 and 5, none failed |
| Vareth section 6 (Monarch fight) | 43 of 45. Two combat checks fail at random, as they did before this pass |
| Aetherion, 15 sections | 100 of 100 |
| New systems, people, puzzles, travel, saving | 83 of 83 |
| Continue from a save | all passed |
| Script loading | no errors |
| Camera, 294 views | 6 awkward views (12 to 14 before) |
| Vareth walkways, 713 points | none blocked |

These are automated players and photo tours. **No person has played the three regions from start to finish since this pass.**

## Speed

RTX 4050 laptop, full game, average milliseconds per frame (16.7 is 60 frames a second).

| | High | Low | Compatibility |
|---|---|---|---|
| Sanctuary | 9.5 (courtyard 15.6) | 5.9 (courtyard 9.6) | 9.2 (courtyard 17.3) |
| Vareth | 7.3 | 4.7 | 6.9 |
| Aetherion | 6.7 | 4.2 | 6.0 |

The new stone made no measurable difference (9.51 with it, 9.58 without). In Compatibility the first visit to a place stutters badly while its shaders are built; later visits do not. No weaker laptop was available to test on.

## Bugs fixed on the way
- Closing a conversation at a choice left the old answers active in the next one.
- Orin's weather-glass stood off the terrace edge, and two winches faced away from the path.
- Bastion and North Road signs were hidden by the new arches.

## Where this differs from the brief
- **Sound was not done**, at your request. It follows combat. Drafts are parked in `../_parked_sound_after_combat/`.
- **Renderer** is Forward+ with Low, Medium and High, by your earlier decision. Compatibility runs.
- **The ASCII view** was removed earlier at your request. Backups were not touched.

## Artistic gaps
- Townspeople are simple up close: faces do not move and hands are plain.
- The Hospice building, the founder statues and Joric's surroundings still use older models beside the new stone.
- Leaves on near trees are large and flat when the camera is close.
- Interiors of the Archive and the Guardian's Sanctum kept their earlier carved style.
- The Courtyard is the heaviest place in the game and the first to look at if speed matters.

## Assets that would help (all free, none required)

| Type | Search phrase | Region, scene | Format | Textures | Licence |
|---|---|---|---|---|---|
| Cliff | "Sharp Cliff" (Megascans, Fab) | Sanctuary, valley walls | glTF or FBX | 4K | Standard |
| Rubble | "Limestone Rubble" (Megascans, Fab) | Sanctuary, courtyard | glTF or FBX | 2K | Standard |
| Slabs | "Limestone Slab" (Megascans, Fab) | Sanctuary, paving | glTF or FBX | 2K | Standard |
| Tree | "Island Tree 01" (Poly Haven) | Sanctuary, near trees | glTF | 2K | CC0 |

## Going back
`--old-sanctuary`, `--old-vareth` and `--old-people` show the earlier looks. Full copy from before this pass: `../_backup_before_world_completion/`.
