# Player Agency B: Making Good Play Pay

Owner request 2026-11-07 (option B of "The Player's Hand"). Branch `feature/player-agency`; nothing merged or pushed. This is a working report, updated as runs finish.

## The question

The audit showed that players can damage towns far more easily than improve them. B asks two things:
1. Can a skilled player, using only existing levers, accomplish what families can't coordinate on their own?
2. Is the private compact's weakness a real economic consequence, or missing exchange and coordination?

## 1. Every existing lever, played well: the steward

The `steward` stand-in plays only through the game's own controls:
- the attentive player's appeals;
- planning: fences round fields people walk through, and storehouses by workplaces that lose time to hauling;
- a road out so traders can come;
- trading the community's surplus for what the town is short of;
- commissioning a tool mender when no one makes tools;
- marking land to till when families find no farmland;
- (from 2026-11-08) setting aside home land when room runs short.

Runs: 5 lands × 3 starts, 6 years, ordinary. Outcomes are measured beyond survival: trades worked, productive capacity, food days, household wealth and its Gini, values held and their entropy.

| Pooled, year 6 | Towns ok (of 15) | Median people | Food made | Hunger deaths |
|---|---|---|---|---|
| No player | 9 | 27 | 432,730 | 22 |
| Attentive | 11 | 43 | 571,096 | 12 |
| Steward, all levers | **5** | 3 | 318,777 | 24 |

**The skilled player did worst.** One lever removed at a time shows why:

| Steward without… | Towns ok | Median people | Food made |
|---|---|---|---|
| the tool commission | **11** | **46** | 543,549 |
| the road and trade | 7 | 33 | 413,549 |
| planning | 5 | 3 | 323,974 |
| tilling | 5 | 3 | 318,777 (never triggered) |

- **The tool commission did the damage.** A new town starts with few tools and no toolmaker, so the steward commissioned a tool mender in the first weeks. That spent wood and took a family from food in the hardest season. Families take up toolmaking themselves when they need to. This was a fault in the stand-in's policy, not the game's: B2 reruns the steward waiting until tools are nearly gone, with two months of food and the first half-year past.
- **The road out brought bandits and little trade.** It linked the town, so traders came (0 → 132 days over three years in one town). With them came raids: 22,000 units taken across 15 towns, against 161 unattended. Each lot is worth about 15 grain, so even good trading moves a few hundred units. Trade as built is too small to support specialization, against the owner's principle that it should be fundamental.
- **Planning (fences, storehouses) made no measurable difference** within six years.
- **Attentive appeals are the one lever with a clear upside:** +2 towns and +16 people at the median.

**B2, the steward corrected** (commissions tools only once they are nearly gone, with two months of food and the first half-year past; also sets aside home land):

| Pooled, year 6 | Towns ok | Median people | Food made | Raided (all goods) | Median capacity (grain a day) |
|---|---|---|---|---|---|
| No player | 9 | 25 | 432,730 | 161 | 39 |
| Attentive | 11 | 34 | 571,096 | 1,595 | 48 |
| Steward, corrected | 11 | 35 | 557,867 | **47,867** | 48 |

Played well, the levers beyond appeals add nothing measurable within six years. The road out costs about 48,000 units to bandits across 15 towns. Home land doesn't show yet, since no town reaches the ceiling before year 6; it shows at ten years (below). **Within six years, good play means good timing and avoiding harm. Beyond that, the lever that pays is home land.**

## 2. The silent growth ceiling

Every town under every player stopped at 25 households (X1, and the A runs at year 10). A new family forms only into an empty house. Homes stand only on land set aside for them, and only the player marks it; the starting land is modest by design (owner, 2026-10-31). No card said so, and no player model marked more land. So the lever with the clearest real upside, growth, was invisible and unused.

**Changed in the game (the focused B improvement):** a sidebar card, "Young families have no home to start in". It names the waiting families and offers the residential land tool when room runs short. It reads the town and changes nothing; tested in `home_wait_card_validation`.

**Measured:** the `homes` player (attentive, plus home land when room runs short) against the attentive and unattended players. 5 lands × 3 starts, 10 years, pooled; the same land and families.

| Year 10 | Towns ok (of 15) | Total people | Households, largest towns | Hunger deaths |
|---|---|---|---|---|
| No player | 7 | 504 | 25, 25, 24, 14, 11 | 25 |
| Attentive | 10 | 630 | 25, 25, 24, 20, 18 | 38 |
| **Attentive + home land** | 10 | **1,046** (+66%) | **58, 54, 53, 36, 35** | 32 |

- **Every town that reached the ceiling kept growing,** to 35–58 households. The largest fertile town went from 25 households and 99 people to 58 and 221.
- **Towns below the ceiling were unchanged,** and the same towns failed. The lever does nothing for a town that isn't held back by homes, so it is a real mechanism, not a bonus.
- **Hunger didn't rise** with the larger towns (32 against 38 attentive).
- **What the player does barely changes:** acts per 10 minutes 4.3–4.7, against 3.7–4.7 attentive. One well-timed decision every few years doubles a town's size. That is the kind of governance the owner asked for: rare, meaningful, and dependent on understanding the town.

## 3. The private compact

Families hungry while another family held food beyond its own month, as a share of all hungry family-days:

| Pooled | Communal | Shared | Shared + reserve | Private | Private + reserve |
|---|---|---|---|---|---|
| 0% | 1% | 3% | 9% | **33%** | **34%** |

**No existing lever helps a private town.** Private compact with a 30-day reserve, year 6:

| Player | Towns ok (of 15) | Median people | Food made | Median household wealth |
|---|---|---|---|---|
| No player | 4 | 21 | 268,355 | 259 |
| Attentive | 4 | 21 | 308,395 | 252 |
| Steward | 4 | 11 | 214,160 | 90 |
| Steward, corrected | 4 | 18 | 282,753 | 139 |

Appeals raise food made by 15%, but no player gets more towns off the ground. The corrected steward's road brings raids (16,900 units taken) and costs families wealth.

A third of private hunger happens beside spare food, so its poor results are as much a failure of exchange as of shortage. A hungry family can only buy food by selling goods it owns. Neighbours give only when their values move them. A family with nothing to sell has a real need and no way to make it demand. Credit is ruled out (`ECONOMY_MODEL.md`), so the missing exchange is **work for food**. V0's rerun separates whole-town shortage from access failure per month (Q3), PRIVATE_RESULTS

**Candidate for the next B step, not yet built: relief work.**
- Under any compact, the player may pay families in need with food from the commons for days of work on communal projects: roads, storehouses, tilling marked land.
- Families decide whether to take it, by their values and need.
- It uses existing systems (the commons, construction, families' choices) and coordinates what families can't arrange alone.
- It gives the commons rules a third choice beside a reserve (security) and no grants (private resources): productive investment.
