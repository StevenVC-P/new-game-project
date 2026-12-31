extends SceneTree

# The town's woods as a commons (CommonWoods, a sprint default; docs/MIDDLE_YEARS.md): felled freely
# until the player sets a rule; coppiced, a stool grows again and the woods outlast the axe; planting costs
# days and brings trees; families keep the rule as their ways and trust lead them; a breaker is the
# player's to deal with; saves keep it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

const WOODS: Rect2i = Rect2i(12, 8, 9, 14)
const CUTTER: Vector2i = Vector2i(22, 14)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_free_until_ruled()
	test_the_coppice_lasts()
	test_a_stool_waits()
	test_planting()
	test_who_keeps_it()
	test_a_breaker()
	test_warned_in_time()
	test_saved()
	if failure_count > 0:
		push_error("Common woods validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Common woods validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

static func town() -> City:
	var city: City = ConstructionTest.make_city()
	var woods: Array[Rect2i] = [WOODS]
	city.local_map = HuntingTest.open_map(woods)
	city.logistics.mark_layout_changed()
	city.woodland.forget_frontier()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 5000
	city.resources["tools"] = 200
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.trust_progress = 0.0
	var building: Building = Building.new(-1, "woodcutter", CUTTER, city.construction.get_size("woodcutter"))
	city.add_building(building, city.households[0])
	return city

func cutter(city: City) -> Building:
	return city.woodland.get_woodcutters()[0]

# Years of cutting and springs, without the rest of the town: the wood each year brought.
func cut_years(city: City, years: int) -> Array[int]:
	var brought: Array[int] = []
	for _year in range(years):
		var wood: int = 0
		for day in range(1, Calendar.DAYS_PER_YEAR + 1):
			city.day_of_year = day
			city.woodland.advance_day()
			var amount: int = int(round(EconomyBalance.WOODCUTTER_WOOD_PER_DAY * 0.6 * city.woodland.get_felling_factor(cutter(city)))) if day % 2 == 0 else 3
			if city.woodland.get_felling_factor(cutter(city)) > 0.0:
				wood += city.woodland.take_timber(cutter(city), amount)
		brought.append(wood)
	return brought

func test_free_until_ruled() -> void:
	var city: City = town()
	check(CommonWoods.is_on(city) and CommonWoods.get_rule(city) == CommonWoods.FREE and city.common_woods.is_empty(), "felled freely at first")
	check(not CommonWoods.spares(city, cutter(city)) and CommonWoods.get_pace(city, cutter(city)) == 1.0, "as before")
	city.set_meta("no_common_woods", true)
	CommonWoods.act(city, {"do": "rule", "rule": CommonWoods.COPPICE})
	check(city.common_woods.is_empty() and CommonWoods.get_cards(city).is_empty(), "off, there is no rule to set")

func test_the_coppice_lasts() -> void:
	var free: City = town()
	var kept: City = town()
	CommonWoods.set_rule(kept, CommonWoods.COPPICE)
	kept.common_woods["heeds"] = {kept.households[0].id: 1 << 30}
	check(kept.woodland.get_felling_factor(cutter(kept)) < free.woodland.get_felling_factor(cutter(free)), "coppicing is slower work")
	var trees: int = kept.woodland.get_wooded_in_rect(WOODS).size()
	var by_free: Array[int] = cut_years(free, 16)
	var by_kept: Array[int] = cut_years(kept, 16)
	print("wood a year, felled: %s\nwood a year, coppiced: %s" % [by_free, by_kept])
	check(kept.woodland.get_wooded_in_rect(WOODS).size() >= trees, "no tree is lost")
	check(free.woodland.get_wooded_in_rect(WOODS).size() < trees / 2, "felled, most are")
	check(by_free[0] > by_kept[0], "the first year felling brings more")
	check(by_kept[15] > by_free[15], "and at the end the coppice does")

func test_a_stool_waits() -> void:
	var city: City = town()
	var tile: Vector2i = WOODS.position
	city.woodland.cut_from(tile, 1000, true)
	check(city.woodland.is_wooded(tile) and not city.woodland.is_fellable(tile), "a cut stool stands, too young to cut")
	CommonWoods.set_rule(city, CommonWoods.COPPICE)
	CommonWoods.grow_stools(city)
	check(not city.woodland.is_fellable(tile), "nor after a year")
	CommonWoods.grow_stools(city)
	check(city.woodland.is_fellable(tile), "after two it is ready")
	for _year in range(5):
		CommonWoods.grow_stools(city)
	check(TownWoodland.get_timber(city.woodland.tile_data(tile)) == EconomyBalance.COPPICE_FULL, "and stops at its height")
	city.woodland.cut_from(tile, 1000)
	check(not city.woodland.is_wooded(tile) and not city.woodland.tile_data(tile).has(CommonWoods.STOOL), "cut to the root it is gone")

func get_trees(city: City) -> Dictionary:
	var trees: Dictionary = {}
	for y in range(city.local_map.size()):
		for x in range((city.local_map[y] as Array).size()):
			if city.local_map[y][x].get("has_trees", false):
				trees[Vector2i(x, y)] = true
	return trees

func test_planting() -> void:
	var city: City = town()
	CommonWoods.set_rule(city, CommonWoods.PLANT)
	var family: Household = city.households[2]
	city.day_of_year = 2
	check(CommonWoods.is_planting(city, family) and city.skips_work_today(family.id), "in spring a family plants, and does no other work")
	var before: int = city.woodland.get_standing_timber()
	city.day_of_year = EconomyBalance.PLANTING_DAYS
	var stood: Dictionary = get_trees(city)
	CommonWoods.advance_day(city)
	for tile: Vector2i in get_trees(city):
		if not stood.has(tile):
			check(not city.buildings.any(func(b: Building) -> bool: return Rect2i(b.tile, b.size).grow(EconomyBalance.PLANTING_CLEAR_TILES).has_point(tile)), "no wood is planted at a door: %s" % tile)
	check(int(city.common_woods["planted"]) > 0 and city.woodland.get_standing_timber() > before, "trees stand where it planted (%d)" % int(city.common_woods["planted"]))
	city.day_of_year = EconomyBalance.PLANTING_DAYS + 1
	check(not CommonWoods.is_planting(city, family), "and then goes back to work")

func test_who_keeps_it() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	CommonWoods.set_rule(city, CommonWoods.COPPICE)
	check(CommonWoods.heeds(city, family), "a family with no leaning keeps the rule")
	family.trust = -2
	check(not CommonWoods.heeds(city, family) and not CommonWoods.spares(city, cutter(city)), "one that distrusts the leaders doesn't")
	family.trust = 0
	family.value_strengths = {"self_governing": 2}
	check(not CommonWoods.heeds(city, family), "nor one that answers to no one")
	family.value_strengths = {}
	CommonWoods.slacken(city)
	CommonWoods.slacken(city)
	check(not CommonWoods.heeds(city, family), "nor anyone, once enough have got away with it")

func test_a_breaker() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	family.trust = -2
	CommonWoods.set_rule(city, CommonWoods.COPPICE)
	city.day_of_year = 100
	city.construction.day = EconomyBalance.WOODS_WATCH_DAYS * 3
	CommonWoods.advance_day(city)
	check(int((city.common_woods.get("caught", {}) as Dictionary).get("family", -1)) == family.id, "the breaker is caught")
	var card: Dictionary = CommonWoods.get_cards(city)[0]
	check((card["buttons"] as Array).size() == 3, "and is the player's to answer")
	print("%s\n%s" % [card["title"], "\n".join(card["lines"])])
	var caught: Dictionary = (city.common_woods["caught"] as Dictionary).duplicate()
	CommonWoods.answer(city, CommonWoods.TALK)
	check(not CommonWoods.heeds(city, family) and float(city.common_woods["slack"]) > 0.0, "talk is wasted on one that doesn't trust you")
	city.common_woods["caught"] = caught
	TownLedger.set_share(family, "food", 100)
	var common: int = TownLedger.get_community(city, "food")
	CommonWoods.answer(city, CommonWoods.FINE)
	check(CommonWoods.heeds(city, family) and TownLedger.get_community(city, "food") == common + EconomyBalance.WOODS_FINE, "a fine is paid, and holds")
	check(family.trust_progress < 0.0 or family.trust < -2, "and is not forgiven")
	city.common_woods["caught"] = caught
	city.construction.day = int(caught["day"]) + EconomyBalance.PETITION_EXPIRY_DAYS
	CommonWoods.advance_day(city)
	check(not city.common_woods.has("caught"), "left alone, it is let pass")

func test_warned_in_time() -> void:
	var city: City = town()
	var woods: Dictionary = CommonWoods.get_outlook(city)
	check(float(woods["years"]) > 1.0 and float(woods["years"]) < 50.0, "the woods' years are told (%.1f)" % float(woods["years"]))
	for tile: Vector2i in city.woodland.get_wooded_in_rect(WOODS).slice(0, 100):
		city.woodland.fell(tile)
	check(CommonWoods.get_cards(city).size() == 1, "few left, the player is warned: %s" % [CommonWoods.get_outlook(city)])
	print("\n".join(CommonWoods.get_cards(city)[0]["lines"]))
	CommonWoods.act(city, {"do": "later"})
	check(CommonWoods.get_cards(city).is_empty(), "and may put it off")
	CommonWoods.act(city, {"do": "rule", "rule": CommonWoods.COPPICE})
	check(float(CommonWoods.get_outlook(city)["years"]) >= float(woods["years"]) or int(CommonWoods.get_outlook(city)["grows"]) > 0, "with a rule, the woods grow back")

func test_saved() -> void:
	var city: City = town()
	CommonWoods.set_rule(city, CommonWoods.PLANT)
	city.woodland.cut_from(WOODS.position, 1000, true)
	var saved: Dictionary = bytes_to_var(var_to_bytes(GameState.capture_city(city)))
	check(saved["fields"]["common_woods"] == city.common_woods, "the rule is saved")
	check(var_to_str(saved).contains("\"%s\"" % CommonWoods.STOOL), "and the stools")

