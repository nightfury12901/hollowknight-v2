# Sanctuary and Vareth: final location-by-location status (after pass 5)

- **Kind:** **G** means geometry or silhouette changes; **M** means material or lighting only.
- **Status:**
  - **Baseline met**: the location matches the Guardian's Sanctum standard well enough to leave alone for now.
  - **Limited**: real work was done, but a named weakness remains.
- **Images:**
  - every location: `sa_before_after.jpg` and `va_before_after.jpg` (identical cameras, original build vs now);
  - per pass: `pass3_aqueduct_archive.jpg`, `pass4_locations.jpg`, `pass5_locations.jpg`.

## Sanctuary

| Location | Kind | Status | Done | Remaining limitation |
|---|---|---|---|---|
| Guardian's Sanctum | G | Baseline met | v4 architecture (earlier task) | none in scope |
| Ruined Courtyard | G | Baseline met | Great portal, curtain walls with breaches and drifts, corner towers, road gates | none |
| Western Bastion | G | Baseline met | Curtain modules, Order gate arches, rebuilt arcade spans and pillars, watch tower | none |
| Eastern Hospice | G | Baseline met | Buttresses, slate roof with snow, bell-cote, porch; pass 5 gable ends (chimney breast, buttresses, lit lancets) | interior unchanged (it was already furnished) |
| Frozen Aqueduct | G + M | Limited | Pass 5: the river ice is cloudy and cracked (was flat cyan); the aqueduct structure is from earlier passes | ravine terrain unchanged |
| Broken Approach | G | Limited | Viaduct piers, outwork tower, arrival arch, breached ramparts, a ruined cottage and wayshrine; pass 5 fallen colossus | the slope pieces sit off the road camera's line and read weakly; terrain unchanged |
| Northern Watchtower | G | Baseline met | Exterior dress, ruined garrison cottages | none |
| Whispering Woods | G | Limited | Hermit's chapel, two ruined cottages, two wayshrines | the dense fir cover still hides much of it; the trees are the existing scans |
| Woodland Shrine | G | Baseline met | Watcher stones | none |
| West Gate / Root-Cut Gorge | G | Baseline met | Gate towers, Ancient Way portal | gorge terrain unchanged |
| Ancient Way | G | Limited | Rebuilt arches, Order pilasters and ribs through the tunnel | its audit camera stands outside, so the vault isn't in the sheet |
| Sunken Archive (hall, stacks, antechamber) | G | Baseline met | Pilasters and ribs in every room, bookcase cornices and end posts, candle crowns, lecterns, floor rose | the entrance hall walls are still plain between pilasters |
| Sunken Archive: Bell Chamber | G | Baseline met | Ringing galleries on corbels, rose window, candle crown | none |

## Vareth

| Location | Kind | Status | Done | Remaining limitation |
|---|---|---|---|---|
| Forest (Approach, Canopy, River, edges) | G + M | Limited | Six new tree species, denser canopy, 45% more authored features (root arches, fallen giants); pass 5 understory at every trunk foot and a forest-floor shader (leaf litter, bare earth, broad tone) | the ground is still one heightfield with no new terrain shapes; moss still dominates in open glades |
| Hearthward | G | Baseline met | Every building rebuilt; carved beacon tower with gallery; timber watchtower; rope bridges; three outlying cottages with gardens; well; pass 5 smithy with a lit forge and a sawpit | no ground-level walkways; inside the palisade it still has the original five buildings |
| Overgrown Aqueduct | G | Baseline met | Footings, cutwaters, spouts, keystones, vines, roots, carved junction tower with copper pavilion, wreckage; pass 4 falls; pass 5 a second arcade tier in every standing bay and a distribution basin under the outlet | the channel deck itself (walkable) is unchanged |
| River of Returning / River Road | G | Baseline met | Retaining walls with blind arcades and roots | none |
| Forgotten Grove | G | Baseline met | Colonnade ring; pass 5 scanned mossy stumps replace the cylinders | none |
| Hollow Roots | G | Baseline met | Root-split pilasters and ribs in every room | none |
| Root-Cut Gorge (Vareth side) | G | Limited | Order gate arch at the exit, carved bridge abutments with the broken deck | the gorge walls are the terrain, unchanged |
| Rootbound Sanctum | G | Baseline met | Rebuilt dungeon kit in every hall, retaining wall over the lock; pass 5 Forgotten Archives shelving (real bookcases instead of solid blocks) | none |
| Monarch arena | G | Baseline met | Warden ruins, statue, node cradle, root crown over the Growth Node | none; the Monarch implementation is untouched |

## Across both regions

- **Terrain:** no new terrain shapes or transitions were authored. Every change is architecture, set-pieces, vegetation or materials.
- **Pre-existing m6 failures:** two remain in the Monarch tests, and both fail the same way with the region kit off (see the README).

## Pass 5 regression and performance

| Test | Result |
|---|---|
| Parse checks | 0 bad (both regions) |
| Sanctuary playtest | 106/106 |
| Vareth m1 | 25/25 |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m9 | 79/79 |
| Vareth save | 5/5 |
| Monarch bot (offer, seed 3) | Yield at 87 s, 20/22 telegraphs avoided, 0 deaths |
| Vareth m6 | 44/45 (the known "stagger takes double damage") |
| Vareth m7 | Two failures on the first run, fixed, then re-run: every check passes |

**The m7 failure:** "walked behind the falls into the hidden cave" and its zone flag failed on the first run.
- **Cause:** the new forest understory drew from the shared forest random sequence, which moved where the collidable forest features landed. One ended up in the path to the cave.
- **Fix:** the understory now has its own random generator. The forest features land exactly where they did before pass 5, and m7 passes.
- **Re-runs:** m1, m4, m5, m9 and save were run again after the fix and all pass (25, 14, 11, 79 and 5).
- **Lesson** (also in `docs/NEXT_REGION_PREP.md`): never add random draws to the shared forest sequence. Anything that consumes it moves every collider placed after it.

| Region | Pass 5 | Before pass 5 |
|---|---|---|
| Sanctuary average | 10.40 ms | 10.42 ms |
| Vareth average | 7.08 ms | 7.00 ms |
| Whispering Canopy | 9.15 ms | 8.06 ms (understory) |
| Aqueduct | 7.28 ms | 7.94 ms |

All other spots are within ±0.3 ms.

## Pass 6: finishing

**Sheet:** `pass6_finishing.jpg` (walkthrough cameras, before vs after this pass).

**Walkthrough defects found and fixed:**
- **Moss that appeared to float on the Vareth slopes:** the clusters lay on steep slopes whose black-slate texture rendered almost black in shade, so the slope vanished. The rock is now lifted, cooler and slightly greener, and the ground shader runs wet moss and damp streaks down steep faces.
- **Muddy olive light:** the moss tint moved from yellow-grey to emerald. The ambient and fog of the Verdant Approach, Whispering Canopy, Aqueduct, Hearthward and Grove moved toward clearer greens.
- **Ground contact:** moss, ferns and lichened stones are banked at the feet of Vareth masonry:
  - every aqueduct pier footing;
  - every retaining-wall module;
  - every Hearthward house.

  They use their own random generator, so no forest feature or collider moved.
- **Hospice:** the long north wall was blank; it now has buttresses, a chimney breast and lit windows.

**Tried and removed:** a distant ruined Growth spire on the valley rims. The valley cliffs and the fog hid it from every open view, so I removed the placement and the model; only the builder (`build_region_pass6.py`) remains. **Vareth still has no distant skyline landmark.**

**Final regression:**

| Test | Result |
|---|---|
| Parse checks | 0 bad |
| Sanctuary playtest | 106/106 |
| Vareth m1 | 25/25 |
| Vareth m4 | 14/14 |
| Vareth m5 | 11/11 |
| Vareth m7 | 8/8 PASS lines |
| Vareth m9 | 79/79 |
| Vareth save | 5/5 |
| Vareth m6 | 44/45 (the known stagger check) |
| Monarch bot | Yield at 80 s, 0 deaths |

**Final performance:**

| Region | Average |
|---|---|
| Sanctuary | 10.72 ms (93 fps) |
| Vareth | 7.23 ms (138 fps) |

The heaviest spot is the courtyard at 14.0 ms. Sanctuary's average moved from 10.40 ms to 10.72 ms with only the hospice wall changed there, which is within run-to-run variation.

**Remaining limitations:**
- no authored terrain reshaping in either region;
- no distant skyline landmark in Vareth;
- the Whispering Woods, Approach slopes and Ancient Way changes read weakly from their audit cameras;
- the Heartwood Descent keeps its purple corruption tint by design.
