extends SceneTree

# What a town sets in stone (TownMonuments; docs/MONUMENTS.md): a year that weighs on it is asked about, the player says what
# the stone means, its words are lived by, wear, are cut again or otherwise, and are thrown down by soldiers; saves keep it.

const WaysTest = preload("res://tests/land_ways_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_every_reading()
	test_asked_and_raised()
	test_refused()
	test_what_it_teaches()
	test_words_wear()
	test_wood_rots()
	test_grandchildren_disagree()
	test_soldiers()
	test_not_too_many()
	test_drawn_on_the_map()
	test_a_ruler_answers()
	test_saved()
	test_without_the_part()
	if failure_count > 0:
		push_error("Monuments validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Monuments validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

static func town() -> City:
	var city: City = WaysTest.town(false)
	city.set_meta(TownMonuments.PART, true)
	city.construction.day = 3 * Calendar.DAYS_PER_YEAR
	return city

static func years_on(city: City, years: float) -> void:
	city.construction.day += roundi(years * Calendar.DAYS_PER_YEAR)
	TownMonuments.advance_month(city)

# A year with a name, just over.
static func name_last_year(city: City, name: String, scene: String, weight: float = 11.0) -> void:
	(city.year_tale.get_or_add("past", []) as Array).append({"year": city.construction.day / Calendar.DAYS_PER_YEAR, "lines": [], "called": {"name": name, "scene": scene, "event": "", "weight": weight}})

static func all_believe(city: City, values: Array) -> void:
	for household: Household in city.households:
		WaysTest.believe(household, values)

# A town whose thrifty families have asked for a stone to the year of the fire.
static func asked() -> City:
	var city: City = town()
	all_believe(city, ["thrifty"])
	name_last_year(city, "the year of the fire", "fire")
	TownMonuments.advance_month(city)
	return city

static func raised(says: String = "store") -> City:
	var city: City = asked()
	TownMonuments.act(city, {"do": says})
	return city

func test_every_reading() -> void:
	for group: String in TownMonuments.READINGS:
		check((TownMonuments.READINGS[group] as Dictionary).size() == 3, "%s can be read three ways" % group)
		for says: String in TownMonuments.READINGS[group]:
			var felt: Dictionary = TownMonuments.READINGS[group][says]["felt"]
			check(felt.keys().all(func(value: String) -> bool: return CultureValues.get_category_of(value) != ""), "%s teaches beliefs there are" % says)
			check(felt.keys().filter(func(value: String) -> bool: return LivedBy.is_taught(value)).size() >= 2, "%s teaches some that can be taught" % says)
	for kind: String in YearNames.KINDS:
		check(TownMonuments.READINGS.has(TownMonuments.get_group({"scene": YearNames.KINDS[kind][1]})), "a year of %s has readings" % kind)

	check(TownMonuments.get_group({"name": "the year the old way of working died", "scene": "craft"}) == TownMonuments.GONE and TownMonuments.get_group({"name": "the year the master came", "scene": "craft"}) == TownMonuments.WORK, "a trade that died isn't one that was made")

func test_asked_and_raised() -> void:
	var quiet: City = town()
	all_believe(quiet, ["thrifty"])
	name_last_year(quiet, "the first winter", "snow", 7.9)
	TownMonuments.advance_month(quiet)
	check(not TownMonuments.is_loud(quiet), "a light year isn't asked about")
	var city: City = asked()
	check(TownMonuments.is_loud(city), "a heavy one is")
	var cards: Array[Dictionary] = TownMonuments.get_cards(city)
	check(cards.size() == 1 and (cards[0]["buttons"] as Array).size() == 4, "with three things to say, or nothing")
	city.settlement.stage = SettlementStage.VILLAGE
	city.resources["stone_blocks"] = 100
	for household: Household in city.households:
		household.trust = 0
		household.trust_progress = 0.0
	TownMonuments.act(city, {"do": "store"})
	var one: Dictionary = TownMonuments.get_list(city)[0]
	check(one["form"] == "stone" and int(city.resources["stone_blocks"]) == 100 - int(EconomyBalance.MONUMENT_COST["stone"]["stone_blocks"]), "a village with stone raises one, and pays")
	check((one["at"] as Vector2i).x >= 0 and not KeptCatch.is_open(city, one["at"]), "it stands on ground nothing else is built on")
	check(TownMonuments.describe_at(city, one["at"]).contains("Lay by"), "and can be read there")
	check(city.households[0].trust + city.households[0].trust_progress > 0.0, "those it speaks for trust the ruler more")
	check(not TownMonuments.is_loud(city), "it is settled")
	years_on(city, 0.1)
	check(not TownMonuments.is_loud(city), "and not asked again")
	check(TownMonuments.get_blocks(city).size() == 1, "Community tells of it")
	var poor: City = asked()
	for good: String in ["wood", "stone_blocks"]:
		poor.resources[good] = 0
	TownMonuments.act(poor, {"do": "names"})
	check(TownMonuments.get_list(poor)[0]["form"] == "cairn", "a town with nothing heaps up field stones")

func test_refused() -> void:
	var city: City = asked()
	for household: Household in city.households:
		household.trust = 0
		household.trust_progress = 0.0
	TownMonuments.act(city, {"do": "let"})
	check(TownMonuments.get_list(city).is_empty() and city.households[0].trust + city.households[0].trust_progress < 0.0, "refused, nothing stands and they mind")
	years_on(city, 6.0)
	check(not TownMonuments.is_loud(city), "and that year isn't asked about again")

func test_what_it_teaches() -> void:
	var city: City = raised()
	var lessons: Array = LivedBy.get_lessons(city)
	var thrift: Array = lessons.filter(func(lesson: Dictionary) -> bool: return lesson["value"] == "thrifty")
	check(thrift.size() == 1 and float(thrift[0]["lean"]) > 0.0 and str(thrift[0]["by"]).contains("the year of the fire"), "its words are one of the things the town lives by")
	var other: City = raised("spring")
	check(LivedBy.get_lessons(other).any(func(lesson: Dictionary) -> bool: return lesson["value"] == "hopeful") and not LivedBy.get_lessons(other).any(func(lesson: Dictionary) -> bool: return lesson["value"] == "thrifty"), "the same year, said otherwise, teaches something else")

# Raised of stone, whatever the town has.
static func in_stone(says: String = "store") -> City:
	var city: City = raised(says)
	TownMonuments.get_list(city)[0]["form"] = "stone"
	return city

func test_words_wear() -> void:
	var city: City = in_stone()
	var one: Dictionary = TownMonuments.get_list(city)[0]
	var lasts: int = EconomyBalance.MONUMENT_LASTS["stone"]
	var before: float = TownMonuments.get_institutions(city)[0]["weight"]
	years_on(city, lasts + 1.0)
	check(TownMonuments.get_wear(city, one) == TownMonuments.FAINT and float(TownMonuments.get_institutions(city)[0]["weight"]) < before, "faint words teach less")
	check(TownMonuments.is_loud(city) and TownMonuments.get_cards(city)[0]["title"].contains("asks about"), "the children ask about them")
	TownMonuments.act(city, {"do": "again"})
	check(TownMonuments.get_wear(city, one) == TownMonuments.FRESH and one["says"] == "store", "cut again, they are clear")
	years_on(city, lasts + 1.0)
	TownMonuments.act(city, {"do": "let"})
	years_on(city, 6.0)
	check(not TownMonuments.is_loud(city), "left to the weather, they aren't asked about again")
	years_on(city, lasts)
	check(TownMonuments.get_wear(city, one) == TownMonuments.OLD and TownMonuments.get_standing(city).size() == 1, "in the end no one can read it, and it stands")
	check((TownMonuments.get_institutions(city)[0]["felt"] as Dictionary).has("omen_watchers"), "and is wondered at")
	check(TownMonuments.describe_at(city, one["at"]) == "a stone no one can read", "its ground says so")

func test_wood_rots() -> void:
	var city: City = raised()
	var one: Dictionary = TownMonuments.get_list(city)[0]
	one["form"] = "post"
	years_on(city, 2.0 * EconomyBalance.MONUMENT_LASTS["post"] + 1.0)
	check(int(one["lost"]) >= 0 and TownMonuments.get_standing(city).is_empty() and KeptCatch.is_open(city, one["at"]), "a post rots, and its ground is free again")

func test_grandchildren_disagree() -> void:
	var city: City = in_stone()
	var one: Dictionary = TownMonuments.get_list(city)[0]
	all_believe(city, ["lavish", "daring", "hopeful"])
	years_on(city, 6.0)
	check(not TownMonuments.is_loud(city), "a stone is given its time")
	years_on(city, float(EconomyBalance.MONUMENT_TURNS_AFTER))
	check(TownMonuments.is_loud(city) and TownMonuments.get_state(city)["ask"]["why"] == "turned", "a town that has turned from its words asks")
	TownMonuments.act(city, {"do": "spring"})
	check(one["says"] == "spring" and (one["words"] as Array).size() == 2, "they are cut otherwise")
	check(TownMonuments.describe(city, one).contains("Lay by") and TownMonuments.describe(city, one).contains("spring"), "and what it once said is on record")
	var down: City = in_stone()
	all_believe(down, ["lavish", "daring", "hopeful"])
	years_on(down, EconomyBalance.MONUMENT_TURNS_AFTER + 1.0)
	TownMonuments.act(down, {"do": "down"})
	check(TownMonuments.get_standing(down).is_empty() and LivedBy.get_lessons(down).is_empty(), "or it is taken down, and teaches nothing")

func test_soldiers() -> void:
	var city: City = town()
	all_believe(city, ["martial"])
	name_last_year(city, "the year the town held", "battle", 11.0)
	TownMonuments.advance_month(city)
	TownMonuments.act(city, {"do": "glory"})
	TownMonuments.get_list(city)[0]["form"] = "stone"
	city.construction.day += 60
	city.settlement.record("passed_to_someone_1", "The town passed to another crown")
	years_on(city, 1.0)
	check(int(TownMonuments.get_list(city)[0]["lost"]) >= 0, "soldiers who take the town throw down what it raised to its wars")
	var city_of_fire: City = in_stone()
	city_of_fire.construction.day += 60
	city_of_fire.settlement.record("passed_to_someone_1", "The town passed to another crown")
	years_on(city_of_fire, 1.0)
	check(TownMonuments.get_standing(city_of_fire).size() == 1, "and leave its dead alone")

func test_not_too_many() -> void:
	var city: City = in_stone()
	years_on(city, 6.0)
	name_last_year(city, "the year of the fever", "fever")
	TownMonuments.advance_month(city)
	check(not TownMonuments.is_loud(city), "a small town keeps to one")
	var state: Dictionary = TownMonuments.get_state(city)
	TownMonuments.get_list(city)[0]["group"] = TownMonuments.WON
	check(not TownMonuments.has_group(city, TownMonuments.LOSS), "another kind of year stands")
	TownMonuments.get_list(city)[0]["group"] = TownMonuments.LOSS
	var crowd: Array[Household] = city.households.duplicate()
	while city.households.size() < EconomyBalance.MONUMENTS_PER:
		city.households.append(city.households[0])
	check(TownMonuments.get_most(city) >= 2 and TownMonuments.find_year(city, state).is_empty(), "a town with room doesn't raise a second to the same kind of year")
	TownMonuments.get_list(city)[0]["group"] = TownMonuments.WON
	TownMonuments.get_list(city)[0]["says"] = "watch"
	check(not TownMonuments.find_year(city, state).is_empty(), "but does to another kind")
	TownMonuments.get_list(city)[0]["group"] = TownMonuments.LOSS
	TownMonuments.get_list(city)[0]["says"] = "store"
	city.households = crowd
	var alone: float = TownMonuments.get_institutions(city)[0]["weight"]
	var second: Dictionary = (TownMonuments.get_list(city)[0] as Dictionary).duplicate(true)
	second["id"] = 9
	TownMonuments.get_list(city).append(second)
	check(float(TownMonuments.get_institutions(city)[0]["weight"]) < alone, "and each of two is looked at less")
	for index: int in EconomyBalance.MONUMENTS_OLD + 1:
		var old: Dictionary = second.duplicate(true)
		old["id"] = 20 + index
		old["cut"] = -200 * Calendar.DAYS_PER_YEAR
		TownMonuments.get_list(city).append(old)
	TownMonuments.weather(city)
	check(TownMonuments.get_standing(city).filter(func(one: Dictionary) -> bool: return TownMonuments.get_wear(city, one) == TownMonuments.OLD).size() == EconomyBalance.MONUMENTS_OLD, "the oldest beyond a few go into a wall")

func test_drawn_on_the_map() -> void:
	var city: City = raised()
	var before: Array = TownMonuments.get_look(city)
	city.construction.day += 200 * Calendar.DAYS_PER_YEAR
	check(before != TownMonuments.get_look(city), "the map draws it again as it wears")
	for form: String in TownMonuments.FORMS:
		check(EconomyBalance.MONUMENT_COST.has(form) and EconomyBalance.MONUMENT_LASTS.has(form) and EconomyBalance.MONUMENT_FROM.has(form) and TownMonuments.FORM_NAMES.has(form), "%s is whole" % form)

func test_a_ruler_answers() -> void:
	var city: City = asked()
	check(TownMonuments.choose(city) == "store", "a ruler who asks the town has it say what they would")
	check(TownMonuments.choose(city, {"hopeful": 40, "proud": 40}) == "spring", "one of strong beliefs has it say what they hold")

func test_saved() -> void:
	var city: City = in_stone()
	years_on(city, 1.0)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	again.set_meta(TownMonuments.PART, true)
	check(var_to_str(TownMonuments.get_state(again)) == var_to_str(TownMonuments.get_state(city)), "the stones are saved")
	check(not KeptCatch.is_open(again, TownMonuments.get_list(again)[0]["at"]), "and the ground they stand on")
	for one: City in [city, again]:
		years_on(one, 45.0)
	check(var_to_str(TownMonuments.get_state(again)) == var_to_str(TownMonuments.get_state(city)), "and it goes on the same")

func test_without_the_part() -> void:
	var city: City = WaysTest.town(false)
	all_believe(city, ["thrifty"])
	city.construction.day = 3 * Calendar.DAYS_PER_YEAR
	name_last_year(city, "the year of the fire", "fire")
	TownMonuments.advance_month(city)
	check(TownMonuments.get_state(city).is_empty() and TownMonuments.get_cards(city).is_empty() and TownMonuments.get_blocks(city).is_empty() and TownMonuments.get_institutions(city).is_empty(), "nothing is asked, kept or taught")
