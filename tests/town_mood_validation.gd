extends SceneTree

# What families do about leaders they trust or resent (TownMood): trust moves how hard they work; enough lost faith
# brings a demand that follows what the angry hold; granting, refusing and silence each do what the card says; a
# defiant town takes what it was refused; and a bare City has none of it.

var failure_count: int = 0

func _init() -> void:
	test_off()
	test_work()
	test_stages()
	test_demands()
	test_defiance()
	test_mending()
	if failure_count > 0:
		push_error("Town mood validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town mood validation passed.")
	quit()

func make_town(trust: int = 0) -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "shared")
	TownMood.turn_on(city)
	for household: Household in city.households:
		household.trust = trust
		household.value_strengths = {}
		household.values = {}
	return city

func hold(city: City, value: String) -> void:
	for household: Household in city.households:
		household.value_strengths[value] = 2

func test_off() -> void:
	var bare: City = City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	bare.households[0].trust = -3
	var terms: Array = []
	TownMood.add_work_term(bare, bare.households[0], terms)
	TownMood.advance_month(bare)
	_check(terms.is_empty() and bare.mood.is_empty() and TownMood.get_cards(bare).is_empty(), "a bare town has no mood")

func test_work() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var score: Array[float] = []
	for trust: int in [-3, 0, 3]:
		household.trust = trust
		var terms: Array = []
		TownMood.add_work_term(city, household, terms)
		score.append(SocialDecisions.sum(terms))
	_check(score[0] < -0.9 and score[1] == 0.0 and score[2] > 0.9, "a family works for leaders it trusts (%s)" % str(score))
	household.trust = -3
	household.value_strengths = {"deferential": 3}
	var meek: Array = []
	TownMood.add_work_term(city, household, meek)
	_check(SocialDecisions.sum(meek) > score[0], "the deferential feel it less")

func test_stages() -> void:
	var city: City = make_town()
	_check(TownMood.read_stage(city) == TownMood.CALM, "a town that doesn't mind its leaders is calm")
	city.households[0].trust = -2
	city.households[1].trust = -1
	_check(TownMood.read_stage(city) == TownMood.GRUMBLING, "a few who do make it grumble")
	for index in range(4):
		city.households[index].trust = -2
	_check(TownMood.read_stage(city) == TownMood.DEFIANT, "most of them make it defiant")

func test_demands() -> void:
	var giving: City = make_town(-1)
	hold(giving, "common_stores")
	giving.resources["food"] = 4000
	TownMood.advance_month(giving)
	_check(TownMood.get_stage(giving) == TownMood.ANGRY and giving.mood["demand"].get("kind", "") == TownMood.OPEN_STORES, "those who believe in giving want the stores opened: %s" % str(giving.mood))
	_check((TownMood.get_cards(giving)[0]["buttons"] as Array).size() == 2, "the demand asks for an answer")
	var part: int = TownMood.get_stores_part(giving)
	TownMood.act(giving, {"do": TownMood.GRANT})
	var held: int = giving.households.reduce(func(sum: int, h: Household) -> int: return sum + TownLedger.get_share(h, "food"), 0)
	_check(held <= part and held > part - giving.households.size() and int(giving.resources["food"]) == 4000, "opened stores change hands and no food is made or lost (%d of %d)" % [held, part])
	_check(giving.households.all(func(h: Household) -> bool: return h.trust >= 0), "and the angry come round")

	var keeping: City = make_town(-1)
	hold(keeping, "private_holdings")
	keeping.resources["food"] = 4000
	TownMood.advance_month(keeping)
	_check(keeping.mood["demand"].get("kind", "") == TownMood.TAKE_LESS, "those who believe in keeping want the community to take less")
	var take: float = TownMood.get_take(keeping)
	TownMood.act(keeping, {"do": TownMood.REFUSE})
	_check(is_equal_approx(TownMood.get_take(keeping), take) and keeping.households.all(func(h: Household) -> bool: return float(h.trust) + h.trust_progress < -1.0), "refused, nothing changes but the anger")
	TownMood.advance_month(keeping)
	_check((keeping.mood["demand"] as Dictionary).is_empty(), "and they do not come again at once")

	var quiet: City = make_town(-1)
	TownMood.advance_month(quiet)
	quiet.resources["migration_month_index"] = int(quiet.resources["migration_month_index"]) + EconomyBalance.MOOD_DEMAND_MONTHS
	TownMood.advance_month(quiet)
	_check((quiet.mood["demand"] as Dictionary).is_empty() and quiet.social.trust_by_source.has("the leaders would not even answer"), "a season's silence is an answer, and the worst one")

func test_defiance() -> void:
	var city: City = make_town(-2)
	hold(city, "private_holdings")
	TownMood.advance_month(city)
	var take: float = TownMood.get_take(city)
	TownMood.act(city, {"do": TownMood.REFUSE})
	_check(TownMood.get_take(city) < take - EconomyBalance.COMPACT_RATE_STEP, "a defiant town refused stops paying (%.2f to %.2f)" % [take, TownMood.get_take(city)])
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(restored.mood == city.mood, "the mood is saved")

func test_mending() -> void:
	var city: City = make_town(-1)
	city.mood["quiet_until"] = 9999
	for _month in range(30):
		TownMood.advance_month(city)
	_check(city.households.all(func(h: Household) -> bool: return h.trust == 0), "time and full tables mend a grudge")
	var hungry: Household = city.households[0]
	city.resources["food"] = 4000
	hungry.short_days_this_month = 20
	for _month in range(3):
		TownMood.advance_month(city)
	_check(hungry.trust < 0, "going hungry beside a full common store makes one")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
