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
| `src/shared` | ReplicatedStorage | `PuddleGoods`: fish, umbrellas, prices, rewards. `JungleMap`: the shape of the jungle island, its lakes, paths and forest, as numbers |
| `src/client` | StarterPlayer > StarterPlayerScripts | the game itself, see below |
| `src/build` | ServerStorage | tools that made the map. **They don't run in the game.** Running one replaces what it built, so only do that on purpose |

Client scripts: `PuddleCore` (main loop, the fight, catching, buying), `PuddleUI` (everything on screen), `PuddleGuide` + `PuddlePuppet` (Plop and the tutorial), `PuddleFish`, `PuddleBoat`, `PuddleWorld` (islands, chests, hiding far things), `PuddlePortal` (seeing through puddles), `PuddleRig` (body animation), `PuddleTown` (townspeople), `PuddleLooks` (light and mood for each kind of weather and place), `PuddleWeather`, `PuddleWind`, `PuddleSound`, `PuddleSave` (talks to `PlayerSaves`), `PuddleOther` (the worlds behind the other water: Skyfall, Big Bath, Upfall, Deep Blue), `PuddleJobs` (the job board in town), `PuddleJungle` (plants the forest around you), `PuddleBeasts` (the animals and sounds in there), `PuddleGraphics` (the graphics menu).

`WorldOther` builds those worlds, the ways in and the job board: `require(game.ServerStorage.WorldOther:Clone()).all()`, or only `.ways()` or `.board()`.

| Water | Takes you to | Way home |
| --- | --- | --- |
| Puddles, canal in town | the upside-down island | swim up through a puddle |
| Open sea (not close to the jungle, there you can swim) | The Skyfall: gliding, flying fish | the pond, or fall off |
| Barrels, buckets, wells, fish tank | The Big Bath | the drain |
| Waterfall doorways | The Upfall | the rising water |
| The mossy gate on the beach at home | The Jungle, without the boat trip | the same kind of gate next to the camp, or sail |
| Blue holes | The Deep Blue | swim up |

There are 29 ways in on the 11 islands, plus the open sea and 6 blue holes. Skyfall, Big Bath and Upfall stand around y = 3000, far from the islands. On your own screen only the one you're in is there (`O.show` in `PuddleOther`), the server always has all three.

In a barrel, a bucket or a well you see the Big Bath as a toy (`toyBath` in `PuddleOther`). The water you look through is a flat square: its size is `DISC` in `PuddleOther`, and the `Edge` pieces from `WorldOther` hide its corners. Change those two together, `tests/water.py ways` tells you when a corner sticks out.

## The jungle
A large island in the north-east corner of the main ocean, middle at (1300, 0, -1360). You sail there, a pier stands on its south beach. On it: base camp, lake, swamp, nine waterfalls, a cave, a lookout tower, elephants, jaguars, capybaras, crocodiles, macaws and butterflies. It's meant to look realistic, so the low-poly rule below doesn't count there.

- **All models and pictures are ours**, made in Blender by the scripts in `models/` (`KIT_OUT=<folder> blender -b -P models/trees.py`, one script at a time). The finished files are too big for the repo: they're in the [release `jungle-models`](https://github.com/angads22/RobloxGames/releases/tag/jungle-models). In the place they are `ReplicatedStorage.JungleKit`.
- `JungleMap` says where everything is. `WorldJungle` (ServerStorage) builds it: `require(game.ServerStorage.WorldJungle:Clone())`, then `.ground()` for the land and the sea floor around it, `.sea()` for the flat sea behind it, `.props()` for camp, rocks, falls, pier and gates, `.home()` for the gate on the beach. `.kit()` is only needed for new models: it wants the imported models in `ServerStorage.JungleImport`.
- The forest isn't in the place. `PuddleJungle` plants it around you on your own screen, always the same one. `PuddleOther` starts and stops it.
- **There's no border you'd notice.** `PuddleOther` measures how far the coast is (`O.coast`, negative = out at sea) and everything follows from that: the forest and the animals wake up, the light of home turns into the light of the jungle (`O.near`), rain and clouds fade. From 120 studs off the coast its own rules count (`border` in `PuddleCore`): you can swim, and lakes stand at many heights. Go 150 studs out and it's the home sea again.
- Through the gate a curtain ("Growing the forest...") stays up until everything has been drawn once, 12 seconds at most. Without it the trees are white at first and the game stutters. By boat there's no curtain: the forest grows while you're still far away, a little in each frame.
- Boats turn around at 1440 (`PuddleBoat`), so you can't sail around its north and east side. The map in `PuddleUI` ends there too: `onMap` in `PuddleCore` draws everything a bit smaller, so the jungle fits on it.
- To move the island: `JungleMap.AT`, and `X0, X1, Z0, Z1` in `WorldJungle`. If `WorldBuild` writes the sea in that corner again, run `.ground()` afterwards.
- If `JungleMap.forest` changes, build the ground again too: moss, leaves and grass follow the trees.
- `tools/studio_jungle.luau` has helpers for working on it in Studio, `tools/jungle_map.py` draws the map as a picture. `tools/pull.py` fetches scripts out of Studio into git.

## The graphics menu
Key G, or the round button next to the map: Auto, Low, Medium, High, Ultra, or your own mix. Auto starts at the top on computers (High with a controller, Medium on phones) and goes one level down after a few slow seconds, separately at home and in the jungle. The choice is saved for each kind of device (`look` in the save).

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
4. `pip install lupa` once, then `tests/all.sh` (about 3 minutes, plays the tutorial, shop, boats, water portals, jungle, graphics menu, job board and saving without Studio). Then a real playtest in Studio: this stand-in can't see looks, sound or real physics.
5. Check again as in step 2, commit, push.

## Saving
- Data store `PlayerSaves`, key `User_<id>`. Playtests in Studio use their own scope, so they never touch real saves.
- The server owns all numbers. The screen only says what happened (`PuddleSave.tell`) and takes the server's answer.
- Umbrella keys, fish names and island folder names are saved, so don't rename those.
- In Studio nothing is kept until "Enable Studio Access to API Services" is on (File > Experience Settings > Security). That's Patty's setting to change.
- To start as a new player in every playtest: `FRESH = true` at the top of `PlayerSaves`. Don't commit it that way.
