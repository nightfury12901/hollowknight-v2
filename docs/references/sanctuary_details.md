# Sanctuary Detail References

For each element: the direction, then what is built and where.

## The Guardian
- **Direction:** an ancient oath-bound presence, not a figure in a room. Hooded, face a void, both hands on a planted sword. Wrists chained (the oath binds it). A crown of seven blades (the seven founders). The supplied hooded-colossus image sets the scale relationship.
- **Built:**
  - `guardian_colossus.glb`: 19 m in the model, placed at 0.95 scale on a 0.6 m plinth at the north end of the Sanctum (`sanctum.gd`, `COLOSSUS`).
  - Lit by a cold spot from the oculus plus a faint light shaft.
  - Inscription at its feet: "WHAT WAS SWORN HERE IS KEPT HERE".
  - Guardian Ilyra stands on her dais at its feet, so the player always sees person against oath.

## The Seven Blades
- **Direction:** enormous, individually recognisable monuments, each with a carved base and inscription.
- **Built:**
  - The Court of the Seven Blades (`west.gd`, `_build_keep`): seven 9 m founders on 1.95 m octagonal pedestals around a stepped dais with a compass.
  - Each founder's name is on a recessed inscription panel facing the centre.
  - Poses differ: planted, salute, and the Seventh kneeling.
  - The blade is a separate mesh, so the solved state glows gold.
  - The puzzle (turn the statues to the reliefs) is unchanged.

## Bell Chamber
- **Direction:** architectural storytelling with bells, reliefs, carved text, worn stone and ritual evidence. The order is discovered by reading the room.
- **Built:**
  - Room raised to 14 m. A heavy timber yoke on stone corbels carries seven `order_bell.glb` bells.
  - Each bell has a ribbon in its colour and a **carved symbol plaque** on the wall behind it: a solid icon shape plus the incised word, replacing the floating labels.
  - **The Vigil tablet** on the south wall, 15 × 8.4 m, has seven verses. Each verse starts with the same carved icon as its bell:
    1. I. THE STAR ROSE FIRST
    2. II. THEN THEY RAISED THE TOWER
    3. III. THEY SWORE UPON THE BLADE
    4. IV. THE WAVE BROKE. THEY HELD.
    5. V. THEY LIT THE FLAME
    6. VI. THE ROOT TOOK THE FALLEN
    7. VII. LAST, THE CROWN WAS HOLLOWED
  - This matches `VIGIL_ORDER`, and the playtest checks it.
  - "Study the Vigil tablet" opens the full record (`lore.json`, `vigil_mural`).
  - Candles before the tablet show progress, and a saluting founder watches from the corner.

## Inscriptions
- **Direction:** physically carved, legible at normal camera distance.
- **Built:** `kit.inscription()` makes a dark recessed panel with pale granite mouldings and large unshaded single-sided letters (60–120 px). It is used for:
  - pedestal names
  - gate names
  - the Vault
  - the Sanctum
  - the Vigil
  - the Ancient Way
  - the Waygate

## Gates
- **Gate of Arrival** (`approach.gd`): a 1.55× gothic arch over the road, saluting founders and banners.
- **Western Bastion gate:** moved to z 26 so the camera no longer clips into the courtyard tower.
- **Ancient Way:** in the Sanctum, an inscription over the west door. In the gorge, an Order arch, an inscription and braziers.
- **Vareth Waygate:** a 1.1× Order arch kept by two planted founders, with braziers and the inscription "THE WAY TO VARETH".

## Aqueduct
- **Direction:** Crown-precise spans, frozen. Ice is the only blue, and it reads as an accent.
- **Built:** unchanged geometry. The ice is tinted `#8fd0e0`, and water is teal with emission.
- **Open:** a stronger arch rhythm under the spans.

## Courtyard
- **Built:** the black-roofed base hall was replaced by the roofless **Hall of Arrival**: ribbed columns (two broken), an architrave and a pointed arch framing the north view.
- **Open:** replacing the small courtyard statues with founder GLBs.

## Bastions
- **Built:** the Western Bastion is now the open-air Court of Blades:
  - armory racks under an awning
  - braziers
  - the vault door under an arch, leading down to the Vault of the Seven (crypt)

## Hospice
- **Direction:** intimate, healing, the one warm place.
- **Built:**
  - lantern porch with a warm light
  - window sills
  - herb beds
  - a drying line of linen
  - the existing hearth, cots and Joric

  Warm light is a compact block, per the art bible.

## Kit 2 (Phase 3 geometry pass)

Built by `tools/blender/build_sanctuary_kit2.py` (it imports kit 1's helpers), exported to `assets/environments/sanctuary_monuments/` and registered in `scripts/world/sanctuary/monuments.gd` (FILES, simple colliders, automatic camera hulls on layer 2, none for `citadel` and `vault`).

| Piece (kind) | Shape | Where it stands |
|---|---|---|
| `pillar_a` / `pillar_b` / `pillar_c` | Order pillars: clustered with blade reliefs and a bell capital; fluted with an inscription recess and a cushion capital; broken at 7.5 m | Courtyard colonnades (0.62), bastion arcades (0.55), bell arcade (0.5), approach outworks |
| `capital_fallen` | A capital lying on its side | Beside every broken pillar |
| `arch_span` / `arch_span_broken` | A pointed arch springing ±4 m, and a broken half | Between pillars (X-scaled to the real spacing); the viaduct remnants on the approach |
| `bell_<symbol>` ×7 | Distinct profiles, the sign in relief, a timber yoke and iron straps | Bell Chamber, on chains of different lengths, in the original left-to-right order |
| `blade_0..6` | 17 m founder blades on carved plinths, each with its own guard and pommel; the Seventh is broken | The Sanctum's trial pillars (0.75); founder names cut into the plinth fronts |
| `colossus` (v2) | Layered pauldrons, a gorget, a tabard with the seven-blade mark and an inscription band | The Sanctum's north end (0.86) on a stepped throne platform |
| `seven_monument` | Tiers with a broken arc, an octagonal relief drum, a stele with the mark, six planted blades and an empty seventh socket | Courtyard centre (z 14), replacing the obelisk |
| `citadel` | The Fallen Citadel: curtain wall, bastions, a nave with a broken roof, twin towers (one broken), a rose window, a spire with the Crown beacon | Beyond the south ridge (z 190, 1.55×), fog-exempt with baked haze, seen from the approach and the courtyard |
| `vault` | A 10×10 groin vault bay | The Sanctum ceiling; the two bays over the nave axis stay open for the oculus shafts |

Pedestal inscriptions (HESK, ORREL and the rest) were investigated. They were dark panels 1.66 m out from the pedestal centre, in front of a narrower shaft, with bright unshaded text, so they read as floating UI labels. They are now pale stone tablets set into the pedestal, with dark lettering.
