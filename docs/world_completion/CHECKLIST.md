# World completion: audit and working checklist

Started 24 December 2026. Rollback copy: `../_backup_before_world_completion/` (scripts, data, scenes, tools).
Update this file as work lands. `[x]` = built and tested, `[~]` = built, not fully tested, `[ ]` = open.

## What the audit found working (keep, do not rebuild)

| System | Where | State |
|---|---|---|
| Region loading, one seamless world | `sanctuary_game.gd`, `*_region.gd` | works, no loading screens |
| Interaction contract | `interactable.gd` | works (prompt, blocked text, one-shot, save key) |
| Dialogue with branches, conditions, actions | `dialogue_ui.gd`, `data/*/dialogue.json` | works; no history, no Aetherion data |
| Quests, data driven | `quest_system.gd`, `data/*/quests.json` | 16 quests |
| Items, records | `data/*/items.json`, `lore.json` | 23 items, 87 records |
| Save, versioned, with backup | `game_state.gd` | works |
| Map with discovery | `map_ui.gd` | works; no region view, no travel |
| Puzzles | locations | Sanctuary 6, Vareth 7, Aetherion 6, all tested |
| Monarch v3, Sentinel | boss scripts | keep untouched |

## Gaps to close

- [x] A1 Codex (seven thresholds and world concepts), revealed by discovery
- [x] A2 People and Places pages, conversation history
- [x] A3 Region map, landmarks, travel between kindled waystones after route beacons are restored
- [x] A4 Settings (sound, camera, text, graphics) in title and pause menus; title screen look
- [x] A5 Puzzle hints in the journal, only after time or failures
- [x] B1 Aetherion people: Orin Pell, keepers, scholars, residents; dialogue and quests
- [x] B2 Brass lenses get a use
- [x] B3 Astral Warden: non-combat presence and record
- [x] B4 Vey at thresholds
- [x] B5 World reacts: Hearthward after the Monarch, people move between regions
- [x] C1 Light and reflection puzzle in Vareth (Borrowed Light)
- [x] C2 Secret: The Seventh Place / Crownless room
- [x] D1 Better villager models; background residents doing work
- [x] E1 Sanctuary architecture in cut stone
- **Postponed by the owner (24 Dec 2026): F1 Sound.** After combat. A generator and draft files are parked outside the project in `../_parked_sound_after_combat/`.
- [x] G1 Tests for all of the above; full regression; speed
- [x] G2 COMBAT_INTEGRATION_READINESS.md
- [x] G3 WORLD_COMPLETION_REPORT.md

## Decisions where the brief and the project disagree

- **Renderer.** The brief names Compatibility. The owner later chose Forward+ with presets; Compatibility must still run. Kept.
- **ASCII.** It was removed earlier at the owner's request. Backups stay. Nothing more is deleted.
- **Sound.** The brief asks for finished regional sound; the owner has since moved it to after combat. The existing sounds stay as they are.
