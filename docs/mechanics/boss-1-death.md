# The death of TEK-R1

Status: built (3.0.147 - 3.0.150), judged live and taken. The look was settled on a
stand, a page that draws the scene by the game's own means: triangles with
a texture and a colour in each corner, blend or add, a render target. The
stand is the reference, number for number: `tools/disc-death/stand`, open
`index.html`. This takes TEK-R1 out of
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

## Stage 2: the disc itself (3.0.148)
`Game/DiscDeath/`, all of it drawn from the clock: the same second shows
the same picture.
- **`DiscDeath.Scene`** - the clock from the last shot on, the stand of the
  rings, the light, the pull on the bullets, and the eye: a body that falls
  to what is solid, hops, rolls toward the hero and stops short of him.
  Over a pit nothing catches it. It draws nothing.
- **`DiscDeath.Rings`, `.Storm`, `.Blast`** - what is drawn; **`.Painter`** -
  in what order, and the frame of the blow; **`.Space`** - a ring in depth;
  **`.Art`** - the pictures by name. **`Core/Render.Strokes`** hands the
  triangles to the card in runs of one texture.
- It lies over the bent and darkened world and is not bent with it. The
  rings need no sorting: far half of the outer, far half of the inner, the
  hub, the near halves.
- `TFrameTarget.AddLight` - the light of the disc and of the blast: the
  bent frame added over itself, so what is lit gets brighter and the dark
  stays dark.
- **The pictures** are made by `tools/disc-death/build_set.py` and live in
  `boss1-disc.mset` with the disc's own; **the sounds** by
  `tools/sounds/discdeath.py`: the charge and the blast are two files, so
  the blast is heard on its tick.

### In the game
- `"deathScene": true` of the boss in monsters.json turns it on. Without
  it the boss dies as in 2008: the death frames and the fan.
- The last shot: a wreck's blast, the music fades, the scene starts
  (`TMoonGame.BeginDiscDeath`). The robot is dying and is not drawn by
  itself.
- Till a third of a second past the blow the monsters, their bullets'
  makers and the events of the screen stand (`HoldsWorld`); the pads fly
  on. The hero is spared for two seconds past the blow, in a pit too.
- Dead iron takes his bullets in sparks; from the waking on the vortex
  bends them in, and they are drawn as lights over the dark.
- The blow (`StrikeDiscBlow`): the monsters' bullets are gone, the pads
  swing (`TPad.SwingFrom`: all at once and by as much, their riders with
  them), the score, the caption, the suit off, the victory track and the
  400 ticks to the next level.
- Q strikes the disc of the screen down where it is; since 3.0.151 the
  first press starts its rage (`boss-1-rage.md`).

### Not taken from the stand
- The hero does not brace and is not thrown back: he is the player's.
- The pads are not pulled in by themselves: the bend does it to the eye.
- They swing by 11 units wherever they are and all from the blow on; on the
  stand by up to 40, the less the farther, each as the wave comes. They die
  down slower, 0.9 a second against 1.35: there the smoke is gone when
  they are still already.
- The bend holds through the dark, and the blow lets it go in 0.2 of the
  world's seconds, most of them on the slow crest. On the stand it is cut
  off as the dark comes.
- The violet of the rock does not wake, the lamps of the pads do not fail.

## Journal

### 3.0.153: the rows over the figures (2026-12-27)
- The row of lives of an enemy hit just before the last shot hung bright
  over the dark till the blow: drawn over the world, and its clock stood
  with the held field. It dims with the world now, and runs out.

### 3.0.150: the pads and the blast (2026-12-26)
- Two finds of the live run: the pads wound into the vortex stood in their
  places at once, and did not swing after the blast as the stand had
  promised. The first was the stand's own cut, left to the dark to hide,
  and the dark did not; the second had been cut down in stage 2 to a rock
  of a second, over before the smoke was gone.
- The first cure let the bend go smoothly in the dark, and swung the pads
  by the stand's numbers. Judged live: a caricature by half, no weaker far
  off - the blast is mighty - and the way home has to begin with the blast
  and not before it. So the bend is the blow's to let go, the throw is one
  for all, and home and out is one movement.
- The frame of the blow goes through the bend for that: with straight
  shapes the pads would leap home for it and back.
- The swing moves the pads, it is not drawn alone: feet, shards and the
  eye ride it by the rules of any moving pad. The calm flight home after
  the fight waits till they hang still.

### 3.0.149: the eye on a pad (2026-12-25)
- The live run took the scene as it is and found one thing: what falls on
  a pad did not bob with it. The eye and the shards of every blast ride it
  now. The scene ticks after the pads for that.

### 3.0.148: the disc itself (2026-12-25)
- The scene's units, the bend and the upheaval were built with Free Pascal
  outside the game, over a still of the arena and through SDL's OpenGL:
  that is where their picture was looked at first. The wiring in
  `TMoonGame` was not: it is compiled and run by the author.
- SDL's software renderer turns a mesh cell that happens to be a rectangle
  into a plain copy and loses its color there: white squares about the
  heart. It is the stand-in's fault, not the game's: the cards draw
  triangles.

### 3.0.147: the bend and the pace (2026-12-25)
- The bend's numbers were taken off the stand's grid and stand in
  `Tests.Render.Bend`.
- `Pace` is asked by the ticks alone, so the crest begins and ends on a
  tick: about 0.7 s to the eye against the stand's 0.6.
- The gloom was first left to stage 2 and Q had no dark in its plan; the
  first live run missed it at once. It belongs to the upheaval, not to
  the disc, and the dark also covers the frame where the well is gone.
