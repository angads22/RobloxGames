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

Client scripts: `PuddleCore` (main loop, the fight, catching, buying), `PuddleUI` (everything on screen), `PuddleGuide` + `PuddlePuppet` (Plop and the tutorial), `PuddleFish`, `PuddleBoat`, `PuddleWorld` (islands, chests, hiding far things), `PuddlePortal` (seeing through puddles), `PuddleRig` (body animation), `PuddleTown` (townspeople), `PuddleWeather`, `PuddleWind`, `PuddleSound`, `PuddleSave` (talks to `PlayerSaves`).

## What it should feel like
- A calm hobby game for teens and adults. Simple screens.
- It must be its own thing: don't copy the look of other fishing games, their screens or their names.
- Low-poly shapes with lots of small detail. **Never the default Roblox textures**: use the `PI_...` material variants that are in the place, or plain colours.
- Grass, trees and water move slowly. Puddles are see-through with a light tint, reflections and rain ripples.
- R6 bodies with smooth animation.

## Changing a script
1. Say in your `agents/` file which script you're taking (see `CLAUDE.md` at the top of the repo).
2. Check that Studio and git match: run `tools/studio_checks.luau` in Studio's edit mode (command bar or your Studio tool), save what it prints as a text file, then `python3 tools/check.py that_file.txt`. If something differs, find out who changed it before you overwrite anything.
3. Change it in both places. `default.project.json` is there for Rojo, set to leave everything it doesn't know alone. Nobody has tried it yet, so look at what it wants to change before you accept.
   Many scripts at once: `tools/studio_update.luau` compares every script in the place with a branch on GitHub, and writes them only if you set `WRITE = true`. It needs "Allow HTTP Requests" for that moment (Patty's switch). It passed against a stand-in, nobody has run it in real Studio yet.
4. `pip install lupa` once, then `tests/all.sh` (about 5 minutes, plays the tutorial, shop, boats, diving and saving without Studio). Then a real playtest in Studio: this stand-in can't see looks, sound or real physics.
   To try a changed script without touching `src`: `PUDDLES_OVERRIDE="PuddleWind=/some/PuddleWind.luau" tests/all.sh`.
5. Check again as in step 2, commit, push.

## Saving
- Data store `PlayerSaves`, key `User_<id>`. Playtests in Studio use their own scope, so they never touch real saves.
- The server owns all numbers. The screen only says what happened (`PuddleSave.tell`) and takes the server's answer.
- Umbrella keys, fish names and island folder names are saved, so don't rename those.
- In Studio nothing is kept until "Enable Studio Access to API Services" is on (File > Experience Settings > Security). That's Patty's setting to change.
- To start as a new player in every playtest: `FRESH = true` at the top of `PlayerSaves`. Don't commit it that way.
