# Hungry families beside full larders

**Status (2026-12-26):** traced, two fixes built and measured. Together they cut hunger by two fifths but save no towns, so by the rule set beforehand **both stay off**. The measure also found families starving beside a store the player's own rules kept shut, and a card that told the player food had run out. That card is fixed. The problem, the steps and the pass table were written before any trace or run, so the bar can't move to fit the results.

## The problem

Four of 24 test towns die out by year 8, with masters or without. In one town traced earlier, about 700 food lay in some families' stores while most of the others went hungry, and 39 people became 20.

The owner's three questions (2026-12-25): do the numbers need changing, should more families take up food work, and if there is food, why don't families trade more?

## What the rules say (read, not yet seen in play)

1. A family sells only food beyond 60 days of its own eating.
2. A hungry family won't sell its winter fuel or the materials its own building waits for.
3. Food is what goods are paid in, so it has no price that rises when it is scarce. Nothing tells a family that food work pays better.
4. A family with no spare goods can't offer its work instead.

## Step 1: trace, change nothing

Follow every family that goes hungry in six towns: four that die and two that live. For each month: its work, whether it weighed food work and what decided against it, what it held and wouldn't sell, and who had food to spare.

**Done when** each hungry family-month is put down to one cause, and the causes are ranked: *no food in the town*, *food held back by the 60 days*, *nothing to sell*, *goods held back*, *chose other work while hungry*, *wanted food work and couldn't get it*. The largest cause is fixed first. If most of it is *no food in the town*, trade isn't the answer.

### What the trace found (2026-12-26)

Seven towns, six years, 3,939 days on which a family went short (`HungerWatch`, meta `watch_hunger`; players `merchant_lord` and `guild` on balanced starts 1 and 2 and forested start 3, `open_house` on forested start 3). Three died out.

| Why the family was short that day | Share |
|---|---|
| The whole town held under ten days of food | 40% |
| Neighbours had food, none of them more than they keep for themselves | 24% |
| A neighbour could buy, and the family had nothing to sell | 17% |
| A neighbour could buy, and the family was keeping its goods for its own needs | 13% |
| A neighbour could buy, the family had goods to offer, and still no trade was made | 6% |
| The community held food and didn't give it | under 1% |

- **Mostly there isn't enough food.** Lowering the 60 days would share out the quarter that neighbours hold. It wouldn't make more.
- **Trade inside the town works.** It failed to happen on one hungry day in seventeen.
- **The hungry are mostly not farmers.** Toolmakers and woodcutters have 72% of the hungry days. A family changes its trade only after two hungry months, and most of those who looked stayed because they had built up their workshop. Until then they went on making tools with nothing to eat.
- **They starved with full purses.** In the town that died fastest, on day 89, each family had 18 to 44 coins and nobody had food to sell. A new family's purse is worth about a month of its food.

## Step 2: fix the largest cause, with an off switch and its own test

The simplest change that answers it. Debt or work for food only if families already choose sensibly and still can't eat.

### What was built

1. **A hungry family looks for food** (`FoodSearch`, `food_search`). A family that went short, and doesn't already work at food, gives half its day to the woods and the water until it holds ten days of food. What it finds follows the season, the land and how many look: two of a family of four fed in summer, hardly one in winter. It costs half its own work and wears down the town's game and fish.
2. **Hungry neighbours send for food** (`NeighboursCart`, `neighbours_cart`). When families are short and no one in town sells, they put their coins together for a cart of food from another town and share it by what each put in. Only coin is spent. Families' own carts, tried on 2026-12-25 and left off, sold wood and tools they needed and took a pair of hands. Coin spent is gone, so this buys a town time once or twice, not a living.

Not built: changing the 60 days, a price for food that rises with hunger, working for food. The trace doesn't call for the first two before more food is found, and the third waits on the measure.

## Step 3: measure

First, the seven towns of the trace, played again (six years):

| | As now | Looking for food | Looking for food, and the cart |
|---|---|---|---|
| Days a family went hungry | 4.4% | 2.8% | 5.1% |
| People at the end | 205 | 292 | 192 |
| Towns that ended empty | 3 | 3 | 1 |

A town that dies stops being hungry, so the first line flatters an arm whose towns died. Between these seven, luck alone moves the people at the end by about a hundred, so this doesn't say which is better. It does say the cart has to be measured by itself.

Four arms on the same towns, set before any of them ran: as now; looking for food; looking for food and the cart; and as now with luck dealt again (`--meta=reroll`). Each fix passes or fails by itself.

- **Players:** `commune`, `old_ways`, `merchant_lord` and `free_town`, each living off its land (`@land`). They differ on who owns the food, who decides, who belongs and whether they trade.
- **Towns:** forested, balanced and marginal land, three starts each (4 to 6), none of them used in the trace. 36 towns an arm, eight years. (It was to be four starts and three arms. The fourth arm costs the fourth start.)

| Question | Passes when |
|---|---|
| Do fewer families go hungry? | Hungry days for each family fall by a third or more, and by more than luck alone moves them |
| Do fewer towns die? | Fewer end empty than now, and no view has more end empty |
| Is there still hardship? | Some families still go hungry in every view, and some towns on marginal land still fail |
| Does other work survive? | Wood and tools made for each person fall by no more than a tenth |
| Do world views still matter? | The four views still differ in how many go hungry, and who |

If the first or second fails, it stays off and the page says so.

### What the measure found (2026-12-26)

Forested and balanced land, 24 towns an arm, eight years. On marginal land all 12 towns died in every arm, so it can't tell the arms apart and isn't counted here.

| | As now | Looking for food | Looking, and the cart | As now, luck dealt again |
|---|---|---|---|---|
| Days a family went hungry | 2.84% | 2.02% | 1.65% | 3.59% |
| Against as now (95% range) | | 0.71 (0.55 to 0.92) | 0.58 (0.43 to 0.78) | 1.26 (0.95 to 1.87) |
| People at year 8 | 1,219 | 1,153 | 1,292 | 983 |
| Towns that ended empty | 7 | 8 | 7 | 7 |
| Died of hunger | 13 | 11 | 6 | 16 |
| Wood made for each person, a year | 29.2 | 25.7 | 26.7 | 29.1 |
| Tools made for each person, a year | 4.26 | 4.01 | 4.05 | 3.88 |

| Question | Looking for food | Looking, and the cart |
|---|---|---|
| Do fewer families go hungry? | No: down 29%, a third was asked | **Yes:** down 42%, in 19 of 24 towns and all four views |
| Do fewer towns die? | No: 8 against 7, one more in `free_town` | **No:** 7 against 7 |
| Is there still hardship? | Yes | Yes: 0.8% to 3.1% of days by view |
| Does other work survive? | No: wood down 12% | Yes: wood down 9%, tools 5% |
| Do world views still matter? | Yes | Yes |

**Neither passes, so both stayed off, and on 2026-12-27 their code was removed** (`git log -- scripts/domain/food_search.gd`). The people at the end can't settle it either: luck alone moves the total by more than either fix does.

- **What kills a town is where it stands.** One forested site emptied for every view in every arm. The same few sites account for nearly all the empty towns. A fix for hungry families doesn't reach that; telling the player before they settle does (the founding window's warning, `feature/honest-land`).
- **The player's reserve is a large cause.** 28% of hungry days (4,999 of 17,793) came while the community held food it didn't give, nearly all in `commune` and `old_ways`. Both keep 60 days of food back, and the rule lets a family in only after five hungry days in a month. The trace missed this because none of its three players kept so many days back.

### What was built from it

The rule is the player's, and a reserve for a worse month is a fair choice, so it stays. What was wrong was the card: it said "Food has run out" and offered farms. Now it says "Hungry beside a full store", names the rule, when it opens and how long the store would feed the town, and offers to keep less back (`KeptFoodCard`). It changes nothing in play until the player answers it.

**Done** when the table is filled in, the full gate is green, a save plays on the same, the player can read on screen why a family is hungry, and it is merged into `develop`.

## Working for food (2026-12-26, on `feature/v1`)

Built after all, as `HiredHands` (`scripts/domain/hired_hands.gd`, numbers `HIRED_*`, test `tests/hired_hands_validation.gd`), on with the whole world. The baseline of `M1_BALANCE.md` showed what the measure above couldn't: a town whose families keep most of what they make can't live without it. A hungry family gives half its day to one with 40 days of food behind it and eats from its store. The proud wait longer to ask, kin and friends are asked first, some hosts won't have it, and how it ends is remembered as a kindness or a humiliation. It learns its host's trade meanwhile.

## What these runs can't say

The players are scripts. They play the same way every time, know the rules, and never misread a card, get bored or change their minds. They say whether a town lives and whether a choice changes it. They don't say whether it is clear, tense or fun. For that, the owner's play counts for more than any number of runs. What to ask of a playthrough: did you notice families going hungry, did you know why, and did you have something you wanted to do about it?
