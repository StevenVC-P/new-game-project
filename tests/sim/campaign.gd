extends SceneTree

# A whole game, played by a script through the real game (scenes/main.tscn): it picks land on a generated world, founds
# a town, rules it week by week as a player of one world view would (TownRule), sends settlers, gives towns to
# keepers, founds a nation and deals with other crowns. Definition of done, lines 3 to 6 (docs/DEFINITION_OF_DONE.md).
#
#   --world-seeds=1,2   one game on each world
#   --road=culture      how it means to rise: culture, trade or conquest (ROADS); "alone" founds and does nothing more
#   --years=10
#   --view=commune      another world view than the road's own
#   --site=best|any|wild  the best of the sites it looks at (as a careful player would), the first, or the one with the
#                       most fish and the fewest fields, where fishers can feed forty
#   --temper=bold       cautious, bold, careless or grasping (Playstyles.TEMPERS)
#   --then=commune-5    the view it turns to, and the year
#   --without=levy,carts  the same player without some of its levers (Playstyles.WITHOUT)
#   --flows             what the first town's stores gained and lost each year, by cause
#   --no=makes_do       the game without a new rule, to compare (a true-or-false field of City, or a part of the whole
#                       world: WholeWorld.PARTS)
#   --work              each month, who works at what in the first town, what food it brings and what the town eats
#   --parts             each year, what the parts of a day cost, the dearest first
#   --keep=<file>       writes the whole game to this file at the end of each year in --keep-at=12,18
#   --from=<file>       goes on from such a file for --years more, instead of founding
#   --tie=kin           what holds its realm together once it is asked (RealmTies.WAYS); left out, as its beliefs have it
#   --luck=1            the same game with its luck dealt again from the end of the tenth month
#   --cards             at the end, every kind of card the towns led in person put on the Overview (CardCount)
#   --company=0|1|2     which of the world's three founding companies it leads; left out, one the seed picks
#   --planner=close     who plans the first town (StandInPlanner.HOWS); left out, no one is asked. [CAMP] PLAN lines tell how it went
#
# [CAMP] YEAR lines are one JSON a year; [CAMP] END sums the game up. Everything is done by the calls the game's own
# buttons make, so what this can't do, a player can't either.

const Playstyles = preload("res://tests/sim/playstyles.gd")
const TownPortrait = preload("res://tests/sim/town_portrait.gd")
const Divergence = preload("res://tests/sim/divergence_check.gd")
const CardCount = preload("res://tests/sim/card_count.gd")
const StandInPlanner = preload("res://tests/sim/stand_in_planner.gd")
const SITES_LOOKED_AT: int = 10
# How long a person would have sat at this game ("hours" in the YEAR and END lines): a guess, for judging the pace of
# one stage against another, not a measurement. The clock runs at 3x for three years, 10x until a thousand people and
# 30x after; a card is read and weighed, any other order is quick, and a season is long enough to look round each town
# led in person.
const SECONDS_A_CARD: float = 25.0
const SECONDS_AN_ACT: float = 8.0
const SECONDS_A_LOOK: float = 15.0
const TOWNS_LOOKED_AT: int = 4
const ROADS: Dictionary = {"culture": "open_house", "trade": "merchant_lord", "conquest": "march", "alone": ""}

var road: String = "culture"
var view: String = ""
var years: int = 10
var site_rule: String = "best"
var main: Node2D = null
var style_name: String = ""
var temper: String = ""
var turn: String = ""
var company: int = -1
var without: PackedStringArray = []
var moves_were: Dictionary = {}
var kept_out: Dictionary = {}
var watch_flows: bool = false
var flows_before: Dictionary = {}
var watch_wood: bool = false
# --trace: each family's changes of work and its going, with its own reason, and what the leader did the same day.
var trace: bool = false
var traced: Dictionary = {}
var watch_work: bool = false
var watch_cards: bool = false
var left_out: PackedStringArray = []
var tie: String = ""
var acts: Dictionary = {}
var acts_this_season: int = 0
var pauses_this_season: int = 0
var cards_this_season: int = 0
var worst_day: Dictionary = {}
var by_season: Array = []
var livings: Dictionary = {}
var hungry_days: int = 0
# The same over the whole game: the two above begin again each year.
var hungry_all: int = 0
var family_all: int = 0
var family_days: int = 0
var slowest_ms: float = 0.0
var day_ms: float = 0.0
var founded: int = 0
var seconds_played: float = 0.0
var luck: int = 0
var keep_path: String = ""
var keep_at: PackedStringArray = []
var from_path: String = ""
var planner: String = ""
# --perils: what would threaten the first town, and why (Perils, which only watches), printed as it is and in words.
var watch_perils: bool = false
# The same town's perils had its guard or its country been otherwise: {name: Perils' state}. Only that differs.
const WERE_IT: Dictionary = {"guard2": {"guard": 2}, "guard4": {"guard": 4}, "lawful": {"lawless": 0.1}, "lawless": {"lawless": 0.9}}
var were_it: Dictionary = {}
# The months outside winter when the country was hungry, and when it wasn't.
var hungry_months: Array[int] = [0, 0]

func _init() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1600, 900)
	var seeds: PackedStringArray = ["1"]
	for argument: String in OS.get_cmdline_user_args():
		var value: String = argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--world-seeds": seeds = value.split(",")
			"--road": road = value
			"--years": years = int(value)
			"--view": view = value
			"--site": site_rule = value
			"--temper": temper = value
			"--then": turn = value
			"--company": company = int(value)
			"--luck": luck = int(value)
			"--without": without = value.split(",")
			"--wood": watch_wood = true
			"--flows": watch_flows = true
			"--work": watch_work = true
			"--trace": trace = true
			"--cards": watch_cards = true
			"--parts": DayRunner.noting = true
			"--no": left_out = value.split(",")
			"--keep": keep_path = value
			"--keep-at": keep_at = value.split(",")
			"--from": from_path = value
			"--tie": tie = value
			"--planner": planner = value
			"--perils": watch_perils = true
	# A name it doesn't know would quietly play the same game again.
	for lever: String in without:
		if not Playstyles.WITHOUT.has(lever):
			push_error("--without knows no lever '%s': %s" % [lever, ", ".join(Playstyles.WITHOUT.keys())])
			quit(1)
			return
	if planner != "" and not StandInPlanner.HOWS.has(planner):
		push_error("--planner is one of %s" % ", ".join(StandInPlanner.HOWS))
		quit(1)
		return
	if tie != "" and not RealmTies.WAYS.has(tie):
		push_error("--tie is one of %s" % ", ".join(RealmTies.WAYS.keys()))
		quit(1)
		return
	for rule: String in left_out:
		if rule != "perils" and not WholeWorld.PARTS.has(rule) and not (City.new("", Vector2.ZERO).get(rule) is bool):
			push_error("--no knows no rule '%s' (a true-or-false field of City, or one of WholeWorld.PARTS). To take a habit from the player: --without" % rule)
			quit(1)
			return
	if view == "":
		view = ROADS[road]
	if view != "":
		style_name = Playstyles.PREFIX + view + "@land" + ("." + temper if temper != "" else "") + (".then-" + turn if turn != "" else "") + "".join(Array(without).map(func(lever: String) -> String: return ".no-" + lever))
	for world_seed: String in seeds:
		await play(int(world_seed))
	quit()

func play(world_seed: int) -> void:
	flows_before = {}
	acts = {}
	by_season = []
	seconds_played = 0.0
	livings = {}
	acts_this_season = 0
	pauses_this_season = 0
	hungry_days = 0
	family_days = 0
	hungry_all = 0
	family_all = 0
	founded = 0
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.world_seed = world_seed
	var state: Dictionary = {} if from_path == "" else (SaveStore.new().read_state(from_path) if from_path.ends_with(".save") else bytes_to_var(FileAccess.get_file_as_bytes(from_path)))
	if not state.is_empty():
		main.world_seed = int(state["world_seed"])
		main.use_authored_world = bool(state["authored_world"])
		main.pending_save_state = state
	root.add_child(main)
	for _frame in range(5):
		await process_frame
	if not state.is_empty():
		print("[CAMP] GOES ON from year %d with %d towns" % [main.world_calendar.get_elapsed_years(), get_towns().size()])
		live(world_seed)
		root.remove_child(main)
		main.free()
		return
	seed(world_seed)
	main.rng.seed = world_seed
	if not await settle_in(world_seed):
		print("[CAMP] END %s" % JSON.stringify({"seed": world_seed, "road": road, "result": "no site"}))
	else:
		live(world_seed)
	if main.regional_terrain != null:
		main.regional_terrain.wait_for_tasks()
	root.remove_child(main)
	main.free()

# --- Founding ----------------------------------------------------------------------------------------------------------

# Looks at lands a player might settle, held by a crown or not, until one offers sites.
func settle_in(world_seed: int) -> bool:
	var regions: Array = main.world_map_data.regions.filter(func(region: WorldMapData.Region) -> bool: return not main.world_map_data.is_frozen_region(region))
	var picker: RandomNumberGenerator = RandomNumberGenerator.new()
	picker.seed = hash(["campaign", world_seed])
	for _try in range(12):
		var region: WorldMapData.Region = regions[picker.randi() % regions.size()]
		main.on_world_region_entry_requested(region.id)
		await wait_for_land()
		var site: Vector2i = choose_site(picker)
		if site.x < 0:
			main.open_world_map()
			continue
		main.set_pending_founding_tile(site)
		var land: Dictionary = main.last_surveyed_site
		print("[CAMP] LAND fish feed %d, game %d, fields %d" % [land["fish_people"], land["game_people"], land["field_people"]])
		main.apply_region_action({"action": "open_founding_dialog"})
		main.apply_region_action({"action": "choose_company", "company": company if company >= 0 else picker.randi() % FoundingCompany.OFFERS})
		main.apply_region_action({"action": "found_player_city"})
		if main.get_player_city() == null:
			continue
		var town: City = main.get_player_city()
		leave_out(town)
		if style_name != "":
			Playstyles.found(town, get_style(town))
		if planner != "":
			StandInPlanner.begin(town, planner)
		if watch_perils:
			Perils.turn_on(town, main.world_map_data.world_seed, TroubledCountry.read(main.world_map_data, main.regional_terrain.tile_center_to_world(town.global_site), town.site_profile.climate, town.global_site, EconomyBalance.PERIL_YEARS))
			were_it.clear()
			for name: String in WERE_IT:
				were_it[name] = town.perils.duplicate(true)
				were_it[name]["felt"] = false
				were_it[name]["land"].merge(WERE_IT[name], true)
		print("[CAMP] FOUNDED %s" % JSON.stringify({"seed": world_seed, "road": road, "view": view, "town": town.name, "region": region.name, "crown": str(town.nation["name"]) if NationCoin.has_crown(town) else "", "living": livings.get(town, ""), "company": town.founding_company.get("kind", "")}))
		return true
	return false

func wait_for_land() -> void:
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame

# The best of a handful of sites by what the founding window says of them, or none if all are deadly.
func choose_site(picker: RandomNumberGenerator, near: Vector2 = Vector2.INF) -> Vector2i:
	var sites: Array = main.region_founding_sites.duplicate()
	if sites.is_empty():
		return Vector2i(-1, -1)
	if near != Vector2.INF:
		sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(near) < Vector2(b).distance_squared_to(near))
		sites = sites.slice(0, maxi(SITES_LOOKED_AT, sites.size() / 4))
	var best: Vector2i = Vector2i(-1, -1)
	var most: float = -INF
	for look in range({"best": SITES_LOOKED_AT, "wild": SITES_LOOKED_AT * 6}.get(site_rule, 1)):
		var site: Vector2i = sites[picker.randi() % sites.size()]
		if not main.set_pending_founding_tile(site):
			continue
		var read: Dictionary = main.last_surveyed_site
		if SiteSurvey.is_deadly(read):
			continue
		var worth: float = minf(float(read["people_fed_near"]) / maxf(1.0, float(read["people"])), 10.0) + minf(float(read["fuel_years"]) if float(read["fuel_years"]) >= 0.0 else 30.0, 30.0) / 3.0
		if site_rule == "wild":
			worth = float(read["fish_people"]) - float(read["field_people"]) if float(read["fish_people"]) >= 40.0 else -INF
		if worth > most:
			most = worth
			best = site
	main.clear_pending_founding_tile()
	return best

func get_style(town: City, day: int = 0) -> Dictionary:
	if not livings.has(town):
		livings[town] = Playstyles.read_land(Divergence.measure_land(town.local_map))
	return Playstyles.get_style(style_name, livings[town], day)

# --- Living it -----------------------------------------------------------------------------------------------------------

func live(world_seed: int) -> void:
	hungry_months = [0, 0]
	var picker: RandomNumberGenerator = RandomNumberGenerator.new()
	picker.seed = hash(["settlers", world_seed])
	var season: String = str(main.world_calendar.get_current_season())
	var start_day: int = main.world_calendar.get_elapsed_years() * Calendar.DAYS_PER_YEAR
	var card_count: CardCount = CardCount.new()
	var note: Callable = func(kind: String) -> void:
		if trace:
			print("[TRACE] the leader: %s" % kind)
		acts[kind] = int(acts.get(kind, 0)) + 1
		acts_this_season += 1
	for day in range(years * Calendar.DAYS_PER_YEAR):
		var asked_before: int = main._decisions_seen
		var parts_before: Dictionary = DayRunner.total.duplicate() if DayRunner.noting else {}
		if luck != 0 and day == 300:
			for town: City in get_towns():
				town.founding_seed += luck
			main.rng.seed = hash([world_seed, luck])
		if not left_out.is_empty() and day % Calendar.DAYS_PER_MONTH == 0:
			get_towns().map(leave_out)
		var from: int = Time.get_ticks_usec()
		main.run_simulation_day()
		var took: float = float(Time.get_ticks_usec() - from) / 1000.0
		day_ms += took
		if DayRunner.noting and took > slowest_ms:
			worst_day = {"day": day % Calendar.DAYS_PER_YEAR, "parts": {}}
			for named: String in DayRunner.total:
				worst_day["parts"][named] = float(DayRunner.total[named]) - float(parts_before.get(named, 0.0))
		slowest_ms = maxf(slowest_ms, took)
		# The season's own save may have looked first (main.save_the_season), so the count is compared, not the answer.
		main.pause_for_new_decision()
		if main._decisions_seen > asked_before and asked_before >= 0:
			pauses_this_season += 1
			cards_this_season += main._decisions_seen - asked_before
		var towns: Array[City] = get_towns()
		for town: City in towns:
			family_days += town.households.size()
			hungry_days += town.households.filter(func(h: Household) -> bool: return h.short_today).size()
		if watch_cards:
			card_count.look(towns, day)
		if str(main.world_calendar.get_current_season()) != season:
			season = str(main.world_calendar.get_current_season())
			by_season.append([pauses_this_season, acts_this_season, cards_this_season])
			seconds_played += get_season_seconds(towns)
			cards_this_season = 0
			pauses_this_season = 0
			acts_this_season = 0
		if watch_perils and not towns.is_empty():
			var kept: Dictionary = towns[0].perils
			for name: String in were_it:
				towns[0].perils = were_it[name]
				Perils.advance_day(towns[0])
			towns[0].perils = kept
		if watch_perils and day % Calendar.DAYS_PER_MONTH == 0 and not towns.is_empty() and towns[0].get_season_index() != TownWeather.WINTER:
			hungry_months[0 if float(towns[0].perils["want"]) >= 0.5 else 1] += 1
		if watch_work and day % Calendar.DAYS_PER_MONTH == 0 and not towns.is_empty() and not towns[0].households.is_empty():
			report_work(towns[0], day)
		if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 2:
			for town: City in towns:
				if not town.households.is_empty():
					watch_the_gate(town)
		if trace and not towns.is_empty():
			trace_families(towns[0], day)
		if style_name != "":
			if tie != "" and not towns.is_empty() and RealmTies.is_asked(towns[0]):
				RealmTies.choose(towns[0], tie)
				note.call("ties_" + tie)
			if planner != "" and not towns.is_empty():
				StandInPlanner.plan(towns[0], planner, note)
			for town: City in towns:
				if day % 7 == 0 and not TownSteward.is_kept(town) and not town.households.is_empty():
					TownRule.act(town, day, get_style(town, day), note)
			# A careless player looks to the realm as seldom as to the town.
			if day % (Calendar.DAYS_PER_MONTH * (int(Playstyles.TEMPERS["careless"]["every"]) if temper == "careless" else 1)) == Calendar.DAYS_PER_MONTH - 1:
				lead_the_realm(towns, day, picker, note)
		if (day + 1) % Calendar.DAYS_PER_YEAR == 0:
			report(main.world_calendar.get_elapsed_years(), world_seed)
			if keep_at.has(str(main.world_calendar.get_elapsed_years())):
				var kept: String = "%s_%d" % [keep_path.get_file(), main.world_calendar.get_elapsed_years()]
				SaveStore.new(keep_path.get_base_dir()).write(kept, GameState.describe(main, kept), GameState.capture(main))
			if towns.all(func(town: City) -> bool: return town.households.is_empty()):
				break
	if watch_cards:
		card_count.report(world_seed, acts)
	var pauses: Array = by_season.map(func(one: Array) -> int: return one[0])
	var sorted: Array = pauses.duplicate()
	sorted.sort()
	var cards: Array = by_season.map(func(one: Array) -> int: return one[2])
	cards.sort()
	for part: Dictionary in RealmTelling.tell(get_towns()):
		print("[TELL] %s: %s" % [part["heading"], " ".join(part["lines"])])
	if not get_towns().is_empty():
		print("[CAMP] SELLS %s" % JSON.stringify({"seed": world_seed, "company": get_towns()[0].founding_company.get("kind", ""), "lines": TownExports.get_card(get_towns()[0]).get("lines", [])}))
		print("[CAMP] RECORD %s" % JSON.stringify({"seed": world_seed, "view": view if road != "alone" else "alone", "temper": temper, "company": get_towns()[0].founding_company.get("kind", ""), "chosen": company, "luck": luck, "years": main.world_calendar.get_elapsed_years(), "people": count_people(), "hungry": snappedf(100.0 * (hungry_all + hungry_days) / maxf(1.0, family_all + family_days), 0.01), "town": TownPortrait.read(get_towns())}))
	for town: City in get_towns():
		for one: Dictionary in TownMonuments.get_list(town):
			print("[CAMP] STONE %s: %s" % [town.name, TownMonuments.describe(town, one)])
	print("[CAMP] END %s" % JSON.stringify({"seed": world_seed, "road": road, "view": view, "temper": temper, "then": turn, "without": ",".join(without), "no": ",".join(left_out), "people": count_people(), "hungry": snappedf(100.0 * (hungry_all + hungry_days) / maxf(1.0, family_all + family_days), 0.01), "houses": {} if get_towns().is_empty() else read_houses(get_towns()[0]), "money": {} if get_towns().is_empty() else read_money(get_towns()[0]), "towns": get_towns().size(), "trust_from": {} if get_towns().is_empty() else get_towns()[0].social.trust_by_source, "hours": snappedf(seconds_played / 3600.0, 0.1), "founded": founded, "decisions_a_season": sorted[sorted.size() / 2] if not sorted.is_empty() else 0, "most_in_a_season": sorted[-1] if not sorted.is_empty() else 0, "cards_a_season": cards[cards.size() / 2] if not cards.is_empty() else 0, "most_cards": cards[-1] if not cards.is_empty() else 0, "seasons_with_none": pauses.count(0), "seasons": pauses.size(), "acts": acts}))

# The first town's money: whose land it is on, its usual coin, what families hold of every coin by its worth in food
# a head, how many families hold any, and how the last market day was paid.
func read_money(town: City) -> Dictionary:
	if not NationCoin.is_on(town):
		return {}
	var worth: float = FreeCoin.get_held_worth(town, NationCoin.COIN)
	for good: String in ForeignCoin.get_goods(town):
		worth += FreeCoin.get_held_worth(town, good)
	var holders: int = town.households.filter(func(household: Household) -> bool: return ([NationCoin.COIN] + ForeignCoin.get_goods(town)).any(func(good: String) -> bool: return TownLedger.get_share(household, good) > 0)).size()
	return {"crown": NationCoin.has_crown(town), "coin": town.nation["many"], "a_head": snappedf(worth / maxf(1.0, float(town.get_total_population())), 0.1), "holders": snappedf(float(holders) / maxf(1.0, float(town.households.size())), 0.01), "deals": town.nation["month"]}

# The first town's great houses (HouseInfluence): how many, who leads what and how strongly, and how often a lead was won.
func read_houses(town: City) -> Dictionary:
	var leads: Dictionary = {}
	var won: Dictionary = {}
	for sphere: String in HouseInfluence.SPHERES:
		leads[sphere] = snappedf(float(HouseInfluence.get_lead(town, sphere).get("strength", 0.0)), 0.01)
		won[sphere] = town.settlement.chronicle.filter(func(entry: Dictionary) -> bool: return str(entry["text"]).contains("came to lead the town in %s" % str(HouseInfluence.NAMES[sphere]).to_lower())).size()
	return {"known": GreatFamilies.get_known(town).size(), "families": TownQuarters.get_town_families(town), "leads": leads, "won": won}

# One line a month: each family's work (h for hand work), what food work brings in a day at today's pace, and what is eaten.
func report_work(town: City, day: int) -> void:
	var work: Dictionary = {}
	var food: Array[String] = []
	for household: Household in town.households:
		var holding: Building = FamilyInitiative.get_holding(town, household)
		var named: String = "none" if holding == null else BuildingTiers.get_base_type(holding.type) + (".h" if holding.is_tier0() else "")
		work[named] = int(work.get(named, 0)) + 1
		if holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD:
			food.append("%.1f" % FamilyInitiative.get_building_output(town, holding))
	var larders: int = 0
	for household: Household in town.households:
		larders += household.larder
	print("[CAMP] WORK y%.1f %d people, %d families, eats %.1f a day; store %d, larders %d; ahead %.2f; %s; food work brings %s; hungry %d" % [day / 360.0, town.get_total_population(), town.households.size(), town.get_food_consumption_for_population(town.get_total_population()), int(town.resources["food"]), larders, FamilyInitiative.get_food_coverage(town), JSON.stringify(work), " ".join(food), town.households.filter(func(h: Household) -> bool: return h.short_today).size()])

func get_season_seconds(towns: Array[City]) -> float:
	var speed: float = 3.0 if main.world_calendar.get_elapsed_years() < 3 else (10.0 if count_people() < 1000 else 30.0)
	var led: int = towns.filter(func(town: City) -> bool: return not TownSteward.is_kept(town) and not town.households.is_empty()).size()
	return Calendar.DAYS_PER_YEAR / 4.0 * SimulationClock.DEFAULT_DAY_SECONDS_AT_1X / speed + cards_this_season * SECONDS_A_CARD + acts_this_season * SECONDS_AN_ACT + mini(led, TOWNS_LOOKED_AT) * SECONDS_A_LOOK

# --no, in every town of the realm, those founded since included.
func leave_out(town: City) -> void:
	for rule: String in left_out:
		if WholeWorld.PARTS.has(rule):
			town.set_meta("no_" + rule, true)
			# The one part a town begins with rather than reads each time.
			if rule == FreeCoin.PART and FreeCoin.is_on(town):
				town.nation = {}
		elif rule == "perils":
			# The older dice for weather and raids, and no quakes.
			if Perils.is_felt(town):
				town.perils = {}
				for nation: Dictionary in [town.nation] + ForeignCoin.get_nations(town):
					nation.erase("harvests")
		else:
			town.set(rule, false)

func get_towns() -> Array[City]:
	var towns: Array[City] = []
	for city: City in main.cities:
		if city.is_player_city():
			towns.append(city)
	return towns

func trace_families(town: City, day: int) -> void:
	var now: Dictionary = {}
	for household: Household in town.households:
		var holding: Building = FamilyInitiative.get_holding(town, household)
		now[household.id] = {"work": "none" if holding == null else holding.type, "name": FamilyNames.get_full(town, household), "hardship": household.hardship_points, "short": household.short_today, "note": household.initiative_note if household.initiative_day >= day - 2 else "", "backed": household.backed_activity, "building": town.construction.projects.any(func(project: ConstructionProject) -> bool: return project.requester_household_id == household.id)}
		var was: Dictionary = traced.get(household.id, {})
		if was.get("work", "") != now[household.id]["work"] or was.get("backed", "") != now[household.id]["backed"] or int(household.hardship_points) > int(was.get("hardship", 0)) + 1:
			print("[TRACE] day %d %s: %s -> %s; hardship %d%s%s%s \"%s\"" % [day, now[household.id]["name"], was.get("work", "new"), now[household.id]["work"], household.hardship_points, ", short" if household.short_today else "", ", backed for " + household.backed_activity if household.backed_activity != "" else "", ", building" if now[household.id]["building"] else "", now[household.id]["note"]])
	for id: int in traced:
		if not now.has(id):
			print("[TRACE] day %d %s is gone; was %s, hardship %d; town: food %d, wood %d, tools %d" % [day, traced[id]["name"], traced[id]["work"], traced[id]["hardship"], int(town.resources["food"]), int(town.resources["wood"]), int(town.resources["tools"])])
	traced = now
	if day % 15 == 7:
		var held: Array = town.households.map(func(household: Household) -> String:
			var need: float = maxf(0.1, HouseholdEconomy.get_daily_need(household))
			var lender: Household = FamilyDebts.find_lender(town, household, need * EconomyBalance.DEBT_DAYS)
			return "%s %d+%dd%s" % [FamilyNames.get_full(town, household), roundi(float(TownLedger.get_share(household, "food")) / need), roundi(household.larder / need), "" if household.short_days_this_month == 0 else " short %d%s" % [household.short_days_this_month, ", none would lend" if lender == null else ", could borrow"]])
		print("[TRACE] day %d food in days, in the store and at home: %s; common %d; call: %s (wants %d)" % [day, ", ".join(held), TownLedger.get_community(town, "food"), CommonCall.find(town), CommonCall.get_want(town, "food")])

func count_people() -> int:
	return get_towns().reduce(func(sum: int, town: City) -> int: return sum + town.get_total_population() + TownQuarters.get_people(town), 0)

func report(year: int, world_seed: int) -> void:
	var line: Dictionary = {"seed": world_seed, "road": road, "year": year, "hours": snappedf(seconds_played / 3600.0, 0.1), "people": count_people(), "hungry": snappedf(100.0 * hungry_days / maxf(1.0, family_days), 0.01), "day_ms": roundi(day_ms / Calendar.DAYS_PER_YEAR), "worst_ms": roundi(slowest_ms)}
	line["towns"] = get_towns().map(func(town: City) -> Dictionary:
		return {"name": town.name, "land": {"ways": LandWays.count_ways(town), "left": LandWays.get_state(town).get("left", {}), "places": LandWays.get_places(town).map(func(place: Dictionary) -> String: return "%s %s %s" % [place["why"], place["kind"], "stands" if int(place["lost"]) < 0 else "lost"]), "signs": LandWays.get_signs(town), "caught": {"dried": int(town.resources.get(KeptCatch.FISH, 0)), "smoked": int(town.resources.get(KeptCatch.MEAT, 0)), "made": ProductLines.get_table(town, ProductLines.MADE).duplicate() if ProductLines.is_on(town) else {}, "mix": town.food_mix.duplicate()}, "dealings": LandCompanies.get_blocks(town).map(func(block: Dictionary) -> Array: return block["lines"])}, "families": town.households.size(), "people": town.get_total_population(), "beyond": TownQuarters.get_people(town), "waiting": int(town.quarters.get("waiting", 0)), "said": snappedf(GoodName.get_said(town), 0.1), "why_said": town.record.get(GoodName.KEY, {}).get("why", []), "food_days": roundi(float(int(town.resources["food"])) / maxf(1.0, float(town.get_food_consumption_for_population(town.get_total_population())))), "tools": int(town.resources["tools"]), "wood": int(town.resources["wood"]), "kept": TownSteward.is_kept(town), "bond": roundi(Realm.get_bond(town)), "governs": (town.realm[Governors.KEY]["names"] as Array).size() if Governors.is_governor(town) else -1, "following": roundi(Governors.get_following(town)) if Governors.is_governor(town) else 0, "coin": snappedf(NationMint.get_trust(town), 0.01), "light": snappedf(float(NationMint.get_state(town)["light"]), 0.01) if OwnNation.is_ruled(town) else 0.0, "stage": str(town.settlement.stage), "mood": TownMood.get_stage(town), "trust": snappedf(town.households.reduce(func(sum: float, h: Household) -> float: return sum + h.trust, 0.0) / maxf(1.0, town.households.size()), 0.01), "own": OwnNation.is_ruled(town), "lands": int(town.defense.front.get("lands", 0)), "trades": count_trades(town), "common_food": TownLedger.get_community(town, "food"), "hired_days": int(town.hired.get("days", 0)), "charter": TownCharter.get_aims(town).map(func(aim: Dictionary) -> String: return "%s %s" % [aim["id"], aim["last"]]), "moves": take_moves(town)})
	print("[CAMP] YEAR %s" % JSON.stringify(line))
	if planner != "" and not get_towns().is_empty():
		print("[CAMP] PLAN %s" % JSON.stringify({"seed": world_seed, "year": year, "planner": planner, "hungry": line["hungry"]}.merged(StandInPlanner.report(get_towns()[0]))))
	if watch_perils and not get_towns().is_empty():
		var watched: City = get_towns()[0]
		var past: Array = (watched.perils["log"] as Array).filter(func(entry: Dictionary) -> bool: return int(entry["season"]) / 4 == year - 1)
		print("[CAMP] PERIL %s" % JSON.stringify({"seed": world_seed, "year": year, "planner": planner, "people": watched.get_total_population(), "worth": roundi(Perils.get_worth(watched)), "way": Perils.get_way(watched), "months": hungry_months, "want": snappedf(float(watched.perils["want"]), 0.01), "about": snappedf(float(watched.perils["about"]), 0.1), "draws": watched.perils["draws"], "rate": watched.perils["rate"], "guard": watched.defense.get_guard(), "land": watched.perils["land"].merged({"years": {}, "shocks": []}, true), "raids_now": watched.defense.raids, "were_it": were_it.keys().reduce(func(all: Dictionary, name: String) -> Dictionary: return all.merged({name: (were_it[name]["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["what"] == "comes" and int(entry["season"]) / 4 == year - 1).size()}), {}), "felt": Perils.is_felt(watched), "drawn_off": watched.defense.raids_driven_off, "shock": watched.perils.get("shock", {}), "weather_now": watched.weather.get("bad", []), "log": past}))
		for entry: Dictionary in past:
			print("[PERIL] %s, year %d, %s, day %d. %s" % [watched.name, year, Perils.SEASONS[int(entry["season"]) % 4], int(entry["day"]), Perils.tell(entry)])
	# What the first town sold far off this year, and what came of it (TradeWake).
	if not get_towns().is_empty() and TradeWake.is_on(get_towns()[0]):
		var first: City = get_towns()[0]
		var front: Dictionary = first.defense.front
		var sold: Dictionary = {}
		for key: String in front.get(TradeWake.DEALT, {}):
			if int(key.get_slice(":", 0)) == int(front.get("year", 0)) - 1:
				sold[key.get_slice(":", 1)] = front[TradeWake.DEALT][key]
		print("[CAMP] WAKE %s" % JSON.stringify({"seed": world_seed, "year": year, "dealt": sold, "asked": front.get(TradeWake.ASKED, {}), "coming": (front.get(TradeWake.COMING, []) as Array).size(), "near": NationTrade.get_towns(first).map(func(place: Dictionary) -> String: return "%d %s %d %s" % [int(place["id"]), place["name"], int(place["people"]), place.get("ways", "")]), "told": first.settlement.recorded.keys().filter(func(told: String) -> bool: return told.begins_with("undone_"))}))
	if DayRunner.noting:
		var names: Array = DayRunner.total.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return DayRunner.total[a] > DayRunner.total[b])
		for named: String in names.slice(0, 16):
			print("[PART] year %d %-46s %6.2f ms a day, worst %7.1f" % [int(line["year"]), named, float(DayRunner.total[named]) / Calendar.DAYS_PER_YEAR, float(DayRunner.worst[named])])
		var on_it: Dictionary = worst_day.get("parts", {})
		var dearest: Array = on_it.keys()
		dearest.sort_custom(func(a: String, b: String) -> bool: return on_it[a] > on_it[b])
		print("[WORST] year %d, day %s, %.0f ms: %s" % [int(line["year"]), worst_day.get("day", ""), slowest_ms, ", ".join(dearest.slice(0, 12).map(func(named: String) -> String: return "%s %.0f" % [named, on_it[named]]))])
		DayRunner.total.clear()
		DayRunner.worst.clear()
	if watch_flows and not get_towns().is_empty():
		# What the first town's stores gained and lost of each good this year, by cause.
		var flows: Dictionary = get_towns()[0]._flows
		var changed: Dictionary = {}
		for good: String in flows:
			for cause: String in flows[good]:
				var change: int = int(flows[good][cause]) - int((flows_before.get(good, {}) as Dictionary).get(cause, 0))
				if absi(change) >= 5:
					changed[good] = changed.get(good, {})
					changed[good][cause] = change
		flows_before = flows.duplicate(true)
		print("[CAMP] FLOWS %s" % JSON.stringify({"seed": world_seed, "year": year, "flows": changed}))
	hungry_all += hungry_days
	family_all += family_days
	hungry_days = 0
	family_days = 0
	day_ms = 0.0
	slowest_ms = 0.0

# Who came, left, was turned away, was born and died this year, and what kept newcomers out each month.
func take_moves(town: City) -> Dictionary:
	var now: Dictionary = {"came": int(town.resources.get("arrived_households", 0)), "left": int(town.resources.get("departed_households", 0)), "turned_away": int(town.resources.get("turned_away_households", 0)), "died_of_want": town.hardship_deaths.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)}
	var was: Dictionary = moves_were.get(town, {})
	moves_were[town] = now
	var moves: Dictionary = {}
	for key: String in now:
		if int(now[key]) != int(was.get(key, 0)):
			moves[key] = int(now[key]) - int(was.get(key, 0))
	moves["kept_out"] = kept_out.get(town, {})
	# What a newcomer hears of the town, and what has cost its leaders most trust.
	moves["draw"] = {"needs_unmet": town.soft_need_results.keys().filter(func(need: String) -> bool: return town.soft_need_results[need] is Dictionary and str(town.soft_need_results[need].get("status", "")) == "unmet"), "content": town.households.filter(func(h: Household) -> bool: return h.contentment > 0).size(), "homes": HomeLadder.get_attraction(town)}
	var causes: Dictionary = town.social.trust_by_source
	var worst: Array = causes.keys()
	worst.sort_custom(func(a: String, b: String) -> bool: return float(causes[a]) < float(causes[b]))
	moves["trust"] = worst.slice(0, 4).map(func(cause: String) -> String: return "%s %.1f" % [cause, float(causes[cause])])
	kept_out.erase(town)
	# Who cuts, and what the woods have left, when --wood is given.
	if watch_wood:
		var cutters: Array = town.buildings.filter(func(building: Building) -> bool: return building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_WOOD)
		moves["wood"] = {"cutters": cutters.map(func(building: Building) -> Array:
			var family: Household = town.get_household_by_id(building.assigned_household_id)
			return [building.type, snappedf(FamilyInitiative.get_building_output(town, building), 0.01), snappedf(FamilyInitiative.get_wood_plenty(town, family), 0.01), family.work_review_note]), "beside_other_work": roundi(float(town.influence.secondary_output.get(TownInfluence.ACTIVITY_WOOD, 0.0))), "community": TownLedger.get_community(town, "wood"), "flows": town._flows.get("wood", {}), "price": snappedf(TownMarket.get_price(town, "wood"), 0.01)}
	return moves

func watch_the_gate(town: City) -> void:
	var tally: Dictionary = kept_out.get(town, {})
	var why: String = HouseholdMigration.get_arrival_blocker(town)
	why = why if why != "" else "open_%d" % (HouseholdMigration.get_attractiveness(town) / 10 * 10)
	tally[why] = int(tally.get(why, 0)) + 1
	kept_out[town] = tally

func count_trades(town: City) -> int:
	var kinds: Dictionary = {}
	for building: Building in town.buildings:
		if building.assigned_household_id >= 0:
			kinds[BuildingTiers.get_base_type(building.type)] = true
	return kinds.size()

# --- The realm -----------------------------------------------------------------------------------------------------------

func lead_the_realm(towns: Array[City], day: int, picker: RandomNumberGenerator, note: Callable) -> void:
	# One month in the year for each of the larger matters, as a player attends to one at a time.
	if day >= 2 * Calendar.DAYS_PER_YEAR:
		for index in range(main.cities.size()):
			var home: City = main.cities[index]
			if home.is_player_city() and send_settlers(index, home, picker, note):
				break
	for town: City in towns:
		# Every town but the first is kept by a family of its own once there is one fit to.
		if town != towns[0] and not TownSteward.is_kept(town):
			var candidates: Array[Household] = TownSteward.get_candidates(town)
			if not candidates.is_empty() and TownSteward.appoint(town, candidates[0], TownSteward.FREE):
				note.call("keeper")
		elif town != towns[0] and KeeperClaims.accept(town):
			note.call("claim_heard")
		hear_governor(town, note)
	var seat: City = towns[0]
	if road != "culture" and OwnNation.get_bar(seat) == "" and dares_rise(seat, day) and OwnNation.declare(seat, "iron"):
		note.call("nation")
	if OwnNation.is_seat(seat):
		rule_the_nation(seat, day / Calendar.DAYS_PER_MONTH, note)

# The odds the card gives, and how good they must be: the careless don't read them.
func dares_rise(seat: City, day: int) -> bool:
	if temper in ["careless", "grasping"] or not NationCoin.is_on(seat):
		return true
	return TownFront.get_rising_odds(seat) >= {"bold": 0.35, "cautious": 0.9}.get(temper, 0.65)

# With several towns, a loyal keeper is set over those around it. What a governor asks for is given, except by one who
# means to hold the land themselves; and one about to leave finds its towns let off their dues.
func hear_governor(town: City, note: Callable) -> void:
	if Governors.can_govern(town) and (town.realm["near"] as Array).size() >= 2 and float(TownSteward.get_loyalty(town, TownSteward.get_keeper(town))["score"]) >= 0.0:
		Realm.act(town, {"do": "govern"}, main.cities)
		note.call("governor")
	if not Governors.is_governor(town):
		return
	var state: Dictionary = town.realm[Governors.KEY]
	if state.has("asked"):
		Realm.act(town, {"do": "govern_no" if road == "conquest" else "govern_yes"})
		note.call("governor_answered")
	var ask: String = Governors.GENTLE if int(state["breaking"]) > 0 or road == "culture" else (Governors.FULL if road == "conquest" else Governors.FAIR)
	if str(state["ask"]) != ask:
		Realm.act(town, {"do": "govern_ask", "ask": ask})
		note.call("governor_asked")

# Steps a law on to the value wanted, as the card's button does.
func set_law(seat: City, part: String, value: String, note: Callable) -> void:
	var coming: Dictionary = seat.nation.get("coming", {})
	var policy: Dictionary = coming["policy"] if not coming.is_empty() else NationPolicy.get_policy(seat)
	var steps: int = posmod((OwnNation.LAWS[part] as Array).find(value) - (OwnNation.LAWS[part] as Array).find(policy[part]), (OwnNation.LAWS[part] as Array).size())
	for step: int in range(steps):
		OwnNation.change_law(seat, part)
	if steps > 0:
		note.call("law_%s_%s" % [part, value])

# A conqueror pays for wars in light coin while people still take it, and mends it before they won't, as the mint's card
# warns; the careless don't read the card. The others keep theirs whole.
func mind_the_mint(seat: City, note: Callable) -> void:
	var at_war: bool = road == "conquest" and OwnNation.is_at_war(seat)
	if at_war and temper != "careless":
		var struck_light: bool = str(NationPolicy.get_policy(seat)["weight"]) == "light"
		at_war = NationMint.get_trust(seat) >= (EconomyBalance.MINT_TRUST_POOR if struck_light else 0.75)
	set_law(seat, "weight", "light" if at_war else "full", note)
	set_law(seat, "mint", "plentiful" if at_war else "steady", note)
	if NationMint.recall(seat):
		note.call("coin_recalled")

func send_settlers(index: int, home: City, picker: RandomNumberGenerator, note: Callable) -> bool:
	# The page says when another town would be one too many to look to.
	if temper != "careless" and int(home.realm.get("in_person", 0)) >= int(home.realm.get("can_hold", EconomyBalance.REALM_IN_PERSON)):
		return false
	for leader: Household in DaughterTown.get_leaders(home):
		if DaughterTown.get_why_not(home, leader) != "":
			continue
		main.selected_city_index = index
		main.send_settlers(leader.id)
		if main.pending_settlers.is_empty():
			return false
		look_farther(picker, home)
		var site: Vector2i = choose_site(picker, home.tile)
		if site.x < 0 or not main.set_pending_founding_tile(site) or not main.found_daughter_town():
			main.keep_settlers_home()
			return false
		founded += 1
		note.call("settlers")
		return true
	return false

# Where the towns' own country is full, a player moves the map: outward a side at a time until there is ground.
func look_farther(picker: RandomNumberGenerator, home: City) -> void:
	var turn_first: int = picker.randi() % 8
	for look in range(16):
		if not main.region_founding_sites.is_empty():
			return
		var way: Vector2 = Vector2.RIGHT.rotated((turn_first + look) % 8 * PI / 4.0) * (1 + look / 8)
		var center: Vector2i = main.regional_terrain.wrap_tile(home.global_site + Vector2i(way * Vector2(main.NEIGHBOURHOOD_SIZE) * 0.8))
		main.look_farther(center)

func rule_the_nation(seat: City, month: int, note: Callable) -> void:
	mind_the_mint(seat, note)
	for key: String in ForeignAffairs.get_crowns(seat):
		var crown: Dictionary = ForeignAffairs.get_crown(seat, int(key))
		if not (crown["ask"] as Dictionary).is_empty():
			ForeignAffairs.answer_ask(seat, int(key), ForeignAffairs.can_grant(seat, crown))
			note.call("crown_asked")
	if road == "conquest":
		if month % 12 == 1:
			for one: Dictionary in seat.defense.front.get("neighbours", []):
				if OwnNation.describe_odds(one, OwnNation.get_fighters(seat)) == "looks well" and OwnNation.plan(seat, "war:%d" % int(one["id"])):
					OwnNation.plan(seat, "fighters")
					note.call("war")
					return
	elif month % 3 == 0:
		for what: String in [ForeignAffairs.PEACE, ForeignAffairs.TRADE]:
			for key: String in ForeignAffairs.get_crowns(seat):
				var crown: Dictionary = ForeignAffairs.get_crown(seat, int(key))
				var able: Array[Household] = ForeignAffairs.get_candidates(seat, crown)
				if able.is_empty() or ForeignAffairs.get_bar(seat, int(key), what) != "" or ForeignAffairs.has_treaty(seat, int(key), what):
					continue
				if ForeignAffairs.get_margin(seat, crown, what, able[0], 0) >= 0.0 and ForeignAffairs.send(seat, int(key), what, able[0].id, 0):
					note.call("envoy")
					return
	if month % 12 == 2 and bool(seat.defense.front.get("open", false)) and OwnNation.plan(seat, "settle"):
		note.call("settle")
