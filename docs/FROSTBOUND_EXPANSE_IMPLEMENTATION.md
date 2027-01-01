# The Frostbound Expanse: how it is built

Region code: `scripts/world/frost/`. World z = local z + 2300. Data: `data/frost/`. Scenes: `scripts/story/chapter6.gd`. In one scene the player walks as Aera for a short time (`scripts/story/as_aera.gd`).

`frost_region.gd` zones, light, encounters · `passage.gd` `sunna.gd` `icefields.gd` `spires.gd` `sanctum.gd` `city.gd` `palace.gd` `edge.gd` the areas · `night.gd` `wrong.gd` the places only the story leads to · `foes.gd` who stands where · `hour_pane.gd` what Echo is asked in the boss room · `scripts/world/far/memory.gd` the memory mechanic.

**Tests, 1 January 2027, all passed:** wrong 11, lake 11, home 7, road 4, sunna 4, bridge 3, thin 2, spires 6, sanctum 11, city 7, winter 8, palace 7, save 6, fall 2, squads 22. Memory Warden duel in a window 6 of 6.
**Speed**, 1280x720, High: 12.4 ms on average (80 frames a second), slowest 26.4 ms. Compatibility renderer: 14.0 ms (72), slowest 36.7 ms, with one long wait the first time the Sanctum was seen.
Play it by hand: `godot --path . res://tools/far/visit.tscn -- --land=frost`
