# Places that remember

`scripts/world/far/memory.gd`. A place holds what was there and may hold what is there now. The player calls the past back with Echo (Q + Z).

| Mode | How it behaves | Where |
|---|---|---|
| keep | Called once, stays, and is saved as `echo.<id>` | The bridge on the White Road |
| hold | Stays some seconds and goes thin before it goes. Nobody is dropped without warning | Steps in the Crystal Sanctum |
| look | Stays while it is looked at | The third lens; the Sanctum's bridge |
| away | Nothing to call. Changes when he has seen it and looks elsewhere | The Sanctum's wall |

Any region can use it. The Hollow Depths does, for a stair at the Root.
