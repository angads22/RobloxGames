# Puddles (working title)

Rain fills puddles. Jump into one and you're in an upside-down underwater world. Hook a creature with your umbrella, tire it out, swim up through a puddle with it, earn coins. Buy umbrellas and boats, find 11 islands, dive for chests and into blue holes. Plop the frog shows new players how it works.

## Where things live
| | Where | In git? |
| --- | --- | --- |
| Scripts | the place **and** `src/` | yes, both must be the same |
| Map, models, terrain, materials, lighting, input actions | only the Roblox place | no |

The place is on Roblox as "Untitled Experience" (place 102439007118432, private, Team Create). You need edit access to open it.

| Folder | In Studio | What |
| --- | --- | --- |
| `src/server` | ServerScriptService | `PlayerSaves` keeps and saves everyone's numbers, `BoatServer` launches boats, `SpawnR6` spawns everybody as R6 |
| `src/shared` | ReplicatedStorage | `PuddleGoods`: fish, umbrellas, prices, rewards |
| `src/client` | StarterPlayer > StarterPlayerScripts | the game itself, see below |
| `src/build` | ServerStorage | tools that made the map. **They don't run in the game.** Running one replaces what it built, so only do that on purpose |

Client scripts: `PuddleCore` (main loop, the fight, catching, buying), `PuddleUI` (everything on screen), `PuddleGuide` + `PuddlePuppet` (Plop and the tutorial), `PuddleFish`, `PuddleBoat`, `PuddleWorld` (islands, chests, hiding far things), `PuddlePortal` (seeing through puddles), `PuddleRig` (body animation), `PuddleTown` (townspeople), `PuddleLooks` (light and mood for each kind of weather and place), `PuddleWeather`, `PuddleWind`, `PuddleSound`, `PuddleSave` (talks to `PlayerSaves`), `PuddleOther` (the worlds behind the other water: Skyfall, Big Bath, Upfall, Deep Blue), `PuddleJobs` (the job board in town).

`WorldOther` builds those worlds, the ways in and the job board: `require(game.ServerStorage.WorldOther:Clone()).all()`, or only `.ways()` or `.board()`.

| Water | Takes you to | Way home |
| --- | --- | --- |
| Puddles, canal in town | the upside-down island | swim up through a puddle |
| Open sea | The Skyfall: gliding, flying fish | the pond, or fall off |
| Barrels, buckets, wells, fish tank | The Big Bath | the drain |
| Waterfall doorways | The Upfall | the rising water |
| Blue holes | The Deep Blue | swim up |

There are 29 ways in on the 11 islands, plus the open sea and 6 blue holes. Skyfall, Big Bath and Upfall stand around y = 3000, far from the islands. On your own screen only the one you're in is there (`O.show` in `PuddleOther`), the server always has all three.

In a barrel, a bucket or a well you see the Big Bath as a toy (`toyBath` in `PuddleOther`). The water you look through is a flat square: its size is `DISC` in `PuddleOther`, and the `Edge` pieces from `WorldOther` hide its corners. Change those two together, `tests/water.py ways` tells you when a corner sticks out.

## What it should feel like
- A calm hobby game for teens and adults. Simple screens.
- It must be its own thing: don't copy the look of other fishing games, their screens or their names.
- Low-poly shapes with lots of small detail. **Never the default Roblox textures**: use the `PI_...` material variants that are in the place, or plain colours.
- Grass, trees and water move slowly. Puddles are see-through with a light tint, reflections and rain ripples.
- R6 bodies with smooth animation.

## Changing a script
1. Say in your `agents/` file which script you're taking (see `CLAUDE.md` at the top of the repo).
2. Check that Studio and git match: run `tools/studio_checks.luau` in Studio's edit mode (command bar or your Studio tool), save what it prints as a text file, then `python3 tools/check.py that_file.txt`. If something differs, find out who changed it before you overwrite anything.
3. Change it in both places, `HANDOFF.md` has the steps for Studio. `default.project.json` is there for Rojo, set to leave everything it doesn't know alone. Nobody has tried it yet, so look at what it wants to change before you accept.
4. `pip install lupa` once, then `tests/all.sh` (about 3 minutes, plays the tutorial, shop, boats, water portals, job board and saving without Studio). Then a real playtest in Studio: this stand-in can't see looks, sound or real physics.
5. Check again as in step 2, commit, push.

## Saving
- Data store `PlayerSaves`, key `User_<id>`. Playtests in Studio use their own scope, so they never touch real saves.
- The server owns all numbers. The screen only says what happened (`PuddleSave.tell`) and takes the server's answer.
- Umbrella keys, fish names and island folder names are saved, so don't rename those.
- In Studio nothing is kept until "Enable Studio Access to API Services" is on (File > Experience Settings > Security). That's Patty's setting to change.
- To start as a new player in every playtest: `FRESH = true` at the top of `PlayerSaves`. Don't commit it that way.
