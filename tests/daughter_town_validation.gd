extends SceneTree

# A town founded from another (DaughterTown): who goes is each family's choice; settlers are the same families there,
# with their names, skills, ties among themselves, crafts and goods; nothing is made or lost between the two towns; the
# town left behind can live without them; the leader keeps the new town; both live on, and are saved; off, nothing.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_who_goes", "test_why_not", "test_they_go", "test_names", "test_nothing_lost", "test_their_way", "test_they_live", "test_the_chest", "test_from_the_quarters", "test_saved", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Daughter town validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Daughter town validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(families: int = 16, on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.name = "Oldham"
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.social.set_enabled(true)
	city.role = City.ROLE_PLAYER
	ProductLines.turn_on(city)
	TownCompact.set_preset(city, "shared")
	TownSteward.turn_on(city)
	if on:
		DaughterTown.turn_on(city)
	while city.households.size() < families:
		var household: Household = Household.new(city.get_next_household_id(), -1, Household.WORK_PREF_NEUTRAL, 4)
		household.working_adults = 2
		household.young_children = 2
		household.origin_household_id = household.id
		city.households.append(household)
	city.resources["food"] = 3000
	city.resources["wood"] = 500
	city.resources["tools"] = 60
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.personality = {}
		household.larder = 20.0
		household.ladder_rung = 2
		household.house_building_id = 900 + household.id
	return city

# Stores put by a month at a time let settlers go from a town whose common store is bare.
func test_the_chest() -> bool:
	var city: City = town()
	make_ready(city, 6)
	var needs: Dictionary = DaughterTown.get_needs()
	_check(not DaughterTown.get_notices(city).is_empty(), "the player is told that some would go")
	SettlersChest.review_month(city)
	_check(city.settlers_chest.is_empty(), "nothing is put by unasked")
	SettlersChest.act(city, {"do": "pace", "pace": SettlersChest.SOME})
	var before: int = int(city.resources["food"])
	SettlersChest.review_month(city)
	_check(SettlersChest.get_held(city, "food") > 0 and int(city.resources["food"]) == before - SettlersChest.get_held(city, "food"), "what is put by leaves the store")
	SettlersChest.act(city, {"do": "pace", "pace": SettlersChest.ALL})
	for _month: int in range(12):
		SettlersChest.review_month(city)
	_check(SettlersChest.is_full(city) and SettlersChest.get_held(city, "food") == int(needs["food"]), "no more than a founding needs")
	for good: String in needs:
		city.resources[good] = 0
	var hungry: Household = city.households[-1]
	hungry.short_days_this_month = 5
	var trust: float = float(hungry.trust) + hungry.trust_progress
	SettlersChest.review_month(city)
	_check(float(hungry.trust) + hungry.trust_progress < trust, "a family hungry beside it minds")
	hungry.short_days_this_month = 0
	var leader: Household = DaughterTown.get_leaders(city)[0]
	_check(DaughterTown.get_why_not(city, leader) == "", "bare stores don't hold them back: %s" % DaughterTown.get_why_not(city, leader))
	var settled: City = DaughterTown.make_town(city, "Newham", Vector2(9, 9), 5)
	_check(DaughterTown.settle(city, leader, settled) and int(settled.resources["food"]) >= int(needs["food"]) and SettlersChest.get_held(city, "food") == 0, "they go with what was put by")
	var other: City = town()
	SettlersChest.act(other, {"do": "pace", "pace": SettlersChest.ALL})
	var whole: int = int(other.resources["wood"])
	SettlersChest.review_month(other)
	SettlersChest.act(other, {"do": "open"})
	_check(int(other.resources["wood"]) == whole and SettlersChest.is_empty(other), "opened, it all comes back")
	return true

# The first `count` families are ready to go: no house, a taste for risk.
func make_ready(city: City, count: int) -> void:
	for household: Household in city.households.slice(0, count):
		household.house_building_id = -1
		household.ladder_rung = 0
		household.value_strengths = {"daring": 1}

func new_land(parent: City) -> City:
	var made: City = DaughterTown.make_town(parent, "Newstead", Vector2(40, 40), 77)
	var land: City = ConstructionTest.make_city()
	made.local_map = land.local_map.duplicate(true)
	made.site_profile = land.site_profile
	parent.global_site = Vector2i(10, 10)
	made.global_site = Vector2i(50, 50)
	return made

func send(parent: City) -> City:
	var made: City = new_land(parent)
	_check(DaughterTown.settle(parent, parent.households[0], made), "they go: " + DaughterTown.get_why_not(parent, parent.households[0]))
	return made

func test_who_goes() -> bool:
	var city: City = town()
	_check(DaughterTown.get_leaders(city).is_empty(), "families with good homes don't leave")
	make_ready(city, 5)
	_check(DaughterTown.get_leaders(city).size() == EconomyBalance.STEWARD_CANDIDATES, "those with no house and a taste for risk would lead")
	var leader: Household = city.households[0]
	_check(DaughterTown.get_party(city, leader).size() == 5, "the others like it follow")
	HouseholdMemory.touch_tie(city, city.households[1], leader, -3, "a quarrel")
	_check(DaughterTown.weigh(city, city.households[1], leader)["score"] < DaughterTown.weigh(city, city.households[2], leader)["score"], "one that can't abide the leader is less willing")
	make_ready(city, 16)
	_check(DaughterTown.get_party(city, leader).size() == EconomyBalance.FOUNDING_FAMILIES, "no more go than a founding needs")
	var small: City = town(EconomyBalance.DAUGHTER_KEEPS + 4)
	make_ready(small, small.households.size())
	_check(small.households.size() - DaughterTown.get_party(small, small.households[0]).size() == EconomyBalance.DAUGHTER_KEEPS, "and never so many that the town left can't live")
	return true

func test_why_not() -> bool:
	var city: City = town(12)
	make_ready(city, 6)
	_check(DaughterTown.get_why_not(city, city.households[0]).contains("too small"), "a small town sends no one")
	city = town()
	make_ready(city, 2)
	_check(DaughterTown.get_why_not(city, city.households[0]).contains("Only 1"), "too few would go")
	make_ready(city, 6)
	_check(DaughterTown.get_why_not(city, city.households[0]) == "", "enough would")
	city.resources["food"] = 40
	_check(DaughterTown.get_why_not(city, city.households[0]).contains("food"), "the community can't give what it hasn't got")
	city = town()
	make_ready(city, 6)
	TownSteward.appoint(city, city.households[1])
	_check(not DaughterTown.get_party(city, city.households[0]).has(city.households[1]), "the family keeping the town stays at its post")
	return true

func test_they_go() -> bool:
	var city: City = town()
	make_ready(city, 5)
	var leader: Household = city.households[0]
	var friend: Household = city.households[1]
	var left: Household = city.households[12]
	leader.proficiency = {"farm": 0.7}
	leader.trust = 2
	leader.origin_household_id = 3
	city.households[3].origin_household_id = 3
	HouseholdMemory.touch_tie(city, leader, friend, 2, "shared bread")
	HouseholdMemory.touch_tie(city, leader, left, 1, "a neighbour")
	var before: int = city.households.size()
	var made: City = send(city)
	_check(made.households.size() == 5 and city.households.size() == before - 5, "five families moved")
	var there: Household = made.households[0]
	_check(there.proficiency == {"farm": 0.7} and there.trust == 2 and there.value_strengths == {"daring": 1}, "it is the same family")
	var others: Array = there.ties.map(func(tie: Dictionary) -> int: return int(tie["with"]))
	_check(others.size() == 1 and FamilyNames.get_head(made, made.get_household_by_id(others[0])) == FamilyNames.get_head(city, friend), "it still knows the friend who came, and only that one: %s" % [others])
	var kin: Array = made.households.filter(func(h: Household) -> bool: return made.get_lineage_origin_id(h) == made.get_lineage_origin_id(there))
	_check(kin.size() == 2, "kin are still kin")
	_check(TownSteward.get_keeper(made) == there, "the family that led them keeps the town")
	_check(made.compact == city.compact, "they start with the agreement they knew")
	_check(SisterTowns.get_deal(city, SisterTowns.get_key(made))["how"] == SisterTowns.SHARE, "the older town sends what it can spare")
	_check(not DaughterTown.settle(city, city.households[0], made), "a town with people in it can't be founded again")
	return true

func test_names() -> bool:
	var city: City = town()
	make_ready(city, 5)
	var names: Array = city.households.slice(0, 5).map(func(h: Household) -> String: return FamilyNames.get_full(city, h))
	var made: City = send(city)
	var there: Array = made.households.map(func(h: Household) -> String: return FamilyNames.get_full(made, h))
	names.sort()
	there.sort()
	_check(names == there, "families keep their names: %s, %s" % [names, there])
	var lines: Array = made.carried_names["lineage"].values()
	for id: int in range(100, 220):
		_check(not lines.has(FamilyNames.pick(FamilyNames.LINEAGES, made, id, "lineage")), "no newcomer is given a settler line's name")
	return true

func count_all(cities: Array, good: String) -> int:
	return cities.reduce(func(sum: int, city: City) -> int: return sum + int(city.resources.get(good, 0)), 0)

func test_nothing_lost() -> bool:
	var city: City = town()
	make_ready(city, 5)
	TownLedger.set_share(city.households[0], "food", 90)
	TownLedger.set_share(city.households[1], "tools", 2)
	var before: Dictionary = {}
	for good: String in ["food", "wood", "tools"]:
		before[good] = count_all([city], good)
	var people: int = city.get_total_population()
	var made: City = send(city)
	for good: String in before:
		_check(count_all([city, made], good) == before[good], "%s: %d before, %d in the two towns" % [good, before[good], count_all([city, made], good)])
		_check(int(made.resources[good]) == int(DaughterTown.get_needs()[good]), "%s: what a founding needs, and no more" % good)
	_check(TownLedger.get_share(made.households[0], "food") == 90, "what a family owned is its own there")
	_check(city.get_total_population() + made.get_total_population() == people, "no one was lost on the road")
	return true

func test_their_way() -> bool:
	var city: City = town()
	make_ready(city, 5)
	CraftWays.give(city, city.households[1], "potter", -1)
	CraftWays.give(city, city.households[2], "weaver", -1)
	CraftWays.give(city, city.households[12], "weaver", 2)
	_check(DaughterTown.describe_party(city, city.households[0]).any(func(line: String) -> bool: return line.contains("master's way") and line.contains(CraftWays.name_craft("potter"))), "the card says what the town would lose")
	var made: City = send(city)
	_check(CraftWays.get_holders(made, "potter").size() == 1 and CraftWays.get_way(city, "potter").is_empty(), "the potter's way went with the one who had it")
	_check(CraftWays.get_holders(made, "weaver").size() == 1 and CraftWays.get_holders(city, "weaver").size() == 1, "the weaver's is in both towns")
	return true

func live(city: City, days: int) -> void:
	for day: int in range(days):
		city.day_of_year = day % Calendar.DAYS_PER_YEAR
		city.tick()
		if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
			city.advance_household_lifecycle_month(0)

func test_they_live() -> bool:
	var city: City = town()
	make_ready(city, 5)
	var made: City = send(city)
	live(made, 90)
	live(city, 90)
	_check(made.households.size() >= 4, "the new town lives: %d families" % made.households.size())
	_check(made.buildings.size() + made.construction.projects.size() > 0, "and builds")
	_check(city.households.size() >= 8, "so does the old one")
	return true

# One of a city's old families leads; the others have good homes and stay, and those who follow come out of the quarters.
func test_from_the_quarters() -> bool:
	var city: City = town(24)
	TownQuarters.turn_on(city)
	var quarter: Dictionary = TownQuarters.add(city, "n")
	var fields: Dictionary = TownQuarters.make_cohort()
	fields["stages"][1] = [500, 400, 200, 0]
	fields["callings"][""] = 500
	fields["goods"] = {"food": 20000.0, "wood": 3000.0}
	fields["values"] = {"daring": 200}
	TownQuarters.merge(TownQuarters.get_cohort(quarter, "fields"), fields)
	var leader: Household = city.households[0]
	leader.value_strengths = {"daring": 1}
	leader.ladder_rung = 0
	_check(DaughterTown.get_leaders(city) == ([leader] as Array[Household]), "one family would lead")
	_check(DaughterTown.get_party(city, leader).size() == 1 and DaughterTown.get_why_not(city, leader) == "", "none of the old town follows, and there are enough without them")
	_check(DaughterTown.describe_party(city, leader).any(func(line: String) -> bool: return line.contains("from the quarters")), "the player is told so")
	var people: int = TownQuarters.get_town_people(city)
	var made: City = send(city)
	_check(made.households.size() == EconomyBalance.FOUNDING_FAMILIES and city.households.size() == 23, "%d families go, one of them from the old town" % made.households.size())
	_check(TownQuarters.get_town_people(city) + made.get_total_population() == people, "nobody is made or lost")
	_check(made.households.slice(1).any(func(one: Household) -> bool: return one.total_population > 2) and made.households.all(func(one: Household) -> bool: return FamilyNames.get_full(made, one) != ""), "they are families with names and children")
	live(made, 60)
	_check(made.households.size() >= 4, "and they live there")
	return true

func test_saved() -> bool:
	var GameState = load("res://scripts/persistence/game_state.gd")
	var city: City = town()
	make_ready(city, 5)
	var made: City = send(city)
	live(made, 20)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(made))))
	_check(FamilyNames.get_full(again, again.households[0]) == FamilyNames.get_full(made, made.households[0]), "names are saved")
	live(made, 40)
	live(again, 40)
	_check(var_to_bytes(GameState.capture_city(made)) == var_to_bytes(GameState.capture_city(again)), "a saved new town plays on the same")
	return true

func test_off() -> bool:
	var city: City = town(16, false)
	make_ready(city, 6)
	_check(DaughterTown.get_blocks(city).is_empty() and DaughterTown.get_why_not(city, city.households[0]) != "", "off, no one is asked to go")
	_check(city.carried_names.is_empty(), "and names are as they were")
	return true
