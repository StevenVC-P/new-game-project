# Perils: when trouble comes, and why

Owner, 2026-12-31: "might be time, especially in year two, some challenges that come from weather, bandits/raiders, etc. before we implement directly on the town, lets build the systems that would determine when and why they occur. bandits should be triggered by wealth and weather or natural events from how the world is generated".

**Built to watch only, on `feature/perils`, and off in every game.** It works out what would come and why, and keeps a log. Nothing in a town reads it: a test holds that a town lives the same with it as without. What it does to a town is the next step, and the owner's to call.

## In one line

One weather drifts round the whole world and one set of plates shakes it; the land decides what each does to a place, bad years make hungry country, hunger, war and lawless land put bands on the roads, and a band goes where there is most to take.

## What decided it before

- **Weather** (`TownWeather`): dice, with the same odds for a desert as for a river valley. The land only softened or worsened what a season did. No year followed from the last.
- **Raids** (`TownDefense`): a roll each month from the second year, by the kind of road and the worth of the stores. Weather and the country round about had no part in it, except that a nation's bad harvest or war changed who came. A town no road or river reached was never raided.

## What decides it now

1. **The land** (`TroubledCountry`), read from the generated world: how wet and warm it is, its river, how far the sea is, woods, high ground.
2. **The world's weather** (`WorldWeather`; owner, 2026-12-31: "make the world more interesting with weather patterns", "do that"). Dry spells, wet ones, cold and storms are born somewhere, dry ones in dry country, rain and storms at sea, cold in the high latitudes. They drift with the same winds that laid down the world's rain, weaken as they cross mountains, and are gone in two to four years. So neighbours suffer the same years, a drought reaches one country after another, and bad years come together. Each winter a town hears what lies upwind, which may or may not reach it. Every 9 to 15 years comes a **turning**, when dry country drowns and wet country dries.
3. **The plates** (`RestlessGround`; owner: "further do tectonic plates"). The world generator already made its mountains, arcs and rifts from plates and threw them away; it keeps their edges now. Strain gathers along each stretch and lets go once in a lifetime or more, after some years of tremors: an **earthquake**, and a **great wave** on the coasts if it was under the sea. Where a sea floor goes under a land, or a land draws apart, there are **fire mountains**, with ash down the wind, and the greatest eruptions chill the next year all over the world.
4. **The season that makes.** Dry country fails first. A river floods after a cold winter where the ground above it is high, or in wet years. The coast takes the storms. Cold country has the hard winters and late frosts. Wooded country can burn in a drought. A town with no world round it keeps waves of its own and its nation's harvests (`NationPolicy`); with one, the nation's dice are not asked.
5. **Hunger in the country.** Each bad season, quake, wave or fall of ash adds to it and each good one takes from it.
6. **People on the roads,** more each month for hunger, for towns near by whose own fields failed under the same weather, for a war, for how much this town is known to have in store, even in good years, and for how little law there is: land no crown holds, land two crowns claim, a border, no town near, somewhere to hide.
   How little law there is also decides how much of the hunger and the greed turns to robbery. A town is founded with as many already on the roads as its country keeps there.
7. **A band,** when there are enough of them: hungry folk, deserters or outlaws, by what drove most of them out. None gathers in winter.
8. **Its prey.** After a month it looks for the most to take: this town's stores, by how open the way to them is and how well it is guarded, against what else there is to rob. A poor town isn't worth the trouble. A band takes in more people for as long as it holds together, so a long hunger makes a large one. One that finds nothing dwindles and breaks up.

The first growing year is kind, as before. Each season is settled one ahead, and a band is known of at least 40 days before it comes, so everything can be seen coming by whoever looks.

**What a player could do about each cause:** keep less in store or spend it, keep a watch (it makes the country more lawful and puts a band off), or, later, feed the hungry before they turn to robbing.

## What the world does, surveyed

`tests/sim/perils_survey.gd` on worlds 61 to 63, sixty years of each. These were looked at while the numbers were set, so they describe; they don't judge.

| | World 61 | World 62 | World 63 |
|---|---|---|---|
| Years when some season fails, in 100: dry, middling, wet places | 53, 46, 52 | 43, 42, 41 | 49, 45, 45 |
| The same, after a failing year | 62 | 54 | 56 |
| How alike the rains are with a neighbour's (1 is the same), with the far side of the world's | 0.89, 0.03 | 0.86, -0.08 | 0.87, 0.06 |
| With last year's upwind, with last year's downwind | 0.52, 0.24 | 0.52, 0.17 | 0.52, 0.19 |
| A dry year, in 100 years; when it was heard of upwind | 26; 57 | 26; 58 | 27; 61 |
| Places that feel a damaging quake in sixty years | 43 of 220 | 46 of 194 | 49 of 181 |
| Places reached by a wave; by fire or ash | 4; 35 | 5; 3 | 11; 21 |

Reading sixty years for a town takes 21 ms, once, when it is founded.

## Marks, written before the judged runs

24 worlds not used before (488 to 511), three years, the same towns built by a stand-in who does nothing, one who acts weekly and one who builds ahead (`FOUNDER_BUILDS.md`), so that they differ in wealth.

- **Wealth draws them:** the builder who builds ahead has at least 1.5 times as many bands come as the one who does nothing, over three years.
- **Weather and hunger drive them:** a band gathers at least twice as often in the months when the country is hungry (want of 0.5 or more) as when it isn't.
- **Year two is when it starts:** none comes in the first year before its winter; in year two 30 to 70 in 100 of the towns meet a failed season, and a band comes to 20 to 60 in 100 of those built ahead.
- **Places differ:** lawless country (over 0.5) has at least 1.5 times the bands gathering of lawful country.
- **It isn't relentless:** no town has more than two bands come in a year, and at least a quarter of the weekly builder's towns see none in three years.
- **Everything has a cause** that is named, and was there to see at least 40 days before (held by a test).
