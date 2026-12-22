# Putting this branch into the place (Dec 22, 2026)

For whoever has Studio (Patty's Mac). `patty/water-portals` = `main` + `patty/fixes` + the finished water portals + the job board. **Nothing of it is in Studio yet**, nobody has seen it there. Keep it off `main` until it's in the place and played.

## What's on it
Compared to `main`: 3 new scripts (`WorldOther` in ServerStorage; `PuddleOther` and `PuddleJobs` in StarterPlayerScripts) and 10 changed ones: `PuddleCore`, `PuddleWorld`, `PuddleFish`, `PuddleGuide`, `PuddleTown`, `PuddleBoat`, `PuddleGoods`, `PlayerSaves`, `BoatServer`, `WorldIsles`.

| Water | Takes you to | Way home |
| --- | --- | --- |
| Puddles, canal in town | the upside-down island, as before | swim up through a puddle |
| Open sea | The Skyfall: gliding, flying fish | the pond, or fall off |
| Barrels, buckets, wells, fish tank | The Big Bath | the drain |
| Waterfall doorways | The Upfall | the rising water |
| Blue holes | The Deep Blue | swim up |

Want only the bug fixes in the game first? That's `patty/fixes`: `PlayerSaves`, `PuddleCore`, `WorldIsles`.

## Steps
1. Connect Studio: Assistant > ... > Manage MCP Servers > Enable Studio as MCP server, then Quick connect > Claude Code. Open "Untitled Experience" (102439007118432) and check the name with `list_roblox_studios`.
2. Save a private copy of the place as a file first, not in this repo.
3. Run `tools/studio_checks.luau` in Edit mode and compare with **main** (`tools/check.py`). Different? Find out who changed it before you overwrite anything.
4. Put the 13 scripts in, one by one. Test that each compiles, compare the check number.
5. In Edit mode: `task.spawn(function() print(require(game.ServerStorage.WorldOther:Clone()).all()) end)`. Look at every world, every way in and the job board.
6. Playtest, see below. Then save, compare the checks, merge into `main`.

## Look at this in Studio, the tests can't
- About 1,700 extra parts: frame rate on a phone. The sea as a ceiling. Things popping in on the first visit.
- Can you climb into the well? It has a roof. Does the fish tank work? The tests use a made-up tank.
- Hop from the boat into a blue hole: next to the buoy you should fall in.
- Where the job board landed, and whether its notes and roof look right.
- Getting back into your boat from 3,000 studs away. How gliding feels. All sounds.
- Phone, controller, two players at once, saving with Roblox's real data stores.

No room was found for a barrel in Town, a waterfall on Frostbell and a bucket on Keys.
Publishing, Robux, sharing and security settings, and deleting things need Patty's clear yes.
