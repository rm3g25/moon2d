# The opening of level 3: the satellite falls on the greenhouse

Status: the look is settled on a stand (2026-12-28); nothing is in the
game yet. Part of step 4 (`level-3.md`), and it needs the wide frame of
step 2 (`wide-frame.md`). The stand is the reference, number for number:
`tools/level3-opening/stand`, open `index.html`. The scene is drawn live
by code, not by a video, as the death of TEK-R1 is
(`mechanics/boss-1-death.md`).

## The idea
Level 3 begins on the picture level 2 ended with. Nothing happens for a
couple of seconds, and then the satellite that has hung in the sky since
level 1 comes down on the farm. The home the hero has come to dies before
he has entered it, and he has to go in all the same.

## Decided (2026-12-28)
- **The first frame** is the last one of level 2 - the farm under its long
  dome, the road, the facade with the gate - without the cliff and the
  barge, and wide, 672 x 384. The facade stands at the left edge,
  mirrored; the dome is moved a little to the right, so that the two do
  not overlap.
- **The hero** stands on the road from the start and is the player's all
  along. He does not come out of the house: he goes into it, after the
  blast. This replaces "the gate is the door to the right" of
  `mechanics/finale.md`.
- **The satellite** is not in the first frame. It comes from above on the
  left, aslant, at its full size, not out of the distance. It turns about
  itself, and smoke and sparks trail it as they do a comet.
- **It is a ball**, a real one in three dimensions, and all its smoke
  comes out of one hole that turns with it.
- **It is the satellite of level 1**, and level 1 is to show the same
  ball: `satellite` of `sky.mset`, with its rings, goes.
- **The dome holds the blow** for a moment before it falls.
- **The dust** of the blast creeps over the ground toward the hero, goes
  under his road, which stands higher, and bursts up from below; it covers
  the foreground for a couple of seconds.
- **The soot** falls slowly once the dust has cleared, and does not stop
  till the hero leaves the place.
- **The door** of the house opens then.
- **A new key, E**: enter a door, press a button and the like.

## The scene, seconds from its start
The `T` of `scene.js`.

| from | what |
|---|---|
| 0 | the quiet picture; the door is shut, its lamp red |
| 3.1 | the satellite on its way; in the frame from about 3.9 |
| 5.2 | the blow: a flash, the crest pressed in; cracks run over the glass, thin jets of air, the beacons go out one by one |
| 6.75 | the fall: the ribs give way in a wave both ways, glass, leaves and air fly up, the sun flares free of the glass |
| 7.85 | the satellite is on the ground: the blast, the bent frame, the light on the hills and the road; the sound dies with the air |
| 8.5 - 12 | the greenhouses go out one after another, from the blow outward |
| 9.55 | the dust bursts up from under the road; thickest at about 11, gone by 13.5 |
| 11.6 | the soot, to the end |
| 13.4 | one last leaf comes down on the road |
| 15.95 | the lamp of the satellite blinks twice, for the last time |
| 17.2 | the lamp over the door is amber, the door opens |

E at the shut door clicks and blinks its red lamp. At the open one a
sign with the key stands over the hero; he goes in, the leaves shut
behind him, the picture goes dark.

## How it is made
- **Every piece is a function of the scene's second.** Nothing is stepped:
  a rib, a shard, a puff has its moment of release, its place, its speed,
  and its path is a formula. So the scene can be shown at any moment, the
  picture is smooth between the ticks of 33 Hz, and a restart needs no
  rewind. Only the hero has a time of his own.
- **Only what `SDL_RenderGeometry` can do**: triangles with a texture and
  a colour in each corner, one render target, the frame bent through a
  grid (`Render.Bend` has it).
- **The dome** breaks along its own ribs (`Render.DomeFrames`): 1053 of
  them in the frame. Some fall one by one, most in rigid pieces of a few;
  the stumps along the foot and the lower parts of the belts stay
  standing. The glass is the 464 triangles between the nodes, each with
  its cracks and six shards.
- **The light** of each greenhouse is a picture of its own, added, so each
  goes out by itself. The haze under the dome fades with the lights below
  it and with the air.
- **The satellite** is one flat picture of a hull, 2:1, wrapped onto a
  sphere about a leaning axis, as the game's globes are (`Render.Globe`);
  there are no frames of its turning. The hole is painted by code at a
  known place of that map (`BALL.hole`), and its glow is a second map,
  added. The point turns with the hull: a puff is born where the hole is
  at that second and then goes its own way, so the trail winds; it is
  drawn behind the ball or before it by the side the hole is on. The three
  broken aerials and the lamp are points of the hull too.
- **The dust** has two halves: the one that creeps grows and hastens as it
  nears, by the way from the foot of the dome to the road, and passes
  before the fangs on its last third; the other rises from below the
  frame, most of it before everything, the hero with it.
- **The sounds** are the game's own: `chargerush`, `platform`,
  `hullgroan`, `ragebreak`, `hullbreak`, `discblast`, `stonefall`,
  `padclack`, `shelflatch`. A low pass closes over 2.6 s after the blast
  and opens for the door.

## The hull
The hull on the stand is a stand-in drawn by code (`paintHull`). The
button "Примерить свою обшивку" wraps any picture onto the ball: it is cut
to 2:1 from the middle and its ends are brought together, so a generation
need not be seamless. It must have no hole and no light of its own: the
hole is code's, and so is the sun. The prompt:

> Flat seamless texture of spacecraft hull plating, wide landscape format.
> NOT a sphere, NOT a spaceship: just the flat surface, seen straight on,
> filling the whole image edge to edge. Old lunar satellite, 1970s
> space-age design: off-white and grey metal panels in horizontal rows,
> seams, rivets, vents, small hatches, one burnt-orange stripe and a row
> of small dark windows along the middle. Worn: scratches, soot streaks,
> micrometeorite dents. Perfectly even flat lighting, no shadows, no
> highlights, no perspective. No holes, no text, no logos, no background.

## Before it goes into the game
- the picture of the hull;
- the wide frame: the scene is laid out in 672 units;
- the ball in the sky of level 1, whole there and smoking from the same
  hole: the sparks and gas leaks placed on the old picture (`satellite*`
  of level1.json) move with it;
- the key E in the input and in the help, as one verb for doors, buttons
  and mechanisms; whether the sign stands over everything that can be used
  is open;
- the light on old video cards: the dust fills the frame many times over
  at its thickest.
