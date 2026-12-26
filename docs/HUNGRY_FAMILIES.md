# Hungry families beside full larders

**Status:** started 2026-12-26 on `feature/hungry-families`. Nothing built. This page was written before any trace or run, so the bar can't move to fit the results.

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

## Step 2: fix the largest cause, with an off switch and its own test

The simplest change that answers it. Debt or work for food only if families already choose sensibly and still can't eat.

## Step 3: measure

Three arms on the same towns: as now, with the fix, and as now with luck dealt again (`--meta=reroll`).

- **Players:** `commune`, `old_ways`, `merchant_lord` and `free_town`, each living off its land (`@land`). They differ on who owns the food, who decides, who belongs and whether they trade.
- **Towns:** forested, balanced and marginal land, four starts each, none of them used in the trace. 48 towns an arm, eight years.

| Question | Passes when |
|---|---|
| Do fewer families go hungry? | Hungry days for each family fall by a third or more, and by more than luck alone moves them |
| Do fewer towns die? | Fewer end empty than now, and no view has more end empty |
| Is there still hardship? | Some families still go hungry in every view, and some towns on marginal land still fail |
| Does other work survive? | Wood and tools made for each person fall by no more than a tenth |
| Do world views still matter? | The four views still differ in how many go hungry, and who |

If the first or second fails, it stays off and the page says so.

**Done** when the table is filled in, the full gate is green, a save plays on the same, the player can read on screen why a family is hungry, and it is merged into `develop`.

## What these runs can't say

The players are scripts. They play the same way every time, know the rules, and never misread a card, get bored or change their minds. They say whether a town lives and whether a choice changes it. They don't say whether it is clear, tense or fun. For that, the owner's play counts for more than any number of runs. What to ask of a playthrough: did you notice families going hungry, did you know why, and did you have something you wanted to do about it?
