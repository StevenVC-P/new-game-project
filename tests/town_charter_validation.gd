extends SceneTree

# What the town was founded for (TownCharter): what the founders put forward, swearing and silence, judging each aim, what
# keeping and breaking do, dead letters, a new generation's line, and a bare City with none of it.

var failure_count: int = 0

func _init() -> void:
	test_off()
	test_offers()
	test_swearing()
	test_silence()
	test_every_aim_reads()
	test_judging()
	test_dead_letter()
	test_known()
	test_generation()
	test_a_ruler_keeps_it()
	test_woods()
	if failure_count > 0:
		push_error("Town charter validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town charter validation passed.")
	quit()

func make_town(kind: String = "") -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "shared")
	TownCharter.turn_on(city)
	if kind != "":
		city.founding_company = {"kind": kind}
	for household: Household in city.households:
		household.value_strengths = {}
		household.values = {}
	return city

func hold(city: City, value: String, families: int) -> void:
	for household: Household in city.households.slice(0, families):
		household.value_strengths[value] = 2

func sworn(aims: Array) -> City:
	var city: City = make_town()
	for id: String in aims:
		TownCharter.add_aim(city, id)
	TownCharter.swear(city)
	return city

# Whoever rules by TownRule, a keeper or a stand-in player, does what the town swore to.
func test_a_ruler_keeps_it() -> void:
	var style: Dictionary = TownRule.MIDDLE.merged({"call": CommonCall.LEVY, "food_days": 90}, true)
	_check(TownRule.keep_word(make_town(), style) == style, "nothing sworn, nothing changes")
	_check(TownRule.keep_word(sworn(["open_gate"]), style)["welcome"] == "all", "an open gate lets everyone in")
	_check(TownRule.keep_word(sworn(["open_gate"]), style.merged({"heeds": false}))["welcome"] == style["welcome"], "unless they are careless")
	var light: Dictionary = TownRule.keep_word(sworn(["light_hand"]), style)
	_check(light["call"] == CommonCall.ASK and bool(light["light_hand"]), "a light hand levies nothing")
	_check(int(TownRule.keep_word(sworn(["full_store"]), style)["food_days"]) == 150 and TownRule.keep_word(sworn(["ready"]), style)["drill"] == "regular", "stores are filled, and people drilled")
	var city: City = sworn(["our_ways", "woods"])
	city.charter["creed"] = "devout"
	hold(city, "devout", city.households.size())
	var newcomer: Household = city.households.back()
	newcomer.value_strengths = {}
	_check(TownRule.keeps_creed(city, newcomer), "a stranger to the founders' ways can come while most hold to them")
	for household: Household in city.households.slice(0, city.households.size() / 2):
		household.value_strengths = {}
	_check(not TownRule.keeps_creed(city, newcomer), "and not when too few do")
	# Asked for together, only one of two aims that clash is sworn.
	var torn: City = make_town("dissenters")
	hold(torn, "welcoming", torn.households.size())
	TownRule.keep_the_charter(torn, {}, func(_kind: String) -> void: pass)
	_check(TownCharter.is_sworn(torn) and not (TownCharter.get_aim(torn, "our_ways").is_empty() == false and TownCharter.get_aim(torn, "open_gate").is_empty() == false), "no one swears to both the founders' ways and an open gate")

func test_off() -> void:
	var bare: City = City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	TownCharter.advance_day(bare)
	_check(bare.charter.is_empty() and TownCharter.get_cards(bare).is_empty() and TownCharter.get_blocks(bare).is_empty() and TownCharter.get_draw(bare) == 0, "a bare city has no charter")

func test_offers() -> void:
	for kind: String in FoundingCompany.KINDS:
		_check(TownCharter.AIMS.has(TownCharter.OF_COMPANY.get(kind, "")), "%s have an aim of their own" % kind)
	var city: City = make_town("levellers")
	hold(city, "welcoming", 5)
	var offers: Array[String] = TownCharter.get_offers(city)
	_check(offers.size() == EconomyBalance.CHARTER_OFFERS and offers[0] == "no_landlord" and offers[1] == "open_gate", "why they left comes first, then what most hold: %s" % str(offers))
	for id: String in TownCharter.AIMS:
		for value: String in TownCharter.AIMS[id]["felt"]:
			_check(CultureValues.DISPLAY_NAMES.has(value), "%s is a value families hold" % value)

func test_swearing() -> void:
	var city: City = make_town("pilgrims")
	hold(city, "welcoming", 3)
	var card: Dictionary = TownCharter.get_cards(city)[0]
	_check((card["buttons"] as Array).size() == 1 and str(card["buttons"][0]["action"]["action"]) == "open_charter", "the card opens the charter's own sheet")
	TownCharter.act(city, {"do": "swear"})
	_check(not TownCharter.is_sworn(city), "nothing to swear to until two are chosen")
	for offer: String in TownCharter.get_offers(city):
		TownCharter.act(city, {"do": "choose", "aim": offer})
	_check(TownCharter.get_aims(city).size() == EconomyBalance.CHARTER_MOST_AT_FIRST, "at most three")
	TownCharter.act(city, {"do": "choose", "aim": TownCharter.get_aims(city)[2]["id"]})
	_check(TownCharter.get_aims(city).size() == 2, "one can be taken back")
	TownCharter.act(city, {"do": "swear"})
	_check(TownCharter.is_sworn(city) and TownCharter.get_cards(city).is_empty() and TownCharter.get_blocks(city).size() == 4, "two are enough, and sworn, it is on the Community page")
	_check(city.social.trust_by_source.has("what the town swore to"), "those who hold to it take heart")
	_check(str(city.charter["creed"]) == TownCharter.find_creed(city), "sworn on the first morning, it already names the founders' belief")

func test_silence() -> void:
	var city: City = make_town("evicted_tenants")
	city.construction.day = EconomyBalance.CHARTER_WAIT_DAYS
	TownCharter.advance_day(city)
	_check(TownCharter.is_sworn(city) and TownCharter.get_aims(city).size() == EconomyBalance.CHARTER_LEAST and TownCharter.get_aims(city)[0]["id"] == "own_roof", "left unanswered, the families swear by themselves")
	_check(str(city.charter["creed"]) == "landholding", "the founders' belief is remembered")

func test_every_aim_reads() -> void:
	var city: City = sworn(["own_roof", "woods"])
	city.charter["creed"] = "devout"
	for id: String in TownCharter.AIMS:
		var found: Dictionary = TownCharter.read(city, id)
		_check(found.has("kept") and str(found["now"]) != "", "%s: %s" % [id, found["now"]])
	hold(city, "devout", city.households.size())
	_check(bool(TownCharter.read(city, "our_ways")["kept"]), "a town that all believes as it did has kept its ways")
	city.resources["turned_away_households"] = 1
	_check(not bool(TownCharter.read(city, "open_gate")["kept"]), "one family turned away breaks the open gate")
	_check(not bool(TownCharter.read(city, "light_hand")["kept"]), "six parts in ten is no light hand")
	TownCompact.set_preset(city, "private")
	_check(bool(TownCharter.read(city, "light_hand")["kept"]), "two parts in ten is")

func test_judging() -> void:
	var city: City = sworn(["no_one_driven", "open_gate"])
	hold(city, "rooted", 2)
	city.construction.day = Calendar.DAYS_PER_YEAR
	city.resources["turned_away_households"] = 2
	TownCharter.advance_day(city)
	_check(TownCharter.get_aim(city, "no_one_driven")["last"] == TownCharter.KEPT and TownCharter.get_aim(city, "open_gate")["last"] == TownCharter.BROKEN, "each is judged by itself at the year's end")
	_check(float(city.social.trust_by_source.get("the town kept its charter", 0.0)) > 0.0 and float(city.social.trust_by_source.get("the town broke its charter", 0.0)) < 0.0, "and felt")
	_check((city.charter["lines"] as Array).size() == 2 and bool(TownCharter.read(city, "open_gate")["kept"]), "told, and the new year starts clean")

func test_dead_letter() -> void:
	var city: City = sworn(["open_gate", "own_roof"])
	TownCharter.get_aim(city, "open_gate")["broken"] = EconomyBalance.CHARTER_DEAD_YEARS
	var card: Dictionary = TownCharter.get_cards(city)[0]
	TownCharter.act(city, card["buttons"][1]["action"])
	_check(TownCharter.get_cards(city).is_empty() and bool(TownCharter.get_aim(city, "open_gate")["resworn"]), "sworn again, it is not raised again")
	TownCharter.act(city, card["buttons"][0]["action"])
	_check(TownCharter.get_aim(city, "open_gate").is_empty() and not TownCharter.get_offers(city).has("open_gate"), "struck out, it is gone for good")

func test_known() -> void:
	var city: City = sworn(["no_one_driven", "own_roof"])
	for year: int in range(1, EconomyBalance.CHARTER_KNOWN_YEARS + 1):
		city.construction.day = year * Calendar.DAYS_PER_YEAR
		TownCharter.advance_day(city)
	_check(TownCharter.get_draw(city) >= EconomyBalance.CHARTER_DRAW, "an aim kept for years draws people")

func test_generation() -> void:
	var city: City = sworn(["no_one_driven", "own_roof"])
	hold(city, "forest", 5)
	city.construction.day = EconomyBalance.CHARTER_GENERATION_YEARS * Calendar.DAYS_PER_YEAR + 10
	var cards: Array[Dictionary] = TownCharter.get_cards(city)
	_check(cards.size() == 1 and str(cards[0]["buttons"][0]["action"]["aim"]) == "woods", "a generation on, their children would add what they hold to")
	TownCharter.act(city, cards[0]["buttons"][0]["action"])
	_check(TownCharter.get_aims(city).size() == 3 and TownCharter.get_cards(city).is_empty(), "and may")

# The woods round the town, whoever is cutting them.
func test_woods() -> void:
	var city: City = make_town()
	city.local_map = []
	for y: int in 44:
		city.local_map.append(range(64).map(func(_x: int) -> Dictionary: return {"terrain": "grass", "has_trees": true, "timber": 10}))
	city.logistics.stockpile_tile = Vector2i(32, 22)
	TownCharter.add_aim(city, "woods")
	TownCharter.add_aim(city, "own_roof")
	TownCharter.swear(city)
	var stood: int = int(city.charter["start"]["stood"])
	_check(stood > 0 and bool(TownCharter.read(city, "woods")["kept"]), "all of it stands, with no one cutting")
	for y: int in 44:
		for x: int in 10:
			city.local_map[y][x]["has_trees"] = false
	_check(TownCharter.count_timber(city) == stood, "what is felled far off is no matter")
	for y: int in range(8, 37):
		for x: int in range(18, 36):
			city.local_map[y][x]["has_trees"] = false
	_check(not bool(TownCharter.read(city, "woods")["kept"]), "with most of the near woods gone it is broken")
	city.charter["start"].erase("stood")
	_check(bool(TownCharter.read(city, "woods")["kept"]), "a game saved before this counts from now")

func _check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)
	else:
		print("ok: " + what)
