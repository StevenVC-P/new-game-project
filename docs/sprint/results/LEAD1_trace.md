# LEAD1: why answering towns end smaller than towns left alone

Sim-scientist, 2026-12-04. Logs only first (POL1fM_off, 15 towns x 5 stances, 12 years, base 264d26a game code with the e157af5 batch), then one traced town (rocky_highland start 0) with the answer log per month. Only `tests/sim/divergence_check.gd` changed (`--lead1-trace=DIR`: the open1 monthly line plus the month's change in `petition_counts`). No game code. No attention logs exist for POL1fM; none were used.

## Short answer

The game's "unanswered" path is not hands-off. A petition that lapses means the family goes on as it would: **every newcomer stays, no relief, no home built, no backing** (`town_petitions.gd`). So `none` is "welcome everyone, cap growth at the housing the families build themselves (25 households), never spend timber or food". Answering can only subtract from that (refuse newcomers) or add to it (build homes, give relief, build callings). Each stand-in does one of the two, and each loses:

- **selective / skills / mixed subtract**: they turn away 85-90% of newcomers. Small, safe, stunted.
- **open adds**: welcomes at 0 days and builds settlers' homes, which removes the 25-household brake and runs into the tools wall (OPEN1).
- Nothing in the stand-ins adds *value on top of* the lapse path (no one answers relief or backing in a way that is measurably better than lapsing). The levers that would let a player beat `none` either do not move people (relief, callings, council levers) or are the ones that overshoot (homes).

Verdict: mostly the **stand-ins' choices**, on a **game default that already plays the good answer** for newcomers and the housing brake. The game's part: the default is so good that there is nothing for a player to add, and the wall is invisible to the stand-ins' gates.

## Step 1: 15 paired towns, year 12 (POL1fM_off)

| Stance | mean / median people | extinct | newcomers kept | turned away | departures | hunger + cold deaths | towns reaching 80 | of those, fell below half peak |
|---|---|---|---|---|---|---|---|---|
| none | 39.5 / 31 | 5 | 238 | 0 | 221 | 102 + 109 | 7 | 2 |
| open | 21.1 / 6 | 7 | 312 | 0 | 390 | 311 + 165 | 8 | **6** |
| selective | 17.8 / 4 | 7 | **28** | **335** | 102 | 28 + 14 | 1 | 0 |
| skills | 18.1 / 0 | 8 | 61 | 271 | 128 | 43 + 22 | 1 | 0 |
| mixed | 19.6 / 0 | 8 | 61 | 295 | 127 | 42 + 18 | 1 | 0 |

(Kept = arrived minus turned away; sums over 15 towns. Births: none 801, open 849, selective 489, skills 482, mixed 507; households formed fewer in the refusing towns because there are fewer households to form them.)

**Where they diverge.** By year 2-3 in 11 of 15 towns for the selective family, year 2 in 10 of 14 for open. For selective the first thing that differs is a turn-away (the first newcomer petition: fertile 1 year 2, 6 turned away, people 13 against none's 22). For open it is a welcome plus a settler home in year 1-2 (open is *ahead* of none: balanced 1 year 2 43 against 30; marginal 2 year 2 41 against 10; forested 2 year 2 49 against 33). Some year-1 gaps (e.g. fertile 2: 19 against 24) appear before any petition differs; any act changes the day-by-day path, so a few early gaps are butterflies, not answers.

**Selective family, the loss is the turn-aways.** 335 of 363 newcomers refused, against none's 238 kept. In none the newcomers arrive mostly after year 4 and are what grows rocky 0 from 20 to 107 people. The early losses are worst where a founder exodus leaves a handful of people: marginal 2 selective has 5 people at year 2 and turns away the next arrival; none's same town drops to 6 and recovers through three welcomed arrivals a year (reaching 33 at year 10). Three towns (fertile 0, marginal 2, balanced 0/2) go extinct under selective that none does not, or recovers from. The selective hardship death count is low (42 against 211) because the towns are small, not because answering helped.

**Open, the loss is the overshoot.** Open peaks higher than none (summed peaks 1171 against 928; larger at year 2-8 in 11 of 14 divergent towns) and then falls: 6 of 8 towns that reach 80 fall below half their peak, hunger deaths 311 against 102, 58 settler homes built where none builds none (and none stops at 25 households in all 7 towns that reach 80). Open's towns reach 23-49 households. This is OPEN1's mechanism; I re-read it on a second town below and do not redo it.

**Relief, backings, callings.** Not separable from year-end logs. What they do show: relief given by the stand-ins 186 (open), 128 (selective), about 65 (skills, mixed) times against none's 0, and none's relief petitions all lapsed (6 to 28 a town) without towns starving earlier; stand-in towns that gave most relief (balanced 1 skills: 38 gives) did not end lower than ones that gave none. Relief did not visibly cost people. The traced town (below) has 1-2 relief decisions in 12 years, so it cannot test it either. Cause of death by answer kind cannot be had from these logs.

## Step 2: one traced town, rocky_highland start 0 (month by month)

Labels `LEAD1_rocky0` (none, open, selective) and `LEAD1_rocky0_gate` (open with `--tools-gate`). Traces: `test-logs/lead1/`, `test-logs/lead1_gate/`. Year 12 people: none 107, open 0 (extinct month 72), selective 37, open+gate 63.

| Month | none pop / hh / tools | open pop / hh / tools / food days | selective pop / hh / tools |
|---|---|---|---|
| 24 | 24 / 6 / 134 | 24 / 6 / 347 / 25 | 24 / 6 / 353 |
| 48 | 20 / 6 / 570 | 62 / 18 / 560 / 46 | 23 / 6 / 941 |
| 60 | 23 / 8 / 866 | 52 / 15 / 226 / 0 | 23 / 7 / 1189 |
| 72 | 42 / 12 / 1168 | 0 / 0 / 23 | 21 / 7 / 1437 |
| 96 | 89 / 24 / 1437 | - | 29 / 11 / 1833 |
| 120 | 108 / 25 / 1557 | - | 38 / 11 / 2121 |

**Selective (the answer log).** 25 newcomers turned away, 2 welcomed, 6 settlers "not now", 31 callings "not now" (7 built). The turn-aways happen while there are empty houses (2-4 standing from month 57 on) and food is 70-140 days (months 81-105). So the refusals are not forced by any shortage: the stand-in's test (holds two of the town's three commonest values, food over 30 days) fails most families. Tools stock (2277 at the end) and wood (2500) pile up unused. Town is safe and stuck at 20-40 people for 12 years. Meanwhile none lets 18 newcomers lapse into the town (months 58-136) and grows to 107, using the same houses.

**Open.** Welcomes 12 (one every ~2 months from month 30), 3 settler homes, 5 callings built. Pop 24 -> 66 in months 30-52. Food made (693 at month 46) falls below need (781) from month 46 while farms stay at 5-6 for 66 people; the 2000-unit store falls 2012 -> 392 over months 44-56. Tools cover falls 13.4 -> 1.8 months (months 40-54: stock 693 -> 306 with upkeep 17 -> 28 a month against making 34-49). At month 54-58 farm maintenance falls 100 -> 79 -> 37, food made 1143 -> 208 in four months, store 0 at month 58. People 65 -> 0 by month 72 (departures 1-2 households a month, then deaths); 19 houses stand empty at the end. This is OPEN1's chain (tools cover under about 2 months, then maintenance, then food), arriving earlier than the traced town there because food made lagged need first. The none town in the same site holds 20-23 people while open is at 60, then grows slowly and stays at tools 1500.

**Open with the tools gate (today's `--tools-gate`).** Better but not enough: 101 people at year 10 (none ~104 at that time), no extinction, but cover falls 17 -> 13 -> 5.6 -> 2.0 (months 96-132) and the town ends at 63 with 10 hunger deaths and 10 departures in year 12 (tools stock 1108 at year 8 -> 29 at year 12). Making and upkeep are close to none's at the same size (months 108-120: made 479 / upkeep 405 against none's 444 / 397), but none has a standing 1500 stock built over the quiet 25-household years and the gate town spent its stock growing through it. One town, one run: not a general result.

## Stand-in or game?

- **Stand-in:** the selective family refuses newcomers by a values test that fails nearly everyone, while there are houses and food, and has no rule that sees a deficit. The wall (tools) is invisible to every food-day gate. Open's welcome-everyone-and-build-homes is a real, plausible player; it is not a bad player, it is an unwarned one.
- **Game:** (1) the lapse default already says yes to newcomers and builds nothing, so "doing nothing" is a strong strategy; (2) the housing brake that protects none is removed by exactly the lever the game gives the player (homes for settlers); (3) the tools wall is in the game and shows its card late (OPEN1: 6.5 months median); (4) no lever ties to food-made against food-need before the store runs out, which is the first reading that moves in the open town (month 46, 12 months before famine).
- Against the owner's principle: leaderless towns do fall apart at the wall in 2 of 7 big none towns (fertile 1, fertile 2; both from 96 and 88 people), but the answering players do not beat them; the led/unled gap is negative because nothing a stand-in does is rewarded.

## Could a real player do better with today's levers?

Partly, and the data cannot say how much. The levers that exist for a player who wants more than none: welcome everyone (the lapse path already does; it is not a lever), hold the settler homes while tools cover is short (the by-law reading "tools" and `--tools-gate`), back a tools worker (`work:back`, taken up 0-1 times here), wisdoms and the release. The one gated run in the traced town reaches none's peak size but not none's stability: a player who also keeps the 25-household cap would equal none, not beat it. A player cannot beat none *within* the housing cap because the cap towns already grow at the arrival rate. A player can only beat it by getting past 25 households safely, which needs tools and farms to scale: families do not scale toolmakers (3 throughout, OPEN1) and food made lags need. So the lever that would let leadership matter is missing, not the player's skill.

## Fix directions (no code written)

1. **Mechanic: make the cost of "yes" show before the wall.** Put food made against need, and tools cover, on the newcomer and settler cards and in the by-law readings (TOOLW's outlook exists; add food balance). Today the player sees food days (healthy until 11 months before famine) and a tools card 6.5 months early.
2. **Mechanic: give leadership something to add.** Families do not take up tools or farms as the town grows (3 toolmakers, 5-6 farms for 66 people). A player's backing is the only thing that fixes it today and the stand-ins barely use it (work:back 0-1 times). Either let families respond (a FamilyInitiative term for a food or tools deficit, the design call OPEN1 already named, against the owner's "through the player" ruling) or make the work petition arrive early enough that backing it is the obvious move (a petition on a projected deficit, which `tools_deficit_work` is for; its measure TOOLWM is running). If led towns can pass 25 households and stay up while none cannot, the gap turns positive.
3. **Harness: a sensible player.** Add one stand-in that welcomes every newcomer while houses are empty or the tools and food balances hold, builds settlers' homes only while both balances are positive, and backs a tools or farm worker when a balance turns negative. Run it against none on the 15 towns. That is the experiment that says whether leadership can matter on today's levers. Do not tune the selective test further: its loss is the refusals and it should be reported as "a closed town costs about 20 people", not as a model of leadership.
4. **Harness: report stand-ins against a floor.** `none` is the lapse default (welcome all, no homes). Label it "default", not "hands-off", in results tables, and compare answering stances to it per site.

## Caveats

- Step 1 is one run per town, year-end counters only, mixed cause of death; relief and callings cannot be isolated from it. The traced town is one town (rocky 0); I did not trace a second site (fertile valley was planned and not run to keep within the slot budget; the slots were held by other batches for about 40 minutes).
- The POL1fM logs were produced at e157af5 game code plus the harness; the traced runs are on 264d26a, so the none town in the trace (107) matches the batch's none (107) but I did not verify the other stances reproduce.
- Not run twice for determinism. Skills and mixed are identical to selective in 12 of 15 towns (as POL1fM said), so the "selective family" is effectively one stance.
- A stand-in that answers relief and backing well was not run; section 3 is the proposed test.
