# TOOLWM measured: the tools wall answer, ON against OFF (matched)

Sim-scientist, 2026-12-04/05. Measures were fixed in `docs/sprint/briefs/TOOLW_tools_wall.md` ("Measures") and the board's TOOLW entries before running. No game code changed. Milestone 2 (ON+I) not run: slice 4 isn't built.

## Design

- **Commit** e157af5 (sprint base, detached worktree `ngg-s-runs2`). One commit, three arms, by switch.
- **Batch** (POL1dM's design): 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year --attention-log=...`; stand-ins none, policy_open (open), policy (wise). 15 towns per player and arm; one run each.
  - **OFF:** `--tools-line` only (the tools figures on the TOWN line, play unchanged).
  - **ON:** `--meta=pol1a_policies,tools_outlook,tools_deficit_work --tools-gate`.
  - **GATE:** open only, `--tools-gate --tools-line`, no tools metas.
- **Pre-batch check (readings don't change play).** On balanced and forested, open, start 0, 6 years: OFF with `--tools-line` equals the same run without the flag on every play field (people, deaths, buildings, flows, stores), differing only in the new tools fields and timing. Against POL1dM's year-6 lines (commit cf9d6f3) every play field matched too, except the forested `off_the_ground` flag at year 6, which flips to true in both the flagged and unflagged run at e157af5 (a base change since POL1dM, not the readings). The OFF pooled year-12 numbers also reproduce POL1dM exactly: none 592, open 317 people (collapse at year 7-10 as before).
- **Logs.** The first OFF runner died partway (6 of 15 jobs complete). I kept the 6 complete logs, deleted the 2 partial ones (and their attention files) and ran the missing 9 as `TOOLWM_OFF_b` (open) and `TOOLWM_OFF_c` (wise), same arguments. Analysis merges the three. Every other run.txt says "finished" (ON 15 runs, GATE 5, OFF_b 4, OFF_c 5); the first OFF run.txt has no finished line (runner died) but each of its 6 logs has 36 TOWN lines and a y12 SUM. No `.err` content and no `[DIV] INV` line in any log. No `--repeat` runs.
- **Collapse** = a year with 8+ hardship deaths (OPEN1). Lead time read from the attention logs (card "Tools will run short" against "Food has run out").
- **Files:** `docs/sprint/results/toolwm_analyze.py` (all tables below come from it) and `toolwm_extra.py`. Logs: `ngg-s-runs2/test-logs/div/TOOLWM_{OFF,OFF_b,OFF_c,ON,GATE}`, attention logs `test-logs/att/TOOLWM_*`.

## Outcomes (15 towns per row)

| Arm | Player | Year-12 people | Median [range] | Extinct | Towns with a collapse | Collapse-years | Hardship deaths /100 person-yrs | Founders' share (survivors) |
|---|---|---|---|---|---|---|---|---|
| OFF | none | 592 | 31 [0-114] | 5 | 4 | 5 | 3.25 | 0.785 |
| OFF | open | **317** | 6 [0-117] | 7 | 11 | 21 | 7.17 | 0.761 |
| OFF | wise | 400 | 6 [0-144] | 7 | 7 | 10 | 5.30 | 0.782 |
| ON | none | 579 | 18 [0-114] | 5 | 4 | 6 | 3.34 | 0.783 |
| ON | open | **299** | 7 [0-117] | 7 | 7 | 10 | 4.63 | 0.791 |
| ON | wise | 303 | 0 [0-132] | 9 | 4 | 9 | 4.41 | 0.765 |
| GATE | open | 406 | 15 [0-102] | 6 | 5 | 8 | 4.36 | 0.785 |

Open, people by year (sum): OFF 292, 387, 457, 614, 741, 840, 841, 839, 632, 369, 310, 317; ON 287, 378, 461, 539, 623, 730, 769, 716, 608, 424, 339, 299; GATE 285, 383, 457, 550, 622, 708, 725, 738, 619, 455, 403, 406. ON and GATE grow slower to a lower peak (730-769 against 840) and still fall after year 8; the fall is shallower in deaths, not in people.

## Targets

| # | Target | Result | Verdict |
|---|---|---|---|
| 1 | Open: year-12 people up, collapses down, ON vs OFF | People 317 to 299, mean change -1.2, better/worse by 5+: 2/5, p 0.45. Collapse-years 21 to 10; towns with a collapse 11 to 7; fewer/more collapse-years in 7/1 towns, p 0.070. Hardship deaths 7.17 to 4.63 per 100 person-years | **Not met.** People did not rise. Collapses fell by half but the sign test misses 0.05 (0.07) |
| 2 | Lead time: first "Tools will run short" at least 12 months before "Food has run out" in at least 2/3 of collapsing ON towns | Literal definition (first onset at any time before the famine month): 10 of 11 collapsing towns (open 5 of 6, median 38 months; wise 2 of 2; none 3 of 3). Strict reading (the card still showing within 2 months of the famine, lead from the start of that continuous run): open 2 of 6, wise 0 of 2, none 0 of 3. In 8 of 11 the card had gone off before the famine | **Met as written; fragile.** See "Reading the lead" |
| 3 | No crying wolf: in towns that never collapse, the card shows in under 25% of months | ON, 30 non-collapsing towns: 24.0% of months pooled (none 8.9%, open 34.9%, wise 30.8%); 17 of 30 towns above 25%. Half of all card-months are in months 1-12 (50.0% of those months, against 20.3% after month 12) | **Borderline.** Pooled 24.0% just passes. It fails for the led towns (31-35%) and early game |
| 4a | The wall stays for the unled: ON none crashes in 3+ of towns reaching about 25 households | 5 of 15 none towns reach 25+ households; 3 of those collapse (OFF: 6 reach, 4 collapse). none still crashes: fertile_valley 1, forested 1 and 2 | **Met (exactly 3)** |
| 4b | Led/unled gap wider in ON than OFF | Year-12 people, led minus none: open -275 to -280, wise -192 to -276 (led towns lag none more, not less). Hardship deaths per 100 person-years, led minus none: open +3.92 to +1.29, wise +2.06 to +1.07 (the gap in deaths narrowed because led towns lose fewer, none's rate is unchanged at 3.25 to 3.34). Paired people: open - none -18.3 (OFF) and -18.7 (ON), p 0.34 and 0.39 | **Not met on people; deaths gap narrowed (the led improved)** |
| 5 | No dominant setting: none does not beat open and wise on year-12 people, hardship deaths and founders' share all at once | ON: none best on people (38.6 a town against 19.9 and 20.2) and deaths (3.34 against 4.63 and 4.41), open best on founders' share (0.791 against 0.783, 0.765; none 0.783) | **Met** (none does not take all three), but open does not win people and lose founders' share as hoped; none leads on two of three, as in OFF |
| 6 | GATE vs ON for open | Year-12 people ON 299, GATE 406; GATE minus ON +7.1, GATE better/worse by 5+: 6/2, p 0.29; identical in 7 of 15 towns. Collapse-years 10 vs 8; towns with a collapse 7 vs 5. GATE against OFF: 317 to 406, 5/3, p 0.73 | **The petition is not what answers.** Stopping growth alone (GATE) does as well or better than ON on people and collapses. Noise-sized, reported as the brief says, not tuned |

Side check: wise ON against OFF, year-12 people 400 to 303, mean -6.5, better/worse 1/8, p 0.039. The one significant paired result is a loss. None ON against OFF: 592 to 579, 0/1, p 1.0 (none's play is almost untouched; a few towns differ).

## Reading the lead (target 2)

- The lenient number uses the first onset at any earlier time. Several of those onsets are month 0-9 (balanced 2, fertile_valley 2, marginal 2, and some none towns show the card from month 0), so a 76-month "lead" is the card sitting on in a tiny early town, not a warning of the later famine.
- Where the card's run starts well before a famine and is still up at it, the lead is real: balanced 2 run from month 49 to F 76 (27), fertile_valley 2 from month 51 to F 74 (23). Marginal 1 had 4 months.
- In most collapsing towns the card is off again before the famine (the petition got a backing, or the store read long enough for a spell), so a player watching only the card would not have it up when it matters. Target 2 as written passes; whether the card is a dependable early warning is not shown.

## Costs to watch

| Arm | Player | Food made / need, y12 (survivors) | Farms y12 (mean, survivors) | Farms y6 (mean) | Food days y12 | Work petitions a council (all work / councils) | Toolmakers y12 (mean, survivors) | Town-years with 3+ toolmakers | Tools petitions brought / backed / taken up |
|---|---|---|---|---|---|---|---|---|---|
| OFF | open | 1.021 | 15.8 | 8.7 | 38 | 0.06 (45 / 705) | 1.4 | 42 | 26 / 26 / 8 |
| ON | open | 1.055 | 12.6 | 7.4 | 140 | 0.51 (358 / 705) | 1.6 | 70 | 207 / 166 / 99 |
| GATE | open | 1.039 | 12.9 | 7.5 | 91 | 0.07 (52 / 705) | 1.0 | 31 | 38 / 23 / 8 |
| OFF | wise | 1.022 | 12.6 | 6.9 | 37 | 0.08 (55 / 705) | 1.5 | 25 | 30 / 30 / 11 |
| ON | wise | 1.069 | 11.8 | 6.1 | 142 | 0.44 (308 / 705) | 1.8 | 46 | 182 / 144 / 73 |
| OFF | none | 1.040 | 13.5 | 6.5 | 64 | - (29 / 0) | 1.2 | 36 | 29 / 0 / 0 |
| ON | none | 1.040 | 13.5 | 6.5 | 65 | - (122 / 0) | 1.1 | 36 | 122 / 0 / 0 |

- **Farms and food:** ON open has 3 fewer farms a surviving town at year 12 (12.6 against 15.8) and 1.3 fewer at year 6, while the food ratio is not worse (1.055 against 1.021) and food days are far higher (140 against 38, but over fewer, smaller towns). The farmers moved are paid for in fewer households (90 against 106), not in famine.
- **Work petitions:** one a council in two, up from one in sixteen (open 0.06 to 0.51, wise 0.08 to 0.44): the pause cost the brief worried about is real. Tools petitions brought: open 26 to 207, of which 166 backed and 99 taken up (taken up, the families did turn to toolmaking). The stand-in none brings 122 and answers none.
- **Toolmakers:** surviving ON towns hold 1.6 (open) and 1.8 (wise) toolmakers at year 12 against 1.4 and 1.5; town-years with three or more rise from 42 to 70 (open). The wall's cause is answered in count, but not enough to raise people.
- **Toolmakers' tenure** was not measured per family: the TOWN line has no occupation-change count, so this is a gap. The count above is the proxy. Slice 4's `is_oversupplied` change is in ON (toolmakers are not oversupplied while the balance is negative), which fits the higher count.
- **Tick ms:** not comparable (other batches ran on the machine; medians 12-37 ms with no pattern by arm).

## What this says

- **The deficit petition and the card cut collapses but not the loss of people.** Open's collapse-years halve (21 to 10) and its hardship deaths fall by a third, yet year-12 people stay at about 300 against 317. ON open peaks lower (769 against 841) because the gate holds growth back, and falls anyway after year 8.
- **GATE already gets that.** Holding welcomes and homes while tools cover is short gives open 406 people and 8 collapse-years with no petition and no card. ON adds the petition and costs about 0.5 work petitions a council and fewer farms, with no sign of benefit beyond GATE (GATE minus ON +7 people, p 0.29: not different from noise either way).
- **Wise is worse off with ON** (400 to 303, p 0.039): its extra answers (backing tools work, welcomes held on a tools reading) look like a cost. The mechanism is not isolated (I did not run wise with the metas separately).
- **The wall stays for none** (3 of 5 large towns still crash), so the "answered through the player" principle holds. The led towns still do worse than none at year 12, as in POL1dM; this is the larger issue and TOOLW does not change it.

## Caveats

- 15 towns, one run each; four of five sites have towns at 0 people in both arms. Survivor-only means (founders' share, farms, food days) rest on 5-9 towns and differ by arm. Only one paired people test is below 0.05 (wise, a loss). The target-1 collapse test (p 0.07) is suggestive only; several tests were run, so one in twenty would pass by chance.
- Not measured: toolmakers' tenure per family; tick cost on a clean machine; repeats for determinism. ON+I (milestone 2) not run.
- The OFF arm has three run groups after the runner died (same commit, same arguments, same seeds), merged; OFF reproduces POL1dM's year-12 totals for none and open exactly.
- Founders' share is only on the town lines of survivors; extinct towns are excluded.

## Recommendation

**Keep off by default; change before reconsidering.** The meta pair does not meet target 1 (people not up, collapse count down but p 0.07), its answer is no better than the growth gate alone (target 6), it makes the wise player's towns smaller (p 0.04), and it costs a work petition in two councils. The card has a real warning in a few towns and the unled wall is intact, but the card is on in a third of months of healthy led towns and is often off by the famine.
- Most informative next runs: (1) `--tools-gate` alone made a default stand-in rule for open and wise (the cheap result), (2) `tools_outlook` without `tools_deficit_work` to separate the card from the petition, (3) wise with each meta alone to find what costs its people. Each is 15 towns; none needs a game change.
- The card could be tuned (an episode rather than a month count, quieter before month 12), but that is a change for the director to decide, not mine to tune.
