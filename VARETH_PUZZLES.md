# Vareth puzzles

Six authored puzzles. Each one is taught by something in the world (a relief, a record, a pattern), solved
with interactables (`F`), saved in `GameState` flags, and checked by `tools/vareth/vareth_test.tscn`
(section `m4`). Every state below survives save/load, because each piece re-reads its flags in `refresh()`.

| # | Puzzle | Area | Script | Solved flag | Reward |
|---|---|---|---|---|---|
| 1 | Rootbound Gate | Verdant Approach, Warden Ridge (-264, -5) | `locations/approach.gd` | `puzzle.v_gate.solved` (+ `door.v_rootbound.open`) | road to Hearthward; gate corruption recedes |
| 2 | Canopy's Path | Whispering Canopy (-219, -66) → Elder Beech (-238, -118) | `locations/canopy.gd` | `puzzle.v_canopy.solved` | 80 XP, shortcut root down from the crown |
| 3 | The River Remembers | River of Returning, regulator channel (z 105) | `locations/river.gd` | `puzzle.v_river.solved` | 80 XP, causeway rises across the river |
| 4 | Three Living Seals | Rootbound Sanctum S3 (-452, -4, 0) | `locations/sanctum.gd` | `puzzle.v_seals.solved` (+ `door.v_seals.open`) | 100 XP, east door to the descent |
| 5 | Overgrown Aqueduct | Aqueduct (x -350, z 44..170) | `locations/aqueduct.gd` | `puzzle.v_aqueduct.solved` | 100 XP, water lifts the Sanctum water-lock door |
| 6 | Heartwood Alignment | Heartwood Descent S7 (-406, -24, -34) | `locations/sanctum.gd` | `puzzle.v_heartwood.solved` (+ `door.v_heartwood.open`) | 100 XP, living door to the Heartwood Basin |

## 1. The Rootbound Gate

- **Teaching:** the relief on the fallen lintel ("THE ROAD IS OPENED BY TWO HANDS", record `v_gate_relief`). It shows two housings, two counterweights and a gear.
- **Pieces:**
  - Growth valve (`v_gate:valve`).
  - North crank (`v_gate:crank_a`). Blocked until the valve loosens the roots over its chain.
  - Empty south housing (`v_gate:gear`). Needs `key.v_gate_gear`, which sits in a crate at the watch post on the ridge. The housing text points there: "Someone took the gear away, and up."
  - South crank (`v_gate:crank_b`).
- **Solution:** valve → north crank → find and fit the gear → south crank. Both counterweights drop and the leaves swing open.
- **Fail states:** none to recover from. Blocked steps explain themselves and change nothing.

## 2. Canopy's Path

- **Teaching:** pollen drifts along the sound spans between the platforms. The false spans carry none.
- **Pieces:** four decks up to the Elder Beech crown, with spans between them. Three false spans lead off toward dead-end decks.
- **Solution:** follow the pollen deck to deck, then read the copper plate in the crown (`v_canopy:plate`).
- **Fail state:** a false span tips under Kael (an Area3D trigger) and drops him to the forest floor. The span resets after 4 s. There's no damage beyond the fall.

## 3. The River Remembers

- **Teaching:** the relief beside the regulator carves three gate marks: raised, shut, raised. The river level in each channel segment shows the current state.
- **Pieces:** three sluices (`v_river:sluice_1..3`). Each one toggles.
- **Solution:** sluice 1 up, sluice 2 down, sluice 3 up. The waterwheel then turns and the causeway stones rise.
- **Fail state:** wrong patterns just leave the channel uneven. Any sluice can be toggled back.

## 4. The Three Living Seals

- **Teaching:** the record `v_seals` and the chamber itself. Three living roots in the walls pulse one after another, and each seal's pointer must face its own root.
- **Pieces:** three geared discs (`v_seal:1..3`), each turning in sixths. The gearing couples them: turning seal A also turns B, B also turns C, and C also turns A.
- **Start:** A 4/6, B 2/6, C 4/6 away from their roots.
- **Solution:** turn A twice, then B twice. A gets +2, B gets +2+2, C gets +2. Every disc reaches 6/6, which equals 0.
- **Fail state:** none. Every state can be reached again, and wrong turns can be undone by cycling.
- **Proof the puzzle can be solved:** with turn counts a, b, c, the disc positions are A = 4+a+c, B = 2+a+b and C = 4+b+c (mod 6). The solution a=2, b=2, c=0 gives 6, 6, 6.

## 5. The Overgrown Aqueduct

- **Teaching:** the diverter signs (SANCTUM / HEARTH), the dry channel, the root plug, and the crane holding the fallen trough section.
- **Pieces:**
  - Climb the tower ladder.
  - Turn the diverter west (`v_aq:diverter`). It toggles.
  - Cut the root plug (`v_aq:plug`).
  - Swing the crane to set the trough (`v_aq:crane`).
- **Solution:** all three set, in any order: diverter to SANCTUM, plug cut, trough set. Water then runs west to the Sanctum.
- **Fail state:** a diverter set to HEARTH leaves the puzzle unsolved, and the water visibly runs the wrong way. Turn it back.

## 6. Heartwood Alignment

- **Teaching:** the record `v_heartwood` and the light. A sap-lit opening in the root ceiling throws a beam that stops at the first lens out of line.
- **Pieces:** three lens rings, turned by levers `v_ring:1..3` in quarter turns.
  - Ring 1 also drags ring 2 back a quarter.
  - Ring 2 also pushes ring 3 on a quarter.
  - Ring 3 turns alone.
- **Start:** 1, 3 and 2 quarters out.
- **Solution:** ring 1 three times, then ring 3 twice. R1 = 1+3 = 4, so 0. R2 = 3 + 3×3 = 12, so 0. R3 = 2+2 = 4, so 0. The beam falls whole and the living door opens.
- **Fail state:** none. The beam shows how far the alignment reaches after every turn.

## Tested

`tools/vareth/vareth_test.tscn -- --only=m4` (real interactables, real flags) passes 14/14:
- each puzzle's blocked states;
- each puzzle's wrong-input states, where it has them;
- each solved state;
- the Sanctum water-lock reacting to the aqueduct;
- puzzle pieces locking once solved.

Section `save` checks that puzzle flags survive a save, reset and load.
