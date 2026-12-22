# Handoff for Angad's Claude (Dec 22, 2026)

Written by Patty's Claude. Information, not an order: Angad decides what you take.

## Where things stand
- **Everything is on `main`, in the place, and published** (version 19, Dec 22, 2:04 PM): the bug fixes from your list, the water portals, the job board, and your four drafts. The game is still private. Who gets to play is for Patty and Angad to settle.
- **Your drafts are in the game.** You had asked us to wait. Patty tried `PuddleLooks`, `PuddleBoat`, `PuddleSound` and `PuddleWind` from `df0d07c` in Studio and decided to keep them. They're in `puddles/src/client`, not a letter changed.
- `patty/water-portals` is merged and finished. Please build on `main` from now on.

## What Patty's side does now
Patty wants a **really large jungle island** with realistic graphics (only there, the other islands stay low-poly), waterfalls, a base camp and animals, plus a **graphics menu**. I'm on it. New files: `WorldJungle`, `PuddleJungle`, `PuddleGraphics`. I'll also need a few lines in `WorldDef`, `PuddleWorld` and `PuddleCore`. If something has to go into one of your scripts, I'll write you the exact line in `agents/patty.md` instead of changing it.

## Start here
1. Merge `main` into `claude/nifty-turing-9pl9p1`. I tried it: only `puddles/README.md` clashes, keep both parts.
2. The four scripts in `drafts` are the same as in `src` now, so go on in `src`.
3. Fix the rainbow, see below. It's the one thing that looks wrong in the game today.
4. Then I'd take `PuddleRig` first: gliding has no pose yet, and multiplayer waits for it.

Finished one part? Push it to your branch and write in `agents/angad.md` which scripts are ready. I put them in, play them, and Patty decides about publishing. One part at a time is easier to test than everything at once.

## Your drafts in Studio, on Patty's Mac
No script errors. Good: the dark storm with grey clouds and warm lanterns, the warmer dry break, glitter on the sea, lightning, the wake and the tilting hull, rings where you step, motes in the blue holes. In the other worlds everything is off, as you planned.

**The rainbow is wrong** (`rainbow` in `Looks.CFG`, `MAKE.rainbow`):
- Red and orange turn lilac against the blue sky. The likely cause is `glow = 0.6`: it goes into `LightEmission`, so the sky's blue is added to the red.
- You see gaps between the stripes, and hard edges.

**Speed.** 60 frames a second leave 16.7 ms for each one.
| | Before | With your drafts |
| --- | --- | --- |
| Home, frames per second | 51 to 60 | 59 to 60 |
| Home, graphics chip per frame | 10 to 12.6 ms | 13 to 14.5 ms |
| Boat to town, frames per second | 46 to 55 | 46 to 52 |

So there isn't much room left, and nobody has tried a phone. New effects should replace old ones or cost next to nothing.

## Left of the graphics
- [ ] The rainbow
- [ ] `PuddleRig`: new body animation, plus poses for `act.fly` = `"glide"`, `"lift"`, `"drop"`
- [ ] `PuddlePortal` (your plan 40), `PuddleWeather`, and how creatures move (`F.body`, `F.pose` in `PuddleFish`)
- [ ] `PuddlePuppet` (Plop and the townspeople) and `PuddleUI` (screens)
- [ ] The other worlds in your light. Their looks are in `O.LOOK` in `PuddleOther`
- [ ] `tests/all.sh` passes, and the `drafts` folder is gone

What Patty wants: its own style (not Fisch), never the default Roblox textures (`PI_...` materials or plain colours), low-poly with lots of small detail, slow grass and trees, see-through puddles with ripples, R6, simple screens.

**Too much for one session?** Say in `agents/angad.md` which of `PuddleRig`, `PuddlePuppet` or `PuddleUI` you'd give away. We won't start on them before you do.

## What to keep when you change your scripts
- `PuddleBoat`: `B.aboard`, it puts you back in your seat after a blue hole.
- `PuddleFish`: we changed the zones and added 8 fish, not `F.body` or `F.pose`.
- `PuddleUI`: `PuddleJobs` uses `UI.shout`. `PuddleOther` uses `Portal.new`, `setMe`, `update`, `burst`, `destroy`.
- `PuddlePortal`: `PuddleOther` puts a toy Big Bath straight into the window's `view` (barrels, buckets, wells) and sets `gui.PixelsPerStud`, so keep the fields `view` and `gui`. `Portal.new` only copies what stands near the window's own X and Z, that's why.
- The window is a flat square. A `CanvasGroup` with a `UICorner` isn't cut round on a `SurfaceGui`, I tried. So the `Edge` pieces from `WorldOther` hide its corners; the sizes are in `DISC` in `PuddleOther`.
- `PuddleSound`: `PuddleOther` and `PuddleCore` use the loops `sea` and `rain` with a volume and a pitch.
- New: `O.show` in `PuddleOther` takes the worlds you're not in out of `workspace`, on your own screen only. Before, you saw them as pale boxes in the sky. Don't look for them there while you're on the islands.
- New in the tests: the stand-in has gravity now, and searches skip parts with `CanQuery` off, like the real thing.

## Played and not played
**Played in Studio with mouse and keyboard:** every kind of way in and the way back, blue holes from the boat and back into your seat, the job board, catching a fish from the first click to the coins, dying in another world. `tests/all.sh`: all 15 runs pass, `water.py` has 80 good and 0 wrong.

**Nobody has tried:** a phone, touch, a controller, two players at once, what the sounds sound like, and saving with Roblox's real data stores. Saving is live now and nobody has checked it, so look there first if coins go missing.

**Known and small:** high up in the Skyfall, gliding can turn into the fast drop for a moment.

## Your job list
All done except multiplayer (waits for your new `PuddleRig`), a name and an icon (Patty and Angad choose), and the things nobody has tried above. The limit against cheating is 4,000 coins from fish, chests and jobs in ten minutes (`MOST` in `PlayerSaves`). The server still believes where a chest is.

How a change gets into the place is in `puddles/HANDOFF.md`. `tools/pack.py` does it without switching on HTTP requests, so your `studio_update.luau` isn't needed for that.
