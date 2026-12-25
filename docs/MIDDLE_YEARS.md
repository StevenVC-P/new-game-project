# The middle years

Years 3 to 8: why led towns rose and then fell, and the three things the player can now do about it (2026-12-25; owner: "start on years 3 to 8, make player choices matter").

## What was wrong

Twenty towns followed for eight years. With a wise stand-in player they peak about year 5 and then several collapse. Farms and hands per family hold steady; wood and tools don't (median, led nation towns):

| | Year 1 | Year 8 |
|---|---|---|
| Wood a cutter brings a month | 118 | 43 |
| Wood cut a year per family | 18.9 | 3.4 |
| Tools a maker makes | 21.8 | 12.9 |
| Common tools per family (median) | 23 | 0.3 |

**The near woods are felled, and the tools, hearths and homes that wait on wood go after them.** Two earlier ideas (the goods are locked in families' sheds; the town needs to trade) each helped some towns, and neither cured it, because neither brings the trees back.

## What the player can do

All three are sprint defaults (`no_common_call`, `no_wagon_train`, `no_common_woods` turn them off), and their cards come first on the Overview, under Needs attention.

- **Call on the families' stores** (`CommonCall`). The common store lacks wood, tools or food while families hold it. Ask, buy with common food, levy, or leave it. The card names who holds most. Trust decides who gives and who hides; each levy costs more trust than the last.
- **Send a wagon train** (`WagonTrain`). Goods to the market town for what the town lacks. The player picks the goods, the wagons and who leads: a bargainer, a trusted family, an armed one. A leader who distrusts the town may skim or not come back. Robbers, mud, a glutted market and the crown's duty all take their part, and the families who go don't work at home.
- **Rule the woods** (`CommonWoods`). Fell freely; coppice (a tenth slower, and the trees come again); or plant as well, six spring days of every family's work. Families keep the rule as their ways and their trust lead them, so a government is only as strong as its standing. One caught cutting green wood is the player's to talk to, fine or let pass; let pass, more follow. The Overview warns when the woods have under five years left.

The lesson meant: the forest is lost by nobody in particular, one family's cartload at a time, and a rule saves it only if families will keep it.

## The year's tale

At each year's end the Overview tells what the year came to (`YearTale`; `no_year_tale` turns it off): who fed the town and whose hands it could least spare, by name and share; how much of the near woods still stands; what the player's decisions were and the biggest reason trust moved; how much of the stores is the community's to use; and one closing line. Every figure is counted from the simulation, and it changes nothing. Past years stay under "Years past".

## Results

**Tuning towns** (starts 0–3 on five kinds of land, in a nation, 5e3c7f1, one run each; all four arms buy on calls and send wagons):

| Woods | People y3 | y5 | y8 | Alive y8 | Wood cut a family a month, y8 |
|---|---|---|---|---|---|
| felled freely | 918 | 1,249 | 1,189 | 16 | 4.6 |
| coppiced | 816 | 1,216 | 1,214 | 15 | 5.6 |
| coppiced and planted | 774 | 1,158 | 1,416 | 16 | 9.8 |
| coppiced, breakers let pass | 843 | 1,331 | 924 | 15 | 4.7 |

**The proof, fixed before it was run** (2026-12-25): starts 12–19 on the same five lands, 40 towns nobody has tuned on, in a nation, 8 years. Arms: no player; the led player without the three new answers; the same with calls and wagons; the same with planting too.
Main test: people at year 8, planting with calls and wagons against the led player without them, paired by town (two-sided Wilcoxon, p under 0.05). Second: planting against calls and wagons alone. Towns alive, hunger deaths and families who left are told either way.

