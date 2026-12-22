# Spec: PuddleWind.luau, the living island (foliage, lanterns, loose leaves, clouds, gulls, minnows) plus the hook for PuddleLooks

Read the whole file first (204 lines). Everything is driven from `Wind.update(dt, now, wet, below, eye, pocket)`, called by PuddleCore every render frame, and moved with one `workspace:BulkMoveTo`. It is efficient and it works; keep the structure and the budget.

## Frozen surface (callers: PuddleCore)
`Wind.start(street, below)`, `Wind.isle(top, under, at, r)`, `Wind.school(template)`, `Wind.update(dt, now, wet, below, eye, pocket)`, and the fields `Wind.den` and `Wind.hub` (Vector3s that PuddleCore writes: where the minnow schools and the gulls hang around). The part attributes it reads from the map stay as they are: parts named `Leaf` / `Spin` with a `Hinge` attribute (Vector3) and optional `Sway` (number), parent attribute `Fine`, parts named `Lantern` with an optional PointLight.
In `update`, `wet` is 0..1 (1 for most of a storm, 0.25 at its end, 0 in the 8 s dry break); `below` is true when the camera is under water (sea or the world below); `pocket` is true only in the world below the puddles; `eye` is the camera position. On the other team's branch `below` is also true in the worlds at y = 3000, where the camera is in open air: the minnow schools are drawn there too, around `Wind.den` (which PuddleCore sets inside that world): that is wanted (fish that fly). Clouds, gulls, loose leaves and sea effects are not.

## 1. The hook for PuddleLooks (must be exactly this safe)
- At the first `Wind.update` (not at require time), start once: `task.spawn` a function that does `local m = script.Parent:WaitForChild("PuddleLooks", 10)`, and if found `local ok, L = pcall(require, m)`, and if ok and `type(L) == "table"` and `type(L.update) == "function"` keeps `L`.
- At the END of every `Wind.update` (after the BulkMoveTo), if the module is there: `local ok, err = pcall(L.update, dt, now, wet, below, eye, pocket)`; if not ok: `warn("PuddleLooks stopped: " .. tostring(err))`, `pcall(L.off)` if it is a function, and forget the module for good.
- Read `L.flash` (a number 0..1, the lightning brightness; may be nil) where you need it below. Never assume the module exists.
- In the offline tests a module that is missing from `src` is replaced by a stub table whose every field is a no-op function (so `L.update` exists and returns nothing, `L.flash` is a function, not a number): treat any non-number `flash` as 0.

## 2. Clouds (15 chunky clouds of 4 to 6 parts on a 1500-stud tile that follows you)
Today they drift, bob and fade from white to grey with `wet`. Wanted:
- A heavier storm sky: as `wet` rises the clouds sink a little (for example 25 studs) and swell (parts up to about 1.25 times as big), eased over a few seconds; resize parts only when the eased value moved enough to see (steps), never every frame.
- Each cloud gets one flatter, slightly darker "belly" part under it so that they read as volumes; give the bits of one cloud slightly different shades (a few percent) so they are not one flat blob.
- Lightning: while `flash` is above about 0.02, light the clouds (lerp their colour toward a cold white by `flash`), and restore the storm grey after. Colour writes only while that is happening or when the grey changes.
- Keep the wrap-around tile, the drift direction and the pool size close to today's (at most about 20 more parts in total).
## 3. Gulls (5, circling `Wind.hub`)
Today: a body, a beak and two single-part wings that flap, then glide. Wanted: two-part wings (inner and outer; the outer follows the inner with a short delay, so the wing folds on the upstroke and whips on the downstroke); the body rises and sinks a little with each beat; banking into the circle that eases in and out; now and then a long glide with wings held in a shallow V; small independent changes of height. In heavy rain (wet > 0.6) they climb and tighten their circle. At most 10 more parts.
## 4. Leaves and gusts
- The gust travelling across the island is good. Add rare stronger gusts (every 12 to 25 s, about 2 s long, about 1.6 times the sway, deterministic from `now`), during which more loose leaves come off the trees. Thunder (flash rising above 0.3) may set one off.
- Loose leaves: let them tumble with a little more character (a spiral or a side-slip, slower turning near the ground), keep the pool of 16.
## 5. Lanterns
Keep the flicker; let them burn a little brighter and warmer as the storm darkens (PointLight Brightness and the part colour by `wet`), so they glow in the gloom.
## 6. Minnow schools (only drawn when `below`)
Keep the paths. Add a shared bank into turns, a faster tail beat when the school speeds up, and a small scatter-and-regroup every so often. Same count.
## 7. New: a fish jumps out of the sea now and then (only when not `below`)
Every 7 to 16 s (more often while it rains lightly, never in the downpour above wet 0.8... your call, keep it rare enough to be a small surprise), pick a spot 35 to 110 studs from the eye within about 50 degrees of where the camera looks (use `workspace.CurrentCamera.CFrame.LookVector`), raycast straight down from y = 30 with RaycastParams that Include only `workspace.Terrain` and IgnoreWater = false, and only if the hit is water (`result.Material == Enum.Material.Water`) let a fish arc out and back in: about 1.1 s, 3.5 to 5 studs high, 6 to 9 studs long, nose following the arc, a slight roll, parked far away otherwise. Use clones of the template passed to `Wind.school` (keep 2 jumpers, made lazily on the first jump, about twice the minnow's size: a Part or a PartOperation can be resized through `Size`); if `Wind.school` was never called there are no jumpers. For the splash at exit and entry call `Weather.crown(at, up, r)` of PuddleWeather if that module is there (find it with `script.Parent:FindFirstChild("PuddleWeather")` and `pcall(require, ...)` once, lazily; its signature is `crown(at: Vector3, up: number about 0.3 to 1, r: number radius in studs)`); no sound.
One raycast per attempt, at most one attempt a second.

## Budget and safety
- Same or lower cost per frame than today. No new per-frame tables (the `for p, cf in {[g.body] = at, ...}` table in the gull loop allocates every frame today: remove that while you are there). Property writes only on change. Everything through the one BulkMoveTo.
- All new parts are made by the existing `chunk` helper (anchored, no collisions, no shadows), parked at `CFrame.new(0, 5000, 0)` when unused.
- Everything deterministic enough for tests: use the module's `rng` or functions of `now`.

## Tests you write (new file `puddles/tests/windtest.py`, ends with "windtest: PASSED <n> WRONG <m>")
Load the REAL PuddleWind in the stand-in with a small fake street (a few `Leaf` parts with `Hinge`, a `Lantern` with a PointLight, a tree model) and a minnow template; run `Wind.update` like PuddleCore does through a full weather cycle above water, then below, then in the pocket world, at 60 and at 20 fps, and check: no error; no NaN in any CFrame given to BulkMoveTo (hook it), every list entry a live part; clouds stay within the tile around the eye when the eye teleports 2000 studs; part count fixed after warm-up; property writes per frame in steady state under a small bound; the Looks hook: with a fake PuddleLooks module that counts calls it is called once per frame with the right arguments; with one that throws, Wind warns once, calls `off`, never calls again, and keeps running; with none, nothing happens; a jumping fish appears only over water (give the stand-in a fake Terrain raycast result) and is parked again after its arc. If the stand-in lacks something you need (for example a Raycast that returns a Material), add it inside your test file, not in the shared mock.
