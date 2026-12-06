# The campaign: zones, one save slot, continue from a zone

Status: decided 2026-12-06, part of the 3.0 release (left before the
tag, `ROADMAP.md`); nothing built.
The menu as built is `mechanics/menu.md`.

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
- **The minimum is stored:** the name and the furthest zone. Nothing
  else - not the difficulty (it stays the global setting it is today),
  not the score, not the health, not the weapon.
- **A new campaign** starts on level 1, zone 1, and nowhere else.
- **Continue** opens the list of zones reached, the cursor on the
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
- **The preview is a snapshot of the zone's screen**, a PNG taken once
  in the game. The backdrop alone will not do: on level 2 screens 6-9
  share `screen5.png`, and the med lab of level 1 stands on
  `_black.png`. A redrawn screen means a snapshot taken again by hand.
- **The main menu.** "Continue campaign" is the first item, and only
  when a save exists; under it, small, the name and the zone. Then "New
  campaign". "Resume" stays as it is for a game under way.
- **New campaign over a save** shows a warning plate on the name screen
  ("the campaign of <name>, reached <zone>, will be erased") instead of
  a separate "are you sure" screen.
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
| 6 | Transmission and carousel | screen 7 | `weaponShotgun` (screen 3) |
| 7 | Gravel arena | screen 9 | `weaponShotgun` |
| 8 | False ending | screen 10 | `weaponShotgun`; the Duplet waits on its pedestal |
| 9 | The Ram | screen 13 | the Duplet, `RamRestartHealth` |
| 10 | Henshin | past the bunker (`FPastBunker`) | as the death past the bunker restores it |
| 11 | Air fight | aboard the barge (`FPastLauncher`) | as the death past the launcher restores it |

The names are the menu's; the Russian ones are Космопорт, Кордон,
Медлаборатория, Диск, Туннели, Передача и карусель, Арена грейвелов,
Ложный финал, Таран, Хеншин, Бой в воздухе.

**The weapon is computed, not written per zone:** the last weapon pickup
the level holds before the entry screen. The hero is created anew with
every level (`THero.Create` in `LoadLevel`), so a level starts with the
start weapon, as in a straight run. Moving a pickup in the editor moves
the zone's weapon with it. By hand only what the tiles do not hold: the
Ram's health and the stages inside the Ram fight.

## Proposed (to settle when the work begins)
- **The zone in the level JSON:** a `zones` list - id, title and
  `titleEn`, the entry screen; zones 10 and 11 name the restart stage
  instead of a screen.
- **The entry is the debug jumps made honest.** `DebugJumpToRam`,
  `DebugJumpPastBunker`, `DebugJumpAboard` already put the hero at the
  Ram, past the bunker and aboard with the right flags; the entry to a
  screen in general is `DebugShowScreen` plus the checkpoint of that
  screen and the triggers of the screens behind it spent
  (`DebugSpendTriggers`). What a straight run accumulates has to be set
  at once: the sun of level 1 (`dawn1`..`dawn17` step it over 660 ticks)
  stands where the entry screen's event puts it, with no ramp.
- **The save:** a `campaign` section in the player's `settings.json`
  (`name`, `zone`) through the private `SaveKey` of `Game.Config`, as
  the difficulty and the volumes are saved. A new campaign overwrites
  both keys.
- **The name screen** needs text input in the menu (SDL text input);
  up to 12 characters, the glyphs the `fonty` atlas has.
- **The level select** (`msLevelSelect`, behind "New game" today) goes:
  the campaign replaces it. The debug keys keep their own jumps.
- **The snapshots** are taken with `SaveTargetAsPng` (DEBUGKEYS) at the
  zone's entry and packed into a set of their own.

## Open
- Where the zone list sits on the frame and how it scrolls at 512x384 -
  the canvas mocks it at 1024x768, twice the logic.
- How a zone of level 3 and on is cut - by the same rule (a new part of
  the story, an arena, a boss), recorded in the level's JSON when the
  level is built.
