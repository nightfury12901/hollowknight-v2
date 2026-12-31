# Adding to the combat system

Everything is data first. Times are in seconds from the start of a move.

## Use your own model (GLB or FBX) for an enemy or the Gate-Breaker

1. Put the file in `res://assets/characters/enemies/` and let Godot import it.
2. Add an entry to `data/combat/models.json`:

```json
{
  "hollowed_knight": {
    "path": "res://assets/characters/enemies/my_knight.glb",
    "scale": 1.0, "yaw": 180, "y": 0.0,
    "clips": {"Idle": "idle", "Walk": "walk", "Run": "run", "Attack1": "slash_combo", "Attack2": "stab",
              "Special": "shield_bash", "Block": "block", "Hurt": "hit", "Stagger": "stunned", "Death": "death"},
    "strike": {"Attack1": 0.35}
  }
}
```

`clips` maps the name the game uses to the name in your file. `strike` is how far through the clip the
first blow lands (0.4 when left out); the game speeds the clip up or down so it lands on time. Damage,
timing, reach and behaviour stay in `enemy_data.gd`. Delete the entry to go back to the old model.

What the file needs: a skinned mesh with its skeleton, feet at the origin, 1 unit = 1 metre, and the
clips below. Clips must play in place (no root motion). `Idle`, `Walk`, `Run`, `Stagger`, `Block`, `Cast`, `Charge` loop.

| Type id | Clips used |
|---|---|
| all of them | Idle, Walk, Run, Attack1, Attack2, Special, Hurt, Stagger, Death |
| hollowed_knight | + Block |
| frostbound_archer | + Attack3 (kick) |
| rootbound_stalker | + Leap |
| blightmaw | + Charge |
| blightcaller, hollow_acolyte | + Cast |
| oathbound_captain | + Leap, Block, Cast |
| gate_breaker | Idle, Walk, Charge, Sweep, Combo, Slam, Stomp, Throw, Grab, Roar, Hurt, Stagger, Death |

For the Gate-Breaker also set the impact times in `gate_breaker.gd` `events()` to the new clips.
**Kael, the Monarch and the Sentinel do not use this table.** Kael's sword moves are poses applied to his
own arm and body bones (`attack_data.gd`), the Monarch's clips and limbs are listed in `monarch_boss.gd`, and the
Sentinel is posed bone by bone. New models for those three need a short fitting job each.

## Add an attack for Kael

Add an entry to `ATTACKS` in `scripts/combat/attack_data.gd` (every key is explained at the top of that file), a leg
line in the table below it, and a name in `NAMES`. Say when it is thrown in `kael_combat.gd`: `_light_now()`,
`_start_heavy()`, or `HEAVY_AFTER` for combo endings. Look at it with
`godot --path . --fixed-fps 30 res://tools/combat/move_sheet.tscn -- --out=DIR --moves=<id>`.

## Add a power

1. `ARTS` in `scripts/combat/shadow_arts.gd`: name, keys, cost, cooldown, how much it feeds the fragment.
2. An attack entry of the same id with `"special": "<id>"`, and what it does in `release(id)`.
3. An entry in `data/combat/skills.json` with the same id, so it can be learned.

## Add a skill

An entry in `data/combat/skills.json`: id, branch, row, col, name, text, needs, cost. Ask `combat.has_tech("<id>")`
where it matters. It is saved as the flag `tech.<id>`.

## Add an enemy

1. An entry in `TYPES` in `scripts/combat/enemy_data.gd`. Copy the nearest one. `brain` picks how it moves;
   `hits` are `[on, off, damage, reach, arc]`; `unblockable` makes the tell red.
2. `assets/characters/enemies/<id>.glb`, or an entry in `models.json`.
3. Put it in a squad in `SQUADS` in `scripts/combat/combat_director.gd`. Give `own_y` on built floors.

## Add a boss

Copy `scripts/combat/gate_breaker.gd`. It extends `boss_base.gd`, which already does walking, turning, choosing,
telegraphs, hit windows from animation events, stance, phases and death. A new boss provides:

- `model_path()`, `events()` (clip -> impact times), `attacks()` (the table at the top of `boss_base.gd`);
- anything unusual in `tick_state()` (the Gate-Breaker's charge and grab are there);
- a line in `BOSSES` and an encounter in `_define_encounters()` in `sanctuary_game.gd`;
- how much stance it has in `STANCE` in `duel.gd`, and its size in `LegacyTarget` in `kael_combat.gd`.

A blow is delivered with `g.boss_blow(damage, direction, {"heavy", "unblockable", "more", "ranged"})`. `more` means
another blow of the same chain follows. Never lower Kael's health directly: that skips his defence.

## Effects

`scripts/combat/impact_fx.gd` draws everything: `burst(kind, position, direction, strength)`, `slash_flare`, `star`,
`ring`, `ribbons`, `crack` (broken ground) and the sword trail. A new burst is one line in `KINDS`. The looks are in
`assets/shaders/`: `fx_smoke`, `fx_trail`, `fx_crack`, `orb`. None of them read the screen, so they look the same in both renderers.

## Test it

```
godot --headless --path . res://tools/combat/combat_suite.tscn -- --only=roster
```
Sections: moves, defence, reactions, arts, camera, gate, gatelab, monarch, aether, roster, swap, skills, marker, talk, orbs.

## Motion-captured moves (Mixamo)
- Source files: `../megascans_inbox/mixamo/`. Converter: `tools/blender/people/mixamo.py` (`human` for the shared skeleton, `giant` for a giant's own). Add a clip to `HUMAN` or `GIANT`, run it, import.
- In the game they are the animation library `mx` (`scripts/combat/foe_moves.gd`), which also holds each enemy's extra attacks. `at` is the second of the clip at which each blow lands; the rest follows from it.
- `foe.gd` picks falls, get-ups, flinches and deaths by direction and weight (`_fall_clip`, `_flinch_clip`, `_death_clip`).
- `--no-mixamo` (or missing files) puts every enemy back to its old moves.
- Look at them: `res://tools/combat/moves_look.tscn -- --types=hollowed_knight --out=<folder>`. Test them: `combat_suite.tscn -- --only=mobs --part=0..5` (each move), `--part=10..13` (real fights).
