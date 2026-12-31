# Overnight, 30 to 31 December 2026: the cards, then the opening

## The morning report

**The bad news first**
- **Leaving the ground to the families still "felt like watching, with an occasional ruling"** (the second blind player). They couldn't tell why homes stood where they did, and met one ground quarrel in a year and a half, too easy to answer.
- **The first blind player found that placing "rarely mattered" after the first layout.** I reworked it: the ground now says who would live there gladly and what others have against it, and wells and storehouses ask where too. No fresh player has tried it since.
- **At year 8 the same land planned two ways looks related, not strikingly different** (third picture).
- **Some figures still confuse:** the wood a town needs jumped from 482 to 2,833 with no reason shown, and asking families for things usually does nothing.
- I built it, so my own play proves only that it works, not that it is fun.

**What is different in a new game**
- The founding ends with **Who plans this town?**, you or its families.
- **You plan:** stake homes, fields and workplaces from a strip under the map. Families build on your stakes, or say why not and ask for other ground. Days last 5 seconds in the founding camp and 3 until the first winter ends, against 2 before.
- **The families plan:** they choose their own ground, at the old pace.
- **Each way has its own quarrels.** Yours: who got the poorer ground, and who built without leave. Theirs: two families on one spot, and nobody giving ground for a well.
- At the village the question comes back once.
- **The cards:** saying nothing now costs what "Not now" costs, every answer says its price, news is apart from questions, and most cards are at most 60 words.
- **Nothing is switched off.** Older saves have no founding choice, but the changes to the cards apply to them.

**Reworked and cut:** six kinds of quarrel became four, two a side. Asking where became part of the stake. One number, the town's way, replaced two hidden ones. The town's custom as a third answer went, and so did changing the way more than once.

**What the measure said** (scripted players)
- *The first year:* 48 towns each way. Hungry days in 100: 3.6 where families plan, 2.5 where you plan, 2.3 where you plan and never answer. None died.
- *Silence:* 36 towns each. Silent players' towns trust them less (0.24) than those of players who always say no (0.33).
- *Quarrels:* 6 towns each, six years. All but one town met a quarrel of its own way, and none more than two a year.
- *Culture:* 6 towns each, eight years. 39 homes in 100 think a town should be planned where you planned it close, and 10 where families did. Self-governing falls from 72 to 25. The other common beliefs change no more than luck changes them.
- The first two missed their marks on the first, smaller sets of towns (24 and 12). I wrote down a deciding test on fresh worlds before running it, kept the marks, and both passed.

**Pictures:** [the choice](../../media/founding/1_who_plans.jpg), [the first stake](../../media/founding/2_first_stake.jpg), [the same land at year 8, two ways](../../media/founding/3_year_8_two_ways.jpg).

**Calls you might have made otherwise**
1. Silence costs trust in your older saves too, from the day you load them.
2. Only your first town asks who plans it; later towns are the families' to plan.
3. A family waiting for your word builds anyway after 4 to 6 days, or 2 if the work feeds the town.
4. The first quarrel can come from day 10, while the camp is still going up.
5. Two families who would part as friends settle a spot without asking you.

**To answer by playing**
- The opening: *Did planning it yourself take the strangeness away, and did the two ways bring you different troubles?*
- The cards: *Did you ever feel a card had only one sensible answer?*

**To go back:** the last commit on `develop` before this night's merge is `8d04e50`.

---

For the Claude Code session that builds it, in the worktree `ngg-build` on `feature/build-the-town`. The owner is asleep. **This page answers for the product owner; don't wait for anyone.** Where it is silent, or you find something better, choose what fits `docs/BUILD_THE_TOWN.md` and `docs/GAME_VISION.md`, write the choice down under Decisions below, and go on.

This is an ordinary session, not a locked sprint: don't run `sprint.ps1`. `AGENTS.md`, `CLAUDE.md` and `.claude/rules/` hold as always.

## What you may rework

The owner, 2026-12-30: "I want to let it rework ideas from the research from Extra Credits and then test, play, and build." So the design below is a starting point, not a specification. Change how it works wherever playing it or the research shows something better, and write down what you changed and why.

**What stays, because the owner said it:**
- Who plans the town, the player or its families, is a real choice made when settling.
- It changes the culture for the long term: a leaning to planned or to independent.
- Either way, quarrels of a different kind come up, and the player has to decide them.
- A player who plans can place homes and workplaces, and the opening is a bit slower.

Also fixed: families choose their work, build and own; `AGENTS.md`'s Game Identity; the card fixes 1 to 4. The shapes, numbers, names, screens, the six quarrels and their answers are all yours to change, merge or drop, as long as each way keeps at least one good quarrel.

### The research, as questions to put to each piece

From the YouTube series *Extra Credits*, taken from published summaries and memory, not transcripts, and put here in our own words. Look an episode up if it would settle something; don't quote one you haven't read.

| Episode | Ask of what you're building |
|---|---|
| Depth vs. Complexity | How many new things must the player learn, and how many new decisions do they get for it? Fewer rules that meet each other beat more rules side by side |
| Choice and Conflict | Does the player want both things and have to give one up? If a careful player always picks the same answer, it's a sum: let families do it |
| Starting Off Right | What does the player do in the first two minutes, and does it make them want the next two? Teach by doing, one thing at a time |
| Strategic Uncertainty | Is there still something they can't be sure of when they answer, without a hidden cost? |
| Politics in Games | What do the rules reward, whatever the text says? Neither planning nor independence may be the one the numbers favour |
| Playtesting | Watch what the player does, not what they were meant to do |
| Fail Faster | What is the smallest version that could prove this idea wrong tonight? Build that first |

### The loop

1. **Rework, once, before any code.** Put `BUILD_THE_TOWN.md` to these questions and the six in the `design-brief` skill. Cut or merge at least one thing. Change the doc, commit, and start. An hour at most.
2. **Build the smallest playable piece,** with its test.
3. **Play it yourself** in the real game: `tests/visual/remote_play.gd` and `scripts/dev/play.py` (`scripts/dev/README.md`), its window open and not minimised. Found a town each way and play at least the founding year. Note each moment you were confused, waiting, or pressing without caring.
4. **Fix, rework or cut** what the play showed, then build the next piece. Two reworks of one piece at most; if it still isn't good, leave it out and say so.
5. **Near the end, a blind play or two:** a fresh agent that has seen only the screen, one planning and one leaving it to the families. Agents are for this and for checking saves before the merge, nothing else.

Your own play finds confusion, dead time and broken things. It doesn't show that the game is fun: only the owner's does. Say it that way in the report.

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

Fixes 5 to 8 are open to you too, after part B is built and played, and only where playing shows the need. 5 and 7 change rules, so they go behind a switch and stay off unless they are in part C's measure and pass it.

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

New goods, new beliefs, new pages in the panel, a return of the old builder mode, changes to food, work or building times, the roadmap's FW2 to FW8, and anything in `docs/HANDOFF.md` under Decisions that stand.

## Stop when

Everything is done; or the same failure survives two fixes and the gate can't be made green; or only owner decisions are left. Stopping early with A finished and working is a good night.

## The morning report

At the top of this page and in the last message, for an owner who doesn't read code, on one screen:
- what is different in a new game, and what is switched off and why;
- what you reworked from the design you were given, and what you cut;
- what playing it showed, yours and the blind plays', bad news first;
- what the measure said, with how many towns;
- three pictures: the founding choice, a founding with stakes, and the same land at year 8 laid out two ways;
- the calls you made that the owner might have made otherwise, five at most;
- one question for each feature, to answer by playing. For the opening: *Did planning it yourself take the strangeness away, and did the two ways bring you different troubles?*

Then bring the docs up to date in the same commit: `HANDOFF.md`'s table for the owner, `BUILD_THE_TOWN.md` (as built), `DECISION_CARDS.md` (what was fixed), `TOWN_UI.md`, `ARCHITECTURE.md`, `TESTING.md`.

## Decisions made during the night

- **The design was reworked before any code** (22:31 to about 23:15): one verb (the stake), one number (the town's way), two quarrels a side in place of three. What was cut and why is a table in `BUILD_THE_TOWN.md`.
- **A silent planner's families wait 6 days in all, not 6 days each in a queue:** six families asking in turn would have kept the last one in a tent for five weeks.

- **The choice is the founding window's own last page,** because beside the founders and the land it would have been one question among many.
- **Only a player's first town asks who plans it.** Daughter towns keep today's rules: one weighty choice, met once, is enough to judge tonight.
- **Homes begin at the pace of families-led towns, two a week,** so that planning changes where, not how fast.
- **Families that govern themselves wait 4 days, others 6:** otherwise "built without leave" came from the player being busy, not from who the family was.
- **A family that changes its work later uses a stake if one suits, but doesn't ask:** asking for every change was noise.
- **The first quarrel may come from day 10, not 30.** At day 30 the founders' homes stood, and the ground was no longer worth quarrelling over.
- **"Built without leave" is raised only while the walls go up.** The game can't take down a finished house, so later the card had one answer.
- **Paying is a debt when the store is bare,** and taking ground unpaid is always offered and costs twice the trust. An answer that vanishes when you are poor hides the choice.
- **Agreeing to a family's spot doesn't move the town's way.** With it counted as "each for itself", a town whose player agreed to all of it ended as independent as one nobody planned.
- **A spot given to someone else counts as poor ground.** Without it, a player who agreed to everything never met a quarrel.
- **Tuning on worlds 211 to 213, measuring on 301 to 312.** After a defect was found on 303, 304 and 306, six fresh worlds (313 to 318) were added to check the repair.
- **Asked-for work counts as taken** (found by the measure). Planned towns went hungry because each family chose its trade blind to what the others had asked for.
- **After the first blind play** ("choosing where things go rarely mattered"), one rework of stakes: the strip says what the ground under the pointer is worth and to whom, the town's own works ask where, and Planning puts a work's mark in your hand in place of naming an area.
- **After the same play,** one rework of *the poorer ground* ("it felt like a fee"): both plots shown, what the ground is for named, no grievance about the walk from a tent, and *Let them start again* while the walls go up.
- **Work that feeds the town waits 2 days for an answer, not 6,** and is never "built without leave": silent planners' towns lost their first harvest by it.
- **Three old faults mended because planning made them hurt:** families no longer plant a wood within 2 tiles of a building; the warning about the woods waits for the hamlet unless they have less than a year left; the trader's list says "dried fish", not "dried_fish".
- **After the second blind play:** two families who would part as friends settle a spot between them, with no card, since the card's answer was plain (about 4 pairs in 100). A family waiting for your ruling no longer counts as having "found nowhere to build", and the card asking families-led towns for home plots is gone.
- **One figure for food in store,** in the bar, the page and the card. Both blind players stopped trusting warnings because the figures differed.
- **The opening's mark for a planner who never answers is decided by a test written down before it was run** (01:00). On 24 worlds such towns were 15% hungrier in year one than where families plan, past the mark of 10%, and one town made all the difference. So: 48 worlds never used (325 to 372), one year, families, sensible and silent, the same mark, and nothing changed afterwards. If silence misses it there, asking ships off and only stakes remain.
- **The silence mark gets the same treatment.** On 12 worlds the silent player's towns held 0.50 trust and the honest player's 0.39: missed, by less than luck moves it. Counted directly, silence cost those towns more trust (19.5) than "no" did (15.2). So: 36 fresh worlds (325 to 360), four years, silent and honest with the switch on, the same mark to the letter, decided once. If the silent towns hold more trust there, `silence_counts` ships off.
- **Both deciding tests passed** (about 01:20), so silence costs and asking where ship on. Silence: 0.24 trust against the honest player's 0.33. The opening: 2.3 hungry days in 100 against 3.6 where families plan, on 48 worlds.
- **The culture mark is read as passed, and reported as half a pass:** the beliefs the founding teaches moved far more than luck moves them, but which beliefs are commonest didn't. Switching the teaching off would undo what the owner asked for.
