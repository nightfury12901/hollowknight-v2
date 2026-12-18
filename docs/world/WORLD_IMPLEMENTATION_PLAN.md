# World Implementation Plan (Design Only)

This document maps the world proposal to the actual inspected Godot project. No systems are implemented by this phase. The active project is Godot 4.8, GDScript and `gl_compatibility`; the 3D visual prototype builds a compact Sanctuary at runtime, captures 3D in a 960×540 `SubViewport`, then applies `assets/shaders/full_ascii.gdshader`. `GameState` currently stores only player name, current region, Corruption, experience and level in memory. The separate `scenes/world/game.tscn` is a 2D `Node2D` world with `CharacterBody2D` and ASCII drawing. Do not conflate that path with the active 3D prototype.

## Current capability inventory

| Area | Exists now | Reuse / gaps |
|---|---|---|
| Region scenes/map | One runtime-built Sanctuary in 3D prototype; one separate 2D ASCII world | Need region scene contract, map UI/data, transition/loading, connection records |
| Terrain/props | Shader ground, collision, authored rubble/vegetation clusters, runtime MultiMesh grass | No heightmap, terrain editing, streaming or region kit |
| Lighting/weather | Sanctuary local lights, custom 3D FX/particles | No world weather framework, dynamic day cycle or reusable fog volumes |
| Player/traversal | 3D movement, sprint, dodge, camera orbit/zoom, mouse aim; separate 2D movement scene | No jump/climb/swim/rope/context interaction system confirmed; procedural rig poses constrain traversal |
| Combat/enemy | Sword/shadow actions and Sentinel loop with telegraphed melee | No generalized boss state machine, encounter framework or enemy roster |
| ASCII rendering | Full-screen ASCII shader on SubViewport in 3D slice; separate ASCII world script | Preserve output path; test every new material/particle in viewport |
| Dialogue/quests/NPCs | None confirmed | Need conversation, choice, journal, quest state and NPC state persistence |
| Inventory/loot | None confirmed | Need item definitions, containers, equipment, rewards and save-safe identifiers |
| Navigation | No project navigation system confirmed | Start with built-in `NavigationRegion3D`/`NavigationAgent3D` only where authored pathing requires it |
| Save/progression | Small in-memory `GameState` autoload | Need versioned save schema, atomic write, migrations, checkpoints and world state |

## System contracts to design before code

1. **Region scene architecture:** one region root scene owns environment, spawn points, local encounters and interactables; shared player/UI remain persistent or are transferred by a central scene coordinator. Region data uses stable string IDs matching the seven production names. Decide packed-scene versus streamed subscene after one transition prototype.
2. **Map and transitions:** route records contain origin, destination, route ID, gate state, entry spawn and return spawn. Physical transition plays first; after discovery, beacon fast travel uses the same destination records. Guard against sequence skipping and duplicate loading.
3. **World state/save:** stable IDs for fragments, gates, puzzles, chests, bosses and quest choices. Save format includes schema version, region ID, spawn/checkpoint, inventory, equipment, Corruption, quest flags and world-state flags. Do not save transient attack state. Preserve master-spec invariant that 100 Corruption cannot delete progression.
4. **Interaction/puzzle:** common interactable contract emits state change, feedback and stable save key; puzzle combines authored pieces rather than a universal puzzle solver. Journal hints are optional and deterministic.
5. **Content systems:** dialogue/quest use data resources or authored scenes; rewards reference item IDs; NPC/faction responses read quest and Corruption state. Avoid hard-coded region conditions spread through unrelated scripts.
6. **Boss encounters:** reusable telegraph, phase, arena boundary, defeat, reward and checkpoint signals; bespoke boss movement/arena mechanics remain specific. Never force one generic giant humanoid template.

## Reference repository evaluation

`GameDev-References/TOOLKIT_GUIDE.md` and `INTEGRATION_ROADMAP.md` were read. All checkouts are references, not installed game dependencies.

| Reference | Fit / status | Recommendation, dependency and risk |
|---|---|---|
| Terrain3D | Best future fit for authored outdoor elevation and painted ground. Local checkout is 1.2.0-dev; guide notes v1.1.0 release adds Godot 4.8 support. | Evaluate a pinned stable package in isolated Compatibility/SubViewport scene only when Sanctuary expansion needs authored heightmaps. GDExtension binary and `gl_compatibility`/ASCII capture must be proven; do not replace runtime ground yet. |
| Effekseer | Local repo is authoring/runtime C++ source, not the Godot addon; separate EffekseerForGodot4 integration needed. | Defer. Current `Fx3D` renders effects inside ASCII viewport. Any plugin must render in that chain, support Godot 4.8/Compatibility and ship matching binaries. |
| godot_voxel | Voxel Tools source and GDExtension path; local docs describe GDExtension support as work-in-progress. | Defer unless a real destructible cave/overhang mechanic is approved. Overkill for fixed authored levels, adds native binary, collision and LOD risk. |
| JoltPhysics | Local repo is standalone C++ library; Godot provides built-in Jolt option in supported 4.x versions. | No direct integration. Keep current engine physics; test built-in backend only against measured issue in disposable copy. Backend swap may change contacts/tuning. |
| recastnavigation | Standalone C++ Recast/Detour, no Godot binding in checkout; Godot has built-in NavigationServer3D. | Start with built-in navigation if enemy pathing needs it. Direct Recast adds custom binding, build/export burden and data synchronization. |

Check exact release license and platform artifacts before any future adoption, as the repository guide requires. None is necessary for the initial world blockout.

## Dependency graph and implementation order

```mermaid
flowchart TD
 A[Canon and region IDs] --> B[Scene / transition contract]
 B --> C[One Sanctuary-to-Vareth greybox]
 C --> D[Traversal prototype and camera checks]
 D --> E[Interactable + stable world-state IDs]
 E --> F[Save schema and one puzzle / chest]
 F --> G[Quest + dialogue + NPC state]
 G --> H[Boss encounter contract]
 H --> I[One full region vertical slice]
 I --> J[ASCII visual/performance review]
 J --> K[Repeat region kit and content]
```

**Recommended sequence:**

1. Resolve canon naming and decide current 3D path as production baseline versus separate 2D scene status.
2. Define region IDs, save keys, route graph and transition scene ownership on paper.
3. Greybox one physical Sanctuary→Vareth crossing using current movement and camera; do not block it on unbuilt swimming/rope systems.
4. Validate jump/mantle needs with Kael's imported rig and actual ASCII render.
5. Implement stateful interaction, checkpoint/save and a single puzzle/container slice only after design approval.
6. Add quest/dialogue/NPC data contracts, then one return-state change.
7. Generalize Sentinel encounter into a boss contract; prototype a non-humanoid regional boss.
8. Evaluate Terrain3D only for representative outdoor region; evaluate underwater/voxel technology only if confirmed mechanics demand it.
9. Build the remaining regions by authored kit, measure integrated-GPU frame time and glyph readability on the actual target.

## Risks, assumptions and unresolved decisions

- The current project README calls the state a playable development slice; docs claim no persistent saves, quests, inventory or multiple enemies. This plan treats those as absent until verified.
- Do not infer rigged traversal animations from the imported GLB: present rig work includes controller-driven pose experimentation but not full locomotion/action clips validated for jump, climb or swim.
- Underwater swimming is a large camera/control/air/combat dependency; design a dry-route fallback before making it mandatory.
- Large particle counts, thin foliage, fog and high-contrast glyph edges may reduce legibility or performance. Review SubViewport captures and integrated-GPU frame timing.
- Naming conflicts and uncertain ending/Guardian canon are listed in [WORLD_BIBLE.md](WORLD_BIBLE.md); resolve them before localization or save schema migration.
- Do not commit, install plugins, replace assets/scenes, or change gameplay code as part of this documentation phase.
