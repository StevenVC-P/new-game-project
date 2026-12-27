extends SceneTree

# The player's own mint and the trust people put in its coin (NationMint; docs/COINS_AND_NATIONS.md, Your own mint):
# striking from the community's metal, light coin passing for whole until it is found out, belief, calling it in,
# other towns, a crown's coin untouched, the page, saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0
var world: WorldMapData = null

func _init() -> void:
	world = FixedWorldDefinition.build()
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_under_a_crown", "test_striking", "test_light_coin", "test_beliefs", "test_calling_in", "test_two_towns", "test_the_page", "test_a_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Nation mint validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Nation mint validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(values: Array = [], own: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.ties = []
		for value: String in values:
			var category: String = CultureValues.get_category_of(value)
			household.values[category] = household.values.get(category, []) + [value]
	var region: WorldMapData.Region = world.find_region_by_name("Tarrow Plain")
	NationCoin.join(city, world.world_seed, world.get_kingdom(region.owner_kingdom_id))
	NationTrade.meet_towns(city, world, region.centroid)
	city.nation["policy"]["weight"] = "full"
	if own:
		OwnNation.take_office(city, {})
		city.nation["metal"] = "copper"
		city.defense.front["seat"] = true
	CoinMarket.read_coin(city, {})
	return city

func give_metal(city: City, amount: int) -> void:
	city.add_resource("copper", amount, "found")

func months(city: City, count: int) -> void:
	for month in range(count):
		CoinMarket.read_coin(city, {})
		NationMint.advance_month(city)

func test_under_a_crown() -> bool:
	var city: City = town(["old_ways"], false)
	_check(NationMint.get_trust(city) == 1.0 and city.households.all(func(household: Household) -> bool: return NationMint.get_faith(city, household) == 1.0), "a crown's coin is never in doubt here")
	city.nation["policy"]["weight"] = "light"
	_check(is_equal_approx(NationPolicy.get_weight(city), EconomyBalance.NATION_LIGHT_COIN), "and its weight is its law's")
	return true

func test_striking() -> bool:
	var city: City = town()
	var coins: int = int(city.resources[NationCoin.COIN])
	months(city, 1)
	_check(int(city.resources[NationCoin.COIN]) == coins and int(city.nation["coinage"]["struck"]) == 0, "no metal, no coin")
	give_metal(city, 200)
	var held: int = int(city.resources["copper"])
	months(city, 1)
	var spent: int = held - int(city.resources["copper"])
	_check(spent > 0 and int(city.resources[NationCoin.COIN]) == coins + spent * EconomyBalance.COINS_PER_METAL, "coin is struck from the community's metal: %d from %d" % [int(city.resources[NationCoin.COIN]) - coins, spent])
	_check(city.settlement.recorded.has("coin_first"), "and the first is remembered")
	city.nation["policy"]["mint"] = "plentiful"
	_check(NationMint.get_metal_to_strike(city) > spent, "a law of much coin strikes more")
	city.nation["policy"]["mint"] = "steady"
	months(city, 30)
	_check(NationMint.get_trust(city) > 0.95, "whole coin wins its trust in a few years: %.2f" % NationMint.get_trust(city))
	return true

func test_light_coin() -> bool:
	var whole: City = town()
	var light: City = town()
	for city: City in [whole, light]:
		give_metal(city, 400)
		city.nation["coinage"]["trust"] = 1.0
		city.nation["policy"]["mint"] = "plentiful"
	light.nation["policy"]["weight"] = "light"
	var worth: float = NationCoin.get_metal_worth(light)
	months(whole, 1)
	months(light, 1)
	_check(float(light.nation["coinage"]["struck"]) / float(light.nation["coinage"]["metal"]) > 1.3 * float(whole.nation["coinage"]["struck"]) / float(whole.nation["coinage"]["metal"]), "light coin makes a third more of the same metal")
	_check(NationCoin.get_metal_worth(light) > worth * 0.98, "and passes for whole at first")
	_check(NationPolicy.get_weight(light) < 1.0, "though not by its metal")
	give_metal(light, 4000)
	months(light, 36)
	_check(NationMint.get_trust(light) < 0.6 and NationMint.get_trust(whole) >= 0.95, "until people find out: %.2f" % NationMint.get_trust(light))
	_check(NationCoin.get_metal_worth(light) < worth * 0.95, "and then it buys less")
	return true

func test_beliefs() -> bool:
	var doubting: City = town(["hard_money"])
	var trusting: City = town(["lawful"])
	for city: City in [doubting, trusting]:
		city.nation["coinage"]["light"] = 1.0
		city.nation["coinage"]["trust"] = 0.9
	months(doubting, 6)
	months(trusting, 6)
	_check(NationMint.get_trust(doubting) < NationMint.get_trust(trusting) - 0.05, "families who weigh their coin find out sooner: %.2f, %.2f" % [NationMint.get_trust(doubting), NationMint.get_trust(trusting)])
	doubting.nation["coinage"]["trust"] = NationMint.get_trust(trusting)
	_check(NationMint.get_faith(doubting, doubting.households[0]) < NationMint.get_faith(trusting, trusting.households[0]), "and want it less at the same trust")
	return true

func test_calling_in() -> bool:
	var city: City = town(["hard_money"])
	city.nation["coinage"]["light"] = 0.8
	city.nation["coinage"]["trust"] = 0.4
	city.nation["policy"]["weight"] = "light"
	give_metal(city, 5000)
	_check(not NationMint.recall(city), "not while the law asks for light coin")
	city.nation["policy"]["weight"] = "full"
	var cost: int = NationMint.get_recall_metal(city)
	var held: int = int(city.resources["copper"])
	OwnNation.answer(city, {"recall": true})
	_check(cost > 0 and int(city.resources["copper"]) == held - cost and NationMint.get_weight(city) == 1.0, "it takes the metal the coins lacked: %d" % cost)
	_check(NationMint.get_trust(city) > 0.5, "and wins some trust back")
	_check(not NationMint.recall(city), "once")
	return true

func test_two_towns() -> bool:
	var seat: City = town()
	seat.defense.front["own"] = {}
	var other: City = town()
	seat.nation["coinage"]["trust"] = 0.3
	OwnNation.share_laws([{"city": seat}, {"city": other}] as Array[Dictionary])
	_check(NationMint.get_trust(other) == 0.3 and int(seat.nation["coinage"]["elsewhere"]) == int(other.resources[NationCoin.COIN]), "one coin and one trust for the whole nation")
	give_metal(other, 200)
	var held: int = int(other.resources["copper"])
	NationMint.advance_month(other)
	_check(int(other.resources["copper"]) == held, "struck only at the seat")
	return true

func test_the_page() -> bool:
	var city: City = town()
	_check(str(SidebarTradeCards.build({"city": city})).contains("The mint stands idle"), "an idle mint says why")
	give_metal(city, 200)
	city.nation["coinage"]["light"] = 0.5
	var page: String = str(SidebarTradeCards.build({"city": city}))
	_check(page.contains("The next striking takes") and page.contains("Call the light coin in"), "and a working one what it will do")
	_check(not str(SidebarTradeCards.build({"city": town([], false)})).contains("The mint"), "a crown's mint isn't yours")
	return true

func test_a_save() -> bool:
	var city: City = town()
	give_metal(city, 200)
	city.nation["policy"]["weight"] = "light"
	months(city, 3)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for day in range(60):
		for one: City in [city, restored]:
			one.tick()
			if day % 30 == 29:
				one.advance_household_lifecycle_month(0)
	_check(restored.nation == city.nation and int(city.nation["coinage"]["struck"]) > 0, "a mint goes on the same after a save")
	var old: City = town()
	old.nation.erase(NationMint.KEY)
	_check(NationMint.get_trust(old) == EconomyBalance.MINT_TRUST_AT_FIRST and str(SidebarTradeCards.build({"city": old})).contains("The mint"), "a nation saved before mints gets one")
	return true
