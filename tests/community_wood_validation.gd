extends SceneTree

# The community buys wood (WOOD1; docs/sprint/briefs/TOOLR_tool_reserve.md, "WOOD1"), behind the city
# meta "community_buys_wood", off by default. On market day, after the families' market, the community
# buys from families' spare wood (beyond their own keeps) what it lacks of the hearths' reserve plus a
# month of the hearths it warms and of its working toolmakers' wood, at the market's price, paid from
# its food beyond the table's reserve. Goods stay in the store; only whose they are changes. With the
# meta off, TOOLR's 240-day reference town plays exactly as before (field for field).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const META: String = "community_buys_wood"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_want()
	test_the_community_buys()
	test_limits()
	test_the_toolmaker_works()
	test_off_is_unchanged()
	if failure_count > 0:
		push_error("Community wood validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Community wood validation passed.")
	quit()

# A shared-compact town in winter (the test town's first day) with no wood, the community's food
# given, a toolmaker (family 0) and a woodcutting family (1) holding `cut` wood of its own.
func town(on: bool, food: int = 5000, cut: int = 500) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = 0
	city.resources["tools"] = 0
	city.resources["food"] = food
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.households[0])
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), city.households[1])
	TownLedger.credit(city, city.households[1], "wood", cut, "made")
	if on:
		city.set_meta(META, true)
	return city

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func toolmaker_month() -> int:
	return int(ceil(EconomyBalance.TOOLMAKER_TOOLS_PER_DAY * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL * EconomyBalance.COMMUNITY_WOOD_DAYS)))

func test_the_want() -> void:
	var city: City = town(true)
	_check(city.get_season_index() == 3 and TownFuel.get_reserve(city, "wood") > 0, "the test town starts in winter, with a hearths' reserve")
	var want: int = TownMarket.get_community_wood_want(city)
	var season: int = city.get_season_index()
	var hearths: float = 0.0
	for household: Household in city.households:
		var own: float = maxf(0.0, float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed)
		hearths += maxf(0.0, TownFuel.get_household_need(city, household, season) * EconomyBalance.COMMUNITY_WOOD_DAYS - own)
	var expected: int = TownFuel.get_reserve(city, "wood") + int(ceil(hearths + float(toolmaker_month())))
	_check(want == expected, "the community wants the hearths' reserve, a month of the hearths it warms and of its toolmaker: %d, expected %d" % [want, expected])
	FamilyInitiative.get_holding(city, city.households[0]).unassign_worker()
	_check(TownMarket.get_community_wood_want(city) == want - toolmaker_month(), "an idle toolmaker needs no wood bought")
	city.add_resource("wood", 40, "made")
	_check(TownMarket.get_community_wood_want(city) == want - toolmaker_month() - 40, "what the community holds counts against it")
	# The woodcutting family's own wood warms its own hearth: its hearth is not the community's to buy for.
	var woodless: City = town(true, 5000, 0)
	_check(TownMarket.get_community_wood_want(woodless) > want, "a family with no wood of its own adds its hearth's month")

func test_the_community_buys() -> void:
	var city: City = town(true)
	var cutter: Household = city.households[1]
	var want: int = TownMarket.get_community_wood_want(city)
	var offer: int = int(TownMarket.get_offers(city, cutter).get("wood", 0))
	var stock: Dictionary = city.resources.duplicate()
	var cutter_food: int = TownLedger.get_share(cutter, "food")
	TownMarket.hold(city)
	# The price the families' market just set (from the town's wants and offers, whoever could pay).
	var price: float = TownMarket.get_price(city, "wood")
	var bought: int = 500 - TownLedger.get_share(cutter, "wood")
	_check(bought == mini(want, offer) and bought > 0, "the community buys what it wants of the woodcutter's spare wood: %d (want %d, offered %d)" % [bought, want, offer])
	_check(TownLedger.get_community(city, "wood") == bought, "and the wood is the community's")
	_check(TownLedger.get_share(cutter, "food") - cutter_food == int(round(float(bought) * price)), "the woodcutter is paid at the market's price in the community's food")
	_check(int(city.resources["wood"]) == int(stock["wood"]) and int(city.resources["food"]) == int(stock["food"]), "goods stay in the store; only whose they are changes")
	_check(TownLedger.get_share(cutter, "wood") >= TownMarket.get_keep(city, cutter, "wood"), "the woodcutter keeps its own winter's wood")
	var off: City = town(false)
	TownMarket.hold(off)
	_check(TownLedger.get_share(off.households[1], "wood") == 500 and TownLedger.get_community(off, "wood") == 0, "off: no family can pay, so the wood stays the woodcutter's, as before")

func test_limits() -> void:
	# Food: only what lies beyond the table's reserve pays.
	var poor: City = town(true, 0)
	var spare: int = 40
	poor.resources["food"] = TownCommons.get_reserve(poor) + TownLedger.get_shares_total(poor, "food") + spare
	TownMarket.hold(poor)
	var price: float = TownMarket.get_price(poor, "wood")
	_check(TownLedger.get_community(poor, "wood") == int(floor(float(spare) / price)), "the community buys only what its food beyond the table's reserve pays for (%d)" % TownLedger.get_community(poor, "wood"))
	var bare: City = town(true, 0)
	bare.resources["food"] = TownCommons.get_reserve(bare) + TownLedger.get_shares_total(bare, "food")
	TownMarket.hold(bare)
	_check(TownLedger.get_community(bare, "wood") == 0, "with nothing beyond the table's reserve it buys nothing")
	# Offers: a woodcutter holding no more than its keep sells nothing.
	var kept: City = town(true, 5000, 0)
	TownLedger.credit(kept, kept.households[1], "wood", TownMarket.get_keep(kept, kept.households[1], "wood"), "made")
	TownMarket.hold(kept)
	_check(TownLedger.get_community(kept, "wood") == 0, "families sell only their wood beyond their own keep")
	# A pooled town has no market.
	var pooled: City = ConstructionTest.make_city()
	pooled.set_meta(META, true)
	TownMarket.hold(pooled)
	_check(pooled.market_traded.is_empty(), "a pooled town holds no market")

func test_the_toolmaker_works() -> void:
	for on: bool in [false, true]:
		var city: City = town(on)
		var toolmaker: Building = FamilyInitiative.get_holding(city, city.households[0])
		TownMarket.hold(city)
		var made: int = city.apply_input_output_production("tools", 1, {"wood": EconomyBalance.TOOLMAKER_WOOD_PER_TOOL}, toolmaker)
		_check(made == (1 if on else 0), "%s: the toolmaker %s in winter (made %d)" % ["on" if on else "off", "works with the community's bought wood" if on else "stands idle for wood, as before", made])

func test_off_is_unchanged() -> void:
	var off: City = Reference.make()
	Reference.play(off)
	var md5: String = Reference.fingerprint(off)
	_check(md5 == Reference.REFERENCE_MD5, "with the meta off TOOLR's reference town plays exactly as before: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	var on: City = Reference.make()
	on.set_meta(META, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "with it on the same town plays differently, so the reference meets what WOOD1 changes")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
