# Combat integration readiness

Written 24 December 2026, at the end of the non-combat world pass. No combat code was changed in that pass.

## What can be reused as it is

| System | File | Use |
|---|---|---|
| Kael's melee | `scripts/combat/kael_combat.gd` | Attacks are data (arm keys, body keys, timed sweep). Four stages: anticipation, active, impact, recovery. Parry window 0.2 s. |
| Shared enemies | `scripts/combat/foe.gd` | Eight types with health, poise, stagger, steering, tells, execution. A new type is an entry in `TYPES` plus a `_brain_*`. |
| Squads | `scripts/combat/combat_director.gd` | `SQUADS` (place, trigger, leash, foes). Two attack tokens. Cleared squads stay cleared through save flags. |
| Effects | `scripts/combat/impact_fx.gd` | Pooled bursts, flashes, ground rings and danger discs. |
| Combat HUD | `scripts/combat/combat_hud.gd` | Lock-on, foe bars, execute prompt, Severance meter. |
| Bosses | `sentinel_boss.gd`, `monarch_boss.gd` | Each is a controller with `setup`, `begin`, `update`, `on_hurt`, `on_defeated`, `free_fx`. |
| Encounter table | `sanctuary_game.gd` (`ENCOUNTERS`-style dictionaries near lines 53 and 1638) | name, kind, spawn, centre, radius. |

## What is missing

- **Aetherion has no enemies.** No squads, no types, no models with attack clips.
- **The Astral Warden cannot fight.** It has a walking body in three parts (`ae_warden_body`, `_thigh`, `_shin`) moved by code. A boss needs a rigged model, clips, a controller and an encounter entry.
- **No skill tree**, as instructed. `player_level`, `experience`, `damage_mult` and `cooldown_mult` exist in the save.
- **Combat sound** is still the synthesised set in `combat_audio.gd`. All sound work waits until after combat.

## Interfaces the Warden will need

- Controller: the same methods as `monarch_boss.gd`, so the game loop can drive it unchanged.
- Entry: an encounter row beside `monarch` with kind `astral_warden`.
- Flags to set: `boss.astral_warden.defeated` on the end of the fight, and one flag for the player's choice, following `boss.monarch.choice_made`. These names are proposals; nothing reads them yet.
- Danger test: `danger_at(pos, margin)` as the Monarch has, so dodge tests and tools keep working.

## Where it plugs into the scenes

- **Arena:** the Astral Crown, `scripts/world/aetherion/locations/arena.gd`, reached by the Crown lift once `puzzle.a_crown.solved` is set. The floor, edge and lift are built and tested.
- **Approach:** three distant sightings in `locations/weather.gd` (`SEEN`). They stop being shown once seen.
- **Aftermath:** Orin's beacon choice, Perrin's news lines and Ilyra's line about the Warden are places to react to a result.
- **Squads in Aetherion:** wide floors with room to fight are the road terraces, Orison's plaza, the Observatory terrace and the Aqueduct walk. Keep them off the hanging streets: the walks are narrow and people live there.

## Animation

- Kael's attacks play through `kael_action "atk"` on the existing rig. New moves should be added as data, not as new clips on a second path.
- Enemy first strikes land at 40 % of their clip (`STRIKE_FRAC`). New models must keep that or the tells will be wrong.
- Townspeople share one rig but have no combat clips. They should not be turned into enemies.

## Likely conflicts

- **Townspeople and fights.** Residents have no reaction to combat. Either keep squads 30 m from them or add a "take shelter" state to `folk.gd`.
- **Travel.** `can_travel()` already refuses during an encounter. New encounters must register the same way.
- **Weather puzzle and basket line** can be used at any time; a boss arena trigger must not sit on their landing points.
- **Known test noise.** `vareth_test --only=m6` fails one or two checks at random ("stagger takes double damage", "overextends after the sweep chase"). It did so before this pass. Settle it first, or real regressions will hide behind it.

## Saves

`SAVE_VERSION` is 1 and everything new is a flag, an item or an entry in `npc_state`, so old saves load. A skill tree should add a new dictionary with an empty default and raise the version in `_migrate`. Do not rename existing flags.

## Order that avoids rework

1. Settle the two random checks. 2. Final Kael move set. 3. Aetherion enemy types and squads. 4. Warden model and rig. 5. Warden controller and aftermath. 6. Skill tree. 7. Balance. 8. Sound.
