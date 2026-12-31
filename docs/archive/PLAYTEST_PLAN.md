# Playtest plan: families lead, after the 2026-11-27 sprint

Written 2026-12-12 for the owner. Play the build made from `develop` once `docs/sprint/INTEGRATION_PLAN.md` step 9 is done. Archive this page once the results are recorded.

## What this playtest has to answer

Everything since 2026-11-16 was measured with stand-in players only. These are questions only a person can answer:

1. **Do you feel needed?** Run 1 on 2026-11-16: "I just felt unneeded… meh." Families lead now comes with petitions and seasonal councils, and the target is light decisions often, with spikes of management. Is that what it feels like?
2. **Does your leading beat leaving the town alone?** The stand-ins barely did: a sensible one lost to doing nothing until it refused callings. Can you do better, and does the game show you how?
3. **Do you see trouble coming in time?** Above all the tools wall, the main way sim towns collapse, often around years 5–8. Do the cards warn you early enough to act?
4. **Do different choices make different towns?** You enjoy towns that diverge across playthroughs and mixes of culture and economics. Do two runs from one start end up feeling different?

## Setup (once, about 10 minutes)

- Launch from the main folder as usual. A new town starts with families leading.
- Pick a **middling site**: one the founding window doesn't call rich. Run 1's easy land let the town coast and hid every question above. Look at two sites before founding to see the comparison.
- Note the founding choices (compact, founders' trades). Each later run replays this start, and keeping those choices the same keeps the runs comparable, except where a run says to change them.
- After founding, save to a named slot: `start`.

## The runs

Each run plays **3 game years** from the same start: Esc > **Play this start again**, then the founding window. Save a named slot at the end of each run (`run-a`, `run-b`, `run-c`). Autosaves happen each season anyway.

| Run | How to play | What it tests |
|---|---|---|
| **A: hands off** | Esc > Town rules > turn auto-pause off. Answer nothing, build nothing, let it run (fast speed is fine). Glance at it once a season | the baseline your play is judged against (question 2) |
| **B: your way** | Play as you naturally would. Answer petitions, build commons, use the cards. Try each item on the checklist below at least once | questions 1–3 |
| **C: a different town** | Same start; change the character: the opposite stance on newcomers (welcome everyone, or only those who share the town's values), a different compact (communal or private), and a different line on callings (grant them, or refuse them) | question 4 |
| **D (optional)** | Your way on a different kind of site (forest, rocky or coastal), from a new game | does geography change your decisions |

You can skip A if time is short. Without it, though, B's result can't be compared with anything.

### Checklist for run B

- [ ] Press Z on the town map and cycle the lenses (soil, water, woods, stone & clay, pasture). Did one change where you built?
- [ ] Read a newcomer card before answering: what the family brings, and the values it shares and clashes with.
- [ ] Answer a calling petition and look at what the card says the town would lose.
- [ ] When the town reaches Hamlet, turn on standing policies (Community page) and set one rule.
- [ ] After the first hard winter, find the Winter stores options (Community page) and try one.
- [ ] Watch the tools: who makes them, and whether anything warned you before they ran short.

## Notes to keep (2 minutes after each run)

Copy this block into a note per run:

```
Run:            Site:             Game years played:     Real time:
Felt needed (1-5):
Decisions: too few / about right / too busy, and when the busy spells came:
One moment I saw trouble coming and acted:
One moment I was confused or didn't know what to do:
Something that felt unfair or broken (with the game date if you can):
Would I keep playing this town? Why:
How this town differs from the other runs:
```

The free sentences are worth more than the scores.

## Afterwards

Hand over the run saves (`run-a`, `run-b`, `run-c`, and `run-d` if played) and your notes. The playtest-analyst copies each save, never touching yours, replays it, and writes what happened: who left and why, shortages and their causes, and where your choices mattered. It also compares your runs with the stand-in players' results.

What your answers decide:

- **Question 1 or 2 fails:** leadership needs more teeth before anything else. On the shelf: the cost of neglect, the tools card, growth that rewards good play.
- **Question 3 fails:** the tools warning comes first (it is built but off).
- **Question 4 fails:** culture and economics need more pull, from cohesion and friction (parked) or a stronger compact.
- **All pass:** delete the failed experiments, merge `develop` into `main`, and pick the next direction from the sprint's opportunity list.

## Known rough edges

- Cloth, pottery, wells and the tools card are built but switched off. You won't see them.
- Winter options and Hamlet policies appear only once their problem or tier arrives. A town that doesn't get there won't show them.
- A new launch makes a new planet: there is no seed choice. Replaying covers your own start only.
- The town tops out in the low hundreds in sims. If yours grows large, the tools wall is the likely trouble.
