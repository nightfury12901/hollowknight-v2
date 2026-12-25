# Character art bible

One world, many makers. Every figure should look as if it was built from what its region has to hand.

## Rules for everyone
1. **Silhouette first.** Black out the figure: you should still know who it is. Test it in the showcase line-up.
2. **Real proportions.** People are 1.5 to 1.9 m with ordinary builds. Size belongs to guardians, beasts and bosses.
3. **Few materials, worn honestly.** Three or four per outfit. Wear sits on edges and hems, dirt in folds and near the ground.
4. **One accent.** One bright thing per person: a scarf, a lens, a crest.
5. **Corruption grows from the body.** It enters at a wound, joint or crack and follows the anatomy. Never a purple film over the whole figure, and never on the living.
6. **Light has a meaning.** Violet: corruption. Yellow-green: sap and spores. Pale blue: frost, or Aetherion lenses. Gold: the Order's oath.
7. **Eyes tell you the state.** Lit eyes mean hostile or not human.

## Regions
| Region | Materials | Colours | Shapes | Emblem |
|---|---|---|---|---|
| Sanctuary and the Order | blackened steel, bronze edges, dark leather, burgundy wool, gate stone | black, burgundy, dull bronze | plates that lap, upright lines | seven blades in a ring |
| Vareth | bark-dyed wool, hide, rope, wood, moss, sap | emerald, brown, ochre, faded red | layers, wraps, uneven hems | a leaf with its veins |
| Aetherion | pale limestone, aged gold, dark glass, blue wool | cream, gold, deep blue | circles, long robes, instruments | eight-pointed star |

## Regions to come: rules only, no designs fixed
| Region | Direction |
|---|---|
| Ashen Reach | cracked ceramic, soot, slag, iron; heat shows through cracks; soot veils |
| Drowned Kingdom | teal-stained silver, shell, rope, bells; cloth that hangs wet |
| Frostbound Expanse | thick white felt, horn, pale leather; faces mostly covered |
| Hollow Depths | bone white, ink; shapes defined by what is missing |

## Budgets
| Tier | Triangles | Texture | Rig |
|---|---|---|---|
| Kael | 130,000 to 150,000 | 4096 outfit, 2048 skin | own, 70 bones |
| Main boss | 45,000 to 120,000 | 2048 | own |
| Named person | 45,000 to 75,000 | 2048 | shared, 53 to 57 bones |
| Elite | 40,000 to 70,000 | 2048 | shared, or own if a beast |
| Regular enemy | 30,000 to 58,000 | 2048 | shared, or own if a beast |
| Townsperson | 32,000 to 53,000 | 1024 | shared, 53 bones |

## How a figure is made
1. People: a face and build in `roster.py`, an outfit from `wardrobe.py` and `garments.py`, then `cast.py`.
2. Beasts and stone things: a sculpt in `bestiary.py`, then `creatures.py`.
3. Look at four views and the face before building at full size.
4. Import, then check it in the showcase, still and moving. Then check it in its own scene.
