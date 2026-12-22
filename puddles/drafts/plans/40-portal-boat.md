# Spec: PuddlePortal.luau (the see-through puddles) and PuddleBoat.luau (wake and motion)

Two separate files, small polish jobs, same rules: read the whole file first, keep the structure, keep every caller working.

# A. PuddlePortal.luau
A puddle is a flat invisible Part with a SurfaceGui: a clipped Frame holding a ViewportFrame that shows a copy of the world on the other side (camera placed so that it lines up with what you would see through the water), a tint Frame, and 18 ring Frames (UICorner + UIStroke) for raindrop ripples. PuddleCore builds one per puddle side near you and calls `:update` every render frame for the puddles within 200 studs.

## Frozen surface (caller: PuddleCore)
`Portal.new(cfg)` with cfg fields `part, side, content, offset, rim, water, light, ambient`; the object's fields `gui` (the SurfaceGui; PuddleCore sets `gui.Enabled`), `center`, `back`, `r`; methods `:update(dt, now, eye, r, wet, warn, deep, creatures)`, `:setMe(char, extra)`, `:ripple(offset, size, life)`, `:burst()`, `:destroy()`. On the other team's branch `cfg.part` can be a plain table that has only a `Position`, `cfg.rim` can be missing and `cfg.content` can be empty (see house rules), and such small round waters (radius 1.4 to 7.8 studs) are updated with a constant `wet` of 0.22: everything you add must look right at that size too (scale line widths with the radius) and must not touch `cfg.part` beyond `.Position` unless there is a rim. `warn` is a boolean that PuddleCore toggles on and off about twice a second when the puddle is about to close. Do not change the window part's size logic, the camera maths, the cloning rules or the half-rate redraw: they are tuned and you cannot see the place.

## Wanted
1. Water that reads as water, drawn with plain Frames above the view (ZIndex between the tint and the rings), all scale-sized so they follow the puddle as it grows and shrinks:
   - a rim band: a circle (UICorner 0.5) with a thick translucent UIStroke in a darker shade of `cfg.water` just inside the puddle's edge, plus a thin pale inner line: the wet edge and the meniscus. The puddle's visible radius is `r`; the window part is `r * 2.08` wide, so the circle's diameter is about 1 / 1.04 of the frame.
   - 3 or 4 soft sky glints: pale, very translucent (0.85 to 0.93), elongated rounded Frames that drift and stretch slowly with `now` (each with its own phase), slightly stronger in the dry break than in the rain. Update them at the half rate the view already uses.
2. Ripples with more life: each raindrop ring gets a fainter second ring that follows about 0.12 s behind (double the pool to 36 frames or give each ring a child ring; your choice, measure the property writes); the ring's stroke starts thicker and thins as it spreads (exists: keep). `burst()` (you dive through) also brightens the tint for about a quarter of a second.
3. The "about to close" warning: today the tint flips to red and back as a hard blink. Ease it: keep a 0..1 value that chases the `warn` boolean (about 10 per second) and lerp the tint colour and transparency with it, so it pulses softly.
4. Nothing else changes. In particular the view must not get heavier: no extra clones, no extra ViewportFrames.

## Budget
`update` runs for every nearby puddle each frame: count property writes per call before and after in your test and keep the steady-state increase small (write only on change; glints at half rate).

# B. PuddleBoat.luau
The server owns the boat; the client steers by setting `Push.VectorVelocity` and `Turn.CFrame` on the hull each frame, and draws the wake (a pool of 54 flat foam Parts), engine smoke (12) and bow spray (through `Weather.fling`).

## Frozen surface (callers: PuddleCore, PuddleUI through PuddleCore, PuddleGuide, tests)
`B.LIST` (and each entry's fields), `B.have`, `B.speed`, `B.steer`, `B.riding`, `B.kind`, `B.model`, `B.heading`, `B.launch(key, cf)`, `B.alive()`, `B.far(pos)`, `B.update(dt, now, hum)` (returns riding), `B.solid(list)`, `B.onBump`, `B.onEdge`. Also add the other team's new function, exactly like this, right after `B.launch` (so that the branches merge without a fight; on today's server it simply answers false):

    function B.aboard() -- asks the server to put you back in your seat
    	local ok, m = pcall(remote.InvokeServer, remote, "aboard")
    	return ok and m ~= nil
    end

 The driving feel (speed, turning, the collision bounce, the map edge) is gameplay: do not change those numbers. The hull attachments it looks for (`SternL`, `SternR`, `Bow`, `Smoke`, `Push`, `Turn`, `Seat`) may be missing on a boat: every use stays guarded.

## Wanted
1. A wake that reads as a V: foam pieces laid along the two diverging lines behind the stern, each stretched along its drift and turned to it (not random squares), widening and thinning as they age, with a soft fade in as well as out; a few smaller pieces between the lines right behind the boat at speed.
2. A bow wave: at speed, two foam pieces that sit at the bow (attachment `Bow`, if present) and grow with speed, moving with the hull every frame; gone when slow.
3. Resting ripples: when the boat sits nearly still with someone aboard, a slow ring of foam every couple of seconds around the hull.
4. A livelier hull, visual only, through the existing `Turn.CFrame` line: squat and lift with acceleration (ease the change of speed and add a little pitch from it), keep the lean into turns, keep the wave rocking. Nothing here may change `B.heading`, `B.speed`, or `Push.VectorVelocity`.
5. Engine smoke: puffs that swell, drift back with the boat's speed and fade; a touch darker under throttle.
Keep the pools fixed (at most about 14 more parts). Reuse `splat`. No per-frame tables (the `{"SternL", "SternR"}` literal inside `update` allocates each time it runs: hoist it).

## Tests you write for both (new file `puddles/tests/fxtest.py`, ends with "fxtest: PASSED <n> WRONG <m>")
Portal: build one in the stand-in with a fake puddle part, rim and a little content, and one the way `PuddleOther` does (part = plain table, no rim, empty content, radius 1.38); run `update` through open, raining, warning, closing, closed, and far states at 60 and 20 fps: no error, no NaN in any UDim2 / Size / Transparency / CFrame it writes (hook the instance metatable or read back), transparencies within 0..1, ring and glint frames hidden when idle, `burst` and `ripple` work when the puddle is closed (r = 0) and right after `new`, `destroy` leaves nothing behind, property writes per update counted.
Boat: with a fake boat model (hull with Push, Turn, the attachments, a Seat with Occupant, ThrottleFloat, SteerFloat) run `B.update` through launch, accelerate, cruise, turn, brake, reverse, bump, idle, hop out, boat destroyed: no error, no NaN, `B.speed` / `B.heading` / `Push.VectorVelocity` identical to the current file's for the same inputs (run the old and the new file side by side with the same inputs and compare those three numerically: this proves you did not change the driving), foam parked when dead, pool sizes fixed. Also run with a boat that lacks every optional attachment.
PuddleBoat requires PuddleSound and PuddleWeather: in the stand-in give it stubs that record calls.
