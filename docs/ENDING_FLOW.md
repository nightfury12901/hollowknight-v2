# How the game ends

The choice is made with the body, in the room with the plain chair, after the Hollow King falls and `empty_seat` has played.
The code is `scripts/story/chapter9.gd` (`choose`, `_run`). Who can hold Kael is `scripts/story/helped.gd`.

| What the player does | Flag it leaves | Scenes, in order | Then |
|---|---|---|---|
| Sits in the chair (F) | `ending.new_guardian` | `end_guardian` | credits, back to the hall |
| Strikes the Crown | `ending.broken_crown` | `end_broken`, `end_stair_empty` | credits, back to the hall |
| Cuts the lines (guard + V), six or more helped | `ending.hollow_crown` | `end_hollow`, `end_daylight`, `end_last` | credits, `washing_line`, back to the hall |
| Cuts the lines, five or fewer helped | `ending.broken_crown` | `end_hollow`, `end_stair_empty` | credits, back to the hall, and a line that says there were not enough of them |

- The third is never explained to the player in words. Holding guard after winning Sever shows the lines.
- Sefa, Joric and Bexa always count, so three more are needed. The full list of sixteen, with what each one needs, is in `helped.gd`.
- How often the player died changes nothing.
- After the credits Kael stands in the hall again with the chair still empty. Any other ending can be taken, and the world can be walked. `ending.count` counts endings seen.
- Every ending scene can be skipped, and skipping still leads to the credits and back.

## Checked on 1 January 2027, by the test player
`sit`, `strike`, `sever` and `few` in the Depths tests each go from the choice, through the scenes and the credits, back to the hall with control returned. All passed. The scenes were also looked at as stills. They have not yet been watched as one recorded film.
