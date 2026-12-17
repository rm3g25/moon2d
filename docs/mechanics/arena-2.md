# Level 2 screen 9: the gravel arena (first of the two level 2 bosses)

Status: done (2026-10-16, 3.0.59). Every stage below is built, run live and committed; what is left is under "Open" and "Risks", to be watched in the play of the level, not a stage of its own. The plan is kept as the record of how the arena came to be.

Stage plan. History: stage 1 done (3.0.53: trial in acts, arrival glow); stage 2 built (3.0.54: acts engine, acts 1-3); stage 0 done (the room, data and art only, 3.0.54; the first run found the waving ladder unclimbable, acts 2-3 relaid with a holding pair pyramid - "пойдёт", pushed); stage 2a done and committed (3.0.55: gravels face either way, pit returns one at a time). Stage 3 built (3.0.56: the TEK cannons, the shared TEK shield, the floor islands, the bottom steps yielding; waits for its live run). Stage 4 (act 4, the carousel) is designed (2026-10-13); 4.1 (the platforms' engine) is built (2026-10-13), 4.2 (the parked carousel) is built (2026-10-14) and 4.3 (the act 4 data, 3.0.57) is built (2026-10-14), run live and committed with its fixes. Stage 5 (act 5, chaos) is designed (2026-10-15); 5.1 (the carousel breaks, the act 5 room, 3.0.58) is built, run live and pushed (2026-10-15); 5.2 (stray pads, a thicker floor) is built (2026-10-15); 5.3 (sky barrels) is built (2026-10-15); stage 5 is run live and done. Stage 6 (the finale) is designed (2026-10-15); variant A taken (2026-10-16); 6.1 (the wave, 3.0.59) is built (2026-10-16), with the tanks at half the wave and the strays flying away after the victory added; 6.2 (the press, still 3.0.59) is built and run live (2026-10-16) - the arena is done. The second level 2 boss - the mast-turret machine - comes on the screens after this one; this arena must not repeat it and must not repeat the level 1 pad arena.

## The idea in one line
Five arenas in one room: each act brings its own gravels (15 on normal, more on hard and wild); when the last of them is dead, the room rebuilds itself, and every rebuild takes away what the hero stood on. Selena does not throw gravels at the hero - she rearranges the room; the gravels are the weather.

## Rules of the room
- No support lives longer than one act - and that means the REBUILD takes it away, not that a shelf cycles every few seconds. Within an act the hero's steps stand still; what keeps him moving is the aimed rain, not a shaking ladder. (Learned the hard way: a waving ladder is five jumps in a 2.5 s window - nobody climbs it, and act 3 then corners the hero on the doorstep.)
- Gravels (gravelFemale) do not shoot and cannot climb - every permanent height would be a bunker. Hence no static platforms at all; the white blocks of 2008 are gone.
- No roofs: no shelf hangs over another shelf of the ladder. A step under a step is a bunker - random drops and the aimed rain land on the roof and walk off it sideways.
- Steps are two cells wide: a gravel is a cell wide and the aimed one lands on the hero's column, so a one-cell step leaves no sidestep.
- Walls left and right stay; the floor is shelves, as on screen 8 - the room has no painted floor, the back wall below the shelves is the shaft.
- The room art is the ChatGPT generation with the violet ceiling grating; the docks for the sleeping shelves are the shelf-dock of pads.mset behind every shelf, as on screen 8 - the whole room is a wall, so every dock is a wall nest.
- Barrels and gravels: a barrel's blast strikes every living monster of the screen inside its radius (StrikeMonsters in Moon2D.dpr), gravels included, and the kills are rewarded. A barrel the hero can shoot over a pack is a gravel grinder, so no barrels ride the carousel (decided 2026-10-13). The sky barrels of act 5 strike the gravels too (decided 2026-10-15, after the plan had them hero-only): no flag, an ordinary barrel's blast.

## Gravels
- Arrive in violet light - Selena's colour: a column of light from the top edge and a glow gathering into the point (Game.Arrivals, a light effect of its own, not the hero's shroud).
- A gravel that walks out of the RIGHT gap teleports to a random top point, again with the violet glow. The left gap is a wall for them (the hero's entry).
- A gravel that falls into a hole (acts 3-4) teleports back over the hero's column: what he dropped falls back on him (3.0.54). One at a time, every 10 ticks, up to two columns either way (3.0.55) - the whole pit at once was a crowd on the hero's head.
- Every gravel of the trial walks off to a side the dice pick - at birth from the sky, the aimed one too, and at every return (3.0.55). 2008 sends every monster left, and a landing takes its step from that facing, so the room filled from the left.
- No teleport while walking on the floor.
- A teleported gravel is the same gravel - it still has to be killed.
- No cap on the living: a wave comes every time while the batch lasts, whoever is still alive. The batch is the only limit; a cap made standing still pay off.
- The first gravel of every act is a herald: a column twice as broad and long, standing twice as long (3.0.54).
- Aimed rain from act 2: every third gravel of a batch - the mark goes up over the hero's column, the gravel follows it 10 ticks later at that column (3.0.54).

## Act advance - all of the act's gravels killed
- Each act has its own batch of gravels: it spawns exactly that many and no more.
- The next act does NOT come until every gravel of the current act is dead - the room is clear of them. Then the rebuild.
- The batch size depends on the difficulty: normal 15, hard and wild more. Proposed: normal 15 / hard 25 / wild 40 - five acts give 75 / 125 / 200, the very totals of 2008 ("gravelBoss"), so the size of the trial does not change. Tuned by live runs.
- JSON: the batch is a TDifficultyValue ({"normal": 15, "hard": 25, "wild": 40}), the same shape as gravelBoss today.
- It is the 2008 gate (quota spent and nobody alive), only per act instead of once for the whole trial. An aimed gravel still on its way holds the gate too, and so does a gravel waiting in the pit for its turn to come back.
- Since 3.0.56 the gate is watched every tick once the batch is spent, not at the wave pace: the room rebuilds the moment the last gravel dies.
- Nothing carries over: the next act starts with an empty room. The rebuild is the only breath the hero gets - a short beat (the violet flash, the latches), then the new batch starts falling.
- The finale opens when the last gravel of act 5 is dead.
- Death restarts the trial from act 1 - decided to keep it so for now (no per-act checkpoints).

## Medkits
- The three trial medkits of 2008 are removed. Their triggers (changeMusic, heroX, gravelBoss) live in "screenTriggers" of level2.json - triggers of a screen that no body carries.
- One medkit at the middle of every act, the finale too (since 6.1, see "Added to 6.1"); and one medkit per 15 killed gravels on every grade (one per act on normal; more per act on hard and wild because their acts are longer), delivered by the same violet teleport; from act 2 on it lands on the top of something the hero has to climb to - the event action medkitsOnto names the bank (act 2: the peak of the pyramid, bank s09-crown).
- On normal the 15th kill is the end of the act, so the medkit comes at the act change. A medkit at the start of every act was offered and turned down - too generous; the medkits stay one per 15 kills.
- Bait pads (two falling pads at the top riding medkits) - dropped 2026-10-13: nothing new, and a medkit on a pad is taken and left in one jump.
- Pickups are excluded from the gate (AnyAliveOnScreen counts them now - an untaken medkit would hold an act forever).
- Act 4 (decided 2026-10-13): two medkits, both riding carousel pads (a seat, as the barrels and betoners of screen 8), not teleported onto a bank - the crown sleeps in act 4, and a medkit on a pad that has to be caught on the fly is a reason to climb. The hero is worn by then and act 5 is chaos. The two sit on pads half a lap apart. The per-15-kills teleport goes on in act 4 too, onto the act 4 floor (decided at 4.3, see "Built at 4.3").

## Points for the acts (3.0.146)
Each act cleared pays points by the grade - 25 on normal, 15 on hard,
10 on wild (`FeatScore`, shared with the Ram's heads) - six acts, the
betoner wave too, so a trial pays up to 150 on normal: three turns of
the roulette (50) besides the kills. `TMoonGame.TickGravelAttack` pays
on the trial's `ActEnded` cue (`PayActCleared`) and says so in the
headline: "ВОЛНА ПРОЙДЕНА +25" / "WAVE CLEARED +25" (`waveClearedFmt`).
The last act's caption goes as the small note under "Вы закрыли прорыв!",
which takes the headline (`CelebrateBreakthrough` takes the note). A
death takes the score back with the restart, as a kill's. Part of the
easing of the arena after the first outside player could not pass it.

- A reward the act's points buy comes at once (`AwardRandomBonus` takes
  a note): "БОНУС: ..." in the headline, the act's caption under it - the
  roulette's own turn the next tick would put the act's headline out.
  Until the slot is learned the note is the hint of the right button.
- After the last act the roulette waits for the breakthrough's caption
  to be read (`FRouletteHeld`, `BigMessageTicks` ticks); a restart drops
  the wait.

- No tests: one `Inc` in `TMoonGame`, as the heads' points.

## TEK cannons (stage 3)
The room gets guns that do not aim. They sweep a whole level of the pyramid at once from both sides: the damage is unavoidable on that level, and the only way out is not to be on it.
- **Whose.** TEK, not Selena: grey metal, gold trim (the colours of TEK, gold as their letters). The cannons are drawn from scratch in ChatGPT.
- **Arrival.** Both slide in from beyond the left and right screen edges once, at the start of the act, and settle on the walls - the walls are solid there.
- **Movement.** They ride up and down their walls in unison - always face to face, on the same row. So a volley always sweeps exactly one row, and the other rows are free: never every row at once, with no rule of its own for it.
- **Every row, the bottom one too.** They come down to the floor level, or the floor is the safe place. The heights are the heights of a standing hero: floor row 11 -> the volley at row 10, a step on row 9 -> row 8, and so on.
- **Warning.** No row highlight - the cannon riding to a row is the warning. Before firing: a red muzzle fire and `padhum.wav` (the level 1 arena's rebuild warning).
- **Volley.** A long, heavy automatic burst across the room, both cannons at once (the .50 of Rambo 4), not a single shot. The two bursts meet the opposite cannon - the shield takes them.
- **Gravels.** The volley does not hurt gravels (as the sky barrels) - otherwise the room kills them for the hero.
- **Invulnerable.** They cannot be killed. Bullets (theirs and the hero's) hit the shield.
- **The partial floor.** The floor comes back in pieces: a couple of floor shelves (decided 2026-10-13), islands of 1-2 shelves within jump reach, never in the corners (the corners stay pit). The level above the floor is swept too, so standing on an island is no hiding place. The right-gap teleport has no part here: there is no floor at the gap, the gravels fall into the pit and return.
- **The thinner pyramid.** A couple more shelves of the pyramid were to go. The bottom pair (row 9 cols 2-3 and 12-13) cannot simply go: row 7 is then 4 rows above the floor and JumpReach is 2, so the hero who drops to the islands never climbs back; and row 9 has no other place without a roof (cols 4-11 are under row 7 and the crown). They yield to the cannons instead (see Mount). No other pyramid shelf goes for now (decided 2026-10-13); revisit at the live run.
- **Lifetime.** One act. They come at its start and die at its end.
- **Act.** Act 3 (decided 2026-10-13): the collapse takes the floor, then the islands come back and the cannons slide in.
- **Size.** 2x1 cells (64x32 units; art 6 px a unit, 384x192 px) - serious guns.
- **Mount (variant B, decided 2026-10-13).** The cannon is clamped to the SIDE face of the wall pillar, not to its front: the pillar is col 0 (x 0-32) on the left and col 15 (x 480-512) on the right, so the cannons take cols 1-2 and 13-14 and the muzzle stands two cells out of the wall (x 96 / x 416). The monorail on the front of the pillar (variant A, cols 0-1) was weighed and turned down: cheaper, but the gun looks like a fitting on the pillar.
- **The bottom steps yield.** Riding through rows 8-9 the cannon would sit on the bottom steps (row 9 cols 2-3 / 12-13: col 2 / col 13 is inside the gun). So when a cannon comes to rows 8-9, the step on its side slides into the wall (as `shelvesSleep`), and slides out again when the cannon rides away. Steps of their own bank s09-foot (3.0.56); cannons in unison, so both steps go and come together. A hero on the step falls. The cannon commands the shelves.
- **Fires from the muzzle**, not from the wall.
- **Touching a cannon wounds.** Its body cannot be a bunker: a hero standing inside the gun behind the muzzle (at the bottom row the left gun is over the doorstep, col 1 of row 11) is hurt by the contact. The contact box is the body and carriage, not the empty air over and under the barrels - taken from the art's alpha.
- **Respawn inside a cannon** - the mercy window of the respawn is the time to jump out of it.
- **Look.** Serious guns: TEK grey worn steel, yellow-black hazard stripes, twin ribbed barrels, a dark sensor lens (lit by the code with the red fire), no text or emblem (the right gun is mirrored). The art faces right (left wall) and is mirrored for the right wall.
- **Art.** Generated 2026-10-13 in ChatGPT from the TEK style sheet (`tek-style-reference.png`, made from tank-hull, mount-hull, platform-hull, medic and cordon sets) and the prompt of this plan; accepted. 1774x887, real alpha. Packed (3.0.56) by tools/cannon/build_cannon.py from `cannon.png` in the sources dir.

### The TEK shield (shared)
A shield for the TEK machines while they cannot be hit - the cannons first, the bosses later (the mast-turret machine and the ones after it). Not orbs.
- A pale gold honeycomb always visible around the machine.
- A bright flare of the cells around the point of a hit, fading in about half a second.
- No sparks: sparks are the game's sign of a wound, and this is not one.
- Telling it from the boss hull: the ricochet of the mast-turret machine is a hull that is invulnerable always; the shield is invulnerability that will fall.

### The scripted end of the cannons
Their death is a scene, not a mechanic: they do not die of hits. The hero may shoot - his fire is too weak to matter.
1. The last gravel of the act dies - the shield falls at once (the cells blink and go out).
2. Overheat: the barrels go red. The cannons stop firing and race up and down the walls in unison, fast, with `padhum.wav` playing.
3. They stop dead face to face above the pyramid, in the upper part of the screen.
4. A long burst point-blank into each other.
5. Both explode at the same moment (with screen shake). Above the pyramid - spectacular and out of the hero's way.
- The whole scene deals no damage: from the peak the hero can jump to its height (JumpReach 2), so nothing in it may hurt him.
- Debris, if any, goes into the pit or off the screen.
- Length: about 3 s of racing, half a second to stop, about 1.5 s of the burst, then the blast. Not shortened for now, even though the restart from act 1 replays it on every try.

## Acts (batch of 15 on normal)
1. **Floor.** Flat floor, two shelves at the walls. Random drops. "A shooting gallery." The wall shelves alternate with a long warning (1.2 s) - the lamp lesson in the safe act.
2. **Ladder.** The pair pyramid wakes from both walls up to the peak and HOLDS for the act. Aimed rain starts: every third gravel arrives in the column over the hero. The medkit goes on the peak. A rehearsal act: the player learns the ladder while the floor is still there.
3. **Collapse.** The floor slides away in sections from the end farthest from the hero toward him, the wave drives the hero onto the ladder, which holds. Below - a pit; a fallen gravel teleports up over the hero. Gravels landing on steps walk off them and cascade down. Then the floor comes back as islands and the TEK cannons arrive (see TEK cannons) - decided 2026-10-13, the cannons and the islands both approved.
4. **Carousel.** The room is rebuilt around a box carousel in the centre (a rehearsal of the square carousel wanted for the next level). Details in "Stage 4 design" below.
   - The pyramid thins out: the crown and the ladder go to sleep from the bottom up, step by step - but never a step the hero stands on: it waits until he is off it (decided at the live run) - and only the foot (row 9, cols 2-3 and 12-13) stays, as ledges at the walls.
   - The floor comes back one through one: a shelf, a hole, a shelf.
   - The carousel, parked above the screen, flies in and stands on its track, then starts to turn. Two medkits ride two of its pads. No barrels.
   - Two TEK-K10 platforms come gradually - the first at a third of the batch, the second at two thirds - one above the carousel, one below it; they stay until the hero kills them, and the act waits for that.
5. **Chaos.** The carousel breaks: it runs down to a standstill, then its pads become falling pads one after another, where they stand (decided 2026-10-15: they do not drop on their own - a pad falls only under the hero, as on screen 4, and climbs back to its place). The floor comes back in random pieces. Shelves blink out of step. Details in "Stage 5 design" below.
   - Stray pads: ordinary pads fly in from beyond a random edge to a random point, hang, fly on to another point or out. They misbehave at random: fall like a falling pad, turn back halfway, twitch. Transport nobody can count on.
   - Barrels from the sky through the same violet teleport, bursting on impact with the floor, a shelf or a pad - no waiting on the floor. The blast strikes everyone - the hero and the gravels alike (decided 2026-10-15). The weather, and sometimes a lucky one.
   - Big shells in place of the barrels - turned down (2026-10-15): barrels; the shells may come back in the finale if the barrels are too soft.
6. **Finale - betoners.** The floor stands, everything below sleeps. Only the top row of shelves under the ceiling wakes; 10 betoners teleport onto it, no more than 3 alive at once.
   - The press: every ~10 s the top row sleeps and the row below wakes - the betoners drop a row lower. In half a minute they are on the floor beside the hero, point-blank.
   - A killed betoner is replaced on the TOP row: a fast killer keeps them far, a slow one gets all ten at his feet.
   - No barrels in the finale (decided 2026-10-15): they stop with act 5, the betoner wave comes under a clear sky.
   - The way up to them is the falling and stray pads in the middle of the room.
   - The press rows are balconies of their own at the walls, rows 3, 5, 7 and 9 (decided at stage 6, see "Stage 6 design").

## The acts engine as built (3.0.54)
- Condition `"when": "actReached", "act": N` - holds while the trial's act is N or later (the director pulls the act through a cue; 0 while the trial does not run). A restart re-arms the screen and the trial is back on act 1, so act 1 events fire again.
- Shelf banks: `"shelf": {..., "bank": "s09-ladder", "held": "in"}` - a held shelf runs no file program, stands out or in until an event tells it. "held" needs a bank. Since 3.0.57 "bank" may be a list (`"bank": ["s09-floor", "s09-grid"]`): a shelf stands in every bank it names, so two commands can tell two sets that overlap.
- Actions: `shelvesWake` (program optional, hold by default), `shelvesProgram` (program required, wakes a sleeping shelf), `shelvesSleep` (warns if out, slides in, stays). Keys: target (bank), program (hold / wave / alternate / blink), out, in, warn (seconds; 0 = the shelf's own), order (file / left / right / up / down / toHero), step (seconds between shelves).
- A told shelf starts its run from wherever it stands (slide from the current depth); the order step and the program's own wait (alternate: every other shelf waits a turn out plus a slide; blink: a dice wait within one round) delay the command itself, so the shelf keeps its old run until its moment.
- Fly-in: `"parked": "above"` on a pad group - its pads wait two cells above the top edge over their file places; the action `flyIn` restores the group at BriskPace (rippling from the zone middle). Not used in acts 1-3; first use in act 4.
- `medkitsOnto` (target bank) - the trial's medkits come down over a random shelf of that bank from then on.

## Screen 9 as seated (stage 0, after the first live run)
- Objects: s09-room (0, 0, 512), s09-doorstep (0, 351, 64 - the left slab of s08-room, cols 0-1 of row 11), s09-lamp-off (15, 126, 8) with a dying beacon on s09-room at 18.4, 132.6; a shelf-dock (x-3, y+1, width 38, tint 70) behind every shelf. Tiles of 2008 cleared, the 14 fans of 2008 removed.
- Grid: row 11 = cols 0-1 solid (the doorstep; respawn 2, 11 = col 1), cols 2-15 open.
- s09-floor - 14 shelves, row 11 cols 2-15 (held out). Col 15 is a shelf too: a solid cell under the right gap was a bunker from act 3 (the aimed rain is clamped to col 14, falls into the pit and comes back there). Since 3.0.56 cols 4-5 and 10-11 are the bank s09-isle; since 3.0.57 they are in s09-floor as well, and the act 4 banks s09-grid (cols 4, 6, 8, 10, 14) and s09-gaps (cols 5, 11) are subsets of the floor.
- s09-wall - row 9, cols 1 and 14 (act 1).
- s09-ladder - the pair pyramid: row 7 cols 4-5 and 10-11; its bottom pair row 9 cols 2-3 and 12-13 is the bank s09-foot since 3.0.56. s09-crown - the peak, row 5 cols 6-9. Every hop is a rise of 2 with no gap (JumpReach(2) = 2). No roofs. Since 3.0.57 the row 7 ladder and the crown are also the bank s09-pyramid (what act 4 puts to sleep).
- Events: act 1 - wall alternate (out 2.5, in 1.5, warn 1.2); act 2 - wall sleeps, foot wakes, ladder wakes and holds (order up, step 0.2), crown wakes and holds (order left, step 0.2), medkits onto the crown; act 3 - the floor sleeps toward the hero (one wave over all 14 shelves at step 0.25 since 3.0.57 - before, step 0.35 and the isle a second wave of its own); 200 ticks into act 3 (s09-act3-cannons) the isle wakes and the cannons come; act 4 - see "Built at 4.3".
- Act 5 (s09-act5, 3.0.58): see "Built at 5.1".
- On entering (s09-bonus-reminder, 3.0.138): the shuttle types the bonus rule into the terminal - points build up into a bonus, the right mouse button spends it. `enterScreen` is re-armed by a death, so it comes on every try (`hud.md`, "Напоминание о бонусе").

## Stage 3 as built (3.0.56)
- **Units.** Game.Shield (TShieldArt - one hex cell texture; TTekShield - an ellipse of pointy-topped cells about the machine's middle, flares of 16 ticks within 9 units of a hit, Fall = blink and out in 14 ticks, TryEntry for a stretch). The honeycomb lies on the rim alone (asked after the first look: a full honeycomb hid the gun): at rest only the cells past 0.72 of the ellipse show, easing in to full at 0.95; a flare reaches in to 0.5 and no further; cells under 0.01 are not drawn. Game.Cannons (TCannonArt - the set tek-cannon; TCannonPair - rules and look, the game carries out TCannonCue).
- **Art.** tools/cannon/build_cannon.py -> bin/sprites/tek-cannon.mset: hull and heat (the barrels in alpha, added red as they overheat), 384x192. Measured in units of the right-facing art: muzzles 63.4, 14.07 / 21.54; lens 32.16, 12.37; contact boxes plate 0.6..8.3 x 0.65..31.2, receiver 8.3..40.8 x 7.0..25.7, barrels 40.8..63.4 x 11.7..24.0.
- **Event action** `{"action": "cannons", "rows": [10, 8, 6, 4], "yield": "s09-foot", "yieldRows": [8, 9]}` (Levels.Events TCannonOrders; Levels.Defs checks the yield bank). The pair lives the act its event waits for (actReached N); fired late, its scene plays at once.
- **Cycle.** Slide in at row 2 (30 ticks, smoothstep) -> ride to a random stop other than the current one (3 u/tick) -> red fire at the muzzles + padhum (20 ticks) -> burst (40 ticks, a round from each cannon every 2 ticks, barrels in turn, 16 u/tick, streak 18x3; shot sound shoot2.wav every 4 ticks) -> rest 22 ticks (rounds reach the far shield) -> next stop.
- **Yield.** A ride whose path touches rows 8-9 first tells s09-foot to sleep and waits 28 ticks (the shelf's warn + slide); the bank wakes (hold) once the pair has left the band and does not ride back into it. s09-foot = the four bottom steps (row 9 cols 2-3, 12-13), woken in act 2 before the ladder.
- **Hits.** A round on the hero's body wounds (mercy holds; SHitByBullet). Rounds stop in the other shield with a flare. Hero bullets: into a shield - gone with a flare; on bare steel (scene) - armor sparks and ping, no damage. Contact boxes wound (SHurtByMonster) and shove the hero 4 off the wall.
- **Scene.** The trial's act changes -> shields fall, rounds in flight harmless, heat rises over 100 ticks, padhum every 36 ticks; race between rows 1 and 6 at 8 u/tick, 5 legs; to row 2, hold 16 ticks, duel 50 ticks (harmless rounds, sparks on the other muzzle every 4th tick), then both blow up (ekMachine, decoration shards, platform.wav, trauma 0.8). Nothing in the scene wounds, contact included.
- **Trial.** The gate is now watched every tick once a batch is spent (the room rebuilds the moment the last gravel dies; an aimed gravel let down that same tick holds it). RoomBusy = the pair is leaving: the first wave of the next act waits for the scene.
- **Floor islands.** s09-isle = floor shelves cols 4-5 and 10-11: they sleep with the floor at act 3 and come back with the cannons 200 ticks into it (event s09-act3-cannons).
- **Left for the live run.** Shield ellipse 38x22 eats hero bullets near the walls, and its rim ring still crosses the muzzle tips and the clamp plate (31 units out of a 38 half-axis) - 42x24 would clear the gun but eat more bullets; burst/warn/ride tuning; the islands' roofs (every floor column has a pyramid shelf above); the doorstep under the bottom-row cannon.

## Stage 4 design (act 4: the carousel)
Decided 2026-10-13 unless marked "first guess"; the numbers are tuned at the live run.

### The room in act 4
- **Pyramid.** The crown (s09-crown) and the ladder (the row 7 pairs) sleep from the bottom up, step by step, before the pads land - they stand inside the carousel's box. s09-foot (row 9, cols 2-3 and 12-13) stays: the doorstep -> the left foot is a rise of 2 (JumpReach), and the foot is the ledge from which the bottom run of the carousel is reached. Twelve shelves of the pyramid become four.
- **Floor, one through one.** Shelves on cols 4, 6, 8, 10 and 14 (floor-03, -05, -07, -09, -13), holes between. Cols 2 and 12 are left out on purpose: with the foot over them they would be a roof (the aimed rain and the random drops land on the foot and walk off, so the hero under it is untouched - a bunker). Under each foot there is a hole two cells wide instead. Col 15 stays a hole (the right gap, where gravels walk out and teleport). The shelves of the old isle that are not in the new set (floor-04, -10) sleep.
- **A hole of one cell is a real hole.** The hero stands on a deck by the point of his middle (THero.DeckUnderFeet), so he falls when his middle is over a hole and crosses it by a jump. A gravel falls into it the same way and comes back through the pit queue.
- **Carousel.** One carousel of shape "box" (Levels.Carousels has it, with a rounded corner). First guess: centre (256, 232), size 224 x 112, corner 24, 8-10 pads, a lap in 14-16 s, clockwise. The bottom run is at about y 288 - a rise of 2 from the floor, level with the foot. The pads fly the lap on their own thrust (rig "pad"), as on screen 8.
- **No barrels.** See "Rules of the room".

### Parked carousel
- The whole carousel is parked: its pads wait two cells above the top edge over their slots on the track. A pad of a carousel joins no group today, so the `flyIn` of a parked pad group does not reach it - the parked flag goes on the carousel itself, and `flyIn` takes a carousel tag as well as a group tag.
- On the event the pads ride out from above one after another (BriskPace, rippling from the middle) and stand on the track in their slots. They stand still until every pad has settled; then the carousel starts to turn, its clock speeding up from zero over about 3 s (first guess). A pad that caught up with a running slot would be a chase, not a landing.
- The orbit clock runs at a constant step today (TCarouselOrbit): the speed-up is a new piece. A rewind (death restarts the trial from act 1) parks the carousel again.
- **Built at 4.2 (2026-10-14).**
  - JSON on the carousel: `"parked": "above"` (any other place refused) and `"speedUp"` in seconds (absent = 0, at its pace at once; below 0 refused).
  - `flyIn` takes a carousel tag. Levels.Defs refuses a flyIn tag that is neither a parked group nor a parked carousel, and a tag carried by both a group and a carousel. The game (FlyInParked in Moon2D.dpr) asks TPadWorld.TryFlyInCarousel first, the arena after.
  - The landing is a descent of its own (decided 2026-10-14), not the flights of a group: those plan by cells, and the slots of a carousel lie between the cells - a pad would land beside its slot and jerk on the first tick of the lap. TCarouselLanding (Levels.Carousels): straight down from the park (two cells over the top edge, PadParkedTop of Levels.Pads since 4.3) to the slot at an even 8 units a tick, braking over the last 10 ticks. A slot higher than the lowest deck of the track waits its height over it divided by the pace, so every pad brakes at once and a pad over another keeps the gap of their slots from the moment it sets off; across, the wave ripples out from the middle of the carousel, 4 ticks a cell. The jets work flat out on the way down (Effort 1).
  - Pads.World: a pad of a carousel is turning, parked, landing or on its slot (TOrbitPhase). The world turns a carousel once every pad of it is on its slot (TurnLandedCarousels); its orbit clock counts from then (FOrbitClock, ticks on the hero's screen), eased by TCarouselOrbit.Clock - the pace grows evenly from zero over the speed-up, after it the clock runs half the speed-up behind. A carousel not parked runs as before: its clock from the rewind, at its pace at once.
  - Rewind: TPad.Rewind parks the pads of a parked carousel again.
  - RoomBusy (decided 2026-10-14): while a pad of a flown-in carousel is coming down or waits on its slot for the rest (TPadWorld.CarouselLanding), not through the speed-up - the pause between acts stays short. Moon2D.dpr: RoomBusy = the cannons leaving or a carousel landing.
  - Timing with the first-guess box (centre 256, 232, size 224 x 112): a pad over the middle of the bottom run is down in about 49 ticks, one at a side of the box (112 units across from the middle) 14 ticks later - under two seconds in all; then the speed-up.
  - Tests in Tests.Levels.Carousels: the section (parked, speedUp, a bad place, a speed-up below 0), the orbit (Parked, Clock with and without a speed-up), the landing (waits, then lands on its slot and stays; brakes; a short way is braked all the way; a column keeps the gap of its slots and lands on one tick; the wave ripples out from the middle). Pads.World has none: a pad needs an SDL texture.
  - Files: Levels.Carousels, Levels.Defs, Pads.World, Moon2D.dpr, Tests.Levels.Carousels; comments in Levels.Events and Events.Director.

### Shooting platforms
- **Who.** The TEK-K10 platform of monsters.json as it is: patrolNoEdgeCheck at speed 2 (a horizontal lane, wall to wall), aimedDouble every 41 ticks at bullet speed 5, 27 lives, a machine explosion with a blast of 100 lives over 80 units. Shootable, as on level 1.
- **When.** By the birth of the batch's gravels, not by kills (no cap on the living, so the two differ): the first when gravel number floor(batch / 3) + 1 is born, the second at floor(2 * batch / 3) + 1. Normal (15): the 6th and the 11th; hard (25): the 9th and the 17th; wild (40): the 14th and the 27th.
- **Where.** Two lanes. The upper at row 2 over the carousel (hull about y 70-90; the top run is at about y 176, so a hero on it has 54 units of air over his head), entering from the left wall. The lower at row 10, the hero's own row, sweeping the floor wall to wall, entering from the right wall (hull about y 326-346, 6 units under the carousel's pad bodies). The lower one wounds by touch and aims: the floor is no place to stand, the way out is up, onto the foot and the carousel. The foot ledges (row 9) are above its hull and do not touch it.
- **Entering.** A slide from beyond the screen edge, as the cannons do.
- **They wait to be killed (decided at the live run of 4.3, 2026-10-14).** A platform does not leave: it holds the act's gate with the gravels, and the act ends only when the last gravel and every platform let in are dead. (Built at 4.1 as a leave at the gate - turned down live: an unkilled platform flew off.)
- **New engine pieces (built at 4.1).**
  - The event condition `gravelDealt` - JSON `"when": "gravelDealt", "act": 4, "part": 1, "of": 3`. It holds from the moment gravel number batch * part div of + 1 of that act is let down, and stays true once the act is past. The count is of gravels dealt, so an aimed gravel counts from its mark, 10 ticks before it falls. "part" 1 of 3 gives the 6th / 9th / 14th gravel on normal / hard / wild, "part" 2 of 3 the 11th / 17th / 27th. The director pulls the trial's progress (act, batch, gravels dealt: TTrialProgress from Game.Trial) through a cue, as it does the act.
  - The event action `spawn` - JSON `{"action": "spawn", "monster": "platform", "spriteList": "platform.mns", "row": 2, "from": "left"}`. The event must wait for an act (the parser refuses it otherwise). "spriteList" is optional and is the key a placement has: the definition of the platform in monsters.json names none, so the action has to. TMonsterField.SpawnInLane makes the body in the cell column 1 of the row's feet line, TMonster.EnterFrom puts it off the screen on the side (x -40 / x 520), and it slides in through the wall pillar at 4 units a tick (LaneStep) - no wall oracle is asked while it slides - to x 32 / x 448, then patrols as a placed platform does, away from the side it came from. It holds fire until it is in. The game lets it in only while the trial is still in the act the event waits for (SpawnGuest in Moon2D.dpr). TMonsterField.Create checks the monster ids of every spawn action at level start.
  - Leaving: the trial's cue carries `ActEnded` (every gate, the last one too); the game tells the field `DepartGuests`, and every body that came in along a lane flies off the top at 8 units a tick (LaneLeaveStep). TMonster.Depart puts it to mlDead with no death event - no wreck, no score, no blast, it hurts and is shot no more - and it is drawn while it flies, then gone. A guest killed before the gate dies as any platform does. Since the live run of 4.3 the gate counts the guests too (see "After the live run of 4.3"), so the leave finds no one alive and stays in the engine unused.
  - A spawned platform wears its rig by a tag of its own since 4.3: see "Built at 4.3".

### Sequence of the act
1. The trial reaches act 4: the crown and the ladder go to sleep from the bottom up; the floor wakes one through one; the carousel flies in and then starts to turn; the first wave waits until the last pad is on its slot (RoomBusy, as for the cannons' scene; decided at 4.2); then the batch begins to fall.
2. The 6th gravel born (normal): the first platform enters. The 11th: the second.
3. The last gravel and both platforms dead: the rebuild goes on into act 5.

### Built at 4.3 (2026-10-14, 3.0.57)
Not compiled by Claude; waits for the live run with the rest of stage 4.
- **Banks.** A shelf may stand in several banks (Levels.Pads: TPadShelf.Banks, InBank; "bank" a name or a list, anything else refused). Screen 9: s09-floor = all 14 floor shelves; s09-isle = cols 4-5, 10-11 (as before); s09-grid = cols 4, 6, 8, 10, 14 (floor-03, -05, -07, -09, -13); s09-gaps = cols 5, 11 (floor-04, -10); s09-pyramid = the row 7 ladder and the crown. Act 3 now sleeps s09-floor alone, one wave toward the hero at step 0.25 (the old floor wave took 3.15 s, this one 3.25 s).
- **Carousel s09-carousel.** Box, centre (256, 232), size 224 x 112, corner 24, period 15 s, cw, parked above, speedUp 3. Eight pads s09-ride-01..08 (s16-platform, width 32, bob 1, rig "pad"), as on screen 8, but bullets block (after the live run: with pass the platforms shot the hero through the pads). Track 630.7 units, 78.8 between slots, 1.27 units a tick; the closest two pads come on the lap leave 12.6 units between their bodies (9 pads: 8.3, 10: 4.9 - 8 chosen for the air). Slots at time 0: 1 (368, 232), 2 (334.8, 288), 3 (256, 288), 4 (177.2, 288), 5 (144, 232), 6 (177.2, 176), 7 (256, 176), 8 (334.8, 176).
- **Medkits.** Two medkit placements seated on s09-ride-03 (the middle of the bottom run) and s09-ride-07 (the middle of the top run) - four slots of eight apart, half a lap. Seats over the park (decided 2026-10-14): Levels.Defs seats an entity on a parked carousel at PadParkedTop over its slot, and the medkit rides its pad down (TMonster.RideDeck carries a body on a deck at any pace). PadParkedTop (-64) moved from Pads.World to Levels.Pads, so the level and the world park at one height.
- **The per-15-kills medkits in act 4.** Kept, onto s09-grid (medkitsOnto in the act 4 event): the crown sleeps, and the rule "one per 15 kills on every grade" stays whole. On normal it changes nothing inside act 4 (the 15th kill is the gate); on hard and wild the mid-act ones land on the floor.
- **Platforms' rig (decided 2026-10-14).** The spawn action takes "tag" and "rig" (Levels.Events TSpawnOrders.Tag, Rigs); Levels.Defs hangs the rigs on the tag at load (SpawnWearer, after the pads and the placements; the events are parsed before the rigs now) and counts a spawned tag as a parent of a dynamic object (a tag carried by a spawn and by a pad, an entity or an object is refused, as two kinds). TMonsterField.SpawnInLane gives the body the tag. The rig shows while the body flies off the top (LocateParent: alive or TMonster.Leaving) and is gone with it. "tekPlatform" copied into level2.json from level1.json. Tags s09-tek-01 (upper), s09-tek-02 (lower).
- **Events.** `s09-act4` (actReached 4): s09-pyramid sleeps order up step 0.2 (row 7 at 0, 0.2, 0.4, 0.6 s; the crown 0.8-1.4 s), s09-gaps sleeps, s09-grid wakes order left step 0.2, medkits onto s09-grid, flyIn s09-carousel (held by the game until the cannons' scene is over, see below; the separate event with a delay of 190 is gone). `s09-act4-tek-upper` (gravelDealt 4, part 1 of 3): spawn platform row 2 from left. `s09-act4-tek-lower` (gravelDealt 4, part 2 of 3): spawn platform row 10 from right.
- **Fly-in after the duel (decided 2026-10-14).** The pads come down after the cannons' scene. First built as an event delay of 190 ticks (the scene takes 162-186 from the act change); the live run showed the pads coming down through the blast, so see "After the live run of 4.3" for what replaced it.
- **Version.** Game.Version 3.0.57.
- **Tests.** Tests.Levels.Pads: a shelf in every bank it names, bad banks refused, an entity on a parked carousel waits over the park, the arena carousel in level2.json (screen 9, box, parked, two medkits half a lap apart), the act 4 floor of level2.json (grid cols 4 6 8 10 14, gaps 5 11, all of them floor). Tests.Levels.Entities: a spawned body's tag and rigs (the lamp hangs on the tag at load), no tag - no rig, a rigged spawn under a placement's tag refused.
- **Files.** Levels.Pads, Levels.Defs, Levels.Events, Pads.World, Monsters, Moon2D.dpr, Game.Version, bin/level2.json; Tests.Levels.Pads, Tests.Levels.Entities.

### After the live run of 4.3 (2026-10-14, still 3.0.57)
Verdict: "достойно, но жестоко". Two faults, fixed:
- **A gravel twitching at the edge of a moving pad.** A gravel walking off a pad that moves the same way kept falling back onto it: a fall starts at no speed (2008 gravity, Round of an acceleration of 0.15 a tick is 0 for the first ticks), the feet stay level with the deck, and the deck, moving on, slid back under them and landed them (DeckCrossed takes feet level with the deck as crossed) - walk off, land, walk off, every tick. Now a body that walks off a deck keeps the deck's motion across while it falls (TMonster.FFallDriftX, the carry of the tick it left, CarryX in MoveFalling against the walls; zero when a wall pulled it off, after a Reappear and on landing). Seen on the carousel; the same held for any travelling pad.
- **An unkilled platform flew off at the gate.** Now the bodies an event let in hold the gate with the gravels: Moon2D.dpr passes the trial the gravels alive plus TMonsterField.CountAliveGuests (TMonster.CameAlongLane); Game.Trial.Tick takes AGateHolders. A guest still dying does not hold it.
- **The platforms shot through the carousel.** Its pads let bullets by, so the hero under the upper platform stood in the open. The pads of s09-carousel now block bullets - both ways, the hero's too - and so shelter from a blast (BlastStoppedAt asks the same).
- **The carousel came down through the cannons' blast.** A flyIn told while the cannons' scene plays is held by the game (TMoonGame.FHeldFlyIns) until the scene is over: the pair leaving, then CannonSmokeTicks (50) of the blast's smoke after it (BlowCannons sets FCannonSmoke). ReleaseHeldFlyIns runs at the top of the trial's tick, before the room is asked, so a released carousel is already landing when RoomBusy is read: RoomBusy = the scene, the smoke, a held fly-in or a carousel landing - no gap for a gravel to fall through. The flyIn now sits in the s09-act4 event itself, no delay. A restart and a new level clear the held ones.
- **Mercy on the pyramid.** shelvesSleep takes `"spareHero": true` (Levels.Events TEventAction.SpareHero, Pads.Shelf TShelfCommand.SpareHero): a shelf whose sleep comes while the hero stands on it waits, a tick at a time, and goes the tick he is off it (jumped, walked off or fell); then it warns and slides in as any shelf. TPadWorld.Tick takes the pad the hero stands on (THero.DeckUnderFeet, nil while he is dead). Only the act 4 pyramid sleeps so; the act 3 floor and the cannons' yield still go under his feet. Test: Tests.Levels.Pads checks level2.json - the pyramid's sleep spares the hero, the floor's does not; the waiting itself needs a pad, so it is checked by eye.
- **The aura let the cannons' rounds and the blasts' shards through** (asked 2026-10-15). An orb of the hero's flocks (the aura, the rite, the rain - whatever takes an enemy bullet) now takes them too: TMoonGame.OrbTakes spends the first armed orb within OrbReach of a stretch. A cannon round asks it before it is tried on the hero (Game.Cannons TRoundCatch, passed to TCannonPair.Tick; the round's whole stretch of the tick is tried, its 16 units a tick would jump an orb's reach otherwise), and so does a live shard (ShardStruck, ahead of the bodies it may fall on). The harmless rounds of the scene are not taken. No test: the pair needs its art, the shards and the orbs meet in Moon2D.dpr.
- No test: the drift needs a pad, and a pad needs an SDL texture; the gate count lives in Moon2D.dpr.
- Files: Monsters, Game.Trial, Moon2D.dpr, bin/level2.json; then Levels.Events, Pads.Shelf, Pads.World, Moon2D.dpr, bin/level2.json for the fly-in and the mercy.

## Stage 5 design (act 5: chaos)
Designed 2026-10-15; the numbers are tuned at the live runs.

### Decided
- **The carousel breaks (variant A, without the drop).** The act change tells the carousel to break: its clock runs down to a standstill over the halt (about 2 s, the mirror of its speed-up), then its pads, one after another in an order the dice give, become falling pads where they stand: the failing look (s16-platform-out, rig padFailing - the red flash, the soot, the sparks) and the plunge of screen 4. A pad does not drop on its own: it holds until the hero stands on it, gives way half a second later and falls out of the screen - for good (decided 2026-10-15, after the run of 5.1: a broken pad does not come back). Variant B (the carousel turning on, its pads failing on the go) was turned down: with nobody on it the player would not see the break.
- **Barrels, not shells.** The art, the sound, the blast and the violet teleport are there, and the hero can answer a barrel - shoot it while it is high. Burst on impact with the floor, a shelf, a pad or the hero.
- **Sub-stages, each its own commit, each bringing its piece of the act 5 data, so each can be run live:** 5.1 the carousel breaks and the act 5 room (3.0.58); 5.2 stray pads; 5.3 sky barrels.
- **The room of act 5.** The whole floor is told to sleep and 9 of its 14 shelves (6 at 5.1; the live run asked for more islands - the fight ahead is hard), as the dice pick them, to wake and hold (the wake replaces the sleep of the shelves it picks: they never go). The foot (row 9, cols 2-3 and 12-13) and the wall shelves (row 9, cols 1 and 14) blink out of step. Rolled once per act, not re-rolled on a timer.
- **Medkits of act 5** come down onto the floor shelves meant to stand out (a medkit over a shelf about to sleep would fall into the pit).
- **Stray pads (5.2).** Three pads, each on its own clock (four with a cap of three in the air would need the flock to count its pads - three need no cap). A pad with the hero on its deck never leaves the room: it turns back; a gravel rides it out and falls when the pad is past the wall, into the pit, to come back over the hero. Out past the wall pillars it is no deck at all - nobody is carried off the screen. The misbehaviours: a fall with half a second of shaking as its warning, a turn back halfway, a twitch with a hiccup; no jerks that throw the rider. Pads.Stray is a record with no SDL, as Pads.Plunge is, so it is tested as a black box.
- **Sky barrels (5.3).** A random column, the violet light. Into a hole - gone without a blast. Its blast and shards strike everyone, gravels too (decided 2026-10-15, the hero-only flag dropped) - a gravel it kills counts as any kill. No score and no streak for the barrel itself, burst or shot: the weather is no bonus farm. The pace is an event action (seconds), carried by a cue of Game.Trial; it stops when act 5 ends - no barrels in the finale (decided 2026-10-15).

### Built at 5.1 (2026-10-15, 3.0.58)
Not compiled by Claude; waits for the live run.
- **The failing look.** A carousel may carry `"failing": {"sprite": ..., "rig": [...], "plunge": {...}}` (Levels.Carousels TCarouselFailing; the plunge is read by the pads' own ReadPlunge, now public in Levels.Pads). No sprite or no plunge is refused. The rigs of the look hang on a tag of their own, the pad's tag plus "/failing" (FailingRigTag; Levels.Defs adds a wearer for every pad of a carousel that may break and lets a dynamic object hang on that tag). The game asks the world which pad a rig tag names and whether it is the failing look (TPadWorld.FindWearer, which replaced FindTagged): a pad's own rigs are alive until it breaks, those of its look from then on - beacons and hazes go out, smoke and sparks stop.
- **The halt.** TCarouselOrbit.Halting: from the clock at the moment of the break, the pace the clock had then (lower inside the speed-up) falls evenly to nothing over the halt, and the clock stands at half the halt times that pace further on. Pads.World: TOrbitPhase opHalting; TPad.BreakDown(halt, fail-in) - a pad still on its slot stands where it is, a pad of a carousel not yet in the room (parked, coming down) does not break. TPadWorld.TryBreakCarousel tells every pad at once (a pad over another keeps the gap of their slots as the clock runs down) and gives each its moment to fail: the halt, then one every step, in a shuffled order. TPad.Fail rewinds its plunge cycle with the failing plunge, the fall reaching as far under the screen as a placed pad's does from where the pad stands now; the picture switches to the failing sprite.
- **Event action** `{"action": "breakCarousel", "target": ..., "halt": 2, "step": 0.4}` (Levels.Events eaBreakCarousel, TCarouselBreak; Levels.Defs refuses a target that is no carousel that may break; Events.Director cue BreakCarousel).
- **A few shelves of a bank.** The shelf actions take `"pick"` (0 = every shelf): only that many of the bank, as the dice pick them, every set as likely as another, in the bank's order (TPadWorld.Picked). Order, step and pick travel together as TBankTelling (Levels.Pads) from the event to TellBank; the cannons' yield passes Default(TBankTelling).
- **Medkits onto shelves meant out.** TryPickBankMiddle picks among the shelves of the bank meant to stand out (TPad.MeantOut: told to wake, or never told and held out by the file or running its file program), all of them when none is.
- **Data.** s09-carousel: `"failing": {"sprite": "s16-platform-out", "rig": ["padFailing"], "plunge": {"delay": 0.5, "rest": 0.5, "rise": 64}}`. Event s09-act5 (actReached 5): breakCarousel halt 2 step 0.4; s09-floor sleeps toward the hero step 0.1; s09-floor wakes pick 6 order left step 0.15; s09-foot and s09-wall run blink out 2.0 in 1.2; medkits onto s09-floor.
- **Version.** Game.Version 3.0.58.
- **Tests.** Tests.Levels.Carousels: the halt starts where the clock stood, runs down to a standstill (every tick gains less, none goes back, it stands half the halt on), inside the speed-up from the slower pace, a halt of no ticks stands at once; the failing look read and its defaults (none - the carousel cannot break), a bad look refused (no sprite, no plunge, a plunge or rigs a pad would refuse); the failing rig tag is a tag of its own. Tests.Levels.Pads: the arena carousel may break, act 5 breaks it once, the failing look hangs on every pad of it; the act 5 floor sleeps whole and wakes a pick of it; the floor sleep count is two now (acts 3 and 5). Pads.World has none: a pad needs an SDL texture.
- **Files.** Levels.Pads, Levels.Carousels, Levels.Events, Levels.Defs, Events.Director, Pads.World, Moon2D.dpr, Game.Version, bin/level2.json; Tests.Levels.Carousels, Tests.Levels.Pads.

### After the run of 5.1 (2026-10-15, still 3.0.58)
- **More floor.** The act 5 floor wakes 9 shelves of 14 (was 6): the fight ahead is hard.
- **A broken pad stays down.** A plunge may stay down for good: `"staysDown": true` in its JSON (TPadPlunge.StaysDown, false by default; TPlungeCycle lies fallen and never climbs). The failing look of s09-carousel plunges so (its rest dropped - nothing to rest for): a broken carousel pad falls once under the hero and is gone. Tests: Tests.Pads.Plunge - a pad that stays down never climbs; Tests.Levels.Pads - staysDown read, false by default, the arena carousel's pads stay down.
- **Files.** Levels.Pads, Pads.Plunge, bin/level2.json, docs/mechanics/arena-2.md; Tests.Pads.Plunge, Tests.Levels.Pads.

### Built at 5.2 (2026-10-15, still 3.0.58)
Not compiled by Claude; the cycle was run tick by tick in a port of it, against the tests, before it was handed over.
- **Pads.Stray** (new): TStrayCycle, a record with no SDL. Asleep out of sight until its flock is let go; waits its wait; flies in from beyond the left, the right or the top edge (a cell beyond, its rigs too) along the row or down the column of a point of its zone; hangs 1-2.5 s; then falls (odds 0.15), flies out beyond an edge (0.35, never with the hero aboard), or flies on to another point straight across the zone. Legs eased, 96 units a second on average. A leg on or out turns back at 35-65 % of its way (odds 0.2); any leg but a leg back stalls at 25-75 % of its way for 8-14 ticks, twitching, its jets cut (0.2); a hang is twitchy (0.3), its jets in fits. The fall is a TPlungeCycle with a delay of half a second and no rest: it shakes, falls three cells under the screen, and the pad waits 1-4 s out of sight to come in again; so does a pad flown out. With the hero aboard, a leg out turns back on the spot. A deck only inside the room - the screen less a cell at the left, the right and the top.
- **Levels.Pads.** A pad takes `"stray": {"flock": ..., "zone": [left, top, right, bottom], "wait": seconds}` (TPadStray); no flock, a zone that is not four numbers, a wait below 0, an x or a y are refused. A pad that strays is placed at PadStrayWaitLeft (-96), PadParkedTop (-64): out of sight with its rigs. TPadZone now stands before TPadPlacement; ReadZone names its owner in the error.
- **Levels.Defs** (CheckPadStray). A pad that strays does nothing else (no path, plunge, shelf, group, carousel). Its zone lies in the room (left and top from 1, the pad's right edge a cell short of the right edge of the screen, the bottom on the screen). Every row of the zone is clear wall to wall with the room over the deck (the way in and out, the legs across), every column from the top of the room to the bottom of the screen (the way down, the fall).
- **Event action** `{"action": "strays", "target": <flock>}` (eaStrays; refused when no pad strays in the flock; Events.Director cue Strays; the game: TPadWorld.TryLaunchFlock - each pad its own dice from the world's, new for every try).
- **Pads.World.** A pad that strays is placed by its cycle (as a path would, the riders go with it); Behind while out of the room - what stands on it falls, the hero by DeckWithdrawn; Travels (a ram rocks it); its jets and its twitch from its cycle. A rewind puts it asleep again.
- **Data.** Three pads s09-stray-01..03 (s16-platform, width 32, bullets block, bob 1, rig pad), flock s09-strays, zone [2, 3, 13, 8], waits 0, 1.5 and 3 s; the act 5 event lets the flock go.
- **Tests.** Tests.Pads.Stray (new): asleep until let go; waits its wait then flies in from beyond an edge; let go once only; hangs only at points of its zone; a deck only inside the room; the hero aboard is never taken out (it neither leaves the room nor flies a leg out with him); an empty pad comes and goes; shakes half a second, falls out of the screen, waits to come in again; the twitch stays within bounds; the jets follow the phase; the dice are the seed alone. Tests.Levels.Pads: the stray section read and its defaults, bad ones refused, a stray does nothing else, its zone in the room, its rows and columns clear of walls, a flock no pad strays in refused, level 2's flock let go in act 5.
- **Files.** Pads.Stray (new), Pads.World, Levels.Pads, Levels.Defs, Levels.Events, Events.Director, Moon2D.dpr, Moon2D.dproj, bin/level2.json; Tests.Pads.Stray (new), Tests.Levels.Pads, Moon2D.Tests.dpr, Moon2D.Tests.dproj.

### Built at 5.3 (2026-10-15, still 3.0.58)
Not compiled by Claude; waits for the live run.
- **Weather.** A monster may be `"weather": true` (TMonsterDef.Weather; refused free of gravity). A weather body bursts on the tick it lands - the grid's floor, a shelf, a pad (TMonster.EndWeather after the move, FLanded set by MoveFalling) - and on the hero (ResolveMonsterContact bursts it on touch). TMonster.Burst: dying at once, meDied then meBurst; on meBurst the game sends the blast out (RewardMonsterKill), since no blow killed it. One that falls a sprite past the bottom of the screen is gone: dead, never drawn, never ticked, no events - and so are the remains of a burst one the pit took.
- **Pays nothing.** RewardMonsterKill skips the score, the death ticker, the popup and the streak for weather, shot down or burst; the blast, the shards and the explosion stay. A gravel the blast kills is any kill (score, streak, the trial's count).
- **The sky barrel.** monsters.json `skyBarrel`: the barrel's art, lives, blast and explosion, score 0, weather.
- **The open sky.** Event action `{"action": "skyFall", "monster": ..., "every": seconds}` (Levels.Events eaSkyFall, TSkyFall; needs an event that waits for an act; "every" above 0; the monster checked at level start with the spawn ids). Events.Director cue SkyFall; the game (OpenSky) takes it only in the act the event waits for, keeps the monster and tells the trial the pace. Game.Trial: OpenSky(seconds) - a body every that many ticks (a tick at least), the first a whole pace on; cue SkyFall; the act's end shuts the sky, and nothing falls on the tick it shuts; Start and Stop shut it too. The game lets the body down at a random column in the violet light (LetDownFromSky).
- **Data.** s09-act5: skyFall skyBarrel every 2.5 s - the first guess, tuned live.
- **Tests.** Tests.Game.Trial (new): the sky shut until opened, its pace, under a tick a tick, a new pace from the moment it is told, shut with the act (nothing on the closing tick), shut by Stop, not opened outside the trial; skyFall read, no monster, no pace and no act refused, level 2 opens the sky once, in act 5 over the arena. Tests.Monsters.Defs: the sky barrel is weather, pays nothing and blows up, the barrel is not weather, weather only when asked, weather free of gravity refused. Tests.Monsters.Bodies: weather bursts where it lands (meDied, meBurst), on a ledge, the pit takes it with no event and it falls no more, it bursts once, the barrel of the levels lands and stands.
- **Files.** Monsters.Defs, Monsters, Levels.Events, Events.Director, Game.Trial, Moon2D.dpr, bin/monsters.json, bin/level2.json, docs/mechanics/arena-2.md; Tests.Game.Trial (new), Tests.Monsters.Defs, Tests.Monsters.Bodies, Tests.Rooms (its header), Moon2D.Tests.dpr, Moon2D.Tests.dproj.

## Stage 6 design (the finale: betoners)
Designed 2026-10-15; the numbers are first guesses, tuned at the live runs. The fork of where the rules of the wave live: variant A taken (2026-10-16) - the wave is act 6 of Game.Trial.

### The press is a conveyor
The plan said both "the top row sleeps and the row below wakes" and "a killed betoner is replaced on the TOP row". Together they mean that the awake rows are a conveyor going down, not one row: a newcomer wakes the top row while the older betoners are lower.
- **A beat** every 10 s (first guess): every awake press row sleeps and the row under it wakes, told at the same moment. The waking row is out in 0.25 s; the sleeping one warns 0.6 s and slides - a betoner falls onto a row already out (64 units, about 29 ticks of 2008 gravity). The bottom press row sleeping drops its betoners onto the floor.
- **A newcomer** wakes the top row (if it sleeps) and comes down in the violet light over a shelf of it, as a medkit onto a bank.
- **A beat waits** while a newcomer is on its way (45 ticks from its let-down, first guess): the top row does not sleep from under a body still in the air.
- **An emptied row rides on.** A row whose betoner is dead keeps going down until it reaches the floor: the room keeps pressing, whoever stands on it.
- **No mercy on the press.** A hero on a balcony at a beat falls a row with the betoners (no spareHero) - the row under him has just woken.
- **Timing.** A betoner landed on the top row reaches the floor in four beats: 30-40 s. A fast killer keeps them on the balconies; a slow one gets them at his feet.

### The room of the finale
- **Press rows: balconies at the walls**, three cells a side: rows 3, 5, 7 and 9 (decks y 96, 160, 224, 288), cols 1-3 and 12-14. Row 9 is there already: s09-wall (cols 1, 14) and s09-foot (cols 2-3, 12-13) - they join the bank s09-press-4. Rows 3, 5 and 7 are 18 new shelves with docks, held in through acts 1-5: banks s09-press-1..3. The top betoner stands in row 2, a cell clear of the grating.
- **Why the walls.** The centre (cols 4-11) is the carousel's wreck and the strays - the way up; the balconies lie clear of the box (x 128-384). The docks show on the walls from act 1 - the player sees where something will come out.
- **Roofs are fine**: betoners shoot. The balconies block bullets, as every shelf of the room: a betoner does not shoot down through its own deck, and the hero does not shoot up through a balcony from under it.
- **The floor stands.** The whole s09-floor wakes and holds, col 15 too (the way out).
- **The foot and the wall stop blinking.** They sleep at the act change (they are press row 4 now) and wake only on the conveyor.
- **Strays fly on**, zone narrowed to [4, 3, 11, 8] (was [2, 3, 13, 8]). A stray's deck at zone row r is at y 32r, the deck of a balcony on that row: hung at cols 2-3 or 12-13 it would stand inside a balcony and could carry a betoner off it (RideDeck takes whichever deck carries). In the centre, a stray at col 4 or col 11 on rows 3, 5, 7 is level with a balcony and one step from it - that is the way up. Act 5 gets the narrower zone too.
- **The broken carousel pads** the hero has not ridden down stay where they stand, one-shot.
- **No barrels** (the sky shuts at the act 5 gate - built at 5.3). Medkits: none of the wave's own (they are per 15 gravels); the one of the last gravel comes down at the act change onto s09-floor, all of which wakes.

### The wave
- **Size.** 10 betoners on normal, 15 on hard, 20 on wild (a TDifficultyValue, first guess); no more than 3 alive on every grade.
- **Start.** After the act change's breath (TrialActBreakTicks) the first three come a wave apart (TrialWaveTicks); the first is a herald column.
- **Replacement.** A dead betoner's place is filled 33 ticks later (first guess), always on the top row; a side with fewer betoners on that row is preferred, else the dice.
- **The betoner as it is** (monsters.json): patrol 1, edge-aware - it paces its balcony and turns at its ends; aimedDouble every 51 ticks at bullet speed 2; 10 lives; score 2. Its kill pays as any (score, streak); it does not count toward the medkits (gravels only).
- **It falls when its shelf sleeps** - checked in the code: affectedByGravity is true by default (betoner sets none); TMonster.Tick calls FallIfUnsupported after the move every tick; a sleeping shelf is Behind, DeckUnder ignores it, and the grid of the room is open (CanGoDown). To confirm live: a betoner mid-turn at the end of its balcony.
- **The end.** The last betoner dead and the count spent: the trial is finished - the breakthrough message, the ice form comes off, the victory track of level 1 plays (win.ogg, once - VictoryMusicFile, as at the boss's meLevelComplete; decided 2026-10-16), the right door opens. The level does NOT end here: screens follow (the second level 2 boss), so no level-end timer - only the track. After it the room stays silent until the next screen's changeMusic. A restart puts FCurrentMusic back (boss2.ogg), as it does for win.ogg today.
- **The room calms down (decided 2026-10-16).** After the victory only the floor is left: it already stands whole in act 6 and stays; every other shelf slides in slowly, one after another from the top down (the press rows, order down, step 0.25 s - about 6 s, under the victory track), sparing the hero (spareHero: a shelf he stands on waits until he is off it). The floor cannot have holes in act 6 itself: a betoner fallen out of the room would hold the gate until it comes back (since 6.1 the bodies of the wave return from the pit and the right gap as gravels do - a guard, not a way of play). Strays and the broken carousel pads are not shelves and stay as they are.
- **New engine piece: the condition `"when": "trialDone"`** - holds once the trial of the screen has finished (the game keeps the flag from the Finished cue; the director pulls it through a cue, as the act). A restart clears it with the trial.
- Death in the finale restarts the trial from act 1 (kept, as decided for every act).

### Fork: where the rules of the wave live
- **A (proposed): act 6 of Game.Trial.** The trial deals its last act by a second rule: a capped wave instead of a batch. Free for it: the gate, the act change, RoomBusy, actReached 6 for the events, the restart from act 1, the door shut while the trial runs, the Finished cue and its scene. Cost: Game.Trial gets a second dealing rule beside DealGravel, and its number of acts comes from the data.
- **B: a unit of its own after the trial** (Game.Finale): the trial ends at act 5 as now, the finale starts on its Finished. Game.Trial stays a gravel trial; but the finale has to repeat the gate, the restart, the door and the end scene, and the events need a condition of their own ("finale reached") beside actReached.

### Engine (variant A)
- **Trigger.** `"finale": {"monster": "betoner", "count": {"normal": 10, "hard": 15, "wild": 20}, "alive": 3}` in screenTriggers beside gravelBoss (TScreenTriggers.Finale, Levels.Defs; the monster checked at level start; alive above 0). Without it the trial is five acts as now.
- **Game.Trial.** Start(batch, finale): one act more when a finale is given. In the wave act: no aimed gravels; DealWave lets one down when the gate holders are fewer than "alive" and the count is not spent - TrialWaveTicks while filling up, TrialWaveRefillTicks (33) after a death; cue SpawnWave (Herald on the first). The gate as for every act: count spent and no holder alive. Progress reports the wave act as any act.
- **Where a newcomer lands.** Event action `{"action": "waveOnto", "target": <bank>}` - the sibling of medkitsOnto; the game keeps the bank and lets the wave down over a shelf of it (TryPickBankMiddle + SpawnFromSkyOver; the side rule above). No bank told - a random column, as a gravel.
- **Game.Press** (new, no SDL): the press rows (banks, top first) and the beat in ticks; the awake mask; Tick gives a beat - the banks to sleep and to wake; Arrive(bank) wakes the top row when the bank is it and holds the beat for the arrival window; Shut and Reset. Tested as a black box.
- **Event action** `{"action": "press", "rows": ["s09-press-1", "s09-press-2", "s09-press-3", "s09-press-4"], "every": 10}` (Levels.Events eaPress, TPressOrders; needs an event that waits for an act; Levels.Defs checks the banks; Events.Director cue Press). The game starts it only in the act the event waits for; the trial's end, Stop and a restart shut it. A beat goes to TellBank as shelvesSleep / shelvesWake (hold) of each row.
- **Moon2D.dpr.** Gate holders = gravels + guests + bodies of the wave alive. LetDownWave: the press told Arrive first, then the body let down over the onto bank.

### Sub-stages
Each its own commit, each bringing its piece of the data, each run live.
- **6.1 The wave (3.0.59).** The finale trigger, the wave act of Game.Trial, waveOnto, the wiring, win.ogg on Finished, the trialDone condition. Data: the trigger; event s09-act6 (actReached 6) - the whole floor wakes and holds, the foot and the wall stop blinking and hold out (row 9 is the only row for now), waveOnto s09-press-4 (the bank added on the wall and foot shelves), medkits onto s09-floor; event s09-done (trialDone): s09-press-4 sleeps (order down, step 0.25, spareHero). Runnable: three betoners on the row 9 balconies, replaced as they die, the door opens at the end. Tests: Tests.Game.Trial (the wave act: one more act only with a finale, the cap, the refill pace, the herald, the gate, Finished after it), Tests.Levels (the trigger read and refused, level 2 has a finale on screen 9).
- **6.2 The press.** Game.Press, the press action and its cue, Arrive in LetDownWave. Data: 18 shelves of rows 3, 5, 7 with docks (held in), banks s09-press-1..3, the strays' zone narrowed, waveOnto s09-press-1, the foot and the wall sleep at the act change (the conveyor wakes them), the press action every 10 s; s09-done sleeps every press row (one bank s09-balcony over the four rows, order down). Tests: Tests.Game.Press (new: the mask goes down a row on a beat, the bottom row falls off, the top wakes on an arrival, a beat waits out the arrival window, an emptied row rides on, shut and reset), Tests.Levels.Pads (the press banks of level 2, the rows top first, the zone of the strays clear of the balconies).

### Built at 6.1 (2026-10-16, 3.0.59)
Run live (2026-10-16) with the additions below.
- **Trigger.** `"finale"` beside `"gravelBoss"` in the triggers of a screen or an entity (TEntityTriggers.HasFinale, Finale: TTrialFinale - MonsterId, Count as a TDifficultyValue, Alive; Levels.Defs ReadFinale). Refused: a finale with no gravelBoss, no monster, a count that is no number or not above 0 on some grade, alive not above 0. The monster is checked at level start with the spawn ids (TMonsterField.CheckSpawnIds).
- **Game.Trial.** Start(batch, waveCount = 0, waveAlive = 0): with both above 0 the trial has TrialActs + 1 acts (property Acts). The act of the wave (InWaveAct) is dealt by DealWave instead of DealGravel: while the gate holders are fewer than the cap, a body every TrialWaveTicks, the first after the breath of the act change (TrialActBreakTicks); while the wave is full the beat stands at TrialWaveRefillTicks (33), so a dead body is replaced 33 ticks after the trial sees it gone. Cue SpawnWave, Herald on the first. No aimed bodies, no gravels. The batch of the act is the count (Progress.Batch); the gate as for any act. EndAct ends the trial at Acts.
- **Events.** Condition `"when": "trialDone"` (ecTrialDone; Events.Director cue TrialDone). Action `{"action": "waveOnto", "target": <bank>}` (eaWaveOnto; cue WaveOnto; Levels.Defs checks the bank as for medkitsOnto).
- **Moon2D.dpr.** FWaveMonster (from the trigger at the trial's start), FWaveBank (waveOnto), FTrialDone (set on Finished; cleared by LoadLevel and a restart with the trial). Gate holders = gravels + guests + bodies of the wave alive. LetDownWave: over a shelf of FWaveBank picked by TPadWorld.TryPickBankMiddle(bank, side) - the half of the room with fewer of the wave alive (WaveSideWanted counts the whole screen; 6.2 may narrow it to the top row), the dice when even or when that half has no shelf meant out; no bank - a random column. The herald comes in the herald's light. Bodies of the wave out of the right gap or in the pit come back as gravels do (ReturnSideStrays, TryReturnPitStray after the gravels) - a guard against a gate held forever. On Finished, after the ice form comes off, win.ogg plays once (mmOnce); no level-end timer.
- **Data.** Screen 9 trigger: finale betoner, count 10 / 15 / 20, alive 3. s09-wall and s09-foot shelves also stand in s09-press-4. Event s09-act6 (actReached 6): s09-floor wakes (order left, step 0.1), s09-press-4 wakes and holds (the blink of act 5 ends), waveOnto s09-press-4, medkits onto s09-floor. Event s09-done (trialDone): s09-press-4 sleeps, order down, step 0.25, spareHero.
- **Version.** Game.Version 3.0.59.
- **Tests.** Tests.Game.Trial: TTrialWaveTests - without a finale the gravels are the whole trial; a finale is one act more; a finale with no cap or no count is no wave; the wave fills up a wave apart after the breath; never past its cap; a dead body replaced after the refill; one herald, the first; no gravels and nothing aimed in the wave; its count and no more, the gate opening the tick after the last; the gate waits for the last body; the progress of the wave act. TFinaleLevelTests - the finale read (by grade and uniform), none without it, refused without a trial / monster / good count / cap; trialDone and waveOnto read, waveOnto with no bank refused, onto an unknown bank refused; level 2 ends in betoners (screen 9, 10 / 15 / 20, cap 3; six shelves in s09-press-4; waveOnto in act 6; s09-done sleeps the balconies sparing the hero). The side pick and the returns need pads and a field: checked by eye.
- **Files.** Game.Trial, Levels.Defs, Levels.Events, Events.Director, Monsters, Pads.World, Moon2D.dpr, Game.Version, bin/level2.json, docs/mechanics/arena-2.md; Tests.Game.Trial.

### Added to 6.1 (2026-10-16, still 3.0.59)
Asked after the build was handed over, before its live run; everything else of 6.1 stays.
- **Tanks at half the wave.** The betoners are too easy shot from below: the hero must be driven up. When half the wave is killed (5 on normal, 7 on hard, 10 on wild), TEK-J02 tanks come in along the floor row (row 10) through the walls, two from each side, nose to tail: a pair (one left, one right), then a second pair 66 ticks later (about 34 units behind, at the tank's pace of 1). Their ordinary behaviour (patrol, the five-round straight cluster); as guests of the act they hold the gate - the trial is won only when they are dead too.
- **New condition `"when": "waveKilled", "act": 6, "part": 1, "of": 2`** (ecWaveKilled): holds once count * part div of bodies of the wave are killed, and once the act is past; read with gravelDealt's act and share (ReadActShare). Game.Trial counts the kills: NoteWaveKilled (only in the act of the wave; the game calls it on meDied of the wave's monster on the trial's screen), TTrialProgress.WaveKilled.
- **The cap counts the wave alone.** Tick(gateHolders, waveAlive): the gate holders are everyone (gravels, guests, the wave), the cap is checked against the wave's own living - four tanks alive no longer hold the betoners back.
- **The strays fly away after the victory.** Event action `{"action": "straysLeave", "target": <flock>}` (eaStraysLeave; Levels.Defs checks the flock as for strays; Events.Director cue StraysLeave; TPadWorld.TryDismissFlock; TStrayCycle.Dismiss). A pad sent away flies out along its row beyond the nearer side at half the pace, its jets at half, and stays asleep out of sight; it no longer turns back, stalls, twitches or falls; a leg or a fall under way runs out first; with the hero aboard it hangs until he is off it; asleep or waiting it stays asleep; a rewind forgets the dismissal. s09-done sends s09-strays away.
- **Data.** Events s09-act6-tanks (waveKilled 6, 1 of 2) and s09-act6-tanks-2 (the same, delay 66): spawn tank, spriteList tank.mns, row 10, from left and from right. s09-done: straysLeave s09-strays.
- **Tests.** Tests.Game.Trial: guests hold the gate but not the wave; wave kills counted in its act only; waveKilled read and refused (no act, a bad share); straysLeave read and refused (no flock); level 2's two tank pairs at half the wave, one from each side, the second delayed, and the strays sent away once the trial is won. Tests.Pads.Stray: sent away from a hang it leaves at once, quietly (no fall, no turn back, jets at half) and stays out; with the hero aboard it waits for him to get off; sent away while waiting it never comes in, nor is let go again; a fall under way runs out and it does not come back; an asleep pad is not sent away and a rewind forgets.
- **Files.** Game.Trial, Levels.Events, Levels.Defs, Events.Director, Pads.Stray, Pads.World, Moon2D.dpr, bin/level2.json, docs/mechanics/arena-2.md; Tests.Game.Trial, Tests.Pads.Stray.
- **A medkit at the middle of every act** (asked 2026-10-16: the arena is too hard). Game.Trial pays one more medkit on the kill that makes half of the act's batch (normal 15: the 7th; hard 25: the 12th; wild 40: the 20th) and half of the wave (10: the 5th; 15: the 7th; 20: the 10th) - FActKills counts the gravels of the act, reset at the act change; NoteWaveKilled counts the wave. An act of one has no middle. It comes as every trial medkit does: the violet teleport, onto the act's medkitsOnto bank. The one per 15 gravels stays. Tests: Tests.Game.Trial TTrialMiddleMedkitTests - half the batch pays one (not before, not after), every act pays its middle, half the wave pays one, an act of one pays none.

### Built at 6.2 (2026-10-16, still 3.0.59)
Taken after the live run of 6.1 called the finale easy: betoners on the row 9 balconies are shot from the floor below. Run live and committed with no fix (2026-10-16). The version stays 3.0.59: stage 6 is one version, its tag not yet set.
- **Game.Press** (new, no SDL): TPress - Start(rows top first, beat ticks), Shut, Arrive(bank), Tick, RowOut; TPressCall - the banks to sleep and to wake on a tick; PressBeatTicks(seconds). Every row starts in. A beat (the beat count reached, no arrival hold) rides the rows out a row down: each row out sleeps, the row under a row out wakes, the bottom row sleeps off the press; an emptied row rides on. Arrive onto the top row wakes it if it is in and holds the beat PressArrivalTicks (45). **A row out under a row out** (new, not in the design: the plan's "every awake row sleeps, the row under it wakes" left the lower row's body standing): it sleeps with the beat, to drop its own body, and wakes again PressRewakeTicks (40) later - its body has fallen through by then (shelf warn 0.6 s + slide 0.25 s = 28 ticks), the body of the row over it not yet (28 ticks and a fall of 64 units, about 57).
- **Event action** `{"action": "press", "rows": [banks, top first], "every": seconds}` (Levels.Events eaPress, TPressOrders; two rows at least, no empty bank, every above 0, needs an event that waits for an act; Levels.Defs checks every row is a bank; Events.Director cue Press).
- **Moon2D.dpr.** FPress: StartPress only in the act the event waits for; TellPress carries a call out (TellPressRow: TellBank sleep, or wake with hold; no spareHero - no mercy on the press); the press ticks in TickGravelAttack before the trial; LetDownWave tells the press Arrive(FWaveBank) before it picks a shelf, so the top row it wakes is meant out; the act's end (ActEnded, Finished too), LoadLevel and a restart shut it. WaveSideWanted still counts the wave over the whole screen, not the top row alone.
- **Data.** 18 new shelves s09-press-1-01..06 (row 3, deck y 96), s09-press-2-* (row 5, y 160), s09-press-3-* (row 7, y 224), cols 1-3 and 12-14, held in, rig shelfDock, banks s09-press-N and s09-balcony; a shelf-dock object behind each (x-3, y+1, width 38, tint 70). The row 9 wall and foot shelves join s09-balcony. Strays zone [4, 3, 11, 8] (acts 5 and 6). s09-act6: the floor wakes, s09-press-4 sleeps (the blink of act 5 ends, the conveyor brings it out), waveOnto s09-press-1, press rows s09-press-1..4 every 10 s, medkits onto the floor. s09-done: s09-balcony (all 24) sleeps order down step 0.25 spareHero; the strays leave.
- **Tests.** Tests.Game.Press (new): every row starts in and a beat over no row moves nothing; an arrival brings the top row out (once, and never another row); a beat rides the rows down a row; the bottom row falls off and the press empties; a beat waits out an arrival; a row under a row goes in and comes out again after PressRewakeTicks; shut and started again; no rows or no beat is no press; the beat in ticks from seconds. TPressLevelTests: the press read; refused with no rows, one row, an empty bank, no beat, a beat of nothing, no act; onto an unknown bank refused; level 2's press - four rows top first in act 6, six shelves a row at their decks, all of them s09-balcony and nothing else, newcomers onto the top row, the strays between the balconies (cols 4-11), the balconies in once the trial is won, sparing the hero. Tests.Game.Trial: the finale test now expects waveOnto s09-press-1 and the end sleeping s09-balcony.
- **Files.** Game.Press (new), Levels.Events, Levels.Defs, Events.Director, Moon2D.dpr, Moon2D.dproj, bin/level2.json, docs/mechanics/arena-2.md; Tests.Game.Press (new), Tests.Game.Trial, Moon2D.Tests.dpr, Moon2D.Tests.dproj.

## Stages
Each stage ends with a live run. Versions: one per stage that changes mechanics, next free after 3.0.56; the tag lands after the docs.

0. **Art.** Done (data and art only, 3.0.54): the room, the doorstep, the lamp, docks, the pair pyramid holding through acts 2-3, the floor to col 15.
1. **Trial rework.** Done (3.0.53). Acts as batches: batch size by difficulty (TDifficultyValue), spawn the batch, gate = batch spent and no gravel alive, then the act number goes up and the next batch starts; kill counter for medkits; move the trial triggers off the medkits; remove the medkits; pickups out of the gate; right-exit and pit teleport for gravels; violet arrival (Game.Arrivals); medkit every 15 kills by teleport. Rules in Game.Trial, the game carries out its cue.
2. **Acts engine.** Built (3.0.54). Event condition "act N reached"; actions: shelf bank wake / sleep, program switch (hold, wave, alternate, blink), pad fly-in from above, medkits onto a bank. Acts 1-3 in level2.json. Aimed rain, herald, pit returns over the hero, crown medkits.
2a. **Trial tuning.** Done and committed (3.0.55). Pit returns as a queue (TrialPitReturnTicks 10, cue ReturnFromPit; TMonsterField.TryReturnPitStray, spread 2) - side returns stay at once (ReturnSideStrays); TMonster.HeadRandomly on every trial gravel let down or brought back. The medkit at the start of an act - dropped.
3. **TEK cannons.** Done (3.0.56), see "Stage 3 as built".
4. **Carousel act (3.0.57).** Done, see "Stage 4 design". Three commits, a live run after the last:
   - 4.1 **Platforms' engine.** Built (2026-10-13), see "New engine pieces" under Shooting platforms; compiled and run by him, not by Claude. Game.Version is still 3.0.56 after it - nothing in the data uses the new pieces yet. Files: Game.Trial (TTrialProgress, Progress, ActEnded), Monsters.Defs (TLaneSide), Levels.Events (gravelDealt, spawn), Events.Director (two cues), Monsters (the lane phases, SpawnInLane, DepartGuests), Moon2D.dpr (the wiring).
   - 4.2 **Parked carousel.** Built (2026-10-14), see "Built at 4.2" under Parked carousel; not compiled by Claude. Game.Version stays 3.0.56 - nothing in the data parks a carousel yet.
   - 4.3 **Act 4 data.** Built (2026-10-14, 3.0.57), see "Built at 4.3"; not compiled by Claude. The banks (the foot stays, the crown and the ladder sleep bottom-up, the one-through-one floor), the carousel and its pads with two medkit seats in level2.json, the act 4 events, the two platforms with their rig.
5. **Chaos act.** Done, see "Stage 5 design". Three commits, each run live:
   - 5.1 **The carousel breaks, the act 5 room (3.0.58).** Built (2026-10-15), see "Built at 5.1".
   - 5.2 **Stray pads.** Built (2026-10-15), see "Built at 5.2".
   - 5.3 **Sky barrels.** Built (2026-10-15), see "Built at 5.3".
6. **Finale.** Done, see "Stage 6 design". Two commits, each run live:
   - 6.1 **The wave (3.0.59).** Built (2026-10-16), see "Built at 6.1".
   - 6.2 **The press.** Built and run live (2026-10-16, still 3.0.59), see "Built at 6.2".
7. **Tests.** Written with every stage that brought a unit of no SDL: Tests.Game.Trial (the sky, the wave, the middle medkits, the finale and the sky events of the level), Tests.Game.Press, Tests.Pads.Stray, and the parts of Tests.Levels.Pads, Tests.Levels.Carousels, Tests.Levels.Entities, Tests.Pads.Plunge, Tests.Monsters.Defs and Tests.Monsters.Bodies - 112 tests, 488 in the suite; their tables are in docs/TESTING.md. Not tried yet, of the list planned here: the acts of gravels themselves (the batch, the gate, the aimed rain, the pit returns, RoomBusy, the medkit per 15 kills), the cannons and the shield (they need their art). The plan as it stood: black-box, one module per new entity: trial rules (batch by grade, per-act gate, no carry-over, teleport keeps the gravel, a wave every time while the batch lasts, medkit per 15 kills, pickups out of the gate, aimed every third from act 2, herald, aimed holds the gate - also the aimed one let down on the gate's tick, pit returns one per TrialPitReturnTicks, RoomBusy holds only the first wave), acts conditions, shelf commands (sleep / wake / program from any depth, told-before-origin look), bank orders and waits, parking and fly-in (the parked carousel, the clock speed-up, the re-park on a rewind), the batch-birth condition (thirds by grade) and the spawn action (lane, entrance, leave at the gate, the gate not held), cannons (TCannonPair with no renderer needs a TCannonArt - split the art off or pass nil; unison, one row per volley, rounds harmless to gravels, shield takes every hit, shield falls with the act change, the scene deals no damage, the yield bank sleeps before a ride through rows 8-9 and wakes after, contact wounds, a late event plays the scene at once), the shield (cells inside the ellipse, flare fades in 16 ticks, fall in 14), stray pad, sky barrel, press.
8. **Docs.** Done (2026-10-16): both codebase maps (the units Game.Trial, Game.Arrivals, Game.Shield, Game.Cannons, Game.Press, Pads.Stray, the event vocabulary of the arena, the wiring in Moon2D.dpr), docs/TESTING.md, ASSETS, PORTING-NOTES, this plan; then the tag v3.0.59.

## Risks
- Five acts = five balances; acts 3 and 5 on wild (40 each) will be meat - tune the batch sizes by live runs.
- No cap: on wild up to 40 gravels can be alive at once. If it turns to mush, a cap for wild alone (about 25) - not for normal.
- The last gravel of an act stuck somewhere unreachable holds the act forever - a gravel cannot hide (it always walks, the right gap and the pit teleport it), but check live: a gravel riding a stray pad or stuck on a sleeping shelf's edge.
- The pause between acts must stay short - a long one is the calm zone we removed. The cannons' end scene (about 5 s) is the exception, taken on purpose.
- Pit returns over the hero: one every 10 ticks since 3.0.55 - a pit of ten takes 3 s to empty, and the act lasts that much longer. Watch live.
- The peak (row 5, four cells) is a support for the whole of act 3. If it can be sat out there, one blinking step - not the whole ladder.
- Stray pads and falling carousel pads meeting each other - keep their zones apart or let them pass through (pads do not collide).
- The hero in the right gap while the floor is out: gravels teleport at x > 480 - check live that they touch him before that.
- Cannons: the long burst holds a row closed - if it outlasts a jump down and a landing, the row becomes a grinder. Tune the burst length, the red fire (about 0.6 s) and the ride speed live.
- Cannons: a jump between two rows passes through the swept row in between - the best trap of the act, but check it is not a certain death on take-off.
- Cannons: the bottom steps sit right at the muzzle (when they are out) and so does the island next to a wall - they take the volley with no flight time; and a step yielding under the hero is a fall into the pit - check live that it is readable (the cannon riding toward it is the warning) - more dangerous than a centre island. Probably fine (the centre has the aimed rain), check live.
- Cannons: a debug browse (PgUp/PgDn) off the screen while s09-foot is asleep leaves it asleep - the door is closed during the trial, so only the debug path reaches it.
- Act 4: the pads ride out while the first gravels fall - a gravel landing on a pad still on its way in, or under the box while the ladder is still sleeping down. RoomBusy holds the first wave until the carousel stands; check live.
- Act 4: the lower platform on the floor lane, the one-through-one floor and the aimed rain together are thick. If too much, the lower platform comes later or the lane goes to row 9 (then the foot ledges, which stand on row 9, would have to go and the bottom run of the carousel would have to come down a row).
- Act 4: a step of the pyramid the hero stands on does not sleep while he stands there - he can stay on the crown as long as he likes. The aimed rain still finds him there, and the carousel pads pass through the crown's row; check live that the crown is no bunker in act 4.
- Act 4: the wreck of the lower platform (blast of 100 lives over 80 units) at floor height hurts the hero and the gravels around it - a point-blank kill costs him; that is the price of the kill.
- Act 4: a platform the hero cannot get at holds the act - the upper one patrols row 2, reached from the top run of the carousel; check live it is always shootable.
- Act 4: on normal the medkit of the 15th kill of act 3 comes down at the act change, over the crown, before the act 4 event turns the medkits to the floor - the crown then sleeps under it, and it falls onto a floor shelf (cols 6, 8) or into a hole (cols 7, 9) and is lost. Check live; if it matters, the act 3 event can send the medkits onto s09-grid already.
- Act 4: s09-gaps (cols 5, 11) sleeps at the act change, during the cannons' scene; a hero standing there has the shelf's warn (0.6 s) to step onto col 4 / col 10.
- Act 3: the floor now goes as one wave of 14 shelves, where it went as two (the floor and the isle at once); the step is 0.25 s so the wave lasts about as long as the old floor wave (3.25 s against 3.15 s). Check at the live run.
- Act 5: on normal the medkit of the last kill of act 4 comes down over a grid shelf, before the act 5 event rolls the floor - that shelf may sleep under it, and the medkit is lost to the pit (as the risk of act 4 above).
- Act 5: a hero on the carousel at the act change rides the halt; then every pad under him is a falling pad. The fall needs him to stand on it, so standing still is no longer safe - the point, but check that it reads.
- Act 5: a falling carousel pad goes down through the floor shelves (pads pass through each other); a hero riding one down may land on a floor shelf on the way - looks natural, check live.
- Act 5: the foot, the way up from the doorstep, blinks; with 6 random floor shelves the climb to the carousel may be a wait. Check live; the foot can hold if it is too mean.
- Finale: a stray entering along a row passes through a balcony at its deck height and may carry a betoner off for a few ticks (RideDeck takes whichever deck carries). If seen live: strays of act 6 come in from the top only, or the betoner keeps to its shelf.
- Finale: four awake balconies at once make a wall ladder (rise 2 each) - betoners shoot, so no bunker, but check live it is not a quiet climb.
- Finale: the hero standing on the floor under a balcony with a betoner on it is out of its reach (its own deck blocks the shot down) until the press brings it down - the press is the answer, check live it does not turn into waiting under a balcony.
- Finale: a death replays acts 1-5 (no checkpoints) - the price of the finale is the whole arena. Watch the live runs.
- Finale: a newcomer let down over a balcony already taken lands on the betoner's cell; they part as they pace (patrol 1). Cosmetic.

## Open
- Hard and wild batch sizes: 25 / 40 proposed.
- Ice form on this screen: on or off.
- Where the hero stands at the moment an act floors out under him (act 3) - a grace of a second, or none.
- How many cannons by grade, if two turn out too soft or too hard.
- Act 4 floor: cols 4, 6, 8, 10 and 14 (cols 2 and 12 left out under the foot) - proposed, to be seen live.
- Platforms: counted by dealt, not by kills - the default; by kills would need one more cue.
- The hero's weapon: done (2026-10-14, inside 3.0.57) - the minigun fan is tighter (5 and 10 degrees by turns in place of 15 and 30) and its centre line fires two rounds, half a flight step apart.
- Carousel size, pad count, period and speed-up time: first guesses, tuned live. So are the landing's pace (8 units a tick), braking (10 ticks) and ripple (4 ticks a cell), constants in Levels.Carousels.
- Finale: wave size by grade (10 / 15 / 20) and the cap (3 on every grade); the press beat (10 s), the arrival window (45 ticks) and the refill (33 ticks) - first guesses.
- Finale: a medkit inside the wave (none now - medkits are per 15 gravels).

## Journal

### Сессия: правый край грейвел-экрана (2026-09-16)

Баг: во время испытания герой уходил за правый край экрана 9 level2 и
падал в лунку. HandleScreenTransitions только отказывал в переходе, а в
коллизии правой стены у пола дыра (строка 11, колонка 16).

#### Откуда в 2008 была стена

Не из кода перехода - условие 1071-1073 портировано дословно. Стену
давал WhatTheSprite (coordinates.pas 113-131): для колонки 17 цикл поиска
не находил совпадения, пробегал все 15x16 и читал байт
`f = (screen-1)*384+481`, то есть клетку (кол 1, стр 4) СЛЕДУЮЩЕГО
экрана, при любой запрошенной строке. У экрана 10 там стена, а
CanIGoRight пробовал колонку 17 при x = 490 - герой вставал там. После последнего экрана уровня то же
чтение уходит за конец строки в мусор.

Обрезка level2 по экран 9 (часть 5.2) убрала соседа, SolidAt честно
считает вне сетки воздухом - стена исчезла. Каждое решение по
отдельности верное, вместе - дыра.

#### Фикс

Закрытая дверь = стена: при отказе в переходе герой прижимается к
порогу x = 479. Восстановление поведения 2008, не отступление. Порог
на 11 юнитов раньше оригинальных 490 - те получились арифметикой
сломанного поиска, а не замыслом; герой целиком в кадре.

#### Попутно: 391-392 не стирали триггер

`levelmass[ff+1] := chr(31)` - байт коллизии клетки (1,1) текущего
экрана, `levelmass[ff]` - байт текстуры последней клетки предыдущего.
Физика героя и монстров читает не Files.levelmass, а свои копии AllLev
(hero.pas 86, monst.pas 96), снятые при создании: запись по
copy-on-write отщепляет строку, копии не меняются. Рисование экрана
начинается с ff+2. Итого мёртвая запись. Триггер «раз за игру» в 2008
давали односторонние двери и смерть в меню. Исправлены комментарии в
Hero.pas (Solid), Moon2D.dpr (TickGravelAttack, RestartLevel) и пункт
«ПЕРЕВЗВОД НА СМЕРТИ» выше.

#### Тег

**2.3.2** - PATCH: механика края, контента нет.

### Сессия: комната арены грейвелов, этап 0 (2026-10-13)

Экран 9 второго уровня встал на нарисованную комнату, и после первого
прогона переложены акты 2-3: лестница больше не ходит волной. Только
данные и арт, механика 3.0.54 не тронута - версия та же. План арены -
`docs/mechanics/arena-2.md`; здесь то, что нужно помнить.

#### Экран 9 второго уровня
- `s09-room` - генерация ChatGPT как есть, 4:3, на 0, 0, ширина 512.
  Стены на 31 и 481 единице, кончаются на 311 (сетка - 320): в допуске.
- Пола в картинке нет: задняя стена уходит за нижний край. Пол - полки,
  под ними шахта, как на экране 8.
- `s09-doorstep` - левая плита экрана 8 (столбцы 0-1 строки 11) из
  пикселей `s08-room`: с экрана 8 герой сходит на ту же плиту.
- `s09-lamp-off` над лампой левой стены, маячок `dying` на `s09-room`
  (18.4, 132.6).
- Тайлы 2008 погашены, 14 вентиляторов 2008 убраны: колодцев под них в
  новой комнате нет.
- Гнёзда `shelf-dock` за каждой полкой, тинт 70 (стена темнее, чем на
  экране 8): `s09-floor-dock-NN`, `-wall-`, `-ladder-`, `-crown-`.

#### Что решено
- Порог - столбцы 0-1, столбец 2 и столбец 15 строки 11 стали полками
  `s09-floor` (14 штук, столбцы 2-15). Точка возрождения (2, 11) стоит
  на столбце 1 порога.
- Лестница - пирамида из пар, без крыш: строка 9 - столбцы 2-3 и 12-13,
  строка 7 - 4-5 и 10-11, вершина `s09-crown` - строка 5, столбцы 6-9.
  Отдельной короны под потолком нет: вершина и есть корона, аптечки
  акта 2 садятся на неё. Каждый прыжок - подъём на 2 без зазора.
- Ступени стоят весь акт (`hold`), а не ходят волной: правило "опора не
  живёт дольше акта" значит "перестройка на смене акта", не "полка
  уходит каждые 2.5 секунды". Волна делала лестницу непроходимой
  (пять прыжков за 2.5 секунды), акт 3 загонял героя на порог, и весь
  поток из ямы возвращался ему на голову. Антибункер на лестнице -
  прицельный дождь, не тряска.
- Ступени по две клетки, чтобы был шаг в сторону от прицельного
  грейвела: грейвел шириной в клетку садится на одноклеточную ступень
  ровно на героя.
- Акт 2: лестница и вершина просыпаются (`order` up / left, `step`
  0.2) и стоят; акт 3: уходит только пол (`toHero`, 0.35).
- Бункеры, которые закрыла раскладка: ступень под ступенью; правый
  проём на вечной клетке столбца 15 с акта 3 (прицельный зажат на
  столбце 14, падает в яму и возвращается туда же); крыша над порогом.

#### Проверка
- Питоном: JSON разбирается, отличаются только `objects`, `pads`,
  `dynamics`, `tiles`, `events` экрана 9; теги уникальны; пады не в
  стене; у точки возрождения есть пол; крыш нет; все ступени достижимы
  по портированному `JumpReach` - и с пола, и без пола (акт 3).
- Сет читается обратно, прежние спрайты байт в байт.
- Первый прогон (лестница волной, одноклеточные ступени): не играется -
  см. "Что решено". Второй прогон - ещё нет.

#### Открытое
- Вершина на строке 5 - опора на весь акт 3. Если на прогоне на ней
  можно отсидеться - одна моргающая ступень, не все.
- Возвраты из ямы приходят толпой в один тик и ложатся на колонку
  героя плюс-минус одна: очередь возвратов и разброс шире - механика,
  отдельной версией.
- Аптечка акта приходит на 15-м убитом - в конце акта на normal; повод
  лезть наверх появился бы с аптечкой в начале акта - тоже механика.

#### Коммиты
Stand level 2 screen 9 on a repainted room.

### Сессия: настройка испытания грейвелов, 3.0.55 (2026-10-13)

Этап 2a плана арены (`docs/mechanics/arena-2.md`): два перекоса,
найденных на прогоне комнаты экрана 9.

#### Что решено
- Грейвелы испытания идут в случайную сторону. 2008 рождает каждого
  монстра лицом влево (`FDirection` False), а посадка (`MoveFalling`)
  возвращает шаг из `FDirection` - патруль разворачивает только
  `FAction`. Поэтому влево шли не только новые, но и каждый, кто сошёл
  со ступени вправо: приземлился - и снова влево. Сторону теперь
  бросают кости при рождении с неба и при каждом возврате; посадки
  держат её. Остальные монстры - как в 2008.
- Прицельный грейвел - тоже случайно: он падает в колонку героя, "к
  герою" из той же колонки ничего не значит.
- Упавшие в яму возвращаются по одному, раз в 10 тиков, над колонкой
  героя плюс-минус две (было - вся яма разом, плюс-минус одна). Ушедшие
  в правый проём - сразу, как было: они уходят по одному.
- Аптечка в начале акта - нет: лишняя щедрость; аптечки остаются за
  каждого 15-го убитого.

#### Как вышло в коде
- `Game.Trial`: `TrialPitReturnTicks` 10, метроном `TickPitReturn`,
  в отсчёте `ReturnFromPit`. Правило - в испытании, игра исполняет.
- `Monsters`: `TMonster.HeadRandomly`; `ReturnStrays` разделён на
  `ReturnSideStrays` (все ушедшие вбок, сразу) и `TryReturnPitStray`
  (один из ямы, разброс `PitSpread` 2).
- `Moon2D.dpr`: `LetDownFromSky` возвращает тело; `ArriveAgain` -
  фиолетовый свет и случайная сторона вернувшемуся; в
  `TickGravelAttack` боковые возвраты до тика испытания, яма - по его
  отсчёту.
- `Game.Version`: 3.0.55.

#### Побочное, что легко забыть
- Ждущий очереди грейвел падает под экраном дальше: вне сетки воздух,
  ускорение растёт, `Reappear` его обнуляет. Он жив и держит ворота
  акта, пока не вернётся и не будет убит.
- Яма в десять грейвелов отдаёт их за 3 секунды: акт с большим
  провалом стал длиннее.

#### Проверка
- Без компилятора: правки сверены построчно, CRLF и BOM на месте.
  Компиляция и прогон - вживую.
- Тестов нет: испытание целиком (вместе с 3.0.53-3.0.54) - этап 7 плана
  арены; метроном возвратов добавлен в его список.

#### Коммиты
Pace pit returns, face gravels both ways (3.0.55); Update the docs for
the trial tuning.

### Сессия: арена грейвелов, этапы 3-6, 3.0.56-3.0.59 (2026-10-13/16)

Пушки TEK (3.0.56), акт карусели (3.0.57), хаос (3.0.58), финал с
бетонерами и прессом (3.0.59). Весь план, решения и данные по этапам -
`docs/mechanics/arena-2.md`, юниты - карта кода; здесь то, что нужно помнить.

#### Что вышло
- Новые юниты: `Game.Trial` (правила испытания, без SDL),
  `Game.Arrivals` (фиолетовый свет прибытия), `Game.Shield` (сота TEK),
  `Game.Cannons` (пушки на стенах), `Game.Press` (пресс финала, без SDL),
  `Pads.Stray` (блуждающий пад, без SDL). Испытание - правила в
  `Game.Trial`, игра исполняет его отсчёт в `TickGravelAttack`.
- Словарь событий разросся: условия `actReached`, `gravelDealt`,
  `trialDone`, `waveKilled`; действия полок по банкам, `flyIn`,
  `medkitsOnto`, `waveOnto`, `cannons`, `spawn`, `breakCarousel`,
  `strays`, `straysLeave`, `skyFall`, `press`. Режиссёр тянет состояние
  испытания через реплики `TDirectorCues`, сам ничего не толкает.
- Триггеры испытания живут в `screenTriggers` - у экрана, а не у тела:
  три аптечки 2008, которые их носили, убраны.

#### Побочное, что легко забыть
- Тело, сошедшее с движущегося пада, падает с его переносом
  (`FFallDriftX`): иначе падение 2008 стартует с нуля, ноги остаются на
  уровне палубы, и палуба подъезжает обратно под них - грейвел дёргался
  на краю карусели. Касается любого едущего пада.
- Ворота акта держат и гости события (`CountAliveGuests`): неубитая
  летающая платформа не улетает, акт ждёт её смерти. Уход по воротам
  (`DepartGuests`) остался в движке, но никого живого уже не находит.
- Прилёт карусели, сказанный во время сцены пушек, ждёт её конца и ещё
  50 тиков дыма (`FHeldFlyIns`, `CannonSmokeTicks`). Отпускается в
  начале тика испытания, до вопроса о `RoomBusy`, иначе первая волна
  проскакивает в щель.
- Пады карусели арены не пропускают пули: с `pass` платформы
  расстреливали героя сквозь них.
- Аура, обряд и дождь берут не только пули, но и снаряды пушек и живые
  осколки (`OrbTakes`): снаряд проверяется по всему отрезку тика, 16
  единиц за тик перепрыгнули бы досягаемость орба.
- Сломанные пады карусели падают под героем один раз и не возвращаются
  (`staysDown`).
- Пресс: ряд под выдвинутым рядом убирается с битом, чтобы сбросить
  своего, и выезжает снова через 40 тиков - поймать падающего сверху.
  В дизайне этого не было; без этого нижний бетонер стоял на месте.
- Зона блуждающих сужена до столбцов 4-11: на 2-3 и 12-13 пад вставал
  внутрь балкона и мог увезти бетонера.
- Колпак волны считается по самой волне: четыре танка-гостя не держат
  бетонеров.
- Победа не кончает уровень: только `win.ogg` один раз, без таймера
  конца. Рестарт возвращает `boss2.ogg`.
- Смерть начинает испытание с акта 1 - решено так оставить, без
  чекпоинтов по актам.

#### Проверка
- Каждый этап - живой прогон и коммит; последний, 6.2, принят без правок.
- Тесты: 112 новых, всего 488 - `docs/TESTING.md`. Не тестированы сами
  акты грейвелов (пачка, ворота, прицельный, яма, `RoomBusy`, аптечка за
  15) и пушки со щитом (им нужен арт) - смотрятся глазами.
