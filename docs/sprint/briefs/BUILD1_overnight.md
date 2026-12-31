# Overnight, 30 to 31 December 2026: the cards, then the opening

For the Claude Code session that builds it, in the worktree `ngg-build` on `feature/build-the-town`. The owner is asleep. **This page answers for the product owner; don't wait for anyone.** Where it is silent, choose what fits `docs/BUILD_THE_TOWN.md` and `docs/GAME_VISION.md`, write the choice down under Decisions below, and go on.

This is an ordinary session, not a locked sprint: don't run `sprint.ps1`. `AGENTS.md`, `CLAUDE.md` and `.claude/rules/` hold as always.

## The order

Each part is finished, tested and committed before the next begins. If the night runs short, stop at the end of a part.

### A. The cards (`docs/DECISION_CARDS.md`, fixes 1 to 4)

1. **Silence counts as an answer.** A family's request that lapses costs what "Not now" costs, relief included, and the family remembers it was never answered. Start at `TownPetitions.expire`, `apply_answer` and `get_lapse_line`.
   - The card says it from the day it opens, and says it louder in its last 5 days.
   - One family can take this cost at most once a season, so silence hurts and doesn't spiral.
   - No cost where carrying on is a fair answer: the council (the course stays), ordinary trade offers, and anything a standing answer covers.
   - A newcomer left waiting goes away as if turned away, and those who wanted it to stay mind as they do then.
   - Put it behind a switch, for the measure in C.
2. **Every answer says its price,** "no" included, relief first. Read it from the same number the rule uses.
3. **Questions and news part ways.** *Needs attention* holds only what can be answered. The rest goes in a short *What happened* beneath, and a danger with something to do about it stays above.
4. **Shorter cards.** At most 60 words before answering, buttons included, and the rest behind "more": hunting ground, council, newcomer and food first. A price is never behind "more". Check the count with `tests/sim/card_count.gd`.

Fixes 5 to 8 are not approved. Leave them.

### B. The opening (`docs/BUILD_THE_TOWN.md`)

Build in this order, a commit each:
1. **The choice at the founding,** its two cards, and what it teaches from the first day (`LivedBy`).
2. **Stakes and the Build strip,** with who takes them.
3. **The family that asks where,** on the map.
4. **The quarrels, one for each way first:** *Built without leave* and *One spot, two families*. Then the other four, in the doc's order.
5. **The slower clock** and the matters that wait.
6. **The founding remembered:** who really chose, what shape, later homes, and the telling.
7. **The question at Village.**

If time runs short, 1 to 5 with one quarrel on each side make a whole game to play. Never merge the choice with quarrels on one side only: the owner asked for trouble **either way**.

Where to start:
- New system in its own file under `scripts/domain/` (suggested: `founding_stakes.gd`). `main.gd` only forwards clicks.
- `TownCommissions.is_retired_tool` is what stops the player placing. Don't simply reopen it: the player's old request path hands a workplace to the best-suited free family (`TownConstruction.find_family_for_workplace`), and that is assigning. A stake is a mark that a family's own request goes to: `FamilyDevelopment` through `HomeSites.choose` for homes, `FamilyInitiative.take_up_work` and `choose_site` for work, `TownCommissions.site` for commons.
- Home plots exist already (`TownConstruction.designate_plot`). Reuse them.
- Every workplace starts as hand work, so a stake for a farm is taken by its hand-work building.
- The clock is `SimulationClock.day_seconds_at_1x`. No rule may read it.
- `FirstYearGuide` and `GrowingMenus` lead a new player. Add no question to the first morning.
- Quarrels: ask through `TownPetitions` as other requests do, remember through `HouseholdMemory` and `TownSocial`'s disputes, and give `GreatQuarrels.weigh` the lasting ones as a cause. `FamilyInitiative.contest_for_land` finds two families on one spot already. Don't build a second quarrel system.
- `LivedBy.get_institutions` is where a way of life begins to teach. The strengths go in `economy_balance.gd`, near `TENURE_FELT`'s.

### C. The measure

Write the marks into the doc before the first run and don't move them after. Use worlds and sites not used for tuning, the same for every arm. At most four Godot processes, and none started while another session is running a batch.

| Question | Arms | Mark |
|---|---|---|
| Does silence cost too much? | The switch on and off, for a silent player, one who answers "Not now", and a sensible one | On, the silent player does no better than the honest one. The sensible one is within noise. No more than 1 town in 12 is lost to it |
| Can the opening hurt? | Families plan; the player plans sensibly; the player plans and never answers | Hungry days in year one no more than 10% above where families plan, and no more towns dead |
| Do the two ways bring different trouble? | The same towns, families plan and player plans, to year 6 | Most towns meet at least one quarrel of their own way by then, none meets more than three in a year, and no single answer is taken as best in every town by the ten world views |
| Does the founding reach the culture? | The same founders on the same land: planned close round a heart, planned each by its work, planned by the families; to year 8 or later | Homes that think a town should be planned are clearly more common where it was planned, and the commonest beliefs differ between arms by more than the same town does with its luck dealt again |

- Size it to what is left of the night: 12 sites an arm for the first two, 6 for the others, fewer if you must, and say so.
- **If a mark is missed,** find the cause with a switch and try at most twice to fix a defect. Don't retune until it passes. What missed ships off, and the report says so.

## When to merge

- Merge into `develop` and push when the full gate is green, with whatever passed its marks on by default in new games and whatever didn't switched off. The owner plays from `develop` in the main folder.
- If the gate isn't green, leave it all on the branch and push the branch.
- `main` is never touched. In the main folder the owner has a changed `project.godot` and four untracked files: leave them. If the merge would touch them, don't merge there; push the branch and say so.
- Keep the last commit before this night's merge named in the report, so the owner can go back to it.

## Not tonight

New goods, new beliefs, new pages, a return of the old builder mode, changes to food, work or building times, the roadmap's FW2 to FW8, and anything in `docs/HANDOFF.md` under Decisions that stand.

## Stop when

Everything is done; or the same failure survives two fixes and the gate can't be made green; or only owner decisions are left. Stopping early with A finished and working is a good night.

## The morning report

At the top of this page and in the last message, for an owner who doesn't read code, on one screen:
- what is different in a new game, and what is switched off and why;
- what the measure said, bad news first, with how many towns;
- three pictures: the founding choice, a founding with stakes, and the same land at year 8 laid out two ways;
- the calls you made that the owner might have made otherwise, five at most;
- one question for each feature, to answer by playing. For the opening: *Did planning it yourself take the strangeness away, and did the two ways bring you different troubles?*

Then bring the docs up to date in the same commit: `HANDOFF.md`'s table for the owner, `BUILD_THE_TOWN.md` (as built), `DECISION_CARDS.md` (what was fixed), `TOWN_UI.md`, `ARCHITECTURE.md`, `TESTING.md`.

## Decisions made during the night

*(The session writes them here, one line each with the reason.)*
