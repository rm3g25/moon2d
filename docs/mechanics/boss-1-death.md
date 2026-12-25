# The death of TEK-R1

Status: stage 1 built (3.0.147), stage 2 to come. The look is settled on a
stand, a page that draws the scene by the game's own means: triangles with
a texture and a colour in each corner, blend or add, a render target. The
stand is the reference, number for number. This takes TEK-R1 out of
`plans/cinematics.md`: its death is drawn by code, not by a video.

## Why it dies like this
The protocol is sacred, even when it kills its own (`lore/LORE.md`). The
disc's rim is an accelerator, and the last line of the protocol is to draw
the whole field of battle into it and burn it, the intruder with it. But
the hero has cracked the rim: the field falls in on itself, and the only
thing the protocol burns is the robot.

## The scene, seconds from its start
| from | what |
|---|---|
| 0.62 | the last blow; the rim runs down, the lamps go out, a pause |
| 2.0 | the eye lights, the rim runs the other way till its segments are gone |
| 2.9 | the rings part onto axes of their own, a vortex, the lines of the field, lightning to the pads and the ground; the frame bends about the disc |
| 4.75 | the rings lock into one plane |
| 5.15 | all of it falls into a point; dark |
| 5.86 | the frame of the blow - black shapes on white - then the blast: the beams out of the poles, the fire, the wave through the whole frame, time all but stopped on its crest |
| 7 | the eye drops, rolls to the hero, looks at him and goes out |

## Decided
- **Drawn live by code.** It dies anywhere on the arena, costs no memory,
  and only this way can the arena itself bend. In reserve: the fire alone
  as frames, if old video cards choke on the smoke.
- **The hero keeps full control: he walks and shoots, and hits nothing** -
  his bullets bend aside and go into the vortex. So the camera does not
  move in: a crosshair over a grown frame would lie.
- He cannot be wounded while it lasts, and what else is on the screen
  holds still.
- The boss's fan of 2008 (two fans of 880 shards) is not fired in this
  death.
- This is the ceiling of level 1: the Ram has to beat it.

## Stage 1: what bends the world (3.0.147)
Nothing in it knows the disc; the Ram and the train can use it.
- **`Core/Render.Bend`** - the rule of the bend at one moment (`TBend`: a
  well about a heart, its fall, two waves) and the grid of 72 by 54 cells
  that shows the frame through it (`TBendMesh`). The frame's edges stand.
- **`TFrameTarget.CloseBent`** - the frame drawn into the texture comes to
  the window through that grid.
- **`Game/Game.Upheaval`** - the clock: gather, hold, fall, dark, the
  blow, the wave and its echo, and the gloom: the light goes with the
  well, is all but gone in the dark, comes back with the blow. The lengths of the stages come with the
  start.
- **`TGameApp.Pace`** - how fast the world goes against the clock on the
  wall. The logic ticks come further apart and the frames do not, so what
  is drawn between ticks stays smooth. Sound keeps its own time.
- `TMoonGame.DrawWorld`: the world goes through the texture only while
  something bends it. The HUD is neither bent nor dimmed; the bars beside
  the frame are dimmed with it (`DimBars`).

## Stage 2: the disc itself
The rings, the field, the vortex, the blast, the eye and its way to a real
floor (over a pit it just falls), the frame of the blow, the sound, the
victory held till the blast, the boss's death wired to all of it.

## Journal

### 3.0.147: the bend and the pace (2026-12-25)
- The bend's numbers were taken off the stand's grid and stand in
  `Tests.Render.Bend`.
- `Pace` is asked by the ticks alone, so the crest begins and ends on a
  tick: about 0.7 s to the eye against the stand's 0.6.
- The gloom was first left to stage 2 and Q had no dark in its plan; the
  first live run missed it at once. It belongs to the upheaval, not to
  the disc, and the dark also covers the frame where the well is gone.
