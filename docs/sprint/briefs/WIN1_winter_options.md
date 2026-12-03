# Winter stores: the winter fixes as player options (brief WIN1, 2026-12-03)
Status: design only. Owner decisions 2026-12-03:
- W1 `tool_reserve` (TOOLR), W2 `community_buys_wood` (WOOD1, in the TOOLR brief) and W4 `fuel_reserve_ahead` (FUEL1, in the BOOM1 brief) become options for the player, not fixed defaults.
- On W3 `hearths_warm_in_part` the owner said: "it depends on who owns the wood and what they want to do with it." So:
  - families' own wood follows their values (WOOD2c, being built: planning horizon and surplus by values);
  - **the community store's handout on a short day becomes a fourth option here, the player's rule.**
- Evidence: `docs/sprint/results/TM3_measure.md` (all four together: boom cold family-days −1,382 a town, 10 of 12 lower, p = 0.039; growth noise; never split).

## The decision it creates
**What the community keeps back for winter, what it pays for it, and whom its wood warms first when it runs short.** Each option moves goods from a use the town values now to the winter, at a cost that falls on someone: carvers (W1), woodcutters and the commons' food (W2), autumn toolmaking (W4), the families warmed last (the handout).

Each is right in some towns and wrong in others. TOOLR's reserve helped balanced_1 and hurt balanced_3; WOOD1's buying rescued market-dead balanced_3 and cost balanced_1.

The player meets these after a first hard winter, then comes back about once a year, in autumn, or when the card says an option is costing more than it saves. Families answer the rest themselves: gathering, taking up woodcutting, leaving.

## 1. Where they live, names and wording
**One card, "Winter stores", in the Community page's Shared resources section** (`SidebarCommunityPage`, beside the compact, Giving back and the commons). Not in Policies:
- Policies are petition answers, tiered, and shown only when petitions are on. These are standing settings on the community's goods, like the compact's rates and the release.
- Shared resources renders in both modes. The builder branch is in `build`; families-lead is in `get_stores`, which today needs `influence` on. Make the card show either way.
- The fuel card stays a reading with a pointer, not a home: settings are revisited in a menu, not toggled from an alert.

Each row has a state tag (locked / off / on / paused), one line of what it does, one line of its cost now, and toggles (`{"action": "set_winter_option", "id", "value"}`):

| Option | Row title | What it does (player words) | Cost line |
|---|---|---|---|
| W1 `tool_reserve` | **Keep the mending tools** | "Carvers and sculptors use only the community's tools beyond a season of upkeep: %d tools now." | "The store holds %d tools: carving waits until it holds more." Plus homes short of goods (`HomeLadder`). |
| W2 `community_buys_wood` | **Buy families' spare firewood** | "On market day the community buys the wood families can spare, paying from its food beyond the table's reserve." | "Last season: bought %d wood for %d food. Woodcutters cut %d (season before %d)." |
| W4 `fuel_reserve_ahead` | **Bank wood for winter** | "From autumn, workshops leave next winter's hearth wood in store: %d now." | "Toolmaking waits on it. Workplaces by hand now: %d." |
| W3 `store_handout` | **Who the store warms first** | Four rules (section 4). | "Last month: %d short days; cold 10+ days: %d families; %d thought the handout unfair." |

Footer, muted: "None of these is always right. Each keeps something for winter, or someone warm, at another's cost."

The fuel card (both variants) adds one line and a **Winter stores** button (`{"action": "show_winter_stores"}`) in two cases:
- an option is unlocked and off while its signal reads live;
- an option is on and its cost shows. The triggers:
  - W1: carving idle with homes short of goods;
  - W2: woodcutters' cut down by more than a third season on season;
  - W4: a staffed toolmaker idle with workplaces by hand in winter;
  - W3: more than a quarter of families resenting the handout.

## 2. What the player knows, before and after choosing (owner, 2026-12-03)
All of this goes on screens the player already visits: overview notices, the fuel card, Shared resources, the Families page, the council.

**Where a home's wood comes from** (`HouseholdEconomy`, `TownFuel.burn`):
- **Families get wood themselves.** Gathering wood is a monthly side-work choice: 10-30% of the day, at a third of a woodcutter's rate. It needs woods within `WOODS_REACH` (4 tiles) of home, and cold pulls families toward it. Under a compact, everything gathered is the family's own, carried to its own building site first.
- **Under a compact,** each hearth burns its family's own wood first, then the community's.
  - A family's own wood never warms another's hearth.
  - Hoarders draw on the store first. Proud families draw only when their own runs out.
  - The release keeps some back for hearths in danger.
  - When the store can't warm every hearth drawing on it, the handout rule (W3) decides who it warms first.
- **Pooled towns** burn from the one store.

**Homes' warmth, shown:**
- Each family keeps two month counters, written in `burn` and cleared at the month step: `warmth_own_month` and `warmth_store_month`. These are count-only fields in household.gd (high-risk).
- Each cold home gets one reason, the first that holds: `no_woods` (`get_woods_land` is 0), `other_work` (its side work isn't wood), else `store_short`.
- **Card lines:**
  - Winter stores card, first: "Last month homes burned %d wood of their own and %d from the store. Cold homes: %d no woods within reach of home, %d chose other side work this month, %d the community's wood ran short."
  - A single cold home is named: "The Millers went cold: no woods within reach of home."
  - The same cold-homes line appears on the fuel card.
  - Under the compact: "The community holds %d wood; families hold %d (woodcutters %d)."
- **Families page,** each family: "Warmth last month: %d%% from its own wood. Woods near home: plenty / few / none. Side work: %s."
- **The reasons point to answers that already exist:** no woods → mark woods to fell, or homes nearer the woods; other work → appeal for wood, or the priority; store short → the wood rate, the release, a woodcutter, W2/W4.

**Before choosing:** the unlock notice names the problem (once; also a council line when petitions are on), and each row shows its cost while off.

| | Unlock notice | Shown on the row while off |
|---|---|---|
| W2 | "Hearths went cold on %d days last month while families held %d wood of their own and the community %d. The community could buy families' spare wood with its food: Community, Winter stores." | "It would spend up to %d of the community's spare food (%d beyond the table's reserve). Woodcutters paid in food may cut less." |
| W4 | "Hearths went cold on %d days this winter while the toolmaker had used the town's wood. From autumn the workshops could leave next winter's hearth wood in store: Community, Winter stores." | "This autumn it would keep about %d wood from the workshops (`get_reserve_ahead`). Toolmaking would wait on it." |
| W1 | "%s works by hand for want of tools while carvers still draw on the store. Carvers could leave a season of upkeep tools in store: Community, Winter stores." | "Carvers would leave %d tools; the store holds %d, so carving would stop now / go on." Plus "The community holds %d tools; families %d (toolmakers' %d)." |
| W3 | "Today the community's wood couldn't warm every hearth that draws on it: %d went cold. The store now warms %s first; you can choose who: Community, Winter stores." | Each rule's one line: who it protects, who it leaves cold. Plus "%d families in danger now; %d hearths draw on the store." |

**After choosing:** one new line per option. The rest are existing readings.

| | Working | Misfiring |
|---|---|---|
| W1 | "Kept for upkeep: %d tools; workplaces by hand %d." | "Carving has waited %d days this season; %d homes short of goods." |
| W2 | "Last season: bought %d wood for %d food." The holders line and Market day. | Woodcutters' cut down; the commons card's existing "holds no more than the reserve" warning. |
| W4 | "Banked for winter: %d wood (hearths need about %d to winter's end)." | "The toolmaker waited for wood %d days this season; workplaces by hand %d." |
| W3 | "Short days: %d; warmed first most often: %s; cold deaths this year %d." | "%d families thought the handout unfair (%s most)." Read from the fairness judgment, section 4. |

## 3. Unlock: the new problem each answers
No tier gate and no institution (owner, answered). Each unlocks when its problem is first read, and an unlock is earned and stays (as POL1). One hard winter may unlock several at once (owner, answered).

The problems are ones the earlier levers can't fix. The wood rate and the release act only on wood cut from now on.

A **cold month** has ≥ `HARDSHIP_COLD_DAYS` (10) short hearth days: `city.fuel_short_days` less a saved mark. It is read at `HouseholdMigration`'s month step, before `cold_days_this_month` is cleared.

| Option | Signal | Needs (live; "paused" without) |
|---|---|---|
| W3 | **The first short day** the store couldn't warm every hearth drawing on it, read in `TownFuel.burn`. It unlocks that day and its default applies at once. | Hearths burning |
| W2 | A cold month under a compact while families' own wood exceeds the community's | A compact (`TownMarket.is_on`) |
| W4 | A cold month in winter while a toolmaker is staffed | — |
| W1 | In autumn or winter: a food workplace worked by hand while a carver or sculptor is staffed | — |

Locked rows show the road ahead ("Opens if hearths go cold while families hold wood the community can't reach").

Timing from TM3's FIX boom logs: the 20-day `cold_hearths` limit fired at d299-d329, against collapses at d419-d899. The 10-day signal fires earlier, so the unlock usually comes a season or more before the bust.

## 4. States, the handout rules, and fairness
**W1, W2, W4: on or off, default off** once unlocked (today's play). The grading the player needs already lives in the compact's rate, the release and the commons' reserve.

**W3: one of four rules for the store's wood on a short day.** Each is an order for `TownFuel.warm_in_part`. Hoarders burn their own as now. Wood that warms no one stays in store for tomorrow, as FUEL1 built.

| Rule | Order | Protects | Leaves cold |
|---|---|---|---|
| **The weakest first** (default) | in danger (`TownCommons.is_in_danger`), then most cold days this month, then largest need, then id (FUEL1's rotating order) | the families nearest death | the healthy, even if cold often |
| **Turn and turn about** | most cold days this month, then id: everyone takes turns at the cold | no one above another | those in danger, if their turn falls |
| **Working families first** | families with a working holding, then the weakest-first order | the town's output in winter | the idle, the old, newcomers |
| **Largest families first** | largest hearth need, then id | the most people per hearth (children) | small households |

- **All-or-nothing is not offered.** Today, on a short day the burned wood warms no hearth at all. No family would choose to burn wood that warms no one, and the vision asks that hardship be real, not wasted.
  - It stays only as the legacy value (`""`) for old saves and the comparison baseline, until the measure and the owner's word replace it.
- **Equal light share** means equal turns here, not partial warmth. A hearth is warm or cold for the day (S3's model), so "an equal light share for all" is the same days of cold spread evenly.

**Fairness, judged by families through the existing judgment** (`TownSocial.judge_distribution`, ~1095; only where `city.social.enabled`):
- Each month, the family the store warmed on the most short days while others went cold (≥ 3 such days; a city tally of favoured days per household, cleared monthly) is the target: `judge_distribution(target, "The store warmed %s's hearth while others went cold")`.
- *Turn about* favours no one and calls no judgment.
- The judgment's own terms decide:
  - **Moved by need** (`EMPATHY` > 0 or `charitable`) accept a target in need. They favour *the weakest first*.
  - A target who has given at least the town's middle in help (`help_given`) is judged deserved. Contributors accept *working families first*, and `hierarchical` and `deferential` families resent it less.
  - **`egalitarian`** families and high `AMBITION` resent any favour. They favour *turn about*, the only rule that never singles anyone out.
  - *Largest families first* has no value behind it in the judgment except need. It is resented unless the large family is in danger. That is its real cost.
- Resentment costs trust and ties, as for grants. The tally `winter_tally["handout_unfair"]` counts the season's `share_unfair` experiences from it, for the cost line.

## 5. Saves and determinism
- **City fields** (`city.gd`, high-risk: fields and a comment only), plain values that `SaveCodec` saves with no `GameState` line (confirm in the save audit):
  - `winter_tool_reserve`, `winter_buys_wood`, `winter_bank_wood` (bool);
  - `store_handout: String` ("" legacy; "weakest", "turns", "working", "largest");
  - `winter_unlocked` (id -> day and signal);
  - `winter_short_mark: int`;
  - `winter_tally` (this season and last: carving days waited, toolmaker days short of wood, wood bought / food paid, cold reasons, favoured days by household, handout unfair).
- **Household fields** (high-risk, count-only): `warmth_own_month`, `warmth_store_month`.
- **Metas stay as comparison switches that set the fields:**
  - each reader becomes `WinterOptions.is_on(city, id)` = field or `has_meta(id)`;
  - the month step copies a meta into its field, as `pol1a_policies` does;
  - `hearths_warm_in_part` maps to `store_handout = "weakest"`.
  - **W3's unlock is itself behind the meta `winter_handout_choice`** (default off) until WIN1M, because setting a rule changes play from today's all-or-nothing.
- **Readers switch from `has_meta`:** `City.get_tool_reserve` and the tools line in `apply_input_output_production`; `TownFuel.get_reserve`, `note_reserve_ahead` and `burn`'s `warm_in_part` call (it takes the rule); `TownMarket.hold`'s call to `community_buys_wood`.
- **Determinism:** signals are read from saved state at fixed steps, with no RNG; the handout orders end in household id, with no noise; FUEL1's unsaved `_ahead` cache rebuilds from state; a toggle takes effect from the next reader call.

## 6. Measuring that each is a real choice (WIN1M; fixed before running)
- **Design:** TM3's sites and starts (balanced / forested / fertile_valley × s0-3, 6 years), FIX base, paired sign tests per town.
- **W1, W2, W4** (boom): *never* / *always* (meta from day 1) / *signal* (a stand-in, `--winter_steward=<ids>`, that turns the option on the month it unlocks). Plus *all-signal*; natural gets *never* and *all-signal*. That is 120 runs.
- **W3** (boom, families-lead so the judgment runs): legacy all-or-nothing / weakest / turns / working / largest, 60 runs.
- **Readings to add** (`growth_pressure_check.gd`, test only): unlock day per option; carved goods made; wood bought and food paid; woodcutters' cut; upkeep missed and hand work in winter; homes short of goods; cold deaths and departures; families cold 10+ days; `share_unfair` from the handout, and trust.

| Option | Works if (vs never / legacy) | Cost shows as | Real choice if |
|---|---|---|---|
| W1 | Less winter hand work and missed upkeep | Carved goods down | wins hand work in ≥ 3 towns AND loses y6 people or goods in ≥ 3 |
| W2 | Cold days and winter tools improve in market-dead towns | Woodcutters' cut, winter food down | y6 people splits (≥ 3 towns each way), tracking market activity |
| W4 | First boom winter's cold days down | Winter tools down, hand work up | same split on y6 people or hand work |
| W3 | Each rule beats legacy on cold deaths | Resentment, wider cold, deaths among those it leaves | no rule is best on both cold deaths and resentment/departures in ≥ 9 of 12 towns |

- **Leadership gap:** *all-signal* vs *never*.
- **Dominance:** an option that wins every measure in ≥ 10 of 12 towns goes to the owner as a candidate default, not a choice.

## 7. Implementation slices (sonnet engineer; `sprint/2026-11-27/win1-*`)
1. **WIN1a, domain.**
   - New `scripts/domain/winter_options.gd` (`WinterOptions`): ids, names, `is_on`, `set_option`, `get_state`, `advance_month` (signals, unlocks, metas, mark, cold reasons, the handout's fairness call), notices, cost lines.
   - The City and Household fields.
   - Reader switches in city.gd, town_fuel.gd and town_market.gd.
   - `warm_in_part` takes the rule's order.
   - Counters in `apply_input_output_production`, count only (city.gd, high-risk).
   - A hook in `household_migration.gd` before the monthly resets.
   - Tests, `tests/winter_options_validation.gd`: with fields and metas off, TOOLR's and FUEL1's reference towns match field for field; meta on ≡ field on; each signal fires in a built town and not in a warm one; each handout rule's order on a built short day; the judgment is called for the favoured family and not under *turns*; save/load mid-autumn with W4 on gives identical next 60 days; an old save loads locked and off, with the handout "".
2. **WIN1b, UI.**
   - `community_page.gd` `get_winter_card`, in both modes.
   - `overview_page.gd`: notices and the fuel card pointer.
   - Families page line.
   - `main.gd`, actions only: `set_winter_option`, and `show_winter_stores`, a view switch that calls `get_viewport().set_input_as_handled()`, as `show_policies` does.
   - A sidebar test for the rows' states. Validate with `scripts/validate_project.ps1`.
3. **WIN1c, harness and measure:** stand-in, readings, WIN1M → `docs/sprint/results/WIN1_measure.md`.

**Scale:** a monthly O(n) pass, the handout sort only on short days (O(n log n)), and per-family state of two counters.

**Grounding:** parishes bought winter stock from the common purse (the 1601 Act's overseers' "convenient stock"), and fuel doles to the poor went by need or by turn in parish practice. Woodcutters paid in kind working to need is the plausible cost WOOD1 saw.

## 8. Owner questions
- *Answered 2026-12-03:* no storehouse for "Bank wood for winter"; one hard winter may unlock several options at once; W3 becomes the player's handout rule here.
- **Keep "Largest families first" as a rule,** though no value in the fairness judgment supports it but need? *Recommended: yes.* It protects children at a visible cost, and a real choice should include one players regret.
- **Default rule when the handout unlocks: "The weakest first"** (FUEL1's measured order: fewer cold deaths)? *Recommended: yes.*

Wood (`WOOD2_scarcity_value.md`, meta `wood_reckoning`): each family reckons its own winter wood gap and closes it by gathering, buying or drawing on the store, priced by what its own work would make. Families gathering ahead lower the draw W4 protects and the short days the handout rules over. W2 buys less, at a higher price, and only for the families who will draw. Read WIN1M after WOOD2M, or run it in both states.
