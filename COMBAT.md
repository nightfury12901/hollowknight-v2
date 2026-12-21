# The Hollow Crown: combat as built

God of War (Ragnarök)-style close-quarters combat for Kael: weighty, committed swings, lock-on, a
shield-bash-and-sword enemy line, executions. Sekiro supplies the parry and posture. Everything is
new code beside the old systems; the Sentinel boss, the Rootbound Monarch and the older single-enemy
encounters are untouched and still use their own paths.

## Controls

| Input | Action |
|---|---|
| LMB | Light chain: l1, l2, l3, then the l4 finisher (once learned) |
| RMB tap | Overhead heavy; after a light, or right after another heavy, the horizontal sweep |
| RMB hold | Charged leaping heavy (up to 1.2 s); at full charge with corruption 25+ it is void-infused |
| Shift + LMB while sprinting | Running attack |
| LMB within 0.4 s of a dodge | Dodge attack |
| Q hold | Guard. Pressing Q within 0.2 s of a hit parries it; LMB after a parry is the Riposte |
| C | Shadow Step (dodge with i-frames). Dodging just as a strike lands gives Shadow Echo slow motion |
| MMB / mouse wheel | Lock on / switch target |
| F | Execute a foe whose posture is broken (the "[F] EXECUTE" prompt) |
| Q + LMB, Q + RMB | Void Slash, Shadow Burst |
| V | Severance (at a full meter) |
| T, G, B, Y | The older skills (arcane, boomerang, blink, whirlwind), remapped from E/R/X/Z |

## Systems (`scripts/combat/`)

- `kael_combat.gd`: the moveset is a data table (`ATTACKS`). Each move has anticipation, active
  window, recovery, damage, poise damage, reach, swept arc, lunge, hit-stop and camera kick.
  - Hits come from the swept arc plus the real blade segment against each target's capsule, at most
    once per target per swing.
  - A line-of-sight ray stops hits through walls (they spark off the stone instead).
  - The module also holds guard, parry, counter, perfect-dodge detection, lock-on, crowd framing,
    the Severance meter, and the projectiles of Void Slash.
- `foe.gd`: one framework for all eight enemies (`TYPES` table).
  - Behaviours: poise and stagger, directional mass-scaled flinch and knockback, tells with a glint
    (yellow can be parried, red cannot), shield block, frontal armour, phasing, ambush, leap and
    the opening after a missed leap, charge, empowering allies, kiting, and standing to fight
    when cornered.
  - Clips are retimed so each strike frame lands on the hit time.
- `combat_director.gd`: the squads.
  - Spawning on approach.
  - Attack tokens: at most 2 melee attackers, or 1 if a heavy foe is among them.
  - Separation between foes.
  - Projectiles: a parry reflects them.
  - Ground hazards.
  - Cleared squads are saved as flags.
- `impact_fx.gd`, `combat_audio.gd`: pooled per-material sparks and splinters, lights, rings and
  danger discs, sword trails, synthesised per-material sounds.
- `combat_hud.gd`: foe health and posture bars, the execute prompt, lock reticle, Severance meter,
  ability cooldowns, charge bar.
- `enemy_materials.gd`: rebinds the models' `en_*` materials to textured PBR materials. It uses the
  Monarch bark, moss and stone scans and the Megascans iron where present, and procedural normal
  detail elsewhere.

## Progression: techniques, not percentages

Each level teaches a technique; a save at any level has every technique up to it.

| Level or condition | Technique |
|---|---|
| 1 | Light chain l1–l3, overhead and sweep heavies, running and dodge attacks, guard, parry, Shadow Step, lock-on, executions |
| 2 | Riposte |
| 3 | Charged heavy |
| 4 | Void Slash |
| 5 | Fourth-strike finisher |
| 6 | Shadow Burst |
| Always (meter-gated) | Severance: V at a full meter, from level 1 |

The new foes ignore the legacy per-level damage percentage. It still applies to the older
encounters and bosses, so their tuning is unchanged.

## Enemies (`assets/characters/enemies/*.glb`, sheets in `assets/characters/enemies/sheets/`)

- Built by `tools/blender/build_combat_roster.py` on the rigging kit `tools/blender/enemy_kit.py`.
- Each model is 10.7k–17.7k triangles, with 18 bones (biped) or 21 (quadruped).
- Clips include Idle, Walk, Run, the attacks, Hurt, Stagger and Death, plus type-specific clips:
  Block, Leap, Hidden, Charge, Cast and Roar.
- `tools/blender/preview_roster.py` renders a model sheet.

| Enemy | Where | Role |
|---|---|---|
| Hollowed Knight | Sanctuary | Sword combo, thrust, shield bash, blocks frontal lights (a heavy breaks the guard) |
| Frostbound Archer | Sanctuary | Keeps its distance; arrows, an unblockable charged shot, frost trap, kick when close |
| Oathbreaker Sentinel | Sanctuary | Frontal armour (half damage until heavies crack it), weak behind, slow huge telegraphs |
| Pale Wraith | Sanctuary | Phases through blades, blinks, two-hit rend, wail that leaves it open |
| Rootbound Stalker | Vareth | Ambush, claw flurry, unblockable pounce; a missed pounce leaves it sprawled |
| Blightmaw | Vareth | Bite, rear-up slam, charge that stuns it on a wall |
| Thornbound | Vareth | Root eruptions, ring of thorns, giant swings |
| Blightcaller | Vareth | Empowers allies; staggered if interrupted while casting |

Squads:

- Sanctuary:
  - the Hollowed Vanguard (approach);
  - the Oathbreaker's Watch (frozen aqueduct);
  - the Pale Watch (watchtower).
- Vareth:
  - the Blighted Pack (canopy);
  - the Thornbound (aqueduct).

## Feedback round (2026-12-21)

- **Boss bar.** Any legacy boss encounter (the Sentinel, the Monarch, the older bosses) shows a
  named bar at the bottom of the screen with a draining lag trail (`combat_hud.gd` `_boss_bar`).
- **V did nothing.** Severance was locked until the Sentinel story flag. It is now a base ability;
  the meter (filled by hits, parries and executions) is the only gate.
- **Right-click.** It could not be reproduced as broken: the bot sees RMB tap and hold swing the
  heavy at level 1 and in the Sentinel fight (40 damage). Likely causes: Q held (Q + RMB is Shadow
  Burst, locked until level 6), the Sentinel's hyper armour hiding the flinch, or a touchpad
  right-click.
- **Sentinel telegraphs.** The attack zones now draw a dark-red under-plane beneath the bright
  zone, so they read on snow (`fx3d.gd`).
- **Leash.** The Sentinel's leash is 55 m, and the fight ends only if Kael is past the leash from
  the arena centre and also more than 60% of it from the Sentinel. Stepping out no longer resets it.
- **Readability.** Floating text and the HUD's bottom section scale with the screen, with a drop
  shadow and a thick outline; "[F] EXECUTE" is 20 px.
- **Blocky road.** The prototype's black slab path and dark kerb cubes in the courtyard are now
  seated, scanned flagstones and granite kerbs (`sanctuary_game.gd` overrides). The rubble and
  rockfall boxes are scanned rocks, the Dreadspire avalanche is snow piles with ice shards, and
  the Sentinel's path is soft scorch decals.
- **Distant castle.** `citadel_far.glb` v3: rear keeps with stair turrets, bartizans, crocketed
  spires, a chapter house and a rock crag under the whole footprint; the haze on it is lighter.
- **Sylvaxe.** `sentinel_boss.gd` uses `res://assets/weapons/sylvaxe/scene.gltf` in place of the
  procedural halberd at the same reach (Fab Standard licence, credited in `CREDITS.md`). If the file
  is missing, the halberd is used.

## Tests

- `res://tools/combat/combat_test.tscn [-- --shots=DIR --only=knight|stalker|squad]`: the bot fights
  through real inputs. It checks:
  - the progression gates;
  - squad spawn;
  - models and clips;
  - lock-on and target switching;
  - the knight (parry, riposte, combo, heavies, execution, the cleared flag);
  - the stalker (ambush, two perfect dodges, pounce opening);
  - a mixed squad (attack tokens, crowd framing);
  - Severance.
- `res://tools/combat/roster_shot.tscn -- --out=DIR [--clip=X --t=0.4]` renders the eight models in
  Godot and prints their triangle and bone counts and clip lists.

## Results (2026-12-21)

| Check | Result |
|---|---|
| Combat bot | 26/26, Kael never died |
| Sanctuary playtest | 106/106 |
| Parse checks | 0 bad (Vareth: 48 files) |
| Vareth m1 / m4 / m5 / m7 / m9 / save | 25 / 14 / 11 / pass / 79 / 5, all passing |
| Vareth m6 | 43/45 (see below) |
| Monarch bot (offer, seed 3) | Yield at 93 s, no deaths |
| Sanctuary performance | 10.44 ms average |
| Vareth performance | 7.14 ms average |
| Squad fight (3 foes, windowed) | 11.79 ms per frame |

m6 has two failures:

- "stagger takes double damage" was already failing before this pass.
- "Monarch overextends after the sweep" depends on a random roll: by design, half of the
  Monarch's sweeps leave no opening (`sweep_no_opening`). A probe showed that the Monarch staggers
  whenever the roll allows it.
