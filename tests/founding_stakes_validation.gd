extends SceneTree

# Who plans the town (WhoPlans) and the stakes a planning player puts down (FoundingStakes), docs/BUILD_THE_TOWN.md.

const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_never_asked()
	test_stakes()
	test_homes_are_taken()
	test_asking()
	test_one_spot_asked_twice()
	test_silence()
	test_poor_ground()
	test_work()
	test_asked_work_counts()
	test_common_works_ask()
	test_pace()
	test_handing_over()
	test_what_it_teaches()
	test_shape_and_village()
	test_clock()
	test_saved()
	test_ground_is_given_back()
	if failures > 0:
		push_error("Founding stakes validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Founding stakes validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

static func make_town(planner: String = WhoPlans.PLAYER) -> City:
	var city: City = City.new("Staked Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	WholeWorld.turn_on(city)
	var woods: Array[Rect2i] = [Rect2i(2, 2, 8, 8)]
	city.local_map = HuntingTest.open_map(woods)
	for y in range(4, 30):
		for x in range(12, 36):
			city.local_map[y][x]["is_fertile"] = true
	city.influence.enabled = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, EconomyBalance.DEFAULT_COMPACT_PRESET)
	HomeSites.mark(city, Vector2i(12, 8), Vector2i(34, 26), HomeSites.LAND_PERMITTED)
	city.resources["food"] = 900
	city.resources["wood"] = 400
	if planner != "":
		WhoPlans.begin(city, planner)
	return city

func live(city: City, days: int) -> void:
	for i in range(days):
		city.tick()

# A family of a view: 1 holds with a plan, -1 with each seeing to its own.
static func give_view(household: Household, view: int) -> void:
	for value: String in ["deferential", "lawful", "self_governing", "free_spirited"]:
		household.value_strengths[value] = 0
	if view != 0:
		household.value_strengths["lawful" if view > 0 else "self_governing"] = 2

static func get_trust(household: Household) -> float:
	return household.trust + household.trust_progress

func test_never_asked() -> void:
	var city: City = make_town("")
	live(city, 30)
	_check(city.founding.is_empty() and WhoPlans.get_institution(city).is_empty() and WhoPlans.get_blocks(city).is_empty(), "a town never asked has nothing of it")
	_check(not FoundingStakes.put(city, FoundingStakes.HOME, Vector2i(20, 20)) and FoundingStakes.get_at(city, Vector2i(20, 20)).is_empty(), "and takes no stakes")
	var families: City = make_town(WhoPlans.FAMILIES)
	families.set_meta("no_ground_marks", true)
	live(families, 30)
	_check(not FoundingStakes.put(families, FoundingStakes.HOME, Vector2i(20, 20)), "nor does one its families plan")
	_check(int(families.founding["sites"]["own"]) > 0 and int(families.founding["sites"]["planned"]) == 0 and WhoPlans.get_way(families) < -EconomyBalance.PLAN_WAY_FROM, "where every site is a family's own word")
	_check(families.buildings.size() == city.buildings.size(), "and is built as it was before anyone was asked")

func test_stakes() -> void:
	var city: City = make_town()
	var kinds: Array[String] = FoundingStakes.get_kinds(city)
	_check(kinds[0] == FoundingStakes.HOME and kinds.has("farm") and kinds.has("woodcutter"), "homes and the first trades can be staked: %s" % str(kinds))
	var stores: Dictionary = city.resources.duplicate()
	_check(FoundingStakes.put(city, FoundingStakes.HOME, Vector2i(20, 14)) and FoundingStakes.put(city, "farm", Vector2i(24, 14)), "a home and a field are staked")
	_check(city.resources == stores, "for nothing")
	_check(FoundingStakes.get_at(city, Vector2i(20, 14))["kind"] == FoundingStakes.HOME and FoundingStakes.get_at(city, Vector2i(24, 14))["kind"] == "farm", "and read back where they stand")
	_check(not FoundingStakes.put(city, "farm", Vector2i(24, 14)), "nothing goes on another stake")
	_check(FoundingStakes.pull_up(city, Vector2i(24, 14)) and FoundingStakes.get_at(city, Vector2i(24, 14)).is_empty() and FoundingStakes.put(city, "farm", Vector2i(24, 14)), "one pulled up leaves its ground free")

func test_homes_are_taken() -> void:
	var city: City = make_town()
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(23, 14), Vector2i(26, 14), Vector2i(20, 18), Vector2i(23, 18), Vector2i(26, 18)]
	for tile: Vector2i in tiles:
		FoundingStakes.put(city, FoundingStakes.HOME, tile)
	live(city, 40)
	var homes: Array = city.buildings.filter(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == Building.BUILDING_HOUSE)
	var on_stakes: int = homes.filter(func(b: Building) -> bool: return tiles.any(func(t: Vector2i) -> bool: return Rect2i(t, TownConstruction.PLOT_SIZE).has_point(b.tile))).size()
	_check(homes.size() >= 3 and on_stakes >= 3, "families build on the stakes: %d of %d homes" % [on_stakes, homes.size()])
	var sites: Dictionary = city.founding["sites"]
	var settled: float = 0.0
	for quarrel: Dictionary in city.founding.get("settled", []):
		settled += EconomyBalance.PLAN_WAY_QUARREL * float(GroundQuarrels.WAYS[quarrel["how"]])
	_check(int(sites["planned"]) >= 3 and is_equal_approx(WhoPlans.get_way(city), EconomyBalance.PLAN_WAY_FROM + settled + EconomyBalance.PLAN_WAY_SITE * (int(sites["planned"]) - int(sites["own"]))), "and each site moves the town's way")

func test_asking() -> void:
	var city: City = make_town()
	for household: Household in city.households:
		give_view(household, 1)
	live(city, 9)
	var asks: Array = city.founding["asks"]
	_check(not asks.is_empty(), "with nothing staked, families ask where")
	_check(FoundingStakes.take_first_ask(city) and not FoundingStakes.take_first_ask(city), "the first is told once")
	if asks.is_empty():
		return
	var asked: Dictionary = asks[0]
	var household_id: int = int(asked["household"])
	var tile: Vector2i = asked["tile"]
	_check(tile.x >= 0, "each has a spot it would like")
	var own: int = int(city.founding["sites"]["own"])
	FoundingStakes.agree(city, household_id, asked["home"])
	_check(FoundingStakes.get_ask(city, household_id, asked["home"]).is_empty() and city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.tile == tile), "agreed to, it builds there")
	_check(int(city.founding["sites"]["own"]) == own + 1 and (city.founding.get("unasked", []) as Array).is_empty(), "on its own ground, and with leave")

func test_one_spot_asked_twice() -> void:
	var city: City = make_town()
	city.construction.day = 12
	for i in range(2):
		FoundingStakes.ask(city, city.households[i], "hut", true, true, Vector2i(22, 16), "", {})
	FoundingStakes.agree(city, city.households[0].id, true)
	var other: Dictionary = FoundingStakes.get_ask(city, city.households[1].id, true)
	_check(int(other.get("lost_to", -1)) == city.households[0].id and other["tile"] != Vector2i(22, 16), "the other hears its spot is gone, and asks for another")
	FoundingStakes.agree(city, city.households[1].id, true)
	GroundQuarrels.advance_day(city)
	var quarrel: Dictionary = GroundQuarrels.get_open(city)
	_check(quarrel.get("kind", "") == GroundQuarrels.POORER and int(quarrel["b"]) == city.households[0].id and str(GroundQuarrels.get_cards(city)[0]["lines"][0]).contains("asked for"), "and brings it before the player")

func test_silence() -> void:
	for view: int in [1, -1]:
		var city: City = make_town()
		for household: Household in city.households:
			give_view(household, view)
		live(city, 9)
		_check(not (city.founding["asks"] as Array).is_empty(), "they ask")
		live(city, EconomyBalance.STAKE_ASK_DAYS + 1)
		_check(int(city.founding["sites"]["own"]) > 0, "left unanswered, a family builds where it wanted")
		var unasked: int = (city.founding.get("unasked", []) as Array).size()
		_check(unasked > 0 if view < 0 else unasked == 0, "which only those who hold with governing themselves do without leave: %d of view %d" % [unasked, view])

func test_poor_ground() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	give_view(household, 0)
	var trust: float = get_trust(household)
	FoundingStakes.feel(city, household, {"tile": Vector2i(20, 20), "loss": EconomyBalance.STAKE_POOR - 1.0, "why": "far"}, true)
	_check(get_trust(household) == trust and (city.founding.get("grounds", []) as Array).is_empty(), "ground a little worse is only ground")
	FoundingStakes.feel(city, household, {"tile": Vector2i(20, 20), "loss": EconomyBalance.STAKE_POOR + 1.0, "why": "far"}, true)
	_check(get_trust(household) < trust and (city.founding["grounds"] as Array).size() == 1, "much worse is felt and remembered")
	_check(not FoundingStakes.suits(household, {"loss": EconomyBalance.STAKE_REFUSED + 1.0}) and FoundingStakes.suits(household, {"loss": EconomyBalance.STAKE_REFUSED - 1.0}), "and the worst is refused")
	var patient: float = 0.0
	give_view(household, 1)
	patient = FoundingStakes.get_patience(household)
	give_view(household, -1)
	_check(patient > FoundingStakes.get_patience(household), "those who hold with a plan put up with more")

func test_work() -> void:
	var city: City = make_town()
	for x in range(4):
		FoundingStakes.put(city, "farm", Vector2i(14 + x * 5, 10))
	live(city, 25)
	var fields: int = city.buildings.filter(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == "farm" and b.tile.y == 10).size() + city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.tile.y == 10).size()
	_check(fields > 0, "families take up the work staked for them: %d" % fields)

# Work asked about is work taken: the next family sees it, and answers another want.
func test_asked_work_counts() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var makers: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_WOOD)
	var output: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD)
	var type: String = BuildingTiers.get_hand_work_type("woodcutter")
	FoundingStakes.ask(city, household, type, false, true, FamilyInitiative.choose_site(city, household, type), "", {})
	_check(FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_WOOD) == makers + 1, "a family asking where to cut wood counts as a woodcutter")
	_check(FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD) > output, "and what it will bring in is counted")
	FoundingStakes.clear(city)
	_check(FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_WOOD) == makers, "and no longer once nothing is asked")

# The town's own works ask where too, and are never put up behind the planner's back.
func test_common_works_ask() -> void:
	for how: String in ["agree", "stake", "silent", "hand", "families"]:
		var city: City = make_town(WhoPlans.FAMILIES if how == "families" else WhoPlans.PLAYER)
		city.commissions_enabled = true
		city.resources["wood"] = 900
		var work: String = Building.BUILDING_STOREHOUSE
		var record: Dictionary = TownCommissions.commission(city, work, TownCommissions.ANYWHERE)
		live(city, 2)
		var asking: Array = FoundingStakes.get_asking(city).filter(func(asked: Dictionary) -> bool: return asked.has("work"))
		if how == "families":
			_check(asking.is_empty() and record["state"] == TownCommissions.BUILDING, "where families plan, they site it")
			continue
		_check(asking.size() == 1 and record["state"] == TownCommissions.WAITING, "the storehouse asks where")
		var spot: Vector2i = asking[0]["tile"]
		match how:
			"agree":
				FoundingStakes.act(city, {"do": "agree", "household": 0, "home": false, "work": int(record["id"])})
			"stake":
				for x in range(14, 34):
					if Vector2i(x, 20) != spot and FoundingStakes.check(city, work, Vector2i(x, 20))["is_valid"] == true:
						spot = Vector2i(x, 20)
				_check(FoundingStakes.put(city, work, spot) and TownCommissions.count_open(city) == 1, "a stake answers it, and is no second storehouse")
			"silent":
				live(city, EconomyBalance.STAKE_ASK_DAYS)
			"hand":
				WhoPlans.hand_over(city)
				live(city, 2)
				_check(not record.has("asked") and record["state"] != TownCommissions.WAITING, "handed over while it asks, the families site it at once")
				continue
		live(city, 2)
		_check(record["state"] != TownCommissions.WAITING and record["site"] == spot, "%s: it goes where it should: %s, %s, %s" % [how, record["state"], record["site"], spot])

# Ground held for a stake is free again when the stake goes: after a load, on a hand-over, and at Market Town.
func test_ground_is_given_back() -> void:
	var spot: Vector2i = Vector2i(24, 14)
	for how: String in ["pull", "hand", "town"]:
		var before: City = make_town()
		_check(FoundingStakes.put(before, "farm", spot), "a field is staked")
		_check(FoundingStakes.check(before, "farm", spot)["is_valid"] != true, "and its ground is held")
		HomeSites.mark(before, spot, spot, HomeSites.LAND_PERMITTED)
		_check(HomeSites.get_land(before, spot) == HomeSites.LAND_NONE, "marking land for homes leaves a work stake out")
		var city: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(before))))
		match how:
			"pull": FoundingStakes.pull_up(city, spot)
			"hand": WhoPlans.hand_over(city)
			"town": city.settlement.reach(SettlementStage.TOWN)
		_check(FoundingStakes.get_list(city, "stakes").is_empty() and FoundingStakes.check(city, "farm", spot)["is_valid"] == true, "loaded, and then (%s), the ground is free" % how)

func test_pace() -> void:
	var city: City = make_town()
	live(city, 9)
	_check((city.founding["begun"] as Array).size() == FamilyDevelopment.MAX_PROJECTS_PER_PASS, "homes come no faster than where families plan")
	var twice: Dictionary = {}
	for asked: Dictionary in city.founding["asks"]:
		var key: String = "%d %s" % [int(asked["household"]), asked["home"]]
		_check(not twice.has(key), "nobody asks twice about one thing")
		twice[key] = true

func test_handing_over() -> void:
	var city: City = make_town()
	give_view(city.households[0], 1)
	give_view(city.households[1], -1)
	var before: Array = [get_trust(city.households[0]), get_trust(city.households[1])]
	FoundingStakes.put(city, "farm", Vector2i(24, 14))
	_check(WhoPlans.hand_over(city) and not WhoPlans.is_planned(city) and is_zero_approx(WhoPlans.get_way(city) - (EconomyBalance.PLAN_WAY_FROM - EconomyBalance.PLAN_HANDOVER)), "the planning passes to the families")
	_check(city.construction.validate("farm", Vector2i(24, 14))["is_valid"] == true and (city.founding["stakes"] as Array).is_empty(), "the stakes for work come up")
	_check(get_trust(city.households[0]) < float(before[0]) and get_trust(city.households[1]) > float(before[1]), "some are sorry, some glad")
	_check(not WhoPlans.hand_over(city), "and it happens once")

func test_what_it_teaches() -> void:
	for planner: String in WhoPlans.ORDER:
		var city: City = make_town(planner)
		var found: Dictionary = WhoPlans.get_institution(city)
		_check(LivedBy.get_institutions(city).any(func(each: Dictionary) -> bool: return each["name"] == found["name"]), "it teaches as a law does")
		for value: String in found["felt"]:
			_check(CultureValues.get_category_of(value) != "", "%s is a belief" % value)
	var planned: Dictionary = WhoPlans.get_institution(make_town(WhoPlans.PLAYER))["felt"]
	var own: Dictionary = WhoPlans.get_institution(make_town(WhoPlans.FAMILIES))["felt"]
	_check(planned != own, "and the two ways teach differently")

func build_homes(city: City, near: bool) -> void:
	for i in range(city.households.size()):
		var home: Building = Building.new(-1, Building.BUILDING_HOUSE, Vector2i(20 + i % 3 * 2, 14 + i / 3 * 2) if near else Vector2i(13 + i % 3 * 9, 9 + i / 3 * 9), Vector2i.ONE)
		city.add_building(home, city.households[i])
		city.households[i].residence_building_id = city.buildings.size() - 1
		city.households[i].housing_status = Household.RESIDENCE_HOUSED
		var field: Building = Building.new(-1, "forager_garden", home.tile + (Vector2i(0, 12) if near else Vector2i(1, 0)), Vector2i(3, 3))
		city.add_building(field, city.households[i])

func test_shape_and_village() -> void:
	for near: bool in [true, false]:
		var city: City = make_town()
		build_homes(city, near)
		city.settlement.reach(SettlementStage.VILLAGE)
		var shape: String = WhoPlans.get_shape(city)
		_check(shape == (WhoPlans.HEART if near else WhoPlans.WORK), "how the first homes lie is read: %s" % shape)
		_check(LivedBy.get_institutions(city).any(func(each: Dictionary) -> bool: return each["name"] == WhoPlans.SHAPES[shape]["name"]), "and teaches")
		for value: String in EconomyBalance.PLAN_SHAPE_FELT[shape]:
			_check(CultureValues.get_category_of(value) != "", "%s is a belief" % value)
		var context: Dictionary = HomeSites.get_context(city, city.households[0])
		_check(float(context["work_pull"]) == (0.0 if near else EconomyBalance.PLAN_SHAPE_PULL), "and draws the next homes the same way")
		_check(WhoPlans.get_cards(city).size() == 1, "the village is asked who plans it")
		if near:
			city.construction.day += EconomyBalance.PLAN_VILLAGE_DAYS
			WhoPlans.advance_day(city)
			_check(WhoPlans.get_cards(city).is_empty() and WhoPlans.is_planned(city), "unanswered, it goes on as before")
		else:
			WhoPlans.act(city, WhoPlans.get_cards(city)[0]["buttons"][1]["action"])
			_check(WhoPlans.get_cards(city).is_empty() and not WhoPlans.is_planned(city), "handed over, the families plan")
	var never: City = make_town("")
	never.settlement.reach(SettlementStage.VILLAGE)
	_check(never.founding.is_empty() and WhoPlans.get_cards(never).is_empty(), "a town never asked isn't asked now")

func test_clock() -> void:
	_check(WhoPlans.get_day_seconds(make_town()) > SimulationClock.DEFAULT_DAY_SECONDS_AT_1X, "a planned founding is slower")
	_check(WhoPlans.get_day_seconds(make_town(WhoPlans.FAMILIES)) == SimulationClock.DEFAULT_DAY_SECONDS_AT_1X and WhoPlans.get_day_seconds(make_town("")) == SimulationClock.DEFAULT_DAY_SECONDS_AT_1X, "and no other is")

func test_saved() -> void:
	var city: City = make_town()
	FoundingStakes.put(city, "farm", Vector2i(24, 14))
	FoundingStakes.put(city, FoundingStakes.HOME, Vector2i(20, 14))
	live(city, 9)
	var saved: Dictionary = bytes_to_var(var_to_bytes(GameState.capture_city(city)))
	var back: City = GameState.restore_city(saved)
	_check(back.founding == city.founding, "stakes, asks and the way come back")
	live(city, 25)
	live(back, 25)
	_check(GameState.capture_city(back) == GameState.capture_city(city), "and the town lives on the same")
	for how: String in ["agree_all", "silent"]:
		city = make_town()
		city.commissions_enabled = true
		city.resources["wood"] = 900
		TownCommissions.commission(city, Building.BUILDING_STOREHOUSE, TownCommissions.ANYWHERE)
		live(city, 2)
		back = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
		_check(FoundingStakes.get_asking(back) == FoundingStakes.get_asking(city), "a work that asks where still asks after a load")
		for each: City in [city, back]:
			if how == "agree_all":
				FoundingStakes.act(each, {"do": how})
			live(each, 12)
		_check(GameState.capture_city(back) == GameState.capture_city(city), "and stands the same (%s)" % how)
