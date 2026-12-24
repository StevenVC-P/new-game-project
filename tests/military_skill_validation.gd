extends SceneTree

# Horses, military skill and paid drill (HorseCountry, MilitarySkill; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md,
# M2): where horses run and how a horse yard breeds them, who rides, what a family knows and how it learns and
# forgets, what drill and musters cost, and saves. With battles off, no one trains.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_horse_country", "test_a_horse_yard", "test_horses_are_wanted", "test_who_rides", "test_head_starts", "test_skill_tells", "test_learning_and_rust", "test_children_learn_some", "test_a_fight_teaches", "test_drill_costs", "test_musters", "test_off_no_one_trains", "test_the_pages", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Military skill validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Military skill validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	for good: String in EconomyBalance.LINE_ARMS:
		city.resources[good] = 0
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.proficiency = {}
		household.proficiency_seeded = true
	city.defense.battles = on
	return city

func add_post(city: City) -> void:
	city.add_building(Building.new(-1, Building.BUILDING_WATCH_POST, Vector2i(30, 20), Vector2i.ONE), city.households[0])

func call_up(city: City, strength: int = 3) -> void:
	city.defense.raid_day = city.construction.day + 5
	city.defense.raid_strength = strength
	city.defense.call_militia()

func land(wooded: bool) -> Array:
	var map: Array = []
	for y in range(40):
		var row: Array = []
		for x in range(40):
			row.append({"type": "ground", "has_trees": wooded and x < 34, "is_fertile": false})
		map.append(row)
	return map

func test_horse_country() -> bool:
	var seen: Dictionary = {}
	for site in range(120):
		var at: Vector2i = Vector2i(100 + site * 37, 80 + site * 23)
		var open: int = HorseCountry.get_level_at(land(false), at)
		var woods: int = HorseCountry.get_level_at(land(true), at)
		_check(open == HorseCountry.get_level_at(land(false), at), "a place always holds the same")
		_check(woods == HorseCountry.NONE, "no horses in deep woods")
		seen[open] = int(seen.get(open, 0)) + 1
	print("[HORSES] open sites: %d with herds, %d with a few" % [int(seen.get(HorseCountry.HERDS, 0)), int(seen.get(HorseCountry.FEW, 0))])
	_check(int(seen.get(HorseCountry.HERDS, 0)) > 10 and int(seen.get(HorseCountry.HERDS, 0)) < 90, "some open country is horse country: %s" % seen)
	_check(MineralDeposits.describe_site(land(true), Vector2i(500, 400)).ends_with("no wild horses"), "the survey says so before founding")
	var city: City = town()
	var level: int = HorseCountry.get_level(city)
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			tile["has_trees"] = true
	_check(HorseCountry.get_level(city) == level, "a town's answer does not change with its woods")
	return true

func yard(country: int) -> Array:
	var city: City = town()
	city.product_lines[HorseCountry.KEY] = country
	var building: Building = Building.new(-1, "herder", Vector2i(28, 4), Vector2i(3, 3))
	city.add_building(building, city.households[1])
	ProductLines.specialise(city, building, "horse_yard")
	city.defense.raid_day = -1
	city.trade._link = TownTrade.LINK_ROAD
	city.trade._link_version = city.construction.roads_version
	ProductLines.survey_land(city)
	city.resources["straw"] = 5000
	city.resources["food"] = 5000
	city.food_mix = {"grain": 5000.0}
	return [city, building]

func breeds(set_up: Array) -> Dictionary:
	return EconomyBalance.LINE_RECIPES["herder"].filter(func(recipe: Dictionary) -> bool: return recipe["good"] == "horses" and ProductLines.is_in_reach(set_up[0], set_up[1], recipe) and ProductLines.can_make(set_up[0], set_up[1], recipe)).front() if EconomyBalance.LINE_RECIPES["herder"].any(func(recipe: Dictionary) -> bool: return recipe["good"] == "horses" and ProductLines.is_in_reach(set_up[0], set_up[1], recipe)) else {}

func test_a_horse_yard() -> bool:
	var herds: Array = yard(HorseCountry.HERDS)
	var wild: Dictionary = breeds(herds)
	_check(wild.get("land", "") == "horses", "a horse yard in horse country works from the wild herds")
	_check(ProductLines.work(herds[0], herds[1], wild, 1) == 1 and int(herds[0].resources["horses"]) == 1 and int(herds[0].resources["straw"]) == 4996, "and a horse eats straw")
	_check(HorseCountry.get_pace(herds[0]) > HorseCountry.get_pace(yard(HorseCountry.FEW)[0]), "faster than where there are only a few")
	var none: Array = yard(HorseCountry.NONE)
	_check(breeds(none).is_empty(), "elsewhere it has nothing to breed from")
	none[0].resources["horses"] = 2
	var bred: Dictionary = breeds(none)
	_check(bred.has("keeps") and float(bred["pace"]) < 1.0, "until the town has a pair, and then slowly")
	_check(ProductLines.work(none[0], none[1], bred, 1) == 1 and int(none[0].resources["horses"]) == 3, "keeping the pair")
	var plain: Building = Building.new(-1, "herder", Vector2i(32, 4), Vector2i(3, 3))
	herds[0].add_building(plain, herds[0].households[2])
	_check(not ProductLines.can_make(herds[0], plain, wild), "an ordinary pasture breeds none")
	return true

func test_horses_are_wanted() -> bool:
	var city: City = yard(HorseCountry.HERDS)[0]
	var wanted: int = TownArms.get_wanted(city, "horses")
	_check(wanted > 0 and wanted < TownArms.get_defenders(city), "horses for part of the defenders: %d" % wanted)
	var harness: float = ProductLines.get_target(city, "harness")
	city.resources["horses"] = 2
	_check(ProductLines.get_target(city, "harness") == harness + 2.0, "and harness for each horse")
	_check(NationTrade.get_goods(city).has("horses"), "towns trade in them")
	return true

func roles_of(city: City) -> Dictionary:
	var roles: Dictionary = {}
	for cohort: Dictionary in TownBattle.make_defenders(city)["cohorts"]:
		roles[cohort["role"]] = int(roles.get(cohort["role"], 0)) + int(cohort["count"])
	return roles

func test_who_rides() -> bool:
	var city: City = town()
	call_up(city)
	city.resources["spears"] = 3
	city.resources["horses"] = 3
	_check(roles_of(city) == {"spear_levy": 3}, "horses are no use to those who can't ride: %s" % roles_of(city))
	var rider: Household = city.get_household_by_id(city.defense.called_household_ids[2])
	rider.military_proficiency = {MilitarySkill.RIDING: 0.5}
	_check(roles_of(city) == {"spear_levy": 2, "light_horse": 1}, "one who can rides: %s" % roles_of(city))
	var bare: Dictionary = TownBattle.make_defenders(city)
	_check(is_equal_approx(float(bare["carried"]["horses"]), EconomyBalance.HORSE_BAREBACK_LOST), "a horse without harness is likelier lost")
	city.resources["harness"] = 1
	var riding: Array = [bare, TownBattle.make_defenders(city)].map(func(side: Dictionary) -> float: return float((side["cohorts"] as Array).filter(func(cohort: Dictionary) -> bool: return cohort["role"] == "light_horse")[0]["attack"]))
	_check(float(riding[1]) > float(riding[0]), "and carries its rider less well: %s" % [riding])
	city.resources["plate_armour"] = 3
	_check(roles_of(city).has("heavy_horse"), "in plate they are heavy horse")
	city.resources["spears"] = 0
	_check(not roles_of(city).has("heavy_horse"), "no one rides out with a pitchfork")
	return true

func test_head_starts() -> bool:
	var city: City = town()
	var family: Household = city.households[1]
	_check(MilitarySkill.get_level(city, family, MilitarySkill.ARCHERY) == 0.0, "a family that never fought knows nothing of it")
	for pair: Array in [["hunter", MilitarySkill.ARCHERY], ["herder", MilitarySkill.RIDING], ["joiner", MilitarySkill.SIEGE]]:
		family.proficiency = {pair[0]: 1.0}
		_check(is_equal_approx(MilitarySkill.get_level(city, family, pair[1]), EconomyBalance.MILITARY_HEAD_START), "a %s has a head start at %s" % pair)
	_check(family.military_proficiency.is_empty(), "which is its trade's, not kept apart")
	_check(EconomyBalance.MILITARY_HEAD_START >= EconomyBalance.HORSE_RIDE_FROM, "a full herder can ride to a fight")
	family.value_strengths = {"shield": 1}
	_check(MilitarySkill.get_level(city, family, MilitarySkill.FORMATION) > 0.0, "a family of the shield holds a line")
	return true

func test_skill_tells() -> bool:
	var held: Dictionary = {}
	for level: float in [0.0, 0.8]:
		held[level] = 0
		for value in range(150):
			var city: City = town_for_fights(level)
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = value
			if bool(TownBattle.fight(TownBattle.make_band(5), TownBattle.make_defenders(city), 0, "open", rng)["won"]):
				held[level] = int(held[level]) + 1
	print("[SKILL] three spears and shields against five: green hold %d of 150, veterans %d" % [int(held[0.0]), int(held[0.8])])
	_check(int(held[0.8]) > int(held[0.0]) + 30, "practice tells")
	var city: City = town_for_fights(0.8)
	_check(float(TownBattle.make_defenders(city)["breaks_at"]) > EconomyBalance.BATTLE_HOME_BREAKS, "and those who hold a line break later")
	_check(str((TownBattle.make_defenders(city)["cohorts"] as Array)[0]["skill"]) == "veteran", "and are called veterans")
	return true

var _fighting_town: City = null

func town_for_fights(level: float) -> City:
	if _fighting_town == null:
		_fighting_town = town()
		call_up(_fighting_town, 5)
		_fighting_town.resources["spears"] = 3
		_fighting_town.resources["shields"] = 3
	for household: Household in _fighting_town.households:
		household.military_proficiency = {} if level == 0.0 else {MilitarySkill.SPEAR: level, MilitarySkill.FORMATION: level}
	return _fighting_town

func test_learning_and_rust() -> bool:
	var city: City = town()
	var family: Household = city.households[1]
	MilitarySkill.learn(city, family, MilitarySkill.SPEAR, 0.1)
	var first: float = float(family.military_proficiency[MilitarySkill.SPEAR])
	for _day in range(400):
		MilitarySkill.learn(city, family, MilitarySkill.SPEAR, 0.1)
	var full: float = float(family.military_proficiency[MilitarySkill.SPEAR])
	_check(is_equal_approx(first, 0.1) and full > 0.99 and full <= 1.0, "skill grows toward its best and no further")
	for _day in range(360):
		MilitarySkill.rust(family)
	var year: float = float(family.military_proficiency[MilitarySkill.SPEAR])
	_check(year < 0.7 and year > 0.3, "a year without use costs a veteran much: %.2f" % year)
	for _day in range(360 * 45):
		MilitarySkill.rust(family)
	_check(family.military_proficiency.is_empty(), "and in the end it is forgotten")
	return true

func test_children_learn_some() -> bool:
	var city: City = town()
	var parent: Household = city.households[1]
	var child: Household = city.households[2]
	parent.military_proficiency = {MilitarySkill.ARCHERY: 0.8}
	child.parent_household_id = parent.id
	child.proficiency_seeded = false
	HouseholdEconomy.ensure_seeded(city, child)
	_check(is_equal_approx(float(child.military_proficiency.get(MilitarySkill.ARCHERY, 0.0)), 0.8 * EconomyBalance.MILITARY_INHERITED), "children learn half of what their parents know")
	return true

func test_a_fight_teaches() -> bool:
	var city: City = town()
	city.resources["spears"] = 3
	call_up(city, 2)
	var fought: Array[int] = city.defense.called_household_ids.duplicate()
	city.defense.resolve_raid()
	for household: Household in city.households:
		_check((float(household.military_proficiency.get(MilitarySkill.SPEAR, 0.0)) > 0.0) == fought.has(household.id), "those who fought learned, and no one else")
	return true

# A year of one policy: the skill the watch ends with, the arrows and days it cost.
func watch_year(stance: String) -> Dictionary:
	var city: City = town()
	add_post(city)
	city.resources["bows"] = 1
	city.resources["arrows"] = 1000
	city.defense.set_training({"drill": stance})
	var days: int = 0
	for day in range(360):
		city.construction.day += 1
		MilitarySkill.advance_day(city)
		days += city.defense.drilling_household_ids.size()
	return {"skill": MilitarySkill.get_level(city, city.households[0], MilitarySkill.ARCHERY), "line": MilitarySkill.get_level(city, city.households[0], MilitarySkill.FORMATION), "arrows": 1000 - int(city.resources["arrows"]), "days": days}

func test_drill_costs() -> bool:
	var years: Dictionary = {}
	for stance: String in MilitarySkill.STANCES:
		years[stance] = watch_year(stance)
		print("[DRILL] a year of %s: bow %.2f, line %.2f, %d arrows, %d days" % [stance, years[stance]["skill"], years[stance]["line"], years[stance]["arrows"], years[stance]["days"]])
	_check(int(years["none"]["arrows"]) == 0 and int(years["none"]["days"]) == 0, "no drill costs nothing")
	for pair: Array in [["none", "light"], ["light", "regular"]]:
		_check(float(years[pair[1]]["skill"]) > float(years[pair[0]]["skill"]) and int(years[pair[1]]["arrows"]) > int(years[pair[0]]["arrows"]) and int(years[pair[1]]["days"]) > int(years[pair[0]]["days"]), "more drill teaches more and costs more")
	var city: City = town()
	var family: Household = city.households[1]
	MilitarySkill.drill(city, [family.id] as Array[int])
	_check(family.military_proficiency.keys() == [MilitarySkill.FORMATION], "without arms it only learns to hold a line: %s" % family.military_proficiency)
	city.resources["shields"] = 1
	city.resources["spears"] = 1
	for _day in range(100):
		MilitarySkill.drill(city, [family.id] as Array[int])
	_check(int(city.resources["shields"]) == 0, "and drill wears arms out")
	# The days themselves.
	city.add_building(Building.new(-1, "farm", Vector2i(28, 4), Vector2i(3, 3)), family)
	var farm: Building = city.buildings.back()
	var whole: int = city.apply_building_output_modifiers(100.0, 1, farm)
	city.defense.drilling_household_ids = [family.id]
	_check(city.defense.is_called_up(family.id) and whole > 0 and city.apply_building_output_modifiers(100.0, 1, farm) == 0, "a family at drill does no other work")
	var taught: Household = city.households[2]
	taught.value_strengths = {"teachers": 1}
	MilitarySkill.drill(city, [taught.id] as Array[int])
	_check(float(taught.military_proficiency[MilitarySkill.FORMATION]) > EconomyBalance.MILITARY_DRILL_GAIN, "teachers teach faster")
	return true

func test_musters() -> bool:
	var city: City = town()
	for household: Household in city.households:
		household.contentment = 2
	var willing: Household = city.households[1]
	willing.value_strengths = {"shield": 1, "industrious": 1}
	city.defense.set_training({"musters": true})
	var resentful: Household = null
	var days: int = 0
	for day in range(1, 91):
		city.day_of_year = day
		city.construction.day += 1
		if day == 1:
			# Everyone else prizes its work.
			for household: Household in city.households:
				if household != willing:
					household.value_strengths = {"industrious": 1}
		MilitarySkill.advance_day(city)
		if day == 1:
			resentful = city.get_household_by_id(city.defense.mustered_household_ids.filter(func(id: int) -> bool: return id != willing.id)[0])
		days += 1 if not city.defense.drilling_household_ids.is_empty() else 0
	_check(days == EconomyBalance.MILITARY_MUSTER_DAYS, "a muster lasts its days: %d" % days)
	_check(resentful.contentment == 1, "the hard-working resent it")
	_check(city.households.all(func(h: Household) -> bool: return h.contentment >= 1), "once a season")
	_check(willing.contentment == 2, "families of the shield don't")
	_check(resentful.military_proficiency.has(MilitarySkill.FORMATION), "and all learn")
	city.day_of_year = 91
	call_up(city)
	MilitarySkill.advance_day(city)
	_check(city.defense.mustered_household_ids.is_empty(), "no muster while a band is on the road")
	return true

func test_off_no_one_trains() -> bool:
	var city: City = town(false)
	add_post(city)
	city.defense.set_training({"drill": "regular", "musters": true})
	for _day in range(20):
		city.construction.day += 1
		city.defense.advance_day()
	_check(city.defense.drilling_household_ids.is_empty() and city.households.all(func(h: Household) -> bool: return h.military_proficiency.is_empty()), "with battles off no one drills or learns")
	return true

func test_the_pages() -> bool:
	var city: City = town()
	add_post(city)
	city.households[0].military_proficiency = {MilitarySkill.SPEAR: 0.5}
	var page: String = str(SidebarCommunityPage.build({"city": city}))
	_check(page.contains("Watch and militia") and page.contains("the spear (seasoned)"), "the Community page shows training and who knows what")
	city.defense.battles = false
	_check(not str(SidebarCommunityPage.build({"city": city})).contains("Watch and militia"), "only with battles on")
	city.defense.set_training({"drill": "nonsense"})
	_check(city.defense.drill == MilitarySkill.NO_DRILL, "an unknown stance changes nothing")
	return true

func test_saves() -> bool:
	var city: City = town()
	add_post(city)
	for good: String in ["spears", "bows", "horses", "harness"]:
		city.resources[good] = 2
	city.resources["arrows"] = 200
	city.households[1].proficiency = {"herder": 1.0}
	city.defense.set_training({"drill": "regular", "musters": true})
	for _day in range(2):
		city.tick()
	_check(not city.defense.mustered_household_ids.is_empty(), "saved in the middle of a muster")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for day in range(100):
		if day == 20:
			for one: City in [city, restored]:
				call_up(one, 4)
		for one: City in [city, restored]:
			one.tick()
	_check(city.defense.battle_reports.size() == 1 and city.households.any(func(h: Household) -> bool: return MilitarySkill.is_trained(h)), "they trained and fought")
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
	return true
