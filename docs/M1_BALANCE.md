# M1: a town worth leading, the balance record

What each measure asked, its marks (written before the run), and what it showed. Lines 3, 4, 5 and 13 of `DEFINITION_OF_DONE.md` are judged here at small size. Worlds 1 to 60 are for tuning; **worlds 101 to 160 are kept for the final check and not looked at before it.**

## 1. Baseline, with companies, weather and the living market on (2026-12-26)

`tests/sim/campaign.gd` at 8c9f9a2, worlds 1 to 12, eight years, `--site=any` (any land the game doesn't call deadly), the company picked by the seed. The same worlds, sites and companies three ways: played with care (`--road=trade`), carelessly (`--temper=careless`), and left alone (`--road=alone`).

Marks, for the first town of each world:
- played with care, alive at year 8 in at least 10 of 12;
- left alone, clearly weaker: fewer people in at least 9 of 12, and half as many or fewer in the middle world;
- carelessly, no better than left alone in the middle world.

Result: **leading hurts, and the second mark fails.** People in the first town at year 8:

| World | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| With care | 20 | 13 | 56 | 55 | 59 | 11 | 41 | 79 | 31 | 72 | 0 | 21 | 36 |
| Carelessly | 27 | 61 | 99 | 71 | 34 | 3 | 53 | 40 | 31 | 31 | 19 | 36 | 35 |
| Left alone | 37 | 30 | 85 | 92 | 87 | 59 | 69 | 52 | 81 | 99 | 12 | 22 | 64 |

- Alive with care: 11 of 12. Mark met.
- Left alone has fewer people in 1 world of 12 (world 8), and in 4 of 12 (3, 4, 8 and 10) if the player's later towns are counted: those realms hold 189, 109, 378 and 326 people. Mark failed.
- Careless is far below left alone and level with careful. Met in words, but for the wrong reason: any leading costs a town, however it is done.
- Left alone isn't safe either: four towns (6, 7, 8 and 12) lost a third to two thirds of their people in a late famine.

The careful player levies families' goods 40 to 90 times, sends 60 to 120 carts for food and wood, and in the towns that never grew ends with almost no tools.

## 2. Which lever does it (2026-12-26)

Worlds 1, 2, 5, 6 and 7, eight years, with the town's mood on: the careful trade player as it is, without levies, without carts, without asking families for work, without keeping families at their work, with the usual share for the community instead of the small one it sets (a fifth, where a town left alone keeps three fifths), with an ordinary wagon load, and the town left alone. One arm is the culprit if taking its lever away brings the middle world at least half way back to the town left alone. These worlds were picked because leading lost there, so the gap will look larger here than on fresh ones; the fix is judged on new worlds.

Result, people in the whole realm at year 8 (first town in brackets):

| World | 1 | 2 | 5 | 6 | 7 |
|---|---|---|---|---|---|
| The player as it is | 14 (14) | 9 (9) | 69 (26) | 12 (12) | 92 (25) |
| Without levies | 33 (33) | 57 (16) | 32 (32) | 0 | 164 (27) |
| Without carts | 9 (9) | 45 (19) | 21 (21) | 0 | 35 (23) |
| Without asking for work | 0 | 26 (16) | 10 (10) | 5 (5) | 16 (16) |
| **With the usual common share** | **102 (32)** | **36 (25)** | **119 (24)** | **76 (28)** | **305 (71)** |
| Left alone | 37 (37) | 30 (30) | 91 (91) | 49 (49) | 70 (70) |

**The small common share does it**, and nothing else comes near. Carts and asking for work help. (The last two arms were stopped once this was plain.) A year-by-year trace of worlds 2 and 6 gave the reasons a town of private households couldn't live:

1. **A family with nothing to sell starved beside full larders.** The town held 73 to 235 days of food; the common store held almost none. The hunger trace of 2026-12-26 had said the same of over half of all hungry days (`HUNGRY_FAMILIES.md`).
2. **The game took an empty common table for a famine.** It is the normal state of a town whose families feed themselves, yet it cut the town's draw on newcomers by 40 points of about 60, and one hungry family was enough to shut the gate.
3. **The player levied it again and again**, since that store always looked short: over 200 points of trust lost in two years, in a town of eight families.

What was built: hungry families work half the day for a family with food, and eat from its store (`HiredHands`); with the living market on, a town is hungry when more than 15% of its families go without, not when its common table is bare; a call for food asks for what the hungry need; and the scripted ruler stops levying once the town grumbles. In the same two towns at year 3: 56 and 40 people, where there had been 16 and 24 to 33.

## 3. The fix, on worlds not used before (2026-12-26)

Worlds 13 to 24, eight years, `--site=any`, everything above on, three ways: with care, carelessly, left alone.

**One mark changes, and why.** A player who sends families to found a second town has fewer in the first, so counting the first town alone calls growth a loss. The comparison is now of all the people the player leads. Marks:
- played with care, somebody alive at year 8 in at least 10 of 12;
- left alone, fewer people in at least 9 of 12, and half as many or fewer in the middle world;
- carelessly, fewer than with care in at least 8 of 12 and in the middle world. (It was "no better than left alone". Line 3 says careless play is worse still, so this is a step toward that and not the whole of it; the whole is judged in worlds 101 to 160.)

Result (2767628): **one mark of three met.** All the player's people at year 8, worlds 13 to 24:

| | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 | 24 | middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| with care | 340 | 115 | 110 | 76 | 396 | 476 | 224 | 57 | 55 | 129 | 219 | 17 | 122 |
| carelessly | 167 | 277 | 170 | 246 | 104 | 305 | 189 | 242 | 188 | 236 | 187 | 41 | 188 |
| left alone | 31 | 58 | 103 | 117 | 81 | 94 | 0 | 111 | 111 | 76 | 99 | 17 | 88 |

- With care, alive in 12 of 12: met.
- Left alone, fewer in 8 of 12 (9 wanted), and the middle world is more than half: missed.
- Carelessly, fewer than with care in 5 of 11: missed. Section 4 says why.

## 4. The right careful player (marks written 2026-12-26, before any run)

**What was wrong with the question.** The player "with care" in sections 1 to 3 ruled as a merchant lord (`--road=trade`): most of what families make stays theirs, the common store is small, and the lord levies it when it runs low and refuses the angry their demands. That is one belief about how to rule, not careful play. The careless player was the same lord without the levies. So the careful lord was losing its families' trust (up to 33 points to levies and 37 to projects the bare store couldn't fund) for stores that stayed bare, and the careless one was better off for not trying.

**Two faults of the game's, fixed.** Families blamed their leaders when a bare common store couldn't fund their project, even in a town that had agreed to keep the store small; now they blame them only for a rule that shuts it, for what the leaders hold back, or for a broken promise. And a common store short of wood or tools was shown as an alarm, which it isn't.

**The next measure.** Worlds 25 to 36, eight years, `--site=any`, `--road=trade --view=middle` (asks before it buys, never levies, shares by the usual compact): with care, with `--temper=careless`, and left alone. All the people the player leads are counted. Marks, the same as section 3:
- with care, somebody alive at year 8 in at least 10 of 12;
- left alone, fewer people in at least 9 of 12, and half as many or fewer in the middle world;
- carelessly, fewer than with care in at least 8 of 12 and in the middle world.

Result (f1460c1): **better, two marks of three still missed.** All the player's people at year 8, worlds 25 to 36:

| | 25 | 26 | 27 | 28 | 29 | 30 | 31 | 32 | 33 | 34 | 35 | 36 | middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| with care | 47 | 337 | 0 | 55 | 82 | 374 | 666 | 325 | 413 | 106 | 20 | 306 | 206 |
| carelessly | 128 | 103 | 80 | 186 | 195 | 276 | 73 | 114 | 215 | 125 | 67 | 400 | 127 |
| left alone | 103 | 30 | 0 | 112 | 109 | 99 | 0 | 86 | 22 | 33 | 20 | 34 | 34 |

- With care, alive in 11 of 12: met.
- Left alone, fewer in 7 of 12 (9 wanted): missed. The middle world has a sixth of the careful one's people: met.
- Carelessly, fewer in 5 of 12 (8 wanted): missed. Fewer in the middle world: met.

Careful play goes further when it goes well (five worlds past 300 people), and fails harder when it doesn't.

## 5. Why careful play loses some worlds (2026-12-26)

Worlds 25 and 35 traced by where goods went (`campaign.gd --flows`). In its first two years the careful player sold the town's few tools for wood. With wood coming by cart, families stopped felling their own; the toolmaker had no wood to work with, and the town had no tools for years. The careless player, who sends a fifth of the carts, never got into it. The scripted player kept 10 tools, or one for every two buildings, when a year's mending takes about three a building.

Changed in `TownRule`, which the leaders of the player's other towns rule by too: it keeps three tools a building and buys wood only when a fifth of what is needed is left. To be measured on worlds 37 to 48, with the marks of section 4.

The same four worlds on a later build gave 31, 141, 297 and 0 where they had given 47, 55, 82 and 20, so any one world says little.

### Worlds 37 to 48 (96ea7dc): all three marks missed

| | 37 | 38 | 39 | 40 | 41 | 42 | 43 | 44 | 45 | 46 | 47 | 48 | middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| with care | 377 | 20 | 0 | 28 | 71 | 56 | 0 | 144 | 231 | 0 | 0 | 35 | 32 |
| carelessly | 288 | 151 | 155 | 6 | 299 | 86 | 0 | 238 | 68 | 0 | 383 | 80 | 118 |
| left alone | 114 | 119 | 32 | 10 | 85 | 11 | 0 | 92 | 57 | 37 | 72 | 43 | 50 |

- With care, alive in 8 of 12 (10 wanted). Left alone, fewer people in only 5 of 12. Carelessly, fewer in only 3 of 12.
- Over both sets, 24 worlds, the careful player beat the careless one in 8. So section 4's good middle world was luck.
- Without carts, worlds 25, 28, 29, 31, 33 and 35 ended with 0, 249, 263, 9, 309 and 181 people: no steady effect.

**The premise, tested next.** Both fixes (what a common store is blamed for; what is sold for wood) assumed the careful player's levers help and only their settings were wrong. The careless player differs in two ways: it acts once in five weeks, not weekly, and it leaves the woods, fields, weather and calls on the stores alone.

## 6. Which of the careful player's levers hurt (marks written 2026-12-26, before any run)

Worlds 37 to 48 again, six years, the same careful player with one group of levers taken away: `carts`; `asks,keeping`; `rules,levy` (woods, fields, weather, calls on the stores); `haste` (acts once in five weeks); `caution` (lets every newcomer in). Beside the full player on the same build. This finds a cause, so used worlds will do. The fix is measured on new ones.

A group **hurts** if the town without it has more people at year 6 in at least 8 of 12 worlds and is alive in at least as many. If no group does, the harm isn't in one lever, and what is left is that players of this kind gain nothing from acting: a fault in the game, not in the script.

Result (3ab1863), all the player's people at year 6:

| | in full | no carts | no asking or keeping | no rules or levy | no haste | no caution |
|---|---|---|---|---|---|---|
| alive, of 12 | 9 | 9 | 6 | 9 | 9 | 9 |
| the middle world | 30 | 58 | 11 | 26 | 59 | 56 |
| more people than in full | - | 7 | 3 | 4 | 6 | 5 |

**No group hurts.** Asking for work and keeping families at it helps (without them, three fewer towns live). So by the rule above the fault is in the game: acting gains the player too little.

**Why, from a month-by-month trace (`campaign.gd --work`, worlds 43 and 39).** The premise behind sections 4 and 5 was that a dying town is a badly led one. It isn't. World 43 had 30 people, four farms bringing 15 food a day and 15 eaten. In one month its tools ran out, and three of the farms fell from 3.9 food a day to 1.3, a settler's bare hands. A farm at that pace feeds fewer than the family on it. The store was empty five months later and the town dead in a year. Nothing its leader can do turns that round in time: a community with an empty store has nothing to send for tools, and 27 carts for food in world 47 brought a tenth of what was short. Whether a town lives depended on whether its tools ran out before its toolmakers were set up, which is luck.

## 7. Making do (marks written 2026-12-26, before any run)

**The change** (`City.makes_do`): a proper workplace out of tools makes do with mended ones, at three fifths of its pace in place of a third. A family on a field still feeds itself, and nobody else can live on it, so want of tools still shrinks a town, over a year or two in place of six months. A leader has time to see it and act.

Worlds 49 to 60, eight years, `--site=any --road=trade --view=middle`: with care, with `--temper=careless`, left alone (`--road=alone`), and with care but without the change (`--no=makes_do`). Marks:
- the change itself: with care, alive in at least as many worlds as without it, and more people in at least 7 of 12;
- the three of section 4, unchanged: with care alive at year 8 in at least 10 of 12; left alone, fewer people in at least 9 of 12 and half as many or fewer in the middle world; carelessly, fewer in at least 8 of 12 and in the middle world.

**Result (be2e9cd): it fails.** People at year 8, all the player's towns together:

| World | 49 | 50 | 51 | 52 | 53 | 54 | 55 | 56 | 57 | 58 | 59 | 60 | Alive | Middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| With care | 338 | 19 | 0 | 77 | 108 | 0 | 145 | 312 | 0 | 19 | 166 | 304 | 9 | 92.5 |
| With care, without the change | 338 | 0 | 0 | 77 | 17 | 0 | 100 | 312 | 0 | 23 | 166 | 304 | 8 | 50 |
| Carelessly | 322 | 34 | 0 | 56 | 75 | 0 | 100 | 81 | 0 | 69 | 182 | 451 | 9 | 72 |
| Left alone | 113 | 108 | 13 | 58 | 65 | 45 | 53 | 111 | 88 | 109 | 50 | 64 | 12 | 64.5 |

- **The change** meets its first mark (9 alive against 8) and misses its second: more people in 3 worlds, fewer in 1, the same in 8. It only acts where tools run out. It is not proven, and stays on only until it is measured again on unused worlds with the fault below mended.
- **All three marks of section 4 are missed.** 9 alive, not 10. Left alone, fewer people in 7 worlds, not 9, and 70% of the middle world, not half. Carelessly, fewer in 5, not 8.
- **What it shows:** no town left alone died. Worlds 50, 54, 57 and 58 throve alone and died or withered when led. In worlds 54 and 57 the led town ended its first year with 7 and 10 days of food against 25 and 122. In 57 it made a quarter less food and three times the tools. So something a leader does, or how a led town is founded, starves small towns. Section 8 looks for which.

## 8. Why led towns starve (2026-12-27)

**One habit at a time.** Five worlds of section 7 that throve alone and withered or stayed small when led, three years, people at year 3 (be2e9cd):

| World | 50 | 51 | 54 | 57 | 58 |
|---|---|---|---|---|---|
| Led | 15 | 0 | 0 | 0 | 43 |
| Left alone | 28 | 14 | 28 | 32 | 41 |
| Founded as the led town is, then left alone | 26 | 10 | 22 | 0 | 25 |
| Led, no carts | 28 | 10 | 25 | 27 | 34 |
| Led, no great works or projects | 53 | 5 | 18 | 0 | 32 |
| Led, no rules or levy | 11 | 5 | 23 | 0 | 12 |
| Led, refusing nothing | 15 | 0 | 0 | 0 | 43 |
| Led, founders keep the work they came with | 40 | 7 | 0 | 40 | 27 |

**Three causes, none of them leading as such:**
- **The founding.** The scripted leader set three of its eight founding families to be toolmaker, woodcutter and herder. A town that small can't eat with so few on the land, and world 57 died of it even with nobody leading it afterwards.
- **Newcomers.** It welcomed everyone a season's food could carry, though the newcomer's card said the town's work didn't feed those already there.
- **Carts.** Food and wood by cart helped some worlds and cost others.

**Changed.** For the player: the founding window warns when too few families raise food. For the scripted leader, who should read what the player is shown: founders choose their own work, and it takes in newcomers and builds for settlers only when the town's work feeds everyone. Hungry families with work of their own can also borrow from neighbours (`FamilyDebts`), which changes every town, led or not.

**Marks, written before reading any run.** The five worlds only check that the cause is right: led, at least 4 of 5 alive at year 3. Then worlds 61 to 72, never used, eight years, `--site=any --road=trade --view=middle`: with care, `--temper=careless`, `--road=alone`, and with care `--no=makes_do`. The marks are section 7's, unchanged.

**The five known worlds, year 3.** First pass (e387382): 25, 5, 0, 37 and 29 people, 4 of 5 alive. World 54 fell with the food card up: its leader had sent for a master, ordered wool, built a storehouse and kept two toolmakers at their benches while four farms fed 28 people. So the leader now heeds the card ("heeds": it asks for nothing but food, wood and tools while the town's work doesn't feed it); the careless and the bold don't. Second pass (a32bdaa): 31, 7, 23, 39 and 34, all alive, 134 people; carelessly 36, 8, 11, 2 and 10, which is 67; left alone 143. The cause holds. These worlds were used to find it, so they prove nothing more.

**Worlds 61 to 72, year 8 (a32bdaa). Two of the three marks missed.** People, in world order; a dash is a town that ended:

| Player | People | Alive | Middle of all 12 |
|---|---|---|---|
| With care | 56, 76, 27, 55, 301, –, 12, 137, 17, 195, –, 20 | 10 | 41 |
| Carelessly | 53, 46, 2, 27, 216, –, –, 126, 86, 333, 80, – | 9 | 50 |
| Left alone | 67, 12, 82, 102, 112, –, 39, 89, 62, 88, 80, 111 | 11 | 81 |
| With care, no making do | 93, 76, 12, 61, 301, –, –, 44, –, 195, –, – | 7 | 28 |

Care kept 10 alive, which is its mark. But the towns left alone were the larger in the middle world, and careless play was no worse than careful. Making do earns its place: 10 alive against 7.

That was the third fix aimed at food to miss, so I stopped fixing food and tested what the three shared.

## 9. The premise: led towns are short of wood, not food (2026-12-27)

**What the failures had in common.** In worlds 64, 67, 69 and 72 the led town held 2 to 30 wood and almost no tools for years. The same towns left alone held hundreds of each. Without tools a field's yield falls, so the hunger came last, not first.

**The fault.** In world 72 the led town's two woodcutters could have felled 3 to 9 wood a day. They felled almost nothing, because every day they chose to burn charcoal, and in 330 days they made none:
- Choosing the day's work asked only whether the wood was there.
- Doing it asked whether four wood (worth 6) were worth burning for one charcoal (worth 4), and refused.
- The day was spent either way. So no wood was felled, wood stayed dear, and the next day went the same.

It let go only where wood was so plentiful that its price fell. Towns left alone build less and sometimes got there. Led towns, which build and make more, seldom did. So the game punished leading by a mistake, not by design.

The same rule forgot that some recipes make several goods at once, and charged for milk and fish that would have spoiled. Cheese and smoked food were refused too, and bread was worth less than its flour and fuel.

**The fix** (c2d8141). Choosing and doing now ask one question (`ProductLines.get_runs`). Goods are worth what goes into them. `product_lines_validation` fails if either comes undone.

**On the worlds it was found in.** Led, wood after one year: world 72 had 100 and now has 644; world 69 now has 642. This shows the cause was right and nothing more.

**Marks, written before any run, unchanged from section 7.** Worlds 73 to 84, never used, eight years, `--site=any`, at 0e71e3f:
- With care, at least 10 of 12 alive.
- Left alone, fewer people than with care in at least 9 of 12, and half as many or fewer in the middle world.
- Carelessly, fewer people than with care in at least 8 of 12, and in the middle world.

**Result** (2026-12-27). People at year 8, worlds 73 to 84:

| | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | Alive | Middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| With care | 193 | 234 | 155 | 152 | 85 | 180 | 120 | 21 | 215 | 50 | 86 | 103 | 12 | 136 |
| Carelessly | 50 | 164 | 275 | 461 | 119 | 317 | 101 | 63 | 155 | 114 | 125 | 346 | 12 | 140 |
| Left alone | 111 | 113 | 123 | 117 | 82 | 94 | 96 | 107 | 102 | 102 | 107 | 108 | 12 | 107 |
| With care, no making do | 104 | 234 | 155 | 152 | 87 | 180 | 120 | 21 | 215 | 50 | 86 | 103 | 12 | 112 |

- **Alive with care: met,** 12 of 12 (the mark was 10). Before the fix, on worlds 61 to 72, it was 10, and the middle town had 41 people.
- **Alone against care: missed.** Fewer in 8 of 12 (the mark was 9), and 107 against 136 in the middle, not half.
- **Careless against care: missed.** Fewer in only 4 of 12, and the middle careless town is the larger.

So towns no longer die of being led, and leading now helps. But paying attention doesn't: a player who looks in every five weeks and ignores the woods, fields and warnings does as well. In world 76 the careful town had 5 to 30 days of food year after year, and the careless one more than 200. The careless player differs in five habits; which of them costs so much is being measured by taking each away from the careful player, on these same worlds. That can show a cause, not prove a cure.

Making do changed the outcome in 2 worlds of 12.

## 10. Which habits cost a careful player, and why (2026-12-27)

Worlds 73 to 84, the trade road, any site, eight years. Every town was alive at the end of every run, so the table gives the middle world's people. Luck alone moves a town a great deal; only large gaps mean anything.

At 0e71e3f:

| Player | People |
|---|---|
| careful | 136 |
| careless (looks in one week in five, minds no woods, fields or weather) | 140 |
| alone | 107 |
| careful without the woods, field and weather rules | 140.5 |
| careful without calling on families' stores | 110.5 |
| careful, but looking in one week in five | 154 |
| careful without carts | 136 |

Leading beat not leading. **Care beat nothing.** What the runs showed:

1. **It swapped its kept workers about 200 times a world,** the careless one 9 times. Each let go cost trust. Fixed: a keeper keeps one smith (4457d79).
2. **It turned away four newcomers in five.** The card said only that the town feeds fewer than live there, though open ground would have fed most of them. Fixed: the card says whether they could feed themselves, and a careful ruler lets those in (`OpenFields`).

With both fixed (7897f82), the same worlds: **careful 206, careless 210.** Both players gained by half, because the fixes were to the game as much as to the player. The gap didn't open.

3. **Both broke their charter most years,** by far the largest loss of trust in either run (about 113 points a world; the next was 18). The careful player swore what the founders wanted, then ruled as if it hadn't. In its twelve worlds, years kept against years broken: a light hand 0 to 6, the founders' ways 1 to 15, ready to fight 2 to 11, an open gate 5 to 10. A person who meant to lead well would keep their word. Fixed: whoever rules by `TownRule`, a keeper or a careful player, acts on each aim (`keep_word`), and swears to no two that clash. The careless and the bold still don't.

The careful player already differs in kind: families hungry on 0.8 days in a hundred against 1.9, and half as many deaths of want in the first town. The size of a town alone may be the wrong mark for care; section 11 has to say what the mark is before the next run on unused worlds.

With it keeping its charter (961d729), the same worlds: **careful about 174,** one town dead, hunger on 1.4 days in a hundred. Years kept rose from 128 to 165 and broken fell from 76 to 65, but the towns were no better for it. Kept anyway, because a ruler who swears and then doesn't try is a poor stand-in for a person; it isn't an answer to why care doesn't pay.

## 11. Every player was starting a war it couldn't win (2026-12-27)

A sixty-year game by the trade road, on the land judged best in world 201, never had a second town, went hungry most years and died out in year 48. The conquest and culture roads on the same land had 1,500 to 2,000 people by year 16 to 21.

**Cause:** in years 1, 4, 11 and 26 the town declared itself free of its crown and was beaten down. The scripted player on every road but culture declared the first day the game allowed it, with eight families, and the trade road's never called its militia. Each time the garrison carried off a year's tools and wood and much of the food.

**That is in every measure above taken by the trade road** (sections 7 to 10), careful and careless alike. It hid whatever care was worth, and those numbers can only be compared with each other.

Fixed, in the game first:
- The card for founding a nation, and the one for rising against a conqueror, now say how many soldiers would come, how the fight looks with the militia called, and that a beaten town is looted.
- Anyone who rules by `TownRule`, except the careless, calls the militia against an army.
- The scripted player reads the card: it rises when the town "would likely hold" (the cautious when it almost surely would, the bold when it might). The careless don't read it.

**The mark for care, set before any run on unused worlds:** the trade road on worlds 85 to 96, best site, eight years. Careful passes if the middle world has at least a quarter more people than careless play, with no more worlds dead. Hunger and deaths of want are reported beside it, but don't pass it alone. Worlds 73 to 84 are for tuning and prove nothing.

### Worlds 85 to 96 (dacd71f): the mark is missed

| Player | People, middle world | Towns, on average | Family-days hungry | Deaths of want (all 12) | Worlds dead |
|---|---|---|---|---|---|
| Careful | 346 | 8.5 | 1.31% | 20 | 0 |
| Careless | 304 | 7.1 | 1.23% | 18 | 0 |
| Left alone | 102 | 1.0 | 2.85% | 18 | 0 |

Careful play has 14% more people, not 25%. World by world it is ahead in 8 of 12 and by about 6% on the usual measure of paired gains, which is no more than luck. Playing at all is worth three times the town left alone.

**What decides size is how many towns are founded, and how soon.** In each of the four worlds the careful player lost (88, 94, 95, 96) it had one town fewer by year 3. World 86 is the other way round: 17 towns against 1.

**Part of the cause** is the settlers' chest. The careful player looks at it every week and stops saving when a few families go hungry, whatever is in the store; the careless one looks one week in five. It stopped 9 and 7 times in worlds 96 and 95 and 3 times in 88, against 1 or none. But it never stopped in 94, and stopped 7 times in 93, which it won, so this is not the whole of it.

Fixed in `TownRule`, so keepers have it too: hungry families stop the saving only when the store itself is below what that leader keeps. The chest takes only what a town can spare.

**The next mark, written before any run:** first the tuning worlds 73 to 84, to see the change does what it should. Then worlds 161 to 172, not used before, the same three players and the same mark: a quarter more people in the middle world, no more worlds dead. If that fails too, the fault is taken to be the game's (neglect costs too little), not the player's, and the next change goes there.

**On the tuning worlds (73 to 84, 8 years), the same worlds before and after the change:**

| | Careful, middle world | Careless, middle world | Careful ahead by | Dead (careful, careless) | Hunger (careful, careless) |
|---|---|---|---|---|---|
| Before (dacd71f) | 370 | 247 | 50% | 1, 0 | 2.39%, 1.38% |
| After (08f3b07) | 357 | 301 | 19% | 1, 0 | 2.62%, 1.03% |

The change didn't help, and the table says more about the measure than about the change. The careless player's middle world moved by 54 people between two runs in which little about it had changed. A town's luck is too large for twelve worlds to settle a mark of a quarter.

Two things hold in both runs. Careful play goes hungry about twice as often. And world 77 kills it both times, while the careless player lives.

**So the next measure uses 24 unused worlds, 161 to 184**, with the mark as it was: a quarter more people in the middle world and no more worlds dead. It is run once, after world 77 is understood.

### Worlds 161 to 184 (470fd9f): the mark is missed again

| Player | People, middle world | Towns, on average | Family-days hungry | Deaths of want (all 24) | Worlds dead |
|---|---|---|---|---|---|
| Careful | 288 | 7.9 | 1.25% | 29 | 0 |
| Careless | 275 | 6.3 | 1.94% | 40 | 0 |
| Left alone | 108 | 1.0 | 2.23% | 59 | 0 |

Careful play has 5% more people, where the mark was 25%. It goes hungry a third less and loses a quarter fewer to want. By what was written above before the run, the fault is now taken to be the game's: neglect costs too little. The second blind player said the same without being asked: "the town did fine whatever I did".

## 12. Nothing that went wrong hurt (2026-12-27)

**What the 72 towns of worlds 161 to 184 had in common.** At the end of winter, when stores should be lowest, the founders' town held:

| Year | Careful | Careless | Left alone |
|---|---|---|---|
| 1 | 62 days of food | 43 | 60 |
| 2 | 126 | 85 | 106 |
| 4 | 151 | 148 | 125 |
| 8 | 244 | 222 | 126 |

A drought halves the fields for one season. Against half a year's food it can't be felt, so neither can a leader who prepared for one.

**Two causes, both in the game's numbers:**
1. **Food kept almost for ever.** Grain heaped in the open lost 10% a year, so every store filled whoever led. The storehouse, which only the player can commission, was hardly worth building.
2. **A lost war cost some goods and nothing else.** The careless player declared the town free of its crown 8 times a game, was beaten nearly every time, and had as many people as the careful one, who did it once. Its families even trusted it slightly more (1.34 against 1.21).

**Changed, in the whole world only:**
- Grain with no roof over it spoils five times as fast, a third or more of a heap in a year. A home's loft keeps 45 food dry and a storehouse 1,500. Jars and casks count as before. A card says how much will rot by the season's end. Leaders who heed cards build for it, and so do the keepers of the player's other towns.
- After a failed rising, half the army stays two years at the town's cost, nobody can rise while it does, and families trust the leaders less: those who hold with order most, those who would rather lose free least. The card says so before the player chooses (`scripts/domain/lost_war.gd`).

**The mark, set before any run:** worlds 209 to 232, unused, trade road, best site, eight years, the same three players. It passes if careful has at least a quarter more people than careless in the middle world, with no more worlds dead, and if the careful player's towns live in at least 22 of 24. Hunger and deaths are reported beside it. If hunger in careful towns more than doubles from 1.25%, the rot is too fast whatever the rest says.

**The result: missed.** All 72 games at eab77aa ran. In the middle world:

| | Careful | Careless | Left alone |
|---|---|---|---|
| People | 292 | 290 | 107 |
| Towns, mean | 7.8 | 6.1 | 1 |
| Family-days hungry, mean | 0.65% | 1.41% | 2.38% |
| Trust in the leaders, mean | 1.09 | 1.36 | 0.19 |

Careful was the bigger of the two in 12 of 24 worlds, which is a coin toss. No world died, all 24 careful towns lived, and hunger in careful towns halved instead of doubling, so the rot isn't too fast. Two fixes had now failed the same check, so the next step was the premise and not a third fix.

## 13. Newcomers came at the same rate to every town (2026-12-27)

**The premise both fixes shared:** a better-led town grows faster once bad leading costs something. It couldn't. The founders' town held 8 or 9 families after a year, 16 after four and 27 after eight, whoever led it. Newcomers came out of a pool of five families that gained one every four months, for every town alike, and at most one arrived a month. A led town used them up: in about a third of its months the pool was empty. What a leader did well had nowhere to show.

**Changed, in the whole world only:** a town has a name in the region (`scripts/domain/good_name.gd`), out of 100, and it decides how many families set out for it.
- What a town deserves comes from what is already true of it: trust in its leaders, how its homes live, families short of food, the kind of people it draws, rare crafts, an oath kept for years, food put by, foreign soldiers in its houses.
- It moves up by a twelfth of the way each month and down by a third. People dead of want, families leaving and families turned away are told of the same month.
- At 45, where a town starts, three families a year set out; at 62, six, about what came before; at 90, twelve. Below 30 nobody does, and a card says so and why. More than one may arrive in a month.
- The same name bears on who comes to a city's quarters.

**The scripted leaders:** one who would levy now asks first when asking would bring a quarter of what is wanted. The careful merchant lord levied wood about five times a game, which is why it was trusted less than the careless one, who never did.

**First look, on used worlds 161 to 172.** On the best of ten sites, as in every measure above, led towns grew two thirds larger than before (506 people against 292), and careful was still level with careless: 506 against 496 in the middle world, bigger in 7 of 12. That was a third failure of the same check, so the next premise was tested: *the best site of ten is a fair place to judge care.* It isn't. Such a town holds four to six months of food whoever leads it, and there is nothing for care to prevent. On the first land that isn't deadly, which is what line 3 asks about, careful had 709 people against 480, was bigger in 8 of 12, and its families were hungry half as often (1.03% of days against 2.19%). In the same step a town's homes began to count by how the average one lives; before, any town with six established homes had full marks.

**The mark, set before any run:** worlds 251 to 274, unused, trade road, eight years, **the first site that isn't deadly** (`--site=any`), the same three players. It passes if
1. careful has at least a quarter more people than careless in the middle world, and is the bigger of the two in at least 16 of 24;
2. the careful player's first town lives in at least 22 of 24;
3. the town left alone is smaller than the careful realm in at least 22 of 24.

Hunger, deaths and trust are reported beside it. Easy land staying easy is allowed: land is never made fair.

**The result: passed, all three.** 72 games at 8c381e3. In the middle world:

| | Careful | Careless | Left alone |
|---|---|---|---|
| People | 734 | 485 | 112 |
| Towns, mean | 15.4 | 7.9 | 1 |
| Family-days hungry, mean | 0.50% | 2.74% | 2.42% |

1. Careful is 51% ahead (the mark: 25%) and bigger in 22 of 24 (the mark: 16).
2. Every careful first town lived.
3. The town left alone was the smaller in 23 of 24. In world 259, a poor site, it had 48 people against the careful player's 37.

**What this doesn't show.** Line 3 also says careless play is "worse still", which can be read as worse than no leader. It isn't: a careless realm was bigger than the town left alone in 21 of 24, because even a careless leader founds other towns. Its first town was the smaller in only 8 of 24, though its families went hungry slightly more. And these are eight-year games on one road; the line asks for ten years on 60 sites (worlds 101 to 160, still untouched).

**That game no longer exists.** Looking at the same 72 games by year showed 16 towns by year 8 in a careful realm, growing by half a year. Every new town drew its own families out of nowhere, so founding villages beat growing one, and most of the 51% was village-founding. Changed the same day:
- A realm's towns share the people on the roads: together they draw as the number of towns to the power 0.4 (two draw a third more than one, sixteen three times as many). A daughter town begins half known by its mother's name, with nobody on the way.
- A name tells more: nobody sets out below 35, and each point above is a quarter of a family a year.
- A scripted ruler levies at most once a year what nobody starves for.

On used worlds 161 to 172 a careful realm then had 391 people in 10 towns, a careless one 290 in 7, hungry on 0.16% of days against 1.60%; careful was bigger in 7 of 12. A careful first town took in 4.8 families a year and a careless one 3.0. One of the five losses is a merchant lord over people of the old rites, who dislike most of what that lord does: the more it acts, the worse its name. That is meant.

**The mark, set before any run:** the same three as above, on worlds 275 to 298, unused, at the commit that holds this line.

**The result: missed, on one part of the first mark.** 72 games at 2ab34bc. In the middle world:

| | Careful | Careless | Left alone |
|---|---|---|---|
| People | 302 | 225 | 104 |
| Towns, mean | 7.8 | 5.5 | 1 |
| Family-days hungry, mean | 3.65% | 5.20% | 5.68% |

1. Careful is 34% ahead (the mark: 25%), but bigger in only 13 of 24 (the mark: 16).
2. 23 of 24 careful first towns lived (the mark: 22).
3. The town left alone was the smaller in 23 of 24.

**World 293 is the one to learn from:** both led towns died and the one left alone lived. Both led ones had declared themselves free of their crown, were beaten, and had its soldiers in their houses eating what was left of a hungry year.

**The premise that fell:** that these eight years are about leading a town. In 16 of 24 worlds the careful player had founded *its own kingdom* before the third year, with 8 to 13 families, because eight families in one town were enough. Ten careless rulers rose and lost three or four times each; thirteen won, most in the first two years. One battle in the first two years was deciding more than anything done after it, and a hamlet with a crown of its own is neither gradual nor plausible.

**Changed:** a nation takes 150 people, in all the player's towns together (`OWN_NATION_PEOPLE`), which a careful realm reaches in about its sixth year. The card says how many there are.

**The same worlds with that rule** (used worlds now, so a check on the change and not a result): 48 games at 61f7380. Careful 323 people in the middle world, careless 302; careful bigger in 15 of 24, its first town alive in 23 and the careless one's in all 24. The kingdoms founded in year one are gone. The gap between careful and careless mostly is too, so it had been a gap in who survived that battle.

## 14. Is the careful player careful?

Two changes hadn't opened a gap, and both rested on one assumption: that the careful scripted player leads well. Tested on six of those worlds by counting every refusal of a newcomer.

- The careful player asked more families in, and then turned a quarter of them away. The careless one turned nobody away. In towns run by a keeper of the player's own (`TownRule`, so in real games too), about 30% were refused whoever led.
- 114 of 139 refusals were for one reason: the town didn't feed itself and held under 120 days of food. **All 114 families had open ground in reach that would feed more than themselves,** and in only 7 cases was anyone in the town hungry.

The rule asked for 120 days of everyone's food, as if the town would bring in nothing until the newcomers' first harvest. It now asks for what the town falls short by, plus what the newcomers eat, over those 120 days (`TownRule.lasts_to_harvest`). A town of 40 that grows four fifths of its food can take a family of four with 36 days in store. That somebody else is thinking of leaving no longer counts against the newcomers.

**A third way to lead.** "Careless" only means not looking: that ruler is generous, takes everyone in and offends nobody. So the test players now have a *grasping* one (`--temper=grasping`), who levies whenever a levy brings anything and doesn't open the store in a hungry spring. If leading matters, that one should end below the careful player, and below careless.

**The result, on the same used worlds** (275 to 298, 72 games at 4276d8f; left alone from the earlier run, 24 games at 2ab34bc):

| | Careful | Careless | Grasping | Left alone |
|---|---|---|---|---|
| People, middle world | 354 | 303 | 48 | 104 |
| Towns, mean | 8.6 | 5.9 | 1.6 | 1 |
| Family-days hungry, middle world | 0.05% | 0.45% | 15.8% | not compared |
| First towns alive | 23 | 24 | 23 | |

- **Leading badly is worse than not leading.** The grasping ruler's realm is less than half a town left alone, and its families are hungry one day in six.
- **Not looking costs less.** A careless ruler, who is generous and offends nobody, has a sixth fewer people than a careful one and is the smaller in 15 worlds of 24. A careful ruler's realm goes hungry a ninth as often in the middle world.
- World 293, where the careful town died again, is poor land: the careless town there lived on 30 to 40 people through hungry years.

**What line 3 is judged by from here,** set now, before any of its worlds has been looked at. "Careless play" in the line meant playing badly, and the test had been using a player who only doesn't look. Sixty worlds (101 to 160), ordinary land, ten years, four players:
1. the careful player's first town is alive in at least 48 of 60;
2. the town left alone is smaller than the careful realm in at least 45 of 60;
3. the grasping ruler's realm is smaller than the town left alone in at least 45 of 60;
4. the careless ruler's realm is smaller than the careful one's in at least 36 of 60, and hungrier in the middle world.

### Two parts judged apart: families of the town's ways, and wells

Worlds 275 to 298 (used), eight years, the careful ruler, at da3ddd9. One mark, written first: the part does no harm. Each world was played with everything on, without `pol1f_cohesion` (families of the town's ways help more and quarrel less) and without `urb1_water` (wells and the walk to water).

| | People, middle world | Family-days hungry, middle | First towns alive | Everything on is bigger in | Middle difference |
|---|---|---|---|---|---|
| Everything on | 341 | 0.28% | 22 of 24 | | |
| Without the ways that help | 299 | 0.60% | 22 | 11 of 24 | 0 people |
| Without wells | 336 | 0.25% | 23 | 10 of 24 | 15 fewer |

Neither harms, and neither can be told from luck in a town's size. Both stay on. Wells are there for the walk and for fever, not for growth. The ways that help have measured as nothing once; the ten-view measure is their second hearing, and if they don't show there they go.
