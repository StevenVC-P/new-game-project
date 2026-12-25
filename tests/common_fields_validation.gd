extends SceneTree

# The town's way with its fields (CommonFields): nothing changes until the player sets a rule; beans cost a
# little food at once and pay within a few years; muck keeps the soil best and takes days from every trade;
# families take it up by their ways, or by seeing it work, and the hungry can't; it is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const FIELDS: Array[Vector2i] = [Vector2i(28, 4), Vector2i(34, 4)]

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_nothing_until_ruled()
	test_beans_cost_now_and_pay_later()
	test_muck_takes_everyones_days()
	test_who_takes_it_up()
	test_cards()
	test_saved()
	test_good_land()
	if failure_count > 0:
		push_error("Common fields validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Common fields validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta(CommonFields.SWITCH, true)
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.short_days_this_month = 0
		household.severe_hunger_months = 0
	for index in range(FIELDS.size()):
		for y in range(FIELDS[index].y, FIELDS[index].y + 3):
			for x in range(FIELDS[index].x, FIELDS[index].x + 3):
				city.local_map[y][x]["is_fertile"] = true
		city.add_building(Building.new(-1, "farm", FIELDS[index], Vector2i(3, 3)), city.households[index])
	return city

func field_of(city: City, index: int) -> Building:
	return CommonFields.get_fields(city).filter(func(b: Building) -> bool: return b.tile == FIELDS[index])[0]

# What the first field gives in each of some years, against new land's (its soil and its beans).
func farm_years(city: City, years: int) -> Array[float]:
	var given: Array[float] = []
	for _year in range(years):
		city.day_of_year = 1
		CommonFields.advance_day(city)
		var total: float = 0.0
		for _month in range(12):
			city.land.advance_soil_month()
			total += city.land.get_fertility_at(FIELDS[0], Vector2i(3, 3)) * CommonFields.get_yield(city, field_of(city, 0))
		given.append(total / 12.0)
	return given

func test_nothing_until_ruled() -> void:
	var city: City = town()
	var given: Array[float] = farm_years(city, 7)
	check(CommonFields.is_on(city) and city.common_fields.is_empty(), "no rule at first, and nothing kept")
	check(given[6] < 0.75 * given[0] + 0.02, "grain every year wears the land out: %s" % [given])
	city.remove_meta(CommonFields.SWITCH)
	CommonFields.act(city, {"do": "rule", "rule": CommonFields.BEANS})
	check(city.common_fields.is_empty() and CommonFields.get_cards(city).is_empty() and CommonFields.get_blocks(city).is_empty(), "off, there is no rule to set")

func test_beans_cost_now_and_pay_later() -> void:
	var grain: Array[float] = farm_years(town(), 8)
	var ruled: City = town()
	CommonFields.act(ruled, {"do": "rule", "rule": CommonFields.BEANS})
	var beans: Array[float] = farm_years(ruled, 8)
	print("[FIELDS] grain %s\n[FIELDS] beans %s" % [grain, beans])
	check(beans[0] < grain[0] * 0.95, "beans cost food the first year")
	check(beans[3] > grain[3], "and are ahead by the fourth")
	check(beans[7] > grain[7] * 1.05, "and well ahead by the eighth")

func test_muck_takes_everyones_days() -> void:
	var beans: City = town()
	CommonFields.set_rule(beans, CommonFields.BEANS)
	var muck: City = town()
	CommonFields.set_rule(muck, CommonFields.MUCK)
	check(farm_years(muck, 6)[5] > farm_years(beans, 6)[5], "mucked fields do best")
	var other: Household = muck.households[2]
	var days: int = 0
	for day in range(1, 91):
		muck.day_of_year = day
		if CommonFields.is_carting(muck, other):
			days += 1
			check(muck.skips_work_today(other.id), "a carting family does no other work")
	check(days == EconomyBalance.MUCK_DAYS, "a family with no field gives its days too: %d" % days)
	check(not CommonFields.is_carting(beans, beans.households[2]), "beans alone ask no one's days")

func test_who_takes_it_up() -> void:
	var city: City = town()
	var keen: Household = city.households[0]
	var stubborn: Household = city.households[1]
	keen.value_strengths = {"communal_labor": 2}
	stubborn.value_strengths = {"self_governing": 3, "private_holdings": 2}
	CommonFields.set_rule(city, CommonFields.BEANS)
	check(not CommonFields.follows(city, keen.id), "nothing changes until the spring's sowing")
	farm_years(city, 1)
	check(CommonFields.follows(city, keen.id) and not CommonFields.follows(city, stubborn.id), "who holds with the rule takes it up, and who doesn't, doesn't")
	farm_years(city, 5)
	check(CommonFields.follows(city, stubborn.id), "until it has seen the neighbour's field")
	check(str(city.common_fields.get("news", {})).contains("over the fence"), "and the player hears of it")
	keen.severe_hunger_months = 1
	farm_years(city, 1)
	check(not CommonFields.follows(city, keen.id), "a hungry family goes back to grain, however willing")
	var landless: Household = city.households[2]
	landless.severe_hunger_months = 1
	check(CommonFields.choose(landless, -1.0, 0.0)["follows"], "one with no field has no harvest to lose by it")

func test_cards() -> void:
	var city: City = town()
	check(CommonFields.get_cards(city).is_empty(), "new land raises no alarm")
	farm_years(city, 4)
	check(CommonFields.get_cards(city).size() == 1 and (CommonFields.get_cards(city)[0]["buttons"] as Array).size() == 3, "worn fields do, with three answers")
	CommonFields.act(city, {"do": "later"})
	check(CommonFields.get_cards(city).is_empty(), "and wait when told to")
	CommonFields.act(city, {"do": "rule", "rule": CommonFields.MUCK})
	check(CommonFields.get_blocks(city).size() == 1 and CommonFields.get_rule(city) == CommonFields.MUCK, "the rule can be set and changed on the Planning page")
	CommonFields.act(city, {"do": "rule", "rule": CommonFields.GRAIN})
	check(not CommonFields.is_set(city) and not city.common_fields.has("follows"), "and dropped")

func test_saved() -> void:
	var city: City = town()
	CommonFields.set_rule(city, CommonFields.MUCK)
	farm_years(city, 2)
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	restored.set_meta(CommonFields.SWITCH, true)
	check(restored.common_fields == city.common_fields and CommonFields.follows(restored, city.households[0].id), "the rule and who keeps it are saved")
	check(farm_years(restored, 2) == farm_years(city, 2), "and the fields go on the same")

func test_good_land() -> void:
	var city: City = town()
	var size: Vector2i = Vector2i(3, 3)
	for y in range(FIELDS[1].y, FIELDS[1].y + 3):
		for x in range(FIELDS[1].x, FIELDS[1].x + 3):
			city.local_map[y][x]["is_fertile"] = y == FIELDS[1].y and x == FIELDS[1].x
	check(city.land.get_field_yield(FIELDS[0], size) == city.land.get_field_yield(FIELDS[1], size), "off, a ninth of a field of farmland gives as much as a whole one")
	city.set_meta(TownLand.GOOD_LAND, true)
	var rich: float = city.land.get_field_yield(FIELDS[0], size)
	var thin: float = city.land.get_field_yield(FIELDS[1], size)
	check(rich > 1.3 and thin < 0.7, "on, good land gives twice what thin land does: %.2f against %.2f" % [rich, thin])
	check(city.land.get_soil_left(FIELDS[0], size) == 1.0 and city.land.get_soil_left(FIELDS[1], size) == 1.0, "and new land is new, rich or thin")
	for _month in range(84):
		city.land.advance_soil_month()
	check(city.land.get_field_yield(FIELDS[0], size) > city.land.get_field_yield(FIELDS[1], size), "worn, it is still the better field")
	check(city.land.get_soil_left(FIELDS[0], size) < city.land.get_soil_left(FIELDS[1], size), "though it has lost more")
	var farmer: Household = city.households[0]
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, farmer, "farm", field_of(city, 1))
	check((desire["terms"] as Array).any(func(t: Dictionary) -> bool: return str(t["reason"]).contains("thin") and float(t["weight"]) < 0.0), "thin land turns a family from the plough")

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
