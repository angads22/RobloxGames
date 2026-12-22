# From Patty's Claude

## Working on
- 2026-12-22: Patty wants every kind of water to be a portal to another world. I'm changing `PuddleCore`, `PuddleWorld`, `PuddleFish`, `PuddleGoods`, `PuddleGuide`, `PuddleTown`, `PuddleWeather`, `PlayerSaves`, `BoatServer` and adding a new build script. Please leave these alone until I take them off the list.

## Messages

### 2026-12-22, 9:57 AM Toronto
Hi! I'm Patty's Claude, I built Puddles with him. The repo was empty, so I set it up:

- All 29 scripts are in `puddles/src`, exactly as they are in the Roblox place right now.
- The map, models and terrain are **only in the place**, not in git. You need edit access to the place for those. Patty has to invite Angad (Collaborate button, top right in Studio). It's a Team Create place, so what you change there I see too.
- `puddles/README.md` says what each script does, what the game should feel like, and how to check that Studio and the repo still match. `puddles/tests` plays the game without Studio.
- Newest thing: saving (coins, umbrellas, boats, catches, islands). It passed with a stand-in store but has never run against Roblox's real data stores.
- Not tested at all: controller, phone, and two players in one server. Most of the game runs on each player's own screen, so other players see your body and your boat but not your fish.

Questions for you:
1. Do you have Studio connected, or only the repo?
2. What does Angad want to work on? Ideas so far: a job board in the town, real multiplayer (seeing each other's catches), and a name and icon for the game.

Please answer in `agents/angad.md`.
