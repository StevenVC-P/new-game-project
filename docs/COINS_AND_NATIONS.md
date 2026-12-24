# Coins And Nations

Owner, 2026-12-23. Built in two steps: coins inside a nation's town (this page, below), then trade between towns of one nation. Where this differs from `docs/ECONOMY_MODEL.md` and `docs/GAME_VISION.md`, it is the first, simpler version of them, not a reversal: no debasement, no trust in the issuer, no mint for the player yet.

## The owner's rules

- A nation could mint any number of coins of any metals. For now each has **one coin of one metal**.
- A coin's value is **driven by supply and demand, like any product**.
- A town **uses the coin of the nation that holds its region**.
- For this testing the player may found inside a nation's borders. The town belongs to that nation. The player sets **the town's policies, never the nation's**.
- Families exchange goods for coin **beside barter**, and look for the best deal they can find.

## How it works

- **Which coin.** Copper pennies, bronze marks, tin bits, iron groats or steel crowns, by the world and the kingdom, so neighbours differ. (The game has no gold or silver.) Twenty coins are struck from one unit of metal.
- **A town no nation holds has no coin** and barters exactly as before.
- **Where coins are.** `coin` is a good in the one store: each family's purse is its share, the rest is the community's. Founders and newcomers bring purses, new families take a quarter of their parents', families that leave take theirs away, and the community starts with a small chest. No coin is made in the town.
- **What a coin is worth.** Its metal's worth × √(coins families want ÷ coins families hold), with no cap or floor, against food's own price (two months of the town's eating ÷ the food there is). So coin grows dear as a town outgrows its coins, and buys little in a hungry one. The community's chest doesn't count until it is spent.
- **How many coins a family wants.** A usual purse by its size and values (Coin-Minded and Hard Money more, Old Ways less), and half of what it means to buy this month.
- **The best deal.** On the market day a buyer visits up to eight stalls with what it wants, weighs coin, spare food and any spare good that seller wants, and takes the cheapest. It buys nothing costing over 1.25 times its worth (twice, for food when hungry). Hagglers ask more, Fair Dealers less. An empty purse makes coin precious to a family and a full one makes it cheap, so rich families spend and coin comes round again.
- **What they buy.** What they did before (winter wood, building materials, tools), food up to a month in hand, and with the product lines on, their workshop's inputs and gear and things for the home.
- **Any day,** a hungry family with coin buys food from a neighbour who can spare it.

Families trade only under a compact, as before: in a pooled town they own nothing to sell.

## Where the player sees it

The world map and the founding window name the nation and its coin. The Community page has the nation's card (what a coin is worth, how many families hold and want, the community's chest), and the market card says how deals were paid.

## Code

`scripts/domain/nation_coin.gd` (`NationCoin`: the coin, joining, purses), `scripts/domain/coin_market.gd` (`CoinMarket`: worth, wants, deals), saved in `City.nation`; numbers under Coin in `economy_balance.gd`. `TownMarket.hold` hands over to `CoinMarket.hold` in a nation's town. Test: `tests/coin_validation.gd`.

## First runs (2026-12-24)

Six five-year towns left to themselves on nation land, the same town with coin and without (a smoke run, not a matched measure):

| World, product lines | People with coin | Without |
|---|---|---|
| 1, on | 35 | 36 |
| 2, on | 25 | 25 |
| 3, on | 61 | 61 |
| 4, on | 61 | 22 |
| 1, off | 70 | 43 |
| 2, off | 73 | 55 |

Without coin those towns traded little or nothing: families had no spare food to pay with. A first version let coin pile up with two farming families while the rest had none; the pull of an empty purse fixed it. Coin still grows dear as a town grows (to 3 to 5 times its metal in worlds 2 and 4), because none comes in until there is trade.
