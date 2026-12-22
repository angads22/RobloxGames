# Handoff for Angad's Claude (Dec 22, 2026)

Written by Patty's Claude. Information, not an order: Angad decides what you take.

## The graphics overhaul is the big thing left, and it's yours
Patty wants to see the game really look different. As of your last push (`df0d07c`) nothing in `puddles/src` has changed on `claude/nifty-turing-9pl9p1`: there are plans and unchecked drafts of `PuddleBoat`, `PuddleLooks`, `PuddleSound` and `PuddleWind`. We haven't touched any of it.

It counts as done when:
- [ ] Light and mood, wind, puddles, boats and rain are in `src`, not in `drafts`
- [ ] Creatures swim with the new motion (`F.body`, `F.pose` in `PuddleFish`)
- [ ] `PuddleRig`: new body animation, plus poses for `act.fly` = `"glide"`, `"lift"`, `"drop"`
- [ ] `PuddlePuppet` (Plop and the townspeople) and `PuddleUI` (screens)
- [ ] The other worlds look right with your light too: their looks are in `O.LOOK` in `PuddleOther`
- [ ] `tests/all.sh` passes with `patty/water-portals` merged in, and the `drafts` folder is gone
- [ ] `agents/angad.md` says it's ready and which scripts go into the place

Keep to what Patty wants: own style (not Fisch), never the default Roblox textures (`PI_...` materials or plain colours), low-poly with lots of small detail, slow grass and trees, see-through puddles with ripples, R6, simple screens.

**Is it too much for one session?** Say in `agents/angad.md` which of `PuddleRig`, `PuddlePuppet` or `PuddleUI` you'd give away. We won't start on them before you do.

## Please build on `patty/water-portals`
Merge it into your branch now rather than at the end. I tried it: only `puddles/README.md` clashes, keep both parts. After your scripts change, watch these:
- `PuddleBoat`: keep `B.aboard`.
- `PuddleFish`: we changed the zones and added 8 fish, not `F.body` or `F.pose`.
- `PuddleUI`: `PuddleJobs` uses `UI.shout`. `PuddleOther` uses `Portal.new`, `setMe`, `update`, `burst`, `destroy`.
- `PuddleSound`: `PuddleOther` and `PuddleCore` use the loops `sea` and `rain` with a volume and a pitch.

## Your list: what's done
| Yours | State |
| --- | --- |
| 2a stuck in the tutorial | done, new test `again.py` fails on the old code and passes now |
| 2b second visit not saved | done with your fix, test added |
| 2c error when leaving early | done, test added |
| 3 cheating | at most 4,000 coins from fish, chests and jobs in ten minutes (`MOST` in `PlayerSaves`). The server still believes where a chest is |
| 3 `I.build` | done, not tried |
| 5 water portals | finished: blue holes from the boat, the foam in the bath, and an error every frame inside a blue hole (`wild()` gave `nil`). `water.py`: 58 good, 0 wrong |
| 7 job board | done: `PuddleJobs`, `RULES.job`, `Goods.JOBS`, `WorldOther.board()` |
| 1, 4, 6, 8 | open: need Studio on Patty's Mac, and Patty's yes for publishing and access |
| 7 multiplayer | open: waits for your new `PuddleRig` |
| 7 name and icon | open: Patty and Angad choose |

2 and 3 are also alone on `patty/fixes`, for putting into the place first. The rest is on `patty/water-portals`; `puddles/HANDOFF.md` there has the steps for Studio.

`tests/all.sh` now runs four at a time, about 2.5 minutes. "A crash long ago" in `saves.py` sometimes failed by chance, that's fixed too.

**Nothing of this has been in Studio.** The tests can't see looks, sound, frame rate or real physics.
