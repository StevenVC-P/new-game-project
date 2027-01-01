extends SceneTree

# Divergence check (docs/ECONOMIC_FOUNDATIONS_TEST_PLAN.md): do towns founded by the same families
# on different land develop differently, and does each sprint's mechanic change that? Real sites are
# grouped into five environments by what their town maps hold. The groups exist only here; nothing
# in play reads them. Start k in every environment is founded by founder set k (the same families,
# values and callings), so differences come from the land. Towns are family-led (today's rules) and
# played by a player who never intervenes (or, with "--policies=guided", keeps the stores for its priorities and asks for what is short:
# the stand-in's guide()), with the
# economy invariants checked every day (tests/sim/economy_invariants.gd).
#
#   <godot> --headless --path . --script res://tests/sim/divergence_check.gd -- --environments=forested > div.log
# then filter for [DIV]. Options:
#   --survey                 classify the site pool and stop (no play)
#   --environments=a,b       fertile_valley, forested, rocky_highland, balanced, marginal (default all); and the
#                            harness-only "ore" (the fixed list tests/sim/ore_sites.json), "iron" and "bare" (fewest woods) groups
#   --starts=N               starts per environment (12); --from=K skips the first K
#   --years=N                years (6), with a year-3 snapshot
#   --conditions=a,b         ordinary (default), stressed (the stand-in's hard first winter)
#   --policies=a,b           none (default), guided; and contrasting players, each acting only through
#                            the game's own controls, so player choices can make or break a village:
#                            attentive (weekly, answers the warning cards with the appeals they offer),
#                            investment_first (productive investment as the town's priority from
#                            founding, never changed), overprotect (keeps every wood from the first week)
#   --meta=a,b               comparison switches set on each town before its first day
#                            --meta=pol1f_cohesion adds a "pol1f_cohesion" block to each TOWN line (POL1f S0: fit
#                            and belonging by TownSocial.get_ways, natives against newcomers, the arrival tally);
#                            read-only, no behaviour change.
#   --town-view=view         direct (default) or gathering: how families learn what the town needs
#                            (TownInfluence.town_view; docs/PLAYER_AUTHORITY_INVESTIGATION.md). Players
#                            for it: leader (sized asks with foresight, home land), overask (the largest
#                            food ask kept standing all game: the misuse), relief (the leader with
#                            relief work on and a storehouse planned)
#                            Founding and leadership (docs/FOUNDING_AND_LEADERSHIP.md): careless (founders'
#                            trades chosen at random, nothing after), prepared (founders' trades chosen
#                            sensibly, nothing after), led (prepared, keeps its toolmaker at its work, the
#                            attentive player's appeals, home land)
#   --compact=preset         each town's founding compact (communal, shared, private; default pooled)
#   --release=F              the share of the community's goods made available (TownRelease; default 1)
#   --load=id                what the founders' wagons carry (FoundingLoad: mixed, grain, timber, tools; default none)
#   --wisdoms=a,b            guiding wisdoms held from founding (GuidingWisdom ids, e.g. pride_in_work)
#   --commons=days:rule      the commons' rules under it: table reserve days (0, 30, 60, 90) and
#                            grants (none, in_need, equal)
#   --commission=type@day    the player commissions one workplace of that type on that day (repeat
#                            with commas), on the valid spot with the most of its deposit underfoot,
#                            then nearest the town centre; a family is found to work it as in play
#   --policies=style_<view>[@<living>]  a player with a world view, tests/sim/playstyles.gd (docs/PLAYSTYLES.md); each brings its
#                            own load, compact and founders' trades, so --compact and --load don't apply
#   --repeat                 play each town twice and compare its monthly fingerprints (determinism)
#   --seed=N                 only the town on the site with this seed
#   --value-log=DIR          E13 V0: each town's monthly value inputs to DIR (tests/sim/value_observer.gd)
#   --every-year             a TOWN line at every year's end (X1's long runs), not only years 3 and last
#   --tools-gate             TOOLW (docs/sprint/briefs/TOOLW_tools_wall.md): policy_open and policy hold welcomes and
#                            home-building while the tools cover is under 18 months with a negative balance, and
#                            back the tools work petition (choose_wisely already backs work). Other stand-ins and
#                            runs without the flag play byte-identically. The TOWN line then carries tools_cover_months,
#                            tools_balance, toolmakers and tools_petitions (brought, backed, taken up).
#   --tools-line             the same TOWN-line figures without the gate (the OFF arm of a matched run)
#   --open1-trace=DIR        OPEN1: one town's monthly workplaces, tools, wood and who stays (tests/sim/open1_trace.gd)
#   --lead1-trace=DIR        LEAD1: the open1 trace's monthly line plus the month's petition answers (the change in the
#                            town's petition_counts: by hand, by by-law, lapsed), to DIR/<label>.jsonl
#   --attention-log=DIR      Player Agency A: each town's monthly player activity to DIR
#                            (tests/sim/attention_observer.gd)
#   Petitions and councils (docs/FAMILIES_LEAD_PLAY.md), players for them, weekly: generous (says
#   yes to every petition), strict (says no to every one), wise (answers by the town's state: relief
#   while the stores can spare it, newcomers and settlers' homes while there is food and no one is
#   leaving, calling work while food holds and the cost its card shows allows it (FL2; with
#   --meta=no_calling_cost while food holds, as in FL1); at the
#   autumn council holds back stores for winter, releasing them in spring, and takes up a wisdom;
#   with --meta=c2_commissions it commissions a storehouse at a council while the town has none,
#   C2a), led_wise (led, answering as wise). Every other player leaves petitions to lapse. To take the
#   wise player's choices apart: --meta=wise_refuses_callings, --meta=wise_keeps_release.
#   Standing policies (POL1a, TownPolicies; set --meta=pol1a_policies), weekly: policy (at each
#   unlock sets the wise player's rules, answers what they pass up as wise does, and tightens a rule
#   a step when a misfire brings it up), policy_only (the same rules, answering nothing passed up),
#   careless_policy (welcomes and gives at 0 days, answering nothing else), and for open against
#   closed (POL1b): policy_open (welcomes at 0 days, homes at 30, otherwise as policy) and
#   policy_closed (turns every newcomer away and builds no home for settlers, by hand at Hamlet and,
#   from Village, the newcomers by by-law: a quota of none, else turn them away) and policy_selective
#   (POL1d: as policy_closed, but by hand at every size it welcomes a newcomer holding at least two of the
#   town's three commonest values while the community's food holds 30 days; settlers' homes refused, the rest as the wise
#   player answers). POL1f S3 adds two that play like players, both by hand at every size like selective:
#   policy_skills (welcomes a newcomer that brings a trade the town lacks, TownPetitions.get_brings, while food
#   holds 30 days; otherwise as selective) and policy_mixed (welcomes one that brings a needed trade and has at
#   most one strong clash, OR passes selective's test, while food holds 30 days; see docs/sprint/results/
#   POL1f_measure.md for why the clash cap). LEAD6's partial leaders answer one kind as policy_sensible does and
#   leave the rest (and the council) unanswered: policy_relief_only (relief, with the relief rule) and
#   policy_newcomers_only (newcomers, by hand). From Village every
#   policy player but careless_policy builds a meeting hall, and policy, policy_only and policy_open
#   set the wise player's by-laws (back work the town lacks; callings while food holds 30 days and
#   the cost card allows; newcomers and homes only while no family thinks of leaving). With
#   --attention-log each month's line carries the rules' tallies so far ("policy_counts":
#   "newcomer:welcome:policy", misfires "newcomer:misfire:policy", reviews "newcomer:review:policy"
#   ...); with policies on each TOWN line has a "policies" block (unlocks, the hall, each rule and its
#   state, misfires and reviews by kind, the latest misfires' reasons, heed and the founders' share).
# Lines: "[DIV] TOWN ..." one per town and snapshot (JSON), "[DIV] SUM ..." per group, "[DIV] INV ..."
# for invariant violations, "[DIV] REPEAT ..." for determinism.

const TownBuildingCheck = preload("res://tests/sim/town_building_check.gd")
const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")
const RealmPlay = preload("res://tests/sim/realm_play.gd")
const Layouts = preload("res://tests/sim/residential_layouts.gd")
const Invariants = preload("res://tests/sim/economy_invariants.gd")
const ValueObserver = preload("res://tests/sim/value_observer.gd")
const AttentionObserver = preload("res://tests/sim/attention_observer.gd")
const Open1Trace = preload("res://tests/sim/open1_trace.gd")
const OreSites = preload("res://tests/sim/ore_sites.gd")
const Playstyles = preload("res://tests/sim/playstyles.gd")

const ENVIRONMENTS: Array[String] = ["rocky_highland", "fertile_valley", "forested", "marginal", "balanced"]
# Regions and sites per region in the pool, from the authored test world (as the other checks use).
const POOL_REGIONS: int = 60
const POOL_SITES_PER_REGION: int = 4
const FOUNDER_SET_BASE: int = 77000
const SNAPSHOT_YEAR: int = 3
const BASE: Dictionary = {"hand_method": true, "families_develop": true, "homes_on_plots": true, "social": true, "land_food": false, "never": ["herder", "fisher", "hunter", "house"]}
const FOOD_TRADES: Array[String] = ["farm", "fisher", "hunter"]
# C3's harness-only ore group (classify, is_ore_site).
const ORE_GROUP: String = "ore"
const IRON_GROUP: String = "iron"
# And for local materials (docs/LOCAL_MATERIALS.md): the whole pool, the fewest woods first.
const BARE_GROUP: String = "bare"
const ORE_MIN_IRON_TILES: int = 8
const ORE_MIN_WOODS: int = 40
const ORE_WOODS_REACH: int = 6

var starts: int = 12
var from: int = 0
var years: int = 6
var only_seed: int = -1
var repeat: bool = false
var metas: Array[String] = []
var commissions: Array[Dictionary] = []
# Comparison only: trades families may not choose (FamilyInitiative, meta "occupations_left_out").
var left_out: Array = []
# The founding compact each town starts with (TownCompact preset; "" pooled, as before S7).
var compact: String = ""
# The commons' rules under it (TownCommons): reserve days and grant rule, "30:in_need".
var commons: String = ""
# The share of the community's goods made available to families (TownRelease), -1 unchanged.
var release: float = -1.0
# What the founders' wagons carry (FoundingLoad), "" nothing more.
var wagon_load: String = ""
# Guiding wisdoms the town holds from its founding (GuidingWisdom).
var wisdoms: Array[String] = []
# How families learn what the town needs (TownInfluence.town_view).
var town_view: String = TownInfluence.VIEW_DIRECT
# E13 V0: where each town's monthly value inputs go ("" off), and the town being played's label.
var value_log: String = ""
var playing_label: String = ""
# X1 (master roadmap Phase 1): a snapshot at every year's end, for long runs.
var every_year: bool = false
# TOOLW: static so the stand-ins (static functions) can read it.
static var tools_gate: bool = false
var tools_line: bool = false
# C2a measure (chore/c2a-measure): with --meta=c2_commissions or --meta=c2_player_places each TOWN line carries a
# "c2" block (c2_report); the second is the off arm's player-placed storehouse (wise_commission).
const PLAYER_PLACES_META: String = "c2_player_places"
static var c2_watch: bool = false
# Player activity (Player Agency A): where each town's monthly attention lines go ("" off), and the
# town being played's label.
var attention_log: String = ""
var open1_trace: String = ""
var lead1_trace: String = ""
# The deposit a workplace is best placed on, for choosing a commissioned site.
const DEPOSIT_OF: Dictionary = {"quarry": "stone", "brickworks": "clay"}

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var environments: Array[String] = ENVIRONMENTS.duplicate()
	var conditions: Array[String] = ["ordinary"]
	var policies: Array[String] = ["none"]
	var survey: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--survey":
			survey = true
		elif argument.begins_with("--environments="):
			environments.assign(argument.trim_prefix("--environments=").split(","))
		elif argument.begins_with("--starts="):
			starts = int(argument.trim_prefix("--starts="))
		elif argument.begins_with("--from="):
			from = int(argument.trim_prefix("--from="))
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
		elif argument.begins_with("--conditions="):
			conditions.assign(argument.trim_prefix("--conditions=").split(","))
		elif argument.begins_with("--policies="):
			policies.assign(argument.trim_prefix("--policies=").split(","))
		elif argument.begins_with("--meta="):
			metas.assign(argument.trim_prefix("--meta=").split(","))
		elif argument.begins_with("--compact="):
			compact = argument.trim_prefix("--compact=")
		elif argument.begins_with("--release="):
			release = float(argument.trim_prefix("--release="))
		elif argument.begins_with("--wisdoms="):
			wisdoms.assign(argument.trim_prefix("--wisdoms=").split(","))
		elif argument.begins_with("--load="):
			wagon_load = argument.trim_prefix("--load=")
		elif argument.begins_with("--commons="):
			commons = argument.trim_prefix("--commons=")
		elif argument.begins_with("--town-view="):
			town_view = argument.trim_prefix("--town-view=")
		elif argument.begins_with("--leave-out="):
			left_out.assign(argument.trim_prefix("--leave-out=").split(","))
		elif argument.begins_with("--commission="):
			for entry: String in argument.trim_prefix("--commission=").split(","):
				commissions.append({"type": entry.get_slice("@", 0), "day": int(entry.get_slice("@", 1))})
		elif argument == "--repeat":
			repeat = true
		elif argument.begins_with("--seed="):
			only_seed = int(argument.trim_prefix("--seed="))
		elif argument == "--every-year":
			every_year = true
		elif argument == "--tools-gate":
			tools_gate = true
		elif argument == "--tools-line":
			tools_line = true
		elif argument.begins_with("--value-log="):
			value_log = argument.trim_prefix("--value-log=")
			DirAccess.make_dir_recursive_absolute(value_log)
		elif argument.begins_with("--open1-trace="):
			open1_trace = argument.trim_prefix("--open1-trace=")
			DirAccess.make_dir_recursive_absolute(open1_trace)
		elif argument.begins_with("--lead1-trace="):
			lead1_trace = argument.trim_prefix("--lead1-trace=")
			DirAccess.make_dir_recursive_absolute(lead1_trace)
		elif argument.begins_with("--attention-log="):
			attention_log = argument.trim_prefix("--attention-log=")
			DirAccess.make_dir_recursive_absolute(attention_log)
	c2_watch = metas.has("c2_commissions") or metas.has(PLAYER_PLACES_META)
	var groups: Dictionary = classify(collect_pool(), survey or environments.has(ORE_GROUP))
	for environment: String in ENVIRONMENTS:
		var seeds: Array = (groups[environment] as Array).map(func(s: Dictionary) -> int: return int(s["seed"]))
		_report("POOL %-15s %3d sites | first %d: %s" % [environment, (groups[environment] as Array).size(), starts, str(seeds.slice(0, starts))])
		if environments.has(environment) and seeds.size() < from + starts:
			_report("SHORT %s has %d sites, so starts %d to %d play only %d towns there, not %d" % [environment, seeds.size(), from, from + starts - 1, maxi(0, seeds.size() - from), starts])
	if survey:
		for environment: String in ENVIRONMENTS + ["unclassified"]:
			for site: Dictionary in groups[environment]:
				_report("SITE %-15s seed %d | %s | %s" % [environment, int(site["seed"]), site["label"], JSON.stringify(site["land"])])
		var with_iron: int = 0
		var whole_pool: Array = []
		for environment: String in ENVIRONMENTS + ["unclassified"]:
			whole_pool.append_array(groups[environment])
		for site: Dictionary in whole_pool:
			var counted: Array = count_iron_and_woods(site["map"])
			with_iron += 1 if int(counted[0]) > 0 else 0
			if int(counted[0]) > 0:
				_report("IRON seed %d | %s | iron tiles %d | woods within %d of iron %d | ore %s" % [int(site["seed"]), site["label"], int(counted[0]), ORE_WOODS_REACH, int(counted[1]), str(is_ore_site(site["map"]))])
		_report("POOL %-15s %3d sites (the fixed list; %d of the pool with any iron, %d of them ore sites)" % [ORE_GROUP, (groups[ORE_GROUP] as Array).size(), with_iron, whole_pool.filter(func(s: Dictionary) -> bool: return is_ore_site(s["map"])).size()])
		for site: Dictionary in groups[ORE_GROUP]:
			var counted: Array = count_iron_and_woods(site["map"])
			_report("ORE seed %d | %s | iron tiles %d | woods within %d of iron %d | ore %s" % [int(site["seed"]), site["label"], int(counted[0]), ORE_WOODS_REACH, int(counted[1]), str(is_ore_site(site["map"]))])
		quit()
		return
	var failed: bool = false
	for condition: String in conditions:
		for policy: String in policies:
			for environment: String in environments:
				var sites: Array = (groups[environment] as Array).slice(from, from + starts)
				var rows: Dictionary = {SNAPSHOT_YEAR: [], years: []} if years > SNAPSHOT_YEAR else {years: []}
				if every_year:
					rows.clear()
					for year in range(1, years + 1):
						rows[year] = []
				var started: int = Time.get_ticks_msec()
				for index in range(sites.size()):
					var site: Dictionary = sites[index]
					if only_seed >= 0 and int(site["seed"]) != only_seed:
						continue
					var start: int = from + index
					playing_label = "%s_%s_%s_%d" % [environment, condition, policy, start]
					# Where its families would found another town (--meta=daughter_towns): the next site of the same land.
					sister_site = (groups[environment] as Array)[(from + index) % (groups[environment] as Array).size()]
					var result: Dictionary = play(site, start, condition, policy)
					if repeat:
						var again: Dictionary = play(site, start, condition, policy)
						var same: bool = again["fingerprints"] == result["fingerprints"]
						failed = failed or not same
						_report("REPEAT %s | start %d | seed %d | %s" % [environment, start, int(site["seed"]), "identical" if same else "DIFFERENT from month %d" % first_difference(result["fingerprints"], again["fingerprints"])])
					var checker = result["invariants"]
					if not checker.is_clean():
						failed = true
						_report("INV %s | start %d | seed %d | %d violations: %s" % [environment, start, int(site["seed"]), checker.violation_count, " / ".join(checker.violations)])
					for year: int in rows.keys():
						var measured: Dictionary = result["years"][year]
						(rows[year] as Array).append(measured)
						_report("TOWN %s | %s | %s | start %d | year %d | seed %d | %s" % [environment, condition, policy, start, year, int(site["seed"]), JSON.stringify(measured)])
				for year: int in rows.keys():
					summarize(environment, condition, policy, year, rows[year])
				_report("   (%s %s %s: %d towns in %.0f s)" % [environment, condition, policy, sites.size(), (Time.get_ticks_msec() - started) / 1000.0])
	quit(1 if failed else 0)

# --- Sites and environments -------------------------------------------------------------------------

static func collect_pool() -> Array:
	var pool: Array = []
	var seen: Dictionary = {}
	for site: Dictionary in TownBuildingCheck.collect_sites(POOL_REGIONS, POOL_SITES_PER_REGION):
		if seen.has(int(site["seed"])):
			continue
		seen[int(site["seed"])] = true
		site["land"] = measure_land(site["map"])
		pool.append(site)
	return pool

# What a town map holds, as shares of all its tiles.
static func measure_land(map: Array) -> Dictionary:
	var counts: Dictionary = {"farmland": 0, "woods": 0, "rock": 0, "water": 0, "stone": 0, "iron": 0, "clay": 0, "hills": 0}
	var total: int = 0
	for row: Array in map:
		for tile: Dictionary in row:
			total += 1
			if tile["type"] == "water":
				counts["water"] += 1
			elif tile["type"] == "rough":
				counts["rock"] += 1
			elif tile.get("is_fertile", false) == true:
				counts["farmland"] += 1
			if tile.get("has_trees", false) == true:
				counts["woods"] += 1
			if tile.get("is_hill", false) == true:
				counts["hills"] += 1
			var resource: String = str(tile.get("resource", "none"))
			if counts.has(resource):
				counts[resource] += 1
	var land: Dictionary = {}
	for key: String in counts.keys():
		land[key] = snappedf(float(counts[key]) / float(maxi(1, total)), 0.0001)
	land["stone_tiles"] = counts["stone"]
	land["iron_tiles"] = counts["iron"]
	return land

# Each site in the first environment it fits (ENVIRONMENTS order, rarest first), by where its land
# falls in the pool's own spread. Sites fitting none stay unclassified.
static func classify(pool: Array, with_ore: bool = false) -> Dictionary:
	var spread: Dictionary = {}
	for key: String in ["farmland", "woods", "rock", "water"]:
		var values: Array = pool.map(func(s: Dictionary) -> float: return float(s["land"][key]))
		values.sort()
		spread[key] = values
	var at: Callable = func(key: String, share: float) -> float:
		var values: Array = spread[key]
		return float(values[clampi(int(share * values.size()), 0, values.size() - 1)])
	var groups: Dictionary = {"unclassified": []}
	for environment: String in ENVIRONMENTS:
		groups[environment] = []
	for site: Dictionary in pool:
		var land: Dictionary = site["land"]
		var farmland: float = float(land["farmland"])
		var woods: float = float(land["woods"])
		var picked: String = "unclassified"
		if float(land["rock"]) >= at.call("rock", 0.75) and int(land["stone_tiles"]) > 0 and farmland <= at.call("farmland", 0.5):
			picked = "rocky_highland"
		elif farmland >= at.call("farmland", 2.0 / 3.0):
			picked = "fertile_valley"
		elif woods >= at.call("woods", 2.0 / 3.0):
			picked = "forested"
		elif farmland <= at.call("farmland", 1.0 / 3.0) and woods <= at.call("woods", 0.5) and float(land["water"]) <= at.call("water", 0.5):
			picked = "marginal"
		elif farmland > at.call("farmland", 1.0 / 3.0) and (woods > at.call("woods", 1.0 / 3.0) or float(land["water"]) > 0.0 or int(land["stone_tiles"]) > 0):
			picked = "balanced"
		(groups[picked] as Array).append(site)
	for environment: String in groups.keys():
		groups[environment] = interleave_regions(groups[environment])
	# C3 (docs/TOOLS_LINE_BRIEF.md, Measures): the harness-only "ore" group, the fixed list of ore towns in
	# tests/sim/ore_sites.json (8+ iron tiles, 40+ woods within 6 of them; found by ore_site_sweep.gd, see
	# ore_sites_run.txt), built only when asked for, in the list's order: start k is site k and founder set k, and
	# a site is judged viable with its own start, so the order is part of the list. Only 1 of the pool's sites meets the rule, so the group
	# is not drawn from the pool. Nothing in play reads it.
	groups[ORE_GROUP] = OreSites.build_group() if with_ore else []
	# And "iron": every site with ORE_MIN_IRON_TILES iron tiles, the most woods by its iron first (the
	# smoke run's sites while the strict group is too small; C3a's RESULT).
	var iron: Array = pool.filter(func(s: Dictionary) -> bool: return int(count_iron_and_woods(s["map"])[0]) >= ORE_MIN_IRON_TILES)
	iron.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var woods_a: int = int(count_iron_and_woods(a["map"])[1])
		var woods_b: int = int(count_iron_and_woods(b["map"])[1])
		return woods_a > woods_b or (woods_a == woods_b and int(a["seed"]) < int(b["seed"])))
	groups[IRON_GROUP] = iron
	var bare: Array = pool.duplicate()
	bare.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var woods_a: float = float(a["land"]["woods"])
		var woods_b: float = float(b["land"]["woods"])
		return woods_a < woods_b or (woods_a == woods_b and int(a["seed"]) < int(b["seed"])))
	groups[BARE_GROUP] = bare
	return groups

# The C3 measure's ore town: at least ORE_MIN_IRON_TILES iron tiles, and ORE_MIN_WOODS woods tiles
# within ORE_WOODS_REACH of one of them (a bloomery's charcoal is felled near the ore).
static func is_ore_site(map: Array) -> bool:
	var counted: Array = count_iron_and_woods(map)
	return int(counted[0]) >= ORE_MIN_IRON_TILES and int(counted[1]) >= ORE_MIN_WOODS

# [iron tiles, woods tiles within ORE_WOODS_REACH of any iron tile].
static func count_iron_and_woods(map: Array) -> Array:
	var iron: Array[Vector2i] = []
	for y in range(map.size()):
		for x in range((map[y] as Array).size()):
			if str((map[y][x] as Dictionary).get("resource", "none")) == "iron":
				iron.append(Vector2i(x, y))
	var near: Dictionary = {}
	for at: Vector2i in iron:
		for y in range(maxi(0, at.y - ORE_WOODS_REACH), mini(map.size(), at.y + ORE_WOODS_REACH + 1)):
			for x in range(maxi(0, at.x - ORE_WOODS_REACH), mini((map[y] as Array).size(), at.x + ORE_WOODS_REACH + 1)):
				if (map[y][x] as Dictionary).get("has_trees", false) == true:
					near[Vector2i(x, y)] = true
	return [iron.size(), near.size()]

# The sites of a group taken a region at a time (the first site of each region, then the second...),
# so the first starts aren't all one region's.
static func interleave_regions(sites: Array) -> Array:
	var by_region: Dictionary = {}
	var order: Array[String] = []
	for site: Dictionary in sites:
		var label: String = str(site["label"])
		if not by_region.has(label):
			by_region[label] = []
			order.append(label)
		(by_region[label] as Array).append(site)
	var result: Array = []
	var round_index: int = 0
	while result.size() < sites.size():
		for label: String in order:
			if round_index < (by_region[label] as Array).size():
				result.append(by_region[label][round_index])
		round_index += 1
	return result

# --- Playing a town ----------------------------------------------------------------------------------

# Founder set k: the families a town at a fixed reference place would be founded with from seed k.
# Founders are rolled from the town's tile (City.create_starter_households), so the same set on
# different land is made once and copied in.
static func make_founders(start: int) -> Array[Household]:
	var reference: City = City.new("Founders", Vector2.ZERO, City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, FOUNDER_SET_BASE + start)
	return reference.households

static func found(site: Dictionary, start: int) -> City:
	var city: City = City.new("Player Town", Vector2(site["site"]), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, int(site["seed"]))
	city.households.assign(make_founders(start))
	city.recalculate_household_succession_pressures()
	city.update_shelter_counts()
	city.site_profile = site["profile"]
	city.local_map = (site["map"] as Array).duplicate(true)
	Layouts.set_aside(city, "starting")
	return city

func borrow_when_short(city: City) -> void:
	for good: String in TownCredit.GOODS:
		for lender: String in TownCredit.get_lenders(city):
			if TownCredit.is_short(city, good):
				TownCredit.borrow(city, lender, good)
	for loan: Dictionary in TownCredit.get_loans(city).duplicate():
		if city.construction.day - int(loan["taken"]) >= EconomyBalance.CREDIT_PROVEN_DAYS and TownCredit.get_payable(city) >= float(loan["owed"]):
			TownCredit.pay(city, loan)
		elif int(loan["due"]) - city.construction.day <= 14:
			TownCredit.work_off(city, loan)

# A player who takes up what the whole world offers, monthly (meta "leads_whole"): halls commissioned and given to
# what most families would be glad of, their days kept while food is plenty, a way of life honoured, feuds feasted.
func lead_whole_world(city: City) -> void:
	var opened: int = TownHalls.get_table(city).size()
	var plain: Array = TownHalls.get_halls(city).filter(func(b: Building) -> bool: return TownHalls.is_plain(city, b))
	if plain.is_empty() and city.households.size() >= (opened + 1) * EconomyBalance.HALL_FAMILIES and city.construction.count_planned(Building.BUILDING_MEETING_HALL) == 0 and TownCommissions.count_open(city) == 0:
		TownCommissions.commission(city, Building.BUILDING_MEETING_HALL, TownCommissions.HEART)
	for building: Building in plain:
		var best: String = ""
		var best_view: int = -1
		for purpose: String in TownHalls.get_purposes():
			var view: int = TownHalls.count_views(city, purpose, 1) - TownHalls.count_views(city, purpose, -1)
			if TownHalls.get_why_not(city, building, purpose) == "" and TownHalls.get_unmade(city, purpose).is_empty() and view > best_view:
				best = purpose
				best_view = view
		if best != "":
			TownHalls.give_over(city, building, best)
	for building: Building in TownHalls.get_halls(city):
		if TownLedger.get_community(city, "food") > TownHalls.get_day_cost(city) * 20:
			TownHalls.hold_day(city, building)
	if WayOfLife.get_honoured(city) == "":
		var ways: Array = WayOfLife.get_choices()
		var glad: Dictionary = {}
		for what: String in ways:
			glad[what] = city.households.reduce(func(sum: int, h: Household) -> int: return sum + WayOfLife.get_view(h, what), 0)
		ways.sort_custom(func(a: String, b: String) -> bool: return int(glad[a]) > int(glad[b]) or (int(glad[a]) == int(glad[b]) and a < b))
		WayOfLife.honour(city, ways[0])
	for key: String in GreatFamilies.get_table(city, "feuds").keys():
		GreatFamilies.feast(city, key)

var sister_site: Dictionary = {}

func play(site: Dictionary, start: int, condition: String, policy: String) -> Dictionary:
	var city: City = found(site, start)
	city.influence.town_view = town_view
	for meta: String in metas:
		city.set_meta(meta, true)
	# A nation's town, without and with a player who borrows when it runs short (TownCredit).
	if metas.has("in_nation"):
		var crown: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
		crown.id = 0
		crown.name = "Realm"
		NationCoin.join(city, int(site["seed"]), crown)
	if metas.has("whole_world"):
		WholeWorld.turn_on(city)
		if not metas.has("fair_weather"):
			TownWeather.turn_on(city, int(site["seed"]))
	if not left_out.is_empty():
		city.set_meta("occupations_left_out", left_out)
	if compact != "":
		TownCompact.set_preset(city, compact)
	# A style brings its own load, compact and trades (tests/sim/playstyles.gd).
	var living: String = Playstyles.read_land(measure_land(site["map"]))
	if Playstyles.is_style(policy):
		Playstyles.set_the_world(city, int(site["seed"]))
		Playstyles.found(city, Playstyles.get_style(policy, living))
	else:
		FoundingLoad.apply(city, wagon_load)
	if commons != "":
		TownCommons.set_reserve_days(city, int(commons.get_slice(":", 0)))
		TownCommons.set_grants(city, commons.get_slice(":", 1))
	if release >= 0.0:
		city.release = release
	for wisdom: String in wisdoms:
		GuidingWisdom.choose(city, wisdom)
	if not Playstyles.is_style(policy):
		prepare_founders(city, policy, start + int(site["seed"]))
	var scenario: Dictionary = BASE.duplicate(true)
	scenario["hard_winter"] = condition == "stressed"
	scenario["guided"] = policy == "guided"
	# The steward also plans: fences round fields people walk through, storehouses by workplaces that
	# lose their day to carrying (the stand-in's "planned").
	scenario["planned"] = policy == "steward" and not metas.has("steward_no_plan")
	# And trades: builds a road out once it has wood to spare, and swaps surplus for shortage with the
	# trader (the stand-in's "trades").
	scenario["trades"] = policy == "steward" and not metas.has("steward_no_link")
	var checker = Invariants.new()
	checker.watch(city)
	var state: Dictionary = {"living": living, "acts": {}, "fingerprints": [], "short_days": 0, "first_year_short_days": 0, "tools_out_days": 0, "old_age": 0, "ids": city.households.map(func(h: Household) -> int: return h.id),
		"departed": 0, "turned_away": int(city.resources.get("turned_away_households", 0)), "woods_start": count_woods(city), "commissioned": [], "day_ms": [], "memory_start": Performance.get_monitor(Performance.MEMORY_STATIC), "last_ms": Time.get_ticks_usec()}
	var realm = RealmPlay.new(sister_site) if metas.has("daughter_towns") else null
	state["realm"] = realm
	var measured: Dictionary = {}
	var attention = AttentionObserver.new() if attention_log != "" else null
	var trace = Open1Trace.new() if open1_trace != "" or lead1_trace != "" else null
	var last_answers: Dictionary = {}
	scenario["each_day"] = func(town: City, day: int, player) -> void:
		state["tick_usec"] = int(player.tick_usec)
		state["days"] = day + 1
		# The day's tick and the stand-in's own work, not this check's (the clock restarts at the end).
		(state["day_ms"] as Array).append(float(Time.get_ticks_usec() - int(state["last_ms"])) / 1000.0)
		checker.check_day(town, day)
		if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
			checker.check_month(town, day)
			(state["fingerprints"] as Array).append(fingerprint(town))
			if value_log != "":
				ValueObserver.append(value_log.path_join(playing_label + ".jsonl"), ValueObserver.record(town, day, playing_label, state.get("month_short", {})))
				state["month_short"] = {}
		if day % Calendar.DAYS_PER_MONTH == 0:
			state["short_days_last_month"] = int(state.get("short_days_this_month", 0))
			state["short_days_this_month"] = 0
		# Each family's hungry days this month, for the value observer (E13 V0).
		if value_log != "":
			var month_short: Dictionary = state.get("month_short", {})
			for household: Household in town.households:
				if household.short_today:
					month_short[household.id] = int(month_short.get(household.id, 0)) + 1
			state["month_short"] = month_short
		if town.resources["food_shortage"] == true:
			state["short_days_this_month"] = int(state.get("short_days_this_month", 0)) + 1
			state["short_days"] = int(state["short_days"]) + 1
			if day < Calendar.DAYS_PER_YEAR:
				state["first_year_short_days"] = int(state["first_year_short_days"]) + 1
		if int(town.resources["tools"]) == 0 and town.buildings.any(func(b: Building) -> bool: return b.needs_maintenance()):
			state["tools_out_days"] = int(state["tools_out_days"]) + 1
		# Under a compact, who goes hungry, by the trade each family works (S7 report).
		if TownCompact.is_set(town):
			# Hunger while goods existed (S8): short beside the commons' food, or beside a family with food to spare.
			var commons_food: bool = TownLedger.get_community(town, "food") > 0
			var spare_food: bool = town.households.any(func(h: Household) -> bool: return TownCommons.get_spare_food(h) >= 1.0)
			for household: Household in town.households:
				if household.short_today:
					state["short_beside_commons"] = int(state.get("short_beside_commons", 0)) + (1 if commons_food else 0)
					state["short_beside_spare"] = int(state.get("short_beside_spare", 0)) + (1 if spare_food else 0)
			for household: Household in town.households:
				if household.short_today:
					var holding: Building = FamilyInitiative.get_holding(town, household)
					var trade: String = BuildingTiers.get_base_type(holding.type) if holding != null else "none"
					var by_trade: Dictionary = state.get("short_by_trade", {})
					by_trade[trade] = int(by_trade.get(trade, 0)) + 1
					state["short_by_trade"] = by_trade
		# Households gone without departing came to the end of their lives (old couples). Newcomers
		# turned away (TownPetitions.turn_away) leave no departure either, so they are left out
		# (POL1d: they had been counted as deaths, 171 of the closed player's 184).
		var ids: Array = town.households.map(func(h: Household) -> int: return h.id)
		var departed: int = int(town.resources.get("departed_households", 0))
		var turned_away: int = int(town.resources.get("turned_away_households", 0))
		var gone: int = (state["ids"] as Array).filter(func(id: int) -> bool: return not ids.has(id)).size()
		state["old_age"] = int(state["old_age"]) + maxi(0, gone - (departed - int(state["departed"])) - (turned_away - int(state["turned_away"])))
		if (town.has_meta("pol1f_cohesion") or town.has_meta("pol1f_read")):
			note_arrivals(town, state, ids)
			note_lifecycle(town, state, ids, departed, day)
		state["ids"] = ids
		state["departed"] = departed
		state["turned_away"] = turned_away
		# Player activity (Player Agency A): what the player is shown today, before the stand-in acts.
		if tools_gate or tools_line:
			observe_tools_petitions(town, state)
		if attention != null:
			attention.observe_day(town, day % Calendar.DAYS_PER_MONTH)
		if c2_watch:
			c2_observe(town, state)
		# Why families went hungry today (docs/HUNGRY_FAMILIES.md; reads only).
		HungerWatch.observe_day(town, day)
		# Chance alone: the same town, its luck dealt again from here (--meta=reroll), to judge other differences by.
		if day == 300 and town.has_meta("reroll"):
			town.founding_seed += 1
		act_as_player(town, day, policy, state)
		if realm != null:
			realm.advance(town, day, func(made: City) -> void:
				if metas.has("in_nation"):
					var crown: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
					crown.id = 0
					crown.name = "Realm"
					NationCoin.join(made, int(sister_site["seed"]), crown)
				Playstyles.set_the_world(made, int(sister_site["seed"])))
		if town.has_meta("borrows") and day % 7 == 0:
			borrow_when_short(town)
		if town.has_meta("leads_whole") and day % 30 == 0:
			lead_whole_world(town)
		# The stand-in's own planning (fences, storehouses) counts as the player's acts too.
		if policy == "steward" and int(player.player_actions) > int(state.get("stand_in_acts", 0)):
			for _act in range(int(player.player_actions) - int(state.get("stand_in_acts", 0))):
				note_act(state, "planning")
			state["stand_in_acts"] = int(player.player_actions)
		if policy == "steward" and town.trade.trades_made > int(state.get("trades_counted", 0)):
			for _trade in range(town.trade.trades_made - int(state.get("trades_counted", 0))):
				note_act(state, "trade")
			state["trades_counted"] = town.trade.trades_made
		if attention != null and day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
			var acts: int = int(state.get("player_acts", 0))
			var line: Dictionary = attention.end_month(town, playing_label, day / Calendar.DAYS_PER_MONTH, acts - int(state.get("acts_counted", 0)))
			line["acts_by_kind"] = (state.get("acts_by_kind_month", {}) as Dictionary).duplicate()
			var rule_counts: Dictionary = {}
			for key: String in town.petition_counts.keys():
				if key.ends_with(":policy"):
					rule_counts[key] = town.petition_counts[key]
			line["policy_counts"] = rule_counts
			state["acts_by_kind_month"] = {}
			state["acts_counted"] = acts
			AttentionObserver.append(attention_log.path_join(playing_label + ".jsonl"), line)
		if trace != null and day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
			var trace_line: Dictionary = trace.record(town, day / Calendar.DAYS_PER_MONTH, playing_label)
			if open1_trace != "":
				Open1Trace.append(open1_trace.path_join(playing_label + ".jsonl"), trace_line)
			if lead1_trace != "":
				var answers: Dictionary = {}
				for key: String in town.petition_counts.keys():
					var change: int = int(town.petition_counts[key]) - int(last_answers.get(key, 0))
					if change != 0:
						answers[key] = change
					last_answers[key] = int(town.petition_counts[key])
				trace_line["answers"] = answers
				trace_line["food_made_ratio"] = snappedf(food_made_ratio(town), 0.01)
				trace_line["tools_short"] = is_tools_cover_short(town, TOOLS_GATE_HOLD_MONTHS)
				trace_line["food_in_store"] = int(town.resources.get("food", 0))
				trace_line["food_days"] = snappedf(float(int(town.resources.get("food", 0))) / maxf(1.0, float(town.get_food_consumption_for_population(town.get_total_population()))), 0.1)
				Open1Trace.append(lead1_trace.path_join(playing_label + ".jsonl"), trace_line)
		for order: Dictionary in commissions:
			if day == int(order["day"]):
				var spot: Vector2i = choose_commission_site(town, str(order["type"]))
				var planned: bool = spot.x >= 0 and town.construction.request_building(str(order["type"]), spot, ConstructionProject.REQUESTED_BY_PLAYER) != null
				(state["commissioned"] as Array).append({"type": order["type"], "day": day, "planned": planned, "deposit_tiles": count_deposit(town, str(order["type"]), spot) if planned else 0})
		# The town as it stands each year, for tests/sim/town_bench.gd (--meta=keep_town).
		if town.has_meta("keep_town") and (day + 1) % Calendar.DAYS_PER_YEAR == 0:
			DirAccess.make_dir_recursive_absolute("user://bench")
			var kept: Dictionary = GameState.capture_city(town)
			kept["bench_metas"] = metas.duplicate()
			FileAccess.open("user://bench/%s_%s_%d_y%d.town" % [policy.replace("@", "-"), str(site["seed"]), start, (day + 1) / Calendar.DAYS_PER_YEAR], FileAccess.WRITE).store_var(kept)
		if every_year and (day + 1) % Calendar.DAYS_PER_YEAR == 0 and (day + 1) / Calendar.DAYS_PER_YEAR < years:
			measured[(day + 1) / Calendar.DAYS_PER_YEAR] = measure(town, state, false)
		elif day == SNAPSHOT_YEAR * Calendar.DAYS_PER_YEAR - 1 and years > SNAPSHOT_YEAR:
			measured[SNAPSHOT_YEAR] = measure(town, state, false)
		state["last_ms"] = Time.get_ticks_usec()
	var result: Dictionary = StandInPlayerScript.new().play(city, scenario, years * Calendar.DAYS_PER_YEAR)
	measured[years] = measure(city, state, bool(result["off_the_ground"]))
	return {"years": measured, "invariants": checker, "fingerprints": state["fingerprints"]}

# Whether a family keeps the town now, sending the best-regarded one that will have it if none does.
static func hand_over(city: City, state: Dictionary) -> bool:
	for charge: String in TownSteward.CHARGES:
		if city.has_meta("kept_" + charge):
			if not TownSteward.is_kept(city):
				var candidates: Array[Household] = TownSteward.get_candidates(city)
				# Leaders of opposed views, for comparison (--meta=leader_common, leader_family): the best regarded who hold it.
				for own: String in ["common", "family"]:
					if city.has_meta("leader_" + own):
						candidates.assign(TownRegard.get_ranked(city, city.households.size()).map(func(entry: Dictionary) -> Household: return entry["household"]).filter(func(h: Household) -> bool: return h.working_adults > 0 and TownSteward.get_view(h).get("own", "") == own))
				if not candidates.is_empty() and TownSteward.appoint(city, candidates[0], charge):
					note_act(state, "steward_sent")
			# Families asking for another keeper get it (--meta=hears_claims); otherwise the player says nothing, a refusal.
			elif city.has_meta("hears_claims") and KeeperClaims.accept(city):
				note_act(state, "claim_heard")
			return true
	return false

# What the contrasting players do (see the options), through the game's own controls only. Every act
# is counted in the town's measures.
static func act_as_player(city: City, day: int, policy: String, state: Dictionary) -> void:
	if Playstyles.is_style(policy):
		# After the first year the player gives the town into a family's keeping (--meta=kept_<charge>; R1, docs/REALM.md),
		# or just stops deciding (--meta=left_alone), to compare with going on.
		if day >= Calendar.DAYS_PER_YEAR and (city.has_meta("left_alone") or hand_over(city, state)):
			return
		if day % 7 == 0:
			Playstyles.act(city, day, Playstyles.get_style(policy, str(state["living"]), day), func(kind: String) -> void: note_act(state, kind))
		return
	match policy:
		"investment_first":
			if day == 0:
				city.influence.set_priority(CommunityPriority.INVESTMENT)
				note_act(state, "priority")
		"overprotect":
			if day == 7:
				var size: Vector2i = city.logistics.map_size()
				for y in range(0, size.y, TownWoodland.MAX_MARK_SIDE):
					for x in range(0, size.x, TownWoodland.MAX_MARK_SIDE):
						var from: Vector2i = Vector2i(x, y)
						var to: Vector2i = (from + Vector2i.ONE * (TownWoodland.MAX_MARK_SIDE - 1)).min(size - Vector2i.ONE)
						if not city.woodland.get_wooded_in_block(from, to).all(func(t: Vector2i) -> bool: return city.woodland.is_protected(t)):
							city.woodland.protect_block(from, to)
				note_act(state, "keep_woods")
		"attentive":
			if day % 7 != 0:
				return
			var titles: Array[String] = []
			for card: Dictionary in SidebarOverviewPage.get_attention(city):
				titles.append(str(card["title"]))
			var food_short: bool = titles.any(func(t: String) -> bool: return t.begins_with("Food") or t.contains("less food"))
			var tools_short: bool = titles.any(func(t: String) -> bool: return t.begins_with("Tools")) and FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS) == 0
			var wood_short: bool = titles.any(func(t: String) -> bool: return t.begins_with("Wood") or t == "Timber is running out" or t == SidebarOverviewPage.FUEL_COLD_TITLE or t == SidebarOverviewPage.FUEL_SHORT_TITLE)
			for want: Array in [[food_short, TownInfluence.ACTIVITY_FOOD], [tools_short, TownInfluence.ACTIVITY_TOOLS], [wood_short, TownInfluence.ACTIVITY_WOOD]]:
				if bool(want[0]) and not FocusedAppeal.is_active(city, str(want[1])):
					FocusedAppeal.make(city, str(want[1]))
					note_act(state, "appeal_" + str(want[1]))
		"leader":
			# The community's asks played well (docs/PLAYER_AUTHORITY_INVESTIGATION.md): weekly, what a
			# leader adds to the gathering is foresight, size and the choice of good, and home land.
			if day % 7 != 0:
				return
			leader_asks(city, state)
			steward_homes(city, state)
		"relief":
			# E4 (docs/PLAYER_AUTHORITY_INVESTIGATION.md): the leader, with relief work on and a
			# storehouse planned once the first two months are past, so the commons has work to pay for.
			if day % 7 != 0:
				return
			if not city.commons_relief:
				TownCommons.set_relief(city, true)
				note_act(state, "relief")
			leader_asks(city, state)
			steward_homes(city, state)
			if day >= 60 and not city.buildings.any(func(b: Building) -> bool: return b.type == Building.BUILDING_STOREHOUSE) and not city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.building_type == Building.BUILDING_STOREHOUSE):
				var spot: Vector2i = choose_commission_site(city, Building.BUILDING_STOREHOUSE)
				if spot.x >= 0 and city.construction.request_building(Building.BUILDING_STOREHOUSE, spot, ConstructionProject.REQUESTED_BY_PLAYER) != null:
					note_act(state, "storehouse")
		"overask":
			# The misuse: the largest food ask, kept standing all game.
			if day % 7 != 0:
				return
			var food: String = TownInfluence.ACTIVITY_FOOD
			if not FocusedAppeal.is_active(city, food) or not FocusedAppeal.is_by_player(city.influence.appeals[food]):
				FocusedAppeal.withdraw(city, food)
				FocusedAppeal.make(city, food, FocusedAppeal.MAX_WANTED)
				note_act(state, "overask")
			elif FocusedAppeal.get_remaining(city, food) < FocusedAppeal.MAX_WANTED and FocusedAppeal.ask_more(city, food):
				note_act(state, "overask")
		"led":
			if day % 7 != 0:
				return
			act_as_player(city, day, "attentive", state)
			steward_homes(city, state)
			for household: Household in city.households:
				var holding: Building = FamilyInitiative.get_holding(city, household)
				if holding != null and BuildingTiers.get_base_type(holding.type) == "toolmaker" and not household.kept_at_work:
					KeptAtWork.set_kept(household, true)
					note_act(state, "keep_at_work")
		"generous", "strict", "wise":
			if day % 7 == 0:
				answer_petitions(city, state, policy)
		"led_wise":
			if day % 7 != 0:
				return
			act_as_player(city, day, "led", state)
			answer_petitions(city, state, "wise")
			answer_call(city, state)
			send_wagons(city, state)
			mind_the_woods(city, state)
		"policy", "policy_only", "careless_policy", "policy_open", "policy_closed", "policy_selective", "policy_skills", "policy_mixed", "policy_sensible", "policy_sensible_reads_tools", "policy_relief_only", "policy_newcomers_only":
			if day % 7 != 0:
				return
			if policy == "policy_relief_only" or policy == "policy_newcomers_only":
				# LEAD6 partial leaders: one kind of petition answered as the sensible player does, the rest and the
				# council left alone (no by-laws beyond relief's, no hall, no release changes).
				if policy == "policy_relief_only":
					set_policies(city, state, policy)
				answer_petitions(city, state, policy.trim_prefix("policy_"))
				return
			set_policies(city, state, policy)
			if policy == "policy":
				for kind: String in TownPolicies.get_kinds():
					if str(city.policies.get(kind, {}).get("review", "")) != "" and TownPolicies.change(city, {"kind": kind, "change": "step", "steps": 1}):
						note_act(state, "policy_tightened")
			# After the wise player's review loop, which would otherwise clear the gate's suspension.
			if tools_gate and (policy == "policy" or policy == "policy_open"):
				state["tools_gate"] = true
				apply_tools_gate(city, state)
			if policy == "policy" or policy == "policy_open":
				answer_petitions(city, state, "wise")
			elif policy == "policy_closed":
				answer_petitions(city, state, "closed")
			elif is_by_hand_welcomer(policy):
				answer_petitions(city, state, policy.trim_prefix("policy_"))
		"homes":
			# One lever on its own (Player Agency B): the attentive player, who also sets aside land for
			# homes when room runs short.
			if day % 7 != 0:
				return
			act_as_player(city, day, "attentive", state)
			steward_homes(city, state)
		"steward":
			# Player Agency B's informed baseline: the attentive player's appeals, and every existing lever
			# a skilled player would reach for, weekly, through the game's own controls only.
			if day % 7 != 0:
				return
			act_as_player(city, day, "attentive", state)
			# Ablations (comparison only): metas steward_no_link, _no_plan, _no_till, _no_commission.
			if not city.has_meta("steward_no_link"):
				steward_trade(city, state)
			if not city.has_meta("steward_no_commission"):
				steward_commission(city, state)
			if not city.has_meta("steward_no_till"):
				steward_till(city, state)
			if not city.has_meta("steward_no_homes"):
				steward_homes(city, state)

# Petitions and the council (TownPetitions), answered by a generous, strict or wise player, through
# the same answers the sidebar's cards offer. Every answer counts as an act.
# heeds_table (a meta): newcomers are welcomed and homes built for them only while the town grows what it eats,
# and food is asked for in any season it doesn't.
# The town's woods (CommonWoods), with a meta: woods_coppice or woods_plant sets that rule when the card
# first warns; breakers are talked to if they'd listen and fined if not. With woods_lax they are let pass.
static func mind_the_woods(city: City, state: Dictionary) -> void:
	if not city.has_meta("woods_coppice") and not city.has_meta("woods_plant"):
		return
	if city.common_woods.has("caught"):
		var breaker: Household = city.get_household_by_id(int(city.common_woods["caught"]["family"]))
		CommonWoods.answer(city, CommonWoods.PASS if breaker == null or city.has_meta("woods_lax") else (CommonWoods.TALK if CommonWoods.will_listen(breaker) else CommonWoods.FINE))
		note_act(state, "woods_answer")
	if CommonWoods.get_rule(city) == CommonWoods.FREE and not CommonWoods.get_cards(city).is_empty():
		CommonWoods.set_rule(city, CommonWoods.PLANT if city.has_meta("woods_plant") else CommonWoods.COPPICE)
		note_act(state, "woods_rule")

# The wagon train, with a meta: wagons sends what the Overview proposes with the family that trusts the
# leaders most; wagons_rash with whoever distrusts them most.
static func send_wagons(city: City, state: Dictionary) -> void:
	if not city.has_meta("wagons") and not city.has_meta("wagons_rash"):
		return
	var idea: Dictionary = WagonTrain.get_suggestion(city)
	if idea.is_empty():
		return
	var leaders: Array[Household] = WagonTrain.get_candidates(city)
	if city.has_meta("wagons_rash"):
		leaders = city.households.filter(func(h: Household) -> bool: return WagonTrain.can_go(city, h))
		leaders.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id if a.trust == b.trust else a.trust < b.trust)
	if not leaders.is_empty() and WagonTrain.send(city, str(idea["give"]), str(idea["get"]), int(idea["wagons"]), leaders[0].id):
		note_act(state, "wagons_for_" + str(idea["get"]))

# A call on the families' stores (CommonCall), with a meta: calls_ask, calls_buy and calls_levy always
# answer the one way; calls_judged pays from full stores, else asks while enough would give, and levies at
# most once a year. Food can't be bought with food: food_ask and food_levy say how a call for it is answered,
# whatever the others do; without them a player that only buys leaves a hungry town to itself.
static func answer_call(city: City, state: Dictionary) -> void:
	var good: String = CommonCall.find(city)
	if good == "":
		return
	var how: String = ""
	for option: String in CommonCall.HOWS:
		if city.has_meta("calls_" + option):
			how = option
	if city.has_meta("calls_judged"):
		var enough: int = mini(CommonCall.get_want(city, good), 30)
		how = CommonCall.BUY
		if int(CommonCall.get_forecast(city, good, how)["units"]) < enough:
			how = CommonCall.ASK
		if int(CommonCall.get_forecast(city, good, how)["units"]) < enough and CommonCall.count_calls(city, CommonCall.LEVY) == 0:
			how = CommonCall.LEVY
	for option: String in [CommonCall.ASK, CommonCall.LEVY]:
		if good == "food" and city.has_meta("food_" + option):
			how = option
	if how != "" and CommonCall.answer(city, good, how) > 0:
		note_act(state, "call_" + how)

static func answer_petitions(city: City, state: Dictionary, how: String) -> void:
	for record: Dictionary in city.petitions.duplicate():
		var kind: String = str(record["kind"])
		var answers: Array = TownPetitions.ANSWERS[kind]
		var choice: String = answers[0] if how == "generous" else answers[1]
		if how == "relief_only" or how == "newcomers_only":
			# LEAD6: only the one kind is answered, as the sensible player answers it; the others stay open and lapse.
			if kind != (TownPetitions.RELIEF if how == "relief_only" else TownPetitions.NEWCOMER):
				continue
			choice = choose_wisely(city, record) if kind == TownPetitions.RELIEF else (TownPetitions.WELCOME if sensible_newcomer_ok(city) else TownPetitions.TURN_AWAY)
		elif how == "wise":
			choice = choose_wisely(city, record, bool(state.get("tools_gate", false)))
		elif how == "closed":
			# The closed town (POL1b's policy_closed): no newcomer stays and no home is built for settlers;
			# everything else as the wise player answers.
			choice = answers[1] if kind == TownPetitions.NEWCOMER or kind == TownPetitions.SETTLER else choose_wisely(city, record)
		elif is_by_hand_welcomer("policy_" + how):
			# POL1d/POL1f stand-ins: newcomers by their own test, settlers' homes refused, the rest as the wise player answers.
			# (Until POL1f S3 this branch was missing: policy_selective turned every petition away, newcomers included.)
			if kind == TownPetitions.NEWCOMER:
				if how.begins_with("sensible"):
					choice = TownPetitions.WELCOME if sensible_newcomer_ok(city) else TownPetitions.TURN_AWAY
				else:
					choice = TownPetitions.WELCOME if newcomer_welcome(city, record, how) else TownPetitions.TURN_AWAY
			elif kind == TownPetitions.SETTLER:
				choice = answers[0] if how.begins_with("sensible") and sensible_home_ok(city) else answers[1]
			elif kind == TownPetitions.CALLING and how == "sensible_reads_tools":
				choice = sensible_calling(city, record)
			else:
				choice = choose_wisely(city, record)
		if kind == TownPetitions.NEWCOMER and (city.has_meta("pol1f_cohesion") or city.has_meta("pol1f_read")):
			note_decision(city, state, record, choice)
		if TownPetitions.answer(city, int(record["id"]), choice):
			note_act(state, "petition_%s_%s" % [kind, choice])
	if not TownPetitions.is_council_open(city) or how == "relief_only" or how == "newcomers_only":
		return
	if how == "wise" or how == "closed" or is_by_hand_welcomer("policy_" + how):
		# Stores held back for winter at the autumn council, released at the spring one (comparison:
		# --meta=wise_keeps_release leaves the release alone).
		if TownCompact.is_set(city) and not city.has_meta("wise_keeps_release"):
			var target: float = 0.7 if city.council_season == 2 else (1.0 if city.council_season == 0 else TownRelease.get_release(city))
			var steps: int = int(round((target - TownRelease.get_release(city)) / EconomyBalance.RELEASE_STEP))
			if steps != 0:
				TownRelease.change_release(city, steps)
				note_act(state, "council_release")
		for wisdom: String in [GuidingWisdom.ENDURE, GuidingWisdom.RESPECT]:
			if GuidingWisdom.can_choose(city, wisdom) and not GuidingWisdom.is_active(city, wisdom) and GuidingWisdom.choose(city, wisdom):
				note_act(state, "council_wisdom")
				break
		# C2a (meta c2_commissions): the wise player commissions a storehouse at the council; the strict
		# one never does.
		if how == "wise" and wise_commission(city, state):
			note_act(state, "council_commission")
	TownPetitions.close_council(city)
	note_act(state, "council")

# A storehouse among the homes (anywhere, if the homes hold no clear ground), once the town has none
# standing, planned or commissioned (docs/COMMISSIONING_BRIEF.md, Measures).
static func wise_commission(city: City, state: Dictionary = {}) -> bool:
	# C2a measure (chore/c2a-measure): --meta=c2_player_places is the off arm's player-placed baseline: at the
	# same council, on the same condition, the wise player places the storehouse by hand (the valid tile nearest
	# the stockpile, choose_commission_site) instead of commissioning it. Without the meta, off places nothing.
	var direct: bool = city.has_meta(PLAYER_PLACES_META) and not TownCommissions.is_on(city)
	if not direct and (not TownCommissions.is_on(city) or TownCommissions.count_open(city) > 0):
		return false
	var storehouse: String = Building.BUILDING_STOREHOUSE
	if city.buildings.any(func(b: Building) -> bool: return b.type == storehouse) or city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.building_type == storehouse):
		return false
	# The sites as the town stands, not the Planning page's memo (which can lag a change it doesn't key on).
	var area: String = TownCommissions.HOMES if not TownCommissions.get_sites(city, storehouse, TownCommissions.get_area(city, TownCommissions.HOMES)).is_empty() else TownCommissions.ANYWHERE
	if c2_watch and not state.has("c2_decided"):
		state["c2_decided"] = true
		c2_note_decision(city, state, storehouse, area)
	if direct:
		var spot: Vector2i = choose_commission_site(city, storehouse)
		return spot.x >= 0 and city.construction.request_building(storehouse, spot, ConstructionProject.REQUESTED_BY_PLAYER) != null
	return not TownCommissions.commission(city, storehouse, area).is_empty()

# --- C2a measure (chore/c2a-measure): read-only records, only with c2_watch -------------------------------

# At the moment the player acts, the two sites the town could have had, with the same town state: the one a
# family would choose (TownCommissions.choose_site) and the one the player-placed baseline picks, each with the
# walks its site makes, and what each search cost.
static func c2_note_decision(city: City, state: Dictionary, work: String, area_id: String) -> void:
	var context: Dictionary = TownCommissions.get_context(city, work)
	var area: PackedByteArray = TownCommissions.get_area(city, area_id)
	var started: int = Time.get_ticks_usec()
	var family: Dictionary = TownCommissions.choose_site(city, work, area, area_id)
	var family_us: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var hand: Vector2i = choose_commission_site(city, work)
	var hand_us: int = Time.get_ticks_usec() - started
	var area_tiles: int = 0
	for byte: int in area:
		area_tiles += byte
	var c2: Dictionary = state.get("c2", {})
	c2["decision"] = {
		"day": city.construction.day, "area": area_id, "area_tiles": area_tiles,
		"clear_sites": TownCommissions.get_sites(city, work, area).size(),
		"family": c2_site_metrics(city, family["tile"], context), "family_note": str(family["note"]), "family_obstacle": str(family["obstacle"]), "family_us": family_us,
		"hand": c2_site_metrics(city, hand, context), "hand_us": hand_us,
		"same_tile": (family["tile"] as Vector2i) == hand,
		"homes": (context["homes"] as Array).size(), "workplaces": (context["workplaces"] as Array).size(),
	}
	state["c2"] = c2

# What a storehouse at `tile` makes of the walks, in tiles: the stockpile, the loads the workplaces carry (their
# store now against this one), the plain mean distance to workplaces and to homes, and TownCommissions' own terms.
static func c2_site_metrics(city: City, tile: Vector2i, context: Dictionary) -> Dictionary:
	if tile.x < 0:
		return {}
	var here: Vector2 = Vector2(TownLogistics.center_tile(tile, context["size"]))
	var trips: float = 0.0
	var before: float = 0.0
	var after: float = 0.0
	var to_workplaces: float = 0.0
	for workplace: Dictionary in context["workplaces"]:
		var distance: float = here.distance_to(Vector2(workplace["tile"]))
		trips += float(workplace["trips"])
		before += float(workplace["trips"]) * float(workplace["now"])
		after += float(workplace["trips"]) * minf(float(workplace["now"]), distance)
		to_workplaces += distance
	var to_homes: float = 0.0
	for home: Vector2i in context["homes"]:
		to_homes += here.distance_to(Vector2(home))
	var workplace_count: int = (context["workplaces"] as Array).size()
	var home_count: int = (context["homes"] as Array).size()
	var haul: Dictionary = TownCommissions.get_haul_saved(tile, context)
	return {
		"tile": [tile.x, tile.y],
		"to_stockpile": snappedf(here.distance_to(Vector2(context["heart"])), 0.1),
		"carry_walk_before": snappedf(before / maxf(0.001, trips), 0.01),
		"carry_walk_after": snappedf(after / maxf(0.001, trips), 0.01),
		"to_workplaces_mean": snappedf(to_workplaces / maxf(1.0, workplace_count), 0.01),
		"to_homes_mean": snappedf(to_homes / maxf(1.0, home_count), 0.01),
		"homes_near": TownCommissions.count_homes_near(tile, context),
		"haul_saved": snappedf(float(haul["tiles"]), 0.1), "haul_workplaces": int(haul["count"]),
		"fertile": TownCommissions.is_on_farmland(city, tile, context["size"]),
		"road": TownCommissions.has_road_at_door(city, tile, context["size"]),
	}

# Daily: each storehouse project, from the day it is first seen to the day it stands: who asked, what it took,
# who built it, and the builders' trust before and after.
static func c2_observe(town: City, state: Dictionary) -> void:
	var c2: Dictionary = state.get("c2", {})
	var tracked: Dictionary = c2.get("projects", {})
	var storehouse: String = Building.BUILDING_STOREHOUSE
	var live: Dictionary = {}
	for project: ConstructionProject in town.construction.projects:
		if project.building_type != storehouse or project.kind != ConstructionProject.KIND_BUILDING:
			continue
		var key: String = str(project.id)
		live[key] = true
		if not tracked.has(key):
			var trust: Dictionary = {}
			for household: Household in town.households:
				trust[str(household.id)] = c2_trust_of(household)
			tracked[key] = {"id": project.id, "tile": [project.tile.x, project.tile.y], "created_day": project.created_day, "requested_by": project.requested_by,
				"commission_id": project.commission_id, "requester": project.requester_household_id, "material": project.material, "cost": project.materials_needed.duplicate(),
				"work_required": project.work_required, "site_note": project.site_note, "crew": [], "trust_before": trust, "state": "open",
				"supplying_days": 0, "building_days": 0, "idle_days": 0, "blocked": {}}
		var entry: Dictionary = tracked[key]
		var workers: Array = []
		workers.append_array(project.crew_household_ids)
		workers.append_array(town.social.communal_contributors.get(key, []))
		for id in workers:
			if not (entry["crew"] as Array).has(int(id)):
				(entry["crew"] as Array).append(int(id))
		if project.crew_household_ids.is_empty():
			entry["idle_days"] = int(entry["idle_days"]) + 1
		else:
			entry["building_days"] = int(entry["building_days"]) + 1
		if project.get_stage() == ConstructionProject.STAGE_SUPPLYING:
			entry["supplying_days"] = int(entry["supplying_days"]) + 1
		if project.blocked_reason != "":
			var blocked: Dictionary = entry["blocked"]
			blocked[project.blocked_reason] = int(blocked.get(project.blocked_reason, 0)) + 1
	for key: String in tracked.keys():
		var entry: Dictionary = tracked[key]
		if entry["state"] != "open" or live.has(key):
			continue
		var tile: Vector2i = Vector2i(int(entry["tile"][0]), int(entry["tile"][1]))
		var stands: bool = town.buildings.any(func(b: Building) -> bool: return b.type == storehouse and b.tile == tile)
		entry["state"] = "done" if stands else "cancelled"
		entry["done_day"] = town.construction.day
		if not stands:
			continue
		# Trust at the day it stood (TownSocial.on_project_finished has just run), builders against the rest.
		var builders: Array = []
		var others: Array = []
		var together: int = 0
		for household: Household in town.households:
			var before: float = float((entry["trust_before"] as Dictionary).get(str(household.id), c2_trust_of(household)))
			(builders if (entry["crew"] as Array).has(household.id) else others).append(c2_trust_of(household) - before)
			together += 1 if household.memories.any(func(m: Dictionary) -> bool: return str(m["kind"]) == "built_together") else 0
		entry["builders_trust_change"] = snappedf(mean_of(builders), 0.001)
		entry["builders"] = builders.size()
		entry["others_trust_change"] = snappedf(mean_of(others), 0.001)
		entry["built_together_homes"] = together
		var requester: Household = town.get_household_by_id(int(entry["requester"]))
		if requester != null:
			entry["requester_trust_change"] = snappedf(c2_trust_of(requester) - float((entry["trust_before"] as Dictionary).get(str(requester.id), c2_trust_of(requester))), 0.001)
			entry["requester_standing"] = snappedf(float(requester.standing) + requester.standing_progress, 0.01)
			entry["requester_civic_acts"] = requester.civic_acts
	c2["projects"] = tracked
	state["c2"] = c2

# Trust is a level (-3 to 3) and the progress toward the next one; together they move by the deed's size.
static func c2_trust_of(household: Household) -> float:
	return float(household.trust) + household.trust_progress

static func mean_of(values: Array) -> float:
	var total: float = 0.0
	for value in values:
		total += float(value)
	return total / maxf(1.0, values.size())

# What the TOWN line carries with c2_watch: the decision's two sites, each storehouse project's life, the
# commissions' states, and the town's food lost to spoiling.
func c2_report(city: City, state: Dictionary) -> Dictionary:
	var c2: Dictionary = (state.get("c2", {}) as Dictionary).duplicate(true)
	var records: Array = []
	for record: Dictionary in city.commissions:
		records.append({"id": int(record["id"]), "state": str(record["state"]), "area": str(record["area"]), "day": int(record["day"]), "tried_day": int(record["tried_day"]), "sited_day": int(record["sited_day"]),
			"closed_day": int(record["closed_day"]), "obstacle": str(record["obstacle"]), "helpers": (record["helpers"] as Array).size(), "siter": int(record["siter"]), "source": str(record["source"])})
	c2["commissions"] = records
	c2["storehouses_standing"] = city.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_STOREHOUSE).size()
	c2["food_spoiled"] = city.food_spoiled
	var together: int = 0
	for household: Household in city.households:
		together += 1 if household.memories.any(func(m: Dictionary) -> bool: return str(m["kind"]) == "built_together") else 0
	c2["built_together_homes_now"] = together
	return c2

# The policy stand-ins' rules (POL1a), set once each kind unlocks: the wise player's (its newcomer,
# homes and relief days, the rules' starting days), the careless one's (welcome and give at 0 days),
# the open one's (welcome at 0 days, homes at 30) or the closed one's (relief only; it answers
# newcomers and settlers by hand). From Village (POL1b), once: a meeting hall, and the by-laws.
static func set_policies(city: City, state: Dictionary, policy: String) -> void:
	for kind: String in TownPolicies.KINDS[TownPolicies.HAMLET]:
		if TownPolicies.get_state(city, kind) != TownPolicies.OFF:
			continue
		if policy == "careless_policy" and kind == TownPetitions.SETTLER:
			continue
		if (policy == "policy_closed" or policy == "policy_relief_only" or is_by_hand_welcomer(policy)) and kind != TownPetitions.RELIEF:
			continue
		if not TownPolicies.change(city, {"kind": kind, "change": "set"}):
			continue
		note_act(state, "policy_set")
		if policy == "careless_policy" or (policy == "policy_open" and kind == TownPetitions.NEWCOMER):
			TownPolicies.change(city, {"kind": kind, "change": "step", "steps": -EconomyBalance.POLICY_DAY_STEPS.size()})
		elif policy == "policy_open" and kind == TownPetitions.SETTLER:
			TownPolicies.change(city, {"kind": kind, "change": "step", "steps": -1})
	if policy == "careless_policy" or policy == "policy_relief_only" or not TownPolicies.is_unlocked(city, TownPolicies.VILLAGE):
		return
	build_meeting_hall(city, state)
	if bool(state.get("village_rules", false)):
		return
	state["village_rules"] = true
	if is_by_hand_welcomer(policy):
		return  # newcomers stay by hand at every size (no by-law)
	if policy == "policy_closed":
		TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"})
		TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "add", "reading": TownPolicies.QUOTA})
		TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "step", "reading": TownPolicies.QUOTA, "steps": -EconomyBalance.POLICY_QUOTA_STEPS.size()})
		TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "otherwise", "to": TownPetitions.TURN_AWAY})
		note_act(state, "bylaw_set")
		return
	for kind: String in [TownPetitions.WORK, TownPetitions.CALLING]:
		if TownPolicies.change(city, {"kind": kind, "change": "set"}):
			note_act(state, "bylaw_set")
	for reading: String in ["after", "covered"]:
		TownPolicies.change(city, {"kind": TownPetitions.CALLING, "change": "add", "reading": reading})
	if policy != "policy_open":
		for kind: String in [TownPetitions.NEWCOMER, TownPetitions.SETTLER]:
			if TownPolicies.change(city, {"kind": kind, "change": "add", "reading": "leaving"}):
				note_act(state, "bylaw_set")

# TOOLW's stand-in (--tools-gate): weekly, the growth rules wait while the tools cover is short, through
# the game's own controls. Hamlet (or no tools_outlook meta): the newcomer and settler rules are
# suspended below TOOLS_GATE_HOLD_MONTHS of cover with a negative balance and resumed at
# TOOLS_GATE_RESUME_MONTHS or more (or a balance that keeps up). Village with tools_outlook: the "tools"
# reading is added to those by-laws instead, at the nearest step to the hold line (24; the reading's
# steps are 6/12/24/36). By hand, choose_wisely holds them under the same cover. Work petitions for tools
# are backed through answer_petitions. Not called for any other stand-in.
const TOOLS_GATE_HOLD_MONTHS: float = 18.0
const TOOLS_GATE_RESUME_MONTHS: float = 24.0

static func is_tools_cover_short(city: City, months: float) -> bool:
	return ToolOutlook.is_short(ToolOutlook.read(city), months)

static func apply_tools_gate(city: City, state: Dictionary) -> void:
	var kinds: Array[String] = [TownPetitions.NEWCOMER, TownPetitions.SETTLER]
	if ToolOutlook.is_on(city) and TownPolicies.is_unlocked(city, TownPolicies.VILLAGE) and TownPolicies.has_meeting_hall(city):
		# Retried each week until each rule has it (a rule may not exist yet, or the add may fail once).
		for kind: String in kinds:
			if bool(state.get("tools_reading_" + kind, false)) or not city.policies.has(kind):
				continue
			if (city.policies[kind]["conditions"] as Dictionary).has("tools") or TownPolicies.change(city, {"kind": kind, "change": "add", "reading": "tools"}):
				if TownPolicies.get_value(city, kind, "tools") == EconomyBalance.TOOL_OUTLOOK_READING_DEFAULT:
					TownPolicies.change(city, {"kind": kind, "change": "step", "reading": "tools", "steps": 1})
				state["tools_reading_" + kind] = true
				note_act(state, "tools_reading")
		# Rules the Hamlet phase suspended go back to work, now that the reading holds them.
		if bool(state.get("tools_held", false)):
			state["tools_held"] = false
			for kind: String in kinds:
				if city.policies.has(kind) and bool(city.policies[kind].get("suspended", false)) and TownPolicies.change(city, {"kind": kind, "change": "resume"}):
					note_act(state, "tools_resume")
		return
	var held: bool = bool(state.get("tools_held", false))
	if not held and is_tools_cover_short(city, TOOLS_GATE_HOLD_MONTHS):
		state["tools_held"] = true
		for kind: String in kinds:
			if city.policies.has(kind) and TownPolicies.change(city, {"kind": kind, "change": "suspend"}):
				note_act(state, "tools_hold")
	elif held and not is_tools_cover_short(city, TOOLS_GATE_RESUME_MONTHS):
		state["tools_held"] = false
		for kind: String in kinds:
			if city.policies.has(kind) and TownPolicies.change(city, {"kind": kind, "change": "resume"}):
				note_act(state, "tools_resume")

# What the tools work petitions did (TOOLW), from the town's own records: brought (a tools work petition
# opened, or a by-law answered one the day it was found: policy_log entries answered by rule), backed
# (a family now backed in tools, by hand or by rule) and taken up (petition_counts "work:taken_up" rising
# while a family was backed in tools; the count is the game's own, made when the backing ends in work).
static func observe_tools_petitions(city: City, state: Dictionary) -> void:
	var seen: Dictionary = state.get("tools_petitions_seen", {})
	var counts: Dictionary = state.get("tools_petitions", {"brought": 0, "backed": 0, "taken_up": 0})
	for record: Dictionary in city.petitions:
		if str(record["kind"]) == TownPetitions.WORK and str(record.get("activity", "")) == TownInfluence.ACTIVITY_TOOLS and not seen.has("p%d" % int(record["id"])):
			seen["p%d" % int(record["id"])] = true
			counts["brought"] = int(counts["brought"]) + 1
	for entry: Dictionary in city.policy_log:
		if str(entry["kind"]) == TownPetitions.WORK and str(entry["by"]) == TownPolicies.BY_RULE and str(entry.get("detail", "")) == TownInfluence.ACTIVITY_TOOLS:
			var key: String = "l%d:%d" % [int(entry["day"]), int(entry["household"])]
			if not seen.has(key):
				seen[key] = true
				counts["brought"] = int(counts["brought"]) + 1
	var backed_now: int = 0
	for household: Household in city.households:
		if household.backed_activity != TownInfluence.ACTIVITY_TOOLS:
			continue
		backed_now += 1
		var backing: String = "b%d:%d" % [household.id, household.backed_until]
		if not seen.has(backing):
			seen[backing] = true
			counts["backed"] = int(counts["backed"]) + 1
	var taken_up: int = int(city.petition_counts.get("work:taken_up", 0))
	var was_backed: int = int(state.get("tools_backed_before", 0))
	if taken_up > int(state.get("tools_taken_up_before", 0)):
		counts["taken_up"] = int(counts["taken_up"]) + mini(taken_up - int(state.get("tools_taken_up_before", 0)), was_backed)
	state["tools_taken_up_before"] = taken_up
	state["tools_backed_before"] = backed_now
	state["tools_petitions_seen"] = seen
	state["tools_petitions"] = counts

# A meeting hall (POL1b) once the village's by-laws unlock, where one can stand, if the town has none
# and none is being built.
static func build_meeting_hall(city: City, state: Dictionary) -> void:
	if TownPolicies.has_meeting_hall(city) or city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.building_type == Building.BUILDING_MEETING_HALL):
		return
	var spot: Vector2i = choose_commission_site(city, Building.BUILDING_MEETING_HALL)
	if spot.x >= 0 and city.construction.request_building(Building.BUILDING_MEETING_HALL, spot, ConstructionProject.REQUESTED_BY_PLAYER) != null:
		note_act(state, "meeting_hall")

# The community's food holds 30 days (the wise player's reading of the store).
static func food_holds_30_days(city: City) -> bool:
	var eating: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	return float(TownLedger.get_community(city, "food")) / eating >= 30.0

# The stand-ins that welcome by hand at every size (POL1d selective; POL1f S3 skills and mixed).
static func is_by_hand_welcomer(policy: String) -> bool:
	return policy == "policy_selective" or policy == "policy_skills" or policy == "policy_mixed" or policy == "policy_sensible" or policy == "policy_sensible_reads_tools"

# LEAD2's policy_sensible (docs/sprint/results/LEAD2_measure.md): the player LEAD1 asked for. Unanswered, the game
# welcomes every newcomer and builds no home (the housing brake), so this player says yes to growth only while
# the town can carry it, and answers by what it reads, not by a values test:
#   newcomer: welcome while the food the town's workers make covers what it eats (making / eating >= 1.0) and the
#             tools cover holds (ToolOutlook: not short under TOOLS_GATE_HOLD_MONTHS); else turn away. No values test.
#   settler:  build the home only while food made covers 1.2 times what is eaten and the tools balance is not
#             negative (the town makes as many tools as its workplaces use).
#   work:     back it (as wise does): a tools or farm worker backed when the town asks for one.
#   relief, calling, council: as the wise player answers.
const SENSIBLE_NEWCOMER_FOOD_RATIO: float = 1.0
const SENSIBLE_HOME_FOOD_RATIO: float = 1.2

static func food_made_ratio(city: City) -> float:
	var eating: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	return FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_FOOD) / eating

# LEAD3's policy_sensible_reads_tools: as policy_sensible, but a calling is granted only as the wise player grants
# it (food) and while the card's tools line (--meta=calling_tools_cost) says the tools would last at least
# TOOLS_GATE_HOLD_MONTHS after the new work (or the toolmakers keep up) and food made still covers eating.
static func sensible_calling(city: City, record: Dictionary) -> String:
	if choose_wisely(city, record) != TownPetitions.BUILD_IT:
		return TownPetitions.NOT_NOW
	var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
	if not cost.has("tools_months"):
		return TownPetitions.NOT_NOW  # the card has no tools line: a player who reads it would not guess
	var tools_ok: bool = bool(cost["tools_keeps_up"]) or float(cost["tools_months"]) >= TOOLS_GATE_HOLD_MONTHS
	# LEAD3 post-hoc variant (--meta=sensible_tools_strict): a standing deficit is a drain whatever the store reads
	# today, so grant only work after which the toolmakers still keep up.
	if city.has_meta("sensible_tools_strict"):
		tools_ok = bool(cost["tools_keeps_up"])
	return TownPetitions.BUILD_IT if tools_ok and food_made_ratio(city) >= SENSIBLE_NEWCOMER_FOOD_RATIO else TownPetitions.NOT_NOW

static func sensible_newcomer_ok(city: City) -> bool:
	return food_made_ratio(city) >= SENSIBLE_NEWCOMER_FOOD_RATIO and not is_tools_cover_short(city, TOOLS_GATE_HOLD_MONTHS)

static func sensible_home_ok(city: City) -> bool:
	return food_made_ratio(city) >= SENSIBLE_HOME_FOOD_RATIO and float(ToolOutlook.read(city)["balance"]) >= 0.0

# A clashing value (TownSocial.get_ways) the family holds as a conviction (strength 2+, as the S1 pair
# clashes: SocialDecisions.CLASH_PAIR_STRENGTH), not a preference.
static func count_strong_clashes(household: Household, ways: Dictionary) -> int:
	var strong: int = 0
	for value_id: String in ways["clashing"]:
		if HouseholdCharacter.get_strength(household, value_id) >= SocialDecisions.CLASH_PAIR_STRENGTH:
			strong += 1
	return strong

static func newcomer_brings(city: City, household: Household) -> bool:
	return not TownPetitions.get_brings(city, household, FamilyInitiative.get_holding(city, household)).is_empty()

# POL1f S3: the three by-hand welcomers' tests, one place.
#   selective: shares the town's commonest values (above).
#   skills:    brings a trade the town lacks while food holds 30 days; otherwise as selective.
#   mixed:     brings a needed trade with at most one strong clash, OR as selective, while food holds 30 days.
# The brief's literal skills and mixed (brings OR shares) decide identically, so mixed carries the
# brief's section 5 clash cap to be a different player.
static func newcomer_welcome(city: City, record: Dictionary, how: String) -> bool:
	var household: Household = city.get_household_by_id(int(record["household"]))
	if household == null:
		return false
	if how == "selective":
		return newcomer_shares_ways(city, record)
	if not food_holds_30_days(city):
		return false
	var brings: bool = newcomer_brings(city, household)
	if how == "skills":
		return brings or newcomer_shares_ways(city, record)
	if brings and count_strong_clashes(household, TownSocial.get_ways(city, household)) <= 1:
		return true
	return newcomer_shares_ways(city, record)

# POL1d: a newcomer shares the town's ways when it holds at least two of the town's three most common
# values among the households already here (CultureValues.count_values over the others, ties by id), and the
# community's food holds 30 days.
static func newcomer_shares_ways(city: City, record: Dictionary) -> bool:
	var household: Household = city.get_household_by_id(int(record["household"]))
	if household == null or not household.has_values():
		return false
	if not food_holds_30_days(city):
		return false
	var profiles: Array = []
	for other: Household in city.households:
		if other.id != household.id and other.has_values():
			profiles.append(other.values)
	if profiles.is_empty():
		return true
	var counts: Dictionary = CultureValues.count_values(profiles)
	var ids: Array = counts.keys()
	ids.sort_custom(func(a, b) -> bool: return int(counts[a]) > int(counts[b]) or (int(counts[a]) == int(counts[b]) and str(a) < str(b)))
	var held: int = 0
	for i: int in range(mini(3, ids.size())):
		if CultureValues.has_value(household.values, str(ids[i])):
			held += 1
	return held >= 2

static func choose_wisely(city: City, record: Dictionary, tools_gate_on: bool = false) -> String:
	var eating: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	# TOOLW (--tools-gate): growth waits while the tools cover is short; the tools work petition is backed as any work is.
	if tools_gate_on and (str(record["kind"]) == TownPetitions.NEWCOMER or str(record["kind"]) == TownPetitions.SETTLER) and is_tools_cover_short(city, TOOLS_GATE_HOLD_MONTHS):
		return TownPetitions.ANSWERS[str(record["kind"])][1]
	match str(record["kind"]):
		TownPetitions.RELIEF:
			var after: float = float(TownLedger.get_community(city, "food") - int(record["amount"]))
			return TownPetitions.GIVE if after >= 30.0 * eating else TownPetitions.REFUSE
		TownPetitions.NEWCOMER:
			var food_days: float = float(int(city.resources.get("food", 0))) / eating
			var leaving: int = int(city.resources.get("households_considering_departure", 0))
			if city.has_meta("heeds_table") and food_made_ratio(city) < SENSIBLE_NEWCOMER_FOOD_RATIO:
				return TownPetitions.TURN_AWAY
			return TownPetitions.WELCOME if food_days >= 30.0 and leaving == 0 else TownPetitions.TURN_AWAY
		TownPetitions.SETTLER:
			var food_days: float = float(int(city.resources.get("food", 0))) / eating
			var leaving: int = int(city.resources.get("households_considering_departure", 0))
			if city.has_meta("heeds_table") and food_made_ratio(city) < SENSIBLE_HOME_FOOD_RATIO:
				return TownPetitions.NOT_NOW
			return TownPetitions.BUILD_HOME if food_days >= 45.0 and leaving == 0 else TownPetitions.NOT_NOW
		TownPetitions.WORK:
			# TOOLW (--tools-gate): a family that farms goes to tools only if the town would still make about 110% of
			# what it eats, the calling's food test; other work is backed as before.
			if tools_gate_on and str(record["activity"]) == TownInfluence.ACTIVITY_TOOLS:
				var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
				if str(cost["good"]) == TownInfluence.ACTIVITY_FOOD and float(cost["after"]) < 1.1:
					return TownPetitions.DECLINE
		TownPetitions.CALLING:
			# Comparison: --meta=wise_refuses_callings turns every calling down.
			if city.has_meta("wise_refuses_callings"):
				return TownPetitions.NOT_NOW
			# FL1's rule, and still FL2's floor: only while the store holds 30 days of food.
			var food_days: float = float(int(city.resources.get("food", 0))) / eating
			if food_days < 30.0:
				return TownPetitions.NOT_NOW
			if not TownPetitions.shows_calling_cost(city):
				return TownPetitions.BUILD_IT
			# FL2 (unless --meta=no_calling_cost): and by the card's numbers. A food producer goes only
			# if the town would still make about 110% of what it eats; a maker of anything else only if
			# that good wouldn't run short.
			var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
			if str(cost["good"]) == TownInfluence.ACTIVITY_FOOD:
				return TownPetitions.BUILD_IT if float(cost["after"]) >= 1.1 else TownPetitions.NOT_NOW
			return TownPetitions.BUILD_IT if bool(cost["covered"]) else TownPetitions.NOT_NOW
	return TownPetitions.ANSWERS[str(record["kind"])][0]

# The founders' trades (FoundingPreparation), chosen by the player before the first day: at random
# (careless), or as a sensible player reading the site would (prepared, led): one toolmaker, one
# woodcutter, a fisher where there is fishing water, and farmers, each slot given the family whose
# calling fits it best.
static func prepare_founders(city: City, policy: String, salt: int) -> void:
	var choices: Dictionary = {}
	if policy == "careless":
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([salt, "careless"])
		for household: Household in city.households:
			choices[household.id] = FoundingPreparation.TRADES[rng.randi_range(0, FoundingPreparation.TRADES.size() - 1)]
	elif policy == "prepared" or policy == "led" or policy == "led_wise":
		var slots: Array[String] = ["toolmaker", "woodcutter"]
		if not city.households.is_empty() and FamilyInitiative.choose_site(city, city.households[0], BuildingTiers.get_hand_work_type("fisher")).x >= 0:
			slots.append("fisher")
		while slots.size() < city.households.size():
			slots.append("farm")
		var free: Array[Household] = city.households.duplicate()
		for slot: String in slots:
			if free.is_empty():
				break
			var best: Household = free[0]
			var best_rank: int = 3
			for household: Household in free:
				var quality: String = household.get_match_quality(slot)
				var rank: int = 0 if quality == CultureEffects.MATCH_GOOD else (2 if quality == CultureEffects.MATCH_POOR else 1)
				if rank < best_rank:
					best = household
					best_rank = rank
			choices[best.id] = slot
			free.erase(best)
	FoundingPreparation.apply(city, choices)

# The leader's asks: food sized to what the coming winter needs, before the gathering sees it short;
# a toolmaker before tools run out, once the first half-year is past with food in hand (Player Agency
# B's lesson); and food asks set aside when food is plentiful and tools are short.
static func leader_asks(city: City, state: Dictionary) -> void:
	var food: String = TownInfluence.ACTIVITY_FOOD
	var tools: String = TownInfluence.ACTIVITY_TOOLS
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	var eats: float = float(city.get_food_consumption_for_population(city.get_total_population()))
	# Autumn: will the store and what is coming see the town through winter, with a margin?
	# With --meta=heeds_table, in any season the town grows less than it eats, as the card warns.
	var autumn: bool = city.get_season_index() == 2 or (city.has_meta("heeds_table") and FamilyInitiative.get_food_ratio(city) < 1.0)
	if autumn and FamilyInitiative.get_food_ratio(city) < 1.15 and not (FocusedAppeal.is_active(city, food) and FocusedAppeal.is_by_player(city.influence.appeals[food])):
		var output: float = FamilyInitiative.get_working_output(city, food)
		var producers: int = FamilyInitiative.count_producers(city, food)
		var per_family: float = output / producers if producers > 0 and output > 0.0 else 2.0
		var wanted: int = clampi(ceili((eats * 1.15 - output) / maxf(0.5, per_family)), 1, FocusedAppeal.MAX_WANTED)
		FocusedAppeal.withdraw(city, food)
		if FocusedAppeal.make(city, food, wanted):
			note_act(state, "ask_food")
	var tool_makers: int = FamilyInitiative.count_producers(city, tools)
	if tool_makers == 0 and int(city.resources["tools"]) < 20 and city.construction.day >= 180 and FamilyInitiative.get_food_days(city) >= 60.0 and not FocusedAppeal.is_active(city, tools):
		if FocusedAppeal.make(city, tools):
			note_act(state, "ask_tools")
	if coverage > 1.6 and FocusedAppeal.is_active(city, food) and not FocusedAppeal.is_by_player(city.influence.appeals[food]) and tool_makers == 0 and int(city.resources["tools"]) < 20:
		FocusedAppeal.withdraw(city, food)
		note_act(state, "set_aside_food")

# What the town is short of, read as a skilled player would: food for under three months, tools for
# a season's upkeep, wood below what it needs through the next winter, wool when no one has clothing.
static func get_shortages(city: City) -> Array[String]:
	var short: Array[String] = []
	if FamilyInitiative.get_food_days(city) < 90.0:
		short.append("food")
	if int(city.resources["tools"]) < 15:
		short.append("tools")
	if float(TownLedger.get_community(city, "wood")) < FamilyInitiative.get_wood_need(city):
		short.append("wood")
	if FamilyInitiative.get_unmet_need(city, "wool") != "":
		short.append("wool")
	return short

# What the community could give without going short itself.
static func get_spare(city: City, good: String) -> int:
	var community: int = TownLedger.get_community(city, good)
	match good:
		"food":
			return community - int(180.0 * city.get_food_consumption_for_population(city.get_total_population()))
		"wood":
			var need: float = FamilyInitiative.get_wood_need(city)
			return community - int(need + FamilyInitiative.get_wood_margin(need))
		"tools":
			return community - 30
	return community if FamilyInitiative.has_no_use(city, good) else 0

# With a trader in town, swap the community's surplus for what the town is short of, a few lots a day.
static func steward_trade(city: City, state: Dictionary) -> void:
	if not city.trade.is_trader_here():
		return
	var short: Array[String] = get_shortages(city)
	for _lot in range(3):
		var chosen: int = -1
		var lots: Array[Dictionary] = city.trade.get_lots()
		for i in range(lots.size()):
			if short.has(str(lots[i]["get"])) and get_spare(city, str(lots[i]["give"])) >= int(lots[i]["give_amount"]):
				chosen = i
				break
		if chosen < 0 or not city.trade.accept_lot(chosen):
			return

# Open the tool trade when no one makes tools and they run short (the known tool gap): a tool mender
# the player commissions, which a free family takes up as in play.
# First version (B-pooled-steward) commissioned whenever tools fell under 15, so in a new town's first
# weeks, taking a family from food in its hardest season: removing it lifted towns from 5 to 11 of 15.
# A skilled player waits: tools nearly gone, two months of food in hand, the first half-year past.
static func steward_commission(city: City, state: Dictionary) -> void:
	if int(city.resources["tools"]) >= 5 or FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS) > 0:
		return
	if city.construction.day < 180 or FamilyInitiative.get_food_days(city) < 60.0:
		return
	for project: ConstructionProject in city.construction.projects:
		if BuildingTiers.get_base_type(project.building_type) == Building.BUILDING_TOOLMAKER:
			return
	var spot: Vector2i = choose_commission_site(city, "tool_mender")
	if spot.x >= 0 and city.construction.request_building("tool_mender", spot, ConstructionProject.REQUESTED_BY_PLAYER) != null:
		note_act(state, "commission_tools")

# Room for homes running out (HomeSites): new families form only into an empty house, and families
# build homes only on land set aside for them, which only the player marks (the starting land is
# modest by design, owner 2026-10-31). Mark the 7x7 block with the most room for homes, sparing
# farmland, nearest the heart.
static func steward_homes(city: City, state: Dictionary) -> void:
	if HomeSites.count_room(city) >= 3:
		return
	var best: Vector2i = HomeSites.find_home_block(city)
	if best.x >= 0 and HomeSites.mark(city, best, best + Vector2i(6, 6), HomeSites.LAND_PERMITTED) > 0:
		note_act(state, "home_land")

# Families who want fields and find no farmland: mark the most tillable block near the stockpile.
static func steward_till(city: City, state: Dictionary) -> void:
	if not city.households.any(func(h: Household) -> bool: return h.blocked_work_type == Building.BUILDING_FARM) or not city.farmland.marked.is_empty():
		return
	city.logistics.ensure_ready()
	var center: Vector2i = city.logistics.stockpile_tile
	var best: Array = []
	var best_score: float = -INF
	var size: Vector2i = city.logistics.map_size()
	for y in range(0, size.y - 5, 3):
		for x in range(0, size.x - 5, 3):
			var tillable: int = city.farmland.get_tillable_in_block(Vector2i(x, y), Vector2i(x + 5, y + 5)).size()
			var score: float = tillable * 10.0 - Vector2(x + 3, y + 3).distance_to(Vector2(center))
			if tillable >= 12 and score > best_score:
				best_score = score
				best = [Vector2i(x, y), Vector2i(x + 5, y + 5)]
	if not best.is_empty() and city.farmland.mark_block(best[0], best[1]) > 0:
		note_act(state, "till")

# Outcomes beyond survival (Player Agency B; owner, 2026-11-07): specialization (distinct trades
# worked), productive capacity (the town's workplaces' daily output, in grain), food security (days
# of food in store and larders), prosperity and its spread (household wealth: median and Gini), and
# culture (distinct values held, and how evenly: entropy in bits).
static func agency_measures(city: City) -> Dictionary:
	var trades: Dictionary = {}
	var capacity: float = 0.0
	for building: Building in city.buildings:
		if not building.is_production_building() or building.assigned_household_id < 0:
			continue
		var base: String = BuildingTiers.get_base_type(building.type)
		trades[base] = true
		var chain: Dictionary = EconomyBalance.PRODUCTION.get(base, {})
		if not chain.is_empty():
			capacity += city.get_base_building_output_amount(building.type) * float(EconomyBalance.VALUE_IN_GRAIN.get(str(chain["output"]), 1.0))
	var wealth: Array[float] = []
	for household: Household in city.households:
		wealth.append(TownMarket.get_wealth(household) if TownCompact.is_set(city) else household.larder)
	wealth.sort()
	var gini: float = 0.0
	var total: float = 0.0
	for i in range(wealth.size()):
		gini += (2.0 * (i + 1) - wealth.size() - 1) * wealth[i]
		total += wealth[i]
	gini = gini / (wealth.size() * total) if total > 0.0 and wealth.size() > 0 else 0.0
	var counts: Dictionary = CultureValues.count_values(city.households.map(func(h: Household) -> Dictionary: return h.values))
	var held: float = 0.0
	for value: String in counts:
		held += float(counts[value])
	var entropy: float = 0.0
	for value: String in counts:
		var p: float = float(counts[value]) / held
		entropy -= p * log(p) / log(2.0)
	var larders: float = 0.0
	for household: Household in city.households:
		larders += household.larder
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	return {
		"relief_days": city.commons_relief_days,
		"relief_paid": city.commons_relief_paid,
		"asks_raised": city.influence.asks_raised,
		"asks_answered": city.influence.appeals_answered,
		"trades_worked": trades.size(),
		"capacity_grain": snappedf(capacity, 0.1),
		"food_days": snappedf((float(city.resources["food"]) + larders) / eats, 0.1),
		"wealth_median": snappedf(wealth[wealth.size() / 2], 0.1) if not wealth.is_empty() else 0.0,
		"wealth_gini": snappedf(gini, 0.001),
		"values_held": counts.size(),
		"value_entropy": snappedf(entropy, 0.01),
	}

# A stand-in player's act, counted in all and by kind this month (Player Agency A).
static func note_act(state: Dictionary, kind: String) -> void:
	state["player_acts"] = int(state.get("player_acts", 0)) + 1
	var kinds: Dictionary = state.get("acts_by_kind_month", {})
	kinds[kind] = int(kinds.get(kind, 0)) + 1
	state["acts_by_kind_month"] = kinds
	var all: Dictionary = state.get("acts", {})
	all[kind] = int(all.get(kind, 0)) + 1
	state["acts"] = all

# The valid spot with the most of the workplace's deposit underfoot, then the nearest the stockpile.
static func choose_commission_site(city: City, building_type: String) -> Vector2i:
	city.logistics.ensure_ready()
	var center: Vector2i = city.logistics.stockpile_tile
	var best: Vector2i = Vector2i(-1, -1)
	var best_score: float = -INF
	for y in range(city.local_map.size()):
		for x in range((city.local_map[y] as Array).size()):
			var origin: Vector2i = Vector2i(x, y)
			if city.construction.validate(building_type, origin)["is_valid"] != true:
				continue
			var score: float = count_deposit(city, building_type, origin) * 1000.0 - Vector2(origin).distance_to(Vector2(center))
			if score > best_score:
				best_score = score
				best = origin
	return best

static func count_deposit(city: City, building_type: String, origin: Vector2i) -> int:
	if not DEPOSIT_OF.has(building_type):
		return 0
	var size: Vector2i = city.construction.get_size(building_type)
	var count: int = 0
	for y in range(origin.y, origin.y + size.y):
		for x in range(origin.x, origin.x + size.x):
			if y < city.local_map.size() and x < (city.local_map[y] as Array).size() and str(city.local_map[y][x].get("resource", "none")) == str(DEPOSIT_OF[building_type]):
				count += 1
	return count

static func count_woods(city: City) -> int:
	var count: int = 0
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			count += 1 if tile.get("has_trees", false) == true else 0
	return count

# The town at a moment as one number: its stores, its families and its buildings.
static func fingerprint(city: City) -> int:
	var parts: Array = []
	for good: String in Invariants.get_goods():
		parts.append(int(city.resources.get(good, 0)))
	for household: Household in city.households:
		parts.append([household.id, household.total_population, household.hardship_points, snappedf(household.larder, 0.001), household.family_trade])
	for building: Building in city.buildings:
		parts.append([building.id, building.type, building.tile, building.assigned_household_id, building.maintenance_level])
	return hash(parts)

static func first_difference(a: Array, b: Array) -> int:
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]:
			return i + 1
	return mini(a.size(), b.size()) + 1

# The founding compact (S7): the community's goods and families' own, in grain; how unevenly
# families hold (Gini of each family's own goods and larder); what was given beyond the compact;
# household hunger days by trade.
func measure_compact(city: City, state: Dictionary, m: Dictionary) -> void:
	var community: float = 0.0
	var holdings: Array[float] = []
	for good: String in Invariants.get_goods():
		community += float(TownLedger.get_community(city, good)) * TownCompact.get_value(good)
	for household: Household in city.households:
		var worth: float = household.larder
		for good: String in household.stores_share.keys():
			worth += float(household.stores_share[good]) * TownCompact.get_value(good)
		holdings.append(worth)
	var own: float = 0.0
	for worth: float in holdings:
		own += worth
	var gini: float = 0.0
	if own > 0.0:
		for a: float in holdings:
			for b: float in holdings:
				gini += absf(a - b)
		gini /= 2.0 * float(holdings.size()) * own
	var given: int = 0
	for good: String in city.compact_given.keys():
		given += int(city.compact_given[good])
	m["compact"] = TownCompact.get_preset(city)
	m["community_worth"] = roundi(community)
	m["family_worth"] = roundi(own)
	m["holding_gini"] = snappedf(gini, 0.01)
	m["given"] = given
	m["short_by_trade"] = (state.get("short_by_trade", {}) as Dictionary).duplicate()
	m["commons"] = "%d:%s" % [city.commons_reserve_days, city.commons_grants]
	m["short_beside_commons"] = int(state.get("short_beside_commons", 0))
	m["short_beside_spare"] = int(state.get("short_beside_spare", 0))
	# Taxing and giving back (TownRelease): the release, families by how they draw, proud families
	# humbled now, and days they took from the community.
	m["release"] = TownRelease.get_release(city)
	var stances: Dictionary = {}
	var taken: int = 0
	var humbled: int = 0
	for household: Household in city.households:
		var stance: String = TownRelease.get_stance(city, household)
		stances[stance] = int(stances.get(stance, 0)) + 1
		taken += household.stores_taken_days
		humbled += 1 if household.humbled_months > 0 else 0
	m["stances"] = stances
	m["proud_taken_days"] = taken
	m["humbled"] = humbled
	# Working to need (HouseholdEffort; --meta=no_work_to_need turns it off): families at each stage.
	m["effort"] = HouseholdEffort.count_stages(city) if HouseholdEffort.is_on(city) else []
	m["help_asked"] = city.commons_help_asked
	m["help_given"] = roundi(city.commons_help_given)
	var granted: int = 0
	for good: String in city.commons_granted.keys():
		granted += int(city.commons_granted[good])
	m["granted"] = granted
	# The market day (S9): what changed hands, sales for food on hungry days, and wealth by trade.
	var traded: int = 0
	for good: String in city.market_traded.keys():
		traded += int(city.market_traded[good])
	m["market_units"] = traded
	m["market_emergency"] = city.market_emergency_sales
	var wealth_by_trade: Dictionary = {}
	var counts: Dictionary = {}
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var trade: String = BuildingTiers.get_base_type(holding.type) if holding != null else "none"
		wealth_by_trade[trade] = float(wealth_by_trade.get(trade, 0.0)) + TownMarket.get_wealth(household)
		counts[trade] = int(counts.get(trade, 0)) + 1
	for trade: String in wealth_by_trade.keys():
		wealth_by_trade[trade] = roundi(float(wealth_by_trade[trade]) / float(counts[trade]))
	m["wealth_by_trade"] = wealth_by_trade

# Cloth and honest soft needs (IND1a; docs/INDUSTRIES.md): clothing made by source (shed, hand loom,
# side work), wool used, weavers (holdings of the trade, hand loom and shed) and families spinning
# at home, own cloth worn, the share of the trailing window met for clothing and household goods
# (honest counting), homes clothed and furnished today, and homes on each rung.
# The policies' record (POL1b): the stage, the signal read now and the largest travel share (the
# stand-in's reading), the tiers unlocked (day, and the Village's signal), whether a meeting
# hall stands, each rule set and its state, misfires and reviews by kind (from the tallies, so the
# whole run, not only the log's two seasons), the latest misfires' reasons, and the open-or-closed
# readings (heed and the founders'-values share, TownPolicies.get_heed).
func measure_policies(city: City, m: Dictionary) -> void:
	var misfires: Dictionary = {}
	var reviews: Dictionary = {}
	for key: String in city.petition_counts.keys():
		var parts: PackedStringArray = key.split(":")
		if parts.size() == 3 and parts[2] == "policy" and parts[1] == "misfire":
			misfires[parts[0]] = int(city.petition_counts[key])
		elif parts.size() == 3 and parts[2] == "policy" and parts[1] == "review":
			reviews[parts[0]] = int(city.petition_counts[key])
	var rules: Dictionary = {}
	for kind: String in city.policies.keys():
		rules[kind] = {"rule": TownPolicies.describe_rule(city, kind), "state": TownPolicies.get_state(city, kind)}
	var reasons: Array = []
	for entry: Dictionary in city.policy_log:
		if str(entry["misfire"]) != "":
			reasons.append("%s: %s" % [entry["kind"], entry["misfire"]])
	var heed: Dictionary = TownPolicies.get_heed(city)
	var travel_max: float = 0.0
	for building: Building in city.buildings:
		if building.is_production_building() and building.assigned_household_id >= 0:
			travel_max = maxf(travel_max, city.logistics.get_travel_share(building))
	# The stand-in signals' readings now (POL1b), to see how near a town is to the Village unlock.
	m["policies"] = {"stage": city.settlement.stage, "signal_now": TownPolicies.get_signal(city), "travel_max": snappedf(travel_max, 0.001), "unlocked": city.policy_unlocked.duplicate(), "hall": TownPolicies.has_meeting_hall(city), "rules": rules, "misfires": misfires, "reviews": reviews, "misfire_reasons": reasons.slice(maxi(0, reasons.size() - 5)), "heed": snappedf(float(heed["heed"]), 0.01), "founders_share": snappedf(float(heed["founders_share"]), 0.001)}

# POL1f S0: counted when the family is first seen in town (the day it arrives, after its arrival
# roll; a family a welcome by-law or a turn-away removes the same day is not seen, so "seen" can be
# below the arrived_households tally). Read-only: it changes nothing in the town. A newcomer is a
# household that came in by arrival; founders and the town's own children are natives.
# "Collides" = it brings a needed trade (TownPetitions.get_brings non-empty: none or one other holder)
# and holds at least one clashing value; "strict" is the brief's reading, belonging <= -0.33 or 2+ clashes.
static func note_arrivals(city: City, state: Dictionary, ids: Array) -> void:
	var arrived: int = int(city.resources.get("arrived_households", 0))
	if arrived <= int(state.get("arrived_seen", 0)):
		return
	state["arrived_seen"] = arrived
	var newcomers: Dictionary = state.get("newcomer_ids", {})
	var tally: Dictionary = state.get("arrival_tally", {"seen": 0, "brings": 0, "clash_any": 0, "collide": 0, "collide_strict": 0, "collide_strong": 0, "stranger": 0, "by_year": {}})
	for household: Household in city.households:
		if (state["ids"] as Array).has(household.id) or newcomers.has(household.id) or household.parent_household_id >= 0 or household.generation > 0:
			continue
		newcomers[household.id] = true
		var ways: Dictionary = TownSocial.get_ways(city, household)
		var brings: bool = not TownPetitions.get_brings(city, household, FamilyInitiative.get_holding(city, household)).is_empty()
		var clashes: int = (ways["clashing"] as Array).size()
		var year: String = str(city.construction.day / Calendar.DAYS_PER_YEAR + 1)
		var by_year: Dictionary = tally["by_year"]
		var row: Dictionary = by_year.get(year, {"seen": 0, "collide": 0, "collide_strict": 0})
		row["seen"] = int(row["seen"]) + 1
		tally["seen"] = int(tally["seen"]) + 1
		tally["brings"] = int(tally["brings"]) + (1 if brings else 0)
		tally["clash_any"] = int(tally["clash_any"]) + (1 if clashes >= 1 else 0)
		if brings and clashes >= 1:
			tally["collide"] = int(tally["collide"]) + 1
			row["collide"] = int(row["collide"]) + 1
		var strong: int = count_strong_clashes(household, ways)
		tally["stranger"] = int(tally["stranger"]) + (1 if float(ways["belonging"]) <= -SocialDecisions.WAYS_BAND_AT else 0)
		if brings and (float(ways["belonging"]) <= -SocialDecisions.WAYS_BAND_AT or strong >= 2):
			tally["collide_strong"] = int(tally["collide_strong"]) + 1
		if brings and (float(ways["belonging"]) <= -SocialDecisions.WAYS_BAND_AT or clashes >= 2):
			tally["collide_strict"] = int(tally["collide_strict"]) + 1
			row["collide_strict"] = int(row["collide_strict"]) + 1
		by_year[year] = row
	state["newcomer_ids"] = newcomers
	state["arrival_tally"] = tally

# POL1f S3: a newcomer petition as the stand-in decides it (before it is answered), so families turned
# away are counted too (S0 saw only the arrivals still in town at the day's end). Read-only. Each
# petition is counted once. Strong clashes are the held clashing values at conviction strength (2+); the
# strict collision is the brief's reading with "strong": brings a needed trade (get_brings, 0-1 holders)
# AND (belonging <= -0.33 OR 2+ strong clashes). "collide_loose" is S0's reading, 2+ clashes of any strength.
static func note_decision(city: City, state: Dictionary, record: Dictionary, choice: String) -> void:
	var seen_ids: Dictionary = state.get("decided_ids", {})
	var id: int = int(record["id"])
	if seen_ids.has(id):
		return
	seen_ids[id] = true
	state["decided_ids"] = seen_ids
	var household: Household = city.get_household_by_id(int(record["household"]))
	if household == null:
		return
	var ways: Dictionary = TownSocial.get_ways(city, household)
	var brings: bool = newcomer_brings(city, household)
	var strong: int = count_strong_clashes(household, ways)
	var loose: int = (ways["clashing"] as Array).size()
	var stranger: bool = float(ways["belonging"]) <= -SocialDecisions.WAYS_BAND_AT
	var strict: bool = brings and (stranger or strong >= 2)
	var welcomed: bool = choice == TownPetitions.WELCOME
	var turned_away: bool = choice == TownPetitions.TURN_AWAY
	if turned_away:
		var turned: Dictionary = state.get("turned_ids", {})
		turned[int(record["household"])] = true
		state["turned_ids"] = turned
	var tally: Dictionary = state.get("decision_tally", {"seen": 0, "welcomed": 0, "turned_away": 0, "brings": 0, "stranger": 0, "strong2": 0, "collide_strict": 0, "collide_strict_welcomed": 0, "collide_loose": 0, "brings_welcomed": 0, "by_year": {}})
	var year: String = str(city.construction.day / Calendar.DAYS_PER_YEAR + 1)
	var by_year: Dictionary = tally["by_year"]
	var row: Dictionary = by_year.get(year, {"seen": 0, "collide_strict": 0})
	row["seen"] = int(row["seen"]) + 1
	tally["seen"] = int(tally["seen"]) + 1
	tally["welcomed"] = int(tally["welcomed"]) + (1 if welcomed else 0)
	tally["turned_away"] = int(tally["turned_away"]) + (1 if turned_away else 0)
	tally["brings"] = int(tally["brings"]) + (1 if brings else 0)
	tally["brings_welcomed"] = int(tally["brings_welcomed"]) + (1 if brings and welcomed else 0)
	tally["stranger"] = int(tally["stranger"]) + (1 if stranger else 0)
	tally["strong2"] = int(tally["strong2"]) + (1 if strong >= 2 else 0)
	tally["collide_loose"] = int(tally["collide_loose"]) + (1 if brings and loose >= 2 else 0)
	if strict:
		tally["collide_strict"] = int(tally["collide_strict"]) + 1
		tally["collide_strict_welcomed"] = int(tally["collide_strict_welcomed"]) + (1 if welcomed else 0)
		row["collide_strict"] = int(row["collide_strict"]) + 1
	by_year[year] = row
	state["decision_tally"] = tally

# POL1f S3: what POL1dM could not count, read from daily state, the same in both arms (so the arms are
# comparable). Births: a rise in a household's young children (aging only lowers it). Households formed
# in town: a new household that is a child of one here (parent id or generation above 0), not an arrival.
# Exposure (household-days, person-days) for rates. Bands are read weekly (and for a new household the
# day it appears), so a departure is credited to the band it last read; the leaving household is the one
# gone that day, not turned away, with the largest hardship margin when the day's departures are fewer
# than those gone (old couples passing on the same day).
static func note_lifecycle(city: City, state: Dictionary, ids: Array, departed: int, day: int) -> void:
	var life: Dictionary = state.get("life", {"births": 0, "formed": 0, "household_days": 0, "person_days": 0, "band_days": {}, "departures": {}, "departures_total": 0, "unplaced_departures": 0})
	var young: Dictionary = state.get("young", {})
	var margins: Dictionary = state.get("margins", {})
	var bands: Dictionary = state.get("bands", {})
	var prior_ids: Array = state["ids"]
	var turned: Dictionary = state.get("turned_ids", {})
	var left: int = departed - int(state["departed"])
	if left > 0:
		var candidates: Array = prior_ids.filter(func(id: int) -> bool: return not ids.has(id) and not turned.has(id))
		candidates.sort_custom(func(a: int, b: int) -> bool: return int(margins.get(a, -9999)) > int(margins.get(b, -9999)) or (int(margins.get(a, -9999)) == int(margins.get(b, -9999)) and a < b))
		for index in range(left):
			if index >= candidates.size():
				life["unplaced_departures"] = int(life["unplaced_departures"]) + 1
				continue
			var band: String = str(bands.get(int(candidates[index]), "unread"))
			var by_band: Dictionary = life["departures"]
			by_band[band] = int(by_band.get(band, 0)) + 1
			life["departures_total"] = int(life["departures_total"]) + 1
	var weekly: bool = day % 7 == 0
	var band_days: Dictionary = life["band_days"]
	for household: Household in city.households:
		if weekly or not bands.has(household.id):
			bands[household.id] = str(TownSocial.get_ways(city, household)["band"])
		if weekly:
			band_days[bands[household.id]] = int(band_days.get(bands[household.id], 0)) + 7
		var children: int = household.young_children
		var before: int = int(young.get(household.id, children))
		if children > before:
			life["births"] = int(life["births"]) + children - before
		young[household.id] = children
		margins[household.id] = household.hardship_points - HouseholdMigration.get_departure_threshold(household)
		if not prior_ids.has(household.id) and (household.parent_household_id >= 0 or household.generation > 0):
			life["formed"] = int(life["formed"]) + 1
	life["household_days"] = int(life["household_days"]) + city.households.size()
	life["person_days"] = int(life["person_days"]) + city.get_total_population()
	state["life"] = life
	state["young"] = young
	state["margins"] = margins
	state["bands"] = bands

# POL1f S0: the fit distribution (TownSocial.get_ways), natives against newcomers, and the arrival tally.
func measure_cohesion(city: City, state: Dictionary, m: Dictionary) -> void:
	var newcomers: Dictionary = state.get("newcomer_ids", {})
	var groups: Dictionary = {"all": [], "native": [], "newcomer": []}
	var bands: Dictionary = {TownSocial.WAYS_OF_TOWN: 0, TownSocial.WAYS_BETWEEN: 0, TownSocial.WAYS_STRANGER: 0}
	for household: Household in city.households:
		var ways: Dictionary = TownSocial.get_ways(city, household)
		var entry: Array = [float(ways["fit"]), float(ways["belonging"])]
		groups["all"].append(entry)
		groups["newcomer" if newcomers.has(household.id) else "native"].append(entry)
		bands[str(ways["band"])] = int(bands[str(ways["band"])]) + 1
	var block: Dictionary = {"bands": bands, "arrivals": state.get("arrival_tally", {}), "decisions": state.get("decision_tally", {}), "life": state.get("life", {}),
		"social": {"help_weeks": city.social.help_weeks, "shares": city.social.shares, "share_requests": city.social.share_requests, "disputes_raised": city.social.disputes_raised, "disputes_settled": city.social.disputes_settled, "disputes_let_pass": city.social.disputes_let_pass}}
	for key: String in groups.keys():
		var fits: Array = (groups[key] as Array).map(func(e: Array) -> float: return e[0])
		var belongings: Array = (groups[key] as Array).map(func(e: Array) -> float: return e[1])
		fits.sort()
		var total: float = 0.0
		for f: float in fits:
			total += f
		var belonging_total: float = 0.0
		for b: float in belongings:
			belonging_total += b
		var median: float = 0.0
		if not fits.is_empty():
			median = float(fits[fits.size() / 2]) if fits.size() % 2 == 1 else (float(fits[fits.size() / 2 - 1]) + float(fits[fits.size() / 2])) / 2.0
		block[key] = {"n": fits.size(), "fit_mean": snappedf(total / maxf(1.0, fits.size()), 0.001), "fit_median": snappedf(median, 0.001), "belonging_mean": snappedf(belonging_total / maxf(1.0, fits.size()), 0.001)}
	m["pol1f_cohesion"] = block

func measure_cloth(city: City, m: Dictionary) -> void:
	var made: int = 0
	for source: String in city.cloth_made.keys():
		made += int(city.cloth_made[source])
	m["clothing_made"] = made
	m["clothing_by_source"] = city.cloth_made.duplicate()
	m["wool_used"] = -int((city._flows.get("wool", {}) as Dictionary).get("used", 0))
	var weavers: int = 0
	var spinning: int = 0
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and BuildingTiers.get_base_type(holding.type) == Building.BUILDING_WEAVER:
			weavers += 1
		if household.secondary_activity == "clothing" and household.secondary_share > 0.0:
			spinning += 1
	m["weavers"] = weavers
	m["spinning_at_home"] = spinning
	m["own_clothing_worn"] = city.own_clothing_worn
	m["clothed_share_window"] = snappedf(float(city.soft_need_share.get(GoodsNeedBucketHelper.BUCKET_CLOTHING, -1.0)), 0.01)
	m["furnished_share_window"] = snappedf(float(city.soft_need_share.get(GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS, -1.0)), 0.01)
	var clothed: int = 0
	var furnished: int = 0
	var keep: int = 0 if Industries.is_needs_on(city) else EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS
	var today: int = city.construction.day
	for household: Household in city.households:
		var had: Dictionary = household.ladder_supplied
		var own: bool = HomeLadder.wears_own_still(city, household) and Industries.is_cloth_on(city)
		clothed += 1 if own or (had.has(HomeLadder.CLOTHING) and today - int(had[HomeLadder.CLOTHING]) <= keep) else 0
		furnished += 1 if had.has(HomeLadder.GOODS) and today - int(had[HomeLadder.GOODS]) <= keep else 0
	m["clothed_share"] = snappedf(float(clothed) / maxf(1.0, city.households.size()), 0.01)
	m["furnished_share"] = snappedf(float(furnished) / maxf(1.0, city.households.size()), 0.01)
	m["rungs"] = HomeLadder.count_rungs(city)

# One town at one moment, in the test plan's metric categories (section 6).
func measure(city: City, state: Dictionary, off_the_ground: bool) -> Dictionary:
	var m: Dictionary = {}
	m["off_the_ground"] = off_the_ground
	# Petitions and councils (TownPetitions): how each kind was answered, and newcomers turned away.
	m["petitions"] = city.petition_counts.duplicate()
	if tools_gate or tools_line:
		var outlook: Dictionary = ToolOutlook.read(city)
		m["tools_cover_months"] = snappedf(minf(float(outlook["cover_months"]), 999.0), 0.1)
		m["tools_balance"] = snappedf(float(outlook["balance"]), 0.1)
		m["toolmakers"] = int(outlook["makers"])
		m["tools_petitions"] = (state.get("tools_petitions", {"brought": 0, "backed": 0, "taken_up": 0}) as Dictionary).duplicate()
	m["turned_away"] = int(city.resources.get("turned_away_households", 0))
	# The test plan's success (section 10b), measured the same at any snapshot: alive, its founding
	# families' number kept, everyone housed, and fed this past month.
	var housed: bool = city.households.all(func(h: Household) -> bool: return h.housing_status == Household.RESIDENCE_HOUSED)
	var fed: bool = int(state.get("short_days_last_month", 0)) == 0
	m["success"] = city.households.size() >= EconomyBalance.FOUNDING_FAMILIES and housed and fed
	m["failure"] = city.households.size() < EconomyBalance.FOUNDING_FAMILIES
	m["people"] = city.get_total_population()
	m["households"] = city.households.size()
	# How full the town map is (X1): ground in use, ground still open to build on, farmland worked.
	if not city.local_map.is_empty():
		var ground: int = 0
		var used: int = 0
		var open: int = 0
		for row: Array in city.local_map:
			for tile: Dictionary in row:
				if tile["type"] != "ground":
					continue
				ground += 1
				used += 1 if tile["occupied"] == true else 0
				open += 1 if LocalCityMapGenerator.is_buildable(tile) and tile["occupied"] != true else 0
		m["map_fill"] = {"ground": ground, "used": used, "open": open, "share_used": snappedf(float(used) / maxf(1.0, ground), 0.001)}
	# Player Agency B: outcomes beyond survival.
	m["agency"] = agency_measures(city)
	m["departed"] = int(city.resources.get("departed_households", 0))
	m["arrived"] = int(city.resources.get("arrived_households", 0))
	m["old_age"] = int(state["old_age"])
	m["short_days"] = int(state["short_days"])
	# Winter fuel (TownFuel, sprint S3).
	m["fuel_burned"] = city.fuel_burned
	m["fuel_short_days"] = city.fuel_short_days
	# Fatal hardship (HouseholdMortality, sprint S3b).
	m["living"] = state.get("living", "")
	# The town's order and second crafts (TownOrders, SecondCraft): empty while off.
	if TownOrders.is_on(city) or SecondCraft.is_on(city):
		m["order"] = TownOrders.get_order(city).duplicate(true)
		m["order_standing"] = TownOrders.describe_standing(city, str(TownOrders.get_order(city).get("good", ""))) if not TownOrders.get_order(city).is_empty() else ""
		m["made_at_home"] = (city.product_lines.get("made_at_home", {}) as Dictionary).duplicate()
		m["home_crafts"] = city.households.filter(func(h: Household) -> bool: return SecondCraft.is_craft(h.secondary_activity)).size()
		m["effort_stages"] = HouseholdEffort.count_stages(city)
		m["ordered_reviews"] = int(city.influence.work_triggers.get(OccupationReview.ORDERED, 0))
	if state.get("realm") != null:
		m["daughter"] = state["realm"].measure(city)
	if not city.steward.is_empty():
		m["steward"] = city.steward.duplicate(true)
		var keeper: Household = TownSteward.get_keeper(city)
		if keeper != null:
			m["steward"]["view"] = TownSteward.get_view(keeper)
			m["steward"]["loyalty"] = TownSteward.get_loyalty(city, keeper)["score"]
	if TownMasters.is_on(city):
		m["masters"] = TownMasters.get_state(city).duplicate(true)
		m["craft_ways"] = CraftWays.get_ways(city).duplicate(true)
		m["ways_lost"] = (city.product_lines.get(CraftWays.LOST, {}) as Dictionary).duplicate(true)
		m["left_for_work"] = int(city.resources.get("left_for_work_households", 0))
	if HungerWatch.is_on(city):
		m["hunger_watch"] = HungerWatch.get_summary(city)
	m["trust_why"] = city.social.trust_by_source.duplicate(true)
	m["acts"] = (state.get("acts", {}) as Dictionary).duplicate()
	m["deaths_hunger"] = int(city.hardship_deaths.get("hunger", 0))
	m["deaths_cold"] = int(city.hardship_deaths.get("cold", 0))
	m["households_ended"] = city.households_ended_by_hardship
	m["first_year_short_days"] = int(state["first_year_short_days"])
	m["household_short_days"] = city.influence.household_short_days
	m["tools_out_days"] = int(state["tools_out_days"])
	m["food_days"] = snappedf(FamilyInitiative.get_food_days(city), 0.1)
	var larder: float = 0.0
	for household: Household in city.households:
		larder += household.larder
	m["larder_food"] = snappedf(larder, 0.1)
	var stores: Dictionary = {}
	for good: String in Invariants.get_goods():
		if int(city.resources.get(good, 0)) != 0:
			stores[good] = int(city.resources[good])
	m["stores"] = stores
	var flows: Dictionary = {}
	for good: String in city._flows.keys():
		flows[good] = (city._flows[good] as Dictionary).duplicate()
	m["flows"] = flows
	m["commissioned"] = (state["commissioned"] as Array).duplicate(true)
	m["player_acts"] = int(state.get("player_acts", 0))
	m["woods_start"] = int(state["woods_start"])
	m["woods_now"] = count_woods(city)
	# Who does what: the holding each family works, by trade.
	var trades: Dictionary = {}
	var outside_food: int = 0
	var holders: int = 0
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding == null:
			continue
		var trade: String = BuildingTiers.get_base_type(holding.type)
		trades[trade] = int(trades.get(trade, 0)) + 1
		holders += 1
		outside_food += 0 if FOOD_TRADES.has(trade) else 1
	m["trades"] = trades
	m["homes_of"] = count_homes_of(city)
	m["outside_food_share"] = snappedf(float(outside_food) / float(maxi(1, holders)), 0.01)
	var diversity: float = 1.0
	for count in trades.values():
		diversity -= pow(float(count) / float(maxi(1, holders)), 2.0)
	m["trade_diversity"] = snappedf(diversity, 0.01)
	var kinds: Dictionary = {}
	for building: Building in city.buildings:
		kinds[building.type] = int(kinds.get(building.type, 0)) + 1
	m["buildings"] = kinds
	# What the town is built of (sprint S4): buildings by material, homes apart.
	var materials: Dictionary = {}
	for building: Building in city.buildings:
		if EconomyBalance.can_be_stone(building.type):
			var key: String = ("home_" if building.is_house() else "work_") + building.material
			materials[key] = int(materials.get(key, 0)) + 1
	m["materials"] = materials
	m["projects_open"] = city.construction.projects.size()
	m["homes_by_families"] = city.construction.completed_by_households
	m["improvements"] = city.influence.improvements_started
	var trust: float = 0.0
	for household: Household in city.households:
		trust += household.trust
	m["trust"] = snappedf(trust / maxf(1.0, city.households.size()), 0.01)
	m["value_changes"] = city.social.value_changes
	if TownCredit.is_on(city):
		m["credit"] = {"owed": ceili(TownCredit.get_owed(city)), "loans": TownCredit.get_loans(city).size(), "standing": NationArms.get_standing(city), "shut": int(city.nation.get("credit_shut", 0))}
	if TownHalls.is_on(city):
		m["life"] = {"built": TownHalls.get_halls(city).size(), "halls": TownHalls.get_table(city).values().map(func(hall: Dictionary) -> String: return "%s %d%s" % [hall["for"], int(hall["months"]), "" if hall["open"] else " shut"]), "great": GreatFamilies.get_known(city).size(), "feuds": GreatFamilies.get_table(city, "feuds").size(), "killed": city.defense.killed}
	if WayOfLife.is_on(city):
		m["ways"] = {"needs": HomeNeeds.count(city), "ways": WayOfLife.count_ways(city), "name": WayOfLife.get_known_as(city), "ill": WayOfLife.count_ill(city), "fever_deaths": int(city.hardship_deaths.get(HouseholdMortality.FEVER, 0)), "value_changes": city.social.value_changes}
	if c2_watch:
		m["c2"] = c2_report(city, state)
	if TownCompact.is_set(city):
		measure_compact(city, state, m)
	# Standing policies (POL1a, POL1b; only with them on, so the default line is unchanged).
	if TownPolicies.is_on(city):
		measure_policies(city, m)
	# Cohesion (POL1f; only under its meta, so the default line is unchanged).
	if city.has_meta("pol1f_cohesion") or city.has_meta("pol1f_read"):
		measure_cohesion(city, state, m)
	# Industries wave 1 (IND1a; only under its metas, so the default line is unchanged).
	if Industries.is_cloth_on(city) or Industries.is_needs_on(city):
		measure_cloth(city, m)
	# The product lines (only with them on, so the default line is unchanged).
	if ProductLines.is_on(city):
		m["product_lines"] = {"made": ProductLines.get_table(city, ProductLines.MADE), "offered": city.product_lines.get(ProductLines.OFFERED, []), "waits": city.product_lines.get(ProductLines.LAST_WAITS, {}), "land": (city.product_lines.get(ProductLines.LAND, {}) as Dictionary).keys().filter(func(k: String) -> bool: return bool(city.product_lines[ProductLines.LAND][k])), "specialised": (city.product_lines.get(ProductLines.WORKS, {}) as Dictionary).values()}
	var times: Array = (state["day_ms"] as Array).duplicate()
	times.sort()
	var total: float = 0.0
	for t in times:
		total += float(t)
	m["day_ms_mean"] = snappedf(total / maxf(1.0, times.size()), 0.01)
	m["day_ms_max"] = snappedf(float(times[-1]) if not times.is_empty() else 0.0, 0.01)
	# The town's own tick alone, without the stand-in player's searching.
	m["tick_ms_mean"] = snappedf(float(state.get("tick_usec", 0)) / 1000.0 / maxf(1.0, float(state.get("days", 1))), 0.01)
	m["memory_mb"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
	return m

# --- Reporting -------------------------------------------------------------------------------------

# What the town's homes stand of: huts, and houses by wall and wood.
static func count_homes_of(city: City) -> Dictionary:
	var homes: Dictionary = {}
	for building: Building in city.buildings:
		var kind: String = str(building.type)
		if kind == Building.BUILDING_HOUSE:
			kind = "%s %s" % [building.material, building.wood_kind if building.material == EconomyBalance.MATERIAL_TIMBER else building.stone_kind]
		elif kind != "hut":
			continue
		homes[kind] = int(homes.get(kind, 0)) + 1
	return homes

func summarize(environment: String, condition: String, policy: String, year: int, rows: Array) -> void:
	if rows.is_empty():
		return
	var alive: int = rows.filter(func(r: Dictionary) -> bool: return int(r["households"]) > 0).size()
	var kept: int = rows.filter(func(r: Dictionary) -> bool: return int(r["households"]) >= EconomyBalance.FOUNDING_FAMILIES).size()
	var off: int = rows.filter(func(r: Dictionary) -> bool: return bool(r.get("success", r["off_the_ground"]))).size()
	var trades: Dictionary = {}
	var made: Dictionary = {}
	var homes: Dictionary = {}
	for row: Dictionary in rows:
		for kind: String in (row["homes_of"] as Dictionary).keys():
			homes[kind] = int(homes.get(kind, 0)) + int(row["homes_of"][kind])
		for trade: String in (row["trades"] as Dictionary).keys():
			trades[trade] = int(trades.get(trade, 0)) + int(row["trades"][trade])
		for good: String in (row["flows"] as Dictionary).keys():
			made[good] = int(made.get(good, 0)) + int((row["flows"][good] as Dictionary).get("made", 0))
	var n: float = float(rows.size())
	var trade_text: Array[String] = []
	for trade: String in trades.keys():
		trade_text.append("%s %.1f" % [trade, trades[trade] / n])
	var made_text: Array[String] = []
	for good: String in made.keys():
		made_text.append("%s %.0f" % [good, made[good] / n])
	_report("SUM %-15s %-8s %-8s y%d | towns %d | alive %d | kept founders %d | succeeding %d | people %s | departed %s | old age %s | short days %s | first-year short %s | tools-out days %s | food days %s | outside-food share %s | diversity %s | woods left %s | day ms %s" % [
		environment, condition, policy, year, rows.size(), alive, kept, off, spread(rows, "people"), spread(rows, "departed"), spread(rows, "old_age"),
		spread(rows, "short_days"), spread(rows, "first_year_short_days"), spread(rows, "tools_out_days"), spread(rows, "food_days"),
		spread(rows, "outside_food_share"), spread(rows, "trade_diversity"), spread_ratio(rows, "woods_now", "woods_start"), spread(rows, "day_ms_mean")])
	_report("SUM %-15s %-8s %-8s y%d | holdings per town: %s" % [environment, condition, policy, year, ", ".join(trade_text)])
	_report("SUM %-15s %-8s %-8s y%d | made per town: %s" % [environment, condition, policy, year, ", ".join(made_text)])
	_report("SUM %-15s %-8s %-8s y%d | homes per town: %s" % [environment, condition, policy, year, ", ".join(homes.keys().map(func(kind: String) -> String: return "%s %.1f" % [kind.strip_edges(), homes[kind] / n]))])

# "median [min-max]" of a measure over the towns.
static func spread(rows: Array, key: String) -> String:
	var values: Array = rows.map(func(r: Dictionary) -> float: return float(r[key]))
	values.sort()
	return "%s [%s-%s]" % [_number(values[values.size() / 2]), _number(values[0]), _number(values[-1])]

static func spread_ratio(rows: Array, key: String, of: String) -> String:
	var values: Array = rows.map(func(r: Dictionary) -> float: return float(r[key]) / maxf(1.0, float(r[of])))
	values.sort()
	return "%.2f [%.2f-%.2f]" % [values[values.size() / 2], values[0], values[-1]]

static func _number(value: float) -> String:
	return str(int(roundf(value))) if is_equal_approx(value, roundf(value)) else "%.2f" % value

func _report(line: String) -> void:
	print("[DIV] " + line)
