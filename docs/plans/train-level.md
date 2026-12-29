# Level 4: the train (after level 3)

Status: the course of the level is laid down (2026-12-28, 2026-12-30);
nothing built but the stand of the wagon crash,
`tools/train-crash/stand`. The lore is `lore/LORE.md`, section 9, item 4.

## What it is
A freight train that starts under the vault of the dome of level 3 and
runs toward the transmitter: high over the city on a viaduct, then down,
then along the ground, perhaps through a tunnel. The whole level is the
train. Wide, 672 x 384.

## Decided
- **On the roofs, from the tail to the head.** The train moves; the hero
  starts on the last wagon.
- **Waves.** A screen is some wagons and a wave of monsters; the wave is
  dead - the way to the next screen opens. The next screen has other
  wagons, another wave, another backdrop.
- **The train changes its course on a screen**: it goes down a slope, for
  one, and the play is a little different there.
- **The wagons are very different** from one another. There need be no ore
  in them.
- **The half-boss** is fought and falls on a wagon: the crash on the stand
  (`tools/train-crash/stand`). The crash is taken as it is; the fall of
  the robot there is not.
- **The boss at the head** flies, is rather strong and carries a charge
  inside. It cannot beat the hero and blows everything up, as a kamikaze
  does.
- **The run back.** The hero runs back over 6-8 wagons while the train
  dies behind him, wagon after wagon, as if it had been mined; the wagons
  heave and crumple. A train blown up at once dies faster than he can run,
  hence one by one.
- **No slow motion, and no music either**: only the clang of the wagons
  crumpling, each in its own way. The scene is a heavy one.
- **The cave-in.** At the end it comes down from above as well. This is
  how the road to the transmitter is lost - before the hero's eyes.
- The whole train thrown into the air is the second great effect of the
  level, after the wagon.

## Proposed, not decided
- **The lock of a screen**: the next wagon has drawn off and the gap is too
  wide to jump; the wave is dead - the wagons close up with a clang.
- **The slope**: the floor stays level for the collisions and the whole
  picture is tilted, as a camera; the aim is counted back. Barrels and
  cargo roll toward the head, a jump forward goes farther and a jump back
  shorter.
- **The half-boss tears off the tail.** Then the run back ends at the torn
  edge: there is no more train. There the last wagon is thrown up with the
  hero on it, and the cave-in comes down.
- **The mines are real.** The boss flies beside the train the whole level
  and sets charges; their lamps are on the wagons from the start and pass
  for running lights. Its death is the detonator. A lamp blinks faster and
  faster before its wagon goes: no other timer is needed.
- **The boss** is a machine of TEK, a flying blaster that tunnels were
  driven with: the charge is its tool, and the protocol says nobody
  reaches the transmitter. It is silent, against the screaming boss of
  level 3; small and fast, against the Cordon. The charge shows through
  the hull and burns brighter with every stage. The fight is won fairly
  first; the blast comes after, at the mouth of the tunnel.
- **The pace of the run**: the hero makes 66 units a second, a wagon of the
  stand is about 265 units, so about 4 s a wagon and 24-32 s in all; the
  blasts come a little slower than he runs.
- **Too late** - as in a pit: one health and back to the start of the run.
  After the boss he is healed in full, or the run is a trap for whoever
  comes with one.
- **The cargo is ice.** The damp of the dome settles as frost on its cold
  vault, the station gathers it and the train takes it down - which is why
  the line begins in the sky. Ice is the hero's own element.
- **The wagons, each with one trick**, from the tail: a flatcar of signs
  that light as he passes; ice, slippery and breakable; a passenger car
  with empty seats and a polite announcer; somebody's belongings, no
  fight; a greenhouse on wheels with something extra grown in it; a
  tanker, a round roof and careful shooting; guards of TEK waking one by
  one at their chargers; a car locked from outside and opened from inside;
  the locomotive, with no driver. The play is on the roofs, so what is
  inside shows through glass or a torn top. Each dies in its own way in
  the run back.

## What exists for it
- **The belt** (`Game.Belt`): the world stands still on the screen and the
  road slides under it, with a smooth ramp. The wagon stands, the ground
  outside runs.
- **The living backdrop** (`Levels.FarPlane`, `Render.FarPlane`): layers
  moved by offsets per motion kind, elements riding by, a sun in code.
- **The chase itself** (`mechanics/arena-3/`) as the reference for a
  screen in motion.
- **The wagon as a mesh** (`tools/train-crash/stand`): sides, frame,
  bogies and cargo of triangles that `SDL_RenderGeometry` can draw; it
  bends, turns in perspective and takes the light of the blast. `crash.js`
  is a pure function of time; the place of the blow can be moved.
- The wagons of level 1 live in `train.mset` as whole wagons (no cut
  pieces); they are planned to be redrawn, not reused as they are.

## Open
- The cargo, and whether the train keeps the name "ore train".
- Whether the crumpling of 6-8 mesh wagons holds the frame on an old
  machine - not measured.
