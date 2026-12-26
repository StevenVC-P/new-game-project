# Handoff

What is true right now. Durable detail lives in the linked docs, and past milestones are in git history and each design doc's log. Update this when a milestone closes.

*Last updated: 2026-12-26 (the first item below; the next four are from 2026-12-25, the rest from 2026-12-14).* `develop` holds the 2026-11-27 sprint and the cities milestones below; gate 101 of 101 at 1acbe44 (C2c). The owner merged `develop` into `main` on GitHub (PR #1, 6507b01): `main` there is `develop` as pushed on 2026-12-13 (318f877). The merges since (C2b, ore towns, the token budget, the owner's calls, C3b, C2c) wait for the owner's next push. The main folder checks out `develop` for the playtest; local `main` is behind GitHub's.

## Next Session Starts Here

0. **Start here: a realm of many towns** (2026-12-26; the owner: many cities and regions, local leaders, foreign relations, trade near and far). The design, its order (R0 to R4) and what is built: `docs/REALM.md`.
   - **R0, faster towns: done**, in `develop`, not pushed. A 56-family town, alone on the machine: 402 ms a day to 131, ending in the same state (531288758). `tests/sim/town_bench.gd` measures it, and `--check` proves shared figures are never stale. Towns to bench are written by `--meta=keep_town`.
   - **R1 to R3, built, not played:** a family keeps a town for the player, families found a second town, and a town can be lost. On with "The whole world". R1's test is met: a kept town does no worse than one left alone, and leaders of opposed views leave different towns. Watch: a sharing leader also grew the bigger town, 9 times in 12.
   - **R5 and R6, built, not played:** a town asks for a leader of its own, or is granted the choice for good (`KeeperClaims`); one town's fighters stand with another (`RealmGuard`; no raid has come to a pair of towns in a run yet).
   - **Next:** most of the realm starts at a second town, and only 1 of 4 scripted towns founded one in seven years (`docs/REALM.md`, at the end). Let the player put by wood and tools for settlers, then measure again.
   - **R4, foreign affairs, built, not played:** crowns' regard, envoys, treaties, asks, grudges, and trade goods that follow the land, once a town has its own nation. Twenty years by a scripted player: treaties kept, 3 marches on the nation; nothing done, 29 (`docs/REALM.md`).
   - **Hungry families** (`docs/HUNGRY_FAMILIES.md`): measured. Looking for food (`food_search`) and the neighbours' cart (`neighbours_cart`) cut hungry days by 42% together and saved no towns, so by the pass table both stay off. What the measure turned up: 28% of hungry days came beside a store the player's own reserve kept shut, while the card said food had run out. The card now says so and offers to open it (`KeptFoodCard`).
   - **Deadly land:** the founding window says so when a site has under three years of firewood and room to feed fewer than twice the founders (`SiteSurvey.is_deadly`). All 64 towns tried on four such sites died.

0. **Town trades** (2026-12-25; built on the item below, under the owner's creative control). In `develop`, not pushed, not played. Off by default; on with "The whole world". Three things, the last two on the Trade page:
   - **A second craft at home**, and **the town's order**: the community promises to buy a good for a time, and pays (`docs/TOWN_TRADES_PROPOSAL.md`, T0 and T1).
   - **Bringing in a master** (`docs/MASTERS_AND_WAYS.md`, with what was checked and the numbers). A master holds a way of its craft that practice doesn't give. The player decides who may learn it: one family, anyone, or no one. It lives in families, can become the town's tradition, and dies with its last holder.
   - **Known weak spot:** a small hungry town that gets its master late mostly loses it again (3 of 5). Every number is a first guess.
   - **Next:** the owner playing it. Then who owns the workshop (T3) and the merchant's advance (T4), or a way for a hungry family to get food (in the item below).
   - **Judging runs:** `--meta=reroll` in `divergence_check.gd` plays the same town with its luck dealt again from day 300. Chance alone moves a town's people at year 8 by about 30 either way, so compare any difference with that first.

0. **The later years, traced** (2026-12-25; built on the middle years below, with `docs/MIDDLE_YEARS.md` for the evidence). Merged into `develop` on the owner's word; gate 131 of 131 at 38b1cab; not pushed, not played.
   - **On by default:** `crowding_by_size` (families no longer shun a trade because of a count that ignored the town's size; far fewer workplaces by hand, a fifth more food each), `fair_relief` (feeding the hungry isn't favouritism; equal shares favour no one).
   - **Off:** `family_carts` (families take their own goods to the next town for food: 11 towns better, 16 worse, 21 the same), `outside_demand` (what neighbours would buy, in choice of work: no help alone), `good_land` (rich fields feed more: 7 towns better, 10 worse over the tool fix; waits for a way to live by trade), `common_fields` (grain, beans or muck: changed almost nothing; shelved).
   - **Founding a trade** (the owner's direction, 2026-12-25): the player backs a trade with something real, instead of asking families for bricks. Built as town trades, above.
   - **Then: a way for a hungry family with nothing to sell to get food from a neighbour who has it.** 7 of 24 towns die out, between years 2 and 8. In the one traced with the carts on, the food came home and stayed with those who fetched it: about 700 in store, nearly all of it families' own, while 6 to 9 of its 8 to 11 families were hungry, and 39 people became 20. The poor had nothing to trade. Work for food, or the family debts the owner has asked for, is the likely answer; try `family_carts` again with it. Also: "others were helped before us" is charged once per neighbour helped, probably too often; levies raised so often that trust floors (merchant_lord, march); carving, lime, masonry and statues can't be asked for.
   - **How to test** (owner): not every playstyle should work, or easily; test the two or three a change touches and one it doesn't, never all hundred (`docs/PLAYSTYLES.md`).

0. **The middle years, merged into `develop` with the item above** (2026-12-25; `docs/MIDDLE_YEARS.md`). Built while the owner was away, who asked for years 3 to 8 to turn on the player's choices, and for play that shows how culture and economy shape a town, families at the root of it, and government only as strong as its standing. Four systems, on by default and each with an off switch: calls on the families' stores, the wagon train, the rule for the woods, and the year's tale. Gate 127 of 127 at c6f8035. Nobody has played them.
   - **Two proofs, told together:** the first missed its mark (40 unseen towns, +14 people a town at year 8 over the same player without them, p = 0.097); the second passed (+25, p < 0.001), on 50 towns and not the 80 planned, nearly all fertile, forested or marginal. So they likely make towns bigger; they barely change how many live. Planting does double the wood a cutter brings.
   - **Led towns fall from hunger**, by calling hands off the fields and welcoming newcomers on stored food. The newcomer's card now says how many the town's work feeds. A stand-in that heeds it (`--meta=heeds_table`) loses fewer people to hunger, but as many towns fall. They shrink mostly by families leaving in hungry winters, often beside a neighbour with food to spare; calls for food (never used in either proof) are being tried on starts 0–7 (727c1bd). Starts up to 35 are used; rocky and balanced land have no unseen sites left.
   - Saves and determinism checked by reading the whole diff (the director, not a second reader), nothing found; `tests/middle_years_save_validation.gd` plays on 390 days.
   - Earlier balance evidence, the first year's included, is on towns outside any nation; real founding land nearly always belongs to one.

0. **The whole world, merged into `develop` (f5407fe), not pushed, not played** (built 2026-12-24 under the owner's creative control). The founding window and Town rules have one choice, "The whole world" (`WholeWorld`), that turns on every trial system; off unless chosen. The stack of branches it was built on is merged (history in git). New since the coins and battles items below:
   - Borrowing from the crown or merchants, and carts between the player's own towns (`docs/COINS_AND_NATIONS.md`).
   - Families have names, "Edda Harrow", by default in every town; text only (the pinned reference towns prove it).
   - Halls given over to a school, shrine, bathhouse, guildhall, alehouse or drill hall (`docs/PRODUCTION_LINES_AS_BUILT.md`).
   - Great families: feuds, and the right to a craft (`docs/CULTURE_AND_VALUES_MODEL.md`).
   - One run each of eight towns, eight years, everything on in a nation: with the wise stand-in 2 of 8 alive and 156 people; with one who also borrows and leads (`--meta=whole_world,in_nation,borrows,leads_whole`) 5 of 8 and 346. Not a measure. Halls did nothing in it: no town ever had the furnishings, so `fix/halls-get-furnished` has the town make them.
   - **The first year** (`docs/FIRST_YEAR.md`; the owner gave balance decisions to Claude, 2026-12-24): the farms, woodcutter and toolmaker a town lacks come before houses (on by default), and the founding window asks what the wagons carry. On 20 unseen towns first-year hunger falls (prepared founders: median 24 days to 0); year 6 is unchanged, so years 3 to 8 are the next balance question.
   - Seen in the game through `tests/visual/town_life_capture.gd` and `own_nation_capture.gd`; played by no one, balanced by nothing.

0. **Coins and nations** (owner, 2026-12-23; `docs/COINS_AND_NATIONS.md`): a town may be founded on a nation's land, uses its one coin, and families trade in coin beside barter. Trade inside the nation is built: independent traders, offers either way for the community's goods, a market toll, buying and a levy, on the Trade page. Each nation sets its own coin and trade policies and changes them with 30 days' notice; the player can't. Foreign money: three neighbour nations with their own coins, rates by want and supply, traders and carts abroad, and the community's changing table. With the product lines on (2026-12-24): household goods are seven separate needs, and military craft arms the militia and sells to a nation at war (`docs/PRODUCTION_LINES_AS_BUILT.md`). Each need now does something of its own, families become what they live with, and the player chooses what the town honours (`WayOfLife`; same doc, Ways of life). Waits for the owner's playtest.

0. **Military units and battles** (owner, 2026-12-24: approved whole, then "keep developing the full vision" with creative control; `docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md`, as built in Sections 11 on). Off by default (Town rules, "Raids are fought out"): M1 fights by cohort, M2 horses, skill and drill, M3 culture, traditions, kinds of band, pay and tribute, M4 the nation's military laws and its summons to war, M5a raiders' camps and marching out, M5b nations at war that take and hold towns, M6 founding a nation whose laws the player sets. **Next:** seeing the new cards on screen, then a measured run. Nothing is measured or played yet, and small towns lost people to raids in the smoke runs. The owner is building systems first; play and balance come later (2026-12-24).

1. **The market (C1f), being measured.** The director chose option A under the owner's word below: the player's W2 setting bids for winter wood a season ahead. A trace also found why no family cut wood at a high price: price never prompted a family to reconsider its work. C1f (meta `market_review`) makes it one, and ignores a price no one has paid for a season. The 15-town, 6-year measure and its pass mark, written beforehand, are in `docs/market/MARKET_MEASURE.md` (C1f) on `feature/c1b-community-market`.
2. **One matched measure** for C3a+C3b on the ore towns (`--environments=ore`), with the market on if C1f passes. Watch whether families take up charcoal burning at all: wooded Kessel never did (`docs/TOOLS_LINE_BRIEF.md`, The two director calls).
3. **C2b's measure,** with its isolating arm and a save test mid-reorder; C2c (opening land) goes in the same batch.

Work to the token budget (`.claude/rules/tokens.md`): briefs name functions and lines, builders write in large steps, one gate per milestone. Report `scripts/dev/token_budget.py --since <session start>` when a milestone closes.

## Current Objective

0. **The cities direction** (owner, 2026-12-12; `docs/CITIES_DIRECTION.md`): families build everything; the player decides on culture, markets and the military; production lines and towns growing into cities. Its roadmap C0–C7 is approved and authorized (owner, 2026-12-12: "love it, go for all of it"), built in order, each milestone measured before it becomes the default. Merges into `develop` follow the standing permission below. Where each stands:
   - **C0, the builder mode retired:** merged. Town rules offers only "Families lead".
   - **C1, the family market** (`docs/MARKET_MODEL.md`): M1–M3 and work's worth merged, all behind metas, off. The 30-town measure found no significant gain; the crash towns traced to one cause, the market sees only families' goods while the community holds most of them (`docs/market/MARKET_MEASURE.md`).
   - **C1b, the community's store at market:** merged, off (metas `community_market`, and `community_inputs_paid` for workshops paying, off in every arm: it stopped all tool-making in the smoke run). The community keeps a month of its hearths' and toolmakers' wood. In the four-town smoke run it is still below BASE.
   - **C1c–C1e, the price from paying demand:** on `feature/c1b-community-market`, after the merged C1b. C1c fixed a 6× tool price but trapped prices at 0.01 where nobody could pay; C1d lets the price move only on paying demand: no town empties now, but M2C is at or above BASE in only 2 of 4 smoke towns, and a price no one pays can stand for years (tools at 26 in marginal_s0, never traded). C1e (`community_buys`: the community keeps a season of wood ahead from sale; each town's own goods at market) failed its smoke (1 of 4 towns at BASE). The W2 premise test led to C1f (Next Session, 1).
   - **C2a, commissioning a storehouse; a family sites it** (`docs/COMMISSIONING_BRIEF.md`): merged, off (`commissions_enabled`, founding flag `--commissions`). Measured over 60 towns: commons built with no placement, the same build time, positive regard, town outcomes unchanged. **C2b** (every commons kind, the petition, commissioned commons first in builders' spare days): merged, off; save audit safe off by default. **C2c** (the player opens land for a commission; the tools that place families' buildings are gone while commissioning is on): merged, off.
   - **C3a, iron comes to town** (`docs/TOOLS_LINE_BRIEF.md`): merged, off (meta `c3_iron`, a Town rules trial). The smoke run: both viable ore towns took up smelting, but iron strands in the smelter's share. Harness ore towns are merged (17 sites, `--environments=ore`). **C3b** (separate families mine and burn charcoal for a bloomery; meta `c3_iron_line`) is merged, off: mines rest when nothing uses their ore, and charcoal is the short stage (Next Session, 1).
   - **In every matched harness, ten years is mostly collapse** (C2a's measure: 11 of 30 wise towns alive at year 10, the median town empty, the same with every switch off). This is the tools wall the C3 line is for.
   - **C5, grouped families:** the brief is merged (`docs/GROUPED_FAMILIES_BRIEF.md`); its nine calls are decided (owner, 2026-12-14). Built once towns pass about 300 people.
1. **Playtest the integrated build** (`docs/PLAYTEST_PLAN.md`). The sprint is ended (lock removed) and integrated (`docs/sprint/INTEGRATION_PLAN.md`, steps 0–9 done; step 5, the calling card's tools line, is on by default, owner 2026-12-14). Nothing from the sprint has been played by a person yet. The 2026-11-19 autosave is in `saves_backup_2026-12-12/` beside `saves/` (Godot's user folder), so the playtest starts fresh.

**Why the sprint moved little** (owner, 2026-12-12: "it doesn't seem like it moved very far"): it measured experiments that mostly ended switched off, and nothing was integrated as it went. Its finding that matters most is LEAD1: a town left alone already plays the good answer, so leading adds little. That is a design question for the owner, not a balance problem. A sprint now gets a playable target and integrates into `develop` as it goes. The final report is BOARD → Sprint report.

## State of Play

- **Families lead** (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`): petitions families bring, the season's council, a pause on each new decision; the calling card shows what the town would lose; newcomers wait for the council. The builder mode is retired: Town rules no longer offers it, and `-- --builder` keeps it for development and tests (`docs/archive/BUILDER_DIRECTION.md`).
- **The cities milestones are all off by default.** The market's metas are harness-only and not saved; before one becomes the default it needs a saved field (save audit, 2026-12-13). C2a and C3a already latch theirs (`commissions_enabled`, `iron_line_stage`).
- **From the sprint, on by default:** months about 10× faster in grown towns; map lenses (Z on the town map); the founding window says what the land means; the newcomer card says what a family brings and how its values fit; winter stores options that unlock after their problem; standing policies (a switch on the Community page); four measured fixes (`SprintDefaults`, `docs/ARCHITECTURE.md`).
- **Off, switches only:** cloth and pottery, water and wells, the tools outlook, families reckoning their own wood, cutting on shares, need-valued wood, cohesion and friction, the cost of neglecting petitions. Each result is in `docs/sprint/results/`.
- **The tools wall** is still how grown towns collapse, around year 5 to 8.
- **Occupations, land and building** are unchanged since 2026-11-21: families choose every trade with a hand-work stage by scored terms with seeded noise; families build through one pipeline, and the player plans the commons (commissioning by area is milestone C2).

## Open Owner Decisions

5. **After the playtest:** remove the rejected experiments' code (INTEGRATION_PLAN, step 10).

Older calls still standing, unchanged since 2026-11-21: working to need in builder towns (retired), living well growing the town, the wisdoms as levers, tax stances, the master roadmap's owner principles, and the families-lead-only list (proficiency's cost, the tool gap, the Speaker, the reconsideration rate). They are in git history at `f372a27:docs/HANDOFF.md`; revisit them after the playtest.

## Decisions Made (don't re-litigate without the owner)

- **Families build everything; the player decides on culture, markets and the military** (2026-12-12, `docs/CITIES_DIRECTION.md`). The builder mode is retired and archived, not deleted. The player commissions commons and opens land, and families pick the site and build. Grouped families: brief now, build once towns pass about 300 people. The map grows by districts beside the core map.
- The cities roadmap C0–C7 is approved, all of it (2026-12-12).
- **2026-12-14 (owner: "you have my okay on anything waiting for me"):** the calling card's tools line is on by default (`no_calling_tools_cost` turns it off); leading's added value (LEAD1) waits for the family market to answer it; C5's nine calls take their recommendations (`docs/GROUPED_FAMILIES_BRIEF.md`); clean worktrees are pruned (branches kept). `develop` was pushed by the owner on 2026-12-13.
- **Standing permissions (owner, 2026-12-14):** (1) Claude merges a branch into `develop` once the full gate passes, without asking each time; pushing stays the owner's, and `main` waits for the owner's review. (2) A text-only or easily undone change may become the default on the gate plus a short two-town comparison; balance changes still get the full matched measure.
- **Token budget (owner, 2026-12-14): writing 70%, planning 20%, testing 10%** (`.claude/rules/tokens.md`, measured by `scripts/dev/token_budget.py`).
- **Run with your own judgment (owner, 2026-12-14: "you are to run with your own judgement as you understand the vision"):** Claude decides design calls from the vision, records them in the design docs and goes on to the next roadmap item. Pushes and `main` stay the owner's.
- Families lead by default (2026-11-21).
- **No price caps or floors in bartering; families plan needs 1, 3, 6 or 12 months ahead by their values and trade, sell or share what they hold beyond that** (2026-12-03). The player never sets a price or a wage; the player's levers change supply and demand (2026-12-12).
- Winter options W1, W2 and W4 are player settings, unlocked by their problem; the community's wood is the player's to sell, barter, donate or offer (2026-12-03).
- Standing policies unlock when problems arrive that they answer; higher tiers need their institution (2026-11-28).
- In experimental work the director decides mechanic and direction details; only irreversible or vision-level calls go to the owner (2026-12-05).
- Town building: families build, through one construction pipeline; the player commissions what the town holds in common.
- Map scales, generated worlds, saves (named slots, seasonal autosave), and decoration showing only what tile data holds: unchanged.

## In Flight (unmerged, as of 2026-12-14)

- The product lines (merged 2026-12-22) and product families (`feature/product-families`, same day; owner: buildings cover product families, the building's level limits what it can make, and upgrades become specialisations: 70 of them, `LineSpecialties`; 2026-12-23, `feature/resources-on-the-map`: raw deposits on the town map, `MineralDeposits`, and buildings that need other trades' goods first, `LineNeeds`): a Town rules trial, off by default (`docs/PRODUCTION_LINES_AS_BUILT.md`). Numbers unmeasured, at the owner's word. Next: a second craft at home (`docs/FAMILY_WORK_PROPOSAL.md`, on `docs/family-work`; its five decisions wait).
- `feature/c1b-community-market` (`ngg-c1b`): C1c–C1f and the W2 premise test (Next Session, 1).
- `ngg-budget`: the worktree of the 2026-12-14 chores, all merged; reuse or remove it.
- Worktrees pruned 2026-12-14 (50 removed, every branch kept). Seven hold uncommitted files and were left: `ngg-auth-runs`, `ngg-authority`, `ngg-market`, `ngg-merge`, `ngg-s-pol1f`, `ngg-s-woodm`, `ngg-sprint`.
- `sprint/2026-11-27/*`: the sprint's task branches; kept until after the playtest.
- `playtest/2026-11-16-builder`: the old playtest build; can be dropped.
- `feature/leadership-responses`: stays unmerged (builder decision 5; the builder is retired).

## Where Things Are

- **Dev tools:** `scripts/dev/README.md` (the gate, one run, digests, `fast_logs.ps1`). Comparison harnesses: `docs/TESTING.md`; matched growth runs: `tests/sim/growth_pressure_check.gd` and `tests/sim/divergence_check.gd` (`--meta=` for switches).
- **Sprint record:** `docs/sprint/BOARD.md` (Decisions, Findings, Sprint report), `docs/sprint/briefs/`, `docs/sprint/results/`.
- **Saves:** older saves come from a branch the sprint never tested; the last one is in `saves_backup_2026-12-12/`.

## Risks And Gotchas

Code gotchas live with the code they concern, in `.claude/rules/`. Project-level risks only:

- **D: is a spinning disk.** Run `scripts/dev/fast_logs.ps1 -Worktree <path>` on every new worktree, and import it once before any sim run (`godot --headless --path . --import`).
- **Relative paths from agents land in the main folder** (PowerShell resets there). Use absolute paths.
- **Flaky test:** `tests/world_map_flow_validation.gd`, wheel-zoom drift (about 2 runs in 8 on a busy machine); the gate reruns it once.
- **Python on Windows:** write files with `newline=''`.
