# THE HOLLOW CROWN â€” MASTER SPECIFICATION

## Identity
- Genre: Dark fantasy action RPG
- Perspective: Top-down 2D
- Combat: Real-time, skill-based, Soulslike-inspired
- Visual identity: Hybrid ASCII environments, detailed animated characters, atmospheric effects
- World: Semi-open, seven kingdoms
- Engine: Godot 4.x / GDScript
- Initial platform: Windows desktop
- Performance target: 60 FPS at 1280x720, with integrated-GPU support as a design goal

## Story
Eldoria was protected by the Crown of Eternity, which maintained the boundary between the mortal world and the Abyss. The Crown shattered, scattering its fragments across seven kingdoms. Kael Varyn, last swordmaster of the Order of the Seven Blades, survived by accepting forbidden power. A fragment of the Hollow King now lives inside him and seeks control of his body.

## Protagonist
Kael Varyn, 27, wielder of Varynth, the Severing Blade. Attributes: Strength, Dexterity, Endurance, Willpower and Shadow Mastery. Resources: Health, Stamina, Shadow Energy, Experience, Mastery Points and Corruption.

## Three skill trees
1. Swordmaster: Quickdraw, Perfect Deflection, Blade Dance, Severing Edge, Phantom Step, Thousand Cuts.
2. Shadow Arts: Shadowstep, Umbral Chains, Black Lance, Soul Siphon, Phantom Blade, Abyssal Rupture.
3. Hollow Path: Blood Hunger, Living Shadow, Void Counter, Possession, Hollow Form, Eclipse Incarnate.

## Corruption
Corruption ranges from 0 to 100 and is independent of character level and Shadow Arts progression. It changes dialogue, NPC reactions, visual effects, available encounters and story outcomes. At 100%, trigger a possession sequence; never delete progression.

## Seven regions
Vareth, Aetherion, the Weeping Forest, Frostgrave, Solmire, Ashenreach and the Abyss. Use handcrafted maps with controlled procedural variation for optional encounters and dungeons.

## Production milestones
M1 Foundation and rendering.
M2 Combat foundation.
M3 Character progression.
M4 Darkness and corruption.
M5 World and exploration.
M6 Narrative and quests.
M7 Bosses and encounters.
M8 Campaign expansion.
M9 Optimisation and release.

## Development rules
- Build one milestone at a time.
- Run and test the project after each milestone.
- Preserve working functionality.
- Keep systems modular and data-driven.
- Never claim a feature works without testing it.
- Prefer original or properly licensed assets.
- Profile performance on lower-end hardware.
