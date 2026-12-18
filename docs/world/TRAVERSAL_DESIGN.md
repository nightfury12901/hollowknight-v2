# Traversal Design

This is a traversal proposal, not a claim about current controller abilities. Present prototype evidence: WASD movement, Shift sprint, Space Shadow Step dodge, a third-person orbit/zoom camera, mouse aim, and controller-driven procedural poses on Kael's rig. The 2D `CharacterBody2D` player is a separate scene/path. No authored jump, climb, swim, rope, mantle, ledge, ladder or traversal animation system was found. Validate all new movement with Kael's actual rig before region production.

## Traversal vocabulary

| Verb | Player interaction and feedback | Environment / animation requirement | Region use / ability |
|---|---|---|---|
| Walk / run / sprint | Existing directional movement; sprint by Shift; speed/footfall cue | Existing movement pose is procedural; verify acceleration and collision | All regions; baseline |
| Dodge / Shadow Step | Existing Space dodge; directional displacement and shadow afterimage | Existing action pose/effects; not a climb or blink route | Combat and short gap repositioning; baseline combat action only |
| Jump / fall / land | Contextual jump; clear takeoff arc and landing dust/audio | Requires airborne state, gravity, fall damage policy, jump/fall/land poses or readable procedural equivalents | Ravines, broken paths; new capability |
| Mantle / climb | Context prompt at tagged lip; hold/tap interaction; hand glow/outline | Root motion or authored hand/foot contacts; climbable marker, top clearance, ledge snap | Sanctuary walls, Vareth roots, Aetherion stone; new capability |
| Narrow ledge / crouch | Slow balance walk or squeeze-through prompt; camera eases closer | Ledge width/clearance tags, collision and animation pose; test sword clipping | Aetherion cliff, Depths fissures; new capability |
| Rope / chain | Attach at anchor; directional swing or controlled slide; anchor highlight | Rope physics or authored spline, release window, hands/arms IK; not safe with current unverified rig | Vareth canopy, Sanctuary shaft; new capability |
| Lift / moving platform | Step on marked platform; wait/activate; edge lights show destination | Platform collision timing and interruption; can prototype with rigid authored path | Aetherion, Depths, Ashen; new capability |
| Bridge / unstable surface | Cross before collapse; cracks and sound escalate | Stable collision until cue ends; avoid unpredictable falling | Frostbound cornices, Ashen crust; new capability |
| Water / dive | Surface entry, swim controls, air meter only if system approved | Full swim locomotion, camera, buoyancy/current, underwater combat/air rules | Drowned Kingdom; major new dependency, defer until proven |
| Varynth mechanism | Aim/interact with distinctive Crown-metal anchor; blade rings and route changes | Interaction trace, stateful mechanism, authored socket; no universal sword hook implied | Gates, counterweights, corruption anchors; new ability only if story grants it |
| Corruption interaction | Approach safe side, expose seam; Shadow ability suppresses or redirects flow | State telegraph; gameplay rule consistent with Corruption meter | Depths and optional chambers; new interaction |

## Design rules and controls proposal

Context actions use one interact binding (proposed `E`) with short on-screen verb and unique silhouette. Jump can use Space only if Shadow Step moves to a separate binding and controller rebinding is addressed; avoid assigning two context-sensitive actions to one press. Do not lock the camera while traversing unless a scripted encounter demands it. Critical routes must have a visible entry and landing, generous collision, and a safe recovery point. Optional routes may require timing or upgraded traversal.

Shadow Step remains the existing combat dodge in the design until deliberate movement-distance/accessibility decisions are made; it must not become an undocumented universal teleport. Varynth can activate designed sockets but should not imply a grappling system unless hook geometry, hand pose and collision are authored. Progression abilities should add shortcuts and optional loops before they become mandatory locks.

## Gating and rollout

1. Validate stable walk/sprint/dodge on slopes, steps and doorway thresholds in the current camera/ASCII path.
2. Add jump/fall/land with recovery rules; use one representative cliff route.
3. Add mantle/climb tags and transitions; test with current rig before placing repeated routes.
4. Add fixed-path lift/platform and one rope/chain prototype only if animation feasibility is established.
5. Design swimming separately; do not gate a required fragment behind it until complete.
6. Add Varynth/corruption interactions after their rules and state persistence exist.

Travel itself is physical before beacon fast travel. Every Ancient Way route and unlock is listed in [WORLD_MAP.md](WORLD_MAP.md). Technical dependencies and scene sequence appear in [WORLD_IMPLEMENTATION_PLAN.md](WORLD_IMPLEMENTATION_PLAN.md).
