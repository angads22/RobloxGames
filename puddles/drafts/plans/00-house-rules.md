# House rules for everyone working on the Puddles graphics and animation overhaul

Repo: /home/user/RobloxGames, branch `claude/nifty-turing-9pl9p1`. Game: `puddles/` (read `puddles/README.md` first). Roblox, Luau, R6 avatars. No Roblox Studio exists on this machine; `puddles/tests` is an offline stand-in for Roblox (Luau transpiled to Lua 5.4, the Roblox API mocked).

## Who owns what
Two teams share this repo. These scripts belong to the other team (Patty's Claude): `PuddleCore`, `PuddleWorld`, `PuddleFish` (except the two functions `F.body` and `F.pose`, see spec 80), `PuddleGoods`, `PuddleGuide`, `PuddleTown`, `PlayerSaves`, `BoatServer`. **Never edit those files.** If your work needs a change in one of them, write the exact line and the reason in your report under "asks for the other team"; do not make the change.
We own: `PuddleRig`, `PuddlePuppet`, `PuddleUI`, `PuddlePortal`, `PuddleWind`, `PuddleBoat`, `PuddleSound`, `PuddleWeather`, new client modules, new files in `puddles/tests`.
We promised the other team in writing: **every function, field and GUI name their scripts or the tests use keeps its name, its arguments and its meaning.** Each spec lists the frozen surface. Adding is fine; removing, renaming or changing meaning is not.

## There are two versions of PuddleCore, and your module must work with both
`main` has the one the live place runs. A half-finished branch (checked out read-only at `(work folder)/portals-wt`, read `puddles/HANDOFF.md` there) has another, in which every kind of water leads to another world; it adds `PuddleOther` and will be merged later. Before you finish, grep BOTH `PuddleCore.client.luau` files (and `PuddleOther.luau`) for every call into your module. What is different there:
- Three new worlds float at y = 3000 (x -3000..3000, z about -6000). While the player is in one, PuddleCore calls `Wind.update(dt, now, wet, true, eye, false)`: `below` is TRUE although the camera is in open air, and `eye.Y` is about 3000. `wet` still follows the storm at home, and thunder still sounds. Treat `eye.Y > 1200` as "another world": show no weather, sky or sea effects there.
- `mood()` there also owns `Lighting.ClockTime` and `Terrain.WaterColor`. Never write those either.
- `PuddleOther` builds see-through water in barrels and wells with `Portal.new({part = {Position = at}, side = 1, content = {...} or {}, offset = ..., water = ..., ambient = ..., light = ...})`: `part` is a plain table with only a `Position`, there is no `rim`, `content` may be empty.
- `rig:update` gets an optional `s.fly` ("glide", "lift", "drop" or nil) with mode "land".
- `PuddleBoat` has one more function there, `B.aboard()`.

## Work on a copy, not in `puddles/src`
Several agents work at the same time. To keep the tree stable for everyone's tests, do NOT edit files under `puddles/src` unless your brief says so explicitly. Work on a copy in your own scratch folder (`(work folder)/<your key>/`), and make the test drivers load your copy with the environment variable

    PUDDLES_OVERRIDE="PuddleRig=/abs/path/PuddleRig.luau,PuddleLooks=/abs/path/PuddleLooks.luau"

(`tests/run.py` honours it: listed modules are read from the given files, and names that do not exist in `src` are added as new client modules.) The lead copies finished files into `puddles/src` at the end. New test files go straight into `puddles/tests` (new files only; do not edit existing test files unless your brief says so; if you must, keep it to a few lines and list them in your report).
Do not commit, push, stash or switch branches. Do not run `puddles/tests/all.sh` (it writes a shared temp file); run single drivers and send their output to your own scratch folder, for example `cd puddles/tests && PUDDLES_OVERRIDE=... python3 tutorial.py all > (work folder)/<your key>/tutorial.txt 2>&1`. The drivers are slow (the tutorial takes minutes): run them at milestones, not after every edit.

## The language you may use
The transpiler (`tests/transpile.py`) only understands plain Lua 5.1-style Luau plus: compound assignment (`+=`, `-=`, `*=`, `/=`, `..=`), `continue`, and generalized `for k, v in t do`. So in game code **never** use: type annotations (`local x: number`), `if a then b else c` expressions, backtick string interpolation, `::` casts, `export type`, `//=` is fine but check it transpiles. Integer division `//` is used in the code base and works. Check that your file transpiles: `cd puddles/tests && python3 -c "from transpile import convert; convert(open('/abs/your/file.luau').read())"`.
Style of the code base: dense, few comments, one short comment line above a block saying what it is for, tabs, locals for math functions, numbers tuned by hand. Match it. No dead code, no debug prints, no TODOs. Do not write "Claude" or model names anywhere.

## Things that must never happen
1. **An error in a per-frame function.** `PuddleCore` calls `rig:update`, `UI.*`, `Portal:update`, `Wind.update`, `Boat.update`, `Puppet:update` every frame with no pcall. One nil index or a wrong property name and the game is dead for that player. Guard optional things (`if x then`), never assume a child exists unless the existing code already assumes it, and clamp inputs.
2. **NaN or infinity** in a CFrame, Size, Transparency or UDim2 (a part silently vanishes, or the engine throws). Guard every division (dt can be 0 or huge, a speed can be 0, `.Unit` of a zero vector is NaN), every `asin/acos` (clamp to -1..1), every `sqrt`.
3. **A Roblox API name that does not exist.** Nobody can run Studio. Check EVERY class, property, method, event and enum item you add against the official API dump at `(work folder)/apidump/API-Dump.json` (list of Classes with Members; walk the Superclass chain; Enums with Items), and against the property's ValueType. Also check the member is not ReadOnly / NotScriptable / security-locked (Security other than "None") and not Deprecated. When the strict checker exists (`puddles/tests/strict.py`, see its header for use), run it on your code path too. Do not rely on memory for API names.
4. **Frame-rate dependence.** Everything must look the same at 30, 60 and 144 fps: use `dt`, exponential smoothing (`1 - exp(-k * dt)`) or the `chase` spring in PuddleRig, never "add 0.1 per frame".
5. **Per-frame garbage and property spam.** These scripts run on phones. No new tables or closures per frame in hot paths (reuse), no `GetDescendants` / `FindFirstChild` chains per frame, write a property only when its value really changed (threshold), move parts with `workspace:BulkMoveTo`, keep new instance counts small and fixed (pools).
6. **Default Roblox textures, images, sounds or bought assets.** Everything is made from plain parts, plain colours, UI frames, beams without textures, and adornments. No `rbxassetid://` you invent (the sound ids already in `PuddleSound` are the only assets). No ParticleEmitters (their default texture is a Roblox texture). Materials: `SmoothPlastic` or `Neon` for effect parts, like the existing code.
7. **Fighting the other team's lighting.** `PuddleCore.mood()` owns: `Atmosphere` (Density, Haze, Color, Decay), `Lighting.ExposureCompensation`, `Lighting.Ambient`, `Lighting.OutdoorAmbient`, `Terrain.WaterTransparency`, `Sky.CelestialBodiesShown`, the ColorCorrectionEffect named `Grade`, the DepthOfFieldEffect, `Camera.FieldOfView`. Never write those. New effects use their own instances with their own names.

## The feel (from the README, this is the art direction)
A calm hobby game for teens and adults. Simple screens. Its own thing: do not copy the look of other fishing games. Low-poly shapes with lots of small detail, plain colours, never default textures. Grass, trees and water move slowly. Puddles are see-through with a light tint, reflections and rain ripples. R6 bodies with smooth animation. So: polish means weight, softness, small delights and clarity, not noise. Nothing flashes hard, nothing shakes the camera, nothing demands attention unless the game needs the player's attention.

## Your report (always)
- files you created or changed (absolute paths; for copies in scratch say which `src` file each replaces),
- the frozen surface: how you checked that every item still exists and behaves (grep the callers),
- what you ran and the exact results (commands and the last lines of output), what you could NOT verify offline,
- numbers a person in Studio should tune by eye (name, where, sensible range),
- asks for the other team (exact lines) if any,
- anything you saw that is wrong elsewhere (file:line), without fixing it if it is not yours.
