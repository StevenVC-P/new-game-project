extends SceneTree

# The player builds the town and families take up what it built (FounderBuilds), docs/FOUNDER_BUILDS.md.

const StakesTest = preload("res://tests/founding_stakes_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_only_where_the_player_builds()
	test_place_is_paid_for()
	test_nobody_is_assigned()
	test_taken_up()
	test_terms()
	test_bought()
	test_moving_from_hand_work()
	test_asking()
	test_left_alone()
	test_roof_first()
	test_draw()
	test_hands()
	test_strip()
	test_no_way_there()
	test_audited()
	test_houses()
	test_called_off()
	test_handed_over()
	test_said()
	test_saved()
	if failures > 0:
		push_error("Founder builds validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Founder builds validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town() -> City:
	return StakesTest.make_town(WhoPlans.BUILDER)

func live(city: City, days: int) -> void:
	for i in range(days):
		city.tick()

func find_ground(city: City, kind: String) -> Vector2i:
	for y in range(9, 28):
		for x in range(13, 34):
			if FounderBuilds.check(city, kind, Vector2i(x, y))["is_valid"] == true:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func put(city: City, kind: String) -> ConstructionProject:
	return FounderBuilds.put(city, kind, find_ground(city, kind))

# A farm of the town's, standing, with a family at work in it on these terms.
func make_place(city: City, terms: String, household: Household) -> Building:
	FounderBuilds.set_terms(city, terms)
	var building: Building = Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3))
	city.add_building(building, null)
	(city.founding.get_or_add("places", []) as Array).append({"project": -1, "building": building.id, "day": city.construction.day, "household": -1, "terms": "", "since": -1})
	FounderBuilds.take(city, household, {"building": building, "type": building.type, "tile": building.tile, "size": building.size})
	return building

func test_only_where_the_player_builds() -> void:
	for planner: String in ["", WhoPlans.FAMILIES, WhoPlans.PLAYER]:
		var city: City = StakesTest.make_town(planner)
		_check(not FounderBuilds.is_on(city) and FounderBuilds.put(city, "farm", find_ground(city, "farm")) == null and FounderBuilds.get_places(city).is_empty(), "nothing is built where the player doesn't build (%s)" % planner)
	var never: City = StakesTest.make_town("")
	FounderBuilds.look(never)
	FounderBuilds.advance_day(never)
	_check(never.founding.is_empty() and WhoPlans.is_planned(make_town()), "and a town never asked stays so")

func test_place_is_paid_for() -> void:
	var city: City = make_town()
	var wood: int = TownLedger.get_community(city, "wood")
	var project: ConstructionProject = put(city, "farm")
	_check(project != null and project.building_type == "farm" and city.construction.get_payer(project) == null, "a proper field goes up, and the community pays")
	project.claimant_household_id = city.households[0].id
	for i in range(40):
		if city.construction.get_project(project.id) != null:
			city.construction.advance_day()
	_check(city.construction.get_project(project.id) == null and TownLedger.get_community(city, "wood") <= wood - 4, "from its wood")
	_check(FounderBuilds.count(city)["built"] == 1 and int(FounderBuilds.get_places(city)[0]["building"]) >= 0, "and it is the town's")

func test_nobody_is_assigned() -> void:
	var city: City = make_town()
	var building: Building = Building.new(-1, "quarry", Vector2i(20, 20), Vector2i(3, 3))
	city.add_building(building, null)
	_check(building.assigned_workers == 0 and city.find_auto_assignment_household(building) == null, "an empty workplace is given to no one")

func test_taken_up() -> void:
	var city: City = make_town()
	var project: ConstructionProject = put(city, "farm")
	live(city, 2)
	_check(city.get_household_by_id(project.claimant_household_id) != null, "a family that wants the work takes the place up")
	live(city, 40)
	var place: Dictionary = FounderBuilds.get_places(city)[0]
	var building: Building = city.buildings[int(place["building"])]
	_check(building.assigned_household_id == int(place["household"]) and int(place["since"]) >= 0 and str(place["terms"]) == FounderBuilds.SHARE, "and works it when it stands, on the terms it came on")

func test_terms() -> void:
	var rate: float = 0.6
	_check(FounderBuilds.get_rate_on(rate, FounderBuilds.FREE, 10) == 0.0 and is_equal_approx(FounderBuilds.get_rate_on(rate, FounderBuilds.FREE, 400), 0.75), "a year free, then the town's part")
	_check(is_equal_approx(FounderBuilds.get_rate_on(rate, FounderBuilds.HEAVY, 0), 0.9) and FounderBuilds.get_rate_on(1.0, FounderBuilds.HEAVY, 0) == 1.0, "a heavy part is more, and never less than the compact")
	var kept: Dictionary = {}
	for terms: String in [FounderBuilds.FREE, FounderBuilds.SHARE, FounderBuilds.HEAVY]:
		var city: City = make_town()
		var household: Household = city.households[0]
		var farm: Building = make_place(city, terms, household)
		var before: int = TownLedger.get_share(household, "food")
		TownCompact.deliver_output(city, farm, "food", 100, {})
		kept[terms] = TownLedger.get_share(household, "food") - before
		_check(TownTenure.get_first_owners(city, farm).is_empty(), "the town's place is the town's, whoever works it")
		FounderBuilds.set_terms(city, FounderBuilds.HEAVY)
		_check(str(FounderBuilds.get_place(city, farm)["terms"]) == terms, "new terms don't touch who is already there")
	_check(kept["free"] > kept["share"] and kept["share"] > kept["heavy"] and kept["heavy"] > 0, "a family keeps more on gentler terms: %s" % kept)
	var city: City = make_town()
	var household: Household = city.households[0]
	household.value_strengths.clear()
	make_place(city, FounderBuilds.HEAVY, household)
	var trust: float = StakesTest.get_trust(household)
	city.construction.day = 60
	FounderBuilds.advance_day(city)
	_check(StakesTest.get_trust(household) < trust, "and a heavy part wears on it")

func test_bought() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var farm: Building = make_place(city, FounderBuilds.BUY, household)
	TownLedger.set_share(household, "food", 0)
	city.construction.day = 60
	FounderBuilds.advance_day(city)
	_check(not FounderBuilds.get_place(city, farm).is_empty(), "one that can't pay goes on owing")
	city.resources["food"] = 3000
	TownLedger.set_share(household, "food", 1500)
	FounderBuilds.advance_day(city)
	_check(FounderBuilds.get_place(city, farm).is_empty() and TownLedger.get_share(household, "food") < 1500 and int(FounderBuilds.count(city)["bought"]) == 1, "one that can buys it, and owes the compact's part only")
	_check(is_equal_approx(FounderBuilds.get_rate(city, farm, 0.6), 0.6), "from then on")

func test_moving_from_hand_work() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var garden: Building = Building.new(-1, "forager_garden", Vector2i(30, 20), Vector2i(3, 3))
	city.add_building(garden, household)
	_check(garden.assigned_household_id == household.id, "a family works by hand")
	var farm: Building = Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3))
	city.add_building(farm, null)
	_check(FounderBuilds.consider_moving(city, household, garden) and farm.assigned_household_id == household.id and garden.assigned_workers == 0, "and moves to a proper field that stands empty")

func test_asking() -> void:
	var city: City = make_town()
	live(city, 2)
	var asks: Array = FoundingStakes.get_list(city, "asks").filter(func(ask: Dictionary) -> bool: return not ask["home"])
	_check(not asks.is_empty(), "with nothing built, families ask for a place to work")
	var asked: Dictionary = asks[0]
	_check(FoundingStakes.get_days_left(city, asked) <= EconomyBalance.BUILDER_ASK_DAYS, "and wait so long")
	var household: Household = city.get_household_by_id(int(asked["household"]))
	FoundingStakes.act(city, {"do": "build", "household": household.id})
	var place: Dictionary = FounderBuilds.get_places(city).back()
	_check(int(place["household"]) == household.id and FoundingStakes.get_ask(city, household.id, false).is_empty(), "built for, it is theirs to work")
	var silent: City = make_town()
	live(silent, 36)
	_check(silent.buildings.any(func(b: Building) -> bool: return b.type == "forager_garden" and b.assigned_household_id >= 0) and FounderBuilds.get_places(silent).is_empty(), "unanswered, those who must eat scratch a garden of their own")

func test_left_alone() -> void:
	var city: City = make_town()
	_check(not FounderBuilds.is_left_alone(city), "a new town isn't left alone")
	city.construction.day += EconomyBalance.BUILDER_LEFT_DAYS
	_check(FounderBuilds.is_left_alone(city) and FounderBuilds.describe_store(city).contains("built nothing"), "one where nothing is built helps itself, and says so")
	var order: ConstructionProject = put(city, "farm")
	_check(not FounderBuilds.is_left_alone(city), "until something is built")
	city.construction.day += EconomyBalance.BUILDER_LEFT_DAYS
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	_check(FounderBuilds.get_ordered(city, "wood") == int(order.materials_needed["wood"]) and not FounderBuilds.is_left_alone(city), "or while what was ordered still waits for its materials")
	var wood: int = TownLedger.get_community(city, "wood")
	city.remove_resource("wood", wood, "used")
	TownLedger.charge(null, "wood", wood)
	_check(FounderBuilds.describe_wants(city).contains("waits for"), "and the strip says so: %s" % FounderBuilds.describe_wants(city))

func test_roof_first() -> void:
	var city: City = make_town()
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	city.resources["tools"] = EconomyBalance.BUILDER_TOOLS_ENOUGH
	_check(FounderBuilds.get_ordered(city, "wood") == 0, "with everyone housed the workshops have their wood")
	city.households[0].housing_status = Household.RESIDENCE_TEMPORARY
	var house: int = int(EconomyBalance.get_build_cost("house")["wood"])
	_check(FounderBuilds.get_ordered(city, "wood") == house, "a family in a tent comes before more tools")
	city.add_building(Building.new(-1, "woodcutter", find_ground(city, "woodcutter"), Vector2i(2, 2)), city.households[1])
	city.resources["wood"] = 3
	_check(FounderBuilds.describe_now(city).contains("%d wood and the store has 3" % house), "and the strip says what it waits for: %s" % FounderBuilds.describe_now(city))
	city.resources["tools"] = EconomyBalance.BUILDER_TOOLS_ENOUGH - 1
	_check(FounderBuilds.get_ordered(city, "wood") == 0, "but a town short of tools makes them first")

func test_draw() -> void:
	var city: City = make_town()
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	_check(is_zero_approx(FounderBuilds.get_draw(city)), "nothing ready draws no one")
	city.add_building(Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3)), null)
	var ready: int = FounderBuilds.count_ready(city)
	_check(ready == mini(1, city.get_empty_house_building_ids().size()), "a field without a house draws no one")
	city.add_building(Building.new(-1, "house", find_ground(city, "house"), city.construction.get_size("house")), null)
	_check(FounderBuilds.count_ready(city) == 1 and FounderBuilds.get_draw(city) > 0.0, "a house and a field standing ready draw settlers")
	var usual: float = FounderBuilds.get_draw(city)
	FounderBuilds.set_terms(city, FounderBuilds.FREE)
	var free: float = FounderBuilds.get_draw(city)
	FounderBuilds.set_terms(city, FounderBuilds.HEAVY)
	_check(free > usual and FounderBuilds.get_draw(city) < usual, "more on easy terms, fewer on hard ones")

# Every family at work, and a house ordered for whoever comes next: no one builds it until the town pays.
func test_hands() -> void:
	var worked: Dictionary = {}
	for paid: bool in [false, true]:
		var city: City = make_town()
		for household: Household in city.households:
			household.housing_status = Household.RESIDENCE_HOUSED
			city.add_building(Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3)), household)
			household.trust = -3
		var house: ConstructionProject = put(city, FounderBuilds.HOME)
		house.claimant_household_id = -1
		for household: Household in city.households:
			household.helping_project_id = -1
		FounderBuilds.set_paid(city, paid)
		var share: int = TownLedger.get_share(city.households[0], "food")
		city.construction.advance_day()
		worked[paid] = house.crew_household_ids.size()
		if paid:
			_check(int(city.founding.get("paid_out", 0)) == worked[paid] * EconomyBalance.BUILDER_PAY, "each is paid for its day: %s" % city.founding.get("paid_out", 0))
			_check(FounderBuilds.describe_hands(city)["title"] == "The town pays for hands", "and it is said")
		else:
			_check(not FounderBuilds.get_still(city).is_empty() and FounderBuilds.describe_hands(city)["buttons"][0]["do"] == "pay", "a site standing still offers to pay for hands: %s" % house.blocked_reason)
			_check(TownLedger.get_share(city.households[0], "food") == share, "no one is paid unasked")
	_check(worked[false] == 0 and worked[true] > 0, "paid, those at work give their spare hours: %s" % worked)

# The strip: a kind picked twice stays in hand, a click that can't build says why, and the terms are chosen by name.
func test_strip() -> void:
	var city: City = make_town()
	var strip: BuildStrip = BuildStrip.new()
	strip.rect = Rect2(0, 0, 100, 100)
	strip.is_building = true
	strip.options = [{"rect": Rect2(0, 0, 10, 10), "kind": "farm"}, {"rect": Rect2(20, 0, 10, 10), "do": "terms", "terms": FounderBuilds.FREE}]
	strip.click(city, Vector2(5, 5))
	strip.click(city, Vector2(5, 5))
	_check(strip.kind == "farm", "picked again, it stays in hand")
	strip.click(city, Vector2(25, 5))
	_check(FounderBuilds.get_terms(city) == FounderBuilds.FREE, "and the terms picked are the terms offered")
	var tile: Vector2i = find_ground(city, "farm")
	var pointed: Vector2i = tile + (city.construction.get_size("farm") - Vector2i.ONE) / 2
	strip.click_map(city, pointed)
	_check(city.construction.projects.size() == 1, "a click builds")
	_check(strip.click_map(city, pointed) and city.construction.projects.size() == 1 and bool(strip.note.get("bad", false)), "and one that can't says why: %s" % strip.note)

func test_no_way_there() -> void:
	var city: City = make_town()
	var tile: Vector2i = find_ground(city, "farm")
	var middle: Vector2i = tile + city.construction.get_size("farm") / 2
	city.logistics.get_site_store_route(middle)
	city.logistics.site_cache[middle] = {"tile": Vector2i(-1, -1), "effort": INF, "route": []}
	_check(FounderBuilds.check(city, "farm", tile)["message"] == "No one can get there from the store" and FounderBuilds.put(city, "farm", tile) == null, "nothing is ordered where no one can carry timber")

# What the independent read of 2026-12-31 found (docs/FOUNDER_BUILDS.md).
func test_audited() -> void:
	# Two sites weighed one after the other each look to their own trees.
	var city: City = make_town()
	var near: Building = Building.new(-1, "woodcutter", Vector2i(14, 10), Vector2i(3, 2))
	var far: Building = Building.new(-1, "woodcutter", Vector2i(30, 26), Vector2i(3, 2))
	city.woodland.nearest_trees(near)
	var told: Vector2i = city.woodland.nearest_trees(far)
	var fresh: City = make_town()
	_check(told == fresh.woodland.nearest_trees(far), "a site is judged by its own trees: %s" % told)
	# A family that leaves its work for a site keeps it over the month's turn.
	var family: Household = city.households[0]
	city.add_building(Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3)), family)
	var site: ConstructionProject = put(city, "farm")
	FounderBuilds.take(city, family, {"project": site, "type": "farm"}, FamilyInitiative.get_holding(city, family))
	OccupationReview.take_stock(city, family, [] as Array[Household])
	_check(family.work_change_from >= 0, "a move to a place being built outlasts the month")
	# Whoever comes next doesn't come into another family's terms.
	WhoPlans.forget(city, family)
	_check(int(FounderBuilds.get_places(city)[0]["household"]) == -1 and FounderBuilds.get_places(city)[0]["terms"] == "", "terms go with the family")
	# Hands are paid from the town's own food.
	FounderBuilds.set_paid(city, true)
	TownLedger.set_share(family, "food", TownLedger.get_share(family, "food") + TownLedger.get_community(city, "food"))
	_check(not FounderBuilds.pays(city), "and never from what families have laid by")
	city = StakesTest.make_town(WhoPlans.FAMILIES)
	live(city, 60)
	WhoPlans.hand_over(city)
	_check(not FounderBuilds.is_left_alone(city), "a town just handed over hasn't been left alone")

func test_houses() -> void:
	var city: City = make_town()
	live(city, 30)
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	var project: ConstructionProject = put(city, FounderBuilds.HOME)
	_check(project != null and project.is_home() and project.claimant_household_id < 0 and FounderBuilds.count_empty_houses(city) >= 1, "a house may be built for whoever comes next")

func test_called_off() -> void:
	var city: City = make_town()
	var tile: Vector2i = find_ground(city, "farm")
	FounderBuilds.put(city, "farm", tile)
	_check(FoundingStakes.pull_up(city, tile) and city.construction.projects.is_empty() and FounderBuilds.get_places(city).is_empty() and FounderBuilds.check(city, "farm", tile)["is_valid"] == true, "what isn't begun can be called off, and its ground is free")

func test_handed_over() -> void:
	var city: City = make_town()
	var farm: Building = make_place(city, FounderBuilds.SHARE, city.households[0])
	_check(WhoPlans.hand_over(city) and not FounderBuilds.is_on(city) and not FounderBuilds.get_place(city, farm).is_empty(), "handed to the families, what the town built stays the town's")
	city = StakesTest.make_town(WhoPlans.FAMILIES)
	_check(WhoPlans.hand_over(city) and FounderBuilds.is_on(city), "and a player may take the building up")

func test_said() -> void:
	var city: City = make_town()
	for terms: String in FounderBuilds.TERMS:
		_check(FounderBuilds.describe_terms(city, terms) != "", "the terms are said")
	_check(not FounderBuilds.OFFERED.has(FounderBuilds.HEAVY) and FounderBuilds.compare_terms(city).contains("first year free"), "the heavy part is no longer offered, and the others are said side by side")
	_check(FounderBuilds.describe_cost(city, "farm").contains("4 wood"), "what a field costs is said: %s" % FounderBuilds.describe_cost(city, "farm"))
	print("  " + FounderBuilds.describe_wants(city) + " " + FounderBuilds.describe_store(city))
	print("  " + FounderBuilds.describe_cost(city, "farm") + " " + FounderBuilds.describe_takers(city, "farm"))
	print("  " + FounderBuilds.describe_cost(city, "house") + " " + FounderBuilds.describe_takers(city, "house"))
	var tile: Vector2i = find_ground(city, "farm")
	FounderBuilds.put(city, "farm", tile)
	print("  " + str(FounderBuilds.describe_site(city, tile)))
	_check(not FounderBuilds.describe_site(city, tile).is_empty() and not WhoPlans.get_blocks(city).is_empty(), "and a site says who will work it")
	var founding: Dictionary = city.founding.duplicate(true)
	FounderBuilds.describe_wants(city)
	FounderBuilds.count(city)
	_check(city.founding == founding, "and looking changes nothing")

func test_saved() -> void:
	var city: City = make_town()
	FounderBuilds.set_terms(city, FounderBuilds.FREE)
	put(city, "farm")
	put(city, "woodcutter")
	live(city, 25)
	FounderBuilds.set_terms(city, FounderBuilds.BUY)
	put(city, "toolmaker")
	put(city, FounderBuilds.HOME)
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	for each: City in [city, copy]:
		live(each, 60)
	_check(GameState.capture_city(copy) == GameState.capture_city(city), "a town being built lives on the same after a load")
