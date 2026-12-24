extends SceneTree

# Raiders' camps and marching out (TownMarch; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M5a): where the band
# goes, scouts, companies that win and lose, who guards the town meanwhile, quiet after, saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_a_raid_leaves_a_camp", "test_scouting", "test_a_march", "test_who_stays", "test_off_and_quiet", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town march validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town march validation passed.")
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

func call_band(city: City, strength: int, kind: String = "") -> void:
	city.defense.raid_day = city.construction.day + 5
	city.defense.raid_strength = strength
	city.defense.raid_kind = kind
	city.defense.call_militia()

# A town with a camp near it and food for the road.
func camp_town(strength: int, scouted: bool = true, values: Array = []) -> City:
	var city: City = town(values)
	city.defense.camp = {"kind": "outlaws", "strength": strength, "days": 2, "ground": "woods", "loot": {"food": 40, "wood": 10}, "scouted": scouted, "since": city.construction.day}
	for household: Household in city.households:
		household.working_adults = maxi(2, household.working_adults)
		TownLedger.set_share(household, "food", 0)
	city.resources["food"] = 2000
	return city

func pass_days(city: City, days: int) -> void:
	for _day in range(days):
		city.construction.day += 1
		WarWounds.advance_day(city)
		TownMarch.advance_day(city)

func test_a_raid_leaves_a_camp() -> bool:
	var city: City = town()
	city.influence.enabled = true
	city.resources["food"] = 3000
	call_band(city, 5)
	city.defense.called_household_ids.clear()
	city.defense.resolve_raid()
	var report: Dictionary = city.defense.battle_reports.back()
	_check(not bool(report["won"]) and TownMarch.is_camp(city) and city.defense.camp["loot"] == report["loot"], "they go back to a camp with what they took")
	_check(str(SidebarOverviewPage.build({"city": city})).contains("What they took is there"), "and the player hears of it")
	var strength: int = int(city.defense.camp["strength"])
	pass_days(city, EconomyBalance.MILITARY_SEASON_DAYS)
	_check(int(city.defense.camp["strength"]) >= strength and int(city.defense.camp["strength"]) <= maxi(strength, city.defense.get_most_raiders() + EconomyBalance.CAMP_OVER_BAND) and TownMarch.get_pull(city) > 1.0, "left alone it grows, no larger than the town is worth")
	var other: City = town()
	call_band(other, 5, "enemy")
	other.defense.resolve_raid()
	_check(not TownMarch.is_camp(other), "enemy soldiers go home")
	return true

func test_scouting() -> bool:
	var city: City = camp_town(4, false)
	_check(TownMarch.describe_camp(city).contains("somewhere"), "at first no one knows much")
	city.defense.set_training({"march": "scout"})
	_check(TownMarch.is_out(city) and city.households.filter(WarWounds.is_away).size() == 1, "one goes to look")
	pass_days(city, EconomyBalance.MARCH_SCOUT_DAYS)
	_check(bool(city.defense.camp["scouted"]) and not TownMarch.is_out(city) and not city.households.any(WarWounds.is_away), "and comes back knowing")
	_check(TownMarch.describe_camp(city).begins_with("4 outlaws") and str(TownMarch.get_card(city)["lines"]).contains("they "), "the card says how strong, and how it would go")
	return true

func test_a_march() -> bool:
	var city: City = camp_town(1)
	var food: int = int(city.resources["food"])
	city.resources["weapons"] = 3
	city.resources["mail"] = 3
	_check(not TownMarch.set_out(city, "nonsense") and TownMarch.set_out(city, "company"), "a company sets out")
	_check(int(city.resources["food"]) < food and city.households.filter(WarWounds.is_away).size() == 3, "with food, and its work left behind")
	_check(not TownMarch.set_out(city, "host"), "one march at a time")
	pass_days(city, 2)
	var report: Dictionary = city.defense.battle_reports.back()
	_check(bool(report["won"]) and int(report["loot"]["food"]) == 40 and not TownMarch.is_camp(city), "three in mail burn a camp of one and bring the food home")
	_check(TownMarch.get_pull(city) < 1.0 and TownBattle.get_title(report).contains("burned") and str(TownBattle.get_lines(report)).contains("Brought home"), "and bands stay away")
	pass_days(city, 2)
	_check(not city.households.any(WarWounds.is_away), "then they are home")
	var weak: City = camp_town(8)
	TownMarch.set_out(weak, "company")
	pass_days(weak, 2)
	_check(not bool(weak.defense.battle_reports.back()["won"]) and TownMarch.is_camp(weak), "three with farm tools do not take a camp of eight")
	return true

func test_who_stays() -> bool:
	var city: City = camp_town(3)
	TownMarch.set_out(city, "company")
	var out: Array = city.defense.march["ids"]
	_check(not city.defense.choose_militia().any(func(id: int) -> bool: return out.has(id)), "those away can't be called up at home")
	call_band(city, 2)
	_check(TownMarch.get_bar(city, "host") != "", "no one marches while a band is coming")
	return true

func test_off_and_quiet() -> bool:
	var city: City = town()
	city.defense.battles = false
	_check(TownMarch.get_card(city).is_empty() and TownMarch.get_pull(city) == 1.0 and not TownMarch.set_out(city, "company"), "nothing of it with battles off")
	return true

func test_saves() -> bool:
	var city: City = camp_town(4, true, ["martial", "road"])
	_check(TownMarch.set_out(city, "company"), "they set out")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for _day in range(60):
		for one: City in [city, restored]:
			one.tick()
	_check(not city.defense.battle_reports.is_empty(), "they fought after the save")
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
	return true
