# The bonus level: a level outside the campaign, in art of its own

Built in 3.0.144. Once the game has been played to its end the main
screen offers a bonus level: one more level, outside the campaign, with
its own tiles, its own hero and its own monsters, all in one sprite set.
It is an easter egg: nothing outside the set says where it comes from,
and nothing here does either.

## Decided
- **A level like any other, on the same engine.** No second engine and no
  reader of foreign formats: the level is `bonuslevel.json`, the art is
  `sprites/bonuslevel.mset`, made once by a converter that is not part of
  this repository.
- **Its screens are the source's screens, one to one.** A screen of the
  source is 10x8 cells; it stands in the middle of the 16x12 grid, black
  around it. Gluing the screens into a strip and cutting it by 16 gave
  another level and was turned down.
- **Black, not a backdrop.** The level names no backdrop and ships no set
  of them.
- **The hero is the source's**, his arm cut off the body: the arm turns
  after the cursor and the shots leave the muzzle - the shotgun of level 1
  in other clothes. The shoulder is part of the arm, not of the torso,
  and it is a plain sleeve: a rounded one read as a muscle.
- **The shotgun's sound, the source's pace:** one shot in 50 ticks.
- **The monsters are gravels in four skins:** the gravel's walk, its
  lives, its score, its death text.
- **No music.**
- **Opened by the end of the game**, kept through any new campaign.
- **Its end is a word and the menu:** no titles a second time.
- **Later:** when the screen's size becomes a property of the level
  (`plans/wide-frame.md`) the room can become the screen itself.

## As built

### The data
- **`room` in the level file:** `{"left": 3, "right": 13}`, cells from the
  screen's left (`TLevelRoom`, kept in units). The door of 2008 and the
  way in stand at the room's sides: the door 33 short of the right one,
  the way in 4 past the left one (`HandleScreenTransitions`). No room -
  the screen's own sides, as before.
- **What keeps everything in the room is the collision**, not the room:
  the cells left and right of it and above it are solid and carry no
  tile. Monsters turn at them, bullets burst on them, the hero stops at
  them - with no word of code. The cells under the room are open: a hole
  in the ground is a pit.
- **Solid is every cell that holds a tile**, as in the source: a tree and
  a star are walls.
- **`hero` in the level file** (`THeroLook`): `set` - the sprite set of
  his frames (sequences `walk`, `death`, `henshin`), of his arm and guns
  (`frames`: the arm of either form, then a gun per weapon type) and of
  his shot (`bullet`, `bullet2`..`bullet8`); `shoulder` - where the arm
  turns, units from the corner of the frame facing right; `sink` - how far
  under the feet line the frame's bottom stands (the game's own hero
  stands 3 under); `muzzleReach` - from the hand along the shot to where a
  bullet is born; `weapon` - the gun in his hands from the start, its keys
  as a pickup's in `monsters.json`. No `hero` - the game's own, untouched.
- **The gun is on the arm:** the arm's frame holds sleeve, hand and gun,
  the frames of the guns are empty. The crosshair stays the game's.
- **A set of several monsters:** an entity's `spriteList` of the form
  `set:name` opens `set.mset` and reads the sequences `name.alive` and
  `name.death` (`TMonsterField.AnimFor`, `LoadAnimSet`). The four skins
  are `bonuslevel:m1`..`m4` on the monster `gravel`.
- **`"backgrounds": []`** - the level stands on black (`HasBackdrops`,
  `DrawBackdrop`) and the set of backdrops is not asked for.
- **No `music`** - the menu's track is stopped at the start
  (`StartPlaying`): a level with no track used to play on under the one
  before it.
- **The hero's start** is a trigger of screen 1 (`heroX`, `heroY`).

### The way in and the way out
- **`settings.json`, section `campaign`:** `complete`, written once as the
  ending begins (`NoteCampaignWon`, `SaveCampaignComplete`). A new
  campaign writes the name and the zone and leaves it.
- **The main screen:** "Bonus level" after "New campaign" while the game
  is won and `bonuslevel.json` is there (`BonusLevelOpen`).
- **The level is no part of the list of levels:** it has no zones, takes
  no snapshot, moves no slot, and the last level of the campaign stays
  the last.
- **The last door** says "Bonus level complete" (`BidFarewell`) and after
  `FarewellTicks` the menu comes, with nothing to resume
  (`LeaveLevelForMenu`).

### The art, as the converter makes it
- A sprite of the source is 32x24 pixels; every frame is that sprite
  stretched over 64x64, so a cell of the source is a cell of the game and
  the pixels stand tall, as they did on a screen of 320x200.
- The hero's torso is moved to the frame's middle: he is mirrored about
  it. Three frames of death are spread over eight. The frames of the
  other form are the walk again: the level has no henshin.
- Black paint is stored as near-black: the engine keys pure black out.
- The sprites are named `t01`.., `h1`.., `m1a1`..; each sprite's
  description in the set keeps the name of its source file.

## Tests
`Tests.Levels.Room`: the room and the hero's look as the level reads
them. `Tests.Game.Config`: the game won, kept through a new campaign. The
door at the room's side, the arm at the shoulder and the level itself are
seen live.
