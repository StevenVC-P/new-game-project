# Playstyles in the tests

Owner, 2026-12-25: the simulations should try a wider range of playstyles, and that comes before relying on tests to drive direction.

**What was wrong.** Nearly every measure since the leadership work used one player, `led_wise`. It answers cards and plugs whatever is short, alike on every map. It never changed the community's share, set a food reserve, commissioned work in an ordinary run, traded with other towns, drilled, or chose its wagons to suit the land. And the harness's nation had no other towns in it, so living by trade could not be tried at all. What those measures showed is true of that one player.

## A hundred ways to play (`tests/sim/playstyles.gd`)

Owner, 2026-12-25: players should be able to test their world views in the game, with preferred industries and other angles layered on; at least ten playstyles, coming to a hundred ways of playing. So a player is two separate choices, `--policies=style_<view>@<living>`.

**The view** answers five questions. Any two of the ten differ on two or more.

| View | Who owns what's made? | Who decides? | Who belongs? | A good life? | Outsiders? |
|---|---|---|---|---|---|
| `commune` | everyone | families | anyone | security | stand apart |
| `open_house` | everyone | families | anyone | growth | trade |
| `free_town` | the family | families | anyone | growth | stand apart |
| `old_ways` | the family | families | our own | security | stand apart |
| `strong_office` | everyone | the office | our own | security | arm |
| `merchant_lord` | the family | the office | anyone | growth | trade |
| `march` | the family | the office | our own | growth | arm |
| `guild` | the family | families | our own | growth | trade |
| `refuge` | the family | families | anyone | security | arm |
| `provider` | everyone | the office | anyone | security | trade |

`middle` leans no way, and `hands_off` founds the town and lets it be. One belief can be tested alone: `style_own=common`, `style_own=common+belong=ours`.

**The living** is what the town is built on: grain, timber, stone, herds, tools, carving, bricks, lime, masonry or statues, or `land` for whatever the site is richest in. Families can only be asked for the first five and bricks today, so a player choosing carving, lime, masonry or statues plays as if they had chosen nothing. Fish and game can't be chosen yet: to the game's controls they are food, the same as grain.

`python scripts/dev/playstyle_spread.py <godot.log> <year>` measures how far apart the players are, in what they do and in what their towns work at. Run it whenever a player is added or changed.

## Do they make different towns?

`tests/sim/campaign.gd` ends each game with a RECORD of what the town has become (`tests/sim/town_portrait.gd`), and `python scripts/dev/tell_towns_apart.py <since>` compares them for lines 4 and 13 of `DEFINITION_OF_DONE.md`. A town is described by its size and stores, its families' work, their beliefs, and the main events of its story. What its leader set (laws, wisdoms, the common share, the charter) is left out of every mark, because it would give the leader away.

**The first measure, set before any run (2026-12-27):** worlds 241 to 250, unused, ten years, on the first site that isn't deadly. (Written for the best site of ten; changed before any run, because the best land hid the leader in `M1_BALANCE.md`, section 13.)

| Games | What they show |
|---|---|
| The ten views, 100 games | Whether a view shows in its town, and where each thrives |
| The same towns left alone, 10 | What leading adds |
| Merchant lord, commune and march with luck dealt again, 30 | How far luck alone moves a town |
| Commune with each of the three companies, 30 | How far the founders move it |

Each view runs its realm by the road that suits it: march and strong office by conquest; merchant lord, guild and provider by trade; the other five by culture.

| Mark | Passes if |
|---|---|
| A town shows who led it | The view is guessed from towns on the other nine worlds at least 5 times in 10 |
| Views beat luck | Two views on one site end at least twice as far apart as luck puts one view |
| The player counts as much as the land | Two views on one site end at least as far apart as one view on two sites |
| Many ways work | 7 of 10 views thrive on some site: alive, under 3% hunger, a quarter more people than the town left alone |
| None is the answer | No view has the most people on all ten sites |
| Stories differ | Two games that differ in view and land share at most a third of their main events |

## What they are for

Owner, 2026-12-25: not every playstyle should work, or at least not easily, and a test needn't cover all hundred.

1. They keep one player's habits from standing in for "the player".
2. They show whether beliefs have consequences: different views should make different towns with different troubles.
3. They find failures that are faults. A view may fail for a reason its player could see coming; it may not fail because the game miscounts (families given equal shares were charged with being favoured, found this way).

They are not a list to balance.

## Using them

- **Test the two or three views a change touches,** and one it shouldn't. All ten run now and then, before a claim about players in general. Never the hundred. A claim names the views it rests on.
- **Compare styles by land,** not only pooled. The question is whether a style suits a place.
- **A change is good for play** when it widens what works. One style winning everywhere is a dominant answer; every style ending alike means choices don't matter. A hard style, or one that fails for its own reasons, is fine.
- **Size is not the only score.** Read people, hunger, families who left, trust, wealth and its spread, trades practised and what was traded.
- They are scripts, not people. They don't learn, get curious or change their minds. The owner's play outranks them; when it differs, add or correct a style.

## Not covered yet

Road building, war beyond calling the militia, by-laws, and experimental play. In `divergence_check.gd` the sites are given; `campaign.gd` picks its own.

Covered since 2026-12-26: temper (cautious, bold, careless), the founding company, and a player who changes course, written after the style with dots: `style_guild@land.bold.from-levellers.then-march-5`. No results yet.
