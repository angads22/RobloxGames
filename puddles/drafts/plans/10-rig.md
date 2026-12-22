# Spec: PuddleRig.luau, the player's body animation (the centrepiece of the overhaul)

`puddles/src/client/PuddleRig.luau` animates the R6 body procedurally: every pose is a layer, layers cross-fade with critically damped weights, then a few procedural passes (landing squash, umbrella arm, banking), then it writes `Motor6D.Transform` for the six R6 joints and places the umbrella through two `Hold` joints. Read all of it before you change anything. It is good engineering with thin animation: the motion is correct but stiff and plain. Your job is to make it feel alive, weighty and charming, inside the same architecture, without breaking one caller.

Tools: the rig harness in `puddles/tests` (`rigtest.py`: checks; `rigtest.py sheet` / `compare`: contact sheets and GIFs of the REAL rig; read its header for exact usage). Look at your pictures with the Read tool after every meaningful change: you are animating, so you must look. The baseline sheets of the current rig are in `(work folder)/rig/baseline/`.

## Frozen surface (callers: PuddleCore, PuddlePortal, tests)
- `Rig.new(char)` returns a rig or nil; it waits (up to 10 s each) for `Torso`, `HumanoidRootPart` and the six joints and removes the `Animate` script. A second `Rig.new` on a new character after respawn must work; several rigs must be able to live at once (no shared mutable module state: multiplayer will reuse this module for other players' characters).
- `rig:setGear(openU, stick, openOff, stickOff)`; the rig poses these two parts every frame through Motor6Ds named `Hold` and swaps their `Transparency` (open shown / closed shown). `PuddlePortal:setMe` mirrors these two parts (CFrame, Size, Transparency) for the reflection, so keep using exactly these parts.
- `rig:hold(on)`, field `rig.held`; `rig:shelter(on)`; `rig:swim(on)`; `rig:redraw()`; `rig:cut(inWater)` (a jump cut when you pass through a puddle: must stay a clean cut, no blend from the old pose); `rig:bump()`; `rig:update(dt, s)`.
- `rig.onMove(name)` is called at the start of each umbrella move with the clip name: `equip`, `equipOpen`, `raise`, `lower`, `stow`, `release`. PuddleCore plays sounds at fixed delays after it (whoosh at 0.3 s of equip, flap at 0.72 s and pop at 0.8 s of equipOpen, whoosh 0.12 / flap 0.26 / pop 0.34 of raise, flap 0.05 / whoosh 0.16 of lower, whoosh 0.18 / click 0.5 of stow). So the clip names, when each move starts, and the timing of its key moments (the whip over the shoulder, the moment the canopy pops open, the click when it is stowed) are frozen. You may reshape amplitudes, add overshoot and settle, add body follow-through around them.
- `rig.stride`: PuddleCore plays a footstep each time `floor(rig.stride / pi)` changes (only while grounded, moving faster than 3). So `stride` must keep increasing with distance covered, and a foot should visibly land when stride crosses a multiple of pi. Keep the rate close to today's (one full cycle per about 7.2 studs; 6 to 8 is fine).
- `rig.kick`: a swim stroke sound each time `floor(rig.kick / pi)` changes. Must keep increasing; a stroke should visibly happen at multiples of pi.
- State table `s` (exactly what PuddleCore passes each frame, on `RunService.PreSimulation`, dt already clamped to at most 0.05): `mode` = "land" | "sit" | "swim" | "drag" | "tow"; `vel` = HumanoidRootPart.AssemblyLinearVelocity (Vector3); `speed` = 0..1 (|vel| / (WalkSpeed * 0.8)); `grounded` (false while Freefall or Jumping); `pulling` (bool, tug of war); `steer` (-1..1 in a boat, else 0); `aim` (unit Vector3 toward the hooked fish, or nil). Walk speed is 16, swim 24.
- `s.fly` (optional, set by the portals branch, nil on main): in the sky world you hang from your open umbrella. It comes with mode "land", `grounded` false and the open umbrella in hand. "glide" = sinking at about 13 studs/s with up to 36 studs/s sideways; "lift" = warm air carries you up at up to 44 studs/s; "drop" = the first long fall, down to -90 studs/s.
- New OPTIONAL fields you may read if present (never require them): `s.look` (unit Vector3, where this player is looking; if absent and this rig belongs to `Players.LocalPlayer`, you may use `workspace.CurrentCamera.CFrame.LookVector`; for other players' rigs without `s.look`, no head look) and `s.rain` (0..1, how hard it is raining on this character; absent = unknown = no rain reactions). List them in your report under "asks for the other team" as the exact line they would add to the `act` table.

## What must get better (art direction, in priority order)
Think like an animator with only six rigid boxes: you cannot bend knees or elbows, so everything is arcs, timing, offsets (each joint also has a small position offset px, py, pz), overlap and weight.

1. Run and walk (most of the playtime).
   - Today: one sine per limb, the body barely moves, feet float at the ends of the swing, walking is just a small run. Wanted: a clear contact pose, passing pose and push-off; hips that drop on contact and rise at passing (so the planted foot reads as planted); a leg that lifts and tucks while swinging through; torso lean that grows with speed; shoulders twisting against the hips; arms that lag, swing slightly across the body and open at the back of the swing; a head that stays level and looks ahead (counter-rotate the torso twist, small delayed bob).
   - Gait should change with speed, not just amplitude: slow = upright, short relaxed steps, low arms; full speed = lean, long reach, higher bounce.
   - Starts and stops: lean into acceleration, lean back and brace when stopping, arms overshoot and settle (springs), no linear fade to idle.
   - Turning: keep the bank; add the head leading into the turn.
   - Check feet against the floor in the side view of your sheets: no sinking, little floating.
2. Idle (what a new player sees first, while Plop talks).
   - Today: breathing only. Wanted: breathing with shoulders, slow weight shifts from foot to foot, glances, and every so often a small unhurried fidget chosen at random (for example: look up and hold a hand out to feel the rain, shake water off, stretch, roll the shoulders, shift the umbrella). With the open umbrella in hand: an occasional lazy twirl of the canopy around its shaft. Fidgets must blend out at once when the player moves or an umbrella move starts, and must never fight the umbrella arm (the right arm belongs to the umbrella while `G.a` > 0).
   - Seeded, deterministic per rig (use the rig's own clock and a per-rig phase), no `math.random` calls that make tests flaky: `Random.new(seed)` is fine.
3. Jump, fall, land.
   - Wanted: a launch that stretches, a short hang at the top (legs tuck a little, arms float out), a fall where arms and legs trail upward and the flutter grows with fall time, and a landing with real weight: squash (exists), then arms swinging down and through, head dipping late, a small recovery bounce; heavier for higher falls.
   - With the OPEN umbrella held: falling becomes a float under the umbrella (umbrella arm straight up, body hanging and swaying gently under it, legs dangling). It is the game's own image: use it.
   - Gliding (`s.fly`, the other team asked for this): "glide" = that same hang as a full pose, held for many seconds, so it must stay interesting: the body swings like a pendulum under the canopy (lagging behind changes of sideways speed, leaning into the direction of travel), legs dangle and trail behind with overlap, the free arm out for balance, the head looks where you fly. "lift" = pulled upward: arm long, body stretched, legs trailing straight down, a slow turn of the hips. "drop" = a fast fall: limbs streaming upward, more flutter, body tipped forward. Smooth blends between the three and into the landing. The umbrella must sit in the hand and point straight up over the body in all three (a small tilt with the swing is good).
4. Swimming, floating, being dragged, heaving, towing (the fishing: the heart of the game).
   - Swim: keep "body points where you go, umbrella out front", add body undulation that travels from chest to feet, a shaped stroke for the free arm (reach, pull, recover), body roll toward the stroke, banking into turns.
   - Float: calm treading water, a little more buoyancy and overlap.
   - Drag: the body should whip behind the pull with lag when the fish turns (spring on yaw and pitch from changes of `aim` / velocity), arms locked out.
   - Heave: longer, heavier yanks with anticipation and follow-through; legs braced.
5. Sitting in a boat: lean back when it accelerates, lean with the steering (exists), bounce softly with vertical motion, head into the turn, the free hand resting or holding on.
6. Head look (see optional `s.look`): smooth, limited (about 60 degrees yaw, 25 pitch), returns to forward when the target is behind, reduced while running fast, off while dragging or tumbling.
7. Secondary motion everywhere: nothing starts or stops at the same instant. Head and arms lag the torso a few frames; springs settle with one small overshoot.

## Engineering rules (in addition to the house rules)
- Same architecture and data flow: layers with `chase` weights, `POSE.<layer>(b, g, t)` writing six numbers per joint through `put`, then procedural passes, then `motor.Transform = j.into * m * j.out`. You may add layers, springs, helper functions, per-rig state, and new procedural passes. Keep the file one module, dense like the rest, under about 800 lines.
- `rig:update` must never error and never write NaN: guard `dt <= 0` (do nothing visible, but do not divide by it), huge dt (a 2 s hitch must not explode a spring: sub-step or clamp), `s.vel` with NaN-free maths at zero speed, `s.aim` nil, gear not set yet, gear parts destroyed (the existing early return stays), `s.mode` unknown (treat as "land").
- `rig:cut` must leave no residue of the old pose: every spring and timer you add needs a reset there (and on `self.fresh`).
- No per-frame table or closure creation in `update`. Pre-allocate.
- Do not touch the Humanoid, the camera, or any part other than the six joints' `Transform` and the two umbrella parts.
- Everything must be the same at 30, 60 and 144 fps.

## Done means
- `python3 rigtest.py` passes with your file (use `--src` or `PUDDLES_OVERRIDE`, see the tool's header), and its measured numbers (pops, foot sink / float, envelope) are no worse than the baseline unless you can justify it.
- You rendered `compare` sheets old vs new for every scenario, LOOKED at them, and iterated until each layer above reads clearly better. Say honestly which layers you are less sure of.
- Your report lists, per layer, what changed and the tuning numbers a person in Studio should try first.
