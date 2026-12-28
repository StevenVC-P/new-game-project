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

**Years have names** (`YearNames`, 2026-12-27). A year is remembered by the heaviest thing that happened in it: the year of the fire, the year the wagons left, the hungry year. What weighs heaviest depends on the town: each kind of event counts up to 0.6 more where every family holds something it touches, so soldiers remember the raid and merchants the first wagons of the same year. No name is given twice, and a year in which nothing stands out has none. The name and its picture (`assets/scenes/`) stand on the year's card, in the years past, and in the realm's telling. Nothing in the town is changed by it.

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

**It did not pass** (5e3c7f1, 40 towns, one run each):

| Player | People y3 | y5 | y8 | Alive y8 | Hunger deaths | Families left | Growing towns that lost a third |
|---|---|---|---|---|---|---|---|
| none | 1,202 | 1,961 | 2,683 | 31 | 46 | 247 | 1 |
| led | 1,598 | 2,407 | 3,317 | 31 | 174 | 305 | 8 |
| led, calls and wagons | 1,643 | 2,443 | 3,475 | 31 | 194 | 315 | 11 |
| and planting | 1,504 | 2,477 | 3,888 | 31 | 127 | 244 | 4 |

- Main test: +14.3 people a town, 21 better and 10 worse, p = 0.097. Second: +10.3, p = 0.28. Neither is under 0.05. (All of it against no player: +30.1, p = 0.014; not a test set beforehand.)
- What planting is for, it does: a cutter brings 117 wood a month in year 8 against 56, and a toolmaker 35 tools against 22.
- No player's choices changed how many towns live. Seven die in every arm, on their land.
- **Led towns fall from hunger, more than from tools** (the last column: towns of eight families or more; read afterwards). By year 8, 80 in 100 families grow or catch food in a town left alone, and 69 in a led one: the player calls hands to the watch and the crafts, and welcomes newcomers. The game warned nine months ahead in the town traced (fertile 14), and the stand-in player took no notice: it welcomed anyone while 30 days of food were in store.

So a newcomer's card, and the card for a settlers' home, now say how many people the town's work feeds against how many live there, and a stand-in that heeds it is next (`--meta=heeds_table`).

**A player who heeds the food warning** (a4249c0, starts 0–7, 40 towns, one run each; starts 0–3 are tuning towns):

| Player | People y5 | y8 | Alive y8 | Hunger deaths | Families left | Growing towns that lost a third |
|---|---|---|---|---|---|---|
| led | 2,066 | 1,814 | 26 | 149 | 452 | 19 |
| led, heeds | 1,588 | 1,829 | 26 | 44 | 318 | 18 |
| led, calls, wagons and planting | 1,975 | 2,601 | 28 | 189 | 348 | 14 |
| the same, heeds | 1,736 | 2,511 | 28 | 96 | 249 | 12 |

Turning families away while the fields can't feed them cuts deaths by half or more and slows the town, and makes no difference to its size at year 8 (p = 0.81 and 0.42) or to how many towns fall. So the guess that welcoming too many is what fells led towns was wrong; it is what kills people in them. It is a fair choice with no right answer, and it stays the player's.
Calls, wagons and planting: +19.7 people a town over the led player (21 better, 8 worse, p = 0.012), on towns partly tuned on.

**A second proof, fixed before it was run** (2026-12-25, 1cbde4c): starts 20–35, 80 towns not used before, in a nation, 8 years, two arms: the led player, and the same with calls, wagons and planting. One test: people at year 8, paired by town, two-sided Wilcoxon, p under 0.05. It is the second try at the question, so passing means "likely", and both proofs are to be told together.

**Its result: passed, on 50 towns and not 80.** Rocky highland has 22 sites and balanced land 20, so starts 20–35 held 2 rocky towns and no balanced ones; the terms were set without checking that. Both arms played the same 50 to the end, so the comparison stands, but it speaks for fertile, forested and marginal land (16 towns each). `divergence_check` now prints a SHORT line when a land runs out of sites.

| Year 8, 50 towns | Led player | With calls, wagons and planting |
|---|---|---|
| People | 4,045 | 5,289 |
| Deaths from hunger | 219 | 121 |
| Towns alive | 41 | 42 |
| Growing towns that lost a third of their families | 12 | 8 |

People a town: +24.9 (29 better, 13 worse, 8 level; p < 0.001). Only this line was the test; the rest are observations.

**Both proofs together:** the first missed (+14.3, p = 0.097), the second passed. The three answers *likely* make a led town bigger. They barely change whether it lives. They were played together, so nothing here says what each one adds.

**Why led towns shrink** (read afterwards from the second proof's 50 towns; clues, not a test). They shrink by families leaving, more than by deaths: of 349 families who left the led towns, 220 went in a month when food had run out. Those months fall from November to May. The common store then holds almost nothing (0.3 food a person at the median), so what the release holds back is not the cause. But 45% of the days families went short passed while another family held more than a month's food to spare. A call for food exists and answers this, and neither proof used it: the stand-in only buys, and food can't be bought with food. `--meta=food_ask` and `food_levy` make it answer. Being tried on the tuning towns (starts 0–7, 727c1bd); whatever it shows there is a finding to test elsewhere.

## Why grown towns make less each year (2026-12-25)

Read from 12 towns played eight years by the style `middle`: food per food workplace fell from 3.1 a day to 2.6.

- **Tools were the largest part.** Toolmakers fell from 14 to 6 in 100 workplaces, and by year 8, 43% of workplaces were worked by hand. A family weighed how many others were at a trade without weighing the town's size, so two toolmakers kept everyone else out of it for good. Now counted against the founding town's size (`crowding_by_size`, on by default).
- **Measured** on 24 sites, `middle` only, 12 of them not used before that day. In years 7 and 8, by hand: 41% to 17% on the first 12, 72% to 46% on the fresh 12; tools made per workplace up 81% and 64%; food per food workplace up 17% and 23%. People at year 8: 1,264 to 1,656, but 9 towns better, 3 worse and 12 the same (sign test p = 0.15; on the fresh 12, 3 and 3), so larger towns are likely, not shown. Hunger deaths 95 to 80. Towns alive 18 to 17: it doesn't save towns that die young.
- **Soil was a small part** (0.98 to 0.89), though worked out from its formula alone it looked like all of it. A rule for the fields (`CommonFields`: grain, beans in turn, beans and muck) was built on that guess and changed almost nothing in 8 towns. Removed 2026-12-27.
- **Good land is worth little.** Fields have farmland under half their ground and yielded in full. `good_land` made a field give 0.5 to 1.4 by its farmland. Over the tool fix: 7 towns better, 10 worse, 7 the same, and 55 to 70% of families still work at food on every land. Removed 2026-12-27: towns now live off their land by trading (`TradeLands`), which this waited for.
- **Relief is not favour** (`fair_relief`, on): feeding a hungry family was judged as favouritism. Fairer reasons, but trust and size hardly moved in the sharing towns (16 towns).
- **Food in the town isn't food for the hungry.** Most of the 7 towns of 24 that died out starved holding wood, tools or crafts, so families were given carts of their own to sell them for food (`family_carts`, removed 2026-12-27). It didn't help: on 48 matched towns (`middle`, `free_town`, `commune`) 11 did better, 16 worse and 21 the same. In the town that had held 1,370 wood, the food did come: about 700 of it stood in a few families' stores while 6 to 9 others went hungry with nothing to trade. Off, until the hungry have something to offer: their work, or their word.
