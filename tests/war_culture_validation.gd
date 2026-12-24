extends SceneTree

# Culture in a fight and fighting traditions (WarCulture, FightingTradition; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md,
# M3): the table, conditions, trust, pay, kinds of band, paying a band off, names earned and forgotten, saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_table", "test_values_tell", "test_conditions", "test_trust", "test_pay", "test_bands", "test_paying_off", "test_a_name_is_earned", "test_the_pages", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("War culture validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("War culture validation passed.")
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

func test_the_table() -> bool:
	for value: String in EconomyBalance.WAR_VALUES:
		_check(CultureValues.get_category_of(value) != "", "%s is a value families hold" % value)
		var row: Dictionary = EconomyBalance.WAR_VALUES[value]
		for key: String in row:
			_check(key in ["steady", "when", "ways", "told", "told_away"] or WarCulture.PARTS.has(key), "%s: %s is a part" % [value, key])
		_check(row.has("ways") and row.has("told"), "%s is told" % value)
	for id: String in EconomyBalance.WAR_TRADITIONS:
		for role: String in EconomyBalance.WAR_TRADITIONS[id]["roles"]:
			_check(EconomyBalance.BATTLE_ROLES.has(role), "%s has known roles" % id)
		for value: String in EconomyBalance.WAR_TRADITIONS[id]["values"]:
			_check(CultureValues.get_category_of(value) != "", "%s has known values: %s" % [id, value])
		for good: String in EconomyBalance.WAR_TRADITIONS[id]["arms"]:
			_check(EconomyBalance.LINE_ARMS.has(good) or good == TownArms.HARNESS, "%s keeps real arms" % id)
	return true

# In how many of 200 days a town with these values, spears and shields holds against five.
func holds(values: Array) -> int:
	var city: City = town(values)
	city.resources["spears"] = 3
	city.resources["shields"] = 3
	call_band(city, 5)
	var won: int = 0
	for day in range(200):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash(day)
		won += 1 if bool(TownBattle.fight(TownBattle.make_band(4), TownBattle.make_defenders(city), 0, "open", rng)["won"]) else 0
	return won

func test_values_tell() -> bool:
	var plain: int = holds([])
	var stout: int = holds(["defenders", "honor_bound", "communal_labor"])
	var soft: int = holds(["peaceable", "pragmatic"])
	print("Held of 200 against four outlaws: plain %d, defenders sworn together %d, peaceable and pragmatic %d" % [plain, stout, soft])
	_check(stout > plain and soft < plain, "values move a fight both ways")
	var temper: Dictionary = WarCulture.get_temper(town(["daring", "surging", "martial", "conquerors"]).households[0], ["home"])
	_check(float(temper["charge"]) <= EconomyBalance.WAR_VALUE_CAP[1], "within the cap")
	_check(WarCulture.get_temper(town().households[0], ["home"]) == WarCulture.make_temper(), "no values, no change")
	return true

func test_conditions() -> bool:
	var city: City = town(["forest", "omen_watchers"])
	var one: Household = city.households[0]
	_check(float(WarCulture.get_temper(one, ["woods"])["volley"]) > 1.0 and float(WarCulture.get_temper(one, ["open"])["grind"]) < 1.0, "forest families are for the woods")
	_check(float(WarCulture.get_temper(one, ["won_last"])["steady"]) > 0.0 and float(WarCulture.get_temper(one, ["lost_last"])["steady"]) < 0.0, "omens cut both ways")
	hold(one, ["defenders"])
	_check(float(WarCulture.get_temper(one, ["home"])["guard"]) > 1.0 and float(WarCulture.get_temper(one, ["away"])["clash"]) < 1.0, "defenders are for home")
	return true

func test_trust() -> bool:
	var city: City = town()
	var three: Array[Household] = city.households.slice(0, 3)
	_check(WarCulture.get_bond(three) == 0.0, "strangers have no bond")
	for household: Household in three:
		for other: Household in three:
			if household != other:
				HouseholdMemory.touch_tie(city, household, other, 2, "test")
	_check(WarCulture.get_bond(three) >= 1.0 and WarCulture.tell(three, ["home"], WarCulture.get_bond(three)).size() == 1, "friends do, and it is told")
	return true

func test_pay() -> bool:
	var city: City = town(["mercenary"])
	give_coin(city)
	city.add_resource(NationCoin.COIN, 2000)
	call_band(city, 3)
	var one: Household = city.get_household_by_id(city.defense.called_household_ids[0])
	var purse: int = NationCoin.get_purse(one)
	var chest: int = TownLedger.get_community(city, NationCoin.COIN)
	_check(not WarCulture.pay(city, city.defense.called_household_ids, 30.0), "no pay unless the town says so")
	city.defense.set_training({"pays": true})
	_check(WarCulture.pay(city, city.defense.called_household_ids, 30.0) and NationCoin.get_purse(one) > purse and TownLedger.get_community(city, NationCoin.COIN) < chest, "pay goes from the chest to the purse")
	var families: Array[Household] = [one]
	_check(WarCulture.get_conditions(city, families, true).has("paid") and WarCulture.get_conditions(city, families, false).has("unpaid"), "and hired hands know it")
	city.defense.resolve_raid()
	_check(bool(city.defense.battle_reports.back()["paid"]), "the report says so")
	return true

func test_bands() -> bool:
	for kind: String in EconomyBalance.BATTLE_BANDS:
		for strength in range(1, EconomyBalance.BANDIT_MAX_STRENGTH + 1):
			_check(TownBattle.count(TownBattle.make_band(strength, kind)) == strength, "%d %s" % [strength, kind])
	var city: City = town()
	var quiet: Dictionary = {}
	var war: Dictionary = {}
	for day in range(300):
		city.nation = {}
		quiet[city.defense.choose_kind(day)] = int(quiet.get(city.defense.choose_kind(day), 0)) + 1
		city.nation = {"event": NationPolicy.WAR}
		war[city.defense.choose_kind(day)] = int(war.get(city.defense.choose_kind(day), 0)) + 1
	city.nation = {}
	_check(quiet.size() >= 3 and int(war["deserters"]) > int(quiet["deserters"]), "several kinds come, and war sends deserters: %s, %s" % [quiet, war])
	return true

func test_paying_off() -> bool:
	var city: City = town(["honor_bound"])
	hold(city.households[1], ["peaceable"])
	for household: Household in city.households:
		household.contentment = 2
	call_band(city, 3, "hungry")
	for household: Household in city.households:
		TownLedger.set_share(household, "food", 0)
	city.resources["food"] = 10
	_check(not city.defense.buy_off() and city.defense.is_band_coming(), "an empty store buys no one off")
	city.resources["food"] = 1000
	var chance: float = city.defense.get_monthly_chance()
	city.defense.set_training({"buy_off": true})
	_check(not city.defense.is_band_coming() and int(city.resources["food"]) == 1000 - 3 * 20 and city.defense.raids == 0, "three hungry folk go for sixty food")
	_check(city.households[0].contentment < 2 and city.households[1].contentment > 2, "the proud are ashamed, the peaceable glad")
	city.resources["food"] = 1000
	_check(city.defense.get_monthly_chance() > chance, "and others hear of it")
	return true

func test_a_name_is_earned() -> bool:
	var city: City = town(["communal_labor", "defenders"])
	city.resources["spears"] = 6
	city.resources["shields"] = 6
	var ids: Array[int] = FightingTradition.get_fighting_ids(city)
	_check(FightingTradition.find(city, TownBattle.assign(city, [], ids)).is_empty(), "green families are known for nothing")
	for household: Household in city.households:
		household.military_proficiency[MilitarySkill.FORMATION] = 0.5
	var shown: Array[String] = FightingTradition.find(city, TownBattle.assign(city, [], ids))
	_check(shown.has("shieldwall"), "drilled neighbours with shields show a shieldwall: %s" % [shown])
	for year in range(3):
		_check(FightingTradition.get_id(city) == "", "not yet named in year %d" % year)
		FightingTradition.review(city, ["shieldwall"], true)
	_check(FightingTradition.get_id(city) == "shieldwall" and FightingTradition.get_spares(city, "shields") > 0, "three years name it, and the town keeps shields")
	FightingTradition.review(city, [], false)
	_check(int(city.defense.tradition["points"]["shieldwall"]) == 3, "one odd fight takes nothing away")
	for _year in range(3):
		FightingTradition.review(city, [], true)
	_check(FightingTradition.get_id(city) == "", "three years without forget it")
	return true

func test_the_pages() -> bool:
	var city: City = town(["honor_bound"])
	city.influence.enabled = true
	give_coin(city)
	call_band(city, 3, "deserters")
	FightingTradition.name_way(city, "oath")
	var pages: String = str(SidebarCommunityPage.build({"city": city})) + str(SidebarOverviewPage.build({"city": city}))
	for words: String in ["How this town fights", "the Oathkept", "Pay those who serve", "Deserters from a war"]:
		_check(pages.contains(words), "the pages say: " + words)
	city.defense.resolve_raid()
	_check("\n".join(TownBattle.get_lines(city.defense.battle_reports.back())).contains("would not give ground"), "the report tells how they fought")
	return true

func test_saves() -> bool:
	var city: City = town(["communal_labor", "martial"])
	give_coin(city)
	city.resources["spears"] = 3
	city.defense.set_training({"pays": true, "musters": true})
	FightingTradition.review(city, ["shieldwall"], true)
	call_band(city, 4, "deserters")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for _day in range(100):
		for one: City in [city, restored]:
			one.tick()
	_check(city.defense.raids == 1, "the band came after the save")
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
	var data: Dictionary = GameState.capture_city(town())
	for key: String in ["pays", "raid_kind", "tribute_day", "tradition"]:
		(data["defense"] as Dictionary).erase(key)
	var older: City = GameState.restore_city(data)
	_check(older.defense.tribute_day == -1 and FightingTradition.get_id(older) == "", "an older save has no tradition")
	return true
