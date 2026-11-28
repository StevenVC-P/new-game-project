extends SceneTree

# Industries wave 1, cloth (IND1a; Industries, docs/INDUSTRIES.md; brief
# docs/sprint/briefs/IND1_industries.md). Off (no metas): wool clothes as it is and no one weaves.
# Under "ind1_cloth": raw wool clothes no one; a weaver's shed turns a wool into a garment at its rate
# and its hand loom at a third, with no tools; families spin and weave at home from wool in reach,
# the family's own first, and wear their own cloth before the town's; a would-be weaver weighs the
# wool in reach and its own home's lack. Under "ind1_needs": the town draws garments by the day's
# fraction, carries the rest, and reaches homes by the share of the trailing window met. Saved state
# plays on as the original does.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/ind1_reference_town.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_wool_clothes_and_no_one_weaves()
	test_raw_wool_clothes_no_one()
	test_the_shed_and_the_hand_loom()
	test_side_work_spins_the_familys_own_wool()
	test_wear_your_own_first()
	test_honest_count()
	test_the_weavers_terms()
	test_saved_and_played_on()
	test_off_plays_as_before_ind1a()
	test_hungry_families_garden_before_they_spin()
	test_an_older_save_plays_on()
	test_no_ladder_no_own_wear()
	if failure_count > 0:
		push_error("IND1 cloth validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("IND1 cloth validation passed.")
	quit()

func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return CultureValues.make_random_profile(rng, {
		CultureValues.CATEGORY_CALLING: [calling],
		CultureValues.CATEGORY_WORK_ETHIC: ["steady"],
		CultureValues.CATEGORY_HOME_PLACE: ["monument_makers"],
	})

# A town where families lead, every family neutral in temperament.
func town(metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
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
	# These towns have food in store and no food work: judged by the coming months only (the game's
	# comparison meta), so a family is fed unless a test makes it go hungry itself.
	city.set_meta("hunger_horizon_only", true)
	return city

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func has_reason(terms: Array, reason: String) -> bool:
	return terms.any(func(term: Dictionary) -> bool: return str(term["reason"]).begins_with(reason))

func test_off_wool_clothes_and_no_one_weaves() -> void:
	var city: City = town()
	city.resources["wool"] = 5
	_check(city.get_available_need_bucket_amount(GoodsNeedBucketHelper.BUCKET_CLOTHING) == 5, "off: wool in store meets the clothing need")
	_check(not FamilyInitiative.get_occupations(city).has("weaver"), "off: no weaver is offered: %s" % str(FamilyInitiative.get_occupations(city)))
	_check(not HouseholdEconomy.get_secondary_activities(city).has("clothing"), "off: no one spins at home")
	var loom: Household = city.households[0]
	loom.set_values(profile("loom"))
	_check(not HouseholdEconomy.get_known_trades(loom, city).has("weaver") and not FamilyAmbitions.get_calling_work(loom, city).has("weaver"), "off: a family of the loom knows and wants no weaving")
	_check(HomeLadder.get_answer(city, HomeLadder.CLOTHING) == HomeLadder.ANSWERS[HomeLadder.CLOTHING], "off: the ladder still answers with a fold")
	_check(city.get_clothing_need_demand() == 1, "off: the lumpy count stands (one a day)")

func test_raw_wool_clothes_no_one() -> void:
	var city: City = town([Industries.META_CLOTH])
	city.resources["wool"] = 5
	_check(city.get_available_need_bucket_amount(GoodsNeedBucketHelper.BUCKET_CLOTHING) == 0, "on: raw wool clothes no one")
	var result: Dictionary = city.resolve_soft_need_bucket(GoodsNeedBucketHelper.BUCKET_CLOTHING, 1)
	_check(int(city.resources["wool"]) == 5 and str(result["status"]) == "unmet", "the town's draw leaves the wool alone: %s" % str(result))
	_check(FamilyInitiative.get_unmet_need(city, "wool") == "clothing", "but wool is still the stuff of clothing the town goes without")
	city.resources["clothing"] = 2
	_check(city.get_available_need_bucket_amount(GoodsNeedBucketHelper.BUCKET_CLOTHING) == 2, "cloth clothes")
	_check(FamilyInitiative.get_occupations(city).has("weaver") and HouseholdEconomy.get_secondary_activities(city).has("clothing"), "on: weaving is a trade and side work")
	_check(HomeLadder.get_answer(city, HomeLadder.CLOTHING) == HomeLadder.CLOTH_ANSWER, "and the ladder answers with cloth")

# What a workplace makes over some days, worked by a neutral family in a town with no map.
func make_over(type: String, days: int, wool: int) -> Dictionary:
	var city: City = City.new("Loom Town", Vector2(6, 6), City.ROLE_PLAYER, 0)
	city.set_meta(Industries.META_CLOTH, true)
	city.resources["food"] = 100000
	city.resources["food_shortage"] = false
	city.resources["wool"] = wool
	var home: Building = Building.new(0, Building.BUILDING_HOUSE)
	city.buildings.append(home)
	var family: Household = Household.new(1, home.id, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_HOUSED)
	family.working_adults = 2
	family.update_labor_capacity()
	family.move_to_house(home.id)
	family.set_values(profile("hearth"))
	city.households.append(family)
	var building: Building = Building.new(1, type)
	city.buildings.append(building)
	building.assign_household(family, Building.ASSIGNMENT_PLAYER)
	city.update_household_assignments()
	for day in range(days):
		city.resources["production_tick_count"] = day
		city.apply_building_production(building)
	return {"clothing": int(city.resources["clothing"]), "wool_used": wool - int(city.resources["wool"]), "building": building}

func test_the_shed_and_the_hand_loom() -> void:
	var shed: Dictionary = make_over(Building.BUILDING_WEAVER, 300, 1000)
	_check(absi(int(shed["clothing"]) - 300) <= 15, "a weaver's shed makes about a garment a day: %d in 300 days" % int(shed["clothing"]))
	_check(int(shed["wool_used"]) == int(shed["clothing"]) * EconomyBalance.WEAVER_WOOL_PER_CLOTHING, "and uses a wool for each: %d wool, %d garments" % [int(shed["wool_used"]), int(shed["clothing"])])
	_check((shed["building"] as Building).needs_maintenance(), "the shed takes tool upkeep")
	var loom: Dictionary = make_over("hand_loom", 300, 1000)
	var ratio: float = float(loom["clothing"]) / float(shed["clothing"])
	_check(absf(ratio - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.03, "the hand loom makes a third of that: ratio %.3f" % ratio)
	_check(not (loom["building"] as Building).needs_maintenance() and EconomyBalance.get_build_cost("hand_loom").is_empty(), "with no tools, and costs nothing to set up")
	var bare: Dictionary = make_over(Building.BUILDING_WEAVER, 30, 0)
	_check(int(bare["clothing"]) == 0, "with no wool it makes nothing")
	_check(TownLand.get_reach_kind(Building.BUILDING_WEAVER) == "" and BuildingTiers.get_upgrade_type("hand_loom") == Building.BUILDING_WEAVER, "it needs no land, and the hand loom grows into the shed")

func test_side_work_spins_the_familys_own_wool() -> void:
	var city: City = town([Industries.META_CLOTH])
	TownCompact.set_preset(city, "shared")
	var family: Household = city.households[0]
	var holding: Building = give(city, family, "forager_garden", Vector2i(30, 2))
	var nothing: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(not bool(nothing["possible"]), "with no wool in reach a family cannot spin")
	TownLedger.credit(city, family, "wool", 3, "test")
	family.proficiency[Building.BUILDING_WEAVER] = HouseholdEconomy.ESTABLISHED
	city.day_of_year = 300
	var winter: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(bool(winter["possible"]) and has_reason(winter["terms"], "winter is the time for spinning"), "with its own wool it can, and winter is the time: %s" % str(winter["terms"]))
	city.day_of_year = 200
	var autumn: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(has_reason(autumn["terms"], "the harvest needs it"), "in autumn the harvest needs the time")
	family.ladder_wants = [HomeLadder.CLOTHING] as Array[String]
	family.ladder_days = 0
	var lacking: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(has_reason(lacking["terms"], "its home lacks clothing"), "a home lacking clothing has its own reason: %s" % str(lacking["terms"]))
	var store_wool: int = int(city.resources["wool"])
	var days: int = 0
	while TownLedger.get_share(family, "clothing") < 1 and days < 200:
		HouseholdEconomy.produce_secondary(city, family, "clothing", 0.3)
		days += 1
	_check(TownLedger.get_share(family, "clothing") == 1 and int(city.resources["clothing"]) == 1, "its side work made a garment, its own under the compact (%d days)" % days)
	_check(TownLedger.get_share(family, "wool") == 2 and int(city.resources["wool"]) == store_wool - 1, "from a wool of its own")
	_check(absi(days - roundi(1.0 / (0.3 * EconomyBalance.WEAVER_CLOTHING_PER_DAY * EconomyBalance.TIER0_OUTPUT_FRACTION))) <= 3, "at the hand-loom rate: %d days at 30%%" % days)
	_check(int(city.cloth_made.get("side_work", 0)) == 1, "counted as side work")

func test_wear_your_own_first() -> void:
	var city: City = town([Industries.META_CLOTH])
	TownCompact.set_preset(city, "shared")
	var family: Household = city.households[0]
	var people: int = city.get_people_clothed_by_town()
	TownLedger.credit(city, family, "clothing", 2, "test")
	city.resources["clothing"] = int(city.resources["clothing"]) + 1
	_check(city.get_available_need_bucket_amount(GoodsNeedBucketHelper.BUCKET_CLOTHING) == 1, "the town shares out only the community's cloth, not what a family owns")
	_check(city.get_people_clothed_by_town() == people - family.total_population, "a family with cloth of its own is not in the town's draw")
	city.construction.day = 10
	city.soft_need_results = {GoodsNeedBucketHelper.BUCKET_CLOTHING: {"status": "met", "satisfaction_ratio": 1.0}}
	var supplied: Dictionary = HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING)
	_check(not supplied.has(family.id) and supplied.size() == city.households.size() - 1, "the town's cloth goes to the others")
	_check(TownLedger.get_share(family, "clothing") == 1 and int(city.resources["clothing"]) == 2, "and the family put on one of its own")
	_check(HomeLadder.wear_own(city, family) and TownLedger.get_share(family, "clothing") == 1, "it wears it, and uses no more that month")
	city.construction.day = 10 + EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS
	_check(HomeLadder.wear_own(city, family) and TownLedger.get_share(family, "clothing") == 0, "when it wears out, it puts on its next")
	city.construction.day += EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS
	_check(not HomeLadder.wear_own(city, family) and not HomeLadder.clothes_itself(city, family), "and with none left it looks to the town's")

func test_honest_count() -> void:
	var city: City = town([Industries.META_NEEDS])
	for household: Household in city.households:
		household.total_population = 4
	_check(city.get_people_clothed_by_town() == 24, "a town of 24: %d" % city.get_people_clothed_by_town())
	_check(absf(city.get_clothing_need_rate() - 24.0 / EconomyBalance.CLOTHING_DAYS_PER_PERSON) < 0.0001 and absf(city.get_clothing_need_rate() - 0.27) < 0.01, "draws about 0.27 garments a day: %.3f" % city.get_clothing_need_rate())
	city.resources["clothing"] = 100
	for _day in range(30):
		city.resolve_soft_needs()
	var used: int = 100 - int(city.resources["clothing"])
	_check(used == 8, "a month draws 8 garments, not 30 and not 1: %d" % used)
	_check(float(city.soft_need_carry[GoodsNeedBucketHelper.BUCKET_CLOTHING]) >= 0.0 and float(city.soft_need_carry[GoodsNeedBucketHelper.BUCKET_CLOTHING]) < 1.0, "the remainder carries, never a whole unit")
	city.resolve_soft_needs()
	_check(int(city.resources["clothing"]) == 92 and absf(float(city.soft_need_carry[GoodsNeedBucketHelper.BUCKET_CLOTHING]) - 24.0 / EconomyBalance.CLOTHING_DAYS_PER_PERSON) < 0.001, "a day's fraction is carried to the next, not drawn")
	var met: Dictionary = city.soft_need_results[GoodsNeedBucketHelper.BUCKET_CLOTHING]
	_check(str(met["status"]) == "met" and is_equal_approx(float(met["satisfaction_ratio"]), 1.0), "every draw met: every home reached")
	_check(HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING).size() == city.households.size(), "so every home is clothed")
	city.resources["clothing"] = 0
	for _day in range(15):
		city.resolve_soft_needs()
	var window: Array = city.soft_need_window[GoodsNeedBucketHelper.BUCKET_CLOTHING]
	var share: float = float(city.soft_need_results[GoodsNeedBucketHelper.BUCKET_CLOTHING]["satisfaction_ratio"])
	_check(window.size() == EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS and share > 0.3 and share < 0.7, "half the window unmet: the reached share follows it (%.2f)" % share)
	var reached: int = HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING).size()
	_check(reached == roundi(share * city.households.size()), "and so many homes are reached, best off first: %d" % reached)
	for _day in range(30):
		city.resolve_soft_needs()
	_check(str(city.soft_need_results[GoodsNeedBucketHelper.BUCKET_CLOTHING]["status"]) == "unmet" and HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING).is_empty(), "a month without cloth clothes no one")
	var homes: int = 0
	for household: Household in city.households:
		homes += 1 if household.housing_status == Household.RESIDENCE_HOUSED else 0
	_check(is_equal_approx(city.get_household_goods_need_rate(), float(homes) / EconomyBalance.LADDER_GOODS_DAYS_PER_HOME), "household goods are counted the same way, homes / %d" % int(EconomyBalance.LADDER_GOODS_DAYS_PER_HOME))
	HomeLadder.keeps(city, city.households[0], HomeLadder.CLOTHING, true)
	city.construction.day += 1
	_check(not HomeLadder.keeps(city, city.households[0], HomeLadder.CLOTHING, false), "the window is the keep: a home not reached today has no clothing")

func test_the_weavers_terms() -> void:
	var city: City = town([Industries.META_CLOTH])
	city.resources["wool"] = 0
	var family: Household = city.households[0]
	family.ladder_wants = [HomeLadder.CLOTHING] as Array[String]
	family.ladder_days = 0
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_WEAVER)
	_check(has_reason(desire["terms"], "there is no wool to weave"), "with no wool, a would-be weaver says so: %s" % str(desire["terms"]))
	var short_term: Array = (desire["terms"] as Array).filter(func(t: Dictionary) -> bool: return str(t["reason"]) == "there is no wool to weave")
	_check(not short_term.is_empty() and is_equal_approx(float(short_term[0]["weight"]), -EconomyBalance.INPUT_SHORT_WEIGHT), "at its full weight")
	_check(has_reason(desire["terms"], "its own home lacks clothing"), "and its own home's lack is its own reason")
	city.resources["wool"] = 1000
	var stocked: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_WEAVER)
	_check(not has_reason(stocked["terms"], "there is no wool to weave"), "with wool in store the term is gone")
	var off: City = town()
	_check(not has_reason(FamilyInitiative.get_work_desire(off, off.households[0], Building.BUILDING_WEAVER)["terms"], "there is no wool"), "off: no such term")
	# Wool feeds only what a town goes without: even with a shed at work and no fold it is never an
	# essential shortage, so herding isn't pulled from food work unscaled; the herder's comfort terms
	# carry the pull.
	city.resources["wool"] = 0
	give(city, city.households[1], Building.BUILDING_WEAVER, Vector2i(30, 20))
	_check(FamilyInitiative.get_use(city, "wool", FamilyInitiative.SHORTAGE_HORIZON_DAYS) > 0.0 and FamilyInitiative.get_shortage(city, "wool") == 0.0, "a weaver and no wool: wool is used, but never an essential shortage")
	var herder: Dictionary = FamilyInitiative.get_work_desire(city, city.households[2], Building.BUILDING_HERDER)
	_check(not has_reason(herder["terms"], "the town will run out of wool"), "so a would-be herder hears no survival-sized reason: %s" % str(herder["terms"]))
	# Hungry, the weaver's own-home pull yields as the branch's other comfort terms do.
	family.short_days_this_month = int(FamilyInitiative.HUNGRY_DAYS_DESPERATE)
	var hungry: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_WEAVER)
	_check(not has_reason(hungry["terms"], "its own home lacks clothing"), "a family going hungry sets its own home's clothing aside: %s" % str(hungry["terms"]))

func test_saved_and_played_on() -> void:
	var city: City = town([Industries.META_CLOTH, Industries.META_NEEDS])
	TownCompact.set_preset(city, "shared")
	city.resources["wool"] = 200
	give(city, city.households[0], Building.BUILDING_WEAVER, Vector2i(30, 20))
	for i in range(1, city.households.size()):
		give(city, city.households[i], "forager_garden", Vector2i(4 + 4 * i, 2))
	city.households[1].secondary_activity = "clothing"
	city.households[1].secondary_share = 0.3
	TownLedger.credit(city, city.households[1], "wool", 20, "test")
	play(city, 40)
	_check(int(city.cloth_made.get(Building.BUILDING_WEAVER, 0)) > 0, "the shed made cloth before the save: %s" % str(city.cloth_made))
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	# Comparison metas are set on a town before play, as divergence_check does; they are not saved.
	loaded.set_meta(Industries.META_CLOTH, true)
	loaded.set_meta(Industries.META_NEEDS, true)
	_check(loaded.soft_need_window == city.soft_need_window and loaded.soft_need_carry == city.soft_need_carry and loaded.households[1].spun_cloth == city.households[1].spun_cloth, "the window, carry and spinning come back")
	play(city, 50)
	play(loaded, 50)
	_check(GameState.capture_city(loaded) == GameState.capture_city(city), "a loaded town plays on as the original")
	_check(int(city.cloth_made.get("side_work", 0)) > 0 or city.households[1].spun_cloth > 0.0, "side work went on: %s" % str(city.cloth_made))

# Off means unchanged: the reference town (tests/ind1_reference_town.gd: wool in store, a grazing pen,
# a family of the Loom, the shared compact), played 240 days with no meta, saves field for field as
# the same script's town did on the build before IND1a (42a3548), less the fields IND1a added.
func test_off_plays_as_before_ind1a() -> void:
	var city: City = Reference.make()
	Reference.play(city)
	var md5: String = Reference.fingerprint(city)
	_check(md5 == Reference.REFERENCE_MD5, "with both metas off the reference town plays exactly as before IND1a: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	_check(int(city.cloth_made.size()) == 0 and city.own_clothing_worn == 0 and city.soft_need_window.is_empty(), "and IND1a's state stays empty")

# A family going hungry sets spinning aside: the clothing pulls (town short, its home's lack, winter)
# yield to hunger, as the trade's do, and it doesn't choose to spin.
func test_hungry_families_garden_before_they_spin() -> void:
	var city: City = town([Industries.META_CLOTH])
	city.resources["wool"] = 50
	city.day_of_year = 300
	var family: Household = city.households[0]
	var holding: Building = give(city, family, "gatherer_camp", Vector2i(50, 20))
	family.ladder_wants = [HomeLadder.CLOTHING] as Array[String]
	family.ladder_days = 0
	var fed: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(has_reason(fed["terms"], "winter is the time for spinning") and has_reason(fed["terms"], "its home lacks clothing") and float(fed["score"]) >= HouseholdEconomy.STEP_SCORES[1], "fed, in winter and lacking clothing, a family wants to spin: %.2f %s" % [float(fed["score"]), str(fed["terms"])])
	family.short_days_this_month = int(FamilyInitiative.HUNGRY_DAYS_DESPERATE)
	var hungry: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "clothing", {})
	_check(not has_reason(hungry["terms"], "winter is the time for spinning") and not has_reason(hungry["terms"], "its home lacks clothing") and not has_reason(hungry["terms"], "the town is short of clothing"), "going hungry, its clothing pulls fall away: %s" % str(hungry["terms"]))
	_check(float(hungry["score"]) + FamilyInitiative.NOISE < HouseholdEconomy.STEP_SCORES[0], "so spinning scores below taking it up, whatever the unknown: %.2f" % float(hungry["score"]))
	var food: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "food", {})
	if bool(food["possible"]):
		_check(float(food["score"]) > float(hungry["score"]), "a garden comes before spinning: %.2f against %.2f" % [float(food["score"]), float(hungry["score"])])
	HouseholdEconomy.decide_time(city, family, {})
	_check(family.secondary_activity != "clothing", "and the hungry family doesn't spin: %s" % family.economy_note)

# A save from before IND1a (none of its fields) loads and plays on: with the metas off as the full
# save does, and with them on from empty state.
func test_an_older_save_plays_on() -> void:
	var city: City = Reference.make()
	Reference.play(city, 60)
	var old: Dictionary = Reference.strip(GameState.capture_city(city))
	var from_old: City = GameState.restore_city(bytes_to_var(var_to_bytes(old)))
	var from_new: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(from_old.soft_need_window.is_empty() and from_old.cloth_made.is_empty() and from_old.households[0].spun_cloth == 0.0, "an older save gets IND1a's fields empty")
	Reference.play(from_old, 60)
	Reference.play(from_new, 60)
	_check(Reference.strip(GameState.capture_city(from_old)) == Reference.strip(GameState.capture_city(from_new)), "and plays on as the same town saved today")
	var on: City = GameState.restore_city(bytes_to_var(var_to_bytes(old)))
	on.set_meta(Industries.META_CLOTH, true)
	on.set_meta(Industries.META_NEEDS, true)
	Reference.play(on, 60)
	_check(on.soft_need_window.has(GoodsNeedBucketHelper.BUCKET_CLOTHING) and on.households.size() > 0, "and with the metas on it starts IND1a's state from nothing and plays on")

# Without the ladder (no town map) nothing puts a family's own cloth on, so the town's draw counts
# that family too and its cloth stays in the town's share-out.
func test_no_ladder_no_own_wear() -> void:
	var city: City = ConstructionTest.make_city(false)
	city.set_meta(Industries.META_CLOTH, true)
	TownCompact.set_preset(city, "shared")
	var family: Household = city.households[0]
	var people: int = city.get_people_clothed_by_town()
	TownLedger.credit(city, family, "clothing", 2, "test")
	_check(not HomeLadder.is_on(city) and not HomeLadder.clothes_itself(city, family) and not HomeLadder.wear_own(city, family), "with the ladder off, no own wear")
	_check(city.get_people_clothed_by_town() == people and city.get_available_need_bucket_amount(GoodsNeedBucketHelper.BUCKET_CLOTHING) == 2, "so the family is in the town's draw and its cloth is shared out")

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
