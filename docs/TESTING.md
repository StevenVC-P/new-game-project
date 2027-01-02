# Testing

Every test, balance check, and screenshot script, moved from `CLAUDE.md`. Tests extend `SceneTree` and quit with a non-zero code on failure.

The Godot executable path is in the local, untracked `.godot-exe` file. The commands below are the raw forms; `scripts/dev/` wraps them, finding Godot from any worktree, waiting for a process slot and printing a digest (`gate.ps1` for the gate, `godot_run.ps1 <script>` for any one script; see `scripts/dev/README.md`).

```powershell
# Validate (headless import pass; the pre-commit gate)
$env:GODOT_BIN = (Get-Content .godot-exe).Trim(); .\scripts\validate_project.ps1

# Run one test (tests extend SceneTree and quit with a non-zero code on failure)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_city_validation.gd

# Every rules test in tests/, four at a time; one line each in test-logs/<time>/summary.txt ("-Filter quarry*" for some)
.\scripts\run_tests.ps1

# Economic foundations (docs/ECONOMIC_FOUNDATIONS_TEST_PLAN.md): the invariant checker's own test, quarries on stone
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/economy_invariants_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/quarry_deposit_validation.gd
# The ownership ledger (S6): families' shares in the one store, who paid for a building, losses, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_ledger_validation.gd
# The founding compact (S7): sharing at the rate, the chain rule, eating and warming from one's own, giving more
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_compact_validation.gd
# The commons (S8): the table's reserve for families in danger, neighbours answering a hungry family, grants
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_commons_validation.gd
# The market day (S9): barter in food at the town's prices, keeps, values, selling for food any day, wealth
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_market_validation.gd
# Coins (docs/COINS_AND_NATIONS.md): one coin a nation, its worth by want and supply, deals in coin, food or goods, hungry families
# buying food, purses, saves, founding on nation land
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/coin_validation.gd
# Trade inside a nation: towns' prices, offers both ways, carts, traders, the toll, buying and the levy, the page, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/nation_trade_validation.gd
# The nation's policies: characters, yearly review and notice, coin weight and mint, duty, licences, bans, sought goods, older saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/nation_policy_validation.gd
# Foreign money: neighbours, rates, what makes a coin wanted, the laws, carts and traders from abroad, the changing table, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/foreign_coin_validation.gd
# Money in a town of no nation: how coin comes, who chooses it, its own coin, coin between towns, joining a nation, older saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/free_coin_validation.gd
# With the product lines on: homes' separate needs (own, common, bought), and arms, armour and engines in the guard and in war trade
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/home_needs_and_arms_validation.gd
# Raids fought by cohort (TownBattle, WarWounds; off by default): roles, soft counters, odds, arms, wounded and killed, lessons, the report, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_battle_validation.gd
# Horse country and the Horse Yard, who rides, military skill, drill and musters, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/military_skill_validation.gd

# Values in a fight, trust, pay, kinds of band, tribute, fighting traditions, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/war_culture_validation.gd

# What a town calls its years: by what happened and by what its families hold dear, no name twice, with a picture each
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/year_names_validation.gd

# What is said of a town: earned slowly, lost at once, and who sets out for it because of that
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/good_name_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/word_home_validation.gd

# Every people to lead and every size of town has its painted scene, of one shape
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/scene_pictures_validation.gd

# Saves of earlier versions (tests/old_saves, one a milestone, never replaced): each still loads, plays on and saves again
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/old_saves_validation.gd

# What the game writes down when it stopped without closing, and the credits
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/crash_record_validation.gd

# Your own mint: striking from the community's metal, light coin and trust, belief, calling it in, two towns, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/nation_mint_validation.gd

# The player's settings: size, colours, keys that move and change places, a damaged file, the menu's pages
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/game_settings_validation.gd

# Governors: who they are over, dues by what is asked, the cut, keepers named, following, demands, leading towns out, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/governors_validation.gd
# Family lines: homes that came and went, forebears, children, forgetting, the card, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/family_lines_validation.gd
# The nation's military laws, the summons and its answers, standing, the forecast, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/nation_arms_validation.gd

# Raiders' camps, scouts and marching out, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_march_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_wars_validation.gd
# The other towns (docs/LIVING_WORLD.md): peoples, a century of harvests and trade, newcomers from real places, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_towns_validation.gd
# The player's trade undoing a far town's makers, their plea, and the one who comes
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/trade_wake_validation.gd
# What far towns' people will pay for a good (add -- --worlds=556,557 to measure it); what the town sells and why
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/people_wants_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_exports_validation.gd
# What life is like in a town, and the marks a town keeps of what befell it (pictures: tests/visual/visit_capture.gd)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_life_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_scars_validation.gd
# Marrying into a ruling house (CrownMarriage): the match, the peace, the ruler's death, an inheritance, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/crown_marriage_validation.gd
# Taking a town of the world in hand (TakenTown): everyone counted, homes and work, the world's record; then in the real game: near and far, let go, broken away, saves
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/taken_town_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/towns_abreast_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/take_town_in_game_validation.gd
# The list of the player's towns, and how both maps draw them
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/realm_list_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/realm_maps_validation.gd
# The story of the realm (RealmTelling): what it picks and says, that it changes nothing, its page in the menu
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/realm_telling_validation.gd
# Six road towns over six years, battles off then on ([SMOKE] lines; about three minutes). The divergence sites have no road, so no raids.
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/battle_smoke.gd > smoke.log
# The family market (docs/MARKET_MODEL.md; metas family_market, market_work, market_worth): keeps over a family's horizon, prices with no cap or floor, work reads prices, work's worth, the market card
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/family_market_validation.gd
# The community's store at market (C1b, meta community_market): its spare lowers a price and its shortfall raises it, never below its
# protected reserve, its wood keeps the month it supplies (and buys ahead only under W2), workshops pay the market price for the
# community's inputs only under their own meta community_inputs_paid (whole units, owed fractions), no trade for nothing, the card
# names it, its goods are each town's own (iron under c3_iron), and under community_buys (C1e) its wood keeps the coming season from
# sale while what it wants is unchanged; off pinned to the build before it (TOOLR's reference town), deterministic, a save round trip. Then the C1b trace (a line
# "[C1B] D" every N days and each market day: the community's goods against its keeps and dealings, flows by cause, prices,
# occupations, each toolmaker family's food, keep and budget)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/community_market_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/c1b_trace.gd -- --environments=marginal --starts=1 --from=0 --years=1 --meta=family_market,market_work,market_worth,community_market --until=360 --every=3 > c1b.log
# Taxing and giving back (docs/TAX_AND_RELEASE.md): stances from values, hoarders and proud families at the table and
# hearth, the shame of taking, the release holding back for danger and from projects (divergence: --release=F, --meta=no_draw_stances)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_release_validation.gd
# Working to need (docs/WORK_TO_NEED.md): effort stages from need and culture, a stage a month, survival first, stores
# counted by stance, trading for what a family doesn't make (divergence: --meta=no_work_to_need)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/household_effort_validation.gd
# Diagnostic: one divergence town under a compact, a line for each family short a day (filter for [CT])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/compact_trace.gd -- --environment=forested --start=0 --compact=private > trace.log
# Diagnostic (MKT2): per month, each family's food share, food keep, food budget, offers and wants, and the food paid as price (filter for [MKT2])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/mkt2_food_probe.gd -- --environment=balanced --start=0 --compact=private --days=720 > probe.log
# Divergence check: the same founder sets on five kinds of land, daily invariants (filter for [DIV]; "-- --survey" lists
# the site pool). Batches and tables: run_divergence.ps1 -Label X [-Extra "--commission=quarry@360"], then
# compare_divergence.ps1 -Base X -New Y. Run batches from a fixed-commit worktree. run.txt's last line says
# "finished N runs" or "failed K of N runs" (non-zero exit or scripts that didn't load), plus any runs with runtime
# script errors; the runner exits 1 when a run failed.
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/divergence_check.gd -- --environments=forested --starts=2 --years=1 > div.log
.\scripts\run_divergence.ps1 -Label B0 -ProjectRoot ..\ngg-ef-runs

# Opening check: can 20 different towns get off the ground in two years? (filter for [OPEN])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/opening_check.gd

# Map luck: 48 towns on real generated maps and sites (filter for [MAP]); add "-- --world-seed=N" to play a generated planet
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/map_luck_check.gd

# Terrain costs, woodcutters clearing marked woods, and yearly forest expansion (filter for [WOOD])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_woodland_validation.gd

# Town building: construction, travel, and families building homes on plots, on 20 real town maps
# (write to a file, then filter for [BUILD]; piping Godot's household log stalls it on Windows)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/town_building_check.gd > building.log

# Petitions and councils (docs/FAMILIES_LEAD_PLAY.md): the rules (six kinds, answers, lapsing, the pace, councils,
# saves, and a town whose petitions lapse playing exactly as one without them)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_petitions_validation.gd
# FL2: non-urgent petitions wait for the council and open with it, urgent ones still come as they arise, the
# calling card's cost against a hand computation, FL1's card, and what waits surviving a save
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_petitions_fl2_validation.gd
# FL3: newcomers noted on arrival and brought first to the council, the honest card, those not brought staying,
# and the waiting surviving a save
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/fl3_newcomers_validation.gd
# POL1a standing policies (meta pol1a_policies): unlock at Hamlet, each rule answering or passing up, the answer
# the player's own, institutions pausing a rule, misfires and capped reviews, no rule set playing exactly as
# without policies, a mid-season save playing on, the Policies section, and (in the real game, about 60 s) the
# council card's Review policies opening it through main.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_policies_validation.gd
# POL1b village by-laws: the unlock (title plus a signal, never before Village or with policies off), the meeting
# hall pausing by-laws when lost, conditions on up to three readings, the no fallback, the quota, the relief budget
# (drawn down, refusing once spent, new each season), backing, callings by the cost card, misfire and review tallies,
# a save with a budget part spent playing on, the Policies section's by-laws, and the hall in the build menu
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/village_policies_validation.gd
# Commissioned commons, C2a (meta c2_commissions; docs/COMMISSIONING_BRIEF.md): off plays and saves as before and the
# pages change nothing; a storehouse commissioned in an area is sited inside it the next day, the same tile and family
# for the same town; built by families as REQUESTED_BY_TOWN; a save while it waits or is built never re-picks; no clear
# ground keeps it open; the cap of two; an old save's player-placed storehouse; the card's text (prints [C2A] lines)
# C2b: every commons kind where it applies (well under urb1_water, hall under policies), the watch post out toward the edge, a
# commissioned commons takes the free builders before a family's own site (the record says what that site gave up; off,
# the queue's order), and the retired rows with the switch on only. The COMMONS petition is in town_petitions_validation,
# the commissioned well in town_water_validation, the commissioned hall in village_policies_validation, T and O in
# town_sidebar_validation.
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_commissions_validation.gd
# Policy stand-ins (divergence_check.gd): policy, policy_only, careless_policy, policy_open, policy_closed, with
# --meta=pol1a_policies (5 years to reach Village; TOWN lines then carry a "policies" block)
.\scripts\dev\godot_run.ps1 tests/sim/divergence_check.gd -ScriptArgs "--environments=fertile_valley,forested --starts=1 --years=2 --policies=policy --meta=pol1a_policies --compact=shared --attention-log=test-logs/pol1a" -Filter '^\[DIV\] (TOWN|SUM|INV)'
# How often a player decides and how much play matters: matched batches with attention logs, players none, careless,
# led, and the petition players generous, strict, wise, led_wise (divergence_check.gd options); then the tables
.\scripts\run_divergence.ps1 -Label FLP1 -Conditions ordinary -Policies none,careless,led,generous,strict,wise,led_wise -Starts 3 -Years 5 -Extra "--compact=shared --attention-log=<dir>"
python tests/sim/summarize_play.py --div=test-logs/div/FLP1 --att=<dir> --year=5 --label=FLP1

# Home ladder (docs/archive/BUILDER_DIRECTION.md): the rules, then a builder answering the homes' needs against one
# building only homes, food, wood and tools, and with the ladder off, on 20 real town maps over three years
# (write to a file, filter for [LADDER]; "-- --days=N --regions=N")
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/home_ladder_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/home_ladder_check.gd > ladder.log

# Cloth and honest soft needs (IND1a, docs/INDUSTRIES.md): the rules, then matched arms with the metas
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/ind1_cloth_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/divergence_check.gd -- --meta=ind1_needs,ind1_cloth > div.log

# Pinned-md5 reference tests: a new saved field an experiment adds goes in the one list, tests/support/sprint_added_fields.gd (stripped from every reference capture), not in each test.
# Pottery (IND1b, docs/INDUSTRIES.md): the rules and "off plays as before" (a 240-day reference town on clay,
# tests/ind1_pottery_reference_town.gd), then the pottery probe (the growth check plus a yearly "[IND1b] Y" line:
# pots by source, potters, jars, goods share, food spoiled, kiln wood, bricks) on a clay site with and without
# the meta; --list-clay prints each start's clay tiles to find one
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/ind1_pottery_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/pottery_probe.gd -- --list-clay --environments=balanced --starts=4 > clay.log
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/pottery_probe.gd -- --environments=balanced --starts=1 --years=3 --arrivals=4 --yearly --meta=ind1_needs,ind1_cloth,ind1_pottery,upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review > pots.log
# The growth check scores pottery too (HARN3): a "pottery" block in its YEAR, SNAP, END and SEASON lines (pots by source, wood, clay, jars, furnished homes, kilns and pits, potters, food spoiled); add --meta=ind1_needs,ind1_cloth,ind1_pottery

# The iron line, C3a (IronLine, docs/TOOLS_LINE_BRIEF.md; meta c3_iron): the rules and "off plays as before" (a
# 240-day reference town with iron by the woods, tests/iron_line_reference_town.gd, pinned on 612f730); the site
# pool's iron (--survey prints an IRON line per site with iron and the "ore" group's size); then the smoke run on the
# "iron" group (8+ iron tiles, most woods by the iron first), whose YEAR lines carry an "iron" block under the meta.
# The same test covers C3b (meta c3_iron_line): a C3a-only town pinned on develop 21dd1cd (C3A_REFERENCE_MD5), the
# mine, collier and bought-input bloomery rates, the smith's charcoal, a split town that breaks when its collier
# leaves (the Overview card within the month), the work petition for the short stage, and a stage-2 save round trip.
# C3b's smoke: the same growth check with --meta=c3_iron against --meta=c3_iron,c3_iron_line
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/iron_line_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/divergence_check.gd -- --survey > survey.log
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=iron --starts=4 --years=8 --yearly --meta=c3_iron --targets=20,100 > iron.log

# The product lines (ProductLines): off offers nothing; on, every input can be had, every good has a use, every recipe
# works, plain ways never stop, and a 20-family town takes lines up, saves and plays on as the original does
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/product_lines_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/way_of_life_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/family_names_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_halls_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/great_families_validation.gd
# How families see the land, places left alone, the town's signs (LandWays); pictures: tests/visual/land_ways_capture.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/land_ways_validation.gd
# Land bought and sold, here and abroad, and the world's own woods (LandCompanies, FarLand); pictures: tests/visual/land_companies_capture.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/land_companies_validation.gd
# Dried fish and smoked meat as goods (KeptCatch)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/kept_catch_validation.gd

# What a town sets in stone (TownMonuments); pictures: tests/visual/monuments_capture.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/monuments_validation.gd

# How far crowns and towns have come (WorldAges, TownAges); two centuries of it: tests/sim/world_ages_watch.gd; pictures: tests/visual/ages_capture.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/ages_validation.gd
# What great families fall out over (GreatQuarrels), and what a town's ways teach its families (LivedBy)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/great_quarrels_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/lived_by_validation.gd
# Houses of influence (HouseInfluence), where homes come from (TownOrigins) and the Families page of a large town
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/house_influence_validation.gd
# How a saved realm's families stand with each other, and each pair of great families' strain
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/quarrel_probe.gd -- --from=<save> --years=1
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/second_craft_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_orders_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_masters_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_trades_save_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/whole_world_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_credit_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sister_towns_validation.gd
# --meta=in_nation puts the divergence check's towns under a crown; --meta=in_nation,borrows has the player borrow when short
# With --meta=product_lines the divergence check's TOWN lines carry a "ways" block (WayOfLife); --meta=product_lines,no_ways turns ways of life off

# Sprint defaults (docs/ARCHITECTURE.md, Sprint defaults): a fresh town plays upkeep_tools_reach, vacant_not_producer,
# arrivals_read_hunger and land_failing_review; --meta=no_<name> turns each off (all four off: the game before them)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sprint_defaults_validation.gd

# The first year (docs/FIRST_YEAR.md): essentials first, and what the wagons carry; the divergence check takes
# --load=mixed|grain|timber|tools and --meta=no_essentials_first, and --open1-trace= lists each family and site
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/essentials_first_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_load_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_company_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/weather_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/perils_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/perils_felt_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/robbery_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_weather_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_mood_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_tenure_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/hired_hands_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_charter_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/first_year_guide_validation.gd
# What of the panel has opened (GrowingMenus): tests/growing_menus_validation.gd. What a new town puts before its player, day by
# day, and what a first morning's choice is worth: tests/sim/opening_load.gd (--world-seed=, days=, first=, load=)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/first_evening_validation.gd
# Who plans the town (docs/BUILD_THE_TOWN.md): stakes, asking, the way and what it teaches; the four quarrels over ground, their
# cards' length, and how ten world views answer each. The cards' prices and silence: tests/decision_cards_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_stakes_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/build_advice_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/ground_quarrels_validation.gd
# The player builds the town (docs/FOUNDER_BUILDS.md). Its stand-ins: tests/sim/campaign.gd --planner=build, build_month, build_season,
# build_answers, build_silent, build_bold, and build_free, build_heavy or build_buy for the terms; build_friends and build_foes house
# each family beside those it gets on with best, or worst, and build_sends sends for who comes (docs/FAMILIES_IN_PLAY.md)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founder_builds_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/bargains_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/families_page_validation.gd
# Knowing a family and moving it: trust with its reasons, asks, honours, a house by name, neighbours, empty workplaces' keep. Pictures of
# a family's page, the map's lines and the strip: tests/visual/family_page_capture.gd (-Windowed; <out_dir> region=Tarrow_Plain days=6,400,720)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/family_favours_validation.gd
# What someone playing by pictures alone is asked about the screen, and how it is marked (docs/SCREEN_QUESTIONS.md)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/screen_quiz_validation.gd
# Every page of the town panel, new and grown, and the evening before: tests/visual/menus_capture.gd
# (-Windowed; size=1366x768, days=5, grown=720, only=evening)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_sound_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_record_validation.gd
# What the opening's screens say against what the game does: tests/opening_validation.gd; its screenshots:
# tests/visual/opening_capture.gd (-Windowed; size=1280x720, region=<name>, only=atlas|region|founding|town)
# Screenshots of the charter and the first two years: tests/visual/first_years_capture.gd (-Windowed)

# The middle years (docs/MIDDLE_YEARS.md): calls on families' stores, the wagon train, the woods' rule. The divergence
# check's led_wise player takes --meta=calls_ask|calls_buy|calls_levy|calls_judged, wagons|wagons_rash,
# woods_coppice|woods_plant (and woods_lax); screenshots: tests/visual/middle_years_capture.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/common_call_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/wagon_train_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/common_woods_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/year_tale_validation.gd
# and all four across a save: a town saved mid-story plays on as the one never saved
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/middle_years_save_validation.gd

# Goods reach the work that needs them (TOOLS2, docs/sprint/briefs/TOOLS1_tool_collapse.md): the rules per meta and
# "all off plays as before" (a 240-day reference town), then growth with the three metas against without
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/tools_reach_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=balanced --starts=1 --years=4 --arrivals=4 --meta=upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer > grow_tools2.log

# The food limit's real causes (FOOD2, docs/sprint/briefs/FOOD1_food_limit.md): the rules per meta and "all off plays as
# before" (a 240-day reference town, tests/food_limit_reference_town.gd), then a FOOD1 seed with metas 2 and 3 against without
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/food_limit_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=balanced --starts=1 --from=3 --years=3 --arrivals=4 --yearly --targets=20,100,500 --meta=upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review > grow_food2.log

# A tool reserve for upkeep (TOOLR, meta tool_reserve; docs/sprint/briefs/TOOLR_tool_reserve.md): the rules and "off plays as
# before" (a 240-day reference town, tests/tool_reserve_reference_town.gd), then the drain probe (a season line "[TOOLR] S":
# tools by sink, upkeeps paid and missed, toolmakers' days short of wood, community and families' tools and wood) without and with
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/tool_reserve_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/tool_drain_probe.gd -- --environments=balanced --starts=1 --from=1 --years=4 --arrivals=4 --yearly --meta=upkeep_tools_reach,vacant_not_producer,tool_reserve > toolr.log

# HARN2: add --seasonal for a SEASON line a season (farms and workplaces by hand, firewood, cold family-days, food stores, clothing); a --yearly YEAR line also carries departures and deaths by cause, shelter and clothing, and LIMIT detects a "collapse" (a third of the people gone in a year)
# The community buys wood (WOOD1, meta community_buys_wood; the WOOD1 section of docs/sprint/briefs/TOOLR_tool_reserve.md): the
# rules and "off plays as before" (TOOLR's reference town), then the wood market probe (a month line "[WOOD1] M": the toolmakers'
# wood, keeps, wants and food budgets, families' offers, what cleared) with the TOOLS2 metas and tool_reserve, without and with
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/community_wood_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/wood_market_probe.gd -- --environments=balanced --starts=1 --from=1 --years=4 --arrivals=4 --yearly --meta=upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer,tool_reserve,community_buys_wood > wood1.log

# Winter wood (FUEL1, metas hearths_warm_in_part, fuel_reserve_ahead; BOOM1 fixes 0, 1, 3, 4 in
# docs/sprint/briefs/BOOM1_boom_bust.md): the rules, the harness readings, and "off plays as before" (an autumn-and-winter
# reference town, tests/winter_wood_reference_town.gd, and TOOLR's); then the boom smoke, FIX arm without and with the metas.
# growth_pressure_check's stores now give wood and fuel days by owner, SEASON lines the tools made, and LIMIT "cold_hearths"
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/winter_wood_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=forested --from=1 --starts=1 --years=6 --arrivals=4 --yearly --seasonal --meta=upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review,hearths_warm_in_part,fuel_reserve_ahead,tool_reserve,community_buys_wood > grow_fuel1.log

# Winter options (WIN1a, WinterOptions; docs/sprint/briefs/WIN1_winter_options.md): W1, W2 and W4 as saved fields (the metas of the same names still turn them on), their unlock signals, locked/off/on/paused states, partial warming by stance (meta hearths_warm_by_stance), warmth counters and cold reasons, the saves, and "off plays as before" (FUEL1's and TOOLR's reference towns)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/winter_options_validation.gd

# The community's wood (WIN1b, WinterOptions and TownMarket; the same brief): the keep, selling beyond it for food (never below it, goods stay in the store, buying wins the month), bartering for a chosen good at the market's relative prices (goods conserved, no food moves), the sell and barter signals, and donating a month of a hearth's wood (judged only with social life on)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/winter_community_wood_validation.gd

# Winter stores card (WIN1c and WOOD2 slice 3, SidebarWinterStores): each option's row state (locked, off, on, paused), what it does and costs now and whether it is working or misfiring, the switches and the actions they send, the unlock notice and fuel card pointer, a family's warmth and cold-home reason, the wood plan lines (only with wood_reckoning on), Give firewood, and that building the pages changes nothing
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/winter_stores_sidebar_validation.gd

# Winter stores screenshots at 1920x1080 and 1366x768: the Overview notice, the Community page's options, a family's page (needs a window; use scripts/dev/godot_run.ps1 -Windowed)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/winter_stores_capture.gd -- <output_dir>

# Water and wells (URB1a, meta urb1_water; docs/sprint/briefs/URB1_urban_pressures.md): the rules and "off plays as before" (the
# IND1a reference town), then growth off against on, without wells and with the well-digging stand-in (SNAP's "water" block;
# its step-0 estimate reads the kept errand routes, "game" what the game charged)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_water_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=forested --starts=1 --years=3 --arrivals=4 --meta=upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer,urb1_water --wells=dig > grow_water.log

# Family influence prototype (docs/FAMILY_INFLUENCE_PROTOTYPE.md): the rules, then direct building against
# families developing their own work on 20 real town maps (write to a file, filter for [INFL]; "-- --years=N")
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/family_initiative_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/influence_check.gd > influence.log

# Household social model (docs/HOUSEHOLD_SOCIAL_MODEL.md): the rules, the directive's ten demonstrations, and the owner
# review's cases (kin, recognition, trust, four land scenarios); then eight player approaches on the same towns (with
# the model off as the yardstick for construction) plus a scale probe (write to a file, filter for [SOC];
# "-- --years=N --sites=N --approaches=none,fair --no-scale")
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/household_social_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/social_check.gd > social.log

# Community priorities (docs/COMMUNITY_PRIORITIES.md): the priority's rules, then 16 strategies using community choices
# only (passive, each priority under both stores rules, informed, uninformed with matched policy changes, poor,
# destructive) on ordinary towns, the same towns with the first winter's stores lost, and naturally difficult sites
# (write to a file, filter for [PRI]; about an hour a condition: run one per process with "-- --conditions=ordinary"
# etc.; also "--years=N --sites=N --strategies=a,b --layout=compact" for the residential land towns start with)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/community_priority_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/priority_check.gd > priority.log

# Guiding wisdom (docs/GUIDING_WISDOM.md): leadership and fixed choices, no change without a wisdom, one expectation each,
# conflicting wisdoms, conduct becoming experience, counter-qualities, a level a year, framed lessons, the page, saves;
# then no wisdom against the six pairs, two priority stacks, and a pair given a third wisdom by the village's Elder
# (endure+respect>pride, endure+respect>prepare), six years with a year-3 snapshot (one condition and
# strategy per process; "--prepare-difficult" caches the difficult sites first; filter for [WIS])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/guiding_wisdom_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/wisdom_check.gd -- --conditions=ordinary --strategies=none,endure+respect > wis.log

# Families reconsidering their work (docs/OCCUPATION_RECONSIDERATION.md): the rules; then the wisdom check's towns with
# reconsideration on and off ("-- --no-reconsider"), and with the monthly limit lifted ("-- --change-limit=0").
# Every work decision traced (docs/WORKPLACE_CHOICE_INVESTIGATION.md; filter for [WPC]):
# res://tests/sim/workplace_choice_check.gd -- --conditions=ordinary > wpc.log
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/occupation_review_validation.gd

# Emergent recognition and the Speaker of the Gathering (docs/EMERGENT_RECOGNITION_AND_LEADERSHIP.md): the rules; then the
# same towns under three priority/wisdom strategies, one branch per process: existing, emergent, speaker0/1/2 (the first,
# second or third most influential household appointed at Village), replace01/12/20 (appointed, then replaced 540 days
# later); filter for [SPK]
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_regard_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/speaker_check.gd -- --conditions=ordinary --strategies=food --branch=speaker0 > spk.log
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/wisdom_check.gd -- --conditions=ordinary --strategies=none,food --no-reconsider > occ_off.log

# Household self-sufficiency and proficiency (docs/HOUSEHOLD_SELF_SUFFICIENCY.md): the rules; then the wisdom check's towns with the
# system on and off ("-- --no-self-sufficiency"), with one part at a time ("--no-proficiency-effects", "--no-secondary"), and
# with a disruption in the second autumn ("--disrupt=specialist" or "--disrupt=stores")
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/household_economy_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/wisdom_check.gd -- --conditions=difficult --strategies=none --no-self-sufficiency > hse_off.log

# Autonomous occupations and survival-aware work decisions (docs/AUTONOMOUS_OCCUPATIONS.md): the rules; then the wisdom
# check's towns under four modes, one per process: existing (today's game), shortage (narrow recognition), occupations
# (fishing, hunting, herding, with survival awareness), both; diagnostics survival_only and occupations_blind
# (filter for [OCC]; "-- --years=N --sites=N --from=K --priority=investment"); and a copy of a saved game's town replayed under a
# mode, every work decision traced with the priority's part ("--no-priority" clears it; filter for [REPLAY])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/autonomous_occupations_validation.gd
# Player agency (docs/archive/PLAYER_AGENCY_AUDIT.md): the towns under kinds of player acting only on what the game shows, through its
# controls (none, informed, informed_priority/_commission/_woods, late, inappropriate); "--seed=N --trace" prints one town's
# timeline (warnings, the player's acts, every family's choice and review with reasons; filter for [TRACE], else [INT])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/intervention_check.gd -- --conditions=stressed --policies=none,informed > int.log

# The community's asks and the gathering's view (docs/PLAYER_AUTHORITY_INVESTIGATION.md): the rules, then matched
# batches of the divergence check under each view ("--town-view=direct|gathering"; players leader and overask)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/community_asks_validation.gd
.\scripts\run_divergence.ps1 -Label G1-gathering -Conditions ordinary -Policies none,attentive,homes,leader,overask -Starts 3 -Extra "--town-view=gathering"
# Founding preparation and keeping a family at its work (docs/FOUNDING_AND_LEADERSHIP.md): the rules, then the players
# careless, prepared and led on the same sites and founders; tests/sim/summarize_authority.py summarizes the batch
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_leadership_validation.gd
.\scripts\run_divergence.ps1 -Label F1 -Conditions ordinary -Policies none,careless,prepared,led -Starts 3
# The founding site's assessment (GEO1b; what the land means, against the last site): rules on two hand-built sites, then the window
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/site_assessment_validation.gd
.\scripts\dev\godot_run.ps1 tests/visual/founding_assessment_capture.gd -Windowed -ScriptArgs "<output_dir>"
# Gameplay regression: a viable founding (seed 20261102) must come through its year, and the sidebar test's founding
# (20261101) must fail for hunger, families leaving only after the stores ran out; both stay consistent day by day, and the
# failing town saved mid-decline loads and plays on identically (own save folder). "-- --probe=1,2,3" prints seeds' years.
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founded_town_regression.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/occupation_check.gd -- --conditions=ordinary --modes=both > occ.log
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/autosave_replay.gd -- --save=C:/path/to/copy.save --mode=all --days=360 > replay.log
# (replay options: --no-priority clears the town's priority; --appeal=tools|food|wood makes a focused appeal at the start)
# Intervention check, priority 5 diagnostics (comparison only): --leave-out=hunter,herder,fisher [--leave-out-until=DAY];
# --veto=HOUSEHOLD:OCCUPATION:UNTIL[;...] (one family may not choose one trade until a day); --meta=a,b (comparison metas,
# e.g. known_work_yields_to_survival, familiar_comfort_yields); --trace also prints each first choice ranked ("CHOICE").
# Policies added: informed_appeal_once, keep_hunting, keep_lodges, informed_appeal, informed_land, priority_switcher, overprotect.
# Save-using tests (save_game_validation, community_play_validation) write to a folder of their own process and found a fixed
# town, so they may run side by side and pass or fail the same way every run.
# Fifth round (docs/AUTONOMOUS_OCCUPATIONS.md): policy keep_on_warning answers the early hunting-grounds card with its keep
# button; keep_hunting now keeps only once a lodge has lost a third of its best yield (the late rule). Results also carry
# "made" (fish, game, wool).
# --provisions=food:N,wood:N,tools:N sets the starting stores (founding-provisions diagnostic); --trace-tools (with --seed=N)
# prints the tool and wood stores, reserve, upkeep and every family's word on improving its work ([TOOLS]).
# Results now carry people at years 1 and 3, first-year shortage days, work taken up, founding herders,
# woodcutter-days lost to kept woods and the early card's first showing.

# Hunting grounds (fifth round): woods shared among lodges (seven cases), the early warning's timing, no false warnings,
# keeping binding and its cost to woodcutters, reading changes nothing, clearing obstacles, and the card answered by real
# clicks at 1920x1080 and 1366x768; then its screenshots (needs a window)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/hunting_grounds_validation.gd
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/hunting_warning_capture.gd -- <output_dir>

# Shared land (sixth round): fishing water and pasture divided among workplaces of their kind like woods, the shares of
# overlapping workplaces adding up to the land once, families' expectations, kinds not competing, only workplaces in use
# sharing (empty, abandoned and idle ones take nothing; neutral-worked ones count), the old counting by meta
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/shared_land_validation.gd

# Home sites (docs/HOME_SITES.md): families choosing their own sites on land set aside, preferred land, no land, no
# overlap, explanations, starting land, land reserved from work, shared works among homes, preferred land between equal sites, explanations
# that no longer hold; then starting land, plots, and equal-capacity compact, dispersed, poor, far and
# preferred-far land on the same towns (write to a file, filter for [HOME]; "-- --years=N --sites=N --layouts=a,b")
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/home_site_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/home_site_check.gd > homes.log
# Preferred land between two equal places (two blocks on opposite sides, plain, then one preferred):
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/home_site_check.gd -- --layouts=twin,twin_preferred > twin.log

# Multi-year settlement run, yearly report (filter output for [SIM])
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/settlement_growth_run.gd

# Growth pressure (SCALE1): towns grown toward 20/100/500/2,000 people, a snapshot of what is hard at each size, and the first binding limit (write to a file, filter for [GROW]; "-- --years=N --targets=a,b --arrivals=K --repeat", options in its header). Readings give back the game's caches they fill. YEAR/SNAP report food made against eaten over 90 days (_90d, always winter at a year's end) and over 365 days (_365d); the growth stand-in tills as the steward does unless "--till=none" (TOOLS2), so --targets never changes a town's END line
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=balanced --starts=1 --years=8 --arrivals=4 > grow.log

# Household simulation benchmark (filter output for [BENCH]; takes several minutes)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/benchmarks/household_sim_benchmark.gd

# What a grown town costs a day, whether a faster build still lives the same days (the state's hash), and with --parts
# which step of the day costs what. The towns are files under user://bench.
.\scripts\dev\godot_run.ps1 tests/sim/town_bench.gd -ScriptArgs "--town=<file> --days=60 --parts" -Filter BENCH -MaxLines 90

# How long real frames take in the running game with that town in it, stopped and at 1x, 3x or 10x (--speed=0|1|2)
.\scripts\dev\godot_run.ps1 tests/benchmarks/smooth_bench.gd -Windowed -ScriptArgs "--town=<file> --speed=2 --seconds=60" -Filter SMOOTH

# The same frame with parts of the screen taken away one at a time
.\scripts\dev\godot_run.ps1 tests/benchmarks/still_frame_bench.gd -Windowed -ScriptArgs "--town=<file>" -Filter STILL

# Saved games: a town saved, loaded, and played on stays identical to the original; menus; the save store
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/save_game_validation.gd

# Start and in-game menu screenshots (needs a window; uses its own save folder)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/menu_capture.gd -- <output_dir>

# World map: data checks, and the hand-off into the regional/founding flow
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_map_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_map_flow_validation.gd

# Generated planets: design rules on seeds 1-4, and first-generation planets unchanged (filter for [GEN]; pass other seeds after "--" for a sweep)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_generator_validation.gd

# World map screenshots for visual review (needs a window, so no --headless); add "seed=N" for a generated planet
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/world_map_capture.gd -- <output_dir>

# The atlas's drawing: names hold still while the map moves, symbols and names come out the same every time, every region described
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_atlas_validation.gd

# Many planets' land on one sheet; the same places on the atlas and the regional map; frame times (all need a window)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/geography_sheet.gd -- <file.png> seeds=1-24
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/atlas_region_capture.gd -- <output_dir> seed=7
& (Get-Content .godot-exe).Trim() --path . --script res://tests/benchmarks/atlas_bench.gd -- seed=7

# Continuous regional map: seamless chunks (also across the date line), determinism, matches the world, view coordinates ([PERF] lines)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/regional_terrain_validation.gd

# Regional map: unchanged original maps (fingerprints), bounded-mode decoration, clicking the landscape founds a town
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/region_map_validation.gd

# Regional map screenshots: showcases near and far, border, date line, [PERF] render and panning times; and the real
# atlas zoom-in / found / cross a border / zoom-out flow (both need a window)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/region_map_capture.gd -- <output_dir>
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/region_flow_capture.gd -- <output_dir>

# Town map: generator (determinism, follows the region, floors) and the view in the real flow (fit, coordinates, click/drag/wheel)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_map_validation.gd
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_map_view_validation.gd
# Map lenses (docs/TOWN_MAP.md, Lenses): each lens's tiles, values and summary on a small town, reading changes nothing,
# the view reads only on a change or a new day, Z cycles them in the real game and Esc closes; screenshots need a window
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_lenses_validation.gd
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/town_lens_capture.gd -- <output_dir>

# Town sidebar (docs/TOWN_UI.md): layout, every page from a new and a grown town without changing it, attention from state,
# tabs, wheel, buttons and family focus by real clicks, the footer, every shortcut the Planning page lists, starting land at
# founding, choosing and withdrawing the community priority, and marking and clearing residential land
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/town_sidebar_validation.gd

# Community play in the real game: founding with starting land and no tool in hand, marking preferred land by clicks on
# the map, families building their own homes on it, choosing a priority, a family's reasons, answering a warning, save/load
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/community_play_validation.gd

# Founding a nation in the real game, screenshots of its cards (needs a window)
.\scripts\dev\godot_run.ps1 tests/visual/own_nation_capture.gd -Windowed -ScriptArgs "<output_dir>"

# A realm (docs/REALM.md): a family sent to keep a town, a second town founded, and the realm's cards; then other nations
# met, an envoy sent, home with a treaty, a word broken (both need a window)
.\scripts\dev\godot_run.ps1 tests/visual/realm_capture.gd -Windowed -ScriptArgs "<output_dir>"
.\scripts\dev\godot_run.ps1 tests/visual/foreign_capture.gd -Windowed -ScriptArgs "<output_dir>"

# Two towns of one realm for some years, by dues, with fighters sent between them (tests/sim/realm_play.gd); twenty years among other nations, with treaties, without, and false
.\scripts\dev\godot_run.ps1 tests/sim/divergence_check.gd -ScriptArgs "--environments=forested --from=4 --starts=1 --years=6 --meta=product_lines,in_nation,stewards,daughter_towns,dues_light,stand_together --policies=style_commune@land" -Filter DIV
.\scripts\dev\godot_run.ps1 tests/sim/foreign_play.gd -Filter PLAY

# Town interface screenshots at 1920x1080 and 1366x768: each page, a family selected, a tool placed, the community priority,
# residential land, alerts, families finding nowhere to build (needs a window)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/town_ui_capture.gd -- <output_dir>

# What town maps hold over 160 real sites, and generation time (filter for [TOWN]); the survey's thresholds come from it
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/sim/town_map_probe.gd

# Town map screenshots: showcase sites, a grown town, every building type, the real game ([PERF] lines; needs a window)
& (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/town_map_capture.gd -- <output_dir>
# The land alone, by kind of site, season and saved town, with render times
.\scripts\dev\godot_run.ps1 tests/visual/landscape_capture.gd -Windowed -ScriptArgs "<output_dir> [only=river,woods] [season=0..3] [save=<file> ...]"
```

`scenes/region_map_demo.tscn` opens the continuous regional map on the showcase regions (keys 1-6, G for a grown town).

`tests/expanded_goods_production_validation.gd` extends `RefCounted`, so it cannot be run with `--script` directly; load it from a small `SceneTree` wrapper and call `run_all()`.

## Quarters and long runs (feature/v1)

- `tests/sim/living_survey.gd` (`--worlds=61,62`): the third generation of worlds against the second: farmland round fire mountains, sites with copper and tin, and what strikes the places offered a first town. `tests/sim/fault_fit.gd` (seeds): whether faults lie under the ranges they raised.
- `tests/sim/perils_survey.gd` (`--worlds=61,62`): how often seasons fail on each kind of land, whether weather moves with the wind and news of it comes true, and how much the ground does. `campaign.gd --perils` logs what came to the first town and why, and what would have come had it more guard or other law; `--no=perils` plays with the older dice.
- `tests/sim/campaign.gd`: a scripted player from founding onward (`--world-seeds`, `--road=trade|alone|…`, `--view`, `--temper`, `--years`, `--site`, `--without=<part>` (`answers`: never answers a card; `yes`: refuses every ask), `--planner=families|close|each|silent` for who plans the first town (`stand_in_planner.gd`; a `[CAMP] PLAN` line a year), `--flows` for each good's sources and uses, `--cards` for every question the player is asked, how often and how long it is to read: `card_count.gd`, `docs/DECISION_CARDS.md`).
- `tests/sim/quarter_snap.gd`: saved towns lived in full against folded into a quarter (`--deals=0` folded only, about 20 s).
- `tests/sim/city_growth.gd`: quarters alone for a century (`--years`, `--deals`, `--laws=best|none`).
- `tests/town_laws_validation.gd`, `tests/great_works_validation.gd`: the law book, fire, fever and the great works.
- `tests/realm_ties_validation.gd`: what holds a realm together: when it is asked, what kin, offices and a meeting each do, and what the meeting asks for.
- `tests/city_say_validation.gd`: who has a say in a city, a quarter that rises over it, and where a great city's bread comes from. `tests/sim/city_growth.gd --laws=best --say=<way> --bread=<way>` lives a century of each.
- `tests/sim/vital_rates.gd`: births, deaths, weddings and moves a year in a lived town.
- `tests/visual/families_capture.gd`: the Families page of the largest town in an old save, and of the same town with quarters settled round it.
- `tests/quarter_plan_validation.gd`, `tests/visual/quarters_capture.gd`: where quarters stand, and pictures of them.
- `tests/town_folk_and_roads_validation.gd`: every look a person can have is whole, every workplace has its dress and no two trades look alike, a road's track runs along its ground, joins and fades, and a great bridge has a road. `tests/visual/people_capture.gd`: people and roads near and far and in winter, a sheet of every look, and what walkers cost a frame (`save=<file>`; `climates=yes` shows the same town dressed for each climate). `tests/visual/people_dress_capture.gd`: labelled sheets of every trade and climate (no save needed). Look at the pictures after any change to how people are drawn: no test can see that they are missing.
- `tests/local_materials_validation.gd`: woods stand in their shares, the store knows what was felled and quarried, kinds change work, wear, warmth and quakes, earth where trees are few, all of it saved, none of it with the switch off, and every kind has a look. `tests/visual/materials_capture.gd`: labelled sheets of every material, climate and tree (no save needed). In `tests/sim/divergence_check.gd`, `--environments=bare` plays the sites with the fewest woods, and a SUM line says what homes are built of.
- `tests/trade_looks_validation.gd`: every hand workplace, workshop and specialised building has a drawing, and no two of a trade look alike.
- `tests/sim/save_story.gd` (`--save=<copy>`): what stands in a saved town, what its player staked, what is going up and what holds it up, in lines. The first thing to read after a playtest.
- `tests/visual/playtest_capture.gd` (`<folder> save=<copy>`, or `<folder> fresh` for a town just founded): that town as its player last saw it, and the build strip with three kinds in hand.
- `tests/visual/town_looks_capture.gd`: a saved town near and far and in each season, sheets of every building and of each trade's three steps, and what drawing them costs (`save=<file>`, one that `tests/sim/campaign.gd --keep` made).
