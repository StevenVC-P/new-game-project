extends SceneTree

# Borrowing (TownCredit): from the crown or merchants, paid on time or not, and what a change of crown does to it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_borrowing", "test_trust", "test_paid_on_time", "test_not_paid", "test_worked_off", "test_a_new_crown", "test_the_pages", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town credit validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town credit validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	var crown: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	crown.id = 0
	crown.name = "Aldermark"
	NationCoin.join(city, 11, crown)
	for household: Household in city.households:
		household.stores_share = {}
	city.resources["food"] = 0
	city.resources[NationCoin.COIN] = 0
	return city

func pass_days(city: City, days: int) -> void:
	for _day in range(days):
		city.construction.day += 1
		TownCredit.advance_day(city)

func test_borrowing() -> bool:
	var city: City = town()
	_check(TownCredit.is_short(city, "food"), "an empty store is short")
	var amount: int = TownCredit.get_offer(city, TownCredit.CROWN, "food")
	_check(amount > 0 and TownCredit.borrow(city, TownCredit.CROWN, "food"), "the crown lends")
	_check(int(city.resources["food"]) == 0 and not TownCredit.is_short(city, "food"), "it is on its way")
	pass_days(city, EconomyBalance.CREDIT_CART_DAYS)
	_check(int(city.resources["food"]) == amount and TownLedger.get_community(city, "food") == amount, "and comes to the community")
	_check(TownCredit.get_owed(city) > float(amount), "more is owed than was lent")
	return true

func test_trust() -> bool:
	var city: City = town()
	_check(TownCredit.get_room(city, TownCredit.CROWN) > TownCredit.get_room(city, TownCredit.MERCHANTS), "the crown trusts a town further")
	var before: float = TownCredit.get_room(city, TownCredit.CROWN)
	NationArms.change_standing(city, 2)
	_check(TownCredit.get_room(city, TownCredit.CROWN) > before, "more in good standing")
	NationArms.change_standing(city, -5)
	_check(TownCredit.get_room(city, TownCredit.CROWN) < before, "less in bad")
	for _try in range(20):
		TownCredit.borrow(city, TownCredit.MERCHANTS, "food")
		TownCredit.borrow(city, TownCredit.MERCHANTS, "tools")
	_check(TownCredit.get_loans(city).size() < 10 and TownCredit.get_offer(city, TownCredit.MERCHANTS, "food") == 0, "there is a limit")
	return true

func test_paid_on_time() -> bool:
	var city: City = town()
	TownCredit.borrow(city, TownCredit.CROWN, "food")
	pass_days(city, EconomyBalance.CREDIT_DAYS / 2)
	city.resources["food"] = 100000
	var standing: int = NationArms.get_standing(city)
	city.defense.set_training({"pay_debt": 0})
	_check(TownCredit.get_loans(city).is_empty() and int(city.resources["food"]) < 100000 and NationArms.get_standing(city) == standing + 1, "paid, and thought better of")
	TownCredit.borrow(city, TownCredit.CROWN, "food")
	city.defense.set_training({"pay_debt": 0})
	_check(NationArms.get_standing(city) == standing + 1, "but not for one given straight back")
	return true

func test_not_paid() -> bool:
	var city: City = town()
	TownCredit.borrow(city, TownCredit.CROWN, "food")
	pass_days(city, EconomyBalance.CREDIT_CART_DAYS)
	for good: String in NationTrade.get_goods(city):
		city.resources[good] = 0
	var owed: float = TownCredit.get_owed(city)
	pass_days(city, EconomyBalance.CREDIT_DAYS)
	_check(TownCredit.get_owed(city) > owed and NationArms.get_standing(city) == -1, "late, it grows, and the crown minds")
	var left: int = city.households.size()
	city.resources["tools"] = left + 5
	pass_days(city, EconomyBalance.CREDIT_LATE_DAYS)
	_check(int(city.resources["tools"]) == left + 5, "its tools are left at first")
	pass_days(city, EconomyBalance.CREDIT_LATE_DAYS)
	_check(int(city.resources["tools"]) == left, "then men come, and leave a tool a family")
	pass_days(city, EconomyBalance.CREDIT_LATE_DAYS * 3)
	_check(TownCredit.get_loans(city).is_empty() and not TownCredit.borrow(city, TownCredit.MERCHANTS, "food"), "and in the end no one lends")
	pass_days(city, EconomyBalance.CREDIT_SHUT_DAYS)
	_check(TownCredit.borrow(city, TownCredit.MERCHANTS, "food"), "until it is forgotten")
	return true

func test_worked_off() -> bool:
	var city: City = town()
	for household: Household in city.households:
		household.working_adults = 2
	TownCredit.borrow(city, TownCredit.CROWN, "food")
	var owed: float = TownCredit.get_owed(city)
	city.defense.set_training({"work_debt": 0})
	var gone: int = city.households.filter(func(h: Household) -> bool: return WarWounds.is_away(h)).size()
	_check(gone > 0 and TownCredit.get_owed(city) < owed, "%d go, and less is owed" % gone)
	return true

func test_a_new_crown() -> bool:
	var city: City = town()
	var world: WorldMapData = FixedWorldDefinition.build()
	TownCredit.borrow(city, TownCredit.CROWN, "food")
	TownCredit.borrow(city, TownCredit.MERCHANTS, "food")
	NationCoin.change_nation(city, world, world.kingdoms[1], world.regions[0].centroid)
	_check(TownCredit.get_loans(city).size() == 1 and TownCredit.get_loans(city)[0]["lender"] == TownCredit.MERCHANTS, "the old crown's debt is left behind, the merchants' is not")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(TownCredit.get_loans(restored) == TownCredit.get_loans(city), "a loaded town still owes it")
	return true

func test_the_pages() -> bool:
	var city: City = town()
	_check(str(TownCredit.get_warnings(city)).contains("could borrow"), "the overview offers it")
	city.defense.set_training({"lend": "crown:food"})
	pass_days(city, EconomyBalance.CREDIT_DAYS - 20)
	_check(str(TownCredit.get_warnings(city)).contains("falls due") and str(SidebarTradeCards.build({"city": city})).contains("Borrowing"), "and warns when it falls due")
	return true

func test_off() -> bool:
	var city: City = ConstructionTest.make_city()
	city.resources["food"] = 0
	_check(not TownCredit.borrow(city, TownCredit.CROWN, "food") and TownCredit.get_warnings(city).is_empty() and city.nation.is_empty(), "a town of no nation has no one to ask")
	return true
