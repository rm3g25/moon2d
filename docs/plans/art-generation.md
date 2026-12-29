# Drawing the surfaces and the buildings (before level 3)

Status: a proposal (2026-12-30); nothing is chosen or tried yet. Meant for
levels 3 and up, which are drawn anew. Levels 1-2 keep their art and the
route of `REPAINT.md`: a new generator has a hand of its own, and two
hands on one level show.

## Why leave the old route
Two troubles, and they are different:
- **A surface has a seam.** A wall, a road, a ground has to repeat, and a
  picture from ChatGPT does not; its ends are brought together by hand
  (`tools/chase/make_seamless.py`).
- **A building has the wrong size.** The generator is shown the blockout
  and looks at it as at a hint: a pit asked for at 4 cells came at three
  and a half and at seven (`REPAINT.md`, "The generator does not hold a
  width"). Then the matter is moved to the picture, by hand.

Seamless generation cures the first and does nothing for the second. The
second is cured by a drawing the generator has to keep to.

## The division
| what | how |
|---|---|
| surfaces: walls, road, ground, plating, the strips of light | a seamless generator |
| buildings, balconies, cranes, stairs | a drawing on the grid, held by ControlNet |
| the search for a style, single things, one-off props | ChatGPT, as before |

A building is never made seamless: what starts at its right edge must not
be the other half of a window.

## Surfaces: seamless
- ComfyUI has seamless tiling of its own since 0.49.0 (15 December 2026):
  the nodes Seamless Tiling and Seamless Tiling (VAE), for Flux, Qwen,
  Krea 2, Z-Image and others; Offset Image shows the seam in the middle.
- **The period is a whole number of cells.** At 6 px a unit a cell is 192
  px, so a tile of 4 x 4 cells is 768 x 768 and is used as it comes,
  nothing resampled.
- **Which way it repeats** is asked for each time: a road or a cornice only
  along x, a wall both ways.
- **A repeat must not be seen.** Nothing remarkable on the tile - no single
  stain, no hatch; those are laid over it as separate objects. Two or
  three tiles of one surface, taken in turn.
- **The light is even**, with no shadow and no highlight: the game lights
  it, and a gradient on a tile turns into stripes.

## Buildings: true proportions
**The drawing comes from the grid, never by eye.** The blockout is drawn
by script from the matter already (`REPAINT.md`, "The blockout"). The same
script gives the same building in the forms ControlNet reads:
- **lines** - every edge of a floor, a wall, a doorway, a balcony;
- **depth** - the front, the balcony before it, the inside behind it, as
  three greys. A flat side view stays flat.

Rules of the drawing:
- the picture is a whole number of cells: `cells x 192` px on a side, so
  the generation lands on the grid with no scaling. A house of 5 x 6 cells
  is 960 x 1152;
- no side past 10 cells: 1920 px, under the 2048 a texture may have. A
  larger building is cut at a cell line and the parts drawn as buildings;
- where a model is weak at that size, it is generated at two thirds or a
  half and scaled up as a whole, by one number for both sides;
- half a cell of empty margin inside the frame is not left: margins are
  whole cells too, or the feet leave the line;
- a hero of 32 units is drawn beside the building on the plan for the eye,
  and never on the drawing for the generator.

What has to come true:

| what | how near |
|---|---|
| the floor lines and the top of a balcony | 1 unit (6 px) |
| the height of a doorway | 2 units |
| the walls and the outer edges | 4 units: the hero stands by the cell under his middle |

It is measured, not looked at: the edges of the alpha along the lines of
the drawing. A picture outside of this is generated again, not repaired
and not warped.

Then the fitting room (`level-editor.md`) only confirms the size, takes
the matter from the drawing itself - it was drawn from it - and lets a
hero run over the building.

## The style
- One set of references a level goes into every request, surfaces and
  buildings alike, or every wall is from another game.
- Beside every accepted picture: the prompt, the drawing, the references,
  the model and the seed. Otherwise a house cannot be asked for "the same
  with a balcony" in half a year.
- Lamps and strips of light are painted dark and lit by the game, as on
  the repainted screens.

## The first trial
Two pictures decide it, before anything is built around them:
1. **a wall with neon strips**, 4 x 4 cells, laid 3 x 3: is the seam seen,
   is the repeat seen;
2. **a house of 5 x 6 cells with a balcony of exactly 4**: does it come at
   4 within the table above, in three generations out of four.

If the balcony holds, buildings leave ChatGPT.

## Where it runs - open
- **At home**: ComfyUI. FLUX 3 Klein is given as about 8 GB of video
  memory; heavier models want more. Which ControlNet the chosen model has
  is checked first: Qwen-Image has canny, depth and lineart, FLUX.1 canny
  and depth; for the newest ones it was not checked.
- **In a cloud**: Scenario and Leonardo both offer tiling textures; how
  firmly they hold a drawing was not checked.
- **The licence** of the model is read before the first picture goes into
  the game: Qwen-Image-2.1, for one, is for non-commercial use.
- Transparency: a model without it is asked for one flat colour behind the
  building, and the colour is taken out as in `video-sprites.md`.
