extends SceneTree

# Hungry families that work for others' food (HiredHands): who asks and when, who takes them, what it costs and adds,
# how it ends and is remembered, and a bare City with none of it.

var failure_count: int = 0

func _init() -> void:
	test_off()
	test_hired()
	test_pride()
	test_who_takes_them()
	test_going_home()
	test_remembered()
	if failure_count > 0:
		push_error("Hired hands validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Hired hands validation passed.")
	quit()

func make_town() -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "private")
	HiredHands.turn_on(city)
	city.resources["food"] = 1000
	for household: Household in city.households:
		household.value_strengths = {}
		household.values = {}
		household.ties = []
		household.larder = 0.0
		household.short_today = false
		household.short_days_this_month = 0
		household.labor_capacity = 2
		TownLedger.set_share(household, "food", 0)
	return city

func starve(household: Household, days: int) -> void:
	household.short_today = true
	household.short_days_this_month = days

func test_off() -> void:
	var bare: City = City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	starve(bare.households[0], 9)
	TownLedger.set_share(bare.households[1], "food", 500)
	HiredHands.plan_day(bare)
	_check(bare.hired.is_empty() and HiredHands.get_share_of(bare, bare.households[0].id) == 0.0 and HiredHands.get_output_factor(bare, bare.households[1]) == 1.0, "a bare city has no hired hands")

func test_hired() -> void:
	var city: City = make_town()
	var poor: Household = city.households[0]
	var rich: Household = city.households[1]
	TownLedger.set_share(rich, "food", 500)
	starve(poor, 5)
	HiredHands.plan_day(city)
	_check(int(HiredHands.get_job(city, poor.id).get("host", -1)) == rich.id, "a hungry family works for one with food")
	_check(is_equal_approx(HiredHands.get_share_of(city, poor.id), EconomyBalance.HIRED_SHARE) and HiredHands.get_output_factor(city, rich) > 1.0, "it costs half its day and adds to its host's work")
	for i: int in range(9):
		HiredHands.plan_day(city)
	var got: int = TownLedger.get_share(poor, "food")
	_check(got + TownLedger.get_share(rich, "food") == 500 and int(city.resources["food"]) == 1000, "its food comes out of its host's own, and nothing is made or lost")
	_check(absf(float(got) - 10.0 * HouseholdEconomy.get_daily_need(poor)) <= 1.0, "a day's food for a half day's work: %d in ten days" % got)
	_check(HiredHands.describe(city, poor) != "" and HiredHands.describe(city, rich) != "", "both can be read of")

func test_pride() -> void:
	var city: City = make_town()
	TownLedger.set_share(city.households[1], "food", 500)
	var proud: Household = city.households[0]
	proud.value_strengths = {"proud": 2}
	starve(proud, 4)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 0, "a proud family goes hungry first")
	starve(proud, 8)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 1, "but not for ever")
	var bending: Household = city.households[2]
	bending.value_strengths = {"pragmatic": 2}
	starve(bending, 1)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 2, "a practical one asks the first day")

func test_who_takes_them() -> void:
	var city: City = make_town()
	var loner: Household = city.households[1]
	loner.value_strengths = {"solitary": 2, "each_to_their_own": 2}
	TownLedger.set_share(loner, "food", 900)
	starve(city.households[0], 9)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 0, "one who keeps to itself has no one at its table")
	var kind: Household = city.households[2]
	kind.value_strengths = {"charitable": 1}
	TownLedger.set_share(kind, "food", ceili(HouseholdEconomy.get_daily_need(kind) * 45.0))
	HiredHands.plan_day(city)
	_check(int(HiredHands.get_job(city, city.households[0].id).get("host", -1)) == kind.id, "a kind one takes it in, though it has less")

func test_going_home() -> void:
	var city: City = make_town()
	var poor: Household = city.households[0]
	var rich: Household = city.households[1]
	TownLedger.set_share(rich, "food", 500)
	starve(poor, 9)
	HiredHands.plan_day(city)
	poor.larder = 200.0
	poor.short_today = false
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 0, "a family with food of its own goes home")
	poor.larder = 0.0
	starve(poor, 9)
	HiredHands.plan_day(city)
	TownLedger.set_share(rich, "food", 3)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 0, "and a host with little left sends it home")
	TownLedger.set_share(rich, "food", 500)
	HiredHands.plan_day(city)
	city.households.erase(rich)
	HiredHands.plan_day(city)
	_check(HiredHands.count(city) == 0, "a host that leaves takes its work along")

func test_remembered() -> void:
	for proud: bool in [false, true]:
		var city: City = make_town()
		var poor: Household = city.households[0]
		var rich: Household = city.households[1]
		TownLedger.set_share(rich, "food", 500)
		if proud:
			poor.value_strengths = {"proud": 2}
		starve(poor, 9)
		HiredHands.plan_day(city)
		city.construction.day += EconomyBalance.HIRED_REMEMBERED_DAYS
		poor.larder = 200.0
		HiredHands.plan_day(city)
		var felt: int = HouseholdMemory.get_disposition(poor, rich.id)
		_check(felt < 0 if proud else felt > 0, "%s family remembers it %s" % ["a proud" if proud else "a plain", "as having had to" if proud else "as a kindness"])

func _check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)
	else:
		print("ok: " + what)
