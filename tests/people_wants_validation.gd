extends SceneTree

# What a far town's people will pay for a good (PeopleWants; docs/FAMILY_TO_WORLD.md, FW5): every value and good it names is
# a real one; a town's feelings change its price and the page says why; they follow who lives there; and a save keeps them.
# With "--worlds=556,557" it also measures how far the same load differs from town to town, with the rule and without.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
		failures += 1

func run() -> void:
	check_table()
	var world: WorldMapData = WorldGenerator.build(61)
	check_town(world)
	var measured: Array = [61]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--worlds="):
			measured = Array(arg.trim_prefix("--worlds=").split(",")).map(func(one: String) -> int: return int(one))
	for on: bool in [false, true]:
		var found: Dictionary = {"towns": 0, "told": 0, "peoples": 0, "homes": 0, "spread": [], "best": {}}
		for seed_value: int in measured:
			measure(world if seed_value == 61 else WorldGenerator.build(seed_value), on, found)
		found["spread"].sort()
		var leading: int = found["best"].values().max()
		print("[WANTS] %s: %d towns known from %d homes, %.1f peoples to a home; a load's dearest town pays %.2f times its cheapest (middle good); the commonest best good leads in %d%% of towns; a reason to read in %d%%" % ["with" if on else "without", found["towns"], found["homes"], float(found["peoples"]) / float(found["homes"]), found["spread"][found["spread"].size() / 2], roundi(100.0 * leading / float(found["towns"])), roundi(100.0 * float(found["told"]) / float(found["towns"]))])
	print("people_wants_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

func check_table() -> void:
	var wrong: Array[String] = []
	for value: String in PeopleWants.WANTS:
		var wants: Dictionary = PeopleWants.WANTS[value]
		if CultureValues.get_category_of(value) == "" or str(wants.get(PeopleWants.WHY, "")) == "":
			wrong.append(value)
		for good: String in (wants[PeopleWants.LIKES] as Array) + (wants.get(PeopleWants.SPURNS, []) as Array):
			if not EconomyBalance.VALUE_IN_GRAIN.has(good) and not EconomyBalance.LINE_VALUE_IN_GRAIN.has(good):
				wrong.append(good)
			if (wants[PeopleWants.LIKES] as Array).has(good) and (wants.get(PeopleWants.SPURNS, []) as Array).has(good):
				wrong.append("%s both ways" % good)
	check(wrong.is_empty(), "every value and good is a real one %s" % [wrong])

func make_town(world: WorldMapData, home: WorldMapData.Settlement, on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	WholeWorld.turn_on(city)
	if not on:
		city.set_meta("no_" + PeopleWants.PART, true)
	NationCoin.join(city, world.world_seed, world.get_kingdom(home.kingdom_id))
	NationTrade.meet_towns(city, world, home.position)
	return city

func check_town(world: WorldMapData) -> void:
	var home: WorldMapData.Settlement = find_homes(world)[0]
	var city: City = make_town(world, home)
	var town: Dictionary = NationTrade.get_towns(city)[0]
	check(not (town.get("asks", {}) as Dictionary).is_empty(), "a known town's people care for something: %s" % [town.get("asks", {})])
	print("  " + " / ".join(PeopleWants.get_lines(city, town)))
	town["asks"] = {}
	var plain: float = NationTrade.get_price(city, town, "candles")
	check(PeopleWants.describe(city, town, "candles") == "" and PeopleWants.get_lines(city, town).is_empty(), "nothing is said of a town with no such feelings")
	town["asks"] = {"devout": 1.0}
	var dear: float = NationTrade.get_price(city, town, "candles")
	check(is_equal_approx(dear, plain * (1.0 + EconomyBalance.WANTS_LIKED)), "a devout town pays more for candles: %.2f against %.2f" % [dear, plain])
	print("  " + PeopleWants.describe(city, town, "candles"))
	check(PeopleWants.describe(city, town, "candles").contains("more for candles"), "and the page says why")
	town["asks"] = {"peaceable": 1.0, "martial": 0.2}
	check(PeopleWants.describe(city, town, "weapons").contains("less for") and PeopleWants.describe(city, town, "weapons").contains(PeopleWants.WANTS["peaceable"][PeopleWants.WHY]), "the stronger feeling is the reason given: %s" % PeopleWants.describe(city, town, "weapons"))
	town["asks"] = {"devout": 1.0, "festive": 1.0, "lavish": 1.0}
	check(PeopleWants.get_factor(city, town, "honey") <= EconomyBalance.WANTS_MOST, "feelings stop somewhere")
	# Who lives there now decides, not who did.
	var peoples: Array = WorldPeoples.get_all(world)
	PeopleWants.hear(city, world, town, {0: 1.0})
	var first: Dictionary = town["asks"].duplicate()
	PeopleWants.hear(city, world, town, {1: 1.0})
	check(peoples.size() > 1 and first != town["asks"], "another people there, other wants")
	PeopleWants.hear(city, world, town, {0: 0.5, 1: 0.5})
	check(town["asks"] != first, "a mixed town feels less of each: %s" % [town["asks"]])
	var kept: Dictionary = str_to_var(var_to_str(town))
	check(is_equal_approx(NationTrade.get_price(city, kept, "candles"), NationTrade.get_price(city, town, "candles")), "a save keeps it")
	city.set_meta("no_" + PeopleWants.PART, true)
	check(PeopleWants.get_factor(city, town, "candles") == 1.0 and PeopleWants.get_lines(city, town).is_empty(), "a comparison can turn it off")

# Crowned settlements to start from, spread over the list.
func find_homes(world: WorldMapData) -> Array[WorldMapData.Settlement]:
	var crowned: Array[WorldMapData.Settlement] = world.settlements.filter(func(one: WorldMapData.Settlement) -> bool: return one.kingdom_id >= 0)
	var homes: Array[WorldMapData.Settlement] = []
	for step: int in mini(5, crowned.size()):
		homes.append(crowned[crowned.size() * step / 5])
	return homes

func measure(world: WorldMapData, on: bool, found: Dictionary) -> void:
	for home: WorldMapData.Settlement in find_homes(world):
		var city: City = make_town(world, home, on)
		var towns: Array = NationTrade.get_towns(city)
		if towns.size() < 2:
			continue
		found["homes"] += 1
		var peoples: Dictionary = {}
		var rates: Dictionary = {}
		for town: Dictionary in towns:
			var settlement: WorldMapData.Settlement = world.get_settlement(int(town["id"]))
			peoples[WorldPeoples.get_of_region(world, settlement.region_id)] = true
			found["towns"] += 1
			var best: String = ""
			for good: String in NationTrade.get_goods(city):
				if good == "food":
					continue
				var rate: float = NationTrade.get_price(city, town, good) / NationTrade.get_worth(city, good)
				(rates.get_or_add(good, []) as Array).append(rate)
				if best == "" or rate > rates[best][-1]:
					best = good
			found["best"][best] = int(found["best"].get(best, 0)) + 1
			if PeopleWants.get_lines(city, town).size() > 1:
				found["told"] += 1
		found["peoples"] += peoples.size()
		for good: String in rates:
			(found["spread"] as Array).append(float(rates[good].max()) / float(rates[good].min()))
