# How families produce work: audit and proposal

**Status:** steps 1 and 2 built 2026-12-25 (`SecondCraft`), off by default and on with the whole world; the owner took the five recommendations that day. Steps 3 to 5 are not built. As built: see the end.
**Why now:** the product lines are in ([PRODUCTION_LINES_AS_BUILT.md](PRODUCTION_LINES_AS_BUILT.md)), and a six-family town never took one up because every family already had a job.

## How it works today

| | Today | In the code |
|---|---|---|
| Jobs | One family, one holding, making that holding's goods | `Household.update_labor_capacity` |
| Hands | Two adults are a full family; one works at half | `City.get_family_labor_factor` |
| Older children | One extra unit every fourth day | `City.apply_older_child_support_output_modifier` |
| Grown children at home | Eat, but add no work: `working_adults` never rises above two | `Household.age_child_cohorts` |
| The day | Travel, help on building sites and side work come out of it; the holding gets the rest | `City.get_work_time_factor` |
| Side work | 10 to 30% of the day, at hand work's rate, in four kinds only: garden, firewood, mending, spinning and weaving | `HouseholdEconomy.SECONDARY_WORK` |
| Having enough | A family eases off, down to 55% output. The time saved goes to nothing | `HouseholdEffort` |

## What goes wrong

From one smoke town (forested site, six families, 27 people, three years, nobody leading, product lines off):

- Four families farmed, one cut wood, one made tools.
- The toolmaker made **764 tools, and the town used 292**.
- **1,528 of the 2,378 wood felled went to workshops,** nearly all of it into those tools. About 940 of it went into tools nobody used.

So the town was short of a way to redirect work, not of work. A town this size needs a tenth of a tanner and a quarter of a cooper. Today it can only have a whole one or none.

This is one town, so it shows the mechanism and not how common it is.

## Proposal: one main living, and a second craft at home

A family keeps one main living. The time that living doesn't need goes into a second craft, done at home by hand. When the town wants enough of that craft, it becomes a family's main living, with a workshop. That gives every product tree its simple start.

1. **Enough is enough.** A workshop that has made what the town, its homes and the traders want stops for the day, and the time is freed.
2. **A second craft.** Side work widens from four kinds to any hand craft the town's land and materials allow: whittling, tanning, candles, cheese, brewing, rope. The family chooses it by its needs, values and skill, as it chooses side work now.
3. **More hands, more work.** Grown children at home count as workers. Their time goes to the second craft first, since a field or workshop has only so much room.
4. **The year has a shape.** Fields need most hands from spring to harvest and few in winter, so winter becomes the craft season. A farm's yearly harvest stays the same.
5. **Craft becomes trade.** Practice already teaches skill, and skill already draws a family to that work. Once the town and its traders want more than spare time can make, a family takes the craft up in full.

**What the player gets:** councils, wisdoms and backing can steer what a town does with its spare time. That is a cultural lever on what a town becomes known for, and it is how two towns come to differ.

**What it costs:**
- Towns get more productive, so scarcity softens. Food must stay hard, which means the second craft can't make field crops beyond today's garden.
- More goods in small amounts means more for the player to read, so the Families page must stay simple.
- Every pinned balance result will move once this is on by default.

## Order

- **First build: 1 and 2 together,** off by default. Alone, 1 only makes families idle, and 2 has no time to use. It is done when a six-family town makes several of the lines' goods without going hungrier.
- **Then 3, then 4.** Each is its own switch.
- **5** mostly exists. Check it once 1 and 2 run.

## Decisions

1. **One main living plus one second craft at a time.** *Recommended: yes.* It keeps "one primary responsibility". Several crafts at once would be truer to life but hard to follow.
2. **How much of the day the second craft may take.** *Recommended: up to half, and only time the main living doesn't need.* Today's limit is 30%.
3. **Grown children at home count as workers.** *Recommended: yes.* The October decision that family size changes output stands; this applies it to them.
4. **A workshop stops at enough.** *Recommended: yes, counting what traders buy as wanted,* so a town can still specialise and sell.
5. **Winter as the craft season.** *Recommended: yes, after 1 to 3.*

## As built (steps 1 and 2, 2026-12-25)

`scripts/domain/second_craft.gd`; numbers `CRAFT_*` in `economy_balance.gd`; test `tests/second_craft_validation.gd`. Needs the product lines. Harness: `--meta=product_lines,second_craft`.

- **Step 1 was already there** with the product lines on: a workshop with all the town wants made stops for the day (`ProductLines.take_day`). The second craft uses that time.
- **Time to spare** is that, plus the ease of a family that has enough (`HouseholdEffort`), up to half a day. Ease costs the main living nothing, since the family already makes less for it.
- **The crafts:** baskets, rope, candles, leather and cut stone, by hand. Cheese and brewing are left out: a second craft neither makes food nor uses it.
- **Its make is its own,** as with other side work, and it learns the trade by doing it.
