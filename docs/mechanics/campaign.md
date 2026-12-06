# The campaign: zones, one save slot, continue from a zone

Built in 3.0.143. The levels are cut into zones; the furthest zone reached
is kept in the player's settings; a new campaign starts on the first zone,
Saves opens the list of the zones reached. The menu around it is
`menu.md`.

## Why
The game is too hard to finish in one sitting, and level 2 alone holds
two arenas and the whole Ram. A player who stalls on the gravel arena
starts the game again from the spaceport. The campaign cuts the levels
into zones and remembers the furthest zone reached; the fights are not
made easier, the way back to them is made short.

## Decided
- **Zones.** Every level is cut into logical parts. A zone opens the
  moment the hero enters it, and the save is written at once - a crash
  loses nothing.
- **One slot.** One campaign; its name is "Player 1" by default and can
  be changed when a new campaign starts.
- **The minimum is stored:** the name and the number of the furthest zone.
  Nothing else - not the difficulty (it stays the global setting it is
  today), not the score, not the health, not the weapon.
- **A new campaign** starts on level 1, zone 1, and nowhere else.
- **Saves** opens the list of zones reached, the cursor on the
  furthest one; any earlier zone can be replayed. A replayed zone does
  not stop at its border - the game goes on as usual, and the saved
  zone never goes down.
- **No spoilers.** The list shows only the zones reached: no locked
  rows, no "???", no "3 of 7" counter. A count would tell the player
  that the gravel arena is not the end of level 2, and the false ending
  of arena 3 would be dead.
- **The look: a list** (variant A of the design canvas, chosen over
  cards and a route of dots). Zones grouped under their level's title,
  the wheel and the arrows scroll, a preview of the selected zone beside
  the list, Play under it. A list grows with no limit; a route of dots
  breaks at eight zones a row.
- **The preview is a snapshot of the zone's screen** the game takes
  itself as the hero comes into the zone - the player's data beside the
  save, not an asset of the repository. The backdrop alone will not do: on
  level 2 screens 6-9 share `screen5.png`, and the med lab of level 1
  stands on `_black.png`. A snapshot taken by hand would go stale with
  every redrawn screen; one taken on every visit keeps up.
- **"Progress saved"** in the ticker as a new furthest zone is written.
- **The main menu.** "Resume" ("Продолжить игру") is the first item, for
  a game under way. Then Saves ("Сохранения"), only when a save exists;
  under it, small, the name and the zone. Then "New campaign".
- **New campaign over a save** shows a warning plate on the name screen
  ("the campaign of <name>, reached <zone>, will be erased") instead of
  a separate "are you sure" screen.
- **The weapon is computed, not written per zone:** the last weapon
  pickup the level holds before the zone's screen. The gravel arena is
  played with the minigun (`weapon4`) lying on screen 7: the plan's table
  once said the shotgun there, and the rule won over the table.
- **Later, not now:** a map of the zones in the spirit of the Doom 1
  intermission map. The list stays the way in until then.

## The zones

| # | zone | entry | weapon at entry |
|---|---|---|---|
| 1 | Spaceport | level 1, screen 1 | the start weapon |
| 2 | Cordon | screen 9 | `weaponShotgun` (screen 3) |
| 3 | Med lab | screen 12 | `weaponGrenade` (screen 11) |
| 4 | The disc | screen 16 | `weapon3` (screen 14) |
| 5 | Tunnels | level 2, screen 1 | the start weapon |
| 6 | Carousel | screen 7 | `weaponShotgun` (screen 3) |
| 7 | Gravel arena | screen 9 | `weapon4` (screen 7) |
| 8 | Lunar longing | screen 10 | `weapon4`; the Duplet waits on its pedestal |
| 9 | The Ram | screen 13, stage `ram` | `weaponDuplet` (screen 10), `RamRestartHealth`, the charge 5 of the door of screen 11 |
| 10 | Lunar call | screen 13, stage `pastBunker` | as a death past the bunker restores it |
| 11 | Air fight | screen 13, stage `aboard` | as a death past the launcher restores it |

The Russian names are Космопорт, Кордон, Медлаборатория, Диск, Туннели,
Карусель, Арена грейвелов, Лунная тоска, Таран, Лунный призыв, Бой в
воздухе. The player sees these names, so the working names of the design
stay out of them: "the false ending" is Лунная тоска, the henshin past the
bunker Лунный призыв.

## As built

### The data
- **`zones` in the level file**, after `respawns`: `title`, `titleEn`,
  `screen`, and for the Ram's fight `stage` - `ram` (the fight from its
  start, health 10), `pastBunker`, `aboard`. No stage - the zone is walked
  into through the door of its screen.
- **`Levels.Zones`** reads them apart from the level (`ReadLevelZones`): the
  menu lists every level's zones before any level is built. It refuses a
  zone with no title, one off the level's screens, one of an unknown stage
  and one that comes no later than the zone before it (by screen, then by
  stage) - all at startup, in the message box.
- **The number of a zone** is its place in the list of every level's zones
  in the levels' order (`TCampaignZone`, collected by `CollectZones` of the
  dpr). A level with no zones is no error; levels with none at all are -
  the campaign has nowhere to start.

### The save
- **`settings.json`, section `campaign`:** `name`, `zone` (from 1; 0 or
  none - no campaign), through `SaveKey` of `Game.Config` as the other keys:
  `SaveCampaign` writes both (a new campaign), `SaveCampaignZone` the zone
  alone (a zone reached). The other keys and the slot keep each other.
- **Read leniently:** the name trimmed and cut to 12 letters, an empty one
  is "Player 1" (`CampaignNameOf`); a zone below 0 is 0. A slot past the
  zones the levels hold now keeps their last one (`TMoonGame.Create`).
- **Reached** (`NoteZoneReached`): on every arrival on a screen and at a
  level's start, and on the Ram's screen as the bunker dies and as the orb
  launcher is taken. The zone is the furthest that begins where the hero
  stands (`ZoneHere`): his screen, and on the Ram's the stage the fight has
  come to. The slot moves up only.

### The way into a zone (`TMoonGame.EnterZone`)
- **The first zone of a level** (screen 1, no stage) is the level's start,
  the story before it and all (`LoadLevel`).
- **Any other** is walked into (`WalkInto`): the level built
  (`BuildLevel` - `LoadLevel` without the story), the events of the
  screens before it counted as played, and what their arrival turns - the
  sun of level 1, a light - set at once to where it would stand
  (`TEventDirector.SettleBefore`); the track a straight run hears
  (`ZoneMusic`: the level's own, then each earlier screen's triggers and
  then its events, whatever they wait for - the false ending hears
  `lunar.ogg`, the track the trial's victory brings); the hero on the
  screen as through its door (`ArriveOnScreen`), put on its checkpoint;
  the zone's weapon in his hands (`ZoneWeapon`, the difficulty's
  placements only); the charge of the form the earlier events gave
  (`ZoneEnergy` - the door of level 2's screen 11 gives 5 on its way to
  the Ram); the zone's title big.
- **A stage of the Ram's fight** is set the way the debug keys set it and a
  death in it restores it: `ram` - health `RamRestartHealth`;
  `pastBunker` - `FPastBunker` and a restart; `aboard` - with
  `FPastLauncher` too.
- The screens before the zone are never seen again - the doors of 2008
  open one way - so their triggers, scenes and pads are left alone.
- The debug keys keep their own jumps; a debug jump reaches zones like any
  arrival.

### The menu (`Menu`)
- **Main screen:** "Resume" first, for a game under way. Then Saves
  (`saves`), while the slot holds a zone the levels have; under it, small,
  "name - zone" - the zone alone where the line would pass the frame's
  edge. Then New campaign. "Продолжить кампанию" does not fit the column
  of 2008 (19 big glyphs from x 283), and a bare "Продолжить" stood too
  close to "Продолжить игру", so the item says "Сохранения", the line
  under it says whose and where.
- **The campaign's two screens** take the whole frame and leave the logo
  out: the column at x 283 has no room for the list. The items keep the
  menu's grammar - captions in the font, faux bold on hover, the hover
  cursor - laid out by `ItemRect`, one geometry for drawing and clicking.
- **New campaign** (`msNewCampaign`): the title, "PILOT NAME", the field
  with "Player 1" dim till the first key replaces it, the caret, the hint,
  the start - the first level's title; over a saved campaign the amber
  plate (`campaignErasesFmt`, wrapped by words); Start and Back.
  Letters come from SDL text input (`HandleTextInput`), any the font has
  (`HasGlyph` of `Render.Font` - a CP1251 byte), 12 at most; Backspace
  erases, held it erases on; Enter starts. While it takes
  letters the menu's debug keys are off.
- **The zones** (`msZones`): the title and the name; the list on the left,
  a level's title dim over its zones, the selected zone on a faint bar;
  the snapshot on the right, 216x162, in a frame of the menu's ink - a
  faint field while the zone has none; "7. Gravel arena" under it; Play in a
  frame; Back in the corner. The wheel scrolls the list, the arrows move
  the selection, held they run on (a level's title comes into sight with
  its first zone),
  Enter plays, a click on a zone selects it.

### The snapshots
- **When:** every time the hero comes into a zone (`NoteZoneReached`), new
  or played again, the snapshot is due two seconds on (`ZoneSnapTicks`) -
  the shroud of his coming gone. A death starts the two seconds over,
  after the shroud of his revival; off the zone's screen before they are
  out, no snapshot. The frame it is taken in is checked again - the tick
  that made it due may have walked him out or killed him.
- **What:** the play layers of that frame, with no HUD and no crosshair,
  drawn into a texture of 1024x768 (twice the frame, whatever the window)
  - `SnapZone` at the head of `Render`.
- **Where:** `%APPDATA%\Moon2D\zones\zoneNN.png` (`UserZonesFolder`),
  beside `settings.json`: out of the repository with no `.gitignore`,
  kept when a release is unpacked over the old one, a file per zone. Every
  visit writes it anew; one that fails leaves the one before.
- **The menu** reads a zone's file once (`PreviewOf`) and forgets them all
  as the list opens - the game may have taken them again since. A zone
  left within its two seconds, or whose file failed, shows the faint field
  till the next visit.

## Open
- How a zone of level 3 and on is cut - by the same rule (a new part of
  the story, an arena, a boss), recorded in the level's JSON when the
  level is built.

## Journal

### The campaign built (3.0.143, 2026-12-06)

The plan of the same day (`plans/campaign.md`) built in one go; the file
moved here.

Its proposals, settled:
- `zones` in the level JSON - taken; the stage zones name the Ram's screen
  too, so the weapon rule needs no exception for them, and zone 9 got the
  stage `ram` - the health of 10 comes from the stage, not from a number
  in the file.
- The entry as the debug jumps made honest - taken in their spirit, not
  by calling them: the jumps reuse a loaded level (`DebugLoadWorkLevel`)
  and know level 2 alone; the campaign builds the level anew and reads
  everything from data. The jumps stay as they are.
- The save through `SaveKey` - taken.
- The name screen on SDL text input - taken; up to 12 letters of the font.
- `msLevelSelect` gone - taken, with "New game" and the level-select keys
  of the dictionaries.
- The snapshots by `SaveTargetAsPng` - taken, through a texture of their
  own instead of the window: the same size in any window, no bars, no HUD.
  First built as a debug key (C) writing into `dump\zones` for a set
  packed into the repository; after the first live run it went: the game
  takes the snapshot itself on every visit and keeps it in the player's
  folder - snapshots made by hand go stale as the levels are redrawn.

Decided in the session:
- The rule of the weapon over the plan's table: the gravel arena and the
  false ending with the minigun.
- The layout at 512x384 (the open question of the plan): the canvas at
  half its size, the list 228 wide, the snapshot 216 wide.
- After the first live run: the zones the player sees renamed from the
  working names of the design (Карусель, Лунная тоска, Лунный призыв);
  the main menu's item Saves in place of Continue, after Resume.
- The music of a zone entered past screens (`ZoneMusic`), the settling of
  their events (`SettleBefore`) and the charge they gave (`ZoneEnergy`,
  found by the review: the Ram's zone started 5 short) - the plan had the
  sun only.

Tests: `Tests.Game.Config` gained `TConfigCampaignTests` (8),
`Tests.Levels.Zones` is new (`TZoneReadTests` 7, `TZoneArrivalTests` 9);
the tables - `testing/game.md`, "The campaign".

For the live run: a new campaign over a save and without one; Saves
into each zone of level 2 - the music, the weapon, the sun on level 1's
cordon and disc, the stages of the Ram; the list scrolled with more zones
than fit; the name with Cyrillic, with 12 letters, empty; the snapshots in
the list after a visit, and a hitch, if any, two seconds into a zone.
