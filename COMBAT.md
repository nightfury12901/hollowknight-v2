# The Hollow Crown: combat as built

Updated 2026-12-25 for the combat overhaul. More: [what was kept and changed](docs/combat/INVENTORY.md),
[adding enemies, attacks, powers, bosses and your own models](docs/combat/ADDING_CONTENT.md),
[test, playtest and performance report](docs/combat/REPORT.md), [missing animations and assets](docs/combat/MISSING_ASSETS.md).

## Controls

| Input | Action |
|---|---|
| LMB | light chain (four with Finishers); with W / S toward or away from a foe: long thrust / retreating cut; running, in the air, after a step, on a fallen foe: its own attack |
| RMB | heavy; again for the second; after 2 or 3 lights: rising cut / combo finisher; running: gap closer |
| Hold RMB | Sundering Leap; after a light: Charged Whirl |
| Q | guard; pressed (or tapped) as the blow lands: parry |
| C | Shadow Step in the direction held; at the last moment: slow time; into a red attack: through it |
| F | finisher on a foe or boss whose stance is broken |
| Q + LMB, Q + RMB, Q + E | Severing Wave, Shadow Burst, Umbral Grasp |
| V | Hollow Release, at a full meter |
| Middle mouse, wheel | lock on, switch |
| K | skill tree |

There is no gamepad support.

## How a fight works

- **Gold star: block or parry. Red star: move.** Red attacks can be stepped around, or stepped through for an opening.
- **Posture.** Both sides have it. Blocks fill Kael's bar and a full one breaks his guard; parries cost him nothing.
  Hits, parries and stepping through wear a foe's down. It recovers when left alone, slowly when badly hurt.
- **Chains.** Each blow of an enemy chain can be deflected. The last one turned aside opens it up.
- **Pressure cuts both ways.** Man-sized enemies flinch from lights, but answer the third in a row.
  An enemy that keeps being parried starts to hold its blow back.
- **Broken stance.** Man-sized foes die to the finisher; big ones lose a third or more; bosses take a deep wound.
- **The fragment.** Powers cost Umbra, earned by fighting well. With corruption at 25 or more it will lend what is
  missing, in health and corruption. Powers grow with corruption. Using them alone never reaches 100.
- **Turns.** At most two enemies press at once, one if it is a big one, and one off screen seldom starts.

## The quality upgrade (2026-12-25)

Same system, same controls. What changed in how it plays:

- **Rhythm.** One press just as a blow finishes makes the next one hit harder (12% damage, 35% stance) and shows a second
  spark line. Mashing still attacks, without the bonus. Numbers: `FLOW` in `kael_combat.gd`.
- **Weight.** Kael's body, cape and whole figure go with the blow. Holding a direction walks him out of the end of a move.
- **Recoil.** Enemies bend and are turned by the side of the cut; heavies push much further. Armour and shields turn a light
  aside, with sparks and a small push back on Kael.
- **Camera.** Closer, over one shoulder, turned so the locked foe stands beside Kael. It changes shoulder when walled in,
  comes down to him when squeezed, and pulls back for giants. Forward still means toward the locked foe.
- **Places.** `combat_director.slot()` spreads waiting enemies: soldiers to the sides, quick ones behind, big ones hold
  their ground. Knights raise their shields. Man-sized and quick enemies often give ground after a blow. Blocked ones go round.
- **Guard.** A raised guard turns to meet a blow about to land from the side, locked on or not. From behind it still fails.
- **F.** With an awake enemy within 9 m, F is only the finisher; nothing can be read or talked to.
- **Edges.** Enemies knocked toward a drop catch themselves (`foe._mind_the_drop`).
- **Crowds.** With three or more foes, new attacks start at least a second apart.
- **The fragment.** Shadow Burst is torn smoke (`impact_fx.shroud`, `fx_shroud.gdshader`), not round puffs. A corrupted
  blade leaves a black cut with a violet edge; an ordinary one stays pale.
- **Screen.** Only the edge turns red when Kael is hurt, on the side it came from. Bars drain with a pale trail.
  Notches on the Umbra bar light up when a power can be paid for.

## Pace, and Kael's new body (2026-12-25)

- Kael's attacks are 8 to 16% shorter, hit stops 28% shorter. Foes recover faster, press more often, have 20% less health and deal 15% less per blow.
- Kael is a full animated character now (`docs/characters/CHARACTERS.md`). Clips are fitted into the `act` windows below, so the numbers in `attack_data.gd` are still the only truth about when a blow lands.
- A second dodge in a row is a shoulder roll. His body now stays where he falls for a moment when he dies.

## Files (`scripts/combat/`)

| File | Job |
|---|---|
| `kael_combat.gd` | Kael: input, moves, hits, guard, posture, step, finishers, camera |
| `attack_data.gd` | every move as data |
| `shadow_arts.gd`, `skills.gd` | powers and Umbra; the skill tree (`data/combat/skills.json`) |
| `foe.gd`, `enemy_data.gd`, `combat_director.gd` | squad enemies, their data, squads and turns |
| `boss_base.gd`, `gate_breaker.gd`, `duel.gd` | boss framework, the Gate-Breaker, boss stance |
| `model_swap.gd` | other models on the same enemy (`data/combat/models.json`) |
| `impact_fx.gd`, `enemy_materials.gd`, `combat_hud.gd` | effects, surfaces, bars and prompts |

## Enemies

Sanctuary: Hollowed Knight, Frostbound Archer, Pale Wraith, Oathbreaker Sentinel. Vareth: Rootbound Stalker,
Blightmaw, Blightcaller, Thornbound. Aetherion: Hollow Acolyte, Oathbound Captain. The Gate-Breaker is an optional boss
in the meadow by the breached west wall, once the Corrupted Sentinel is beaten.

# Earlier notes

## Feedback round (2026-12-21)

- **Boss bar.** Any legacy boss encounter (the Sentinel, the Monarch, the older bosses) shows a
  named bar (now at the top of the screen) with a draining lag trail (`combat_hud.gd` `_boss_bar`).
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

## Tests (2026-12-21)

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
