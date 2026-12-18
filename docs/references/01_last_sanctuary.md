# The Last Sanctuary: The Fallen Order

**Status: built.** Code is in `scripts/world/sanctuary/`, and the monument kit in `assets/environments/sanctuary_monuments/` (source: `tools/blender/build_sanctuary_monuments.py`). Element-by-element notes are in [sanctuary_details.md](sanctuary_details.md).

**Architectural language:** severe Order stone that is **monumental and vertical**. Pointed arches, ribbed columns, buttresses and seven-blade insignia. Old mortal work is irregular and repaired with survivor timber; Crown work is precise. The Order's statues are hooded founders with **planted swords**, and the Guardian is their oath made stone.

**Palette:** cold slate (`#5c5f66` walls), bone granite (`#a8a294`), muted pine (`#7fa06a` vegetation tint) and restrained violet (`#4e2e6e` cloth, corruption). Warm light (`#ffd27a` / `#ffb060`) appears only at the hospice, braziers, the Bell Chamber and ritual points.

## 1. Landscape
A compact glacial valley: a central ruined courtyard, a ridge path, a spring-fed ravine (the Root-Cut Gorge) and a lower sealed crypt. Pale granite, scree and sparse wind-pruned pines, with a cold stream running south.
- **Foreground:** dark pines and boulders.
- **Midground:** pale ruin.
- **Background:** slate cliffs under a near-black sky with a cold horizon band.
- *Study:* Glen Coe, the Dolomites' Tre Cime approach, Skellig Michael's stone stairs.

## 2. Main landmark
The **fallen citadel**, seen first through the **Gate of Arrival**: a 9 m pointed arch over the road, two saluting founders on pedestals and the inscription "ENTER AS ONE WHO KEEPS". It is the first thing that reads within seconds of starting. Inside the citadel, the landmark is the **Court of the Seven Blades**.

## 3. Ruins
Breakage must be believable:
- arches with a missing voussoir
- columns snapped at a third of their height (the Hall of Arrival colonnade)
- roofs open to the sky
- fresh Sentinel damage over old battle scars
- repairs in mismatched timber

No intact plain cubes as walls without a cornice, plinth or break.

## 4. Interiors / dungeons
| Space | Identity |
|---|---|
| Sunken Archive | Layered warm-lit dungeon: entrance hall, stacks, counterweight hall, flooded gallery (teal), hidden records |
| Bell Chamber | Tall, ritual: seven bronze bells on a timber yoke, carved symbol plaques, the Vigil tablet |
| Vault of the Seven | A crypt under the Court of Blades |
| Guardian's Sanctum | Ceremonial cathedral hall (30 × 40 m, 20 m high) with the colossus |

## 5. Statues and monuments
- **Founder statues:** 9 m (6 m at the Waygate), on 1.95 m carved octagonal pedestals with name panels.
- **The Guardian colossus:** 18 m, chained wrists, a crown of seven blades, both hands on a planted sword.

Both are modelled to the supplied hooded-colossus reference: scale first, face hidden.

## 6. Boss and arena direction
- **The Corrupted Sentinel** (existing, unchanged): a broad hunched knight with a violet fissure.
- **The Oath-Broken:** violet-cloaked revenants.
- **Guardian Ilyra:** her trial is non-lethal; the optional duel is preserved.

All of these must read as silhouettes against pale stone. Keep them darker than the walls behind them.

## 7. Props, interactables and puzzle mechanisms
- **Seven Blades:** turning statues (the Court).
- **Seven-Bell Vigil:** bells plus the inscribed tablet.
- **Counterweight hall.**
- **Pillars of the trial** (names carved at eye level).
- **Floor seal** to the Depths.
- **Waystones.**

Every interactable has a warm or symbol-coloured light and a prompt at the bottom of the screen. Clues are physical, never floating labels.

## 8. Materials, lighting and atmosphere
- **Materials:** rough granite, iron, old wool, bronze, pine.
- **Light:**
  - cold moonlight (`#b8cbe8`)
  - a dawn rim light from the east (`#ffd2b0`, 0.4)
  - warm local light only where people live or rituals happen
  - per-zone moods in `sanctuary_region.gd` (`MOODS`), so dark places are tinted, not black
- **Weather:** sleet and wind.
- **ASCII:** the default preset is **SANCTUARY CLEAN** (56 rows, no edge glyphs, glyphs only on lit surfaces, the smooth image under the glyphs).

## Images
- `images/supplied/`: the four supplied references (see the README for how each is used).
- `images/sanctuary/blender_monuments_front.png` and `_back.png`: the monument kit.
- `images/sanctuary/h1..h5_*.png`: in-game hero shots, captured with the earlier SANCTUARY COLOUR preset.
- `images/sanctuary/ascii_preset_compare.png`: current vs. clean vs. cleaner.


## 9. Settlement and living spaces

Canon: the occupied **hospice** is the one warm place in the valley ("warm amber at the occupied hospice"), and return visits show a "changed survivor camp". Survivor repairs use "mismatched survivor timber" against severe Order stone.

- Read the hospice by light first: amber windows and a smoking chimney seen from the courtyard, the only warm colour outdoors at night.
- Living traces sit inside Order architecture, never replacing it: timber lean-tos against bastion walls, bedrolls in barracks bays, a kitchen fire in a former guard room.
- Keep it small and practical. It is a refuge, not a town. In ASCII, wood reads as the wood family (`-.:_=~%`) against the stone family, so mixed repairs stay legible.
- In game: `locations/hospice.gd` (Hospice Hall and cellar); camp changes are future work.

## 10. NPCs and enemy families

Canon NPCs here: **Guardian Ilyra** (broad stone-and-bronze oath shell with worn human inscriptions), and **Joric Fen** (former Order quartermaster; wanders the Ancient Ways). Enemy families: **corrupted sentries** and **scavenger shades**; elite: the optional **Oath-Broken pair** with shared flank tells.

- NPC silhouettes differ by posture and equipment, not palette: Ilyra is broad and still; Joric is small, burdened and hunched over supplies.
- Corrupted sentries keep the Order's harness and halo language, cracked, with violet fissures; shades are low and smoky. Neither should be confused with founder statues, so keep enemies under common human height (BOSS_BIBLE rule).
- In ASCII, figures always get the figure family (`.:+xX#@`) via the figure-mask pass, so Kael and enemies never dissolve into the stone they stand against.
