# Winter stores: three winter fixes as player options (brief WIN1, 2026-12-03)
Status: design only. Owner decision 2026-12-03: W1 `tool_reserve` (TOOLR), W2 `community_buys_wood` (WOOD1, in the TOOLR brief), W4 `fuel_reserve_ahead` (FUEL1, in the BOOM1 brief) become options for the player, not fixed defaults. W3 `hearths_warm_in_part` stays a separate yes/no and is out of scope here. Evidence: `docs/sprint/results/TM3_measure.md` (all four together: boom cold family-days -1,382 a town, 10 of 12 lower, p = 0.039; growth noise; never split).

## The decision it creates
**What the community keeps back for winter, and what it pays for it.** Each option moves goods from a use the town values now to the winter. Each has a cost that falls on someone (carvers, woodcutters, the commons' food, autumn toolmaking), and each is right in some towns and wrong in others (TOOLR: the reserve helped balanced_1, hurt wood-bound balanced_3; WOOD1: buying rescued market-dead balanced_3, cost market-alive balanced_1). The player meets it after a first hard winter, then comes back about once a year, in autumn, or when the card says an option is costing more than it saves. Families still answer the rest themselves (gathering wood, taking up woodcutting, leaving).

## 1. Where they live, names and wording
**One card, "Winter stores", in the Community page's Shared resources section** (`SidebarCommunityPage`, beside the compact, Giving back and the commons). Not in Policies:
- Policies are petition answers (`TownPolicies.KINDS`), tiered by `SettlementStage`, and shown only when petitions are on. These are standing settings on the community's goods, the same kind as the compact's rates, the release and the commons' reserve days.
- Shared resources renders in both modes (the builder branch at `community_page.gd` `build`, and families-lead's `get_stores`). The implementer makes sure the card shows in a families-lead town even with `influence` off. Today `get_stores` needs it on.
- The fuel card stays a reading with a pointer, not a home: settings are revisited in a menu, not toggled from an alert.

Rows, each with a state tag (locked / off / on / paused), one line of what it does, one line of its cost now, and On/Off toggle buttons (`{"action": "set_winter_option", "id", "on"}`):

| Option | Row title | What it does (player words) | Cost line, from readings that exist |
|---|---|---|---|
| W1 `tool_reserve` | **Keep the mending tools** | "Carvers and sculptors use only the community's tools beyond a season of upkeep: %d tools now (`City.get_tool_reserve`)." | "The store holds %d tools: carving waits until it holds more." Shown when community tools ≤ reserve. Plus the homes short of goods (`HomeLadder` goods rung). |
| W2 `community_buys_wood` | **Buy families' spare firewood** | "On market day the community buys the wood families can spare, paying from its food beyond the table's reserve, for the hearths and the toolmaker." | "Last season: bought %d wood for %d food." Plus "The woodcutters cut %d last season against %d the season before," because paid woodcutters may work less (WOOD1). |
| W4 `fuel_reserve_ahead` | **Bank wood for winter** | "From autumn, workshops leave next winter's hearth wood in store: %d now (`TownFuel.get_reserve`)." | "Toolmaking waits on it." This line exists on the holders card already. Plus "Workplaces worked by hand now: %d." |

The card's footer is one muted line: "None of these is always right. Each keeps something for winter that the town would otherwise use now."

**Seeing it work or misfire** (no new effect, just readings):
- The fuel card adds one line and a **Winter stores** button (`{"action": "show_winter_stores"}`) in two cases:
  - an option is unlocked and off while its signal (below) reads live;
  - an option is on and its cost shows: carving idle and homes short of goods (W1), woodcutters' cut down by more than a third season on season (W2), or a staffed toolmaker idle with workplaces by hand in winter (W4).
- Both fuel card variants get it (`get_fuel_card` and `get_fuel_holders_card`).
- W2's effect shows on the holders card's "who holds the wood" line, and on the Market day card (`market_traded`).
- The Winter stores card repeats one holder line itself, so it doesn't depend on the `fuel_card_shows_holders` meta.

## 2. What the player knows, before and after choosing (owner, 2026-12-03)
Everything below appears on screens the player already visits: the overview's notices and fuel card, the Community page's Shared resources, and the council. There is no new page and no new overlay.

**Where a home's wood comes from today** (`HouseholdEconomy`, `TownFuel.burn`):
- **Families get wood themselves.** Gathering wood is one of a family's monthly side-work choices (10-30% of its day, at a third of a woodcutter's rate). It needs woods within `WOODS_REACH` (4 tiles) of home, scaled by `get_woods_land`, and fewer trees give less wood. Cold weighs heavily toward choosing it. Under a compact, everything gathered is the family's own, carried to its own building site first. A woodcutter's family cuts its own as well.
- **Under a compact,** each hearth burns its family's own wood first (cut or gathered), and the community's wood warms what is left.
  - A family's own wood warms only its own hearth. A woodcutter's family holding 400 wood can't warm a neighbour.
  - Hoarders burn the community's wood before their own. Proud families take it only when their own runs out.
  - The release keeps part of the community's wood back for hearths in danger.
  - A hearth goes cold when the community's wood can't cover it.
- **Pooled towns** burn from the one store.

So a home goes cold for one of three reasons:
- it has no woods near to gather from;
- it chose other side work, such as a garden or spinning;
- the store was short.

Meanwhile a full woodpile may stand nearby that is someone else's.

**Homes' warmth, shown** (one new reading):
- Each family keeps two month counters, written in `burn` and cleared at the month step with the other month counters: `warmth_own_month` (wood burned from its own) and `warmth_store_month` (from the community). These are count-only fields in household.gd (high-risk).
- At the month step, each home with cold days gets one reason, the first that holds:
  - `no_woods`: `get_woods_land` is 0;
  - `other_work`: its `secondary_activity` isn't "wood";
  - otherwise `store_short`.
  The counts go in `winter_tally["cold_why"]`.
- **Winter stores card**, first two lines:
  - "Last month homes burned %d wood of their own (cut or gathered) and %d from the community's store."
  - "Cold homes: %d no woods within reach of home, %d chose other side work this month, %d the community's wood ran short." A single cold home is named with its one reason, for example "The Millers went cold: no woods within reach of home."
- The **fuel card** gets the same cold-homes line when hearths are cold.
- **Families page**, each family's detail, one line: "Warmth last month: %d%% from its own wood. Woods near home: plenty / few / none. Side work: %s."
- **The reasons point to answers that already exist:**
  - no woods near: mark woods to fell, or homes nearer the woods;
  - other side work: appeal for wood (`FocusedAppeal`), or the priority;
  - store short: the compact's wood rate, the release, a woodcutter, or W2/W4.

The Winter stores card also says this in words, so the player doesn't have to work it out:
- "Each home burns its own family's wood first, whether cut or gathered, then the community's. One family's wood never warms another's hearth."
- Under the compact, it adds: "The community holds %d wood; families hold %d of their own (woodcutters %d)."

**Before choosing.** The problem is named when the option unlocks. The cost and the holders are on the card.

| | The problem (unlock notice, once; also a council line when petitions are on) | What it would cost, shown on the row while off | Who holds what (on the card) |
|---|---|---|---|
| W2 | "Hearths went cold on %d days last month while families held %d wood of their own and the community %d. The community could buy families' spare wood with its food: Community, Winter stores." | "It would spend up to %d of the community's spare food (now %d beyond the table's reserve). Woodcutters paid in food may cut less." | Community vs families' wood (woodcutters' part), the line above. |
| W4 | "Hearths went cold on %d days this winter while the toolmaker had used the town's wood. From autumn the workshops could leave next winter's hearth wood in store: Community, Winter stores." | "This autumn it would keep about %d wood from the workshops (`get_reserve_ahead`, read now). Toolmaking would wait on it." | Same wood line, plus the toolmaker's state ("working" / "waiting for wood"). |
| W1 | "%s works by hand for want of tools while carvers still draw on the store. Carvers could leave a season of upkeep tools in store: Community, Winter stores." | "Carvers would leave %d tools (`get_tool_reserve`); the store holds %d, so carving would stop now / go on." | "The community holds %d tools; families %d (toolmakers' families %d)." This is the TOOLS1 stranded-tools reading, as one line. |

**After choosing.** Is it working or misfiring? The row's cost line carries one new line per option. Everything else is a reading that exists already.

| | Working | Misfiring (also pointed to from the fuel card, as in section 1) |
|---|---|---|
| W1 | "Kept for upkeep: %d tools; workplaces by hand now %d." Existing: the overview's tools and upkeep cards. | "Carving has waited %d days this season; %d homes short of goods." Existing: the `HomeLadder` goods rung. |
| W2 | "Last season: bought %d wood for %d food." Existing: the hearths' line on the holders card, and Market day. | "Woodcutters cut %d last season against %d before." Also "The commons holds no more than the reserve" (the existing commons card warning) when its food runs down. |
| W4 | "Banked for winter: %d wood (the hearths need about %d to winter's end)." Existing: the holders card's "Workshops leave %d..." line. | "The toolmaker waited for wood %d days this season; workplaces by hand %d." Read from the same short-of-wood test as the signal. |

The reading the card leads with is the one that would change the player's choice. The rest goes in the expander's muted lines, so the card stays short.

## 3. Unlock: the new problem each answers
No tier gate. Each unlocks on the month step (`HouseholdMigration`'s monthly pass, read **before** `cold_days_this_month` is cleared) when its problem is first read. The problem is one the town's earlier levers can't fix: the compact's wood rate and the release act only on wood cut from now on, not wood already held or already burned. An unlock is earned and stays, as POL1 decided for tiers.

A **cold month** is a month with ≥ `HARDSHIP_COLD_DAYS` (10) short hearth days: `city.fuel_short_days` less a saved mark taken at the last month step.

| Option | Signal (all from state the sim already keeps) | Also needs (live; the row is "paused" without it) |
|---|---|---|
| W2 | A cold month under a compact while families' own wood (sum of `TownLedger.get_share(h, "wood")`) exceeds the community's. The wood is in town but not the hearths'. This is the harness `cold_hearths` limit at a 10-day threshold. | A compact (`TownMarket.is_on`), since the market is the channel. |
| W4 | A cold month in winter (season 3) while a toolmaker is staffed: autumn's wood went to the workshops and nothing was banked. | Nothing more. |
| W1 | In autumn or winter, at the month step: a food workplace is worked by hand (`Building.is_working_by_hand`) while a carver or sculptor is staffed. | Nothing more. |

- The unlock adds one overview notice, once (wording in section 2). With petitions on, it also adds one council line. Locked rows show the road ahead ("Opens if hearths go cold while families hold wood the community can't reach").
- **No institution.** These are a frontier town's first-winter problems, at Hamlet or early Village, and the community store already exists. Owner question 1 covers a storehouse for W4.
- Timing check from TM3's FIX boom logs: where the 20-day `cold_hearths` limit fired, it came at d299-d329, against collapses at d419-d899. A 10-day signal fires earlier and in more towns, so the unlock usually precedes the bust by a season or more. The player answers the next autumn, which is the decision BOOM1 asks for.

## 4. States and default
- **On or off, each.** No graded steps: the grading the player needs already lives in the compact's wood rate, the release and the commons' reserve days. A second knob per option would invite fiddling without a different trade-off. WOOD1's "buy only a market day's worth" is a tuning question for the measure, not a player step.
- **Default once unlocked: off** (today's play). TM3 showed no growth gain and a real cost for each one. The unlock notice is the prompt, and the choice stays the player's. A loaded old save has all three locked and off.

## 5. Saves and determinism
- **City fields** (`city.gd`, high-risk: fields and a comment only): `winter_tool_reserve`, `winter_buys_wood`, `winter_bank_wood` (bool, false); `winter_unlocked: Dictionary` (id -> day, id + "_signal" -> which reading), `winter_tally: Dictionary` (per option, this season and last: carving days waited, toolmaker days short of wood); `winter_short_mark: int`; `winter_wood_bought: Dictionary` ({"season": [wood, food], "last": [wood, food]}) for W2's cost line. They are plain values, so `SaveCodec` saves them with no `GameState` line. The engineer confirms in the save audit.
- **Metas stay as comparison switches that set the fields:** each reader becomes `WinterOptions.is_on(city, id)` = field or `has_meta(id)`. The month step copies a meta into its field, as `pol1a_policies` does, so a comparison save records it. In a comparison run, a meta also counts as unlocked.
- **Readers to switch from `has_meta`:**
  - `City.get_tool_reserve` and the tools line in `apply_input_output_production` (city.gd ~1564, ~2015);
  - `TownFuel.get_reserve` and `note_reserve_ahead`;
  - `TownMarket.hold`'s call to `community_buys_wood`, which also adds to `winter_wood_bought`.
- **Determinism:**
  - Signals are read from saved state at a fixed day, with no RNG.
  - FUEL1's unsaved `_ahead` cache is rebuilt from state each day, and `get_reserve` computes it itself when stale. So a load, or a toggle made after the day's `burn`, decides as the original would have.
  - A toggle takes effect from the next reader call, like `change_compact_rate`.

## 6. Measuring that each is a real choice (WIN1M; arms and targets fixed before running)
- **Design:** TM3's sites and starts (balanced / forested / fertile_valley x s0-3, 6 years), boom (`--arrivals=4`) and natural. Base: TM3's FIX metas, with W3 held at its owner state (off until decided). Paired sign tests per town.
- **Arms per option:**
  - *never*;
  - *always*: the meta on from day 1;
  - *signal*: a harness stand-in, `--winter_steward=<ids>`, that turns the option on the month it unlocks and never off. It is a player who answers the notice.
- **Runs:** boom gets all 3 options x 3 arms (7 distinct arms, since *never* is shared), plus *all-signal*. Natural gets *never* and *all-signal*. That is 8 x 12 + 2 x 12 = 120 runs.
- **Harness readings to add** (test code only, in `growth_pressure_check.gd`):
  - unlock day per option;
  - carved goods made a season;
  - community wood bought and food paid a season;
  - woodcutters' cut a season;
  - upkeep missed and workplaces by hand in winter;
  - homes short of goods.

| Option | It works if (vs never) | Its cost shows as | Real choice if |
|---|---|---|---|
| W1 | Fewer winter workplaces by hand and less upkeep missed | Carved goods down, more homes short of goods | *always* beats *never* on winter hand work in ≥ 3 towns AND loses on y6 people or goods in ≥ 3 towns |
| W2 | Cold family-days and winter tools made improve in market-dead towns | Woodcutters' cut down, community food at winter's end down | the sign of y6 people splits (≥ 3 towns each way), and the split tracks market activity before the unlock |
| W4 | First boom winter's cold family-days down | Winter tools made down, by-hand up | same split rule on y6 people or hand work |

Two more readings:
- **Leadership gap:** *all-signal* vs *never*, on y6 people and cold departures. A positive gap means answering the notice pays.
- **Dominance check:** if *always* beats *never* on every measure in ≥ 10 of 12 towns, the option is not a choice. Report it to the owner as a candidate default instead.

## 7. Implementation slices (sonnet engineer; one branch each, `sprint/2026-11-27/win1-*`)
1. **WIN1a, domain.**
   - New `scripts/domain/winter_options.gd` (`WinterOptions`): ids and names, `is_on`, `set_option`, `get_state`, `advance_month` (signals, unlock, meta-to-field, mark), the signal readers, `get_notices`, `get_cost_lines`.
   - City fields as in section 5. Readers switch in city.gd, town_fuel.gd and town_market.gd. A hook in `household_migration.gd` runs before the monthly resets.
   - `winter_tally` gets two counters, and only while the option is on, so play with them off is untouched. Both go in `apply_input_output_production`, where the capped output is 0:
     - a carver's or sculptor's day held back by the tool reserve;
     - a staffed toolmaker's day short of wood.
     That function is in city.gd (high-risk): count only, and change no formula.
   - Tests: `tests/winter_options_validation.gd`. With fields and metas off, TOOLR's (`tool_reserve_reference_town.gd`) and FUEL1's (`winter_wood_reference_town.gd`) reference towns match field for field. Meta on ≡ field on (identical runs). Each signal fires in a built town and not in a warm one. Save/load mid-autumn with W4 on gives identical next 60 days. An old save loads locked and off.
2. **WIN1b, UI.**
   - `community_page.gd`: `get_winter_card` in Shared resources, both modes.
   - `overview_page.gd`: the unlock notice and the fuel card's pointer line or button.
   - `main.gd` (actions only): `set_winter_option` → `WinterOptions.set_option`; `show_winter_stores` is a view switch, calls `get_viewport().set_input_as_handled()` and opens the expander, as `show_policies` does.
   - Tests: a sidebar test that the card shows locked, off, on and paused rows, and that the pointer appears on a cold month with an option off.
   - Validate with `scripts/validate_project.ps1`.
3. **WIN1c, harness and measure:** the stand-in and readings above, then WIN1M (results to `docs/sprint/results/WIN1_measure.md`).

**Scale:** one monthly pass over households and buildings (O(n)), and no per-family state. It works the same at 20 or 2,000 households.

**Grounding:** parishes did buy and keep stock for winter from the common purse. The 1601 Poor Relief Act let overseers buy "a convenient stock" of materials from the rate. Woodcutters paid in kind working to need is the plausible cost WOOD1 saw.

## 8. Owner questions (yes/no, with recommendation)
1. **Should "Bank wood for winter" need a storehouse standing** (an institution, live, the row paused without one)? *Recommended: no.* It answers a Hamlet-stage first-winter problem, and a gate there adds ceremony rather than a new problem. Revisit for higher-tier fuel settings (charcoal, town fuel stores).
2. **May the first hard winter unlock W2 and W4 in the same month** if both signals read? That gives a menu of two at once instead of staggered unlocks. *Recommended: yes.* Both are the same winter's honest problems, and staggering them artificially would hold back an answer the town needs.

Dependency note: none of the three needs W3. But TM3's cold gains were measured with W3 on, and the all-or-nothing hearth wastes part of any wood W2 or W4 banks. If the owner says yes to W3, WIN1M's base changes, so run it after that call or in both states.

Wood (`WOOD2_scarcity_value.md`, meta `wood_reckoning`): each family reckons its own winter wood gap and closes it by gathering, buying or drawing on the store, priced by what its own work would make. Families gathering ahead lower the draw W4 protects. W2 buys less at a higher price, and only for the families who will draw (its want becomes their unclosed gaps). WIN1M should be read after WOOD2M, or run with it in both states.
