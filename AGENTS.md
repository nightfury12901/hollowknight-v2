For any game-development task, load the `router` skill first and follow the skill it points to.

## Local game-development repository policy

- Read the relevant repository documentation in `GameDev-References/` before considering integration.
- Use the smallest relevant part of a reference repository and reuse existing project systems whenever possible.
- Check the exact license, dependencies, Godot 4.8 compatibility, renderer support, and platform binaries before proposing or integrating a dependency.
- Do not copy whole reference repositories into the game project unnecessarily.
- Preserve the ASCII rendering pipeline; verify new visuals inside the game's actual SubViewport and post-process path.
- Test integrations in the actual game and report renderer/platform limitations.
- Work locally. Never commit or push without the user's permission.
