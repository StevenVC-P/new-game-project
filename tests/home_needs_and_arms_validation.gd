extends SceneTree

# What homes need, need by need (HomeNeeds), and arms, armour and engines (TownArms), with the product
# lines on; off, neither changes anything.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_every_home_good_answers_one_need", "test_needs_are_separate", "test_things_wear_out", "test_own_then_common_then_bought", "test_the_poor_go_without", "test_off_is_the_old_heap", "test_arms_strengthen_the_guard", "test_the_best_is_carried", "test_fights_cost_arms", "test_a_town_makes_what_it_lacks", "test_war_sells_arms", "test_the_page"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Home needs and arms validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Home needs and arms validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(lines: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	if lines:
		ProductLines.turn_on(city)
	for need: String in HomeNeeds.get_needs():
		for good: String in EconomyBalance.HOME_NEED_GOODS[need]:
			city.resources[good] = 0
	for good: String in EconomyBalance.LINE_ARMS:
		city.resources[good] = 0
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
		household.stores_share = {}
	return city

func private_town() -> City:
	var city: City = town()
	TownCompact.set_preset(city, "private")
	for household: Household in city.households:
		household.stores_share = {}
	return city

func test_every_home_good_answers_one_need() -> bool:
	var seen: Dictionary = {}
	for need: String in HomeNeeds.get_needs():
		_check(HomeNeeds.NAMES.has(need), "%s has a name" % need)
		for good: String in EconomyBalance.HOME_NEED_GOODS[need]:
			_check(not seen.has(good), "%s answers one need" % good)
			seen[good] = true
	for good: String in GoodsNeedBucketHelper.get_current_goods_for_need_bucket(GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS):
		_check(seen.has(good), "%s answers a need" % good)
	return true

func test_needs_are_separate() -> bool:
	var city: City = town()
	var homes: int = city.households.size()
	city.resources["candles"] = 100
	var result: Dictionary = HomeNeeds.resolve_day(city)
	var counts: Dictionary = HomeNeeds.count(city)
	_check(int(counts["light"]) == homes and int(counts["washing"]) == 0 and int(counts["table"]) == 0, "candles light homes and do nothing else: %s" % counts)
	_check(int(city.resources["candles"]) == 100 - homes, "one a home")
	_check(result["status"] == "met" and HomeNeeds.is_furnished(city, city.households[0]), "and count as household goods")
	HomeNeeds.resolve_day(city)
	_check(int(city.resources["candles"]) == 100 - homes, "not another while it lasts")
	return true

func test_things_wear_out() -> bool:
	var city: City = town()
	var homes: int = city.households.size()
	city.resources["candles"] = homes
	HomeNeeds.resolve_day(city)
	city.construction.day += int(EconomyBalance.HOME_NEED_GOODS["light"]["candles"]) - 1
	_check(HomeNeeds.has(city, city.households[0], "light"), "a candle lasts its days")
	city.construction.day += 1
	_check(HomeNeeds.resolve_day(city)["status"] == "unmet", "then the home is dark")
	return true

func test_own_then_common_then_bought() -> bool:
	var city: City = private_town()
	var maker: Household = city.households[0]
	var buyer: Household = city.households[1]
	TownLedger.credit(city, maker, "soap", 3, "made")
	city.add_resource("soap", 1, "made")
	HomeNeeds.take(city, maker, "washing", EconomyBalance.HOME_NEED_GOODS["washing"].keys())
	_check(TownLedger.get_share(maker, "soap") == 2 and TownLedger.get_community(city, "soap") == 1, "its own first")
	HomeNeeds.take(city, buyer, "washing", EconomyBalance.HOME_NEED_GOODS["washing"].keys())
	_check(TownLedger.get_community(city, "soap") == 0 and TownLedger.get_share(maker, "soap") == 2, "then the community's")
	city.resources["food"] = 0
	TownLedger.credit(city, buyer, "food", 4000, "made")
	_check(HomeNeeds.take(city, buyer, "washing", EconomyBalance.HOME_NEED_GOODS["washing"].keys()) == "soap" and TownLedger.get_share(maker, "soap") == 1 and TownLedger.get_share(maker, "food") > 0, "then a neighbour's, paid for")
	_check(HomeNeeds.take(city, buyer, "washing", EconomyBalance.HOME_NEED_GOODS["washing"].keys()) == "", "but never the last one of its maker's own home")
	return true

func test_the_poor_go_without() -> bool:
	var city: City = private_town()
	city.resources["food"] = 0
	TownLedger.credit(city, city.households[0], "wine", 5, "made")
	_check(HomeNeeds.take(city, city.households[1], "treats", EconomyBalance.HOME_NEED_GOODS["treats"].keys()) == "" and TownLedger.get_share(city.households[0], "wine") == 5, "a family with nothing to spare buys no wine")
	return true

func test_off_is_the_old_heap() -> bool:
	var city: City = town(false)
	_check(not HomeNeeds.is_on(city), "needs are one heap without the lines")
	city.resources["weapons"] = 50
	_check(TownArms.get_guard(city) == 0, "and arms add nothing")
	return true

func call_up(city: City) -> void:
	city.defense.raid_day = city.construction.day + 5
	city.defense.raid_strength = 5
	city.defense.call_militia()

func test_arms_strengthen_the_guard() -> bool:
	var city: City = town()
	call_up(city)
	var bare: int = city.defense.get_guard()
	_check(bare > 0 and TownArms.get_guard(city) == 0, "the militia guards bare-handed")
	city.resources["spears"] = 10
	city.resources["shields"] = 10
	var plain: int = city.defense.get_guard()
	_check(plain > bare, "better with spears and shields")
	for good: String in ["weapons", "plate_armour", "helmets"]:
		city.resources[good] = 10
	_check(city.defense.get_guard() > plain, "better still in steel")
	var armed: int = city.defense.get_guard()
	city.resources["bows"] = 10
	_check(city.defense.get_guard() == armed, "bows are nothing without arrows")
	city.resources["arrows"] = 100
	_check(city.defense.get_guard() > armed, "and something with them")
	city.resources["catapults"] = 10
	city.resources["rams"] = 10
	_check(not TownArms.get_carried_now(city).has("catapults"), "engines for sieges defend nothing")
	return true

func test_the_best_is_carried() -> bool:
	var city: City = town()
	city.resources["mail"] = 1
	city.resources["padded_armour"] = 9
	var carried: Dictionary = TownArms.get_carried(city, 3, 0)
	_check(int(carried["mail"]) == 1 and int(carried["padded_armour"]) == 2, "one wears the mail and the rest what is left: %s" % carried)
	city.resources["ballistas"] = 3
	_check(not TownArms.get_carried(city, 3, 0).has("ballistas") and int(TownArms.get_carried(city, 3, 1)["ballistas"]) == 1, "a watch post mans one engine")
	return true

func test_fights_cost_arms() -> bool:
	var city: City = town()
	for good: String in ["weapons", "bows", "shields"]:
		city.resources[good] = 10
	city.resources["arrows"] = 400
	var fights: int = 6
	for fight in range(fights):
		call_up(city)
		city.defense.resolve_raid()
	_check(int(city.resources["arrows"]) == 400 - fights * 3 * EconomyBalance.ARMS_ARROWS_A_FIGHT, "arrows are shot")
	_check(int(city.resources["shields"]) < 10 and int(city.resources["shields"]) >= 5, "some shields break: %d left" % int(city.resources["shields"]))
	return true

func test_a_town_makes_what_it_lacks() -> bool:
	var city: City = town()
	city.trade._link = TownTrade.LINK_NONE
	city.trade._link_version = city.construction.roads_version
	_check(TownArms.get_wanted(city, "shields") == 0 and ProductLines.get_good_fill(city, "shields") >= 1.0, "a town no band can reach makes no arms")
	city.trade._link = TownTrade.LINK_ROAD
	var defenders: int = TownArms.get_defenders(city)
	_check(defenders > 0 and TownArms.get_wanted(city, "shields") == defenders and ProductLines.get_good_fill(city, "shields") == 0.0, "one on the road wants a shield for each defender")
	city.resources["plate_armour"] = defenders
	_check(TownArms.get_wanted(city, "padded_armour") == 0, "and nothing worse than they have")
	return true

func test_war_sells_arms() -> bool:
	var city: City = town()
	city.trade._link = TownTrade.LINK_NONE
	city.trade._link_version = city.construction.roads_version
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	NationCoin.join(city, 1, kingdom)
	_check(TownArms.get_wanted(city, "catapults") == 0, "in peace nobody builds catapults")
	city.nation["event"] = NationPolicy.WAR
	_check(TownArms.get_wanted(city, "catapults") > 0 and TownArms.get_wanted(city, "spears") > 0, "in war there are buyers")
	var war: Dictionary = NationPolicy.decide(NationPolicy.TRADING, NationPolicy.WAR)
	_check(NationPolicy.get_eagerness(war, "mail") > 1.0 and NationPolicy.get_eagerness(war, "wool") == 1.0, "who pay more for arms")
	return true

func test_the_page() -> bool:
	var city: City = town()
	city.resources["weapons"] = 2
	city.resources["candles"] = 50
	HomeNeeds.resolve_day(city)
	call_up(city)
	var text: String = str(SidebarOverviewPage.get_homes(city)) + str(SidebarOverviewPage.get_attention(city))
	_check(text.contains("Those on guard carry 2 swords"), "and what the militia carries")
	_check(text.contains("What homes have") and text.contains("Light after dark: %d of %d homes" % [city.households.size(), city.households.size()]), "the page shows each need")
	_check(TownArms.list(TownArms.get_held(city)) == "2 swords", "and names arms plainly: %s" % TownArms.list(TownArms.get_held(city)))
	return true
