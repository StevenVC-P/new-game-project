# MKT2: why food never trades at the market

**Verdict: deliberate, not a defect. No code change, no switch.** MKT1's "0 food trades in 72 runs" counts `City.market_traded`, which only counts goods sold; food moves at market as the payment.

## The rule, in code and doc
- `TownMarket.get_offers` skips food explicitly (`if good == "food": continue`) and `get_want` returns 0 for food ("It wants food too, but food is what goods are paid in: it gets food by selling"). Food therefore never enters the goods list `hold` trades, although `TownLedger.SHOWN_GOODS` contains it.
- `docs/economic_foundations/S9_market.md`: "Food is the medium: a family wanting food gets it by selling"; Limits: "food changes hands at market only as payment (nobody 'buys' food with goods on market day; hungry families sell any day instead)".
- Food does move: `market_last[good].food` is what buyers paid; `hold` credits sellers; `sell_for_food` moves it any day (79 goods sold for food on hungry days in the trace below).

## Trace (`tests/sim/mkt2_food_probe.gd`, private compact, balanced start 0, 720 days, monthly)
- Six families. Food keep is 60 days of eating (30-120 food per family). Families' own food stays under that keep almost always (0-20 against 60-120); only household 2 sits at 54-64 against 60, a budget of 0-3. So even if food were offered beyond the keep, the surplus is 0-4 units a month.
- Market-day food paid as price: 2 on one month, 0 otherwise. Wood and tools are the goods wanted/offered; the wood market is thin (wood sellers hold no food buyers can pay with).
- The "93% of food held by families" under private is a share of a small town stock, not a family surplus: most families sit below their 60-day keep, and a hungry family sells goods for food any day rather than waiting for market day.

## Why not fix
A food sale would only swap food for goods that families can already buy with food as payment, or let a family hold less than its 60-day keep, which weakens the survival buffer WOOD1/TOOLR protect. The binding limit on the market is food buyers' budget (food beyond keep ~0), not a missing food offer. If the owner wants a food market, the lever is the keep (`MARKET_KEEPS_FOOD_DAYS`) or who holds food, a design call, not a defect fix. Suggest MKT1's metric be reported as "food paid as price" (sum of `market_last[*].food`) rather than food trades.
