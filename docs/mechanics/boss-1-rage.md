# The rage of TEK-R1

Status: built (3.0.151), judged live and taken but for the first blast and
the smoke, both redone before the commit. The death that comes after it is `boss-1-death.md`; the disc itself,
its pilot and the damage ceiling are `boss-1.md`.

## What it is
The boss has two rows of lives. The hero shoots the first down to nothing,
and for a moment it looks won: the rim stops, the music is gone. Then the
rim whirls up till it is one red ring, and the shell flies apart in six
smoking plates; a dark eye hangs among them. Then the eye lights red, finds the hero, and takes the plates back
with lightning, one at a time; each that sits fills a sixth of the second
row. With the sixth it blazes up, throws the fan of 2008 and fights on,
its plates apart, white heat between them.

## The scene, seconds from the last shot
| from | what |
|---|---|
| 0 | the row is empty; the robot hangs, the rim runs down, the lamps go out, the music is cut |
| 0.5 | the rim whirls up, up to seven times its speed: a blur, red heat, sparks off its edge |
| 1.4 | the shell bursts; the plates fly, tumble and sink, smoking; the eye is dark |
| 2.1 | the eye lights and turns to the hero |
| 2.5 | the first plate is caught; the next each 0.17; each is home 0.34 after |
| 3.85 | the blaze: the blast, the fan, the rage track, the arena's rebuild |

## Decided
- **As many lives as before**: 400 on normal, 280 in the first row and 120
  in the second. The rage always began at 120; now that can be seen.
- The shot that ends the first row takes nothing off the second.
- **The hero keeps full control, and nothing is slowed or bent**: those
  belong to the death, which has to beat this.
- While it changes it does not fight, cannot be wounded and does not ram.
  Shots spark off the hub and fly through where the shell was.
- The plates apart and the heat stay till it dies.
- **Its smoke tells its wounds**, as it always did: `bossSmoke` below 200
  lives, out with the rage, back below 100, and with `bossBurn` in full
  below 45 (level1.json). The scene adds smoke of its own only while the
  shell is gathered.
- **The lives are the bar along the top** (`Game.BossBar`, drawn by the
  Ram's `Hud.HullBar`), not a row over the robot: in the thirds' colours,
  green, amber, red, in either row alike.
- **Whole and red it beats like a heart**, twice a second: a white
  wave runs along the seams from the hub to the rim and
  flares there. Only the seams beat; the plates and the glow round it are
  even: blinking whole, it was tiresome to look at. Flying, it
  leaves a short, faint red wake (a long one looked cheap), and molten
  drops fall off it. No lightning of its own; that of its wounds, from level1.json, comes later.

## How it is built
- `"rageScene": true` of the boss in monsters.json turns it on. Without it
  a boss rages as in 2008: on the hit, with the row filled anew.
- **`TMonster`** holds the state (`Transforms`) and is told on by the
  scene: `Whirl`, `ShedShell`, `WakeEye`, `Gather`, `FinishTransforming`. The event
  `meBossBreaks` asks for the scene; `meBossRage` comes at its end, so all
  that waits for the rage in level1.json (`enraged`) waits for it still.
- `HealthTier`, `TierShare` and `RowShare` read the row it fights on (`RowLives`); the
  henshin still comes at two thirds of all its lives. `livesBelow` in the
  level's events counts all of them too, both rows.
- **`Game/DiscRage/DiscRage.Scene`** - the clock and the ways of the
  plates; draws nothing. **`DiscRage.Painter`** - what is drawn, in two
  halves: smoke and glow under the robot, the rest over it. The hub and
  the eye are the robot's own (`TDisc.Bare`, `TDisc.EyeLit`).
- It lies under the bullets: the fan has to be seen through the fire.
- The fire is the death's, with inks of its own: `DiscDeath.Fire`, taken
  out of `DiscDeath.Blast`. The pictures are the death's too.
- `TMoonGame`: `BeginDiscRage`, `TickDiscRage`, `BreakDiscShell`,
  `BlazeDisc`, `ClearDiscRage`. It ticks right after the field and only on
  the robot's screen; a restart and a level load end it, and so does the
  death.
- The sounds: `tools/sounds/discrage.py`.
- Q: the first press empties the first row, the next kills.

## Traps
- Nothing long may stick out of the turning rim: the first build had short
  red bolts along it, and at speed they were the brush of a car wash.
- At 60 degrees a tick the six segments would seem to stand still: the
  whirl is seen by the blur drawn over the rim, not by the rim.
- The pads do not swing at the blaze as they do at the death: a pad
  thrown off its place holds up the arena's rebuild, which starts there.

## Journal

### 3.0.152 (2026-12-26)
- 3.0.151 took the smoke of the wounds away with the scene's own, by a
  misreading: only the trail that never stopped was too much. The smokes
  of level1.json are back as they were in 3.0.150.

### 3.0.151, after the live run (2026-12-26)
- The live run: the first blast looked thin after the speed of the fight,
  and the robot smoked all the time. The author's cure for the first: stop
  it, whirl it about its axis, and then a blast to match. So the break has
  come a second later, by the whirl, and got fire, rays and two rings near
  the blaze's own; the plates fly farther, winding after the rim.
- The red of the rage and the blue of the death do not quite agree. Seen,
  and let be.
- The blast heard at the last shot was taken off: nothing bursts there yet,
  and the bang belongs to the break. The bolts along the rim gave way to
  the beat, the wake and the drops.
- The lives went from over the robot to the top of the screen, as the
  Ram's are: his ask, on the same day.

### 3.0.151, the first build (2026-12-26)
- The first idea, a shell shed over a glowing disc, was not taken. The
  second was the author's: nothing left but the eye, and it grows the shell
  back by lightning, in smoke, for the heat of it. Taken on a film, with
  one word on it: the blast juicier. So the blaze has rays, two rings,
  forks, about a hundred puffs of fire and 220 sparks, and the break of the
  shell a smaller blast of its own.
- The units of the scene were run with Free Pascal, their picture looked at
  over a still of the arena. The wiring in `TMonster` and `TMoonGame` was
  not.
