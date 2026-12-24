extends SceneTree

# The nation at arms (NationArms; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M4): its laws, the summons and the
# three answers, coming home, the crown's inspection, standing and duty, enemy soldiers, the forecast, saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_laws", "test_off_there_are_none", "test_the_summons", "test_sending", "test_paying_and_refusing", "test_inspection", "test_the_enemy", "test_the_forecast", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Nation arms validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Nation arms validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A road town whose families hold exactly these values.
func town(values: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	for good: String in EconomyBalance.LINE_ARMS:
		city.resources[good] = 0
	city.defense.battles = true
	for household: Household in city.households:
		hold(household, values)
	return city

func hold(household: Household, values: Array) -> void:
	household.values = {}
	household.value_strengths = {}
	household.ties = []
	for value: String in values:
		var category: String = CultureValues.get_category_of(value)
		household.values[category] = household.values.get(category, []) + [value]

func give_coin(city: City) -> void:
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 1
	kingdom.name = "Testland"
	NationCoin.join(city, 11, kingdom)

# A town of a nation of this character, at war.
func war_town(character: String, values: Array = []) -> City:
	var city: City = town(values)
	give_coin(city)
	city.nation["character"] = character
	city.nation["event"] = NationPolicy.WAR
	city.nation["policy"] = NationPolicy.decide(character, NationPolicy.WAR)
	city.nation["policy"].merge(NationArms.decide(character, NationPolicy.WAR))
	city.nation["abroad"] = [{"name": "Farland", "good": "coin:9"}]
	return city

func test_the_laws() -> bool:
	for character: String in NationPolicy.CHARACTERS:
		for event: String in NationPolicy.EVENT_LINES:
			var laws: Dictionary = NationArms.decide(character, event)
			_check(laws.keys() == NationArms.NEUTRAL.keys() and NationArms.get_lines(laws).all(func(line: String) -> bool: return line != "") and EconomyBalance.NATION_LEVY_FAMILIES.has(laws["levy"]), "%s in %s decides everything" % [character, event])
	for doctrine: String in EconomyBalance.NATION_DOCTRINES:
		for good: String in EconomyBalance.NATION_DOCTRINES[doctrine]["goods"]:
			_check(TownArms.is_arms(good) or good == TownArms.HARNESS, "%s buys real arms: %s" % [doctrine, good])
		_check(MilitarySkill.NAMES.has(EconomyBalance.NATION_DOCTRINES[doctrine]["skill"]), "%s drills a skill" % doctrine)
	var city: City = war_town(NationPolicy.GRASPING)
	_check(NationPolicy.is_crown_good(city, "steel") and NationPolicy.get_ban(city, "plate_armour", "food") != "", "crown steel is the crown's to trade")
	city.nation["policy"]["sought"] = ""
	_check(NationPolicy.get_eagerness(city.nation["policy"], "rams") > 1.0 and NationPolicy.get_eagerness(city.nation["policy"], "food") == 1.0, "its doctrine's arms are dearer")
	return true

func test_off_there_are_none() -> bool:
	var city: City = town()
	give_coin(city)
	city.defense.battles = false
	city.nation["event"] = NationPolicy.WAR
	for _day in range(5):
		city.tick()
	_check(not (city.nation["policy"] as Dictionary).has("levy") and not city.nation.has("summons") and NationArms.get_summons(city).is_empty(), "with battles off the nation asks for no one")
	city.defense.battles = true
	NationArms.advance_day(city)
	_check((city.nation["policy"] as Dictionary).has("levy"), "switched on, its laws are in force")
	return true

func test_the_summons() -> bool:
	var city: City = war_town(NationPolicy.GRASPING)
	NationArms.advance_day(city)
	_check(int(city.nation["summons"]["men"]) >= 1, "a war calls fighters")
	var page: String = str(SidebarOverviewPage.build({"city": city}))
	_check(page.contains("The crown calls for fighters") and page.contains("Farland") and str(SidebarCommunityPage.build({"city": city})).contains("The town and the crown"), "and the pages say so")
	city.nation["summons"] = {}
	NationArms.advance_day(city)
	_check((city.nation["summons"] as Dictionary).is_empty(), "once a year")
	var quiet: City = war_town(NationPolicy.GUARDED)
	quiet.nation["event"] = NationPolicy.PEACE
	NationArms.advance_day(quiet)
	_check(not quiet.nation.has("summons"), "and not in peace")
	return true

func test_sending() -> bool:
	var fates: Dictionary = {}
	for seed_value in range(12):
		var city: City = war_town(NationPolicy.GRASPING)
		city.founding_seed = seed_value
		city.resources["spears"] = 3
		for household: Household in city.households:
			household.working_adults = maxi(2, household.working_adults)
		NationArms.advance_day(city)
		var ids: Array[int] = NationArms.choose(city)
		_check(not ids.is_empty(), "someone can go")
		city.defense.set_training({"summons": "send"})
		var one: Household = city.get_household_by_id(ids[0])
		var adults: int = one.working_adults
		_check(int(city.resources["spears"]) == 3 - ids.size() and one.get_fit_adults() < adults and NationArms.get_standing(city) == 1, "they go with the town's spears, and the crown is pleased")
		_check(WarWounds.describe(one).contains("away"), "the family is short a pair of hands")
		for _day in range(EconomyBalance.NATION_SERVICE_DAYS):
			city.construction.day += 1
			WarWounds.advance_day(city)
			NationArms.bring_back(city)
		_check((city.nation["serving"] as Array).is_empty() and str(city.nation["war_news"]).contains("The nation's war was"), "a season later they are home")
		var came: bool = one.working_adults == adults
		fates["home" if came else "lost"] = int(fates.get("home" if came else "lost", 0)) + 1
		if came:
			_check(MilitarySkill.is_trained(one), "with more skill")
	_check(int(fates.get("home", 0)) > int(fates.get("lost", 0)), "most come back: %s" % fates)
	return true

func test_paying_and_refusing() -> bool:
	var city: City = war_town(NationPolicy.GRASPING, ["peaceable"])
	NationArms.advance_day(city)
	city.add_resource(NationCoin.COIN, 5000)
	var chest: int = TownLedger.get_community(city, NationCoin.COIN)
	_check(NationArms.answer(city, NationArms.PAY) and TownLedger.get_community(city, NationCoin.COIN) < chest and NationArms.get_standing(city) == 0, "paying costs coin and no goodwill")
	var duty: float = NationPolicy.get_duty(city)
	city.nation["summons"] = {"men": 1, "day": city.construction.day}
	_check(NationArms.answer(city, NationArms.REFUSE) and NationArms.get_standing(city) == -2 and NationPolicy.get_duty(city) > duty, "refusing costs goodwill, and duty follows")
	_check(not NationArms.answer(city, NationArms.SEND), "there is nothing left to answer")
	return true

func test_inspection() -> bool:
	var city: City = war_town(NationPolicy.HARD_MONEY)
	NationArms.inspect(city)
	_check(NationArms.get_standing(city) == -1, "an unarmed town displeases a crown with a standard")
	city.resources["spears"] = 10
	NationArms.inspect(city)
	_check(NationArms.get_standing(city) == 0, "an armed one pleases it")
	return true

func test_the_enemy() -> bool:
	var city: City = war_town(NationPolicy.TRADING)
	var kinds: Dictionary = {}
	for day in range(200):
		kinds[city.defense.choose_kind(day)] = true
	city.nation["event"] = NationPolicy.PEACE
	var peace: Dictionary = {}
	for day in range(200):
		peace[city.defense.choose_kind(day)] = true
	_check(kinds.has("enemy") and not peace.has("enemy"), "enemy soldiers come in war alone")
	return true

func test_the_forecast() -> bool:
	var city: City = town()
	city.defense.raid_day = city.construction.day + 5
	city.defense.raid_strength = 4
	var before: String = var_to_str(GameState.capture_city(city))
	var bare: float = TownBattle.get_forecast(city, city.defense.choose_militia())
	_check(TownBattle.get_forecast(city, [] as Array[int]) == 0.0, "no guard, no hope")
	_check(before == var_to_str(GameState.capture_city(city)), "a forecast changes nothing")
	city.resources["weapons"] = 3
	city.resources["mail"] = 3
	city.resources["shields"] = 3
	var armed: float = TownBattle.get_forecast(city, city.defense.choose_militia())
	_check(armed > bare and armed > 0.9, "arms better it: %.2f to %.2f" % [bare, armed])
	return true

func test_saves() -> bool:
	var city: City = war_town(NationPolicy.GRASPING, ["martial"])
	city.resources["spears"] = 3
	for household: Household in city.households:
		household.working_adults = maxi(2, household.working_adults)
	NationArms.advance_day(city)
	_check(NationArms.answer(city, NationArms.SEND), "they are sent")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for _day in range(100):
		for one: City in [city, restored]:
			one.tick()
	_check((city.nation["serving"] as Array).is_empty(), "they came home after the save")
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
	return true
