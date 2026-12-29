# Cinematics: video played over the game

Status: a design, not built (2026-12-17). Outside the order of steps
(`ROADMAP.md`, "Ideas without a place in the order"). The first subject
is the death of the level 1 boss TEK-R1; the train crash of level 4
(`train-level.md`) and the death of the Ram follow. The way to the
transparency is accepted "for now" and is to be judged by a measurement
on real footage - the stand of "Stages", stage 0.

Since 2026-12-25 TEK-R1 is no longer a subject of this plan: its death is
drawn by code (`mechanics/boss-1-death.md`).

## Why
The game takes an object it already has - a boss, a wagon - and adds a
cinematic event to it: the metal tears, the wagon is thrown up by its
rear, the hull bursts and the shards fly over the whole screen. Nobody
draws that by hand, and the engine's own blasts (`mechanics/blasts.md`)
do not reach it. An AI video generator does. On its own such a clip is
a throwaway reel; fastened to the object the player has just beaten, at
the place where it died, over the living game, it is a feast. It is
meant to be one of the game's visual signatures - rare, at most two on
a level.

## The idea in one line
A short clip from a video generator, turned by a pipeline into two
pictures per frame - how much of the scene to let through and how much
light to add - is decoded like any video (compressed on disk, a few
frames in memory) and drawn at the object's place in two draws, with
true transparency, while the game under it goes on.

## Decided
- **A subsystem of its own.** Not a feature of one boss: a player in the
  engine plus a pipeline in the tools, made to be reused and improved
  in later games on this engine. Like `.mset`: a format and its tool.
- **The whole event is the generator's.** The engine does not move,
  turn or throw the object itself. A generator turns the wagon in
  perspective, bends it in flight, lights it; a 2D rotation of a sprite
  does none of that. The engine adds only what rides over the clip
  (shake, flash, sound).
- **Video, not frame sets.** Motion is compressed between frames on the
  disk, and only the current frames live in memory. The length of a
  scene must not cost memory.
- **Any size and any aspect.** A clip is as large and as long as its
  event needs.
- **At the object's place.** The clip is drawn where the object is, not
  on the whole screen. The Ram may die on the left or on the right; an
  edge of the clip may run off the screen.
- **True transparency.** The backdrop under the clip is whatever it is
  at that moment and it keeps living; the object may be killed earlier
  or later. No way that stops the world or pins the place is taken.
- **Nothing limits the event.** A way that makes the event smaller,
  flatter or tied to one place is rejected even if it is cheaper.
- **Full HD is the ceiling** for the largest clip (the Ram), not the 4K
  the rest of the art aims at.
- **Two a level at most.** A feast served every five minutes is a
  canteen.
- **The backdrop of the generation is pure blue** - accepted for now
  (see "The matte"); the measurement decides.
- **Start with TEK-R1.** The level 1 disc is the first subject.
- **The heavy files stay out of the repository** (see "Storage").
- **Without a clip the game plays as before.** A missing file or a
  missing decoder leaves the death the object has today.

## The model: transmit and add
The usual picture with alpha says "this pixel is so much there". An
explosion is not like that: fire adds light and hides nothing, smoke
hides and adds nothing, a shard does both. So a frame of a cinematic
carries two colours per pixel:

- **T (transmit)** - how much of the scene behind passes, 0..1 per
  channel. White lets everything through, black hides it.
- **A (add)** - the light the event adds on top, already weighted by its
  own coverage (premultiplied).

```
// pseudo: every pixel, every frame
screen := screen * T + A
```

With an ordinary alpha this is `T = 1 - alpha`, `A = colour * alpha` -
the model holds the usual case and the two it cannot say (pure light,
pure shadow). T is a colour, so tinted smoke or glass costs nothing.

The game never learns where T and A came from. The pipeline may get
them by the blue backdrop, by a matte model or by whatever comes in half
a year; the player does not change. This is the contract of the
subsystem.

### The frame
One video frame holds both pictures: A in one half, T in the other.
- Stacked (A over T) for a wide clip, side by side for a tall one - the
  pipeline picks whichever keeps the longer side smaller.
- T is stored as it is used: white = the scene passes.
- T is grey almost everywhere, so it lives in the luma of the video at
  full resolution; A's colour is subsampled (4:2:0) like any video.

### The two draws
One texture, drawn twice at the same place with two blend modes SDL
already has. No shader of our own, no pixel touched on the CPU.

```
// pseudo
blend MOD: draw the T half   // screen := screen * T
blend ADD: draw the A half   // screen := screen + A
```

```pascal
// The scene is dimmed by the event, then lit by it
SDL_SetTextureBlendMode(FFrame, SdlBlendModeMod);
SDL_RenderCopyF(FRenderer, FFrame, @FTransmitHalf, @Place);
SDL_SetTextureBlendMode(FFrame, SdlBlendModeAdd);
SDL_RenderCopyF(FRenderer, FFrame, @FAddHalf, @Place);
```

The texture is a YUV one without alpha, so ADD adds it whole. Because
it is an ordinary draw, the clip sits in any layer of the frame, shakes
with `Render.Shake`, is clipped by the screen and can be scaled.

## The player (proposed architecture)
The names are proposals; the split is the point.

- **`Core/Video.Decoder.pas`** - opens a clip and hands out frames. No
  SDL, no game. Media Foundation (`IMFSourceReader`), H.264, frames in
  NV12 or IYUV. Runs a worker thread that keeps a ring of three decoded
  frames ahead of the one on screen.
- **`Core/Render.Video.pas`** - one streaming YUV texture and the two
  draws. Takes the frame due now from the decoder and uploads it on the
  main thread: the SDL renderer belongs to the main thread, the decoder
  does not.
- **`Game/Game.Cinematics.pas`** - which clip, when and where: opens it
  ahead, starts it on the event, places it by the object, frees it, and
  falls back to the old death when there is nothing to play.

### What the engine lacks today
- `Core/Sdl2.Core.pas` binds `SdlBlendModeNone`, `Blend` and `Add`;
  `SDL_BLENDMODE_MOD` (4) is to be added.
- No binding of `SDL_UpdateYUVTexture` (or `SDL_UpdateNVTexture`,
  SDL 2.0.16+), of the YUV pixel formats, of `SDL_SetYUVConversionMode`.
- No Media Foundation headers; MfPack is the open set for Delphi.

### The clock
A clip runs on its own clock in seconds and is drawn at the rate of the
screen, not of the logic: the frame shown is `time * fps` at every draw.
The game logic ticks at 33 Hz and the draw already runs between ticks,
so a 60 fps clip plays smoothly. The clip pauses with the game; a
restart seeks it to the start instead of reopening it.

### The life of a clip
1. **Open ahead** - on arriving at the screen (or when the boss wakes),
   not at the event: opening a stream takes 50-100 ms and would be seen.
   The clip waits paused on its first frame.
2. **Play** on the event.
3. **Free** after the last frame - and also on the hero's death, on a
   restart and on leaving the screen. A clip left open is tens of
   megabytes of video memory lost per attempt.

### Placing
A clip comes with a small sidecar of metadata:

```json
{
  "clip": "boss1-death.mp4",
  "layout": "stacked",
  "fps": 60,
  "pixelsPerUnit": 6,
  "anchor": { "x": 480, "y": 520 },
  "layer": "overMonsters",
  "sounds": [ { "at": 0.0, "name": "boss-burst" } ]
}
```

- `anchor` - the point of the picture that is the object's centre; the
  game puts it on the object. Left, right, half off the screen - all
  the same to the player.
- `pixelsPerUnit` - the scale against the 512x384 logic.
- `layer` - where in the frame the two draws go. The HUD is always
  over; whether the hero is over or under is chosen per clip.
- `sounds` - a clip is silent; the game plays its own sounds by these
  marks.

### The seam
The first frame of a clip must be the object as the game shows it, or
the switch is seen.
- The start frame given to the generator is rendered from the game's
  own art.
- The switch from the live object to the clip is hidden in a white
  flash of two or three ticks (`Render.Flare`).
- The end: an explosion ends on nothing. An event that leaves a wreck
  (the wagon) ends on a frame equal to a sprite the engine then shows,
  with its own collision.

### Memory and limits
- Memory does not grow with the length. A stacked Full HD frame
  (1920x2160, NV12) is about 6 MB; the decoder's reference frames plus
  the ring come to roughly 60-110 MB of video memory for the largest
  clip, the same for 3 seconds and for 30. The TEK-R1 clip (about
  960x960, stacked 960x1920) is under 3 MB a frame.
- On the disk a Full HD clip of 8 seconds at high quality is expected
  at 15-25 MB. The T half is nearly free - it is grey and smooth.
- Hardware H.264 decoders commonly stop at 4096 on a side: Full HD
  stacked fits, 4K stacked does not.
- 1920x2160 at 60 fps is the pixel rate of 4K at 30. An old video card
  will decode it in software or refuse; 30 fps halves the load. The old
  machines the game cares about (`mechanics/engine.md`) are covered by
  the fallback, not by the clip.
- The sides of a frame are even (better multiples of 16); the pipeline
  pads with empty pixels.

## The matte: from a clip to T and A
A generator gives an opaque, lossy video. One pixel of it is three
numbers; the event behind it is four (a colour and how much it covers).
One clip alone cannot give the fourth - it can be guessed, not solved.
The accepted way gets the fourth number twice, by two independent
means, and lets them check each other.

### Witness one: the pure blue backdrop
The object is generated in a void of pure blue. The backdrop then has
no red and no green at all, so the red and green of every pixel are the
event's own, exactly, with nothing to guess. Everything unknown sits in
the blue channel alone - and an explosion has almost no blue: fire is
orange, smoke is black, metal is grey. These are the two cases in which
blue screen matting is solved exactly (Smith and Blinn, "Blue Screen
Matting", 1996: "no blue" and "grey").

```
// pseudo, per pixel; C - the clip, k - the blue of the backdrop
A.r := C.r;  A.g := C.g;              // exact: the backdrop has none
guess := C.g * Sqr(C.g / C.r);        // fire: ~0;  grey metal: = green
A.b := Min(guess, C.b);               // never more blue than is seen
T := Clamp((C.b - A.b) / k, 0, 1);    // what is left is the backdrop
```

What it gives, case by case:

| the pixel | the clip shows | T | A | |
|---|---|---|---|---|
| empty | (0, 0, k) | 1 | 0 | exact |
| black smoke, dense | (0, 0, 0) | 0 | 0 | exact |
| black smoke, half | (0, 0, k/2) | 0.5 | 0 | exact |
| grey shard | (.5, .5, .5) | 0 | (.5, .5, .5) | exact |
| shard lit orange | (.8, .5, .2) | 0 | (.8, .5, .2) | exact |
| orange flame | (1, .4, k) | ~0.94 | (1, .4, ~.06) | a few percent |
| white core | (1, 1, 1) | 0 | (1, 1, 1) | opaque white |
| glow around the fire | (r, g, k) | 1 | (r, g, 0) | exact, free bloom |

- The power in `guess` is a knob (2 above): higher trusts "fire has no
  blue" more, lower trusts "grey" more.
- `k` is not one number: the generator will not hold the blue flat. It
  is estimated per frame from the clean parts of the backdrop, and the
  backdrop's stray red and green are subtracted the same way.
- What it loses: anything blue in the object itself (cold glints, blue
  lamps) becomes a hole. Such parts are removed from the start frame or
  made to go out before the burst.

### Witness two: a matte model
Film work does not generate transparency; it takes a finished clip as
raw footage and pulls the matte out of it afterwards. A model of that
kind exists in the open: LTX-2.5 Alpha Gen (beta) takes an RGB video
and returns a frame-aligned grey matte, with no green screen, mask or
prompt, and is built for soft and half-transparent things - hair,
smoke, fire, glass. With the alpha known and the backdrop known, the
colour is solved for all three channels:

```
// pseudo; alpha - from the matte model, B - the known backdrop
A := Max(C - (1 - alpha) * B, 0);     // exact, premultiplied
T := 1 - alpha;
```

Its limits as published (2026-12): a source up to 1920x1088 (a 1080
clip is padded to 1088, not stretched); 121 frames a piece behave, over
145 the picture leaks into the matte, so a longer clip is cut and the
mattes joined; the model picks the main subject by itself and cannot be
told otherwise; local runs want a 32 GB+ video card, so for this
project it is the API (open since 2026-11-10).

### The two together
The blue is exact on smoke and on everything dark; the model covers
what the blue cannot (blue parts, neutral bright things). Where they
agree the result is taken; where they differ by more than a threshold
the frame is looked at. Proposed rule for the merge: T from the blue
where the pixel is warm or dark, from the model elsewhere.

### Pure light needs no matte
An element that is only light - a fire ball, sparks, a flash, generated
alone - is made on black and used as it is: `A = C`, `T = 1`. No key
and no edge at all. This is the one place where black is right.

## The pipeline
A tool of its own under `tools/`, as much a part of the subsystem as
the player. It takes any mp4 on a blue backdrop; the generator is a
supplier, not a dependency.

1. **Start frame.** The object from the game's own art, large, on pure
   blue, lit as the event wants it (an object that will burn is already
   warm). The generator must see only the object in a void - not a
   screen of the game.
2. **Generation.** Image-to-video from the start frame, camera locked,
   and an end frame where the event leaves a wreck.
3. **The matte** - both witnesses, then the merge.
4. **Cleaning.** A median of T over three frames against flicker on the
   edge. Levels pushed to the ends: T close to 1 becomes 1, A close to 0
   becomes 0, so that an empty pixel is exactly empty. A soft fade to
   empty at the borders of the frame.
5. **Retiming.** Generators give 24-30 fps; the clip is interpolated to
   60 (frame interpolation, RIFE or the like).
6. **Packing** the two halves into one frame, padded to even sides.
7. **Encoding** to H.264 at high quality, with a little noise against
   banding in smooth smoke - generators give 8-bit footage.
8. **Metadata** - the sidecar of "Placing".
9. **Release** - the file goes to the release, its hash to the manifest
   ("Storage").

### The generator (as of 2026-12-17, check again before use)
There is no single best one: the boards disagree and reshuffle weekly.
The boards measure beauty, not "holds a flat blue backdrop under an
explosion with a locked camera" - nobody knows that before trying. What
matters here is the passport:
- Kling 4.0: native 4K, clips up to 30 seconds, start and end frames.
- Seedance 2.5: first on the Artificial Analysis image-to-video board,
  the most expensive on it, 30-second clips.
- Gemini Omni Flash leads other boards but gives 720p and 10 seconds -
  too small for a Full HD clip.

The stand runs Kling 4.0 and Seedance 2.5 on one start frame and one
prompt.

## Storage
- The repository already carries 102 MB of sprite sets, the largest
  28 MB in one file; GitHub blocks a file over 100 MiB. Clips are
  regenerated many times, and git keeps every version forever.
- **GitHub Releases** hold the clips and any heavy sets: no limit on
  the total size of a release or on its traffic, 2 GiB per file.
- **In the repository** - a manifest: the clip's name, version, hash
  and release. A few lines of text a clip.
- **`tools/fetch-assets`** downloads after a clone, checks the hashes,
  puts the files into `bin/`. The installer does the same.
- **The raw material** - the generator's own mp4, prompts, start
  frames - is not game data and does not go to GitHub at all.
- A clone without the heavy files still plays: the fallback.

## The subjects

### TEK-R1, the level 1 boss (first)
Why it is the right first subject:
- Small: the disc's side is 36 units, about the hero's size. The burst
  with its shards fits a frame of about 960x960.
- Nothing follows its death: `endsLevelOnDeath`. No question of where
  the hero stands or what is left of the arena.
- It flies (`bossFly`) and dies anywhere - an honest test of placing by
  the object and of transparency over a living backdrop.
- The fallback is there already: its `death` sequence is the empty
  frame plus the `boss` explosion.
- It is the first boss - everyone who finishes level 1 sees the
  feature.
- The start frame needs no drawing: the disc is built of layers (`rim`,
  `core`, `iris`, `gloss` in `boss1-disc.mset`) and is composed on blue
  at any resolution.

What to watch:
- **The seam.** The rim turns 9 degrees a tick, the eye follows the
  hero, the wear shows through: the dying disc looks different every
  time, the clip starts from one frame. The flash hides it. The clip
  cannot be turned to the rim's angle - the shards would fall sideways.
- **The end of the level** is held for the length of the clip, or the
  victory screen cuts the burst.
- **Blue in the disc.** A cold glint in the gloss or the eye becomes a
  hole under the blue witness; the second witness is there for that.

### The train crash, level 4
(Left for code, 2026-12-25: the wagon is a mesh drawn live, as the disc's
death is - `tools/train-crash/stand`, `train-level.md`.)

A big monster, perhaps a half-boss, is shot down and falls on the front
of the wagon at the end of the screen; the wagon breaks off the train
and is thrown up by its rear. The clip ends on the wreck, which stays
as a sprite with a new collision. Where the hero ends up against the
wreck is worked out as it was in the ground fight with the Ram. The
backdrop of the train runs all the time - this subject is the reason
the world may not be stopped.

### The Ram's death
The hull bursts in the air, larger than the Ram itself, the shards over
the whole screen. Full HD. Longer than one piece of the matte model, so
cut and joined.

## Rejected
Each of these was on the table; the reason it left is kept so that it
is not walked again.

### Frames in a sprite set (PNG in `.mset`)
The first thought: the event as a dense set of frames, like any
animation. A wagon of 1200x600 is 2.9 MB unpacked per frame; two
seconds at 33 frames are 66 frames - about 190 MB of video memory for
one event and about 50 MB of PNG on the disk. The Ram's death, 8
seconds and larger, comes to 600-700 MB. Too much on the disk for the
repository, and the cost grows with every second of the event.

### A lossy format inside `.mset` as the cure
WebP (lossy colour, lossless alpha) in place of PNG cuts the disk ten
to twenty times. It does not touch the video memory: on the card every
frame is RGBA again. It cures the smaller of the two problems. (It
stays a good idea for ordinary sprite sets - see "By-products".)

### The video bends, the engine moves
Only the half second of the crumpling from the generator - eight
frames - and then the engine throws the last frame as a rigid sprite:
an arc, a rotation, sparks. Thirty times cheaper. Rejected: the event
must look the way the generator draws it for the viewer - the wagon
turning in perspective, bending in flight, catching light. A 2D
rotation gives a cardboard cut-out; the saving is paid with the very
thing the feature exists for.

### Load all frames before the effect, free them after
Accepted for a moment: 200 MB of video memory for the length of one
effect is nothing to a card made after 2015. It falls on the Ram
(600-700 MB) and on the process, not the card: the build is Win32
without the large-address flag, so everything shares 2 GB. It also
needs a second of unpacking before the effect. Video removes all three.

### A ring of unpacked frames from a set
Streaming the frames of a set through a small ring instead of holding
them all. It fixes the memory but leaves the disk: separate pictures do
not know that one frame flows into the next. A video codec does both.

### A video player over the game as it is
Ordinary H.264 has no transparency. A player over the game is an opaque
rectangle that covers what is under it.

### A green backdrop and a chroma key
The usual way, and what the video-sprite plan uses for bodies. For an
explosion it fails: fire lights the backdrop and tints it, yellow flame
is half green by itself, smoke mixes with green into marsh. The key has
nothing to hold on to. Lossy video adds a blurred edge (colour is kept
at half resolution).

### A black backdrop alone
Perfect for light: fire, sparks and flash on black are already
"premultiplied" and need no key. But a dark shard or black smoke on
black is black on black - the information is not in the frame, and no
model can bring back what was never recorded. Kept only for pure-light
elements.

### Elements: the solids on green, the light on black
The cinema way - shoot the event in layers. Two clips from one start
frame: the breaking hull lit "as if by fire" on green, the fire ball on
black, joined in the game. Rejected: two generations do not match in
meaning. The generator never repeats itself; the shards of one clip do
not fly where the fire of the other is.

### The same event on two backdrops
Exact in theory (triangulation: one foreground over black and over
white gives the alpha with no guess). It needs the identical foreground
twice - the same objection, only stricter.

### Generating over the game's own backdrop
The start and end frames taken from the engine, the generator draws
the middle, the clip is shown as an opaque film with a soft edge while
the world stands still. No matte at all, and the fire even lights the
city. Rejected twice over: the generator sees an old-school platformer
and draws flat, not cinema; and it cuts the idea down - the backdrop
may be anywhere, the Ram may be killed earlier or later, the train's
backdrop never stops.

### Difference against a known backdrop
Generate over a frame of the game and subtract the frame. The generator
drifts a little all over the picture; the difference is everywhere.

### A grey backdrop, split by brightness
One clip on mid grey: brighter than grey adds light, darker eats it,
and the solid shards are tracked (segment-anything style) and made
opaque. One source, nothing to disagree. Not liked, and it loses more
than blue: everything of middle brightness turns into a ghost in all
three channels at once, and it needs the tracking, which drops small
shards. Blue reads two channels exactly and guesses one.

### Generators that give the alpha themselves
Models of the Wan-Alpha kind learn the colour and the alpha together -
exactly what is missing. Set aside, not buried: they work from text, so
the event cannot start from our own object's frame; the resolution is
likely under Full HD (not checked); the picture is behind the leaders.
An image-to-video version existed only as a paper in 2026-08. To be
looked at again.

### Painting an alpha onto a finished clip with such a model
Run the finished clip through an alpha generator in video-to-video
mode, so that it adds the alpha to someone else's picture. An
experiment with no proof; the reserve if the blue does not hold.

### A separate repository or Git LFS for the heavy files
Another repository is the same git: the same 100 MiB ceiling, the same
eternal history of every regenerated clip. LFS has a small free quota
and every clone spends the owner's.

### FFmpeg as the decoder
Tens of megabytes of DLLs for one function. Media Foundation is in
Windows already and decodes on the video card. OpenH264 (one small DLL,
software) is the reserve; what profiles its decoder takes is to be
checked before relying on it.

### 4K clips
Would need HEVC and a decoder side over 4096. Full HD is accepted.

### Driving the clip by the logic's ticks
A 24 fps clip on a 33 Hz tick holds a frame for one tick, then for two
- a visible judder on a smooth flight. The clip has its own clock.

## By-products for other plans
Found on the way; they belong to other files and are recorded here
until those are opened.
- **Sprites of the living** (`video-sprites.md`) are tied to the ticks:
  they want 33 frames a second (or 66), by interpolation when the
  frames are cut. Crossing legs are what interpolation smears - every
  walk cycle is looked at.
- **WebP inside `.mset`.** The set stores raw image bytes and SDL_image
  tells the format by the content, so the format itself does not
  change; `SpritePackCli` takes only PNG today, and the build of
  SDL2_image in `bin/` may need the optional WebP DLLs. A lossy set
  must switch the colour key off (`TSpriteCache.DisableColorKey`) or
  near-black pixels become holes.
- **The large-address flag.** The game is Win32 and carries no
  `{$SetPEFlags IMAGE_FILE_LARGE_ADDRESS_AWARE}`; one line gives 4 GB
  on 64-bit Windows.

## Open
- Whether a generator holds a flat blue under an explosion, or starts
  to paint "a wall lit by fire". Which generator holds it better.
- What the matte model takes for the subject when the event fills the
  frame.
- **The dark rectangle and the grey film.** In the MOD draw an empty
  pixel must be exactly white, in the ADD draw exactly black, or the
  clip's rectangle shows. Codec noise and the video range (16-235)
  work against it. Proposed: store "empty" outside the legal range
  (over 235 in T, under 16 in A) so that the conversion clamps it to
  the exact end. To be seen on a dark sky first of all.
- Whether MOD and ADD behave on a YUV texture under the Direct3D 11
  renderer as on an RGB one.
- The layer of a clip against the hero.
- Windows N comes without Media Foundation: a message at start, not a
  crash - or silence and the fallback.
- Where the metadata lives: a sidecar by the clip, or a section of the
  object's own data (`monsters.json`, the level).
- The hero's place after the train crash.

## Stages
0. **The stand, no game code.** The disc on blue; two clips (Kling 4.0,
   Seedance 2.5); T and A by the blue and by the matte model; composed
   offline over a screenshot of level 1. The same start frame on grey
   and on black as well, to see what each backdrop loses. Judged by
   eye: edge, film, holes. Everything after this depends on it.
1. **The pipeline tool** - what the stand did by hand, as one command.
2. **The player** - the SDL bindings, the decoder, the two draws, on a
   stand of its own.
3. **TEK-R1** - the clip wired to the boss's death, the flash, the held
   end of the level, the fallback.
4. **Storage** - the manifest and `fetch-assets`.
5. The train crash and the Ram's death, with their levels.

## Sources (read 2026-12-16/17)
- A. R. Smith, J. F. Blinn, "Blue Screen Matting", SIGGRAPH 1996.
- LTX-2.5 VFX tools, Alpha Gen: https://ltx.io/blog/ai-vfx-tools
- Wan-Alpha: https://github.com/WeChatCV/Wan-Alpha ,
  https://arxiv.org/abs/2509.24979
- Kling 4.0: https://en.wikipedia.org/wiki/Kling_AI
- Image-to-video boards:
  https://artificialanalysis.ai/video/leaderboard/image-to-video ,
  https://arena.ai/leaderboard/image-to-video
- GitHub, large files and releases:
  https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github
