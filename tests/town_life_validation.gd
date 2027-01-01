extends SceneTree

# What life in a town is like (TownLife; docs/FAMILY_TO_WORLD.md): two towns of the same families, stores and size read
# differently under different rules, a harsh one can't pass for a good one, and families stay, leave and come by it.

const LivedByTest = preload("res://tests/lived_by_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_same_town_other_rules", "test_one_store_open_or_shut", "test_one_town_two_lives", "test_hunger_beside_plenty", "test_a_demand_refused", "test_it_moves_people", "test_who_comes", "test_far_towns", "test_the_card", "test_saves_and_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town life validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town life validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_town() -> City:
	var city: City = LivedByTest.ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	TownLaws.turn_on(city)
	TownTenure.turn_on(city)
	TownMood.turn_on(city)
	city.set_meta(TownLife.PART, true)
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.ladder_rung = HomeLadder.ESTABLISHED
		household.short_days_this_month = 0
		household.ties = []
		household.memories = []
	city.resources["food"] = 4000
	return city

func live(city: City, months: int) -> void:
	for _month: int in months:
		TownLife.advance_month(city)

func read(city: City, household: Household, ask: String) -> Dictionary:
	return TownLife.answer(city, household, ask, TownLife.get_facts(city))

func get_mean(city: City) -> float:
	var feels: Array = TownLife.get_state(city)["feels"].values()
	return feels.reduce(func(sum: float, feel: float) -> float: return sum + feel, 0.0) / feels.size()

# The same people, the same size, the same full store.
func test_same_town_other_rules() -> bool:
	var free: City = make_town()
	var held: City = make_town()
	TownLaws.turn_on(held)
	held.laws["book"] = [{"id": "masters_only", "day": 0, "keeper": -1}]
	for household: Household in held.households:
		household.kept_at_work = true
	held.common_calls = {"log": [{"how": CommonCall.LEVY, "good": "food", "units": 9, "day": held.construction.day}, {"how": CommonCall.LEVY, "good": "wood", "units": 9, "day": held.construction.day}]}
	TownLife.note_demand(held, false)
	live(free, 12)
	live(held, 12)
	TownLife.note_demand(held, false)
	live(held, 1)
	_check(free.households.size() == held.households.size() and free.resources["food"] == held.resources["food"], "the two are the same size, with the same stores")
	_check(get_mean(free) > get_mean(held) + 0.2, "and life in them isn't the same: %.2f and %.2f" % [get_mean(free), get_mean(held)])
	_check(TownLife.is_harsh(held) and not TownLife.is_harsh(free), "the harsh one can't pass for a good one")
	_check(str(read(held, held.households[0], TownLife.WORK)["why"]) == "the town keeps them at their work", "the answer names its cause: %s" % read(held, held.households[0], TownLife.WORK)["why"])
	_check(TownLife.get_name_points(free) > TownLife.get_name_points(held), "and it is told of differently")
	return true

# A town that holds everything in common isn't hard to work in while its store stands open; shut, it is.
func test_one_store_open_or_shut() -> bool:
	var readings: Array[float] = []
	for release: float in [1.0, 0.0]:
		var city: City = make_town()
		TownCompact.set_preset(city, "communal")
		city.release = release
		live(city, 12)
		readings.append(city.households.reduce(func(sum: float, home: Household) -> float: return sum + float(read(city, home, TownLife.WORK)["reading"]), 0.0) / city.households.size())
	_check(readings[0] > EconomyBalance.LIFE_HARSH and readings[1] < readings[0] - 0.4, "one store for all is hard to work for only when it is shut: %s" % [readings])
	return true

# A close-knit town: a good place for its own, a hard one for a stranger.
func test_one_town_two_lives() -> bool:
	var city: City = make_town()
	while city.households.size() < 5:
		city.households.append(Household.new(city.get_next_household_id(), -1))
	for household: Household in city.households:
		for value: String in ["clannish", "insular", "devout"]:
			HouseholdCharacter.set_strength(household, value, 2)
	var stranger: Household = city.households[-1]
	stranger.values = {}
	stranger.value_strengths = {}
	HouseholdCharacter.set_strength(stranger, HouseholdCharacter.get_opposite("devout"), 2)
	_check(HouseholdCharacter.get_opposite("devout") != "", "the devout have an opposite")
	var own: Dictionary = read(city, city.households[0], TownLife.OTHERS)
	var other: Dictionary = read(city, stranger, TownLife.OTHERS)
	_check(float(own["reading"]) > 0.25 and float(other["reading"]) < -0.25, "good for its own, hard for another: %s, %s" % [own, other])
	city.laws["book"] = [{"id": "year_and_a_day", "day": 0, "keeper": -1}]
	_check(float(read(city, stranger, TownLife.OTHERS)["reading"]) > float(other["reading"]), "a law that makes anyone one of them softens it")
	return true

func test_hunger_beside_plenty() -> bool:
	var city: City = make_town()
	var hungry: Household = city.households[0]
	hungry.short_days_this_month = 12
	live(city, 3)
	var found: Dictionary = read(city, hungry, TownLife.BAD_YEAR)
	_check(str(found["why"]) == "they went hungry while the common store held food" and float(found["reading"]) < -0.25, "a family that starves by a full store says so: %s" % found)
	hungry.short_days_this_month = 0
	live(city, 48)
	_check(float(read(city, hungry, TownLife.BAD_YEAR)["reading"]) > float(found["reading"]) + 0.4, "and it is forgotten over years")
	return true

func test_a_demand_refused() -> bool:
	var city: City = make_town()
	live(city, 1)
	var before: float = read(city, city.households[0], TownLife.SPEAK)["reading"]
	TownLife.note_demand(city, false)
	_check(float(read(city, city.households[0], TownLife.SPEAK)["reading"]) < before - 0.4, "a refused demand is felt by all")
	city.construction.day += Calendar.DAYS_PER_YEAR * (EconomyBalance.LIFE_REMEMBERS_YEARS + 1)
	_check(is_equal_approx(float(read(city, city.households[0], TownLife.SPEAK)["reading"]), before), "and fades")
	return true

func test_it_moves_people() -> bool:
	var city: City = make_town()
	while city.households.size() < EconomyBalance.LIFE_LEAVES_FROM:
		city.households.append(Household.new(city.get_next_household_id(), -1))
	live(city, 1)
	_check(TownLife.get_leaver(city) == null, "nobody goes from a town that treats them well")
	var unhappy: Household = city.households[2]
	unhappy.kept_at_work = true
	unhappy.hardship_deaths = 1
	HouseholdCharacter.set_strength(unhappy, "free_spirited", 3)
	HouseholdCharacter.set_strength(unhappy, "many_children", 2)
	live(city, EconomyBalance.LIFE_LEAVES_MONTHS - 1)
	_check(TownLife.get_feel(city, unhappy) <= EconomyBalance.LIFE_HARD, "life is hard for one that prizes its freedom and is kept at its work (%.2f)" % TownLife.get_feel(city, unhappy))
	_check(TownLife.get_strain(city, unhappy) == 1, "it stands hard times worse")
	_check(TownLife.get_leaver(city) == null, "but doesn't go at once")
	live(city, 2)
	_check(TownLife.get_leaver(city) == unhappy, "after long enough, fed or not, it goes")
	_check(TownLife.get_leaver(city) == null, "one a year at most")
	_check(str(city.settlement.chronicle[-1]["text"]).contains(TownLife.LEFT_OVER[TownLife.WORK]), "and the town's story says over what: %s" % city.settlement.chronicle[-1]["text"])
	return true

func test_who_comes() -> bool:
	var city: City = make_town()
	TownLife.advance_month(city)
	city.product_lines[TownLife.KEY]["town"] = {TownLife.WORK: 0.8, TownLife.OTHERS: -0.8}
	var drawn: Dictionary = TownLife.lean(city, {"free_spirited": 10, "welcoming": 10, "devout": 10})
	_check(int(drawn["free_spirited"]) > 10 and int(drawn["welcoming"]) < 10 and int(drawn["devout"]) == 10, "those who care for what is good here come more, and others less: %s" % drawn)
	return true

func test_far_towns() -> bool:
	var world: WorldMapData = FixedWorldDefinition.build()
	var state: Dictionary = {}
	WorldTowns.begin(world, state)
	var told: Dictionary = {}
	for id: int in state["towns"]:
		if int(state["towns"][id].get("empty", -1)) >= 0:
			continue
		var lines: Array[String] = TownLife.describe_far(world, state, id)
		if not lines.is_empty():
			_check(lines.size() == 2 and not lines[0].contains("%") and not lines[1].contains("%"), "two whole lines: %s" % [lines])
			told[" ".join(lines)] = true
	_check(told.size() >= 2, "other towns differ too (%d kinds)" % told.size())
	return true

func test_the_card() -> bool:
	var city: City = make_town()
	_check(TownLife.get_blocks(city).is_empty(), "nothing to say before the first month")
	city.households[0].kept_at_work = true
	live(city, 1)
	var block: Dictionary = TownLife.get_blocks(city)[0]
	_check((block["more"]["lines"] as Array).size() >= TownLife.ASKS.size() * 2, "every question is answered: %s" % [block["more"]["lines"]])
	for line: String in block["lines"] + block["more"]["lines"]:
		_check(not line.contains("%") and not line.contains(": ."), "a whole sentence: %s" % line)
	return true

func test_saves_and_off() -> bool:
	var city: City = make_town()
	live(city, 2)
	var kept: Variant = JSON.parse_string(JSON.stringify(city.product_lines[TownLife.KEY]))
	var feel: float = TownLife.get_feel(city, city.households[0])
	city.product_lines[TownLife.KEY] = kept
	_check(is_equal_approx(TownLife.get_feel(city, city.households[0]), feel), "it reads the same after a save")
	live(city, 1)
	city.remove_meta(TownLife.PART)
	_check(TownLife.get_blocks(city).is_empty() and TownLife.get_strain(city, city.households[0]) == 0 and TownLife.get_name_points(city) == 0.0 and TownLife.get_leaver(city) == null, "off, it does nothing")
	return true
