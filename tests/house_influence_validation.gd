extends SceneTree

# Houses of influence, where a town's homes come from, and the Families page of a large town (HouseInfluence, TownOrigins,
# TownDemographics.get_tables; docs/CITY_QUARTERS.md): a house stands by what it has and comes down when it loses it; the
# one that leads moves others and is given nothing; every home has one origin through all that befalls a quarter; and the
# page shows every family once, reads them truly and changes nothing.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_standing", "test_rise_and_fall", "test_leads_change_hands", "test_beliefs", "test_trade", "test_arms", "test_quarters_speak", "test_small_towns", "test_origins_dealt", "test_origins_lived", "test_origins_told", "test_tables", "test_the_page", "test_reading_changes_nothing", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("House influence validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("House influence validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A town of thirty families in five lines of six. All hold alike and nothing is owed between them.
func town(families: int = 30, on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	TownQuarters.turn_on(city)
	if on:
		city.set_meta(HouseInfluence.PART, true)
		city.set_meta(LivedBy.PART, true)
	while city.households.size() < families:
		city.households.append(Household.new(city.get_next_household_id(), -1, Household.WORK_PREF_NEUTRAL, 4, Household.RESIDENCE_TEMPORARY))
	for index: int in city.households.size():
		var household: Household = city.households[index]
		household.origin_household_id = city.households[index % 5].id
		household.values = {}
		household.value_strengths = {}
		household.value_evidence = {}
		household.stores_share = {}
		household.ties = []
		household.larder = 100.0
		household.contentment = 2
	return city

func line_of(city: City, index: int) -> int:
	return city.households[index].id

func homes(city: City, index: int) -> Array:
	return GreatFamilies.get_homes(city, line_of(city, index))

func months(city: City, count: int) -> void:
	for _month: int in count:
		city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
		city.construction.day += 30
		GreatFamilies.advance_month(city)
		HouseInfluence.advance_month(city)

func lead(city: City, sphere: String) -> int:
	return int(HouseInfluence.get_lead(city, sphere).get("line", -1))

func set_larders(city: City, index: int, food: float) -> void:
	for household: Household in homes(city, index):
		household.larder = food

func test_standing() -> bool:
	var city: City = town()
	set_larders(city, 1, 900.0)
	months(city, 1)
	_check(GreatFamilies.get_known(city).size() == 5 and HouseInfluence.get_ranked(city).size() == 5, "the five lines are the town's houses")
	var worth: float = 0.0
	for line: int in GreatFamilies.get_known(city):
		worth += float(HouseInfluence.measure(city)[line][HouseInfluence.TRADE]["goods"])
	_check(absf(worth - EconomyBalance.HOUSE_GOODS) < 0.01, "what they hold is shared out whole between them: %.2f" % worth)
	_check(lead(city, HouseInfluence.TRADE) == line_of(city, 1), "who holds most leads in trade")
	_check(lead(city, HouseInfluence.ARMS) == -1, "and no one leads where no one has anything")
	return true

func test_rise_and_fall() -> bool:
	var city: City = town()
	set_larders(city, 1, 900.0)
	months(city, 14)
	var line: int = line_of(city, 1)
	_check(HouseInfluence.get_trend(city, line, HouseInfluence.TRADE) == 0, "a year of the same is steady")
	var high: float = HouseInfluence.get_points(city, line, HouseInfluence.TRADE)
	set_larders(city, 1, 40.0)
	set_larders(city, 2, 900.0)
	months(city, 1)
	_check(HouseInfluence.get_points(city, line, HouseInfluence.TRADE) > high * 0.8, "one bad month doesn't end a house")
	months(city, 11)
	_check(HouseInfluence.get_trend(city, line, HouseInfluence.TRADE) == -1 and HouseInfluence.get_trend(city, line_of(city, 2), HouseInfluence.TRADE) == 1, "in a year one has fallen and another risen")
	_check(HouseInfluence.get_change(city, line, HouseInfluence.TRADE)["why"] == HouseInfluence.FALLS["goods"], "and it is said why")
	_check(lead(city, HouseInfluence.TRADE) == line_of(city, 2), "the lead has passed")
	_check(city.settlement.chronicle.any(func(entry: Dictionary) -> bool: return str(entry["text"]).contains("came to lead the town in trade, in place of")), "and the town's story tells it")
	# Down to nobody.
	for household: Household in homes(city, 2):
		household.origin_household_id = line_of(city, 3)
	months(city, 1)
	_check(not GreatFamilies.get_table(city, "standing").has(str(line_of(city, 2))) and lead(city, HouseInfluence.TRADE) != line_of(city, 2), "a house that is no more leads nothing")
	return true

func test_leads_change_hands() -> bool:
	var city: City = town()
	set_larders(city, 1, 300.0)
	months(city, 6)
	set_larders(city, 2, 306.0)
	months(city, 40)
	_check(lead(city, HouseInfluence.TRADE) == line_of(city, 1), "a hair's breadth doesn't unseat a house")
	var told: int = city.settlement.chronicle.filter(func(entry: Dictionary) -> bool: return str(entry["text"]).contains("to lead the town in trade")).size()
	_check(told == 1, "so the story isn't told over and over (%d)" % told)
	return true

func test_beliefs() -> bool:
	var city: City = town()
	for household: Household in homes(city, 0):
		household.values = {CultureValues.get_category_of("sharing"): ["sharing"]}
		HouseholdCharacter.set_strength(household, "sharing", 2)
	for household: Household in city.households:
		if city.get_lineage_origin_id(household) != line_of(city, 0):
			for other: Household in homes(city, 0):
				HouseholdMemory.touch_tie(city, household, other, 1, "a kindness")
	months(city, 1)
	_check(lead(city, HouseInfluence.BELIEFS) == line_of(city, 0), "who is followed leads in beliefs")
	_check(LivedBy.get_lessons(city).any(func(lesson: Dictionary) -> bool: return lesson["value"] == "sharing" and float(lesson["lean"]) > 0.0), "and its beliefs are taught: %s" % [LivedBy.get_lessons(city)])
	var other: Household = homes(city, 1)[0]
	for _month: int in 200:
		city.construction.day += 30
		LivedBy.advance_month(city)
	_check(HouseholdCharacter.get_strength(other, "sharing") > 0, "in good years others come to them")
	var off: City = town(30, false)
	off.product_lines["great"] = city.product_lines["great"].duplicate(true)
	_check(HouseInfluence.get_institution(off).is_empty(), "with the part off it teaches no one")
	return true

func test_trade() -> bool:
	var city: City = town()
	set_larders(city, 1, 900.0)
	months(city, 1)
	(GreatFamilies.own_table(city, "leads")[HouseInfluence.TRADE] as Dictionary)["what"] = "weaver"
	var terms: Array = []
	HouseInfluence.add_term(city, "weaver", 1.0, terms)
	_check(terms.size() == 1 and float(terms[0]["weight"]) > 0.0 and float(terms[0]["weight"]) <= EconomyBalance.HOUSE_DRAWS and str(terms[0]["reason"]).contains("made a name by it"), "its trade draws families, and they say why: %s" % [terms])
	HouseInfluence.add_term(city, "farm", 1.0, terms)
	HouseInfluence.add_term(city, "weaver", 0.0, terms)
	_check(terms.size() == 1, "but no other trade does, nor any while survival comes first")
	var stranger: Household = homes(city, 3)[0]
	var own: Household = homes(city, 1)[0]
	stranger.proficiency = {}
	own.proficiency = {}
	HouseholdEconomy.learn(stranger, {"weaver": 1.0}, city)
	HouseholdEconomy.learn(own, {"weaver": 1.0}, city)
	_check(is_equal_approx(stranger.proficiency["weaver"], own.proficiency["weaver"]), "a stranger learns it as fast as the house's own")
	_check(HouseInfluence.get_learning(city, "weaver") > 1.0 and HouseInfluence.get_learning(city, "farm") == 1.0 and HouseInfluence.get_quarter_learning(city, "cloth") > 1.0 and HouseInfluence.get_quarter_learning(city, "fields") == 1.0, "and faster than they would have, in the quarters too")
	return true

func test_arms() -> bool:
	var city: City = town()
	for household: Household in homes(city, 2):
		household.military_proficiency = {MilitarySkill.FORMATION: 0.6}
	months(city, 1)
	var line: int = line_of(city, 2)
	_check(lead(city, HouseInfluence.ARMS) == line, "who can fight leads in arms")
	var theirs: Array = [homes(city, 2)[0].id, homes(city, 3)[0].id]
	var others: Array = [homes(city, 3)[0].id, homes(city, 4)[0].id]
	_check(HouseInfluence.get_front(city, theirs) > 0.0 and HouseInfluence.get_front(city, others) == 0.0, "it steadies a line only when it stands in it")
	var before: float = HouseInfluence.get_points(city, line, HouseInfluence.ARMS)
	HouseInfluence.after_fight(city, theirs, false)
	HouseInfluence.after_fight(city, theirs, false)
	months(city, 12)
	_check(HouseInfluence.get_points(city, line, HouseInfluence.ARMS) < before, "a fight lost with it in front is held against it")
	_check(HouseInfluence.get_change(city, line, HouseInfluence.ARMS)["why"] == HouseInfluence.FALLS["renown"], "and said to be why")
	months(city, 120)
	_check(not GreatFamilies.get_table(city, "renown").has(str(line)), "and in time forgotten")
	return true

func test_quarters_speak() -> bool:
	var city: City = town()
	var quarter: Dictionary = add_quarter(city, "tools", 300)
	QuarterHouses.own_table(city, "voices")[str(quarter["id"])] = {"household": homes(city, 4)[1].id, "since": city.construction.day, "how": QuarterHouses.TRUSTED}
	months(city, 1)
	_check(lead(city, HouseInfluence.BELIEFS) == line_of(city, 4), "three hundred families look to it, so it leads in beliefs")
	_check(float(HouseInfluence.measure(city)[line_of(city, 4)][HouseInfluence.TRADE]["quarter"]) < float(HouseInfluence.measure(city)[line_of(city, 4)][HouseInfluence.BELIEFS]["quarter"]), "one that is trusted counts less in trade")
	QuarterHouses.own_table(city, "voices").clear()
	months(city, 14)
	_check(HouseInfluence.get_trend(city, line_of(city, 4), HouseInfluence.BELIEFS) == -1, "when they no longer do, it falls")
	return true

func test_small_towns() -> bool:
	var city: City = town(12)
	for household: Household in city.households:
		household.origin_household_id = city.households[int(household.id) % 2].id
	set_larders(city, 1, 900.0)
	months(city, 3)
	_check(HouseInfluence.get_blocks(city).is_empty() and HouseInfluence.get_lead(city, HouseInfluence.TRADE).is_empty(), "a village reckons with no houses")
	return true

# --- Origins ------------------------------------------------------------------------------------------------

func add_quarter(city: City, livelihood: String, families: int) -> Dictionary:
	var quarter: Dictionary = TownQuarters.add(city, "n")
	var cohort: Dictionary = TownQuarters.get_cohort(quarter, livelihood)
	cohort["stages"] = [[families / 5, 0, 0, 0], [families / 5, families / 5, 0, 0], [families / 5, families / 5, families / 5, 0], [families / 5, 0, families / 5, families / 5], [families - 4 * (families / 5), 0, 0, families / 10]]
	cohort["callings"] = {"": families}
	cohort["skill"] = 0.5 * families
	cohort["values"] = {"thrifty": families}
	for good: String in QuarterLife.BOUGHT:
		cohort["goods"][good] = 60.0 * families
	quarter["homes"] = families
	return quarter

func whole(cohort: Dictionary) -> bool:
	return TownOrigins.count(cohort["origins"]) == TownQuarters.count_families(cohort) and cohort["origins"].values().all(func(homes_of: int) -> bool: return homes_of > 0)

func test_origins_dealt() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var cohort: Dictionary = TownQuarters.get_cohort(add_quarter(town(), "fields", 500), "fields")
	cohort["origins"] = {"here": 200, "Holtham": 180, "Marrow Ford": 120}
	var kept: bool = true
	for take: int in [1, 7, 60, 200, 0]:
		var part: Dictionary = TownQuarters.split(cohort, take, rng)
		kept = kept and whole(cohort) and TownOrigins.count(part["origins"]) == take
		TownQuarters.merge(cohort, part)
		kept = kept and whole(cohort)
	_check(kept and cohort["origins"] == {"here": 200, "Holtham": 180, "Marrow Ford": 120}, "however a cohort parts and joins, every home keeps its one origin: %s" % [cohort["origins"]])
	# The count takes no lot out of the town's own: the same town with and without it splits the same.
	var first: Dictionary = TownQuarters.get_cohort(add_quarter(town(), "fields", 500), "fields")
	var second: Dictionary = first.duplicate(true)
	first["origins"] = {"here": 100, "a": 100, "b": 100, "c": 100, "d": 100}
	var one: RandomNumberGenerator = RandomNumberGenerator.new()
	var two: RandomNumberGenerator = RandomNumberGenerator.new()
	one.seed = 5
	two.seed = 5
	TownQuarters.split(first, 90, one)
	TownQuarters.split(second, 90, two)
	_check(first["stages"] == second["stages"] and one.state == two.state, "and counting changes no lot")
	# As an older save has it.
	second.erase("origins")
	var old: Dictionary = TownQuarters.split(second, 40, two)
	_check(old["origins"] == {TownOrigins.UNTOLD: 40} and whole(second), "homes from before the count are untold, not guessed at")
	return true

func test_origins_lived() -> bool:
	var city: City = town()
	city.defense.front["sources"] = [{"name": "Holtham", "part": 0.7, "folk": {}, "why": ""}, {"name": "Marrow Ford", "part": 0.3, "folk": {}, "why": ""}]
	var quarter: Dictionary = add_quarter(city, "fields", 300)
	TownQuarters.get_cohort(quarter, "fields")["origins"] = {TownOrigins.FOUNDERS: 300}
	city.add_resource("food", 200000, "test")
	for month: int in range(1, 49):
		city.resources["migration_month_index"] = month
		city.construction.day += 30
		QuarterLife.advance_month(city)
		QuarterLife.finish(city)
		for cohort: Dictionary in QuarterLife.get_cohorts(city):
			if not whole(cohort):
				_check(false, "month %d: %d families, origins %s" % [month, TownQuarters.count_families(cohort), cohort["origins"]])
				return true
	var homes_from: Dictionary = TownOrigins.read_town(city)["homes"]
	_check(int(homes_from.get(TownOrigins.HERE, 0)) > 0, "couples who wed here were raised here: %s" % [homes_from])
	_check(int(homes_from.get("Holtham", 0)) > int(homes_from.get("Marrow Ford", 0)), "and newcomers are known by the towns they left")
	return true

func test_origins_told() -> bool:
	var city: City = town()
	var founder: Household = city.households[0]
	var child: Household = city.households[20]
	child.generation = 1
	var newcomer: Household = city.households[21]
	WorldTowns.remember_origin(city, newcomer, {"name": "Holtham", "why": "after a bad harvest"})
	_check([TownOrigins.get_origin(city, founder), TownOrigins.get_origin(city, child), TownOrigins.get_origin(city, newcomer), TownOrigins.get_origin(city, city.households[22])] == [TownOrigins.FOUNDERS, TownOrigins.HERE, "Holtham", TownOrigins.AWAY], "each is known for what it is")
	var quarter: Dictionary = TownQuarters.add(city, "n")
	TownQuarters.fold(city, newcomer, quarter, "fields")
	city.households.erase(newcomer)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var again: Household = TownQuarters.unfold(city, quarter, "fields", rng)
	_check(TownOrigins.get_origin(city, again) == "Holtham", "and still is after years in a quarter")
	return true

# --- The page -----------------------------------------------------------------------------------------------

func city_of_all() -> City:
	var city: City = town()
	add_quarter(city, "tools", 300)
	add_quarter(city, "fields", 700)
	set_larders(city, 1, 900.0)
	months(city, 3)
	return city

func test_tables() -> bool:
	var city: City = city_of_all()
	var families: int = TownQuarters.get_town_families(city)
	_check(families == 1030 and TownOrigins.count(TownOrigins.read_town(city)["homes"]) == families, "every home has its origin")
	var seen: Dictionary = TownDemographics.look(city)
	_check(seen["stages"].reduce(func(sum: int, each: int) -> int: return sum + each, 0) == families and seen["trust"].reduce(func(sum: int, each: int) -> int: return sum + each, 0) == families, "every family is in one stage of life and has one view of the player")
	var tables: Array = TownDemographics.get_tables(city)
	_check(tables.map(func(table: Dictionary) -> String: return table["id"]) == ["people_origins", "people_work", "people_ages", "people_homes", "people_beliefs", "people_arms"], "born, work and skill, ages, homes, beliefs, arms")
	for table: Dictionary in tables:
		for block: Dictionary in table["blocks"]:
			for item: Dictionary in block.get("items", []):
				_check(float(item["part"]) >= 0.0 and float(item["part"]) <= 1.0 and str(item["value"]) != "", "%s: %s" % [table["title"], item])
	var parts: float = (tables[0]["blocks"][0]["items"] as Array).reduce(func(sum: float, item: Dictionary) -> float: return sum + float(item["part"]), 0.0)
	_check(absf(parts - 1.0) < 0.001, "the origins make the whole town")
	return true

func rows_in(blocks: Array, into: Array) -> Array:
	for block: Dictionary in blocks:
		if (block.get("action", {}) as Dictionary).get("action", "") == "focus_household":
			into.append(int(block["action"]["household"]))
		rows_in(block.get("blocks", []), into)
	return into

func test_the_page() -> bool:
	var small: City = town(12)
	_check(not SidebarFamiliesPage.is_grouped(small) and str(SidebarFamiliesPage.get_roster_blocks(small, SidebarFamiliesPage.DEFAULT_ROSTER)).contains("Who lives here"), "a dozen families are still a list")
	var city: City = city_of_all()
	var leaving: Household = city.households[17]
	leaving.housing_status = Household.RESIDENCE_UNSHELTERED
	var blocks: Array = SidebarFamiliesPage.get_roster_blocks(city, SidebarFamiliesPage.DEFAULT_ROSTER)
	var heads: Array = blocks.filter(func(block: Dictionary) -> bool: return block["kind"] == "heading").map(func(block: Dictionary) -> String: return block["text"])
	_check(heads == ["Needs you", "Houses of influence", "Who lives here", "Families of the old town", "The quarters"], "the page's parts: %s" % [heads])
	_check(blocks.size() < 45, "a thousand families are a page to read, not a roll (%d blocks)" % blocks.size())
	_check(rows_in(blocks.filter(func(block: Dictionary) -> bool: return block["kind"] == "family"), []).has(leaving.id), "one without shelter is at the top")
	var groups: Array = rows_in(blocks.filter(func(block: Dictionary) -> bool: return str(block.get("id", "")).begins_with("families_at_")), [])
	groups.sort()
	_check(groups == city.households.map(func(household: Household) -> int: return household.id), "every family of the old town is in one group, once")
	var listed: Array[Household] = SidebarFamiliesPage.get_listed(city, SidebarFamiliesPage.DEFAULT_ROSTER)
	_check(listed.size() == city.households.size() and listed[0] == leaving, "and the pages turn in the same order")
	var found: Array = SidebarFamiliesPage.get_roster_blocks(city, {"search": city.get_household_label(leaving.id), "filter": "all", "sort": "need"})
	_check(found.any(func(block: Dictionary) -> bool: return block["kind"] == "family" and block["action"]["household"] == leaving.id), "search still finds one by name")
	_check(str(SidebarFamiliesPage.get_household_blocks(city, homes(city, 1)[0])).contains("who lead the town in trade") and str(SidebarFamiliesPage.get_household_blocks(city, homes(city, 3)[0])).contains("houses, holding its place"), "a family's own page says of which house it is")
	var painter: SidebarPainter = SidebarPainter.new()
	var open: Dictionary = {}
	for block: Dictionary in blocks:
		if block.has("id"):
			open[block["id"]] = true
	for width: float in [300.0, 420.0]:
		var laid: Dictionary = painter.layout(blocks, 14.0, 0.0, width, open)
		_check(laid["prims"].all(func(prim: Dictionary) -> bool: return not prim.has("rect") or (prim["rect"] as Rect2).end.x <= 14.0 + width + 6.0 and (prim["rect"] as Rect2).size.x >= 0.0), "all of it opened fits %d wide" % width)
	return true

func test_reading_changes_nothing() -> bool:
	var city: City = city_of_all()
	for quarter: Dictionary in TownQuarters.get_list(city):
		for cohort: Dictionary in quarter["cohorts"].values():
			cohort.erase("origins")
	var before: String = var_to_str(GameState.capture_city(city))
	SidebarFamiliesPage.get_roster_blocks(city, SidebarFamiliesPage.DEFAULT_ROSTER)
	SidebarFamiliesPage.get_household_blocks(city, city.households[1])
	_check(var_to_str(GameState.capture_city(city)) == before, "looking leaves the town as it was, one from an older save too")
	return true

func test_saves() -> bool:
	var city: City = city_of_all()
	HouseInfluence.after_fight(city, [city.households[3].id], true)
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	copy.set_meta(HouseInfluence.PART, true)
	copy.set_meta(LivedBy.PART, true)
	for each: City in [city, copy]:
		for month: int in range(4, 24):
			months(each, 1)
			QuarterLife.advance_month(each)
			QuarterLife.finish(each)
			LivedBy.advance_month(each)
	_check(var_to_str(GameState.capture_city(city)) == var_to_str(GameState.capture_city(copy)), "a loaded town goes on the same")
	return true
