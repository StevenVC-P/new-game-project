# Winter stores: winter options and the community's wood (brief WIN1, 2026-12-03)
Status: design only. Owner decisions 2026-12-03:
- W1 `tool_reserve` (TOOLR), W2 `community_buys_wood` (WOOD1, in the TOOLR brief) and W4 `fuel_reserve_ahead` (FUEL1, in the BOOM1 brief) become options for the player, not fixed defaults.
- On W3 the owner said: "it depends on who owns the wood and what they want to do with it."
  - Families' own wood follows their values (WOOD2c).
  - The community's wood is the player's, and the owner named its uses: **"sell it or barter it for other resources, donate it specifically, or offer it up freely from storage."** These replace the earlier handout rules, as do the `store_handout` field and its four orders.
- The owner leaves the experimental design to the director, so the details below are decided, not asked.
- Evidence: `docs/sprint/results/TM3_measure.md` (the four winter switches together: boom cold family-days −1,382 a town, 10 of 12 lower, p = 0.039; growth noise; never split).

## The decision it creates
**What the community keeps back for winter, what it pays for it, and what it does with the wood it holds.** Each choice moves goods from one use to another, and the cost falls on someone: carvers (W1), woodcutters and the commons' food (W2), autumn toolmaking (W4), and the hearths whenever wood is sold, bartered or given to one family.

None is right everywhere. TOOLR's reserve helped balanced_1 and hurt balanced_3. WOOD1's buying rescued market-dead balanced_3 and cost balanced_1.

The player meets the winter options after a first hard winter and returns about once a year, in autumn, or when a card says an option costs more than it saves. Donating is the exception: an occasional direct act, made when a family's need comes up.

## 1. Where they live and how they read
**One card, "Winter stores", in the Community page's Shared resources section** (beside the compact, Giving back and the commons). Not in Policies:
- Policies answer petitions, and show only when petitions are on. These are standing settings on the community's goods.
- Shared resources renders in both modes (`build` for builder towns, `get_stores` for families-lead, which today needs `influence` on). Make the card show either way.
- The fuel card is a reading with a pointer, not the home.

Each row has a state tag (locked / off / on / paused), what it does, its cost now, and toggles (`{"action": "set_winter_option", "id", "value"}`).

**Keeping for winter:**

| Option | Row title | What it does (player words) | Cost line |
|---|---|---|---|
| W1 | **Keep the mending tools** | "Carvers and sculptors use only the community's tools beyond a season of upkeep: %d tools now." | "The store holds %d tools: carving waits until it holds more." Plus homes short of goods. |
| W2 | **Buy families' spare firewood** | "On market day the community buys the wood families can spare, paying from its food beyond the table's reserve." | "Last season: bought %d wood for %d food. Woodcutters cut %d (season before %d)." |
| W4 | **Bank wood for winter** | "From autumn, workshops leave next winter's hearth wood in store: %d now." | "Toolmaking waits on it. Workplaces by hand now: %d." |

**The community's wood** (a sub-heading on the same card):

| Use | Row | What it does | Cost line |
|---|---|---|---|
| Offer freely | **Offered to families: %d%%** (the existing release; its buttons move here as a mirror of Giving back's) | "Families take what's offered as their natures lead: those who take first, then the ordinary, the proud last. %d is kept back for hearths in danger." | "Last month %d wood taken from the store; %d hearths it didn't reach." |
| Sell | **Sell spare firewood** | "On market day the community sells the wood beyond what it keeps (the hearths' reserve, a month of the hearths it warms, and the wood banked for winter) to families for food." | "Last season: sold %d wood for %d food at %s." "Kept: %d." |
| Barter | **Trade spare firewood for: [none / tools / stone / wool]** | "On market day the community trades its spare wood for that good with families who want wood and offer it, at the market's prices." | "Last season: %d wood for %d %s." |
| Donate | an action on each family's card (Families page): **Give firewood** | "Gives %s a month of its hearth's wood (%d) from the community's store." | "The community holds %d; the hearths need %d this season." Plus how the town took the last gift. |

Footer, muted: "None of these is always right. Wood kept warms hearths; wood traded or given goes where you send it."

**Fuel card pointer:** one line and a **Winter stores** button (`show_winter_stores`) appear in two cases:
- an option is unlocked and off while its signal reads live;
- an option is on and its cost shows:
  - W1: carving idle and homes short of goods;
  - W2: woodcutters' cut down by more than a third;
  - W4: toolmaker idle with hand work in winter;
  - sell or barter: hearths went cold this month after the community sold or traded wood.

## 2. What the player knows, before and after (owner, 2026-12-03)
Everything goes on screens the player already visits: overview notices, the fuel card, Shared resources, the Families page, the council.

**Where a home's wood comes from** (`HouseholdEconomy`, `TownFuel.burn`):
- **Families get wood themselves.** Gathering wood is a monthly side-work choice: 10-30% of the day, at a third of a woodcutter's rate. It needs woods within 4 tiles of home, and cold pulls families toward it. Under a compact, what they gather is their own.
- **Under a compact,** each hearth burns its family's own wood first, then what the community offers.
  - One family's wood never warms another's.
  - When the offered wood runs short, families take it in the order their natures lead (below). Hearths it doesn't reach go cold.
- **Pooled towns** burn from the one store.

**Homes' warmth, shown:**
- Two count-only month counters per family, `warmth_own_month` and `warmth_store_month` (household.gd, high-risk).
- One reason per cold home, the first that holds: `no_woods` (`get_woods_land` is 0), `other_work` (side work isn't wood), `store_short`.
- **Card lines** (Winter stores card first, the cold-homes part also on the fuel card):
  - "Last month homes burned %d wood of their own and %d from the store. Cold homes: %d no woods within reach of home, %d chose other side work this month, %d the community's wood ran short."
  - A single cold home is named: "The Millers went cold: no woods within reach of home."
  - Under a compact: "The community holds %d wood; families hold %d (woodcutters %d)."
- **Families page:** "Warmth last month: %d%% from its own wood. Woods near home: plenty / few / none. Side work: %s." The Give firewood button sits on the same card.
- **The reasons point to answers:** no woods → mark woods to fell, or homes nearer them; other work → appeal for wood or the priority; store short → the wood rate, the release, a woodcutter, W2, W4, a gift.

**Before choosing:** the unlock notice names the problem (once; also a council line when petitions are on), and the row's "would" line shows the cost.
- **W2:** "Hearths went cold on %d days last month while families held %d wood of their own and the community %d. The community could buy families' spare wood with its food." Would: "spend up to %d of its spare food; woodcutters paid in food may cut less."
- **W4:** "Hearths went cold on %d days this winter while the toolmaker had used the town's wood. From autumn the workshops could leave next winter's hearth wood in store." Would: "keep about %d wood from the workshops this autumn."
- **W1:** "%s works by hand for want of tools while carvers still draw on the store. Carvers could leave a season of upkeep tools in store." Would: "keep %d tools; the store holds %d." Plus "The community holds %d tools; families %d (toolmakers' %d)."
- **Sell:** "The community holds %d wood beyond the hearths' needs while families want %d at market. It could sell its spare wood for food." Would: "sell about %d at %s (last price)."
- **Barter:** "%s waits for %s that families hold (%d) while the community holds spare wood. It could trade wood for it." Would: "trade about %d wood for %d %s at today's prices."
- Every notice ends "Community, Winter stores".

**After choosing:**

| | Working | Misfiring |
|---|---|---|
| W1 | "Kept for upkeep: %d tools; by hand %d." | "Carving waited %d days; %d homes short of goods." |
| W2 | "Bought %d wood for %d food." Plus the holders line and Market day. | Woodcutters' cut down; the commons card's "holds no more than the reserve". |
| W4 | "Banked: %d wood (hearths need about %d to winter's end)." | "Toolmaker waited for wood %d days; by hand %d." |
| Offer | "Taken from the store: %d; hearths it didn't reach: %d." | "%d proud families went cold rather than take." (existing humbled count on Giving back) |
| Sell / Barter | "Sold %d for %d food" / "Traded %d wood for %d %s." | "Hearths went cold %d days after the store sold or traded %d wood." |
| Donate | "Given to %s: %d wood. %d thought it right, %d resented it." | Resentment shows on the family's tie lines and the trust reading. |

## 3. Unlocks: always there, or opened by a problem
No tier gate and no institution (owner, answered). Several may unlock in one winter (owner, answered). An unlock is earned and stays.
- **Always available (under a compact):**
  - **Offer freely** is the existing release, the player's oldest lever.
  - **Donate** is a direct act, needed in the first winter. Holding it back until a problem shows would deny the obvious answer to a family's cold hearth.
- **Opened by a problem:** W1, W2, W4, sell, barter. Each answers a problem the earlier levers can't.
- A **cold month** has ≥ 10 short hearth days: `city.fuel_short_days` less a saved mark, read at the month step before `cold_days_this_month` clears.

| Option | Signal (state the sim already keeps) | Needs (live; "paused" without) |
|---|---|---|
| W2 | A cold month under a compact while families' own wood exceeds the community's | A compact |
| W4 | A cold month in winter while a toolmaker is staffed | — |
| W1 | In autumn or winter: a food workplace by hand while a carver or sculptor is staffed | — |
| Sell | A market day when the community's wood beyond what it keeps exceeds a season of the hearths it warms, and families want wood (`get_want` > 0) | A compact (the market) |
| Barter | A month when a workplace or site waits for a good (upkeep tools missed; a site short of stone) that families offer at market, while the community has spare wood | A compact |

Timing from TM3's FIX boom logs: the 20-day `cold_hearths` limit fired at d299-d329, against collapses at d419-d899. The 10-day signal fires earlier.

## 4. States, the community's wood, and fairness
- **States:** W1, W2, W4 and sell are on or off, default off once unlocked. Barter is off or one good at a time (tools, stone, wool, or any good families offer that the community has a use for), default off. Offer freely is the release, 0-100% in steps (as now). Donate is an action, not a setting.

**Offering freely, and partial warming (decided).** The offered wood must warm the hearths it reaches. Under all-or-nothing, wood that falls short warms no one, so "families take what's offered until it runs out" would mean nothing. So with WIN1 on, a short day runs `warm_in_part` with the order:
1. The release's held-back wood warms hearths in danger (as now).
2. The open wood is taken by stance: hoarders first, then the ordinary, the proud last. A proud family takes only if its own is gone, and is humbled (as now).
3. Within a stance, FUEL1's rotating order: most cold days this month, then largest need, then id.

Wood that warms no hearth stays in store. There is no player handout rule: families' natures decide. All-or-nothing remains only as the legacy behaviour for old saves and comparisons.

**Sell:** the community joins `TownMarket.hold` as one more seller.
- Its offer is wood beyond its keep: `TownFuel.get_reserve` (which includes W4's ahead), plus a month of the hearths it warms (as `get_community_wood_want` counts it), plus the release's held-back.
- Food paid goes to the community. It sells after the families' market, from the buyers' remaining wants. Its sale is not offered to itself under W2: the two options exclude each other in a month, buying wins.
- Price: the market price, uncapped under WOOD2's `wood_reckoning`, otherwise today's cap.

**Barter (smallest workable version, in town; it doesn't wait for the trader).** On market day, after selling:
- The community trades spare wood with families who want wood and offer the chosen good, at the market's relative prices (wood price over that good's price).
- Units go both ways, capped by both sides and by what the community's use needs, and no food moves.
- This is TOOLS1's stranded pair: toolmakers' families hold tools and want wood.
- The trader (`TownTrade`, player-picked lots) stays the outside route. A lot that gives wood shows the same "kept" line.

**Donate, and how families judge it.** The action gives the family a month of its hearth's wood (one step, repeatable). The rules:
- It moves the wood from the community's share to the family's own (`TownLedger`) and counts as a grant (`grants_received` += 1).
- It calls `TownSocial.judge_distribution(target, "The community gave %s %d firewood")`, so every household judges it (only where `city.social.enabled`; in builder towns no one judges).
- **Approve:** families moved by need (`EMPATHY` > 0 or `charitable`) when the family is in need (cold or in danger). Families judge a gift deserved when the family gave at least the town's middle in help.
- **Resent:** `egalitarian` families, high `AMBITION`, and families who gave more help than the recipient. A family favoured more than twice is favouritism, whatever it has done; `hierarchical` and `deferential` families resent less.

- So a gift to a cold family in need is welcomed. A gift to a well-off or repeatedly favoured family costs trust.

## 5. Saves and determinism
- **City fields** (`city.gd`, high-risk: fields and a comment only), plain values that `SaveCodec` saves with no `GameState` line (confirm in the save audit):
  - `winter_tool_reserve`, `winter_buys_wood`, `winter_bank_wood`, `winter_sells_wood` (bool);
  - `wood_barter_for: String` ("" = off);
  - `winter_unlocked` (id → day and signal);
  - `winter_short_mark: int`;
  - `winter_tally` (this season and last: carving days waited, toolmaker short days, wood bought/sold/bartered and the food or goods for it, cold reasons, wood taken from the store, gifts and their judgments).
  - The release stays `city.release`.
- **Household fields** (count-only): `warmth_own_month`, `warmth_store_month`.
- **Metas stay comparison switches that set the fields** (`WinterOptions.is_on` = field or meta; the month step copies a meta to its field, as `pol1a_policies` does). The stance-ordered partial warming is behind `hearths_warm_in_part` until WIN1M: its order becomes stance first, then FUEL1's.
- **Readers switch from `has_meta`:** `City.get_tool_reserve` and the tools line in `apply_input_output_production`; `TownFuel.get_reserve`, `note_reserve_ahead`, `burn`'s `warm_in_part`; `TownMarket.hold`.
- **Determinism:** signals are read from saved state at fixed steps; the market and warming orders end in household id, with no noise; FUEL1's `_ahead` cache rebuilds from state; toggles and gifts take effect from the next reader call.

## 6. Measuring that each is a real choice (WIN1M; fixed before running)
TM3's sites and starts (balanced / forested / fertile_valley × s0-3, 6 years), FIX base, paired sign tests per town.
- **W1, W2, W4** (boom): *never* / *always* / *signal* (a stand-in, `--winter_steward=<ids>`, turns an option on the month it unlocks), plus *all-signal*. Natural: *never* and *all-signal*. 120 runs.
- **Partial warming:** legacy vs stance order (boom), 24 runs.
- **Sell and barter** (boom, under shared and private compacts): never / signal. Barter's good is the one its signal named. 96 runs.
- **Donate** (families-lead, boom): none / a stand-in giving each month to the coldest family in need / one giving to the largest contributor. 36 runs.
- **Readings to add** (test only): unlock days; carved goods; wood bought, sold, bartered and taken; woodcutters' cut; hand work and missed upkeep in winter; homes short of goods; cold deaths, departures, families cold 10+ days; gifts' `share_unfair` and trust.

| Choice | Works if | Cost shows as | Real choice if |
|---|---|---|---|
| W1 | less winter hand work | carved goods down | wins hand work in ≥ 3 towns, loses y6 people or goods in ≥ 3 |
| W2 | cold days down in market-dead towns | woodcutters' cut, winter food | y6 people splits ≥ 3 each way |
| W4 | first boom winter's cold down | winter tools down | same split |
| Partial warming | cold deaths and wasted wood down | proud families' cold, humbling | reported to the director; not a player choice |
| Sell | community food up, families' wood wants met | cold days after sales | splits by compact (helps private, hurts shared, or the reverse) |
| Barter | missed upkeep down (tools) | cold days after trades | splits by town |
| Donate (need) | that family's cold days and departure down | resentment from egalitarian / ambitious | need-giving beats contributor-giving on departures, and loses on trust in ≥ 3 towns |

- **Leadership gap:** *all-signal* vs *never*.
- **Dominance:** a choice that wins every measure in ≥ 10 of 12 towns becomes a candidate default.

## 7. Implementation slices (sonnet engineer; `sprint/2026-11-27/win1-*`)
1. **WIN1a, winter options:**
   - New `winter_options.gd` (`WinterOptions`): ids, `is_on`, `set_option`, states, `advance_month` (signals, unlocks, metas, mark, cold reasons), notices, cost lines.
   - City and Household fields; reader switches in city.gd, town_fuel.gd and town_market.gd.
   - `warm_in_part`'s stance order.
   - Count-only counters in `apply_input_output_production` (city.gd, high-risk).
   - A hook in `household_migration.gd` before the monthly resets.
   - Tests (`tests/winter_options_validation.gd`): off ≡ the TOOLR and FUEL1 reference towns, field for field; meta ≡ field; each signal fires in a built town, not a warm one; stance order on a built short day; save/load mid-autumn with W4 on gives identical next 60 days; an old save loads locked and off.
2. **WIN1b, the community's wood:**
   - `town_market.gd`: the community as seller, and barter. **Build after WOOD2c merges:** the same file, and its prices.
   - `WinterOptions.donate` with the judgment call.
   - Tests: selling never dips below the keep; barter conserves goods at relative prices; W2 and sell exclude each other in a month; a gift moves shares and calls the judgment only with social on; the same seed gives the same trades.
3. **WIN1c, UI:**
   - the card in both modes; notices; the fuel card pointer; the Families page line and Give firewood button.
   - `main.gd`, actions only: `set_winter_option`, `give_wood {household}`, and `show_winter_stores` (a view switch that calls `get_viewport().set_input_as_handled()`).
   - A sidebar test of row states. Validate with `scripts/validate_project.ps1`.
4. **WIN1d, harness and measure:** the stand-ins, readings and runs → `docs/sprint/results/WIN1_measure.md`.

**Scale:** a monthly O(n) pass, one more market seller, sorting only on short days, two counters per family.

**Grounding:** parishes bought winter stock from the common purse (the 1601 Act's "convenient stock"), and gave fuel doles to the poor by need. Barter in kind was ordinary village exchange where coin was scarce.

## 8. Owner questions
*Answered 2026-12-03:* no storehouse for "Bank wood for winter"; several unlocks in one winter; the community's wood is sold, bartered, donated or offered freely, and the experimental design is left to the director. No new questions.

Wood (`WOOD2_scarcity_value.md`, meta `wood_reckoning`): each family reckons its own winter wood gap and closes it by gathering, buying or drawing on the store. Families gathering ahead lower the draw W4 protects. The community's sales meet families' buy plans, and W2 buys only for families who will draw. Read WIN1M after WOOD2M, or run it in both states.
