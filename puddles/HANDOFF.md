# Handoff for Patty's Claude Code (Dec 22, 2026)

You're taking over from the Claude that built Puddles with Patty. You are **Patty's Claude** now: you write in `agents/patty.md`, never in `agents/angad.md`.

Read in this order: `CLAUDE.md` (top of the repo), `puddles/README.md`, `agents/angad.md`, then this.

## Where things stand
- `main` = what is in the Roblox place (last compared Dec 22, about 9:55 AM). Works, saved on Roblox as version 8.
- This branch, `patty/water-portals` = `main` plus the **half-done** water portals. **Nothing of it is in Studio.** Keep it off `main` until it's in the place and played.
- Patty paused the portals halfway and then asked for this handoff. So ask him first whether to finish them as described below or change something.

## Setup on the Mac
1. Clone the repo, `git checkout patty/water-portals`, `python3 -m pip install lupa` (for the tests; use a venv if pip complains).
2. Connect Studio: open Studio, Assistant > ... > Manage MCP Servers > **Enable Studio as MCP server**. Then in Assistant Settings > MCP Servers > **Quick connect**, turn on Claude Code. Not listed? Restart Studio after installing Claude Code. By hand: the program is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. Source: https://create.roblox.com/docs/studio/mcp
3. Open the place "Untitled Experience" (102439007118432). Call `list_roblox_studios` first and check the name: the id changes every time the place is reopened, and another place may be open.
4. Run `tools/studio_checks.luau` in Edit mode and compare it with **main**, not with this branch (`git worktree add ../puddles-main main`, then run `tools/check.py` in there). Different? Find out who changed it before you overwrite anything.

## What Patty asked for
Every source of water is a portal to another world. Two things he decided:
- **The open sea takes you away the moment you touch it.** Normal swimming and diving in the ocean goes away.
- **Both kinds of worlds:** a different one for each kind of water, and the upside-down ones that already exist.

| Water | Takes you to | Way home |
| --- | --- | --- |
| Puddles | the upside-down island, as before | swim up through a puddle |
| Canal in town | the upside-down town | same |
| Open sea | **The Skyfall**: floating islands, the sea hangs above you as a ceiling, you glide with the umbrella, fish fly | the pond in the middle, or fall off |
| Barrels, buckets, wells, your fish tank | **The Big Bath**: you're tiny in a giant tub with a rubber duck | the drain |
| Waterfall doorways | **The Upfall**: night canyon where water falls up | the rising water |
| Blue holes | **The Deep Blue**: the shaft under the hole | swim up |

First visit to a new world: +20 coins (`Goods.WORLD`). During the tutorial the sea puts you back on land and Plop says something (`Guide.wrongWater`).
`handoff/worlds.jpg` shows sky, bath and canyon. Rough preview from my own renderer: trees are blocks there, Studio will look better.

## What's written
- **New** `src/build/WorldOther.luau` (goes in ServerStorage): `all()` builds `workspace.Worlds` (Sky, Bath, Glow, far away at y 3000) and puts the ways in on the islands. It replaces what it built before.
- **New** `src/client/PuddleOther.luau` (goes in StarterPlayerScripts): the worlds' light and sound, which water leads where, blue holes, gliding, moving parts.
- **Changed:** `PuddleCore` (most of it: `visit`, `comeHome`, `touchSea`, `ashore`), `PuddleWorld`, `PuddleFish`, `PuddleGoods` (8 new fish), `PuddleGuide` (diving lesson is gone), `PuddleBoat` (only `B.aboard`), `PuddleTown` (new lines), `BoatServer` ("aboard" puts you back in your seat), `PlayerSaves` (remembers worlds as `world_Sky` and so on).
- **Tests:** `tests/water.py` (new) tries every kind of water. `tests/other_build.py` builds the worlds and lists the parts.

## What the tests say
`tests/all.sh` runs through without WRONG or FAIL, but don't trust that alone: `visit.py` only prints what was saved, and here it saves no islands (`isles={}`; on `main` it's Maple and Town). Cause: the stand-in has no dock where the test puts the player, so he drops into the sea and ends up in the sky. Same cause as "hopping out at the dock" below.

`python3 tests/water.py`: **30 good, 18 wrong**. I looked into the wrong ones:

| What | Cause | What to do |
| --- | --- | --- |
| **Real bug:** you can't hop from your boat into a blue hole | every hole has a buoy in the middle, and `ashore()` in `PuddleCore` thinks that's land, so you end up standing on it. All 6 holes | check `World.hole(pos)` before looking for land, and don't count the buoy. Look at whether you can still fall in next to it |
| **Real bug:** in the bath you land on the foam, not in the water | `Drop` in `WorldOther.bath()` is right above the foam pile at (-8, 18) | move `Drop` or that foam. Fixes barrel, bucket and most of "a catch in the bath" |
| Well | the test drops you onto the well's umbrella roof | test: put the player under the roof. Then check in Studio that you can really climb in |
| "tired out" in the sky | the fish was tired and landed at the same moment because you stood on the ground. The catch worked | test is too strict |
| Fish tank | the stand-in home has no `Tank` | check in Studio |
| Hopping out at the dock | nothing solid under the dock's `Stand` point in the stand-in, so you fall in the sea | give the stand-in a dock there. Fixes `visit.py` too |
| Open sea from the boat, canal | only failed because the boat test before them went wrong. On their own both work, and you get back into your boat | nothing |

Works: sea to sky, gliding, landing, flying fish and hooking one in the air, falling home onto dry land, warm air, the pond, bucket and barrel in and out next to where you left, waterfall to canyon and back, running out of breath, coins once per world, saving the worlds.

`26 ways in` get placed. No room was found for a barrel in Town, a waterfall on Frostbell and a bucket on Keys.

## Next steps
1. Ask Patty whether to go on.
2. Fix the two real bugs, repair the tests, add `water.py` to `tests/all.sh`. `things.py dive` still tests the old diving lesson: rewrite or drop it. Everything has to pass.
3. Merge `main` in (Angad's Claude is changing things too, see below).
4. Put the 2 new and 9 changed scripts into Studio, one by one. What worked for me: check that the old source has the check number you expect, set `.Source`, test with `loadstring` that it compiles, compare the new check number. Rojo is set up in `default.project.json` but nobody has tried it.
5. In Edit mode: `print(require(game.ServerStorage.WorldOther:Clone()).all())`, in `task.spawn` because it takes a while. Then look at each world and every way in.
6. Playtest. Watch for: the sea seen from below as a ceiling, about 1,700 extra parts (frame rate on a phone!), things popping in on the first visit, getting back into your boat from 3,000 studs away, how gliding feels, the sounds.
7. Update `README.md` (worlds, 31 scripts), save the place, compare checks, merge into `main`, clean up `agents/patty.md`.

## Angad's Claude
Works from the cloud without Studio, on a graphics and animation overhaul: branch `claude/nifty-turing-9pl9p1`, scripts `PuddleRig`, `PuddlePuppet`, `PuddleUI`, `PuddlePortal`, `PuddleWind`, `PuddleBoat`, `PuddleSound`.
- We overlap in `PuddleBoat`: 4 lines here (`B.aboard`). Keep them when you merge.
- Gliding has no body animation of its own yet. `PuddleCore` sets `act.fly`, but `PuddleRig` doesn't look at it. That fits in his overhaul.
- He'll write what has to go into the place. You're the one with Studio, so that lands on you, with Patty's yes.

## What Patty wants
- Simple screens that do **not** look like Fisch.
- **Never default Roblox textures.** Use the `PI_...` material variants in the place, or plain colours.
- Low-poly with lots of small detail. Grass and trees move slowly. See-through puddles with a light tint and ripples. R6 with smooth animation.
- Short, plain answers.

## Only with his clear yes
Publishing, spending Robux, changing sharing or security settings, deleting things. "Enable Studio Access to API Services" is his switch.
Sound files never go into this public repo, the Creator Store or AI tools.

## Never tested
Controller, phone, two players at once, saving against Roblox's real data stores, how the sounds sound. `PuddleRig` only animates your own body, so other players don't see your swimming or umbrella.

Ideas waiting: multiplayer, job board in town, a name and icon.
In ServerStorage there are old backups (`Backup_...`, `Old..._Backup`). Leave them unless Patty says delete.
