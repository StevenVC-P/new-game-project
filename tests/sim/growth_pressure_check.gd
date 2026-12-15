extends SceneTree

# Growth pressure check (SCALE1): what becomes hard as a town grows? Real towns from the divergence
# check's site pool grow from founding toward each target size under today's rules, and the first
# time a town reaches each target this prints one snapshot of the pressures the simulation itself
# produces (food, hunger and cold, deaths and departures, travel, woods and fuel, fish and game,
# pasture, farmland and soil, ground and home land, families waiting for a home, tools, trades,
# and the day's cost), so we can see which problems emerge at which scale. It changes nothing in
# play and adds no penalty for size: every reading is the town's own state, and gives back any cache
# it filled (take_caches), so the readings asked for (--targets) never change a town's course.
#
# Towns are founded as the divergence check founds them (founder set k on start k's site), family
# led (today's default rules), under the default shared compact, and played by a growth stand-in
# that acts only through the game's own controls, weekly: it keeps residential land set aside ahead
# of demand (HomeSites' 7x7 blocks, the roomiest nearest the heart first, so the land moves outward
# as homes fill), says yes to every newcomer and settler petition, and answers the rest, and the
# councils, as the divergence check's wise player does.
#
#   <godot> --headless --path . --script res://tests/sim/growth_pressure_check.gd -- --environments=balanced --starts=1 > grow.log
# then filter for [GROW]. Options:
#   --environments=a,b   fertile_valley, forested, rocky_highland, balanced, marginal (default balanced)
#   --starts=N           starts per environment (1); --from=K skips the first K; --seed=N only that site
#   --years=N            years (30)
#   --targets=a,b        people (20,100,500,2000)
#   --arrivals=K         test-only stressor: K extra families a month try to arrive through the
#                        game's own arrival path (HouseholdMigration.resolve_arrival: its blockers
#                        and its roll), as if the region sent a boom of settlers; one that doesn't
#                        come goes back to the region. With K > 0 the stand-in also commissions homes
#                        (as a settler petition's "build a home" does) to keep K homes empty or
#                        building for them. 0 (default) is natural growth, the control.
#   --meta=a,b           comparison switches set on each town before its first day
#   --compact=preset     founding compact (communal, shared, private; default the game's, shared)
#   --player=led         the growth stand-in also leads as the divergence check's "led" player
#                        does (founders' trades chosen sensibly, the warning cards' appeals, its
#                        toolmaker kept at its work); default "growth", the stand-in above alone
#   --repeat             play each town twice and compare its SNAP, LIMIT and END lines (cost aside)
#   --yearly             also a YEAR line at each year's end: people, food, tools by owner, workplaces
#                        by hand and toolmakers (TOOLS2's comparison)
#   --till=steward      the growth stand-in also marks land to till (the steward's step,
#                        Divergence.steward_till: the Till tool's block marking) when families who
#                        want fields find no farmland. Default steward; none never tills (the runs
#                        before HARN1)
#   --prove-till         instead of growing towns: a constructed case for the till step. A founded
#                        town's family is noted as blocked for a field (FamilyInitiative.note_blocked,
#                        as the game does when it finds no land), played 120 days with the stand-in,
#                        once with --till=steward and once with none; prints one "[GROW] TILLPROOF"
#                        line (land marked and tilled in each) and fails unless steward marks and tills
#                        land and none does not
#   --winter=tools       the stand-in turns the tool reserve (W1) on once it unlocks (C1); default none
#   --wells=dig          under --meta=urb1_water, the stand-in also digs wells (dig_wells); default
#                        none, the no-wells stand-in
#   --seasonal           also a SEASON line at each season's end (HARN2): farms and proper workplaces
#                        worked by hand, tools (community, families), firewood and cold family-days,
#                        food stores (families' own, the community's), hungry family-days, clothing side
#                        work. A YEAR line carries the year's four of them under "seasons".
#   --wood-readings=off  without the "[GROW] WOOD" line's readings (WOOD2M: plans by kind each month,
#                        families gathering, wood's price, culture tallies, the first cold day); on by
#                        default; the readings change nothing in the town (checked by playing both)
# YEAR lines (HARN2) also say who left and died in the year by cause ("departures", "deaths": people
# and families by cause; a departing family's cause is its dominant hardship reason, last seen: hunger,
# cold, rough_housing, unsheltered, crowding, overwork; "no_hardship" when none was seen, as with a
# newcomer turned away, who is counted among the departures), families in temporary shelter, homes free,
# and the clothing readings (see measure_cloth, IND1M). LIMIT also detects "collapse" (people down by
# a third or more from the year's peak) with the dominant cause and the stores at that moment.
# FUEL1 (BOOM1 fix 0): stores give the wood by owner (the community's, families', and the woodcutters'
# families' part of it) and fuel days by owner; a SEASON line also gives the tools made in the season;
# LIMIT also detects "cold_hearths" (hearths short on COLD_HEARTHS_SHORT_DAYS or more days of a month
# while families' own wood exceeds the community's: BOOM1's wood wall, before a collapse).
# Lines (JSON): "[GROW] SNAP" the first time a town reaches each target; "[GROW] LIMIT" the first
# binding limit detected (see check_limits), when it binds; "[GROW] END" at the run's end or when
# the town empties, with every limit's first day; "[GROW] REPEAT" with --repeat. Readings under
# "cost_ms" are wall-clock time and differ from run to run.

const Divergence = preload("res://tests/sim/divergence_check.gd")
const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")
const Layouts = preload("res://tests/sim/residential_layouts.gd")

# "In reach of the town": tiles within this straight distance of the stockpile's middle. A family
# walking 25 tiles each way on open ground spends a tenth of its day (2 x 25 of DAY_EFFORT_TILES),
# about where a field or a felling site stops paying for the walk. A reading of this check only.
const REACH_TILES: float = 25.0
# Windows of the rolling readings, in days.
const FOOD_WINDOW_DAYS: int = 90
# The whole-year window of food made against eaten (HARN1: the 90-day window always ended in winter).
const FOOD_YEAR_WINDOW_DAYS: int = 365
const YEAR_DAYS: int = 360
const MONTH_DAYS: int = 30
# The growth stand-in keeps this many spots for a home free beyond the families waiting for one
# (and two more per family the boom may bring each month), marking at most MAX_MARKS blocks a week.
const LAND_MARGIN: int = 3
const MAX_MARKS: int = 3
# The boom's arrival rolls use month indices far beyond any natural one, so they never repeat a
# natural roll's draws: BOOM_MONTH_BASE + month * BOOM_SLOTS + k.
const BOOM_MONTH_BASE: int = 1000000
const BOOM_SLOTS: int = 100
# Limits (check_limits). A stock below this share of what its water or woods hold, with families
# working it, is depleted; open ground below this share of the map's ground is a full map; an
# arrival blocker that holds this many months running binds.
const STOCK_DEPLETED: float = 0.2
const MAP_FULL_OPEN_SHARE: float = 0.05
const BLOCKER_MONTHS: int = 6
# GEO1a's water lens marks homes farther than this from water (the water reading, URB1).
const WATER_FAR_TILES: float = 10.0
# --wells=dig (URB1a's well-digging stand-in): monthly, under urb1_water, a well where a block of
# homes (WELL_BLOCK tiles square) has the highest median water share above WELL_DIG_SHARE, nearest
# the block's middle, one well building at a time (brief URB1, the decision-matters measure).
const WELL_BLOCK: int = 7
const WELL_DIG_SHARE: float = 0.12
const WELL_SEARCH_TILES: int = 6
# Collapse (HARN2): people at or below this share of the peak in the last year (monthly readings), the
# peak being at least COLLAPSE_MIN_PEOPLE, is a boom town that busted. TM2 found the limit detector
# said "none" in every run because check_limits was never reached monthly (URB1a's well block swallowed
# its call); it is monthly again.
const COLLAPSE_SHARE: float = 2.0 / 3.0
const COLLAPSE_MIN_PEOPLE: int = 10
const SEASON_DAYS: int = 90
# FUEL1: the cold_hearths limit (BOOM1 fix 0's threshold): short days in a month, at or above.
const COLD_HEARTHS_SHORT_DAYS: int = 20
const NO_REASON: String = "no_hardship"

var environments: Array[String] = ["balanced"]
var starts: int = 1
var from: int = 0
var only_seed: int = -1
var years: int = 30
var targets: Array[int] = [20, 100, 500, 2000]
var arrivals: int = 0
var metas: Array[String] = []
var compact: String = EconomyBalance.DEFAULT_COMPACT_PRESET
var repeat: bool = false
var yearly: bool = false
var seasonal: bool = false
# "growth" (the stand-in alone) or "led" (it also leads; see the options).
var player: String = "growth"
# "none" or "dig" (URB1a's well-digging stand-in).
var wells: String = "none"
# C1: "tools" turns the tool reserve (WinterOptions W1) on once its problem unlocks it, as a player
# answering its card would; "none" (default) never does.
var winter: String = "none"
var till: String = "steward"
var prove_till: bool = false
# WOOD2M: the family wood reckoning's readings (a "[GROW] WOOD" line at the end); --wood-readings=off
# plays the same town without them, to prove they change nothing.
var wood_readings: bool = true
# WOOD3: --wood-trace=<file> writes one JSON line a month for the town and each family with a wood gap
# (plan, gap, horizon, what it expected to draw, the supply by part), and then, a month later, what
# that family burned and how many days it was cold. Reads only; give-back of caches as sample_wood does.
var wood_trace_path: String = ""
var trace_file: FileAccess = null
var trace_pending: Array = []
var trace_cold: Dictionary = {}
var trace_prev: Dictionary = {}

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--environments="):
			environments.assign(argument.trim_prefix("--environments=").split(","))
		elif argument.begins_with("--starts="):
			starts = int(argument.trim_prefix("--starts="))
		elif argument.begins_with("--from="):
			from = int(argument.trim_prefix("--from="))
		elif argument.begins_with("--seed="):
			only_seed = int(argument.trim_prefix("--seed="))
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
		elif argument.begins_with("--targets="):
			targets.clear()
			for text: String in argument.trim_prefix("--targets=").split(","):
				targets.append(int(text))
			targets.sort()
		elif argument.begins_with("--arrivals="):
			arrivals = clampi(int(argument.trim_prefix("--arrivals=")), 0, BOOM_SLOTS - 1)
		elif argument.begins_with("--meta="):
			metas.assign(argument.trim_prefix("--meta=").split(","))
		elif argument.begins_with("--compact="):
			compact = argument.trim_prefix("--compact=")
		elif argument.begins_with("--player="):
			player = argument.trim_prefix("--player=")
		elif argument == "--repeat":
			repeat = true
		elif argument == "--yearly":
			yearly = true
		elif argument == "--seasonal":
			seasonal = true
		elif argument == "--prove-till":
			prove_till = true
		elif argument.begins_with("--till="):
			till = argument.trim_prefix("--till=")
		elif argument.begins_with("--wells="):
			wells = argument.trim_prefix("--wells=")
		elif argument.begins_with("--winter="):
			winter = argument.trim_prefix("--winter=")
		elif argument == "--wood-readings=off":
			wood_readings = false
		elif argument.begins_with("--wood-trace="):
			wood_trace_path = argument.trim_prefix("--wood-trace=")
	var groups: Dictionary = Divergence.classify(Divergence.collect_pool(), environments.has(Divergence.ORE_GROUP))
	var failed: bool = false
	if prove_till:
		quit(0 if prove_till_step((groups[environments[0]] as Array)[from]) else 1)
		return
	for environment: String in environments:
		if not groups.has(environment):
			push_error("unknown environment " + environment)
			failed = true
			continue
		var sites: Array = (groups[environment] as Array).slice(from, from + starts)
		for index in range(sites.size()):
			var site: Dictionary = sites[index]
			if only_seed >= 0 and int(site["seed"]) != only_seed:
				continue
			var label: String = "%s_%d" % [environment, from + index]
			var started: int = Time.get_ticks_msec()
			var lines: Array = play(site, from + index, label)
			print("[GROW]    (%s seed %d: %d years in %.0f s)" % [label, int(site["seed"]), years, (Time.get_ticks_msec() - started) / 1000.0])
			if repeat:
				var again: Array = play(site, from + index, label)
				var same: bool = lines == again
				failed = failed or not same
				print("[GROW] REPEAT " + JSON.stringify({"town": label, "seed": int(site["seed"]), "lines": lines.size(), "identical": same}))
	quit(1 if failed else 0)

# --- The till step, proved on a constructed case ---------------------------------------------------

# A founded town whose family wanted a field and found no land (FamilyInitiative.note_blocked, the call
# the game makes), played 120 days. With the steward the block is marked and families till it; without it
# nothing is. Returns whether both held.
func prove_till_step(site: Dictionary) -> bool:
	var result: Dictionary = {}
	for mode: String in ["steward", "none"]:
		till = mode
		var city: City = Divergence.found(site, from)
		Divergence.prepare_founders(city, "wise", from + int(site["seed"]))
		var state: Dictionary = {"player_acts": 0, "no_home_block_day": -1, "boom": {"came": 0, "blocked": {}}}
		state["marked_max"] = 0
		var scenario: Dictionary = Divergence.BASE.duplicate(true)
		scenario["each_day"] = func(town: City, day: int, _player) -> void:
			if day == 0:
				FamilyInitiative.note_blocked(town, town.households[0], Building.BUILDING_FARM)
			if day % 7 == 0:
				till_land(town, state)
			state["marked_max"] = maxi(int(state["marked_max"]), town.farmland.marked.size())
		StandInPlayerScript.new().play(city, scenario, 120)
		result[mode] = {"tiles_marked_at_most": int(state["marked_max"]), "tiles_tilled": city.farmland.tilled_count, "player_acts": int(state["player_acts"])}
	var ok: bool = int(result["steward"]["tiles_marked_at_most"]) > 0 and int(result["steward"]["tiles_tilled"]) > 0 		and int(result["none"]["tiles_marked_at_most"]) == 0 and int(result["none"]["tiles_tilled"]) == 0
	print("[GROW] TILLPROOF " + JSON.stringify({"seed": int(site["seed"]), "steward": result["steward"], "none": result["none"], "pass": ok}))
	return ok

# --- Playing a town ------------------------------------------------------------------------------

# One town for `years`, printing its lines as they happen. Returns the lines without their cost
# readings, for --repeat.
func play(site: Dictionary, start: int, label: String) -> Array:
	var city: City = Divergence.found(site, start)
	for meta: String in metas:
		city.set_meta(meta, true)
	if compact != "":
		TownCompact.set_preset(city, compact)
	# As the divergence check does for every player that doesn't choose the founders' trades.
	Divergence.prepare_founders(city, "led_wise" if player == "led" else "wise", start + int(site["seed"]))
	var state: Dictionary = {
		"label": label, "seed": int(site["seed"]), "lines": [], "reached": {}, "ended": false,
		"limits": {}, "limit_detail": {}, "blocker_streak": {"reason": "", "months": 0},
		"made_window": [], "need_window": [], "made_year": [], "need_year": [], "made_total": 0,
		"last_short": {}, "last_cold": {}, "events": [], "pops": {},
		"counters": {"departed": 0, "turned_away": 0, "ended": 0, "deaths": 0, "arrived": 0},
		"fuel_samples": [], "month_seen": 0, "no_home_block_day": -1,
		"boom": {"came": 0, "blocked": {}}, "player_acts": 0,
		"day_ms": [], "last_usec": Time.get_ticks_usec(),
		"cause_events": [], "snap": {}, "cause_counters": {}, "people_months": [],
		"season_acc": new_season_acc(), "seasons_year": [], "tools_made_seen": 0, "spoiled_seen_year": 0, "spoiled_seen_season": 0,
		"month_cold_family_days": 0, "month_family_days": 0,
		"wood": {"samples": [], "first_cold_day": -1, "culture": {}, "prev": {}, "recv": {}, "pend": {}, "coldm": {}, "acc": {"need": 0.0, "got": 0.0, "fd": 0}, "contracts": {}, "fb_season": -1, "fb_prev": 0},
	}
	var scenario: Dictionary = Divergence.BASE.duplicate(true)
	scenario["each_day"] = func(town: City, day: int, _player) -> void:
		on_day(town, day, state)
	StandInPlayerScript.new().play(city, scenario, years * YEAR_DAYS)
	if not bool(state["ended"]):
		report_wood(city, state)
		report_line(state, "END", measure(city, years * YEAR_DAYS - 1, state, "end"))
	if (state["limits"] as Dictionary).is_empty():
		report_line(state, "LIMIT", {"town": label, "seed": state["seed"], "limit": "none"})
	return state["lines"]

func on_day(town: City, day: int, state: Dictionary) -> void:
	# The day's cost: the tick, the month's household lifecycle and the stand-in's own loop, not this
	# check's measuring (the clock restarts at the end).
	var day_ms: Array = state["day_ms"]
	day_ms.append(float(Time.get_ticks_usec() - int(state["last_usec"])) / 1000.0)
	if day_ms.size() > MONTH_DAYS:
		day_ms.pop_front()
	if bool(state["ended"]):
		state["last_usec"] = Time.get_ticks_usec()
		return
	track_day(town, day, state)
	if wood_readings:
		read_wood_day(town, state)
	var month_index: int = int(town.resources.get("migration_month_index", 0))
	if month_index != int(state["month_seen"]):
		state["month_seen"] = month_index
		boom(town, month_index, state)
		if wells == "dig":
			dig_wells(town, state)
		if winter == "tools" and WinterOptions.is_unlocked(town, WinterOptions.W1) and not WinterOptions.is_on(town, WinterOptions.W1):
			WinterOptions.set_option(town, WinterOptions.W1, true)
		(state["fuel_samples"] as Array).append([day, town.fuel_short_days])
		check_limits(town, day, state)
		if wood_readings:
			sample_wood(town, day, state)
		if wood_trace_path != "":
			trace_wood(town, day)
	if wood_trace_path != "":
		trace_day(town)
	if TownWater.is_on(town) and int(state.get("first_well_day", -1)) < 0 and not TownWater.get_wells(town).is_empty():
		state["first_well_day"] = day
	if int(state.get("first_smelter_day", -1)) < 0 and IronLine.is_on(town) and (town.buildings.any(func(b: Building) -> bool: return IronLine.is_bloomery(b)) or town.construction.projects.any(func(p: ConstructionProject) -> bool: return BuildingTiers.get_base_type(p.building_type) == Building.BUILDING_BLOOMERY)):
		state["first_smelter_day"] = day
	if day % 7 == 0:
		grow_stand_in(town, day, state)
	if day % SEASON_DAYS == SEASON_DAYS - 1 and (yearly or seasonal):
		var season: Dictionary = measure_season(town, day, state)
		(state["seasons_year"] as Array).append(season)
		state["season_acc"] = new_season_acc()
		if seasonal:
			report_line(state, "SEASON", season)
	if yearly and day % YEAR_DAYS == YEAR_DAYS - 1:
		report_line(state, "YEAR", measure_year(town, day, state))
	var people: int = town.get_total_population()
	for target: int in targets:
		if people >= target and not (state["reached"] as Dictionary).has(target):
			state["reached"][target] = day
			report_line(state, "SNAP", measure(town, day, state, str(target)))
	if town.households.is_empty():
		state["ended"] = true
		check_limits(town, day, state)
		report_wood(town, state)
		report_line(state, "END", measure(town, day, state, "emptied"))
	state["last_usec"] = Time.get_ticks_usec()

# The day's readings that need history: food made and needed, who went hungry or cold, and who
# left or died.
func track_day(town: City, day: int, state: Dictionary) -> void:
	# Food made into the store (every workplace's output, the family's share and the community's:
	# TownCompact.deliver_output records both as "made") against what the town's people need to eat
	# a day when fed (City.get_food_consumption_for_population).
	var made_total: int = int((town._flows.get("food", {}) as Dictionary).get("made", 0))
	push_window(state["made_window"], float(made_total - int(state["made_total"])), FOOD_WINDOW_DAYS)
	state["made_total"] = made_total
	var eaten: float = float(town.get_food_consumption_for_population(town.get_total_population()))
	push_window(state["need_window"], eaten, FOOD_WINDOW_DAYS)
	push_window(state["made_year"], float(made_total - int(state.get("made_total_prev", 0))), FOOD_YEAR_WINDOW_DAYS)
	state["made_total_prev"] = made_total
	push_window(state["need_year"], eaten, FOOD_YEAR_WINDOW_DAYS)
	var acc: Dictionary = state["season_acc"]
	var snap: Dictionary = state["snap"]
	state["month_family_days"] = int(state["month_family_days"]) + town.households.size()
	for household: Household in town.households:
		if household.short_today:
			state["last_short"][household.id] = day
			acc["short_family_days"] = int(acc["short_family_days"]) + 1
		if household.cold_today:
			state["last_cold"][household.id] = day
			if int(state["wood"]["first_cold_day"]) < 0:
				state["wood"]["first_cold_day"] = day
			acc["cold_family_days"] = int(acc["cold_family_days"]) + 1
			state["month_cold_family_days"] = int(state["month_cold_family_days"]) + 1
		if household.secondary_activity == "clothing":
			acc["cloth_side_family_days"] = int(acc["cloth_side_family_days"]) + 1
		# HARN2: the hardship reason a family carries, kept while its points last, for the cause of a
		# departure (the family is gone when its departure is seen).
		var reason: String = get_hardship_reason(town, household)
		if reason != "":
			snap[household.id] = {"reason": reason, "contentment": household.contentment, "endurance": HomeLadder.get_endurance(household),
				"strain": FamilyAmbitions.get_waiting_strain(household) + TownRelease.get_strain(household), "rung": household.ladder_rung}
		elif household.hardship_points <= 0:
			snap.erase(household.id)
	if Industries.is_cloth_on(town):
		for building: Building in town.buildings:
			if BuildingTiers.get_base_type(building.type) == Building.BUILDING_WEAVER and building.has_worker():
				var key: String = "hand_loom_days" if building.is_tier0() else "weaver_workshop_days"
				acc[key] = int(acc[key]) + 1
	# Families gone since yesterday: the first of them (by id) as many as departed or were turned
	# away, then as many as hardship ended (their deaths are counted below), the rest old couples at
	# the end of their lives (their people count as deaths).
	var counters: Dictionary = state["counters"]
	var departed: int = int(town.resources.get("departed_households", 0)) + int(town.resources.get("turned_away_households", 0))
	var ended: int = town.households_ended_by_hardship
	var deaths: int = 0
	for cause: String in town.hardship_deaths:
		deaths += int(town.hardship_deaths[cause])
	var arrived: int = int(town.resources.get("arrived_households", 0))
	var now: Dictionary = {}
	for household: Household in town.households:
		now[household.id] = household.total_population
	var gone: Array = []
	for id: int in (state["pops"] as Dictionary).keys():
		if not now.has(id):
			gone.append(id)
	gone.sort()
	var leaving: int = departed - int(counters["departed"])
	var hardship_ended: int = ended - int(counters["ended"])
	var events: Array = state["events"]
	var cause_events: Array = state["cause_events"]
	for i in range(gone.size()):
		var people: int = int(state["pops"][gone[i]])
		if i < leaving:
			events.append([day, "departures", people])
			var seen: Dictionary = (state["snap"] as Dictionary).get(gone[i], {})
			cause_events.append([day, "departures", str(seen.get("reason", NO_REASON)), people, seen])
		elif i >= leaving + hardship_ended:
			events.append([day, "deaths", people])
			cause_events.append([day, "deaths", "old_age", people, {}])
	if deaths > int(counters["deaths"]):
		events.append([day, "deaths", deaths - int(counters["deaths"])])
	var cause_counters: Dictionary = state["cause_counters"]
	for cause: String in town.hardship_deaths:
		var more: int = int(town.hardship_deaths[cause]) - int(cause_counters.get(cause, 0))
		if more > 0:
			cause_events.append([day, "deaths", cause, more, {}])
		cause_counters[cause] = int(town.hardship_deaths[cause])
	for gone_id: int in gone:
		(state["snap"] as Dictionary).erase(gone_id)
	if arrived > int(counters["arrived"]):
		events.append([day, "arrivals", arrived - int(counters["arrived"])])
	while not events.is_empty() and int(events[0][0]) <= day - YEAR_DAYS:
		events.pop_front()
	while not cause_events.is_empty() and int(cause_events[0][0]) <= day - YEAR_DAYS:
		cause_events.pop_front()
	state["pops"] = now
	state["counters"] = {"departed": departed, "ended": ended, "deaths": deaths, "arrived": arrived}

static func push_window(window: Array, value: float, size: int) -> void:
	window.append(value)
	if window.size() > size:
		window.pop_front()

# The stressor: K more families from the region try to arrive this month, each through the game's
# own arrival (its blockers, its roll, the newcomer's petition). One that doesn't come goes back.
func boom(town: City, month_index: int, state: Dictionary) -> void:
	var tally: Dictionary = state["boom"]
	for k in range(arrivals):
		var roll_month: int = BOOM_MONTH_BASE + month_index * BOOM_SLOTS + k
		town.resources["regional_migrant_families"] = int(town.resources["regional_migrant_families"]) + 1
		var before: int = int(town.resources["arrived_households"])
		var blocker: String = HouseholdMigration.get_arrival_blocker(town, get_boom_family_size(town, roll_month))
		HouseholdMigration.resolve_arrival(town, 0, roll_month)
		if int(town.resources["arrived_households"]) > before:
			tally["came"] = int(tally["came"]) + 1
			continue
		town.resources["regional_migrant_families"] = maxi(0, int(town.resources["regional_migrant_families"]) - 1)
		var reason: String = blocker if blocker != "" else "not_drawn"
		tally["blocked"][reason] = int((tally["blocked"] as Dictionary).get(reason, 0)) + 1

# The size of the family resolve_arrival would roll for this month index (its first two draws),
# so the blocker tallied is the one it met.
static func get_boom_family_size(town: City, month_index: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([town.founding_seed, int(town.tile.x), int(town.tile.y), month_index, "arrival"])
	var newlywed: bool = rng.randi_range(0, 99) < HouseholdMigration.NEWLYWED_ARRIVAL_CHANCE
	return 2 + (0 if newlywed else rng.randi_range(1, 2))

# The growth stand-in's week, through the game's own controls only.
func grow_stand_in(town: City, day: int, state: Dictionary) -> void:
	if player == "led":
		Divergence.act_as_player(town, day, "led", state)
	# Newcomers welcomed and settlers' homes built; everything else, and the council, as the wise
	# player answers it.
	for record: Dictionary in town.petitions.duplicate():
		var kind: String = str(record["kind"])
		var choice: String = TownPetitions.WELCOME if kind == TownPetitions.NEWCOMER else (TownPetitions.BUILD_HOME if kind == TownPetitions.SETTLER else "")
		if choice != "" and TownPetitions.answer(town, int(record["id"]), choice):
			Divergence.note_act(state, "petition_%s_%s" % [kind, choice])
	Divergence.answer_petitions(town, state, "wise")
	# Under a boom, homes for the families it brings: one commissioned a week while fewer than K
	# stand empty or are building for no one (the settler petition's answer, TownPetitions).
	if arrivals > 0 and count_homes_ahead(town) < arrivals:
		var spot: Vector2i = TownPetitions.find_home_site(town)
		if spot.x >= 0 and town.construction.request_building(Building.BUILDING_HOUSE, spot, ConstructionProject.REQUESTED_BY_PLAYER) != null:
			Divergence.note_act(state, "commission_home")
	till_land(town, state)
	# Residential land ahead of demand: room for every family waiting and a margin.
	var waiting: Dictionary = count_waiting(town)
	var wanted: int = LAND_MARGIN + 2 * arrivals + int(waiting["unhoused"]) + int(waiting["without_site"]) + int(waiting["grown_children_waiting"])
	var room: int = HomeSites.count_room(town)
	var marks: int = 0
	while room < wanted and marks < MAX_MARKS:
		var block: Vector2i = HomeSites.find_home_block(town)
		if block.x < 0:
			if int(state["no_home_block_day"]) < 0:
				state["no_home_block_day"] = day
			break
		if HomeSites.mark(town, block, block + Vector2i(6, 6), HomeSites.LAND_PERMITTED) <= 0:
			break
		Divergence.note_act(state, "home_land")
		marks += 1
		room = HomeSites.count_room(town)

# HARN1: the stand-in tills as the steward does, by the divergence check's own rule and step (families
# who want fields and find no farmland: mark the most tillable block near the stockpile). A player
# act, never a reading, so it may use the town's caches.
func till_land(town: City, state: Dictionary) -> void:
	if till == "steward":
		Divergence.steward_till(town, state)

# URB1a's well-digging stand-in (--wells=dig), monthly under urb1_water: while no well is building,
# a well for the block of homes whose median water share is highest and above WELL_DIG_SHARE, on the
# open tile nearest the block's middle that takes one, put first in the building queue. Only the
# player's own controls (a planned common work and the queue).
func dig_wells(town: City, state: Dictionary) -> void:
	if not TownWater.is_on(town) or town.local_map.is_empty():
		return
	for project: ConstructionProject in town.construction.projects:
		if TownWater.is_well_type(project.building_type):
			return
	var blocks: Dictionary = {}
	# A family without a home yet fetches from the stockpile (TownLogistics.get_home_tile), so it counts there.
	for household: Household in town.households:
		var block: Vector2i = town.logistics.get_home_tile(household) / WELL_BLOCK
		if not blocks.has(block):
			blocks[block] = []
		(blocks[block] as Array).append(household.water_share)
	var best: Vector2i = Vector2i(-1, -1)
	var best_share: float = WELL_DIG_SHARE
	var keys: Array = blocks.keys()
	keys.sort()
	for block: Vector2i in keys:
		var share: float = median(blocks[block])
		if share > best_share:
			best = block
			best_share = share
	if best.x < 0:
		return
	var middle: Vector2i = best * WELL_BLOCK + Vector2i(WELL_BLOCK / 2, WELL_BLOCK / 2)
	var spot: Vector2i = Vector2i(-1, -1)
	var spot_distance: int = 1 << 30
	for y in range(middle.y - WELL_SEARCH_TILES, middle.y + WELL_SEARCH_TILES + 1):
		for x in range(middle.x - WELL_SEARCH_TILES, middle.x + WELL_SEARCH_TILES + 1):
			var tile: Vector2i = Vector2i(x, y)
			var distance: int = (tile - middle).length_squared()
			if distance < spot_distance and town.construction.is_inside(tile) and town.construction.validate(Building.BUILDING_WELL, tile)["is_valid"] == true:
				spot = tile
				spot_distance = distance
	if spot.x < 0:
		return
	var project: ConstructionProject = town.construction.request_building(Building.BUILDING_WELL, spot, ConstructionProject.REQUESTED_BY_PLAYER)
	if project != null:
		# As a player would: the well first in the queue (TownConstruction.prioritize).
		town.construction.prioritize(project.id)
		Divergence.note_act(state, "dig_well")

# Empty homes, and homes the player commissioned that are still building.
static func count_homes_ahead(town: City) -> int:
	var count: int = town.get_empty_house_building_ids().size()
	for project: ConstructionProject in town.construction.projects:
		if project.is_home() and project.requested_by == ConstructionProject.REQUESTED_BY_PLAYER:
			count += 1
	return count

# Families waiting for a home: without one, with none they can build (no site on the land set
# aside: TownConstruction.families_without_plot), and grown children who can't marry out for want
# of an empty house.
static func count_waiting(town: City) -> Dictionary:
	var unhoused: int = 0
	var children: int = 0
	var no_empty: bool = town.get_empty_house_building_ids().is_empty()
	for household: Household in town.households:
		unhoused += 1 if household.housing_status != Household.RESIDENCE_HOUSED else 0
		if no_empty:
			children += household.adult_children
	return {"unhoused": unhoused, "without_site": town.construction.families_without_plot, "grown_children_waiting": children}

# --- Limits --------------------------------------------------------------------------------------

# Monthly: the binding limits this check can detect, each noted on the first day it holds, and the
# first of them printed as LIMIT.
# - home_land: the stand-in has found no block left to set aside and no spot for a home is free;
# - arable_land: fewer free fertile tiles in reach than one field's footprint;
# - woods: less timber in reach than a year of the hearths' wood;
# - fish, game: the stock under STOCK_DEPLETED of what the water or woods hold, with families
#   working it;
# - map_full: open buildable ground under MAP_FULL_OPEN_SHARE of the map's ground;
# - arrivals_<blocker>: the game's own arrival blocker (HouseholdMigration.get_arrival_blocker)
#   the same BLOCKER_MONTHS months running (no empty house, food production too low, a shortage,
#   no families left in the region).
func check_limits(town: City, day: int, state: Dictionary) -> void:
	var saved: Dictionary = take_caches(town)
	var found: Dictionary = {}
	var collapse: Dictionary = detect_collapse(town, state)
	if not collapse.is_empty():
		found["collapse"] = collapse
	if town.households.is_empty():
		merge_limits(town, day, state, found)
		give_back_caches(town, saved)
		return
	if int(state["no_home_block_day"]) >= 0 and HomeSites.count_room(town) == 0:
		found["home_land"] = {"no_block_since": int(state["no_home_block_day"])}
	var land: Dictionary = measure_farmland(town)
	var field: Vector2i = town.construction.get_size(Building.BUILDING_FARM)
	if int(land["arable_left_in_reach"]) < field.x * field.y:
		found["arable_land"] = land
	var woods: Dictionary = measure_woods(town, state)
	var year_of_fuel: float = TownFuel.get_need_over(town, YEAR_DAYS)
	if float(woods["timber_in_reach"]) < year_of_fuel:
		found["woods"] = {"timber_in_reach": woods["timber_in_reach"], "year_of_fuel": snappedf(year_of_fuel, 0.1)}
	var stocks: Dictionary = measure_stocks(town)
	if int(stocks["fishers"]) > 0 and float(stocks["fish"]) < STOCK_DEPLETED:
		found["fish"] = stocks
	if int(stocks["hunters"]) > 0 and float(stocks["game"]) < STOCK_DEPLETED:
		found["game"] = stocks
	var ground: Dictionary = measure_ground(town)
	if float(ground["open"]) < MAP_FULL_OPEN_SHARE * float(ground["ground"]):
		found["map_full"] = ground
	var cold_hearths: Dictionary = detect_cold_hearths(town, state)
	if not cold_hearths.is_empty():
		found["cold_hearths"] = cold_hearths
	var blocker: String = HouseholdMigration.get_arrival_blocker(town)
	var streak: Dictionary = state["blocker_streak"]
	streak["months"] = int(streak["months"]) + 1 if blocker != "" and blocker == str(streak["reason"]) else (1 if blocker != "" else 0)
	streak["reason"] = blocker
	if int(streak["months"]) >= BLOCKER_MONTHS:
		found["arrivals_" + blocker] = {"months": int(streak["months"])}
	merge_limits(town, day, state, found)
	give_back_caches(town, saved)

# FUEL1 (BOOM1 fix 0): the wood wall. Hearths short on COLD_HEARTHS_SHORT_DAYS or more days of the
# month just ended (the monthly fuel samples) while families' own wood exceeds the community's, with
# the month's cold family-days and their share of its family-days. Clears the month's tallies.
static func detect_cold_hearths(town: City, state: Dictionary) -> Dictionary:
	var cold_days: int = int(state["month_cold_family_days"])
	var family_days: int = int(state["month_family_days"])
	state["month_cold_family_days"] = 0
	state["month_family_days"] = 0
	var samples: Array = state["fuel_samples"]
	var short: int = town.fuel_short_days - (int(samples[samples.size() - 2][1]) if samples.size() > 1 else 0)
	var community: int = TownLedger.get_community(town, "wood")
	var families: int = TownLedger.get_shares_total(town, "wood")
	if short < COLD_HEARTHS_SHORT_DAYS or families <= community:
		return {}
	var stores: Dictionary = measure_stores(town)
	return {"short_days_month": short, "cold_family_days_month": cold_days, "cold_share_month": snappedf(float(cold_days) / maxf(1.0, float(family_days)), 0.001),
		"wood_community": community, "wood_families": families, "wood_woodcutters": stores["wood_woodcutters"], "fuel_days_community": stores["fuel_days_community"]}

# Notes each limit found on the first day it holds; the first of all is printed as LIMIT.
func merge_limits(town: City, day: int, state: Dictionary, found: Dictionary) -> void:
	var limits: Dictionary = state["limits"]
	var first: bool = limits.is_empty()
	var collapsed_now: bool = false
	for limit: String in found.keys():
		if not limits.has(limit):
			limits[limit] = day
			state["limit_detail"][limit] = found[limit]
			collapsed_now = collapsed_now or limit == "collapse"
	if (first and not limits.is_empty()) or collapsed_now:
		# The first limit, and a collapse whenever it first comes (HARN2), each printed once.
		var limit_name: String = limits.keys()[0] if first else "collapse"
		report_line(state, "LIMIT", {"town": state["label"], "seed": state["seed"], "limit": limit_name, "day": day, "year": snappedf(float(day) / YEAR_DAYS, 0.01),
			"people": town.get_total_population(), "households": town.households.size(), "detail": found[limit_name], "also_now": found.keys()})

# HARN2: a collapse is people down to COLLAPSE_SHARE of the peak of the last year's monthly readings
# or less, from a peak of at least COLLAPSE_MIN_PEOPLE. Records the year's departures and deaths by
# cause, the dominant one, and the stores and shelter at that moment. Called monthly by check_limits,
# so it also notes this month's people.
func detect_collapse(town: City, state: Dictionary) -> Dictionary:
	var people: int = town.get_total_population()
	var months: Array = state["people_months"]
	months.append(people)
	if months.size() > 13:
		months.pop_front()
	var peak: int = 0
	var months_ago: int = 0
	for i in range(months.size()):
		if int(months[i]) >= peak:
			peak = int(months[i])
			months_ago = months.size() - 1 - i
	if peak < COLLAPSE_MIN_PEOPLE or float(people) > COLLAPSE_SHARE * float(peak):
		return {}
	var left: Dictionary = tally_causes(state, "departures")
	var died: Dictionary = tally_causes(state, "deaths")
	var dominant: String = ""
	var dominant_people: int = 0
	for entry: Array in [["departure", left], ["death", died]]:
		var by_cause: Dictionary = (entry[1] as Dictionary)["by_cause"]
		for cause: String in by_cause.keys():
			var count: int = int((by_cause[cause] as Dictionary)["people"])
			if count > dominant_people:
				dominant_people = count
				dominant = "%s:%s" % [entry[0], cause]
	return {"peak": peak, "people": people, "peak_months_ago": months_ago, "dominant_cause": dominant, "departures_last_year": left, "deaths_last_year": died,
		"stores": measure_stores(town), "shelter": measure_shelter(town)}

# --- Readings ------------------------------------------------------------------------------------

func measure(town: City, day: int, state: Dictionary, at: String) -> Dictionary:
	var saved: Dictionary = take_caches(town)
	var m: Dictionary = {"town": state["label"], "seed": state["seed"], "player": player, "arrivals_option": arrivals, "at": at, "day": day, "year": snappedf(float(day) / YEAR_DAYS, 0.01),
		"people": town.get_total_population(), "households": town.households.size()}
	var adults: int = 0
	for household: Household in town.households:
		adults += household.working_adults
	m["working_adults"] = adults
	# Food over the last FOOD_WINDOW_DAYS: made a day, needed a day, their ratio, made per working adult.
	var made: float = sum(state["made_window"]) / maxf(1.0, (state["made_window"] as Array).size())
	var need: float = sum(state["need_window"]) / maxf(1.0, (state["need_window"] as Array).size())
	# The 90-day window usually falls in winter at a year's end (FOOD1); ratio_365d is the whole year.
	var made_year: float = sum(state["made_year"]) / maxf(1.0, (state["made_year"] as Array).size())
	var need_year: float = sum(state["need_year"]) / maxf(1.0, (state["need_year"] as Array).size())
	m["food"] = {"made_per_day_90d": snappedf(made, 0.01), "needed_per_day_90d": snappedf(need, 0.01), "ratio_90d": snappedf(made / maxf(0.01, need), 0.001),
		"made_per_day_365d": snappedf(made_year, 0.01), "needed_per_day_365d": snappedf(need_year, 0.01), "ratio_365d": snappedf(made_year / maxf(0.01, need_year), 0.001),
		"per_working_adult_90d": snappedf(made / maxf(1.0, adults), 0.001), "food_days": snappedf(FamilyInitiative.get_food_days(town), 0.1)}
	# Families short of food or cold on at least one day of the last month.
	m["hungry_families_30d"] = count_recent(town, state["last_short"], day)
	m["cold_families_30d"] = count_recent(town, state["last_cold"], day)
	# People who died (hardship, and old couples at their lives' end), people who left (departed
	# or turned away), and families who arrived, in the last year, per 100 people now.
	var year: Dictionary = {"deaths": 0, "departures": 0, "arrivals": 0}
	for event: Array in state["events"]:
		year[event[1]] = int(year[event[1]]) + int(event[2])
	var per_100: float = 100.0 / maxf(1.0, town.get_total_population())
	m["last_year_per_100"] = {"deaths": snappedf(year["deaths"] * per_100, 0.01), "departures": snappedf(year["departures"] * per_100, 0.01), "arriving_families": snappedf(year["arrivals"] * per_100, 0.01)}
	m["travel"] = measure_travel(town)
	m["woods"] = measure_woods(town, state)
	m["stocks"] = measure_stocks(town)
	m["pasture"] = measure_pasture(town)
	m["farmland"] = measure_farmland(town)
	m["ground"] = measure_ground(town)
	m["water"] = measure_water(town)
	(m["water"] as Dictionary)["first_well_day"] = int(state.get("first_well_day", -1))
	m["waiting_for_home"] = count_waiting(town)
	m["tools"] = {"stock": int(town.resources.get("tools", 0)), "per_working_adult": snappedf(float(town.resources.get("tools", 0)) / maxf(1.0, adults), 0.01)}
	m.merge(measure_work(town))
	m["boom"] = (state["boom"] as Dictionary).duplicate(true)
	m["arrived_all"] = int(town.resources.get("arrived_households", 0))
	m["petitions"] = town.petition_counts.duplicate()
	m["player_acts"] = int(state.get("player_acts", 0))
	m["limits"] = (state["limits"] as Dictionary).duplicate()
	m["cloth"] = measure_cloth(town, state)
	m["pottery"] = measure_pottery(town, state)
	var times: Array = (state["day_ms"] as Array).duplicate()
	times.sort()
	m["cost_ms"] = {"day_mean_30": snappedf(sum(times) / maxf(1.0, times.size()), 0.01), "day_max_30": snappedf(float(times[-1]) if not times.is_empty() else 0.0, 0.01)}
	give_back_caches(town, saved)
	return m

# Readings must never change the game (TOOLS2). Some of the game's helpers keep what they found
# until the town changes in a way they watch, and the game later reuses it: TownWoodland keeps a
# woodcutter's cutting target until the woods change, though routes change meanwhile. A reading
# that asks on a day the game wouldn't (a SNAP at one more target) left its answer for the game to
# use, so --targets changed a town's course (TOOLS1: seed 190248778 diverged after day 209). Every
# reading (measure, check_limits) takes these caches first and gives them back as they were, so
# the game finds exactly what it would have without the reading.
static func take_caches(town: City) -> Dictionary:
	return {
		"cut_targets": town.woodland._cut_targets.duplicate(), "cut_version": town.woodland._cut_targets_version,
		"store": town.logistics.store_cache.duplicate(), "commute": town.logistics.commute_cache.duplicate(),
		"site": town.logistics.site_cache.duplicate(), "cache_version": town.logistics.cache_version,
		"reach": town.land._reach.duplicate(), "reach_version": town.land._reach_version,
		"shared_reach": town.land._shared_reach.duplicate(), "shared_reach_key": town.land._shared_reach_key,
		"capacity": town.land._capacity.duplicate(), "capacity_key": town.land._capacity_key,
	}

static func give_back_caches(town: City, saved: Dictionary) -> void:
	town.woodland._cut_targets = saved["cut_targets"]
	town.woodland._cut_targets_version = int(saved["cut_version"])
	town.logistics.store_cache = saved["store"]
	town.logistics.commute_cache = saved["commute"]
	town.logistics.site_cache = saved["site"]
	town.logistics.cache_version = int(saved["cache_version"])
	town.land._reach = saved["reach"]
	town.land._reach_version = int(saved["reach_version"])
	town.land._shared_reach = saved["shared_reach"]
	town.land._shared_reach_key = int(saved["shared_reach_key"])
	town.land._capacity = saved["capacity"]
	town.land._capacity_key = int(saved["capacity_key"])

# A year's end, for --yearly: people, food made against needed over the last FOOD_WINDOW_DAYS, tools
# held by the community and by families, proper workplaces worked and how many by hand or worn
# (condition below half), and toolmakers worked and standing empty.
# The iron line (C3a): smelters standing and worked by kind, a project for one, iron made, worked by the
# toolmakers and held, and the first day a smelter stood or was begun.
func measure_iron(town: City, state: Dictionary) -> Dictionary:
	var smelters: Dictionary = {}
	for building: Building in town.buildings:
		if IronLine.is_bloomery(building):
			var key: String = building.type + ("" if building.has_worker() else "_empty")
			smelters[key] = int(smelters.get(key, 0)) + 1
	var building_one: int = 0
	for project: ConstructionProject in town.construction.projects:
		building_one += 1 if BuildingTiers.get_base_type(project.building_type) == Building.BUILDING_BLOOMERY else 0
	var iron: Dictionary = {"smelters": smelters, "projects": building_one, "made": IronLine.get_made_total(town), "worked": int(town.iron_line.get("worked", 0)),
		"held": int(town.resources.get(IronLine.IRON, 0)), "held_community": TownLedger.get_community(town, IronLine.IRON), "first_smelter_day": int(state.get("first_smelter_day", -1)),
		"iron_tiles": count_iron_tiles(town)}
	# C3b (c3_iron_line): the mines and colliers standing and worked by kind, ore and charcoal made, bars of
	# bought inputs, and last month's line note.
	if IronLine.is_split(town):
		var stages: Dictionary = {}
		for building: Building in town.buildings:
			if IronLine.is_mine(building) or IronLine.is_collier(building):
				var key: String = building.type + ("" if building.has_worker() else "_empty")
				stages[key] = int(stages.get(key, 0)) + 1
		var last: Dictionary = town.iron_line.get("last_month", {})
		iron["colliers"] = measure_colliers(town)
		iron.merge({"stages": stages, "ore_made": int(town.iron_line.get("ore_made", 0)), "charcoal_made": int(town.iron_line.get("charcoal_made", 0)),
			"made_bought": int(town.iron_line.get("made_bought", 0)), "bought_days": int(last.get("bought_days", 0)), "self_days": int(last.get("self_days", 0)),
			"waits": {"ore": int(last.get("wait_ore", 0)), "charcoal": int(last.get("wait_charcoal", 0)), "iron": int(last.get("wait_iron", 0)), "smith": int(last.get(IronLine.SMITH_WAITS, 0))}})
	return iron

# What sets each worked collier's pace (City.apply_building_output_modifiers' factors), and charcoal by
# owner: whether it is hand work, felling, hands, its learning, its effort or its day.
static func measure_colliers(town: City) -> Dictionary:
	var paces: Array = []
	for building: Building in town.buildings:
		if not IronLine.is_collier(building) or building.assigned_household_id < 0:
			continue
		var family: Household = town.get_household_by_id(building.assigned_household_id)
		paces.append({"type": building.type, "by_hand": building.is_working_by_hand(), "condition": building.maintenance_level,
			"felling": snappedf(town.woodland.get_felling_factor(building), 0.01), "hands": snappedf(town.get_family_labor_factor(family), 0.01),
			"time": snappedf(town.get_work_time_factor(building), 0.01), "skill": snappedf(HouseholdEconomy.get_output_factor(town, family, building.type), 0.01),
			"effort": snappedf(HouseholdEffort.get_output_factor(town, family), 0.01), "today": town.get_current_building_output_amount(building)})
	return {"paces": paces, "held": int(town.resources.get(IronLine.CHARCOAL, 0)), "community": TownLedger.get_community(town, IronLine.CHARCOAL)}

static func count_iron_tiles(town: City) -> int:
	var count: int = 0
	for row: Array in town.local_map:
		for tile: Dictionary in row:
			count += 1 if TownDeposits.is_deposit(tile, TownDeposits.IRON) else 0
	return count

func measure_year(town: City, day: int, state: Dictionary) -> Dictionary:
	var saved: Dictionary = take_caches(town)
	var adults: int = 0
	for household: Household in town.households:
		adults += household.working_adults
	var made: float = sum(state["made_window"]) / maxf(1.0, (state["made_window"] as Array).size())
	var need: float = sum(state["need_window"]) / maxf(1.0, (state["need_window"] as Array).size())
	var proper: int = 0
	var by_hand: int = 0
	var worn: int = 0
	var toolmakers: int = 0
	var toolmakers_empty: int = 0
	for building: Building in town.buildings:
		if FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_TOOLS:
			toolmakers += 1 if building.has_worker() else 0
			toolmakers_empty += 0 if building.has_worker() else 1
		if not building.needs_maintenance() or not building.has_worker():
			continue
		proper += 1
		by_hand += 1 if building.is_working_by_hand() else 0
		worn += 1 if building.maintenance_level < 50 else 0
	# Families' tools by the work of the family holding them.
	var tools_by_work: Dictionary = {}
	for household: Household in town.households:
		var held: int = TownLedger.get_share(household, "tools")
		if held > 0:
			var work: String = TownDemographics.occupation_of(town, household)
			tools_by_work[work] = int(tools_by_work.get(work, 0)) + held
	var m: Dictionary = {"town": state["label"], "seed": state["seed"], "day": day, "year": roundi(float(day + 1) / YEAR_DAYS),
		"people": town.get_total_population(), "households": town.households.size(), "working_adults": adults,
		"food_ratio_90d": snappedf(made / maxf(0.01, need), 0.001), "food_ratio_365d": snappedf(sum(state["made_year"]) / maxf(0.01, sum(state["need_year"])), 0.001),
		"food_per_working_adult_90d": snappedf(made / maxf(1.0, adults), 0.001),
		"tools": {"stock": int(town.resources.get("tools", 0)), "community": TownLedger.get_community(town, "tools"), "families": TownLedger.get_shares_total(town, "tools"), "families_by_work": tools_by_work},
		"proper_workplaces_worked": proper, "by_hand": by_hand, "worn": worn, "toolmakers": toolmakers, "toolmakers_empty": toolmakers_empty,
		"market_traded": town.market_traded.duplicate(), "market_prices": town.market_prices.duplicate(),
		"market_trace": measure_market_trace(town)}
	# HARN2: who left and died by cause in the year, shelter and homes free, stores, clothing, seasons.
	m["departures"] = tally_causes(state, "departures")
	m["deaths"] = tally_causes(state, "deaths")
	m["shelter"] = measure_shelter(town)
	m["stores"] = measure_stores(town)
	m["cloth"] = measure_cloth(town, state)
	m["pottery"] = measure_pottery(town, state)
	m["woods"] = measure_woods(town, state)
	# C3a (meta "c3_iron"): only when the iron line is on, so other runs' lines are as before.
	if IronLine.is_on(town):
		m["iron"] = measure_iron(town, state)
	var year_pottery: Dictionary = m["pottery"]
	year_pottery["food_spoiled"] = town.food_spoiled - int(state["spoiled_seen_year"])
	state["spoiled_seen_year"] = town.food_spoiled
	m["seasons"] = state["seasons_year"]
	state["seasons_year"] = []
	give_back_caches(town, saved)
	return m

# --- WOOD2M readings (read the town's saved plans and prices; give back any cache they fill) ---------

# Values and stances the culture check splits the autumn's plans by (WOOD2's culture terms).
const WOOD_CULTURE_VALUES: Array[String] = ["self_reliant", "hands_on", "common_stores"]

# Monthly: the plans by kind, families gathering and woodcutter families, wood's price, the gaps and
# the buy plans that could not pay their gap from the food they have to spare (the food budget at this
# reading, after the month's market day), the wood made and traded so far; and in the autumn months
# (the 7th to 9th of the year) the plan kind by value held and by draw stance, for families with a gap.
func sample_wood(town: City, day: int, state: Dictionary) -> void:
	var saved: Dictionary = take_caches(town)
	var wood: Dictionary = state["wood"]
	var month_of_year: int = (town.get_day_of_year() - 1) / MONTH_DAYS
	var plans: Dictionary = {"none": 0, "have": 0, "make": 0, "buy": 0, "work": 0, "draw": 0}
	var gathering: int = 0
	var woodcutters: int = 0
	var gap_total: int = 0
	var buy_plans: int = 0
	var buy_short: int = 0
	var buy_broke: int = 0
	var price: float = TownMarket.get_price(town, "wood")
	var autumn: bool = month_of_year >= 6 and month_of_year <= 8
	var culture: Dictionary = wood["culture"]
	for household: Household in town.households:
		var plan: String = household.wood_plan if household.wood_plan != "" else "none"
		plans[plan] = int(plans[plan]) + 1
		gathering += 1 if household.secondary_activity == TownInfluence.ACTIVITY_WOOD else 0
		var holding: Building = FamilyInitiative.get_holding(town, household)
		woodcutters += 1 if holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_WOOD else 0
		gap_total += household.wood_gap
		if household.wood_plan == FamilyWood.BUY:
			buy_plans += 1
			var afford: int = int(floor(TownMarket.get_food_budget(town, household) / maxf(price, EconomyBalance.WOOD_PRICE_EPSILON)))
			buy_short += 1 if afford < household.wood_gap else 0
			buy_broke += 1 if afford <= 0 else 0
		if autumn and (household.wood_plan == FamilyWood.MAKE or household.wood_plan == FamilyWood.BUY or household.wood_plan == FamilyWood.WORK or household.wood_plan == FamilyWood.DRAW):
			var keys: Array[String] = ["stance:" + TownRelease.get_stance(town, household)]
			for value_id: String in WOOD_CULTURE_VALUES:
				keys.append("%s:%s" % [value_id, "held" if HouseholdCharacter.get_strength(household, value_id) > 0 else "not"])
			for key: String in keys:
				var row: Dictionary = culture.get(key, {"make": 0, "buy": 0, "work": 0, "draw": 0})
				row[household.wood_plan] = int(row[household.wood_plan]) + 1
				culture[key] = row
	var choice: Dictionary = read_wood_choices(town, wood)
	var store_now: int = TownLedger.get_community(town, "wood")
	var daily_need: float = TownFuel.get_daily_need(town)
	var acc: Dictionary = wood["acc"]
	var hearth: Dictionary = {"need": snappedf(float(acc["need"]), 0.1), "got": snappedf(float(acc["got"]), 0.1), "fd": int(acc["fd"])}
	wood["acc"] = {"need": 0.0, "got": 0.0, "fd": 0}
	(wood["samples"] as Array).append({"day": day, "month": month_of_year, "covers_day": day - 1, "covers_month": (month_of_year + 11) % 12, "hearth": hearth, "choice": choice,
		"store": store_now, "daily_need": snappedf(daily_need, 0.01), "store_days": snappedf(float(store_now) / daily_need, 0.1) if daily_need > 0.0 else -1.0, "plans": plans, "gathering": gathering, "woodcutters": woodcutters,
		"gap": gap_total, "buy_plans": buy_plans, "buy_short": buy_short, "buy_broke": buy_broke,
		"price": snappedf(price, 0.0001), "base_price": snappedf(TownMarket.get_base_price("wood"), 0.0001),
		"wood_made": int((town._flows.get("wood", {}) as Dictionary).get("made", 0)), "wood_traded": int(town.market_traded.get("wood", 0)),
		"people": town.get_total_population(), "households": town.households.size(), "reach": read_wood_reach(town, wood),
		"work": read_wood_work(town, wood, state), "month_day_ms": snappedf(float((state["day_ms"] as Array)[-1]) if not (state["day_ms"] as Array).is_empty() else 0.0, 0.1)})
	give_back_caches(town, saved)

# WOOD4M: cutting on shares, read each month (reads only). Contract-holders (a camp and a share), those cutting
# today, contracts struck and lapsed since the last sample, the hands' shares, hands a camp holds; wood's price
# as it is and with only the paying families' demand (the work-planners' wants out of the demand, the same
# supply), and the food the community spent buying wood (WinterOptions' tally, summed over the seasons).
func read_wood_work(town: City, wood: Dictionary, state: Dictionary) -> Dictionary:
	var prev: Dictionary = wood["contracts"]
	var now: Dictionary = {}
	var shares: Array = []
	var cutting: int = 0
	var per_camp: Dictionary = {}
	var work_plans: int = 0
	var supply: int = 0
	var demand: int = 0
	var work_demand: int = 0
	for household: Household in town.households:
		work_plans += 1 if household.wood_plan == FamilyWood.WORK else 0
		var share: float = TownMarket.get_market_share(household)
		supply += int(scale_good(TownMarket.get_offers(town, household), share, "wood"))
		demand += int(scale_good(TownMarket.get_wants(town, household), share, "wood"))
		work_demand += int(floor(float(FamilyWood.get_work_want(town, household)) * share))
		if household.wood_plan == FamilyWood.WORK and household.wood_work_camp >= 0:
			now[household.id] = household.wood_work_camp
			shares.append(snappedf(household.wood_work_share, 0.001))
			cutting += 1 if household.secondary_activity == TownInfluence.ACTIVITY_WOOD else 0
			per_camp[household.wood_work_camp] = int(per_camp.get(household.wood_work_camp, 0)) + 1
	var made: int = 0
	var changed: int = 0
	for id: int in now.keys():
		if not prev.has(id):
			made += 1
		elif int(prev[id]) != int(now[id]):
			changed += 1
	var lapsed: int = 0
	var gone: int = 0
	for id: int in prev.keys():
		if not now.has(id):
			if town.get_household_by_id(id) == null:
				gone += 1
			else:
				lapsed += 1
	wood["contracts"] = now
	var base: float = TownMarket.get_base_price("wood")
	var price_all: float = -1.0
	var price_pay: float = -1.0
	if supply > 0 and demand > 0:
		price_all = base * sqrt(float(demand) / float(supply))
		price_pay = base * sqrt(float(maxi(0, demand - work_demand)) / float(supply)) if demand > work_demand else 0.0
	var tally: Dictionary = WinterOptions.peek_tally(town)
	var this_count: int = int((tally["this"] as Dictionary).get("food_for_bought", 0))
	var last_count: int = int((tally["last"] as Dictionary).get("food_for_bought", 0))
	var season: int = int(tally["season"])
	var spent: int = 0
	if int(wood["fb_season"]) < 0 or int(wood["fb_season"]) == season:
		spent = this_count - int(wood["fb_prev"])
	else:
		spent = last_count - int(wood["fb_prev"]) + this_count
	wood["fb_season"] = season
	wood["fb_prev"] = this_count
	var camp_hands: Array = per_camp.values()
	return {"work_plans": work_plans, "contracts": now.size(), "cutting": cutting, "made": made, "changed": changed, "lapsed": lapsed, "gone": gone, "shares": shares,
		"camps_held": per_camp.size(), "camp_hands": camp_hands, "demand": demand, "work_demand": work_demand, "supply": supply,
		"intake_day": snappedf(FamilyInitiative.get_working_output(town, TownInfluence.ACTIVITY_WOOD) * TownCompact.get_rate(town, "wood") * EconomyBalance.WOOD_SEASON_YIELD[town.get_season_index()], 0.01),
		"price_all": snappedf(price_all, 0.001), "price_pay": snappedf(price_pay, 0.001), "food_for_wood": maxi(0, spent)}

static func classify_work_out(reason: String) -> String:
	for pair: Array in [["wants food, not hands", "coin_minded"], ["kin and neighbours", "insular"], ["no home", "no_home"], ["no work of its own", "no_holding"], ["already cuts", "cutter"], ["no woodcutter works", "no_camp"], ["time it has to give", "walk"], ["worth more at its own", "own_work_worth"], ["no way to the camp", "no_route"], ["have their helpers", "full"], ["another way suits", "released"], ["grievance", "grievance"], ["little in the hands", "low_score"], ["clash", "clash"]]:
		if reason.contains(str(pair[0])):
			return str(pair[1])
	return "other"

static func scale_good(table: Dictionary, share: float, good: String) -> float:
	return floor(float(int(table.get(good, 0))) * share)

# WOOD4 S0: could cutting on shares at a woodcutter's camp help the families with a wood gap? Of the gap
# families (and of the cold ones, 10+ cold days last month): who has no home, no holding or hands (no side
# time to give), already cuts wood, or has side time; of those with side time, how many have woods near home
# (gathering open) and how many have a producing camp within a commute of 10 / 20 tiles, or at a felling
# factor of 0.5 or more. And the camps: how many produce, their felling factors, and their helper capacity
# (WOOD_HANDS_PER_CAMP = 2 in the brief). Reads only; clears the month's cold-day counts.
func read_wood_reach(town: City, wood: Dictionary) -> Dictionary:
	var coldm: Dictionary = wood["coldm"]
	var camps: Array = []
	for building: Building in town.woodland.get_woodcutters():
		var factor: float = town.woodland.get_felling_factor(building)
		camps.append({"center": TownLogistics.center_tile(building.tile, building.size), "factor": factor})
	var live: Array = camps.filter(func(c: Dictionary) -> bool: return float(c["factor"]) > 0.0)
	var row: Dictionary = {"camps": camps.size(), "camps_live": live.size(), "camps_f50": camps.filter(func(c: Dictionary) -> bool: return float(c["factor"]) >= 0.5).size(),
		"slots": live.size() * 2}
	for group: String in ["gap", "cold"]:
		var g: Dictionary = {"n": 0, "cutter": 0, "no_home": 0, "no_holding_or_hands": 0, "side": 0, "side_woods_near": 0, "side_camp10": 0, "side_camp20": 0, "side_camp_any": 0, "side_camp_f50": 0, "side_no_woods_camp10": 0}
		row[group] = g
	for household: Household in town.households:
		if household.wood_gap <= 0:
			continue
		var groups: Array[String] = ["gap"]
		if int(coldm.get(household.id, 0)) >= 10:
			groups.append("cold")
		for group: String in groups:
			var g: Dictionary = row[group]
			g["n"] = int(g["n"]) + 1
			var holding: Building = FamilyInitiative.get_holding(town, household)
			if household.residence_building_id < 0:
				g["no_home"] = int(g["no_home"]) + 1
			elif holding == null or household.labor_capacity <= 0:
				g["no_holding_or_hands"] = int(g["no_holding_or_hands"]) + 1
			elif HouseholdEconomy.get_holding_output(holding) == TownInfluence.ACTIVITY_WOOD:
				g["cutter"] = int(g["cutter"]) + 1
			else:
				g["side"] = int(g["side"]) + 1
				var woods_near: bool = HouseholdEconomy.get_woods_land(town, household) > 0.0
				g["side_woods_near"] = int(g["side_woods_near"]) + (1 if woods_near else 0)
				var home: Vector2i = town.logistics.get_home_tile(household)
				var nearest: float = INF
				var best_factor: float = 0.0
				for camp: Dictionary in live:
					nearest = minf(nearest, Vector2(camp["center"] - home).length())
					best_factor = maxf(best_factor, float(camp["factor"]))
				g["side_camp_any"] = int(g["side_camp_any"]) + (1 if not live.is_empty() else 0)
				g["side_camp10"] = int(g["side_camp10"]) + (1 if nearest <= 10.0 else 0)
				g["side_camp20"] = int(g["side_camp20"]) + (1 if nearest <= 20.0 else 0)
				g["side_camp_f50"] = int(g["side_camp_f50"]) + (1 if best_factor >= 0.5 else 0)
				g["side_no_woods_camp10"] = int(g["side_no_woods_camp10"]) + (1 if (not woods_near and nearest <= 10.0) else 0)
	coldm.clear()
	return row

# WOOD3 fix readings. Each day: what the hearths needed of wood and what they burned (their own and the
# store's, from the families' warmth counters, which the month's roll clears), and what each family
# received, for the calibration of the month's covers.
func read_wood_day(town: City, state: Dictionary) -> void:
	var wood: Dictionary = state["wood"]
	var prev: Dictionary = wood["prev"]
	var recv: Dictionary = wood["recv"]
	var acc: Dictionary = wood["acc"]
	var season: int = town.get_season_index()
	var on: bool = TownFuel.is_on(town)
	for household: Household in town.households:
		var total: float = household.warmth_own_month + household.warmth_store_month
		var before: float = float(prev.get(household.id, 0.0))
		var got: float = total - before if total >= before else total
		prev[household.id] = total
		var need: float = TownFuel.get_household_need(town, household, season) if on else 0.0
		got = clampf(got, 0.0, need)
		acc["need"] = float(acc["need"]) + need
		acc["got"] = float(acc["got"]) + got
		acc["fd"] = int(acc["fd"]) + 1
		recv[household.id] = float(recv.get(household.id, 0.0)) + got
		if household.cold_today:
			var coldm: Dictionary = wood["coldm"]
			coldm[household.id] = int(coldm.get(household.id, 0)) + 1

# Monthly, with the sample: last month's promised cover against what the families received (resolved,
# then the new month's promises written), and how many plans were real choices: families with a gap
# who had more than one way open, and of those the plan was not draw. Only with the reckoning on.
func read_wood_choices(town: City, wood: Dictionary) -> Dictionary:
	var recv: Dictionary = wood["recv"]
	var pend: Dictionary = wood["pend"]
	var promised: float = 0.0
	var received: float = 0.0
	for id: int in pend.keys():
		promised += float(pend[id])
		received += float(recv.get(id, 0.0))
	var row: Dictionary = {"cal_promised": snappedf(promised, 0.1), "cal_received": snappedf(received, 0.1), "cal_n": pend.size(),
		"gap_fm": 0, "multi_open": 0, "real": 0, "draw": 0, "make": 0, "buy": 0, "work": 0,
		"work_open": 0, "work_open_not_planned": 0, "work_out": {}, "multi_plans": {"make": 0, "buy": 0, "work": 0, "draw": 0}, "kinds_open": {"make": 0, "buy": 0, "work": 0, "draw": 0}}
	recv.clear()
	pend.clear()
	if not FamilyWood.is_on(town):
		return row
	var context: Dictionary = FamilyWood.get_context(town)
	var pool: Dictionary = FamilyWood.get_saved_pool(town)
	for household: Household in town.households:
		if household.wood_gap <= 0:
			continue
		var days: int = FamilyWood.get_horizon_days(household)
		var cover: float = FamilyWood.get_draw_cover(household, household.wood_gap, FamilyWood.get_cover_share(town, household, pool, context, days))
		pend[household.id] = cover / float(FamilyWood.get_horizon_months(household))
		var ways: Dictionary = FamilyWood.reckon(town, household, pool, context)["ways"]
		if ways.is_empty():
			continue
		var open: int = 0
		for kind: String in FamilyWood.get_ways(town):
			open += 1 if bool(ways[kind]["possible"]) else 0
			if bool(ways[kind]["possible"]):
				(row["kinds_open"] as Dictionary)[kind] = int((row["kinds_open"] as Dictionary).get(kind, 0)) + 1
		if ways.has(FamilyWood.WORK):
			if bool(ways[FamilyWood.WORK]["possible"]):
				row["work_open"] = int(row["work_open"]) + 1
				row["work_open_not_planned"] = int(row["work_open_not_planned"]) + (1 if household.wood_plan != FamilyWood.WORK else 0)
			else:
				var reason: String = str(ways[FamilyWood.WORK]["out"])
				var parts: PackedStringArray = [reason]
				if reason.begins_with("no woodcutter will take its hands ("):
					parts = reason.trim_prefix("no woodcutter will take its hands (").trim_suffix(")").split("; ")
				for part: String in parts:
					var key: String = classify_work_out(part)
					(row["work_out"] as Dictionary)[key] = int((row["work_out"] as Dictionary).get(key, 0)) + 1
		row["gap_fm"] = int(row["gap_fm"]) + 1
		if open > 1:
			row["multi_open"] = int(row["multi_open"]) + 1
			var mp: Dictionary = row["multi_plans"]
			if mp.has(household.wood_plan):
				mp[household.wood_plan] = int(mp[household.wood_plan]) + 1
			if household.wood_plan != FamilyWood.DRAW:
				row["real"] = int(row["real"]) + 1
		if row.has(household.wood_plan):
			row[household.wood_plan] = int(row[household.wood_plan]) + 1
	return row

# WOOD3 trace. Each day: the cold days and the warmth counters as the day ended (the month's counters
# clear at the roll, so the roll day's sample reads them from the day before).
func trace_day(town: City) -> void:
	for household: Household in town.households:
		if household.cold_today:
			trace_cold[household.id] = int(trace_cold.get(household.id, 0)) + 1
		trace_prev[household.id] = [household.warmth_own_month, household.warmth_store_month]

func trace_out(row: Dictionary) -> void:
	if trace_file == null:
		trace_file = FileAccess.open(wood_trace_path, FileAccess.WRITE)
	trace_file.store_line(JSON.stringify(row))

# Monthly, after the month's plans: first the outcome of last month's rows, then this month's town row
# and a row for each family with a gap.
func trace_wood(town: City, day: int) -> void:
	var saved: Dictionary = take_caches(town)
	var month_of_year: int = (town.get_day_of_year() - 1) / MONTH_DAYS
	for row: Dictionary in trace_pending:
		var id: int = int(row["id"])
		var warmth: Array = trace_prev.get(id, [0.0, 0.0])
		row["out_cold_days"] = int(trace_cold.get(id, 0))
		row["out_burned_own"] = snappedf(float(warmth[0]), 0.1)
		row["out_from_store"] = snappedf(float(warmth[1]), 0.1)
		var family: Household = town.get_household_by_id(id) if town.has_method("get_household_by_id") else null
		row["out_alive"] = family != null
		if family != null:
			row["out_share_end"] = TownLedger.get_share(family, "wood")
		trace_out(row)
	trace_pending.clear()
	trace_cold.clear()
	var context: Dictionary = FamilyWood.get_context(town)
	var drawing: int = 0
	var gaps: int = 0
	var gap_families: int = 0
	var make_open: int = 0
	var buy_open: int = 0
	for household: Household in town.households:
		if household.wood_plan == FamilyWood.DRAW:
			drawing += household.wood_gap
		gaps += household.wood_gap
		gap_families += 1 if household.wood_gap > 0 else 0
	var store: int = TownLedger.get_community(town, "wood")
	var held_back: int = TownRelease.get_held_back(town, "wood")
	trace_out({"kind": "town", "day": day, "month": month_of_year, "people": town.get_total_population(), "households": town.households.size(),
		"community": store, "held_back": held_back, "release": snappedf(TownRelease.get_release(town), 0.01), "coming": snappedf(TownFuel.get_coming_wood(town), 0.1),
		"supply": snappedf(FamilyWood.get_supply_over(town, 360), 0.1), "offered": int(context["offered"]), "gap_total": gaps, "gap_families": gap_families, "draw_gap": drawing,
		"daily_need_now": snappedf(TownFuel.get_daily_need(town), 0.1), "daily_need_winter": snappedf(TownFuel.get_daily_need(town, 3), 0.1),
		"reserve": TownFuel.get_reserve(town, "wood"), "fuel_short_days": town.fuel_short_days, "families_wood": TownLedger.get_shares_total(town, "wood"),
		"flows": (town._flows.get("wood", {}) as Dictionary).duplicate(), "price": snappedf(TownMarket.get_price(town, "wood"), 0.001)})
	for household: Household in town.households:
		if household.wood_gap <= 0:
			continue
		var pool: Dictionary = FamilyWood.get_saved_pool(town)
		var total: int = int(round(FamilyWood.get_pool_need(town, pool, FamilyWood.get_horizon_days(household))))
		var reckoning: Dictionary = FamilyWood.reckon(town, household, pool, context)
		var ways: Dictionary = reckoning["ways"]
		if ways.is_empty():
			# The live gap closed since the plan was made (the reckoning has nothing to weigh).
			trace_pending.append({"kind": "family", "day": day, "month": month_of_year, "id": household.id, "plan": household.wood_plan, "gap": household.wood_gap, "live_gap": 0})
			continue
		var row: Dictionary = {"kind": "family", "day": day, "month": month_of_year, "id": household.id, "people": household.total_population,
			"plan": household.wood_plan, "gap": household.wood_gap, "horizon": FamilyWood.get_horizon_months(household),
			"need": snappedf(FamilyWood.get_need(town, household), 0.1), "own_stock": snappedf(FamilyWood.get_own_stock(household), 0.1),
			"exp_cut": snappedf(FamilyWood.get_expected_cutting(town, household), 0.1),
			"cover": snappedf(FamilyWood.get_draw_cover(household, household.wood_gap, FamilyWood.get_cover_share(town, household, pool, context, FamilyWood.get_horizon_days(household))), 0.1),
			"draw_total": total, "stance": TownRelease.get_stance(town, household), "share": TownLedger.get_share(household, "wood"),
			"risk": HouseholdCharacter.get_axis(household, HouseholdCharacter.RISK)}
		for kind: String in FamilyWood.get_ways(town):
			var entry: Dictionary = ways[kind]
			row[kind + "_ok"] = bool(entry["possible"])
			row[kind + "_score"] = snappedf(float(entry["score"]), 0.01) if bool(entry["possible"]) else null
			row[kind + "_out"] = str(entry["out"])
		make_open += 1 if bool(ways[FamilyWood.MAKE]["possible"]) else 0
		buy_open += 1 if bool(ways[FamilyWood.BUY]["possible"]) else 0
		trace_pending.append(row)
	trace_out({"kind": "ways_open", "day": day, "month": month_of_year, "gap_families": gap_families, "make_open": make_open, "buy_open": buy_open})
	trace_file.flush()
	give_back_caches(town, saved)

# The run's WOOD line: the monthly samples, the first cold day (-1: never), and the culture tallies.
func report_wood(_town: City, state: Dictionary) -> void:
	if not wood_readings:
		return
	var wood: Dictionary = state["wood"]
	print("[GROW] WOOD " + JSON.stringify({"town": state["label"], "seed": state["seed"], "first_cold_day": wood["first_cold_day"], "culture": wood["culture"], "samples": wood["samples"]}))

# --- HARN2 readings (pure: they read, never change, the town) -------------------------------------

static func new_season_acc() -> Dictionary:
	return {"short_family_days": 0, "cold_family_days": 0, "cloth_side_family_days": 0, "hand_loom_days": 0, "weaver_workshop_days": 0}

# The hardship a family carries now, as HouseholdMigration.get_monthly_hardship_points counts it: the
# source worth the most points ("" when none), first of hunger, cold, unsheltered, rough_housing,
# crowding, overwork on a tie. Read from the family's public state.
static func get_hardship_reason(town: City, household: Household) -> String:
	var points: Dictionary = {}
	if HouseholdMigration.get_short_days(town, household) >= HouseholdMigration.HARDSHIP_SHORTAGE_DAYS:
		points["hunger"] = maxi(0, HouseholdMigration.HARDSHIP_SHORTAGE_POINTS + household.shortage_hardship_adjust)
	if household.cold_days_this_month >= EconomyBalance.HARDSHIP_COLD_DAYS:
		points["cold"] = EconomyBalance.COLD_HARDSHIP_POINTS
	if household.housing_status == Household.RESIDENCE_UNSHELTERED:
		points["unsheltered"] = HouseholdMigration.HARDSHIP_UNSHELTERED_POINTS
	if household.rough_housing_months > EconomyBalance.ROUGH_HOUSING_GRACE_MONTHS:
		points["rough_housing"] = CultureEffects.get_crowding_hardship_points(household.values)
	if household.housing_status == Household.RESIDENCE_HOUSED and household.total_population > HouseholdMigration.CROWDED_ABOVE_POPULATION:
		points["crowding"] = CultureEffects.get_crowding_hardship_points(household.values)
	if household.long_weeks_this_month >= EconomyBalance.OVERWORK_WEEKS:
		points["overwork"] = EconomyBalance.OVERWORK_HARDSHIP_POINTS
	var best: String = ""
	var best_points: int = 0
	for reason: String in ["hunger", "cold", "unsheltered", "rough_housing", "crowding", "overwork"]:
		if int(points.get(reason, 0)) > best_points:
			best = reason
			best_points = int(points[reason])
	return best

# The last year's departures or deaths by cause: {"people", "families", "by_cause": {cause: {"people",
# "families"}}} and, for departures, the family's mean contentment, home-ladder endurance and waiting
# strain (what moved its threshold) and the departures by rung.
# C1 trace (docs/CITIES_DIRECTION.md): who can pay for food at market or in an emergency sale. The
# emergency sales are the town's running count; the rest is today's: families with food to spare beyond
# their keep, the food they hold and keep back, and families holding under a month of their eating.
static func measure_market_trace(town: City) -> Dictionary:
	var can_pay: int = 0
	var budget: float = 0.0
	var held: int = 0
	var kept: int = 0
	var short: int = 0
	for household: Household in town.households:
		var spare: float = TownMarket.get_food_budget(town, household)
		can_pay += 1 if spare >= 1.0 else 0
		budget += spare
		held += TownLedger.get_share(household, "food")
		kept += TownMarket.get_keep(town, household, "food")
		short += 1 if float(TownLedger.get_share(household, "food")) < HouseholdEconomy.get_daily_need(household) * 30.0 else 0
	return {"emergency_sales": town.market_emergency_sales, "families_can_pay": can_pay, "food_budget": roundi(budget),
		"food_held": held, "food_kept": kept, "families_under_month": short, "food_community": TownLedger.get_community(town, "food"),
		"tools_flows": (town._flows.get("tools", {}) as Dictionary).duplicate(), "occupations": count_occupations(town),
		# C1b: what workshops bought of the community's goods since the last year line (empty with the meta off).
		"bought_inputs": FamilyMarket.take_bought_inputs(town)}

static func count_occupations(town: City) -> Dictionary:
	var counts: Dictionary = {}
	for household: Household in town.households:
		var work: String = TownDemographics.occupation_of(town, household)
		counts[work] = int(counts.get(work, 0)) + 1
	return counts

static func tally_causes(state: Dictionary, kind: String) -> Dictionary:
	var by_cause: Dictionary = {}
	var by_rung: Dictionary = {}
	var people: int = 0
	var families: int = 0
	var shifts: Dictionary = {"contentment": 0.0, "endurance": 0.0, "strain": 0.0, "seen": 0}
	for event: Array in state["cause_events"]:
		if str(event[1]) != kind:
			continue
		var entry: Dictionary = by_cause.get(str(event[2]), {"people": 0, "families": 0})
		entry["people"] = int(entry["people"]) + int(event[3])
		entry["families"] = int(entry["families"]) + 1
		by_cause[str(event[2])] = entry
		people += int(event[3])
		families += 1
		var seen: Dictionary = event[4]
		if not seen.is_empty():
			shifts["contentment"] = float(shifts["contentment"]) + float(seen["contentment"])
			shifts["endurance"] = float(shifts["endurance"]) + float(seen["endurance"])
			shifts["strain"] = float(shifts["strain"]) + float(seen["strain"])
			shifts["seen"] = int(shifts["seen"]) + 1
			by_rung[str(seen["rung"])] = int(by_rung.get(str(seen["rung"]), 0)) + 1
	var sorted: Dictionary = {}
	var keys: Array = by_cause.keys()
	keys.sort()
	for key: String in keys:
		sorted[key] = by_cause[key]
	var result: Dictionary = {"people": people, "families": families, "by_cause": sorted}
	if kind == "departures":
		var seen_count: float = maxf(1.0, float(shifts["seen"]))
		result["mean_contentment"] = snappedf(float(shifts["contentment"]) / seen_count, 0.01)
		result["mean_endurance"] = snappedf(float(shifts["endurance"]) / seen_count, 0.01)
		result["mean_waiting_strain"] = snappedf(float(shifts["strain"]) / seen_count, 0.01)
		result["by_rung"] = by_rung
	return result

# Families in temporary shelter or none, in rough housing, and homes free (empty houses; spots to build).
static func measure_shelter(town: City) -> Dictionary:
	var temporary: int = 0
	var unsheltered: int = 0
	var rough: int = 0
	for household: Household in town.households:
		temporary += 1 if household.housing_status == Household.RESIDENCE_TEMPORARY else 0
		unsheltered += 1 if household.housing_status == Household.RESIDENCE_UNSHELTERED else 0
		rough += 1 if town.is_household_in_rough_housing(household) else 0
	return {"temporary": temporary, "unsheltered": unsheltered, "rough_housing": rough,
		"empty_houses": town.get_empty_house_building_ids().size(), "home_spots_free": HomeSites.count_room(town)}

# What the town holds: food (families' own shares, the community's, and larders), firewood and the
# days it lasts at today's need (-1: nothing burns now), tools.
static func measure_stores(town: City) -> Dictionary:
	var larders: float = 0.0
	for household: Household in town.households:
		larders += household.larder
	var fuel_days: float = TownFuel.get_fuel_days(town)
	# FUEL1: the wood by owner. "fuel_days" stays the whole store's (comparable with HARN2's logs); under
	# a compact only the community's wood warms hearths beyond a family's own, so the days by owner tell
	# BOOM1's wood wall (wood in woodcutters' hands, hearths cold) from a bare store.
	var wood_community: int = TownLedger.get_community(town, "wood")
	var wood_families: int = TownLedger.get_shares_total(town, "wood")
	var wood_woodcutters: int = 0
	for household: Household in town.households:
		var holding: Building = FamilyInitiative.get_holding(town, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_WOOD:
			wood_woodcutters += TownLedger.get_share(household, "wood")
	var need: float = TownFuel.get_daily_need(town)
	return {"food": int(town.resources.get("food", 0)), "food_families": TownLedger.get_shares_total(town, "food"), "food_community": TownLedger.get_community(town, "food"),
		"larders": snappedf(larders, 0.1), "wood": int(town.resources.get("wood", 0)), "fuel_days": snappedf(fuel_days, 0.1) if fuel_days != INF else -1.0,
		"wood_community": wood_community, "wood_families": wood_families, "wood_woodcutters": wood_woodcutters,
		"fuel_days_community": snappedf(float(wood_community) / need, 0.1) if need > 0.0 else -1.0,
		"fuel_days_families": snappedf(float(wood_families) / need, 0.1) if need > 0.0 else -1.0,
		"fuel_reserve": TownFuel.get_reserve(town, "wood"),
		"tools_community": TownLedger.get_community(town, "tools"), "tools_families": TownLedger.get_shares_total(town, "tools")}

# A season's end (--seasonal, and a YEAR line's "seasons"): the winter tool wall and the winter
# shortfalls made visible. Farms (fields) and proper workplaces worked, how many by hand (the tools
# worn out or none: Building.is_working_by_hand), stores, and the season's family-days cold, short of
# food, and on clothing side work, with the days weavers' workplaces were worked.
func measure_season(town: City, day: int, state: Dictionary) -> Dictionary:
	var saved: Dictionary = take_caches(town)
	var farms: int = 0
	var farms_by_hand: int = 0
	var proper: int = 0
	var by_hand: int = 0
	for building: Building in town.buildings:
		if not building.has_worker():
			continue
		if TownLogistics.is_field(building):
			farms += 1
			farms_by_hand += 1 if building.is_working_by_hand() else 0
		if building.needs_maintenance():
			proper += 1
			by_hand += 1 if building.is_working_by_hand() else 0
	var m: Dictionary = {"town": state["label"], "seed": state["seed"], "day": day, "year": roundi(float(day + 1) / YEAR_DAYS), "season": town.get_season_index(),
		"people": town.get_total_population(), "households": town.households.size(),
		"farms_worked": farms, "farms_by_hand": farms_by_hand, "proper_workplaces_worked": proper, "by_hand": by_hand,
		"stores": measure_stores(town), "shelter": measure_shelter(town)}
	m.merge(state["season_acc"])
	# FUEL1: tools made in the season (the toolmakers' winter output).
	var tools_made: int = int((town._flows.get("tools", {}) as Dictionary).get("made", 0))
	m["tools_made"] = tools_made - int(state["tools_made_seen"])
	state["tools_made_seen"] = tools_made
	m["cloth"] = measure_cloth(town, state)
	m["pottery"] = measure_pottery(town, state)
	var season_pottery: Dictionary = m["pottery"]
	season_pottery["food_spoiled"] = town.food_spoiled - int(state["spoiled_seen_season"])
	state["spoiled_seen_season"] = town.food_spoiled
	give_back_caches(town, saved)
	return m

# IND1M: clothing made by source ("weaver" workshops, "hand_loom", "side_work": City.cloth_made), wool
# used and held, clothed homes (supplied in the last LADDER_SOFT_GOODS_KEEP_DAYS, or wearing their own
# cloth: HomeLadder.wears_own_still) as a share of homes and of people, garments worn from a family's
# own cloth, weaver workshops and hand looms built and worked, weaver families, and the families'
# own clothing in the store.
static func measure_cloth(town: City, _state: Dictionary) -> Dictionary:
	var wool_flows: Dictionary = town._flows.get("wool", {})
	var clothed: int = 0
	var clothed_people: int = 0
	var weaver_families: int = 0
	for household: Household in town.households:
		var supplied: bool = HomeLadder.wears_own_still(town, household) or (household.ladder_supplied.has(HomeLadder.CLOTHING) and town.construction.day - int(household.ladder_supplied[HomeLadder.CLOTHING]) <= EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS)
		if supplied:
			clothed += 1
			clothed_people += household.total_population
		weaver_families += 1 if TownDemographics.occupation_of(town, household) == "weaver" else 0
	var sheds: int = 0
	var sheds_worked: int = 0
	var looms: int = 0
	var looms_worked: int = 0
	for building: Building in town.buildings:
		if BuildingTiers.get_base_type(building.type) != Building.BUILDING_WEAVER:
			continue
		if building.is_tier0():
			looms += 1
			looms_worked += 1 if building.has_worker() else 0
		else:
			sheds += 1
			sheds_worked += 1 if building.has_worker() else 0
	return {"on": Industries.is_cloth_on(town), "made": town.cloth_made.duplicate(), "wool_used": absi(int(wool_flows.get("used", 0))), "wool_made": int(wool_flows.get("made", 0)),
		"wool_held": int(town.resources.get("wool", 0)), "clothing_held": int(town.resources.get("clothing", 0)), "clothing_families": TownLedger.get_shares_total(town, "clothing"),
		"own_clothing_worn": town.own_clothing_worn, "clothed_homes": clothed, "clothed_homes_share": snappedf(float(clothed) / maxf(1.0, town.households.size()), 0.001),
		"clothed_people_share": snappedf(float(clothed_people) / maxf(1.0, town.get_total_population()), 0.001),
		"weaver_workshops": sheds, "weaver_workshops_worked": sheds_worked, "hand_looms": looms, "hand_looms_worked": looms_worked, "weaver_families": weaver_families}

# HARN3 (IND1b): pots made by source ("potter" kilns, "firing_pit": City.pottery), the wood burned
# and clay used (a unit each per pot: POTTER_WOOD_PER_POT, TownDeposits), pots held, jars in use and
# jars broken (TownFood), furnished homes (household goods supplied today, as HomeLadder.record_day
# reads it) as a share of homes and of people, kilns and pits built and worked, potter families, and
# food spoiled so far ("food_spoiled_total"; YEAR and SEASON lines add "food_spoiled" for the period).
static func measure_pottery(town: City, _state: Dictionary) -> Dictionary:
	var made: Dictionary = (town.pottery.get("made", {}) as Dictionary).duplicate()
	var pots_made: int = 0
	for source: String in made:
		pots_made += int(made[source])
	var furnished: Dictionary = HomeLadder.get_supplied(town, GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS)
	var furnished_people: int = 0
	var potter_families: int = 0
	for household: Household in town.households:
		furnished_people += household.total_population if furnished.has(household.id) else 0
		potter_families += 1 if TownDemographics.occupation_of(town, household) == "potter" else 0
	var kilns: int = 0
	var kilns_worked: int = 0
	var pits: int = 0
	var pits_worked: int = 0
	for building: Building in town.buildings:
		if BuildingTiers.get_base_type(building.type) != Building.BUILDING_POTTER:
			continue
		if building.is_tier0():
			pits += 1
			pits_worked += 1 if building.has_worker() else 0
		else:
			kilns += 1
			kilns_worked += 1 if building.has_worker() else 0
	return {"on": Industries.is_pottery_on(town), "made": made,
		"wood_burned": pots_made * EconomyBalance.POTTER_WOOD_PER_POT, "wood_burned_kilns": int(made.get("potter", 0)) * EconomyBalance.POTTER_WOOD_PER_POT,
		"clay_used": pots_made, "pots_held": int(town.resources.get(Industries.POTTERY, 0)), "pot_families": TownLedger.get_shares_total(town, Industries.POTTERY),
		"jars_in_use": TownFood.get_jars_in_use(town), "jars_wanted": TownFood.get_jars_wanted(town), "jars_broken": int(town.pottery.get("broken", 0)),
		"furnished_homes": furnished.size(), "furnished_homes_share": snappedf(float(furnished.size()) / maxf(1.0, town.households.size()), 0.001),
		"furnished_people_share": snappedf(float(furnished_people) / maxf(1.0, town.get_total_population()), 0.001),
		"kilns": kilns, "kilns_worked": kilns_worked, "firing_pits": pits, "firing_pits_worked": pits_worked, "potter_families": potter_families,
		"food_spoiled_total": town.food_spoiled}

static func sum(values: Array) -> float:
	var total: float = 0.0
	for value in values:
		total += float(value)
	return total

static func median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])

static func count_recent(town: City, last_days: Dictionary, day: int) -> int:
	var count: int = 0
	for household: Household in town.households:
		if last_days.has(household.id) and int(last_days[household.id]) > day - MONTH_DAYS:
			count += 1
	return count

static func get_heart(town: City) -> Vector2:
	town.logistics.ensure_ready()
	return Vector2(Layouts.get_heart(town))

static func in_reach(heart: Vector2, x: int, y: int) -> bool:
	return Vector2(x, y).distance_to(heart) <= REACH_TILES

# The share of the working day each worked workplace loses to travel (TownLogistics.get_travel_share:
# hauling to the store and the walk from home): median and worst.
static func measure_travel(town: City) -> Dictionary:
	var shares: Array = []
	for building: Building in town.buildings:
		if building.is_production_building() and building.assigned_workers > 0:
			shares.append(town.logistics.get_travel_share(building))
	shares.sort()
	return {"workplaces": shares.size(), "median": snappedf(median(shares), 0.001), "worst": snappedf(float(shares[-1]) if not shares.is_empty() else 0.0, 0.001)}

# Timber standing on trees families may fell, in reach and on the whole map; how far each working
# woodcutter walks to the trees it cuts now (its middle to TownWoodland.get_cutting_target); and the
# hearths' short days, in the last year and in all.
static func measure_woods(town: City, state: Dictionary) -> Dictionary:
	var heart: Vector2 = get_heart(town)
	var in_reach_timber: int = 0
	var fellable_tiles: int = 0
	for y in range(town.local_map.size()):
		var row: Array = town.local_map[y]
		for x in range(row.size()):
			if town.woodland.is_fellable(Vector2i(x, y)) and in_reach(heart, x, y):
				in_reach_timber += TownWoodland.get_timber(row[x])
				fellable_tiles += 1
	var distances: Array = []
	var woodcutters: Array[Building] = town.woodland.get_woodcutters()
	for building: Building in woodcutters:
		var target: Vector2i = town.woodland.get_cutting_target(building)
		if target.x >= 0:
			distances.append(Vector2(target - TownLogistics.center_tile(building.tile, building.size)).length())
	# Fuel short days are sampled each month: the sample twelve months back is a year ago.
	var samples: Array = state["fuel_samples"]
	var year_ago: int = int(samples[samples.size() - 13][1]) if samples.size() > 12 else 0
	return {"timber_in_reach": in_reach_timber, "wooded_tiles_in_reach": fellable_tiles, "timber_on_map": town.woodland.get_standing_timber(),
		"woodcutters": woodcutters.size(), "felling_distance_median": snappedf(median(distances), 0.1),
		"fuel_short_days_last_year": town.fuel_short_days - year_ago, "fuel_short_days_all": town.fuel_short_days}

# Fish and game (TownLand, S13): each stock as a share of what the town's water or woods can hold,
# and the families working them.
static func measure_stocks(town: City) -> Dictionary:
	var fishers: int = 0
	var hunters: int = 0
	for building: Building in town.buildings:
		if building.assigned_household_id < 0:
			continue
		var kind: String = TownLand.get_stock_kind(building.type)
		fishers += 1 if kind == "fish" else 0
		hunters += 1 if kind == "game" else 0
	return {"fish": snappedf(town.land.fish_stock, 0.001), "game": snappedf(town.land.game_stock, 0.001), "fishers": fishers, "hunters": hunters}

# Each worked fold's pasture (TownLand.get_land_factor: its share of a full pasture) and flock as a
# share of what that pasture carries (TownLand.get_flock_capacity).
static func measure_pasture(town: City) -> Dictionary:
	var pasture: Array = []
	var flock_share: Array = []
	var head: float = 0.0
	for building: Building in town.buildings:
		if BuildingTiers.get_base_type(building.type) != Building.BUILDING_HERDER or building.assigned_household_id < 0:
			continue
		pasture.append(town.land.get_land_factor(building))
		flock_share.append(town.land.get_flock(building) / maxf(1.0, town.land.get_flock_capacity(building)))
		head += town.land.get_flock(building)
	return {"folds": pasture.size(), "pasture_mean": snappedf(sum(pasture) / maxf(1.0, pasture.size()), 0.001),
		"flock_of_capacity_mean": snappedf(sum(flock_share) / maxf(1.0, flock_share.size()), 0.001), "head": roundi(head)}

# Farmland: fertile tiles under worked fields, tiles families tilled into farmland (TownFarmland),
# free fertile tiles in reach (open ground nothing stands on, where a field could go), open ground
# in reach the Till tool could make farmland, and soil fertility (TownLand, S12) over all farmland
# and under worked fields.
static func measure_farmland(town: City) -> Dictionary:
	var heart: Vector2 = get_heart(town)
	var under_fields: Dictionary = {}
	var fields: int = 0
	for building: Building in town.buildings:
		if not TownLogistics.is_field(building) or building.assigned_household_id < 0:
			continue
		fields += 1
		for y in range(building.tile.y, building.tile.y + building.size.y):
			for x in range(building.tile.x, building.tile.x + building.size.x):
				under_fields[Vector2i(x, y)] = true
	var fertile: int = 0
	var free_in_reach: int = 0
	var tillable_in_reach: int = 0
	var fertility: float = 0.0
	var field_tiles: int = 0
	var field_fertility: float = 0.0
	for y in range(town.local_map.size()):
		var row: Array = town.local_map[y]
		for x in range(row.size()):
			var tile: Dictionary = row[x]
			if tile["is_fertile"] == true:
				fertile += 1
				fertility += TownLand.get_tile_fertility(tile)
				if under_fields.has(Vector2i(x, y)):
					field_tiles += 1
					field_fertility += TownLand.get_tile_fertility(tile)
				elif in_reach(heart, x, y) and tile["type"] == "ground" and tile["has_trees"] != true and tile["occupied"] != true and tile.get("has_road", false) != true:
					free_in_reach += 1
			elif in_reach(heart, x, y) and TownFarmland.can_till(tile):
				tillable_in_reach += 1
	return {"fields": fields, "tiles_under_fields": field_tiles, "tilled_by_families": town.farmland.tilled_count, "fertile_tiles": fertile,
		"arable_left_in_reach": free_in_reach, "tillable_open_in_reach": tillable_in_reach,
		"fertility_mean": snappedf(fertility / maxf(1.0, fertile), 0.001), "fertility_under_fields": snappedf(field_fertility / maxf(1.0, field_tiles), 0.001)}

# How full the town map is, as the divergence check reads it (X1): ground, ground in use, ground
# still open to build on; and residential land: tiles set aside and spots a home could stand on now.
static func measure_ground(town: City) -> Dictionary:
	var ground: int = 0
	var used: int = 0
	var open: int = 0
	for row: Array in town.local_map:
		for tile: Dictionary in row:
			if tile["type"] != "ground":
				continue
			ground += 1
			used += 1 if tile["occupied"] == true else 0
			open += 1 if LocalCityMapGenerator.is_buildable(tile) and tile["occupied"] != true else 0
	return {"ground": ground, "used": used, "open": open, "share_used": snappedf(float(used) / maxf(1.0, ground), 0.001),
		"home_land_tiles": HomeSites.count_land(town), "home_spots_free": HomeSites.count_room(town)}

# Water as URB1a costs it (URB1 step 0, read-only): each family's daily round trips (people x
# WATER_LITRES_PER_PERSON / WATER_CARRY_LITRES) times the effort of its kept water errand's route,
# there and back, as a share of DAY_EFFORT_TILES (TownWater.get_raw_share); uncapped, with the
# families at WATER_TIME_CAP counted, and no queue. Under urb1_water finished wells are drinking water
# too, and "game" holds what the game itself charged today (Household.water_share, capped and with
# the wells' queues), the families short of water and the wells' loads. Drinking water is a bank beside river or lake water, not sea. The routes are the ones the
# game keeps (TownErrands.get_saved), never asked for (get_errand would keep a new one, TOOLS1's
# observer effect); a family whose kept bank is salt is routed to the nearest drinking bank instead
# (find_route keeps nothing). Distance is the straight line from home to the nearest drinking bank.
# A family that came after today's errands (a month's arrivals) has none yet: counted, not read.
static func measure_water(town: City) -> Dictionary:
	var drinking: Array[Vector2i] = []
	var drinking_set: Dictionary = {}
	var salt_only: int = 0
	var water_tiles: Dictionary = {}
	var size: Vector2i = town.logistics.map_size()
	for y in range(size.y):
		for x in range(size.x):
			var tile: Dictionary = town.local_map[y][x]
			if tile["type"] == "water":
				var kind: String = str(tile.get("water_kind", ""))
				water_tiles[kind] = int(water_tiles.get(kind, 0)) + 1
			if tile["has_trees"] == true or tile["type"] != "ground" or tile["occupied"] == true:
				continue
			var kinds: Array = []
			for side: Vector2i in TownWoodland.SIDES:
				var next: Vector2i = Vector2i(x, y) + side
				if next.x >= 0 and next.y >= 0 and next.x < size.x and next.y < size.y and (town.local_map[next.y][next.x] as Dictionary)["type"] == "water":
					kinds.append(str((town.local_map[next.y][next.x] as Dictionary).get("water_kind", "")))
			if kinds.is_empty():
				continue
			if kinds.any(func(kind: String) -> bool: return kind != "sea"):
				drinking.append(Vector2i(x, y))
				drinking_set[Vector2i(x, y)] = true
			else:
				salt_only += 1
	if TownWater.is_on(town):
		for well: Building in TownWater.get_wells(town):
			drinking.append(well.tile)
			drinking_set[well.tile] = true
	var saved: Dictionary = town.errands.get_saved()
	var shares: Array = []
	var distances: Array = []
	var at_cap: int = 0
	var kept_salt: int = 0
	var no_water: int = 0
	var no_errand: int = 0
	var far: int = 0
	for household: Household in town.households:
		var errand: Dictionary = saved.get([household.id, TownErrands.WATER], {})
		if errand.is_empty() or (errand["home"] as Vector2i).x < 0:
			no_errand += 1
			continue
		var home: Vector2i = errand["home"]
		var route: Array = errand["route"]
		var target: Vector2i = errand["tile"]
		if not drinking_set.has(target):
			kept_salt += 1 if target.x >= 0 else 0
			target = TownErrands.nearest_of(drinking, home)
			route = town.logistics.find_route(home, target) if target.x >= 0 and target != home else []
		if target.x < 0 or (route.is_empty() and target != home):
			no_water += 1
			continue
		var share: float = TownWater.get_raw_share(household.total_population, town.logistics.route_effort(route))
		shares.append(share)
		at_cap += 1 if share >= EconomyBalance.WATER_TIME_CAP else 0
		var distance: float = Vector2(home).distance_to(Vector2(TownErrands.nearest_of(drinking, home)))
		distances.append(distance)
		far += 1 if distance > WATER_FAR_TILES else 0
	shares.sort()
	distances.sort()
	var game: Dictionary = {}
	if TownWater.is_on(town):
		var charged: Array = []
		var short_now: int = 0
		var short_days: int = 0
		for household: Household in town.households:
			charged.append(household.water_share)
			short_now += 1 if household.water_share >= EconomyBalance.WATER_TIME_CAP else 0
			short_days += household.water_short_days
		charged.sort()
		var loads: Array = []
		for well: Dictionary in TownWater.get_well_loads(town):
			loads.append(int(well["load"]))
		game = {"median": snappedf(median(charged), 0.001), "p90": snappedf(percentile(charged, 0.9), 0.001), "at_cap": short_now,
			"at_cap_share": snappedf(float(short_now) / maxf(1.0, charged.size()), 0.001), "short_days_all": short_days, "wells": loads.size(), "well_loads": loads}
	return {"game": game, "water_tiles": water_tiles, "drinking_banks": drinking.size(), "salt_only_banks": salt_only, "families_read": shares.size(), "no_errand_yet": no_errand,
		"kept_salt_bank": kept_salt, "no_drinking_water": no_water,
		"share": {"median": snappedf(median(shares), 0.001), "p90": snappedf(percentile(shares, 0.9), 0.001), "worst": snappedf(float(shares[-1]) if not shares.is_empty() else 0.0, 0.001)},
		"at_cap": at_cap, "at_cap_share": snappedf(float(at_cap) / maxf(1.0, shares.size()), 0.001),
		"distance_tiles": {"median": snappedf(median(distances), 0.1), "p90": snappedf(percentile(distances, 0.9), 0.1), "worst": snappedf(float(distances[-1]) if not distances.is_empty() else 0.0, 0.1)},
		"farther_than_10": far}

# The value at this share of a sorted list (the lower one between two).
static func percentile(sorted: Array, share: float) -> float:
	if sorted.is_empty():
		return 0.0
	return float(sorted[int(floor(share * (sorted.size() - 1)))])

# Who does what: households by occupation (TownDemographics), and specialization: the share of
# households working a holding that isn't a food trade (farm, fisher, hunter), and households with
# no holding.
static func measure_work(town: City) -> Dictionary:
	var occupations: Dictionary = {}
	var holders: int = 0
	var outside_food: int = 0
	for household: Household in town.households:
		var occupation: String = TownDemographics.occupation_of(town, household)
		occupations[occupation] = int(occupations.get(occupation, 0)) + 1
		if occupation == TownDemographics.NONE:
			continue
		holders += 1
		outside_food += 0 if Divergence.FOOD_TRADES.has(occupation) else 1
	var sorted: Dictionary = {}
	var keys: Array = occupations.keys()
	keys.sort()
	for key: String in keys:
		sorted[key] = occupations[key]
	return {"occupations": sorted, "not_food_share": snappedf(float(outside_food) / maxf(1.0, holders), 0.001), "no_work": int(occupations.get(TownDemographics.NONE, 0))}

# --- Output --------------------------------------------------------------------------------------

# Prints a line, and keeps it without its cost readings for --repeat.
func report_line(state: Dictionary, kind: String, data: Dictionary) -> void:
	print("[GROW] %s %s" % [kind, JSON.stringify(data)])
	var kept: Dictionary = data.duplicate(true)
	kept.erase("cost_ms")
	(state["lines"] as Array).append(kind + " " + JSON.stringify(kept))
