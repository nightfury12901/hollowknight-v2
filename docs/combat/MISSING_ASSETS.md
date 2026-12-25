# Missing animations and assets

Nothing here stops the combat from being played. These are the places where what is on screen is still a stand-in.

## 1. Kael: the most useful thing to get

His sword arm, body, lean and steps are posed by code. His model has no working leg skeleton, so walking,
stepping, kneeling and falling are approximations, and his off hand does not truly grip the sword.

- **What:** Kael as one skinned model with a full humanoid skeleton (hips, spine, neck, head, both arms with hands, both legs with feet).
- **Format:** GLB (best) or FBX. 1 unit = 1 metre, feet at the origin, T-pose or A-pose. Textures up to 2K. About 20,000 to 40,000 triangles.
- **Bones:** Mixamo names, or Godot's humanoid names, so free animation sets can be used on him.
- **Sword separate** from the body, as its own mesh.

### Clips for Kael (in place, 30 fps, separate clips)

| Need | Clips |
|---|---|
| Movement | idle, combat idle, walk, run, sprint, strafe left and right, walk back, jump, fall, land |
| Defence | guard idle, guard hit, parry (2 variants), guard broken, step forward, back, left, right |
| Lights | four one-handed cuts that flow into each other, thrust, retreating cut, dash cut |
| Heavies | overhead, wide two-handed cut, rising cut, spinning finisher, leaping slam, held charge loop |
| Other | air strike, downward stab, running strike, 3 finishers |
| Hurt | light hit front and back, heavy hit, knocked down, get up, death |
| Powers | throw a wave, slam the hand down, reach and pull, release |

## 2. Enemies and bosses

The ten enemy types and the Gate-Breaker are built and animated in Blender for this project. They are complete in
function, but blocky and not production quality. The clip list for each is in [ADDING_CONTENT.md](ADDING_CONTENT.md).
Good order to replace: Hollowed Knight, Oathbound Captain, Gate-Breaker, Frostbound Archer, then the rest.

- No enemy has separate front, back and side hit reactions: one Hurt clip, plus a lean away from the blow added by code.
- Launch, knockdown and getting up are done by moving and tipping the whole body. Wanted: Launched, Down, GetUp.
- Finishers are not paired animations. Kael and the enemy each play their own part. Wanted: paired finisher clips.
- The Corrupted Sentinel is posed by code and has no skinned armour.

## 3. Licences

Anything from Fab must be Standard licence, or CC0 / CC-BY elsewhere. Fab "Personal" licence files cannot be used.
Mixamo clips can be used in a game, but the raw files should not be shared in a public repository.

## 4. Left out on purpose

- Sound: not worked on in this phase. Moves call the existing placeholder sounds by name, so new ones can drop in.
