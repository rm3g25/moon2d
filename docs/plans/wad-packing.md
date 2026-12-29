# One container for the resources

Status: an open question, no dates and no place in the order
(`ROADMAP.md`). Nothing built.

## The itch
The scatter of files - `levelN.json`, `monsters.json`, `config.json`, the
sets, the music - is easy to spill when a build is handed out.

## The Doom approach
One container with a directory (a lump: name, offset, size); the engine
opens `moon.wad` and pulls resources by name, knowing nothing of the file
system. One file per release, modding by swapping the wad, a clean
hand-out.

## The fork, half closed
"Too many files fly about" could mean the RESOURCES (pack the data, the
art and the sound into a wad) or the UNITS (glue the `.pas` files
larger) - two different refactors with opposite philosophies: the wad
hides data in a container, merging units is about the structure of the
code. Half of the fork is closed: the units were not merged but sorted
into folders by layer (after 3.0.8). The wad question is only about the
resources, and open.

## The weight (measured 2026-12-30)
`bin` is 148 MB: the sets 107, the music 33, the sounds 13. The whole game
of 11 levels would come to about 1.2 GB at this rate (an estimate). The
wish was an installer with the first two levels and the rest downloaded.

All the pictures of the sets, encoded again:

| as | MB |
|---|---|
| PNG, as they are | 106.8 |
| WebP lossless | 73.7 |
| WebP, quality 90 | 18.0 |

At quality 90 the whole game is about 300-400 MB (an estimate), and one
installer holds it: a file of a GitHub release may be up to 2 GiB. So no
downloader is built, and **the large art goes over to WebP** inside the
same `.mset`, before 3.1. `SDL2_image` reads WebP given `libwebp-7.dll`
beside it, and tells the format by the bytes. The first step is one set,
`level2-objects` (28.5 to 4.5 MB), judged by eye against the PNG. The small
sprites of 2008 stay PNG.

## When (proposed, not decided)
Not before the editing of levels (3.3): it writes the files the wad would hold,
and the two must agree on one format of the directory. A natural moment
is the release script, which already gathers the files into
`Moon2D_assets`.
