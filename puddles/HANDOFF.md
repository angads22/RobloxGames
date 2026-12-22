# Getting a change into the place

For whoever has Studio, so far only Patty's Mac. What's in the place and what's on `main` is the same, and it should stay that way. State of the game and what's left: `agents/handoff-for-angad.md`.

## Steps
1. Connect Studio: Assistant > ... > Manage MCP Servers > Enable Studio as MCP server, then Quick connect > Claude Code. Open "Untitled Experience" (102439007118432) and check the name with `list_roblox_studios`.
2. Save a private copy of the place as a file first, not in this repo.
3. Run `tools/studio_checks.luau` in Edit mode and compare with `tools/check.py`. Different? Find out who changed it before you overwrite anything. The backup scripts in ServerStorage are old, leave them alone.
4. Put the changed scripts in.
   - A few lines: replace them with a command in Edit mode. The code has `]]` in it, so quote it with `[==[` and `]==]`.
   - Whole scripts: `python3 tools/pack.py ~/Documents/scripts.rbxmx PuddleBoat PuddleLooks`, then File > Import Roblox Model. Copy each text into the real script, then delete the imported folder and the file.
   - Either way: see if each one compiles (`loadstring`) and compare the check numbers.
5. Changed the map tools? They only run when you call them, in Edit mode. `require(game.ServerStorage.WorldOther:Clone()).ways()` puts all ways in back on the same spots.
6. Playtest, compare the checks again, save, commit and push.
7. Publishing (File > Publish), Robux, sharing and security settings, and deleting things need Patty's clear yes.

## Playing it with commands
- Skip the tutorial: click `PlayerGui.PuddleUI.Skip` after about 5 seconds.
- The storm lasts 90 seconds, the dry break 8. Puddles need it to rain, and some dry up early: `CloseAt` is how many seconds before the end. `Puddle3` stays open the longest.
- `Character:PivotTo` on the client gets you anywhere. Put yourself on a part called `Way` and you're in the other world. `Kind` says what it is, and the one with `To` = `Home` in `workspace.Worlds` brings you back. Wait a second after arriving.
- The open sea, for example (-150, 2, 60), leads to the Skyfall.
- Wells and the fish tank also open with E. Hold it for about a second.
- Hook a fish with a left click, hold to pull, let go before your grip is gone. Then swim up through a puddle.
- `screen_capture` leaves out signs that hang in the air, such as "Hop in". A screenshot of the Studio window shows them.
- "Nothing is saved this time: 403" is normal in Studio, see Saving in the README.
