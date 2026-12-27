extends SceneTree

# Who owns the workshops (TownTenure): the record, rent and the partners' part, mending, heirs, sales in good times and
# hungry ones, partnerships and how they break, the town's way and its limit, and a bare City with none of it.

var failure_count: int = 0

func _init() -> void:
	test_off()
	test_first_owners()
	test_dues()
	test_mending()
	test_heirs()
	test_sales()
	test_limit()
	test_partners()
	test_way()
	test_choice()
	if failure_count > 0:
		push_error("Town tenure validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town tenure validation passed.")
	quit()

func make_town() -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "shared")
	TownTenure.turn_on(city)
	for household: Household in city.households:
		household.value_strengths = {}
		household.values = {}
		household.short_days_this_month = 0
		TownLedger.set_share(household, "food", 0)
	return city

func add_shop(city: City, worker: Household, funded_by: int = TownLedger.COMMUNITY) -> Building:
	var type: String = BuildingTiers.get_upgrade_type(BuildingTiers.get_hand_work_type(Building.BUILDING_TOOLMAKER))
	var shop: Building = Building.new(-1, type, Vector2i(10 + city.buildings.size() * 3, 10), Vector2i(2, 2))
	shop.funded = {"wood": {funded_by: 20}}
	city.add_building(shop, null)
	shop.assigned_household_id = worker.id if worker != null else -1
	return shop

func give_food(household: Household, amount: int) -> void:
	TownLedger.set_share(household, "food", amount)

func test_off() -> void:
	var bare: City = City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	TownTenure.advance_month(bare)
	_check(bare.tenure.is_empty() and TownTenure.get_blocks(bare).is_empty() and TownTenure.get_cards(bare).is_empty(), "a bare city has no owners on record")

func test_first_owners() -> void:
	var city: City = make_town()
	var shop: Building = add_shop(city, city.households[0])
	var paid: Building = add_shop(city, city.households[1], city.households[2].id)
	_check(TownTenure.is_workshop(shop), "a toolmaker's shop is a workshop")
	TownTenure.advance_month(city)
	_check(TownTenure.get_owners(city, shop) == [city.households[0].id], "the family that works a new workshop has it")
	_check(TownTenure.get_owners(city, paid) == [city.households[2].id] and TownTenure.get_landlord(city, paid) == city.households[2], "one a family paid for is that family's, whoever works it")
	var town: City = make_town()
	town.tenure["way"] = TownTenure.TOWN
	var common: Building = add_shop(town, town.households[0])
	var own: Building = add_shop(town, town.households[1], town.households[1].id)
	TownTenure.advance_month(town)
	_check(TownTenure.get_owners(town, common).is_empty() and TownTenure.get_owners(town, own) == [town.households[1].id], "where the town holds them, what it paid for is the town's and what a family paid for is not")

func test_dues() -> void:
	var city: City = make_town()
	var worker: Household = city.households[0]
	var landlord: Household = city.households[1]
	var shop: Building = add_shop(city, worker)
	TownTenure.advance_month(city)
	_check(TownTenure.take_dues(city, shop, worker, "tools", 10) == 0, "a family in its own workshop owes nothing")
	city.tenure["holds"][shop.id]["owners"] = [landlord.id]
	var held: int = int(city.resources["tools"])
	var community: int = TownLedger.get_community(city, "tools")
	for i: int in range(100):
		TownCompact.deliver_output(city, shop, "tools", 1, {})
	var rent: int = TownLedger.get_share(landlord, "tools")
	var kept: int = TownLedger.get_share(worker, "tools")
	_check(int(city.resources["tools"]) == held + 100, "rent makes and loses nothing")
	_check(absi(rent - roundi((rent + kept) * EconomyBalance.TENURE_RENT)) <= 1 and rent > 0, "the landlord has its part of the family's own: %d of %d" % [rent, rent + kept])
	_check(absi(TownLedger.get_community(city, "tools") - community - 60) <= 1, "the community's part is what it was")
	city.tenure["holds"][shop.id]["owners"] = []
	community = TownLedger.get_community(city, "tools")
	for i: int in range(100):
		TownCompact.deliver_output(city, shop, "tools", 1, {})
	_check(TownLedger.get_community(city, "tools") - community > 62, "the town takes a part in a workshop of its own")

func test_mending() -> void:
	var city: City = make_town()
	var shop: Building = add_shop(city, city.households[0])
	TownTenure.advance_month(city)
	city.tenure["holds"][shop.id]["owners"] = [city.households[1].id]
	_check(city.get_upkeep_payer(shop) == city.households[1], "the landlord mends what it lets")
	city.tenure["holds"][shop.id]["owners"] = []
	_check(city.get_upkeep_payer(shop) == null, "the community mends the town's")

func test_heirs() -> void:
	var city: City = make_town()
	var shop: Building = add_shop(city, city.households[0])
	TownTenure.advance_month(city)
	var old: Household = city.households[0]
	var child: Household = city.households[3]
	child.parent_household_id = old.id
	shop.assigned_household_id = city.households[2].id
	city.households.erase(old)
	TownTenure.advance_month(city)
	_check(TownTenure.get_owners(city, shop) == [child.id], "a workshop passes to a child's family")
	city.households.erase(child)
	TownTenure.advance_month(city)
	_check(TownTenure.get_owners(city, shop).is_empty(), "with no heir and no buyer it is the town's")

func test_sales() -> void:
	var city: City = make_town()
	var owner: Household = city.households[0]
	var rich: Household = city.households[1]
	var shop: Building = add_shop(city, owner)
	TownTenure.advance_month(city)
	city.resources["food"] = 5000
	give_food(rich, 2000)
	rich.value_strengths = {"acquisitive": 2}
	TownTenure.advance_month(city)
	_check(TownTenure.get_owners(city, shop) == [owner.id], "a family that isn't hungry keeps its workshop")
	owner.short_days_this_month = 20
	var total: int = int(city.resources["food"])
	TownTenure.advance_month(city)
	var got: int = TownLedger.get_share(owner, "food")
	_check(TownTenure.get_owners(city, shop) == [rich.id] and got > 0 and got < TownTenure.get_price(shop), "a hungry family sells cheap to one that likes to own")
	_check(TownLedger.get_share(rich, "food") == 2000 - got and int(city.resources["food"]) == total, "the food only changes hands")
	_check(TownTenure.get_landlord(city, shop) == rich and int(city.tenure["forced"]) == 1, "the seller works on, and now pays rent")

func test_limit() -> void:
	var city: City = make_town()
	city.resources["food"] = 5000
	var lord: Household = city.households[0]
	var shops: Array[Building] = []
	for i: int in range(3):
		shops.append(add_shop(city, city.households[i]))
	TownTenure.advance_month(city)
	for shop: Building in shops:
		city.tenure["holds"][shop.id]["owners"] = [lord.id]
	var cards: Array[Dictionary] = TownTenure.get_cards(city)
	_check(cards.size() == 1 and TownTenure.count_let(city, lord) == 2, "a family that lets two is raised with the player")
	var trust: float = float(lord.trust)
	give_food(city.households[1], 2000)
	TownTenure.act(city, cards[0]["buttons"][0]["action"])
	TownTenure.advance_month(city)
	_check(TownTenure.get_owners(city, shops[1]) == [city.households[1].id], "forbidden to let, it sells to the family at the bench")
	_check(TownTenure.get_owners(city, shops[2]).is_empty() or TownTenure.get_owners(city, shops[2]) == [city.households[2].id], "or to the community")
	_check(TownTenure.get_owners(city, shops[0]) == [lord.id], "and keeps the one it works")
	_check(TownLedger.get_share(lord, "food") > 0 and TownTenure.get_cards(city).is_empty() and float(lord.trust) <= trust, "it is paid, and no gladder")

func test_partners() -> void:
	var city: City = make_town()
	city.tenure["way"] = TownTenure.NEIGHBOURS
	for household: Household in city.households.slice(0, 3):
		household.value_strengths = {"communal_labor": 2}
	var shop: Building = add_shop(city, city.households[0])
	var loner: Building = add_shop(city, city.households[4])
	city.households[4].value_strengths = {"solitary": 2}
	for i: int in range(5):
		TownTenure.advance_month(city)
	var owners: Array = TownTenure.get_owners(city, shop)
	_check(owners.size() == 3 and owners[0] == city.households[0].id, "neighbours who believe in it hold a workshop together: %s" % str(owners))
	_check(TownTenure.get_owners(city, loner) == [city.households[4].id], "one who keeps to itself shares with no one")
	for i: int in range(100):
		TownCompact.deliver_output(city, shop, "tools", 1, {})
	_check(TownLedger.get_share(city.households[1], "tools") > 0 and TownLedger.get_share(city.households[2], "tools") > 0 and TownLedger.get_share(city.households[0], "tools") > TownLedger.get_share(city.households[1], "tools"), "the partners share what it makes, the one at work most")
	HouseholdMemory.touch_tie(city, city.households[1], city.households[0], -4, "a quarrel", 0, "a quarrel")
	TownTenure.advance_month(city)
	_check(not TownTenure.get_owners(city, shop).has(city.households[1].id), "a feud puts one out")

func test_way() -> void:
	var city: City = make_town()
	var keeper: Household = city.households[0]
	var sharer: Household = city.households[1]
	keeper.value_strengths = {"private_holdings": 2}
	sharer.value_strengths = {"common_stores": 2}
	var before: Array = [keeper.trust, sharer.trust, city.social.trust_by_source.duplicate()]
	TownTenure.act(city, {"do": "way", "way": TownTenure.TOWN})
	_check(TownTenure.get_way(city) == TownTenure.TOWN, "the town may take a new way")
	_check((city.social.trust_by_source as Dictionary).has("how the town holds its workshops") and before[2] != city.social.trust_by_source, "and families feel it by what they hold")
	TownTenure.act(city, {"do": "way", "way": TownTenure.NEIGHBOURS})
	_check(TownTenure.get_way(city) == TownTenure.TOWN, "but not two in two years")
	_check(TownTenure.get_blocks(city).size() == 2, "the player can read it")

func test_choice() -> void:
	var city: City = make_town()
	var shop: Building = add_shop(city, city.households[0])
	TownTenure.advance_month(city)
	shop.assigned_household_id = -1
	var terms: Array = []
	TownTenure.add_term(city, city.households[0], Building.BUILDING_TOOLMAKER, null, terms)
	_check(terms.size() == 1, "its own empty workshop draws a family back to the trade")
	terms.clear()
	TownTenure.add_term(city, city.households[1], Building.BUILDING_TOOLMAKER, null, terms)
	_check(terms.is_empty(), "and no one else")

func _check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)
	else:
		print("ok: " + what)
