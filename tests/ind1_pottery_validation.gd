extends SceneTree

# Industries wave 1, pottery (IND1b; Industries, docs/INDUSTRIES.md; brief
# docs/sprint/briefs/IND1_industries.md). Off (no meta): no one pots, pottery meets no need, and the
# town plays as before IND1b (tests/ind1_pottery_reference_town.gd). Under "ind1_pottery": a potter's
# kiln on clay makes pots at its rate from a unit of clay and a wood each, its firing pit a third with
# no tools; a kiln takes only the wood beyond the hearths' reserve; pots are household goods, but the
# store keeps the jars its food fills first; jars slow spoilage after roofs and break at their rate; a
# would-be potter weighs wood after the hearths and its own home's lack, and its comfort pulls yield to
# hunger. Saved state plays on as the original does.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")
const Reference = preload("res://tests/ind1_pottery_reference_town.gd")

const KILN_SITE: Vector2i = Vector2i(10, 10)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_no_one_pots()
	test_on_the_trade_stands_on_clay()
	test_the_kiln_and_the_pit()
	test_each_pot_takes_clay_and_wood()
	test_a_worked_out_kiln_frees_its_family()
	test_a_glut_stops_the_kiln()
	test_kiln_wood_after_the_hearths()
	test_pots_furnish_homes()
	test_the_store_keeps_its_jars()
	test_jars_keep_food()
	test_jars_break()
	test_the_potters_terms()
	test_practice_teaches_pottery_only_under_the_meta()
	test_saved_and_played_on()
	test_off_plays_as_before_ind1b()
	if failure_count > 0:
		push_error("IND1 pottery validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("IND1 pottery validation passed.")
	quit()

func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return CultureValues.make_random_profile(rng, {
		CultureValues.CATEGORY_CALLING: [calling],
		CultureValues.CATEGORY_WORK_ETHIC: ["steady"],
		CultureValues.CATEGORY_HOME_PLACE: ["monument_makers"],
	})

# A family-led town on the reference town's land (a lake with clay banks), every family neutral.
func town(metas: Array = [], clay: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.local_map = Reference.land() if clay else HuntingTest.open_map([])
	city.logistics.mark_layout_changed()
	city.influence.enabled = true
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	for household: Household in city.households:
		household.set_values(profile("hearth"))
		for axis: String in HouseholdCharacter.AXES:
			household.personality[axis] = 0
		household.value_strengths.clear()
		for value_id: String in HouseholdCharacter.get_held_values(household):
			household.value_strengths[value_id] = 0
	for meta: String in metas:
		city.set_meta(meta, true)
	city.set_meta("hunger_horizon_only", true)
	return city

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func has_reason(terms: Array, reason: String) -> bool:
	return terms.any(func(term: Dictionary) -> bool: return str(term["reason"]).begins_with(reason))

func goods() -> String:
	return GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS

func test_off_no_one_pots() -> void:
	var city: City = town()
	city.resources["pottery"] = 5
	_check(city.get_available_need_bucket_amount(goods()) == 0, "off: pots in store meet no need")
	_check(not FamilyInitiative.get_occupations(city).has(Building.BUILDING_POTTER), "off: no potter is offered: %s" % str(FamilyInitiative.get_occupations(city)))
	var hearth: Household = city.households[0]
	_check(not HouseholdEconomy.get_known_trades(hearth, city).has(Building.BUILDING_POTTER) and not FamilyAmbitions.get_calling_work(hearth, city).has(Building.BUILDING_POTTER), "off: a family of the hearth knows and wants no pottery")
	_check(HomeLadder.get_answer(city, HomeLadder.GOODS) == HomeLadder.ANSWERS[HomeLadder.GOODS], "off: the ladder still answers with a carver")
	TownFood.reconcile(city)
	_check(TownFood.get_jars_wanted(city) == 0 and is_equal_approx(TownFood.get_kept_factor(city), 1.0), "off: no jars wanted, and the store spoils at the open rate")

func test_on_the_trade_stands_on_clay() -> void:
	var city: City = town([Industries.META_POTTERY])
	_check(FamilyInitiative.get_occupations(city).has(Building.BUILDING_POTTER), "on: potting is a trade families choose")
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, city.households[0], Building.BUILDING_POTTER)
	_check(bool(desire.get("available", true)) and desire.has("site") and TownDeposits.get_footprint_factor(city.local_map, desire["site"], Vector2i(2, 2), TownDeposits.CLAY) > 0.0, "a family can take it up on the clay: %s" % str(desire.get("site", "no site")))
	_check(city.construction.validate("firing_pit", Vector2i(30, 20))["is_valid"] == false and city.construction.validate("firing_pit", KILN_SITE)["is_valid"] == true, "a firing pit only on clay")
	_check(city.construction.validate(Building.BUILDING_POTTER, Vector2i(30, 20))["is_valid"] == false and city.construction.validate(Building.BUILDING_POTTER, KILN_SITE)["is_valid"] == true, "and a kiln")
	_check(FamilyAmbitions.get_calling_work(city.households[0], city).has(Building.BUILDING_POTTER), "a family of the hearth is drawn to it")
	var dry: City = town([Industries.META_POTTERY], false)
	_check(not bool(FamilyInitiative.get_work_desire(dry, dry.households[0], Building.BUILDING_POTTER).get("available", true)), "with no clay it can't")
	_check(not FamilyAmbitions.get_calling_work(dry.households[0], dry).has(Building.BUILDING_POTTER), "nor wish for it")
	_check(HomeLadder.get_answer(city, HomeLadder.GOODS) == HomeLadder.GOODS_POTTERY_ANSWER and HomeLadder.GOODS_POTTERY_ANSWER.contains("or a potter"), "and the ladder answers with a potter too")
	_check(TownLand.get_reach_kind("firing_pit") == TownDeposits.CLAY and BuildingTiers.get_upgrade_type("firing_pit") == Building.BUILDING_POTTER, "the pit stands on clay and grows into the kiln")

# What a workplace makes over some days, worked by a neutral family in a town with no map.
func make_over(type: String, days: int, wood: int) -> Dictionary:
	var city: City = City.new("Pot Town", Vector2(6, 6), City.ROLE_PLAYER, 0)
	city.set_meta(Industries.META_POTTERY, true)
	city.resources["food"] = 100000
	city.resources["food_shortage"] = false
	city.resources["wood"] = wood
	var home: Building = Building.new(0, Building.BUILDING_HOUSE)
	city.buildings.append(home)
	var family: Household = Household.new(1, home.id, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_HOUSED)
	family.working_adults = 2
	family.update_labor_capacity()
	family.move_to_house(home.id)
	# Of the Road: no calling's pull on the work, so the rate is the trade's own.
	family.set_values(profile("road"))
	city.households.append(family)
	var building: Building = Building.new(1, type)
	city.buildings.append(building)
	building.assign_household(family, Building.ASSIGNMENT_PLAYER)
	city.update_household_assignments()
	# Homes take the pots as they come, so no glut stops the kiln (test_a_glut_stops_the_kiln).
	var pots: int = 0
	for day in range(days):
		city.resources["production_tick_count"] = day
		city.apply_building_production(building)
		pots += int(city.resources.get("pottery", 0))
		city.resources["pottery"] = 0
	return {"pottery": pots, "wood_used": wood - int(city.resources["wood"]), "building": building, "made": city.pottery.get("made", {})}

func test_the_kiln_and_the_pit() -> void:
	var kiln: Dictionary = make_over(Building.BUILDING_POTTER, 300, 5000)
	_check(absi(int(kiln["pottery"]) - 600) <= 30, "a kiln makes about two pots a day: %d in 300 days" % int(kiln["pottery"]))
	_check(int(kiln["wood_used"]) == int(kiln["pottery"]) * EconomyBalance.POTTER_WOOD_PER_POT, "and burns a wood for each: %d wood, %d pots" % [int(kiln["wood_used"]), int(kiln["pottery"])])
	_check(int((kiln["made"] as Dictionary).get(Building.BUILDING_POTTER, 0)) == int(kiln["pottery"]), "the town counts them by source: %s" % str(kiln["made"]))
	_check((kiln["building"] as Building).needs_maintenance(), "the kiln takes tool upkeep")
	var pit: Dictionary = make_over("firing_pit", 300, 5000)
	var ratio: float = float(pit["pottery"]) / float(kiln["pottery"])
	_check(absf(ratio - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.03, "the firing pit makes a third of that: ratio %.3f" % ratio)
	_check(not (pit["building"] as Building).needs_maintenance() and EconomyBalance.get_build_cost("firing_pit").is_empty(), "with no tools, and costs nothing to set up")
	_check(int(EconomyBalance.get_build_cost(Building.BUILDING_POTTER).get("wood", 0)) == 8 and int(EconomyBalance.get_build_cost(Building.BUILDING_POTTER).get("tools", 0)) == 1, "a kiln costs 8 wood and a tool")
	var bare: Dictionary = make_over(Building.BUILDING_POTTER, 30, 0)
	_check(int(bare["pottery"]) == 0, "with no wood it fires nothing")

func test_each_pot_takes_clay_and_wood() -> void:
	var city: City = town([Industries.META_POTTERY])
	var kiln: Building = give(city, city.households[0], Building.BUILDING_POTTER, KILN_SITE)
	var clay: int = TownDeposits.get_left_under(city, kiln)
	var wood: int = int(city.resources["wood"])
	for _day in range(60):
		city.apply_building_production(kiln)
	var made: int = int(city.resources.get("pottery", 0))
	_check(made > 0 and TownDeposits.get_left_under(city, kiln) == clay - made, "every pot took a unit of the clay: %d pots, clay %d -> %d" % [made, clay, TownDeposits.get_left_under(city, kiln)])
	_check(wood - int(city.resources["wood"]) == made, "and a wood")

func test_a_worked_out_kiln_frees_its_family() -> void:
	var city: City = town([Industries.META_POTTERY])
	var kiln: Building = give(city, city.households[0], Building.BUILDING_POTTER, KILN_SITE)
	for y in range(kiln.tile.y, kiln.tile.y + kiln.size.y):
		for x in range(kiln.tile.x, kiln.tile.x + kiln.size.x):
			if TownDeposits.is_deposit(city.local_map[y][x], TownDeposits.CLAY):
				city.local_map[y][x]["deposit_left"] = 1
	for _day in range(30):
		city.apply_building_production(kiln)
	_check(TownDeposits.is_worked_out(city, kiln) and kiln.assigned_household_id < 0, "a kiln with its clay worked out lets its family go")

# A kiln fires only while the town holds less than NO_USE_STOCK pots beyond its jars (director's
# call, IND1b review): no wood burnt on a glut; it fires again as homes draw the pots down.
func test_a_glut_stops_the_kiln() -> void:
	var city: City = town([Industries.META_POTTERY])
	city.resources["food"] = 600
	TownFood.reconcile(city)
	var jars: int = TownFood.get_jars_wanted(city)
	var kiln: Building = give(city, city.households[0], Building.BUILDING_POTTER, KILN_SITE)
	city.resources["pottery"] = jars + FamilyInitiative.NO_USE_STOCK
	var wood: int = int(city.resources["wood"])
	for _day in range(10):
		city.apply_building_production(kiln)
	_check(int(city.resources["pottery"]) == jars + FamilyInitiative.NO_USE_STOCK and int(city.resources["wood"]) == wood, "%d pots beyond the jars: the kiln fires none and burns no wood" % FamilyInitiative.NO_USE_STOCK)
	city.resources["pottery"] = jars + 20
	for _day in range(20):
		city.apply_building_production(kiln)
	var held: int = int(city.resources["pottery"])
	_check(held > jars + 20 and held <= jars + FamilyInitiative.NO_USE_STOCK, "drawn down, it fires again, up to the stock: %d beyond the jars" % (held - jars))

# In the cold, the hearths' wood comes first (TownFuel.get_reserve): a kiln fires only with wood beyond it.
func test_kiln_wood_after_the_hearths() -> void:
	var city: City = town([Industries.META_POTTERY])
	city.day_of_year = 300
	var kiln: Building = give(city, city.households[0], Building.BUILDING_POTTER, KILN_SITE)
	var reserve: int = TownFuel.get_reserve(city, "wood")
	_check(reserve > 0, "in winter the hearths keep wood back: %d" % reserve)
	for _day in range(10):
		city.resources["wood"] = reserve
		city.apply_building_production(kiln)
	_check(int(city.resources.get("pottery", 0)) == 0 and int(city.resources["wood"]) == reserve, "with only the hearths' wood, the kiln fires nothing")
	for _day in range(10):
		city.resources["wood"] = reserve + 50
		city.apply_building_production(kiln)
	_check(int(city.resources.get("pottery", 0)) > 0, "with wood beyond it, it fires: %d" % int(city.resources.get("pottery", 0)))

func test_pots_furnish_homes() -> void:
	var city: City = town([Industries.META_POTTERY, Industries.META_NEEDS])
	city.resources["food"] = 0
	TownFood.reconcile(city)
	city.resources["pottery"] = 6
	_check(city.get_available_need_bucket_amount(goods()) == 6, "on: pots are household goods")
	var result: Dictionary = city.resolve_soft_need_bucket(goods(), 4)
	_check(str(result["status"]) == "met" and int(city.resources["pottery"]) == 2, "the town's draw takes pots: %s" % str(result))
	city.resources["carved_goods"] = 3
	city.resolve_soft_need_bucket(goods(), 2)
	_check(int(city.resources["carved_goods"]) == 1 and int(city.resources["pottery"]) == 2, "carvings first, as listed")
	var honest: Dictionary = city.resolve_honest_soft_need(goods(), 1.0)
	_check(str(honest["status"]) == "met", "and the honest count is met by them: %s" % str(honest))

# The goods draw leaves the jars the store's uncovered food fills (TownFood.get_jars_wanted).
func test_the_store_keeps_its_jars() -> void:
	var city: City = town([Industries.META_POTTERY])
	city.resources["food"] = 600
	TownFood.reconcile(city)
	var wanted: int = TownFood.get_jars_wanted(city)
	_check(wanted == 40, "600 food fills 40 jars: %d" % wanted)
	city.resources["pottery"] = 46
	_check(city.get_available_need_bucket_amount(goods()) == 6, "homes may have only the pots beyond them: %d" % city.get_available_need_bucket_amount(goods()))
	city.resolve_soft_need_bucket(goods(), 10)
	_check(int(city.resources["pottery"]) == 40, "and the draw leaves the jars: %d" % int(city.resources["pottery"]))
	give(city, null, Building.BUILDING_STOREHOUSE, Vector2i(26, 22))
	_check(TownFood.get_jars_wanted(city) == 0 and city.get_available_need_bucket_amount(goods()) == 40, "under a roof the food needs no jars, and the pots go to homes")

func test_jars_keep_food() -> void:
	var open: City = town([Industries.META_POTTERY])
	var jarred: City = town([Industries.META_POTTERY])
	for city: City in [open, jarred]:
		city.resources["food"] = 1500
		city.food_mix = {"fish": 1500.0}
	jarred.resources["pottery"] = 100
	_check(is_equal_approx(TownFood.get_kept_factor(open), 1.0) and is_equal_approx(TownFood.get_kept_factor(jarred), EconomyBalance.JAR_SPOIL_FACTOR), "food all in jars spoils at half the open rate: %.3f" % TownFood.get_kept_factor(jarred))
	for _day in range(60):
		TownFood.advance_day(open)
		TownFood.advance_day(jarred)
	_check(jarred.food_spoiled < open.food_spoiled * 0.6, "so less of it spoils: %d against %d" % [jarred.food_spoiled, open.food_spoiled])
	# Roofs first, then jars for the rest; they don't stack.
	var both: City = town([Industries.META_POTTERY])
	both.resources["food"] = 1500
	both.food_mix = {"fish": 1500.0}
	give(both, null, Building.BUILDING_STOREHOUSE, Vector2i(26, 22))
	both.resources["pottery"] = 100
	var expected: float = 1.0 - 600.0 / 1500.0 * (1.0 - EconomyBalance.STOREHOUSE_SPOIL_FACTOR) - 900.0 / 1500.0 * (1.0 - EconomyBalance.JAR_SPOIL_FACTOR)
	_check(is_equal_approx(TownFood.get_kept_factor(both), expected) and TownFood.get_jars_wanted(both) == 60, "a roof keeps 600, jars the other 900: %.3f, %d jars" % [TownFood.get_kept_factor(both), TownFood.get_jars_wanted(both)])
	var off: City = town()
	off.resources["food"] = 1500
	off.food_mix = {"fish": 1500.0}
	off.resources["pottery"] = 100
	_check(is_equal_approx(TownFood.get_kept_factor(off), 1.0), "off: pots keep nothing")

func test_jars_break() -> void:
	var city: City = town([Industries.META_POTTERY])
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 600
	city.food_mix = {"grain": 600.0}
	city.resources["pottery"] = 40
	TownLedger.credit(city, city.households[0], "pottery", 20, "test")
	for _day in range(Calendar.DAYS_PER_YEAR):
		TownFood.break_jars(city)
	var broken: int = int(city.pottery.get("broken", 0))
	_check(broken >= 9 and broken <= 10 and int(city.resources["pottery"]) == 60 - broken, "40 jars in use break about a quarter a year: %d" % broken)
	_check(TownLedger.get_share(city.households[0], "pottery") < 20, "a loss everyone with pots in the store bears: %d" % TownLedger.get_share(city.households[0], "pottery"))
	var idle: City = town([Industries.META_POTTERY])
	idle.resources["food"] = 0
	idle.resources["pottery"] = 40
	for _day in range(Calendar.DAYS_PER_YEAR):
		TownFood.advance_day(idle)
	_check(int(idle.resources["pottery"]) == 40, "pots holding no food don't break")

func test_the_potters_terms() -> void:
	var city: City = town([Industries.META_POTTERY])
	city.resources["wood"] = 20000
	var family: Household = city.households[0]
	family.ladder_wants = [HomeLadder.GOODS] as Array[String]
	family.ladder_days = 0
	var stocked: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_POTTER)
	_check(has_reason(stocked["terms"], "its own home lacks household goods"), "a would-be potter's own home's lack is its own reason: %s" % str(stocked["terms"]))
	_check(has_reason(stocked["terms"], "no one makes pottery"), "and that no one makes pottery")
	_check(not has_reason(stocked["terms"], "there is no wood to fire pots"), "with wood beyond the hearths' it has wood to fire")
	# The hearths come first: wood that only just covers a winter's hearths covers no kiln.
	city.day_of_year = 300
	city.resources["wood"] = int(ceil(TownFuel.get_need_over(city, FamilyInitiative.SHORTAGE_HORIZON_DAYS)))
	var winter: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_POTTER)
	_check(has_reason(winter["terms"], "there is no wood to fire pots"), "in winter, wood the hearths will burn is not the kiln's: %s" % str(winter["terms"]))
	# With none at all it says so at full weight, and with the hearths cold its comfort pulls yield
	# (1 - the greater of hunger and cold).
	city.resources["wood"] = 0
	var bare: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_POTTER)
	var short_term: Array = (bare["terms"] as Array).filter(func(t: Dictionary) -> bool: return str(t["reason"]) == "there is no wood to fire pots")
	_check(not short_term.is_empty() and is_equal_approx(float(short_term[0]["weight"]), -EconomyBalance.INPUT_SHORT_WEIGHT), "with no wood, at the full weight: %s" % str(bare["terms"]))
	_check(not has_reason(bare["terms"], "its own home lacks household goods") and not has_reason(bare["terms"], "no one makes pottery"), "a cold family sets pots aside: %s" % str(bare["terms"]))
	_check(FamilyInitiative.get_shortage(city, Industries.POTTERY) == 0.0, "pottery is never an essential shortage")
	# Hungry and warm, the same.
	city.day_of_year = 100
	city.resources["wood"] = 20000
	family.short_days_this_month = int(FamilyInitiative.HUNGRY_DAYS_DESPERATE)
	var hungry: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_POTTER)
	_check(not has_reason(hungry["terms"], "its own home lacks household goods") and not has_reason(hungry["terms"], "no one makes pottery"), "a family going hungry sets pots aside: %s" % str(hungry["terms"]))
	var off: City = town()
	off.resources["wood"] = 0
	_check(not has_reason(FamilyInitiative.get_work_desire(off, off.households[0], Building.BUILDING_POTTER)["terms"], "there is no wood to fire"), "off: no such term")

func test_practice_teaches_pottery_only_under_the_meta() -> void:
	var off: City = town()
	var on: City = town([Industries.META_POTTERY])
	for city: City in [off, on]:
		var family: Household = city.households[0]
		family.proficiency.clear()
		HouseholdEconomy.learn(family, {"brickworks": 1.0}, city)
	_check(not off.households[0].proficiency.has(Building.BUILDING_POTTER), "off: brickmaking teaches no pottery")
	_check(float(on.households[0].proficiency.get(Building.BUILDING_POTTER, 0.0)) > 0.0, "on: it teaches a little")

func test_saved_and_played_on() -> void:
	var city: City = town([Industries.META_POTTERY, Industries.META_NEEDS])
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 2000
	give(city, city.households[0], Building.BUILDING_POTTER, KILN_SITE)
	for i in range(1, city.households.size()):
		give(city, city.households[i], "forager_garden", Vector2i(14 + 4 * i, 38))
	play(city, 40)
	_check(int((city.pottery.get("made", {}) as Dictionary).get(Building.BUILDING_POTTER, 0)) > 0 and float(city.pottery.get("break_owed", 0.0)) > 0.0, "the kiln made pots and jars wore before the save: %s" % str(city.pottery))
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	loaded.set_meta(Industries.META_POTTERY, true)
	loaded.set_meta(Industries.META_NEEDS, true)
	loaded.set_meta("hunger_horizon_only", true)
	_check(loaded.pottery == city.pottery, "the pottery state comes back")
	play(city, 60)
	play(loaded, 60)
	_check(GameState.capture_city(loaded) == GameState.capture_city(city), "a loaded town plays on as the original")

# Off means unchanged: the reference town (tests/ind1_pottery_reference_town.gd: clay banks, a
# brickworks on them, a carver, food that spoils, a roof, the potter's callings), played 240 days with
# no meta, saves field for field as the same script's town did on the build before IND1b (6e54f99).
func test_off_plays_as_before_ind1b() -> void:
	var city: City = Reference.make()
	Reference.play(city)
	var md5: String = Reference.fingerprint(city)
	_check(md5 == Reference.REFERENCE_MD5, "with the meta off the reference town plays exactly as before IND1b: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	_check(city.pottery.is_empty() and not city.resources.has("pottery"), "and IND1b's state stays empty")
	var on: City = Reference.make()
	on.set_meta(Industries.META_POTTERY, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "with it on the same town plays differently, so the reference meets what IND1b changes")

func play(city: City, days: int) -> void:
	for _day in range(days):
		city.tick()
		if city.construction.day % 30 == 0:
			city.advance_household_lifecycle_month(0)

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
