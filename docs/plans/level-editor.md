# Editing the levels (version 3.3)

Status: turned 2026-12-30 from a separate editor to an edit mode inside
the game. Not built. What was decided for the separate editor (2026-09 to
2026-11) stands below, set aside, not struck.

## The turn (2026-12-30)
A level is no longer a row of screens. The fight with the Ram is one
screen and ten minutes of play, all of it in code; the train and the dome
are to be the same. An editor able to show them would be the game over
again - and the game shows them already. So the work is divided:
- **the great scenes** (the Ram, the train, the opening of level 3) are
  made on a stand and in code; no editor touches them;
- **the ordinary screens** are drafted in the JSON from a sketch and then
  moved about by hand, in the game itself.

The edit mode is a unit of its own under `DEBUGKEYS`, by steps, each of
use without the next:
1. **Two keys.** Read the level again from the disk, with no restart. And
   copy what is under the cursor - the screen, the id, the coordinates -
   to be pasted into a chat.
2. **The mouse.** Drag objects, monsters, lights and pads; undo; save into
   the same `levelN.json`, changing only what was moved, so that the diff
   stays readable.
3. **The brush** for the matter map, and a palette of objects.

**And a fitting room before it** (2026-12-30; that a tool is needed is
decided, its shape is proposed). Setting a drawn building on the grid was
the heavy part of the repaint (`REPAINT.md`, "When the picture comes
back", "Seating"): it is work on a picture, not on a level, and the game
is no place for it. A page of its own, one building at a time:
- drop the picture in; drag and scale it as a whole over the grid, with a
  hero standing beside it for size; it is never resampled piece by piece;
- mark one line that must lie on the grid - the floor, the roof - and one
  length in cells; the scale and the place follow;
- the matter is proposed from the alpha, cell by cell, and corrected with a
  brush: solid, a deck, empty; cells where the picture and the matter part
  by more than the hero's foot are shown;
- a hero to walk and jump over it at once, by the numbers of the game;
- out come the sprite for the `.mset` and a piece of JSON - the object and
  its matter - which the level then places anywhere, as many times as
  wanted.

A building drawn to a plan of the grid (`art-generation.md`) comes here
nearly ready: the size is confirmed and the matter is taken from the plan.

So a building is fitted once and carries its matter with it; a screen is
put together from such pieces in the edit mode of the game.

Numbers - brightness, delays and the rest - stay in the JSON, read again
by the first key. Put off: the assistant's chat, the generation of
pictures, the layer of commands. The trap: two hands in one JSON - one
side commits before the other edits.

---

# Set aside: the separate editor with an assistant inside

## Why
Levels 3-10 have to be made of something, and they are built by hand,
not generated. The old route - a whole room from ChatGPT, Claude fitting the
generation onto the grid by hand, slicing, alpha - worked for levels 1-2
and wore thin; it is a route, not a workshop. The editor is the workshop,
and the assistant in it is the apprentice who knows every tool on the
bench.

## The editor (decided)
- **From scratch, not a port.** The 2008 editor wrote `.msv` and a
  six-file legacy format; the game left that for one `levelN.json`.
  Porting the old one would drag a buried format back. The new editor
  writes the JSON directly.
- **WYSIWYG on the game's own renderer.** A separate VCL project in the
  same groupproj, sharing `Levels.Defs`, `Render.Tiles`, `Render.Sprites`
  and the rest of `Core/`; the preview is SDL through
  `SDL_CreateWindowFrom`; F5 launches `Moon2D.exe --level X --screen Y`
  as a separate process. A level is drawn by the engine that plays it.
- **Three phases:** the grid and the tiles first, then the entities, then
  the pain points.
- **The grid comes from the data.** The screen size is a property of the
  level before the editor exists (`wide-frame.md`, step 2 of its order),
  so the editor knows 4:3 and wide from its first day. Proposed, not
  decided: the room size in frames too (1x1 everywhere for now) and a
  canvas that can be larger than the frame - `big-rooms.md` needs both,
  and reopening the format and the editor for them later costs more than
  a field and a scrollbar now.
- **The letter `3` of the collision grid** - bullets pass, the hero does
  not - waits for the editor (`mechanics/pads.md`, the decks).
- Effect properties (colour, intensity and the rest) are to be editable
  here; today they are hand-written JSON.
- The style of the tiles and backdrops of levels 3+ is settled before the
  first screen is drawn in it (`ROADMAP.md`, phase 3, open).

## The assistant (decided 2026-11-07)
Not a generator of levels from scratch. A chat with access to everything
the editor has, helping to build the level by hand: cut an
object into sprites, distribute and place objects, put in lights and
sparks, make the matter map (the transparency / collision grid) for a
piece of art. And the thing the manual route never had: textures and
houses generated by reference right from the editor, fitted onto the
grid there. It is a helper for making this game and then other games on
the same engine.

## The architecture (proposed 2026-11-07, not decided)

**One layer of commands, two clients.** Every action of the editor is a
command with an undo - `PlaceEntity`, `SliceToSprites`, `AddLight`,
`AddSparks`, `PaintMatterMap`, `ImportTexture`, `GenerateByReference` -
and the mouse and the assistant call the same commands. So the assistant
can do nothing the mouse cannot, and anything it does comes back with
Ctrl+Z. The commands are the assistant's tools; the loop "call a tool,
look at the result, call the next" exists in Delphi already (LegacyGrep,
DelphiLoop) and is reused, not reinvented. The assistant sees what the
screen shows: a snapshot of the canvas as a picture plus the level JSON;
without the picture it places lights by touch.

**Generation by reference.** Claude draws no pictures; an image
generator behind an API does, and the manual route becomes a chain of
commands: generate by reference, fit to the 64 px grid, slice into
sprites, build the matter map, place on the level. Beside every
generated asset its prompt, its reference and its parameters are kept -
otherwise the house cannot be redrawn "the same but with a balcony" in
half a year. A set of style references per level goes into every
request, or every new texture comes from a different game.

**An engine for other games.** The editor does not know the Moon2D
entities by name: a catalogue of entities (what it is, which fields it
has, how the editor draws it) is read from data. The engine itself is
NOT lifted out of Moon2D now: lift it when the second game really
starts and shows what the two have in common. Lifting it now means
guessing, and guessing is expensive in this project.

**The order:** 3a - the editor on the command layer with undo, no
assistant; 3b - the assistant chat over the commands; 3c - image
generation and the chain reference - grid - sprites - matter.

## Traps
- The assistant before the command layer: it writes the JSON directly,
  past the checks of `Levels.Defs` (`ELevelError`), and the loader refuses
  the levels it made. The command layer validates once, for both clients.
- An image API has a price per picture; the editor needs a running count
  of what was spent, or an evening of picking a texture for one house
  costs more than expected.
- A generator does not redraw the same picture twice - it draws something
  similar (seen on ChatGPT, 2026-11-01); no step of the chain may depend
  on two generations matching.
