# Development status, 1 January 2027

**The whole game can be played, by region, from the first scene to all three endings.** What was tested and how: [FINAL_GAME_AUDIT.md](FINAL_GAME_AUDIT.md). Steps left: [FINAL_PRODUCTION_TRACKER.md](FINAL_PRODUCTION_TRACKER.md).

## Waiting for the owner
[docs/BEFORE_RECORDING.md](docs/BEFORE_RECORDING.md): the spoken voices and four questions. The full recording starts after that.

## Windows copy
Version 0.9.0, a test copy to send to players. How it is made: [PORTABLE_BUILD_GUIDE.md](PORTABLE_BUILD_GUIDE.md). What is in it: [RELEASE_NOTES.md](RELEASE_NOTES.md).

## Rules in force
No commit and no push until asked. No changes to boss health, damage or story text. No sounds made by sums: recordings only. All rollback flags stay.

## Where things are
Story `docs/story/`, `STORY_BIBLE.md` · scenes `docs/CUTSCENE_INDEX.md` · endings `docs/ENDING_FLOW.md` · last two regions `docs/FROSTBOUND_EXPANSE_*.md`, `docs/HOLLOW_DEPTHS_*.md` · voices `docs/voice/`

Play: `godot --path .` · one region: `godot --path . res://tools/far/visit.tscn -- --land=ashen|drowned|frost|depths`
