# Perils: when trouble comes, and why

Owner, 2026-12-31: "might be time, especially in year two, some challenges that come from weather, bandits/raiders, etc. before we implement directly on the town, lets build the systems that would determine when and why they occur. bandits should be triggered by wealth and weather or natural events from how the world is generated".

Owner, the same day: "make the world more interesting with weather patterns", "do that, further do tectonic plates", "where bandits exist should be a mix of security vs wealth ... like the market think risk/reward", and "go and get all of this in game".

**On in every new game.** A game begun before it keeps its old dice for weather and raids, in every town it goes on to found, because its world's history was worked out with them (`City.perils`, empty there).

## In one line

One weather drifts round the whole world and one set of plates shakes it; the land decides what each does to a place, bad years make hungry country, hunger makes robbers, and robbers go where there is most to take for the least risk.

## What decided it before

- **Weather** (`TownWeather`): dice, with the same odds for a desert as for a river valley. The land only softened or worsened what a season did. No year followed from the last.
- **Raids** (`TownDefense`): a roll each month from the second year, by the kind of road and the worth of the stores. Weather and the country round about had no part in it, except that a nation's bad harvest or war changed who came. A town no road or river reached was never raided.

## What decides it now

1. **The land** (`TroubledCountry`), read from the generated world: how wet and warm it is, its river, how far the sea is, woods, high ground.
2. **The world's weather** (`WorldWeather`; owner, 2026-12-31: "make the world more interesting with weather patterns", "do that"). Dry spells, wet ones, cold and storms are born somewhere, dry ones in dry country, rain and storms at sea, cold in the high latitudes. They drift with the same winds that laid down the world's rain, weaken as they cross mountains, and are gone in two to four years. So neighbours suffer the same years, a drought reaches one country after another, and bad years come together. Each winter a town hears what lies upwind, which may or may not reach it. Every 9 to 15 years comes a **turning**, when dry country drowns and wet country dries.
3. **The plates** (`RestlessGround`; owner: "further do tectonic plates"). The world generator already made its mountains, arcs and rifts from plates and threw them away; it keeps their edges now. Strain gathers along each stretch and lets go once in a lifetime or more, after some years of tremors: an **earthquake**, and a **great wave** on the coasts if it was under the sea. Where a sea floor goes under a land, or a land draws apart, there are **fire mountains**, with ash down the wind, and the greatest eruptions chill the next year all over the world.
4. **The season that makes.** Dry country fails first. A river floods after a cold winter where the ground above it is high, or in wet years. The coast takes the storms. Cold country has the hard winters and late frosts. Wooded country can burn in a drought. A town with no world round it keeps waves of its own and its nation's harvests (`NationPolicy`); with one, the nation's dice are not asked.
5. **Hunger in the country.** Each bad season, quake, wave or fall of ash adds to it and each good season takes from it.
6. **Robbery, a trade with a going rate** (`Robbery`).
   - What a place pays a robber is what can be got at there, shared among those already robbing it, by the odds of getting past its guard; less what a beating costs, and what the law takes.
   - More will rob the better it pays over an honest living. Hunger, towns near by whose harvests failed, and war cut down the honest living.
   - The going rate settles the two over every town within a walk. So riches draw robbers, guard and law turn them away, guarding one town sends its robbers to the next, and nobody robs a guarded town alone: it holds a band large enough to get past its guard, or none.
   - Robbers come and go gradually. Three or more living off a town are a band: hungry folk, deserters or outlaws, by what made them.
7. **The raid.** A band is heard of for a month, then comes one month or another, never in winter, in the first year or within half a year of the last, and is seen on the road ten days before. `TownDefense` and `TownBattle` fight it as they always have.

The first growing year is kind, as before.

## What it does to a town

- **Weather** works through `TownWeather` as before, and a flood is new: it drowns the fields by the river.
- **The ground** (`TownShocks`). A tremor only warns. A quake or an eruption breaks workplaces, damages homes, hurts people and spoils some of the stores; a great wave takes more of the stores; ash smothers a season's crops and feeds the fields for two years after; a wildfire burns a stretch of the woods in a drought. None of it takes the next month's food, so no shock alone ends a town.
- **The far towns and the crowns** have the same weather (`WorldWeather.get_crop`, `give_harvests`): a nation's bad harvest is now one that happened. Wars are still the crown's own.

## What the player sees, and can do

- **Choosing land:** the region's panel says if the ground there shakes, or a fire mountain stands near, and if it is land where robbers are likely.
- **Travellers' news,** each winter: what weather lies upwind.
- **The risk, as a price is told:** the notices give what the stores are worth against the guard, and how many more on guard would send robbers elsewhere. A card says when a band has gathered and why.
- **The choice:** pay for guard in working hands, keep less in store, pay a band off and be thought soft, or take the chance.
- **After a quake:** mend it together with wood from the common store, or leave it to each family.

## What the world does, surveyed

`tests/sim/perils_survey.gd` on worlds 61 to 63, sixty years of each. These were looked at while the numbers were set, so they describe; they don't judge.

| | World 61 | World 62 | World 63 |
|---|---|---|---|
| Years when some season fails, in 100: dry, middling, wet places | 53, 46, 52 | 43, 42, 41 | 49, 45, 45 |
| The same, after a failing year | 62 | 54 | 56 |
| How alike the rains are with a neighbour's (1 is the same), with the far side of the world's | 0.89, 0.03 | 0.86, -0.08 | 0.87, 0.06 |
| With last year's upwind, with last year's downwind | 0.52, 0.24 | 0.52, 0.17 | 0.52, 0.19 |
| A dry year, in 100 years; when it was heard of upwind | 26; 57 | 26; 58 | 27; 61 |
| Places that feel a damaging quake in sixty years | 48 of 220 | 44 of 194 | 40 of 181 |
| Places reached by a wave; by fire or ash, at most | 11; 10 | 8; 1 | 11; 16 |

Reading sixty years for a town takes 21 ms, once, when it is founded.

**Where it shakes, mended the same evening.** As first merged (39778ae) the faults lay nowhere near the ranges their plates had raised: the generator turns the whole sheet to put its seam at sea, after the plates are placed, and the edges kept weren't turned with it. Now they are. Near an edge where two lands meet, the country is 3.5 to 6.4 times as mountainous as its world on eight worlds (61 to 68); before, it was no better than chance (`tests/sim/fault_fit.gd`; a test holds it). How often places shake hardly changed, only which. The ground's rows above are from after.

**How soon a first town feels it.** Of 48 places the game offers for one (worlds 61 to 63 and 65 to 69), a quake, a wave, fire or ash strikes none within 3 years, 1 within 10, 8 within 30 and 16 within 60.

## Marks, written before the judged runs

24 worlds not used before (512 to 535), three years. The same town is built by a stand-in who does nothing and one who sees to the town every week, each with the perils and with the old dice. Beside each town the same robbers are also watched as if it had two or four more on guard, or stood in lawful or lawless country, so that only that differs.

- **Risk turns them away:** with four more on guard, at most half the bands.
- **So does law:** at least 1.5 times as many bands in lawless country (0.9) as in lawful (0.1).
- **Reward draws them:** the richer half of the towns in each year meets at least 1.5 times the bands of the poorer half.
- **Hunger makes them:** a band gathers at least 1.5 times as often in the months the country is hungry. (It was 2 while hunger was the main cause; the owner's rule puts riches and risk first.)
- **Year two is when it starts:** none in the first year; by the end of the second, 20 to 60 in 100 of the weekly towns have been raided.
- **It isn't relentless:** no town has more than two raids in a year, and at least a quarter of the weekly towns have none in three years.
- **It can be borne:** after three years the towns have at least 90 in 100 of the people they have with the old dice, the hungry share of days is at most 1.5 points higher, and at most one more town is lost.

## What the judged runs said

Run once, on 2026-12-31, at 94255fe, on worlds 512 to 535: 24 towns, three years, two stand-ins. Every mark was met, two of them only just.

| Mark | Wanted | Found |
|---|---|---|
| Four more on guard | at most half the bands | 0 against 34 (two more: 3) |
| Lawless country against lawful | 1.5 times | 1.96 times (47 against 24) |
| Richer half against poorer | 1.5 times | 30 bands against 4 |
| Gathering in hungry months | 1.5 times | **1.57 times, just,** and on only 7 gatherings |
| Raided by the end of year two, weekly towns | 20 to 60 in 100, none in year one | **21 in 100, just** (5 of 24); none in year one |
| Not relentless | two a year at most; a quarter never raided | two at most; 12 of 24 never raided |
| People after three years | at least 90 in 100 of the old dice | 103 (left alone), 100 (weekly) |
| Hungry share of days | at most 1.5 points higher | lower: 1.5 against 2.6, and 1.5 against 1.9 |
| Towns lost | at most one more | none in either |

What they don't say:

- **No earthquake, wave or ash struck any of these towns.** One world of 24 had wildfires. What a quake costs a town is checked by tests of the rules and by a picture of a forced one, not measured in play.
- **Hunger's part is thin.** Seven gatherings could as easily have been five. Riches and guard do nearly all the deciding, as the owner's rule asks.
- **No raid was driven off under the new rules.** The stand-ins never call the militia, so what a defended raid is like is for play to tell.
- **There are more raids than before:** 21 against 9 in the weekly towns, 13 against 8 in those left alone. They cost goods, not people.

## What was tried first

A first version only watched, and made bands from hunger and lawlessness, with riches and guard counted when a band chose its prey. On 24 worlds (488 to 511) riches drew them (1.9 times as many to the builder who builds ahead as to the one who does nothing) and hunger did, but hardly any came in year two (1 town of 24), and lawless country had fewer bands than lawful (0.63 a town against 0.98), because lonely country has fewer hungry neighbours. The market in robbery replaced it.
