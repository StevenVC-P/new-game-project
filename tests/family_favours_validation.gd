extends SceneTree

# What the player does for one family, and who lives beside whom (FamilyFavours, NextDoor), docs/FAMILIES_IN_PLAY.md.

const StakesTest = preload("res://tests/founding_stakes_validation.gd")
const StandInPlanner = preload("res://tests/sim/stand_in_planner.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_trust_is_explained()
	test_who_minds()
	test_asks()
	test_out_of_wood()
	test_honour()
	test_house()
	test_own_place()
	test_next_door()
	test_marked_land()
	test_sent_for()
	test_page()
	test_off()
	test_saved()
	test_plays_on_from_a_save()
	if failures > 0:
		push_error("Family favours validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Family favours validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town() -> City:
	return StakesTest.make_town(WhoPlans.BUILDER)

func find_ground(city: City, kind: String) -> Vector2i:
	for y in range(9, 28):
		for x in range(13, 34):
			if FounderBuilds.check(city, kind, Vector2i(x, y))["is_valid"] == true:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func make_place(city: City, terms: String, household: Household) -> Building:
	FounderBuilds.set_terms(city, terms)
	var building: Building = Building.new(-1, "farm", find_ground(city, "farm"), Vector2i(3, 3))
	city.add_building(building, null)
	(city.founding.get_or_add("places", []) as Array).append({"project": -1, "building": building.id, "day": city.construction.day, "household": -1, "terms": "", "since": -1})
	FounderBuilds.take(city, household, {"building": building, "type": building.type, "tile": building.tile, "size": building.size})
	return building

# A house standing at `tile` with this family in it.
func settle(city: City, household: Household, tile: Vector2i) -> void:
	var house: Building = Building.new(-1, "house", tile, city.construction.get_size("house"))
	city.add_building(house, null)
	# A family without a home moves in by itself: here it is this one.
	for other: Household in city.households:
		if other.residence_building_id == house.id:
			other.residence_building_id = -1
			other.housing_status = Household.RESIDENCE_TEMPORARY
	household.residence_building_id = house.id
	household.housing_status = Household.RESIDENCE_HOUSED
	city.logistics.ensure_ready()

func believe(household: Household, values: Dictionary) -> void:
	household.value_strengths = values.duplicate()
	household.values = {}

func test_trust_is_explained() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	household.trust_log.clear()
	city.social.adjust_trust(household, 0.5, "petition answered")
	city.social.adjust_trust(household, 0.5, "petition answered")
	city.social.adjust_trust(household, -0.3, "a rival favoured", "you favoured Tom Ash")
	city.social.adjust_trust(household, 0.01, "steady decisions")
	city.social.adjust_trust(household, 0.4)
	var reasons: Array = FamilyFavours.get_trust_reasons(city, household)
	_check(household.trust_log.size() == 3 and reasons.size() == 2, "the same cause is one entry, one too small to matter isn't shown, one without a name isn't kept: %s" % [household.trust_log])
	_check(reasons[0] == {"text": "You gave it what it asked for", "good": true} and reasons[1] == {"text": "You favoured Tom Ash", "good": false}, "the weightiest first, in plain words: %s" % [reasons])
	city.construction.day += EconomyBalance.TRUST_LOG_DAYS
	_check(FamilyFavours.get_trust_reasons(city, household).is_empty(), "what is over a year old is no longer given as a reason")
	for i: int in range(20):
		city.social.adjust_trust(household, 0.01, "cause %d" % i)
	_check(household.trust_log.size() == EconomyBalance.TRUST_LOG_KEPT, "only so many are kept")

func test_who_minds() -> void:
	var city: City = make_town()
	var helped: Household = city.households[0]
	var friend: Household = city.households[1]
	var rival: Household = city.households[2]
	for household: Household in city.households:
		household.ties.clear()
	HouseholdMemory.touch_tie(city, friend, helped, 2, "helped us build")
	HouseholdMemory.touch_tie(city, rival, helped, -2, "tramples our field")
	var watchers: Dictionary = FamilyFavours.get_watchers(city, helped)
	_check(watchers["glad"] == [friend] and watchers["mind"] == [rival], "a friend is glad and a rival minds")
	var said: String = FamilyFavours.describe_watchers(city, helped)
	_check(said.contains(city.get_household_label(friend.id)) and said.contains(city.get_household_label(rival.id)), "both are named before it is done: %s" % said)
	var before: Array = [friend.trust + friend.trust_progress, rival.trust + rival.trust_progress, city.households[3].trust + city.households[3].trust_progress]
	FamilyFavours.feel(city, helped)
	_check(friend.trust + friend.trust_progress > before[0] and rival.trust + rival.trust_progress < before[1] and is_equal_approx(city.households[3].trust + city.households[3].trust_progress, before[2]), "the friend trusts you more, the rival less, and the rest don't care")
	_check(str(rival.trust_log.back()["why"]).contains(city.get_household_label(helped.id)), "the rival knows why")

# A town whose woodcutter has gone: its toolmaker stands idle for want of wood, and may be asked to cut it.
func test_out_of_wood() -> void:
	var city: City = make_town()
	city.bargains = {}
	for building: Building in city.buildings:
		building.assigned_household_id = -1
	var maker: Household = city.households[0]
	var place: Building = Building.new(-1, "toolmaker", find_ground(city, "toolmaker"), city.construction.get_size("toolmaker"))
	city.add_building(place, maker)
	place.assigned_household_id = maker.id
	city.resources["wood"] = 60
	_check(Bargains.get_idle_for(city, place) == "" and not Bargains.can_be_asked(city, maker, "wood") and FamilyFavours.get_why_not_asked(city, maker) != "", "the only toolmaker stays at its work while it has wood")
	_check(not FounderBuilds.is_out_of_wood(city), "and the town isn't out of it")
	city.resources["wood"] = 0
	for household: Household in city.households:
		household.severe_cold_months = 1
	_check(Bargains.get_idle_for(city, place) == "wood" and Bargains.can_be_asked(city, maker, "wood") and not Bargains.can_be_asked(city, maker, "clothing"), "idle for want of wood, it may be asked to cut some, cold as it is, and nothing else")
	_check(FounderBuilds.is_out_of_wood(city) and BuildAdvice.find_most_needed(city)["kind"] == "woodcutter" and FounderBuilds.describe_now(city).begins_with("Nobody cuts any"), "the strip puts wood before the homes that wait for it: %s" % [BuildAdvice.find_most_needed(city)])
	_check(FamilyFavours.get_why_not_asked(city, maker) == "", "and its page no longer says it must stay")
	maker.severe_hunger_months = 1
	_check(not Bargains.can_be_asked(city, maker, "wood"), "a hungry one sees to its table")
	for household: Household in city.households:
		var blocks: Array = FamilyBonds.get_ask_blocks(city, household)
		_check(blocks.size() == 2 and (str(blocks[1].get("text", "")) != "" or not (blocks[1].get("items", []) as Array).is_empty()), "every family has an answer or a reason: %s" % [blocks])

func test_asks() -> void:
	var city: City = make_town()
	city.bargains = {}
	var household: Household = city.households[0]
	household.assigned_workers = 0
	var asks: Array = FamilyFavours.get_asks(city, household)
	_check(not asks.is_empty() and FamilyFavours.get_why_not_asked(city, household) == "", "a family without work can be asked from its own page")
	for offer: Dictionary in asks:
		var alone: Dictionary = Bargains.get_offer(city, household, FamilyInitiative.get_occupations(city).filter(func(occupation: String) -> bool: return FamilyInitiative.get_activity(occupation) == offer["good"]))
		_check(alone["says"] == offer["says"] and alone["occupation"] == offer["occupation"] and is_equal_approx(float(alone["gap"]), float(offer["gap"])), "its answer for %s is the one a town-wide ask gets" % offer["good"])
	var table: Dictionary = {"good": "tools", "day": city.construction.day, "offers": []}
	city.bargains["table"] = table
	var took: String = ""
	city.resources["food"] = int(city.resources["food"]) + 500
	city.resources["wood"] = int(city.resources["wood"]) + 500
	for offer: Dictionary in asks:
		if not str(offer["says"]) in [Bargains.ANYWAY, Bargains.NEVER]:
			if FamilyFavours.ask(city, household, offer["good"]):
				took = offer["good"]
			break
	_check(city.bargains.get("table", {}) == table, "the answers to a town-wide ask are left standing")
	if took != "":
		_check(str(Bargains.get_bound(city, household).get("good", "")) == took and FamilyFavours.get_why_not_asked(city, household) != "", "it has given its word, and says so when asked again")
		_check(FamilyFavours.get_asks(city, household).is_empty(), "and isn't asked while it holds")
	else:
		print("no bargain to strike in this town")

func test_honour() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	city.settlement.stage = SettlementStage.CAMP
	household.help_given = 6
	_check(not FamilyFavours.can_honour(city) and not FamilyFavours.honour(city, household), "a camp has no one to honour yet")
	city.settlement.stage = SettlementStage.HAMLET
	for other: Household in city.households:
		other.help_given = 6 if other == household else 0
	var weighed: Dictionary = FamilyFavours.weigh_honour(city, household)
	_check(weighed["category"] == TownSocial.RECOGNITION_SERVICE, "it is honoured for what it did most of: %s" % [weighed["category"]])
	var trust: Dictionary = {}
	for other: Household in city.households:
		trust[other.id] = other.trust + other.trust_progress
	_check(city.households.all(func(other: Household) -> bool: return is_equal_approx(other.trust + other.trust_progress, trust[other.id])), "weighing it changes nothing")
	_check(FamilyFavours.honour(city, household) and household.recognized == 1, "it is honoured")
	for other: Household in weighed["glad"]:
		_check(other.trust + other.trust_progress > trust[other.id], "%s was said to call it deserved, and does" % city.get_household_label(other.id))
	for one: Array in weighed["mind"]:
		_check((one[0] as Household).trust + (one[0] as Household).trust_progress < trust[one[0].id], "%s was said to mind, and does" % city.get_household_label(one[0].id))
	_check(not FamilyFavours.honour(city, city.households[1]) and FamilyFavours.get_days_to_honour(city) == EconomyBalance.HONOUR_EVERY_DAYS, "one family a season")
	city.construction.day += EconomyBalance.HONOUR_EVERY_DAYS
	_check(FamilyFavours.get_days_to_honour(city) == 0, "and the next may be honoured then")
	var idle: Household = city.households[2]
	idle.help_given = 0
	idle.civic_acts = 0
	if FamilyInitiative.get_holding(city, idle) == null:
		_check(FamilyFavours.weigh_honour(city, idle).is_empty() and not FamilyFavours.honour(city, idle), "one that has done nothing isn't honoured")

func test_house() -> void:
	var city: City = make_town()
	var household: Household = city.households[3]
	_check(FamilyFavours.can_house(city, household), "a family without a house can be built one")
	var liked: Dictionary = HomeSites.choose(city, household, FounderBuilds.HOME)
	var tile: Vector2i = liked["tile"]
	if FounderBuilds.check(city, FounderBuilds.HOME, tile)["is_valid"] != true:
		tile = find_ground(city, FounderBuilds.HOME)
	var told: Dictionary = FamilyFavours.describe_ground(city, household, tile, liked)
	_check(told["text"] != "", "it says what it thinks of the ground")
	var trust: float = household.trust + household.trust_progress
	var project: ConstructionProject = FamilyFavours.put_house(city, household, tile)
	_check(project != null and project.claimant_household_id == household.id and project.is_home(), "the house is for the family it was built for, whoever else would like it")
	_check(household.trust + household.trust_progress > trust, "and it trusts you more")
	_check(not FamilyFavours.can_house(city, household) and FamilyFavours.put_house(city, household, find_ground(city, FounderBuilds.HOME)) == null, "one house is enough")
	city.construction.assign_claimants()
	_check(project.claimant_household_id == household.id, "and it stays theirs")

func test_own_place() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var building: Building = make_place(city, FounderBuilds.SHARE, household)
	for value: String in EconomyBalance.OWN_PLACE_VALUES:
		household.value_strengths[value] = 0
	city.construction.day += EconomyBalance.OWN_PLACE_DAYS
	_check(not FamilyFavours.wants_own(city, household), "one that doesn't prize its own holdings is content with the town's")
	household.value_strengths[EconomyBalance.OWN_PLACE_VALUES[0]] = EconomyBalance.OWN_PLACE_PRIZED
	_check(FamilyFavours.wants_own(city, household), "one that does comes to want it")
	household.ambition = FamilyAmbitions.OWN
	_check(FamilyAmbitions.still_wanted(city, household, FamilyAmbitions.OWN) and not FamilyAmbitions.is_fulfilled(city, household, FamilyAmbitions.OWN) and FamilyAmbitions.describe(city, household) != "", "it is a hope like the others")
	var rate: float = FounderBuilds.get_rate(city, building, 0.15)
	var trust: float = household.trust + household.trust_progress
	_check(FamilyFavours.give_place(city, household), "you can give it")
	_check(FounderBuilds.get_rate(city, building, 0.15) < rate and FamilyFavours.get_lent_place(city, household).is_empty(), "the town's part goes with it")
	_check(FamilyAmbitions.is_fulfilled(city, household, FamilyAmbitions.OWN) and household.trust + household.trust_progress > trust, "its hope is met and it trusts you more")
	_check(not FamilyFavours.give_place(city, household), "and it can't be given twice")
	var buyer: Household = city.households[1]
	make_place(city, FounderBuilds.BUY, buyer)
	buyer.value_strengths[EconomyBalance.OWN_PLACE_VALUES[0]] = EconomyBalance.OWN_PLACE_PRIZED
	city.construction.day += EconomyBalance.OWN_PLACE_DAYS
	_check(not FamilyFavours.wants_own(city, buyer), "one that may buy its place has no need to wish")

func test_next_door() -> void:
	var city: City = make_town()
	for household: Household in city.households:
		household.ties.clear()
		household.housing_status = Household.RESIDENCE_TEMPORARY
		household.residence_building_id = -1
	var a: Household = city.households[0]
	var b: Household = city.households[1]
	var c: Household = city.households[2]
	var group: Array = CultureValues.EXCLUSIVE_GROUPS[0]
	var shared: Array = CultureValues.EXCLUSIVE_GROUPS[1]
	believe(a, {group[0]: 3, shared[0]: 3})
	believe(b, {group[0]: 3, shared[0]: 3})
	believe(c, {group[1]: 3, shared[1]: 3})
	city.social._held_cache.clear()
	_check(NextDoor.judge(city, a, b)["side"] == NextDoor.GOOD and str(NextDoor.judge(city, a, b)["why"]).begins_with("both hold to"), "those of one mind would get on: %s" % [NextDoor.judge(city, a, b)])
	_check(NextDoor.judge(city, a, c)["side"] == NextDoor.BAD and str(NextDoor.judge(city, a, c)["why"]).contains("against"), "those whose ways clash would not: %s" % [NextDoor.judge(city, a, c)])
	var tile: Vector2i = find_ground(city, FounderBuilds.HOME)
	# A new town orders its houses in one week: one going up is a neighbour for whoever builds next, though nothing comes of it yet.
	var early: City = make_town()
	var first: Household = early.households[0]
	var next: Household = early.households[1]
	believe(first, {group[0]: 3, shared[0]: 3})
	believe(next, {group[1]: 3, shared[1]: 3})
	early.social._held_cache.clear()
	_check(NextDoor.get_sides(early, next).is_empty() and NextDoor.get_place(early, first) == NextDoor.NOWHERE, "nobody lives beside a tent")
	_check(FamilyFavours.put_house(early, first, HomeSites.choose(early, first, FounderBuilds.HOME)["tile"]) != null, "the first house is ordered")
	var going_up: Vector2i = NextDoor.get_place(early, first)
	_check(NextDoor.get_sides(early, next).size() == 1 and NextDoor.describe(early, next, going_up + Vector2i(3, 0)).contains(early.get_household_label(first.id)), "and the next family says what it thinks of living beside it: %s" % NextDoor.describe(early, next, going_up + Vector2i(3, 0)))
	_check(FamilyBonds.get_beside_lines(early, next, going_up + Vector2i(3, 0))[0]["to_tile"] == going_up, "with a line to the site")
	settle(city, a, tile)
	settle(city, b, tile + Vector2i(3, 0))
	settle(city, c, tile + Vector2i(0, 3))
	_check(NextDoor.get_beside(city, a, city.logistics.get_home_tile(a)).size() == 2, "both are next door")
	_check(NextDoor.describe(city, a, tile).contains(city.get_household_label(b.id)) and NextDoor.describe(city, a, tile).contains(", not with"), "the ground says whom it would get on with: %s" % NextDoor.describe(city, a, tile))
	for season: int in range(6):
		city.construction.day = (season + 1) * Calendar.DAYS_PER_MONTH * EconomyBalance.NEXT_DOOR_MONTHS
		NextDoor.advance_month(city)
		if season == 0:
			_check(HouseholdMemory.get_disposition(a, b.id) == 1 and HouseholdMemory.get_disposition(a, c.id) == -1, "a season moves them one step")
	_check(HouseholdMemory.get_disposition(a, b.id) == EconomyBalance.NEXT_DOOR_CLOSEST and HouseholdMemory.get_disposition(a, c.id) == -EconomyBalance.NEXT_DOOR_CLOSEST, "and living side by side goes only so far")
	_check(a.ties.size() == 2, "no one else is touched")
	# A family the player housed thanks or blames them for its neighbours, for a few seasons.
	_check(not a.trust_log.any(func(entry: Dictionary) -> bool: return str(entry["why"]).begins_with("neighbours")), "who chose its own ground has no one to blame")
	settle(city, c, tile + Vector2i(12, 3))
	NextDoor.remember(city, a, city.logistics.get_home_tile(a))
	var before: float = a.trust + a.trust_progress
	for season: int in range(EconomyBalance.NEXT_DOOR_SEASONS + 3):
		NextDoor.advance_month(city)
	_check(is_equal_approx(a.trust + a.trust_progress, before + EconomyBalance.NEXT_DOOR_TRUST * EconomyBalance.NEXT_DOOR_SEASONS) and (city.favours["housed"] as Array).is_empty(), "housed beside a friend, it thinks better of you, and that ends: %.2f to %.2f" % [before, a.trust + a.trust_progress])
	_check(FamilyFavours.get_trust_reasons(city, a).any(func(reason: Dictionary) -> bool: return str(reason["text"]).contains("families of its ways")), "and its page says why")
	settle(city, b, tile + Vector2i(12, 6))
	settle(city, c, tile + Vector2i(0, 3))
	NextDoor.remember(city, a, city.logistics.get_home_tile(a))
	before = a.trust + a.trust_progress
	NextDoor.advance_month(city)
	_check(a.trust + a.trust_progress < before, "beside one it can't abide, worse")
	# Of two empty houses, a family sent for takes the one beside those of its own ways.
	var empties: Array = [tile + Vector2i(3, 3), tile + Vector2i(15, 6)].map(func(at: Vector2i) -> Building: return Building.new(-1, "house", at, Vector2i(2, 2)))
	for house: Building in empties:
		city.add_building(house)
		for household: Household in city.households:
			if household.residence_building_id == house.id:
				household.residence_building_id = -1
				household.house_building_id = -1
				household.housing_status = Household.RESIDENCE_TEMPORARY
	var comer: Household = Household.new(-1, -1, Household.WORK_PREF_NEUTRAL, 2)
	for like: Array in [[c, 0], [b, 1]]:
		comer.set_values((like[0] as Household).values.duplicate(true))
		comer.value_strengths = (like[0] as Household).value_strengths.duplicate()
		city.social._held_cache.clear()
		_check(SentFor.choose_house(city, comer) == (empties[like[1]] as Building).id, "it takes the house beside %s" % city.get_household_label((like[0] as Household).id))
	var terms: Array = []
	NextDoor.add_term(terms, tile + Vector2i(3, 1), [[tile + Vector2i(3, 0), NextDoor.GOOD]])
	_check(terms.size() == 1 and float(terms[0]["weight"]) > 0.0, "a family's own choice of ground weighs its neighbours")

func test_marked_land() -> void:
	var city: City = make_town()
	var wooded: Array[Vector2i] = []
	for y: int in range(12, 16):
		for x: int in range(12, 16):
			var ground: Dictionary = city.local_map[y][x]
			ground["type"] = "ground"
			ground["has_trees"] = true
			wooded.append(Vector2i(x, y))
	city.add_building(Building.new(-1, "storehouse", Vector2i(17, 13), Vector2i(2, 2)), null)
	var homes: Dictionary = {}
	city.product_lines[LandWays.KEY] = {"homes": homes}
	homes[city.households[0].id] = {"way": LandWays.HOLY, "lean": {}}
	homes[city.households[1].id] = {"way": LandWays.TAKE, "lean": {}}
	var from: Vector2i = Vector2i(12, 12)
	var to: Vector2i = Vector2i(15, 15)
	var said: Dictionary = MarkedLand.judge(city, TownWoodland.PROTECT, from, to)
	_check(said["tiles"] == 16 and said["glad"].size() == 1 and said["glad"][0][0] == city.households[0] and said["minds"].size() == 1 and said["minds"][0][0] == city.households[1], "keeping woods gladdens those who hold them holy, and those who take from them mind: %s" % [said])
	_check(MarkedLand.judge(city, TownWoodland.PROTECT, from, from + Vector2i.ONE)["glad"].is_empty(), "nobody notices four trees")
	var trust: Array = city.households.slice(0, 3).map(func(household: Household) -> float: return household.trust + household.trust_progress)
	MarkedLand.mark(city, TownWoodland.PROTECT, from, to)
	var after: Array = city.households.slice(0, 3).map(func(household: Household) -> float: return household.trust + household.trust_progress)
	_check(wooded.all(city.woodland.is_protected) and after[0] > trust[0] and after[1] < trust[1] and after[2] == trust[2], "the woods are kept, and only those two feel anything: %s %s" % [trust, after])
	_check(city.households[0].trust_log.any(func(entry: Dictionary) -> bool: return str(entry["why"]).contains("holds the land holy")), "and its page says why")
	_check(MarkedLand.judge(city, TownWoodland.PROTECT, from, to)["lifts"] == true and MarkedLand.judge(city, TownWoodland.CLEAR, from, to)["minds"][0][0] == city.households[0], "the same block again takes the marks off, and felling it is another matter")
	MarkedLand.mark(city, TownWoodland.CLEAR, from, to)
	_check(wooded.all(city.woodland.is_marked) and not wooded.any(city.woodland.is_protected) and MarkedLand.judge(city, TownWoodland.CLEAR, from, to)["side"] == 1, "cleared, they are no longer kept")
	_check(MarkedLand.has_answered(city, city.households[0], -1) and not MarkedLand.has_answered(city, city.households[2], -1), "each answers the same thing once a season")
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(loaded.favours == city.favours, "and that is kept with the game")
	var strip: BuildStrip = BuildStrip.new()
	strip.is_building = true
	strip.kind = TownWoodland.CLEAR
	_check(strip.click_map(city, from) and strip.land_from == from and strip.get_block(city, to).size == Vector2i(4, 4) and str(strip.speak(city, to)["text"]).begins_with("16 tiles"), "the strip takes two corners, and says what the block would do before the second: %s" % [strip.speak(city, to)])
	_check(strip.click_map(city, to) and strip.land_from == FoundingStakes.NOWHERE and not wooded.any(city.woodland.is_marked), "the second marks it")
	city.set_meta("no_" + MarkedLand.PART, true)
	_check(not MarkedLand.is_on(city) and MarkedLand.mark(city, TownWoodland.CLEAR, from, to)["tiles"] == 16 and not wooded.any(city.woodland.is_marked), "switched off, it marks nothing")

func test_sent_for() -> void:
	var city: City = make_town()
	city.households[0].personality = {}
	_check(SentFor.get_offers(city).is_empty() and NewcomerCards.get_blocks(city).is_empty(), "with no empty house nobody is offered")
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_TEMPORARY
		household.residence_building_id = -1
	var house: Building = Building.new(-1, "house", find_ground(city, FounderBuilds.HOME), Vector2i(2, 2))
	city.add_building(house)
	for household: Household in city.households:
		if household.residence_building_id == house.id:
			household.residence_building_id = -1
			household.house_building_id = -1
			household.housing_status = Household.RESIDENCE_TEMPORARY
	SentFor.advance_day(city)
	var offers: Array = SentFor.get_offers(city)
	_check(offers.size() == SentFor.OFFERED and offers[0]["values"] != offers[1]["values"], "three are heard of, no two alike")
	var blocks: Array = NewcomerCards.get_blocks(city)
	_check(blocks.size() == 5 and str(blocks[2]["buttons"][0]["text"]).contains("%d food" % SentFor.get_price(city)) and str(blocks[2]["muted"][0]) != "" and str(blocks[2]["lines"][0]).length() > 5, "each with its ways, its fits and its price: %s" % [blocks[2]])
	SentFor.advance_day(city)
	_check(SentFor.get_offers(city) == offers, "the same three stay for a season")
	city.resources["food"] = 10
	_check(not SentFor.send(city, 0) and NewcomerCards.get_blocks(city)[2]["buttons"][0]["enabled"] == false, "without the food nobody is sent for")
	city.resources["food"] = 2000
	var held: int = TownLedger.get_community(city, "food")
	var price: int = SentFor.get_price(city)
	_check(SentFor.send(city, 1) and TownLedger.get_community(city, "food") == held - price, "it is paid from the store")
	_check(SentFor.get_offers(city).is_empty() and SentFor.keeps_the_house(city) and NewcomerCards.get_blocks(city).size() == 1, "one at a time, and the house is kept for it")
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(loaded.favours == city.favours, "who is on the road is kept with the game")
	var families: int = city.households.size()
	city.construction.day += EconomyBalance.SENT_FOR_ROAD
	SentFor.advance_day(city)
	var came: Household = city.households.back()
	_check(city.households.size() == families + 1 and came.values == offers[1]["values"] and came.value_strengths == offers[1]["strengths"] and came.residence_building_id == house.id, "it comes as it was shown, and has the house")
	_check(came.trust + came.trust_progress >= 1.0 and FamilyFavours.get_trust_reasons(city, came)[0]["text"] == "You sent for it", "thinking well of whoever sent for it: %s" % [FamilyFavours.get_trust_reasons(city, came)])
	HouseholdCharacter.ensure(city, came)
	_check(came.personality == offers[1]["personality"], "and nothing redraws its character")
	_check((city.favours["housed"] as Array).any(func(one: Dictionary) -> bool: return int(one["household"]) == came.id), "and it will hold them to the neighbours it was given")
	city.set_meta("no_" + SentFor.PART, true)
	_check(NewcomerCards.get_blocks(city).is_empty(), "switched off, nobody is offered")

func test_page() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	household.assigned_workers = 0
	var kinds: Array = SidebarFamiliesPage.get_household_blocks(city, household).map(func(block: Dictionary) -> String: return str(block["kind"]))
	_check(kinds.has("regard") and kinds.has("facts"), "the page opens with what they think of you: %s" % [kinds])
	HouseholdMemory.touch_tie(city, household, city.households[1], 2, "helped us build")
	HouseholdMemory.touch_tie(city, household, city.households[2], -2, "tramples our field")
	var bonds: Array = FamilyBonds.get_bonds(city, household)
	_check(bonds.any(func(bond: Dictionary) -> bool: return not bond["good"]) and bonds.any(func(bond: Dictionary) -> bool: return bond["good"]), "those close to it and at odds with it are shown")
	_check(FamilyBonds.get_lines(city, household).size() == bonds.size(), "and a line runs to each on the map")
	HouseholdMemory.touch_tie(city, household, city.households[2], 0, "we helped them build")
	var uneasy: Dictionary = FamilyBonds.get_bonds(city, household).filter(func(bond: Dictionary) -> bool: return not bond["good"])[0]
	_check(uneasy["why"] == "tramples our field", "a kindness is never given for a grudge: %s" % uneasy["why"])
	city.households[1].ties.clear()
	city.households[2].ties.clear()
	_check(FamilyBonds.get_bonds(city, city.households[1])[0]["word"] == "likes them" and not FamilyBonds.get_bonds(city, city.households[2])[0]["good"], "a feeling that runs one way shows on both pages")
	for id: int in range(3, city.households.size()):
		HouseholdMemory.touch_tie(city, household, city.households[id], 3, "")
	_check(FamilyBonds.get_bonds(city, household).size() <= FamilyBonds.SHOWN, "a handful, no more")
	if city.households.size() > 6:
		_check(FamilyBonds.get_bonds(city, household).any(func(bond: Dictionary) -> bool: return not bond["good"]), "with the one it can't abide among them")
	var painter: SidebarPainter = SidebarPainter.new()
	var laid: Dictionary = painter.layout(SidebarFamiliesPage.get_household_blocks(city, household), 0.0, 0.0, 360.0, {})
	_check(float(laid["height"]) > 200.0, "and it can be drawn")
	var strip: BuildStrip = BuildStrip.new()
	strip.hold_house_for(city, city.households[3])
	_check(strip.kind == FounderBuilds.HOME and strip.meant_for == city.households[3].id, "the house for a family is in the player's hand")
	strip.put_down()
	_check(strip.meant_for < 0, "and is put down with it")

func test_off() -> void:
	var city: City = make_town()
	city.set_meta("no_" + FamilyFavours.PART, true)
	city.set_meta("no_" + NextDoor.PART, true)
	var household: Household = city.households[0]
	household.trust_log.clear()
	city.social.adjust_trust(household, 0.5, "petition answered")
	_check(household.trust_log.is_empty() and not FamilyFavours.can_house(city, household) and FamilyFavours.get_asks(city, household).is_empty() and not FamilyFavours.honour(city, household), "switched off, nothing of it is there")
	_check(NextDoor.get_sides(city, household).is_empty() and NextDoor.describe(city, household, Vector2i(15, 15)) == "", "nor of the neighbours")
	_check(not SidebarFamiliesPage.get_household_blocks(city, household).any(func(block: Dictionary) -> bool: return str(block["kind"]) in ["regard", "bonds"]), "and the page is as it was")

func test_saved() -> void:
	var city: City = make_town()
	city.settlement.stage = SettlementStage.HAMLET
	var household: Household = city.households[0]
	household.help_given = 6
	FamilyFavours.honour(city, household)
	city.social.adjust_trust(household, 0.5, "petition answered")
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(loaded.favours == city.favours and loaded.households[0].trust_log == household.trust_log, "honours and reasons are kept with the game")

# Nine months of a builder's town with every rule here at work, saved part of the way and played on beside itself.
func test_plays_on_from_a_save() -> void:
	var city: City = make_town()
	var quiet: Callable = func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: pass
	play(city, 150, quiet)
	city.settlement.stage = maxi(city.settlement.stage, SettlementStage.HAMLET)
	for household: Household in city.households:
		if not FamilyFavours.weigh_honour(city, household).is_empty() and FamilyFavours.honour(city, household):
			break
	MarkedLand.mark(city, TownWoodland.PROTECT, Vector2i(2, 2), Vector2i(9, 9))
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	WholeWorld.turn_on(loaded)
	play(city, 120, quiet)
	play(loaded, 120, quiet)
	var touched: int = city.households.filter(func(household: Household) -> bool: return not household.trust_log.is_empty()).size()
	_check(touched > 0 and not city.favours.is_empty(), "the rules were at work: %d families with reasons, favours %s" % [touched, city.favours])
	var apart: Array = compare(GameState.capture_city(city), GameState.capture_city(loaded), "")
	_check(apart.is_empty(), "a town loaded plays on as the one never saved: %s" % [apart.slice(0, 6)])

func play(city: City, days: int, quiet: Callable) -> void:
	for day: int in range(days):
		StandInPlanner.plan(city, "build_friends", quiet)
		city.tick()

# Where two saves differ: the paths, a few at most.
func compare(one: Variant, other: Variant, at: String) -> Array:
	if typeof(one) != typeof(other):
		return [at + " (type)"]
	var apart: Array = []
	if one is Dictionary:
		for key: Variant in one:
			apart.append_array(compare(one[key], other[key], "%s/%s" % [at, key]) if other.has(key) else ["%s/%s (missing)" % [at, key]])
		if one.size() != other.size():
			apart.append(at + " (keys)")
	elif one is Array:
		if one.size() != other.size():
			return ["%s (%d, %d)" % [at, one.size(), other.size()]]
		for index: int in range(one.size()):
			apart.append_array(compare(one[index], other[index], "%s/%d" % [at, index]))
	elif one != other:
		apart.append("%s (%s, %s)" % [at, str(one).left(40), str(other).left(40)])
	return apart
