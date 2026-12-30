extends SceneTree

# Other nations and the word given between them (ForeignAffairs, docs/REALM.md R4): crowns think better or worse of
# the player's nation for reasons, an envoy's chances are told truly, treaties change duties and the world's wars,
# crowns ask for things, a broken word is remembered everywhere, and a saved game plays on the same.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failure_count: int = 0
var world: WorldMapData = null
var places: Array[Dictionary] = []

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_crowns_are_met", "test_regard_follows_the_laws", "test_an_envoy", "test_trading_treaty", "test_peace_holds", "test_a_grudge", "test_an_ally", "test_what_they_ask", "test_a_broken_word", "test_great_market", "test_goods_by_land", "test_off", "test_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Foreign affairs validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Foreign affairs validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func hold(household: Household, values: Array) -> void:
	household.values = {}
	household.value_strengths = {}
	household.ties = []
	household.personality = {}
	for value: String in values:
		HouseholdCharacter.set_strength(household, value, 2)

# A nation of eight families on Tarrow Plain, founded in year 1, now in the first month of year 2.
func nation(on: bool = true) -> City:
	world = FixedWorldDefinition.build()
	WorldWars.draw(world, WorldWars.get_founding_owners(world))
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	if on:
		ForeignAffairs.turn_on(city)
	city.defense.battles = true
	city.realm["people"] = EconomyBalance.OWN_NATION_PEOPLE
	while city.households.size() < 8:
		var household: Household = ConstructionTest.make_city().households[0]
		household.id = 900 + city.households.size()
		city.households.append(household)
	for household: Household in city.households:
		hold(household, [])
		household.working_adults = maxi(2, household.working_adults)
		household.contentment = 3
	var region: WorldMapData.Region = world.find_region_by_name("Tarrow Plain")
	NationCoin.join(city, world.world_seed, world.get_kingdom(region.owner_kingdom_id))
	NationTrade.meet_towns(city, world, region.centroid)
	places = [{"city": city, "position": region.centroid, "region": region.id}] as Array[Dictionary]
	TownFront.advance_month(world, places, 0, 2)
	OwnNation.declare(city, "iron")
	TownFront.end_siege(city, true, true)
	city.defense.end_raid()
	TownFront.advance_month(world, places, 1, 6)
	turn_year(2)
	city.resources[NationCoin.COIN] = 5000
	city.resources["food"] = 5000
	return city

func turn_year(year: int) -> void:
	TownFront.advance_month(world, places, year, 1)
	places[0]["city"].defense.front["siege"] = {}
	places[0]["city"].defense.end_raid()

func first(city: City) -> Dictionary:
	return ForeignAffairs.get_crown(city, int(city.defense.front["neighbours"][0]["id"]))

# As if an envoy had brought it home now.
func agree(city: City, crown: Dictionary, kind: String) -> void:
	crown["treaties"][kind] = ForeignAffairs.get_year(city) + EconomyBalance.TREATY_YEARS
	if kind == ForeignAffairs.ALLIANCE:
		crown["treaties"][ForeignAffairs.PEACE] = crown["treaties"][kind]
	ForeignAffairs.open_trade(city)

func test_crowns_are_met() -> bool:
	var city: City = nation()
	var crowns: Dictionary = ForeignAffairs.get_crowns(city)
	_check(crowns.size() >= (city.defense.front["neighbours"] as Array).size() and not crowns.is_empty(), "every crown on its border is known: %d" % crowns.size())
	_check(not crowns.has(str(int(city.nation["id"]))), "not itself")
	for key: String in crowns:
		_check(ForeignAffairs.get_regard(crowns[key]) > 0.0 and crowns[key].has("character"), "%s thinks something of it" % crowns[key]["name"])
	var page: String = str(SidebarCommunityPage.build({"city": city}))
	_check(page.contains("Other nations") and page.contains(first(city)["name"]), "the page lists them")
	return true

func test_regard_follows_the_laws() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	crown["character"] = "trading"
	city.nation["policy"]["duty"] = 0.0
	var open: float = FamilyInitiative.sum(ForeignAffairs.weigh(city, crown))
	city.nation["policy"]["duty"] = 0.3
	city.nation["policy"]["foreign"] = "barred"
	var shut: float = FamilyInitiative.sum(ForeignAffairs.weigh(city, crown))
	_check(open > 0.0 and shut < open - 1.0, "a trading crown likes an open border and not a shut one: %.1f, %.1f" % [open, shut])
	var before: float = ForeignAffairs.get_regard(crown)
	for _month in range(12):
		ForeignAffairs.advance_month(city)
	_check(ForeignAffairs.get_regard(crown) < before - 5.0, "and over a year it shows: %.0f to %.0f" % [before, ForeignAffairs.get_regard(crown)])
	_check(str(ForeignAffairs.get_crown_card(city, crown)["lines"]).contains("your duty is high"), "the card says why")
	return true

func test_an_envoy() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	crown["character"] = "guarded"
	var liked: Household = city.households[3]
	hold(liked, ["honor_bound", "peaceable"])
	hold(city.households[4], ["conquerors"])
	_check(ForeignAffairs.get_candidates(city, crown)[0] == liked and ForeignAffairs.get_fit(city.households[4], "guarded") < 0.0, "a guarded crown listens to the honourable, not to conquerors")
	var id: int = int(crown["id"])
	crown["regard"] = 60.0
	ForeignAffairs.act(city, {"do": "draft", "to": id, "what": "peace"})
	ForeignAffairs.act(city, {"do": "gift", "size": 1})
	var card: String = str(ForeignAffairs.get_draft_card(city))
	_check(card.contains("They will agree."), "the card says how it looks: " + card)
	var coins: int = TownLedger.get_community(city, NationCoin.COIN)
	ForeignAffairs.act(city, {"do": "send"})
	_check(WarWounds.is_away(liked) and TownLedger.get_community(city, NationCoin.COIN) < coins, "someone of the family goes, with the gift")
	_check(not ForeignAffairs.send(city, id, "trade", city.households[1].id, 0), "one envoy at a time")
	_check(not ForeignAffairs.has_treaty(city, id, "peace"), "nothing is agreed until they are home")
	city.construction.day = int(city.defense.front["abroad"]["back"])
	ForeignAffairs.advance_day(city)
	_check(ForeignAffairs.has_treaty(city, id, "peace") and str(city.defense.front["foreign_news"]).contains("brought home a treaty"), "home with peace: " + str(city.defense.front["foreign_news"]))
	# What the card calls certain is certain, and what it calls hopeless is.
	var told: Dictionary = {"They will agree.": [0, 0], "They won't agree": [0, 0]}
	for regard in range(0, 100, 5):
		crown["regard"] = float(regard)
		crown["treaties"] = {}
		var says: String = ForeignAffairs.describe_margin(ForeignAffairs.get_margin(city, crown, "trade", liked, 0))
		ForeignAffairs.come_home(city, {"family": liked.id, "to": id, "what": "trade", "gift": 0, "back": 400 + regard})
		for word: String in told:
			if says.begins_with(word):
				told[word][0] += 1
				told[word][1] += 1 if ForeignAffairs.has_treaty(city, id, "trade") else 0
	_check(told["They will agree."][0] > 0 and told["They will agree."][0] == told["They will agree."][1] and told["They won't agree"][0] > 0 and told["They won't agree"][1] == 0, "the card tells the truth: %s" % str(told))
	return true

func test_trading_treaty() -> bool:
	var city: City = nation()
	var towns: Array = NationTrade.get_towns(city).filter(func(one: Dictionary) -> bool: return NationTrade.is_abroad(one))
	_check(not towns.is_empty(), "it trades abroad")
	if towns.is_empty():
		return true
	var town: Dictionary = towns[0]
	var crown: Dictionary = ForeignAffairs.get_crown(city, int(str(town["coin"]).trim_prefix(ForeignCoin.PREFIX)))
	city.nation["policy"]["duty"] = 0.2
	var theirs: Dictionary = NationTrade.get_policy(city, town)
	theirs["duty"] = 0.2
	theirs["crown_good"] = "tools"
	theirs["payment"] = "any"
	var before: float = NationTrade.get_duty(city, town)
	var income: float = OwnNation.get_income(city)
	_check(NationTrade.get_ban(city, town, "food", "tools") != "", "their crown keeps tools to itself")
	agree(city, crown, "trade")
	_check(is_equal_approx(before, 0.36) and is_equal_approx(NationTrade.get_duty(city, town), 0.19), "half the duty both ways: %.2f to %.2f" % [before, NationTrade.get_duty(city, town)])
	_check(NationTrade.get_ban(city, town, "food", "tools") == "", "and its tools are opened")
	_check(OwnNation.get_income(city) < income, "the chest takes less at the border")
	return true

# How often others marched on the nation in these years, given what it had agreed.
func count_attacks(city: City, pacts: Dictionary, grudges: Dictionary, until: int = 60) -> int:
	var facts: Dictionary = TownFront.gather(places)
	facts["pacts"] = pacts
	facts["grudges"] = grudges
	# Its land isn't guarded here, so that a beaten year shows.
	return WorldWars.replay(world, 0, until, facts)["log"].filter(func(entry: Dictionary) -> bool: return entry["kind"] != "settled" and int(entry["attacker"]) != int(city.nation["id"]) and (int(entry["by"]) == int(city.nation["id"]) or int(entry["from"]) == int(city.nation["id"]))).size()

func all_years(city: City, what: Variant) -> Dictionary:
	var made: Dictionary = {}
	for year in range(3, 60):
		for kingdom: WorldMapData.Kingdom in world.kingdoms:
			if kingdom.id != int(city.nation["id"]):
				if what is String:
					made["%d:%d:%d" % [year, int(city.nation["id"]), kingdom.id]] = what
				else:
					made["%d:%d" % [year, kingdom.id]] = int(city.nation["id"])
	return made

func test_peace_holds() -> bool:
	var city: City = nation()
	var alone: int = count_attacks(city, {}, {})
	var at_peace: int = count_attacks(city, all_years(city, "peace"), {})
	print("[FOREIGN] marched on in 60 years: alone %d, at peace with all %d, hated by all %d" % [alone, at_peace, count_attacks(city, {}, all_years(city, null))])
	_check(alone > 3 and at_peace <= count_attacks(city, {}, {}, 3), "no crown marches on one it has peace with: %d against %d" % [at_peace, alone])
	var crown: Dictionary = first(city)
	agree(city, crown, "peace")
	_check(not OwnNation.plan(city, "war:%d" % int(crown["id"])), "nor may the player on it")
	turn_year(3)
	_check((city.defense.front["pacts"] as Dictionary).values().has("peace"), "it is written down as the year begins")
	turn_year(ForeignAffairs.get_year(city) + EconomyBalance.TREATY_YEARS)
	_check(not ForeignAffairs.has_any_treaty(city, int(crown["id"])) and str(city.defense.front["foreign_news"]).contains("run out"), "and runs out: " + str(city.defense.front["foreign_news"]))
	return true

func test_a_grudge() -> bool:
	var city: City = nation()
	_check(count_attacks(city, {}, all_years(city, null)) > count_attacks(city, {}, {}), "crowns that hate it come for it sooner than for others")
	# At war already, it can still be marched on by one that hates it, and only by such a one.
	var busy: Dictionary = WorldWars.replay(world, 0, 3, TownFront.gather(places))
	var own: int = int(city.nation["id"])
	var hater: WorldMapData.Kingdom = world.get_kingdom(int(first(city)["id"]))
	for hates: bool in [false, true]:
		busy["foes"] = {own: 99}
		busy["log"] = []
		busy["facts"]["grudges"] = {"3:%d" % hater.id: own} if hates else {}
		WorldWars.campaign(world, busy, hater, 3)
		_check((int(busy["foes"].get(hater.id, -1)) == own) == hates and int(busy["foes"][own]) == 99, "a crown that %s it %s" % ["hates" if hates else "has nothing against", "comes anyway" if hates else "leaves it be"])
	var crown: Dictionary = first(city)
	agree(city, crown, "trade")
	crown["regard"] = 5.0
	turn_year(3)
	_check(not ForeignAffairs.has_any_treaty(city, int(crown["id"])) and (city.defense.front["grudges"] as Dictionary).has("3:%d" % int(crown["id"])), "a hostile crown ends its treaty and looks for a war")
	_check(str(ForeignAffairs.get_warnings(city)).contains("means you harm"), "and the player is told beforehand")
	return true

func test_an_ally() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	var id: int = int(crown["id"])
	_check(ForeignAffairs.get_bar(city, id, "alliance") != "", "an alliance needs peace first")
	var state: Dictionary = WorldWars.replay(world, 0, 3, TownFront.gather(places))
	_check(WorldWars.get_allied_strength(world, state, int(city.nation["id"]), -1, 3) == 0.0, "alone it has only itself")
	agree(city, crown, "alliance")
	turn_year(3)
	state = WorldWars.replay(world, 0, 3, TownFront.gather(places))
	_check(WorldWars.get_allied_strength(world, state, int(city.nation["id"]), -1, 3) > 0.0 and WorldWars.get_allied_strength(world, state, int(city.nation["id"]), id, 3) == 0.0, "an ally comes to its defence")
	TownFront.besiege(city, 99, "Someone", "grasping", false)
	_check(int(TownFront.get_siege(city)["relief"]) >= EconomyBalance.ALLY_MEN, "and sends men to a town besieged")
	city.defense.front["siege"] = {}
	city.defense.end_raid()
	# Its war is the nation's too.
	crown["fights"] = "Someone"
	ForeignAffairs.ask(city, crown)
	_check(crown["ask"].get("kind", "") == "fighters" and str(ForeignAffairs.get_warnings(city)).contains("calls for"), "it calls for fighters")
	_check(ForeignAffairs.answer_ask(city, id, true) and int((city.defense.front["help"] as Dictionary).get("3:%d" % id, 0)) > 0, "they go, and count in its war")
	return true

func test_what_they_ask() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	var id: int = int(crown["id"])
	for kind: String in ["food", "tribute", "duty"]:
		for yes: bool in [true, false]:
			crown["regard"] = 50.0
			city.nation["policy"]["duty"] = 0.2
			city.nation["coming"] = {}
			crown["ask"] = {"kind": kind, "amount": 100, "day": city.construction.day + 30}
			var food: int = int(city.resources["food"])
			var coins: int = int(city.resources[NationCoin.COIN])
			_check(not ForeignAffairs.describe_ask(city, crown).is_empty() and ForeignAffairs.answer_ask(city, id, yes), "%s can be answered %s" % [kind, yes])
			_check((ForeignAffairs.get_regard(crown) > 50.0) == yes, "%s, %s: it thinks %s of the nation" % [kind, "granted" if yes else "refused", "better" if yes else "worse"])
			_check(int(city.resources["food"]) == food - (100 if yes and kind == "food" else 0) and int(city.resources[NationCoin.COIN]) == coins - (100 if yes and kind == "tribute" else 0), "%s costs what it says" % kind)
			if kind == "duty" and yes:
				_check(is_equal_approx(float(city.nation["coming"]["policy"]["duty"]), 0.05), "the duty comes down")
	crown["regard"] = 50.0
	crown["ask"] = {"kind": "food", "amount": 100, "day": city.construction.day + 30}
	city.construction.day += 30
	ForeignAffairs.advance_day(city)
	_check((crown["ask"] as Dictionary).is_empty() and ForeignAffairs.get_regard(crown) < 50.0, "silence is a refusal")
	# Over ten years something is asked, never by the same crown twice in one.
	var asked: int = city.decisions_opened
	for year in range(3, 13):
		turn_year(year)
		for month in range(12):
			city.resources["migration_month_index"] = year * 12 + month
			ForeignAffairs.advance_month(city)
	print("[FOREIGN] asked in ten years, by %d crowns: %d" % [ForeignAffairs.get_crowns(city).size(), city.decisions_opened - asked])
	_check(city.decisions_opened > asked and city.decisions_opened - asked <= 10 * ForeignAffairs.get_crowns(city).size(), "crowns ask now and then")
	return true

func test_a_broken_word() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	var id: int = int(crown["id"])
	hold(city.households[0], ["honor_bound"])
	city.households[0].contentment = 3
	city.households[1].contentment = 3
	agree(city, crown, "peace")
	var before: Dictionary = {}
	for key: String in ForeignAffairs.get_crowns(city):
		before[key] = ForeignAffairs.get_regard(ForeignAffairs.get_crowns(city)[key])
	_check(ForeignAffairs.break_word(city, id) and not ForeignAffairs.break_word(city, id), "a word can be broken once")
	for key: String in before:
		_check(ForeignAffairs.get_regard(ForeignAffairs.get_crowns(city)[key]) < before[key], "every crown hears of it")
	_check(city.households[0].contentment < 3 and city.households[1].contentment == 3, "and families who care for honour")
	_check(str(ForeignAffairs.weigh(city, crown)).contains("broken your word"), "it is held against the nation for years")
	_check(OwnNation.plan(city, "war:%d" % id) and ForeignAffairs.get_bar(city, id, "peace") != "", "then it may go to war, and no envoy is heard until that is decided")
	return true

func test_great_market() -> bool:
	var city: City = nation()
	var known: int = NationTrade.get_towns(city).size()
	for key: String in ForeignAffairs.get_crowns(city):
		agree(city, ForeignAffairs.get_crowns(city)[key], "trade")
	ForeignAffairs.open_markets(city, world, places[0]["position"])
	ForeignAffairs.open_markets(city, world, places[0]["position"])
	var markets: Array = NationTrade.get_towns(city).slice(known)
	_check(not markets.is_empty() and markets.all(func(one: Dictionary) -> bool: return bool(one["market"]) and not ForeignCoin.get_nation(city, one["coin"]).is_empty()), "a trading treaty opens the crown's capital, once: %d" % markets.size())
	if markets.is_empty():
		return true
	ForeignCoin.get_nation(city, markets[0]["coin"])["policy"] = NationPolicy.NEUTRAL.duplicate()
	city.nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	_check(NationTrade.get_ban(city, markets[0], "food", "tools") == "", "carts may go")
	ForeignAffairs.break_word(city, int(str(markets[0]["coin"]).trim_prefix(ForeignCoin.PREFIX)))
	_check(NationTrade.get_ban(city, markets[0], "food", "tools") != "" and NationTrade.get_towns(city).size() == known + markets.size(), "the word broken, it is shut, and keeps its place in the list")
	return true

func test_goods_by_land() -> bool:
	var city: City = nation()
	_check(NationTrade.get_towns(city).all(func(one: Dictionary) -> bool: return not one.has("land")), "off, towns keep the goods they had")
	TradeLands.turn_on(city)
	NationTrade.meet_towns(city, world, places[0]["position"])
	var wrong: Array[String] = []
	var plenty: int = 0
	var scarce: int = 0
	var all: int = 0
	for settlement: WorldMapData.Settlement in world.settlements:
		var town: Dictionary = NationTrade.describe_town(settlement, 100.0)
		town["land"] = TradeLands.read(world, settlement)
		_check(not (town["land"] as Array).is_empty(), "%s stands on some land" % settlement.name)
		for good: String in NationTrade.get_goods(city):
			var lean: String = NationTrade.get_lean(town, good)
			all += 1
			plenty += 1 if lean == NationTrade.PLENTY else 0
			scarce += 1 if lean == NationTrade.SCARCE else 0
		if town["land"].has("Mountains") and NationTrade.get_lean(town, "ore") == NationTrade.SCARCE:
			wrong.append(settlement.name)
	print("[FOREIGN] goods by land, over %d towns: plenty %d%%, short %d%%" % [world.settlements.size(), 100 * plenty / all, 100 * scarce / all])
	_check(wrong.is_empty(), "no mountain town is short of ore: %s" % str(wrong))
	_check(plenty * 100 / all in range(10, 45) and scarce * 100 / all in range(10, 45), "a fair part of goods is plentiful somewhere and short elsewhere")
	# Dried fish and smoked meat are goods only where a town knows how to keep its catch.
	_check(not NationTrade.get_goods(city).has(KeptCatch.FISH), "without the part no one deals in dried fish")
	city.set_meta(KeptCatch.PART, true)
	for table: Dictionary in TradeLands.LANDS.values():
		for good: String in table["has"] + table["lacks"]:
			_check(TownMarket.get_base_price(good) > 0.0 and NationTrade.get_goods(city).has(good) or good == str(NationPolicy.get_policy(city)["crown_good"]), "%s is a good towns deal in" % good)
	_check(str(SidebarTradeCards.build({"city": city})).contains("Plenty of"), "the page shows them")
	return true

func test_off() -> bool:
	var city: City = nation(false)
	turn_year(3)
	_check(not ForeignAffairs.is_on(city) and not city.defense.front.has("crowns") and not city.defense.front.has("pacts") and ForeignAffairs.get_blocks(city).is_empty() and ForeignAffairs.get_warnings(city).is_empty(), "off, nothing is kept or shown")
	return true

func find_difference(a: Variant, b: Variant, path: String) -> String:
	if a is Dictionary and b is Dictionary:
		for key: Variant in a:
			if not b.has(key):
				return "%s/%s missing" % [path, key]
			var found: String = find_difference(a[key], b[key], "%s/%s" % [path, key])
			if found != "":
				return found
		return "" if a.size() == b.size() else path + " has more"
	if a is Array and b is Array and a.size() == b.size():
		for index in range(a.size()):
			var found: String = find_difference(a[index], b[index], "%s/%d" % [path, index])
			if found != "":
				return found
		return ""
	return "" if var_to_str(a) == var_to_str(b) else "%s: %s, %s" % [path, var_to_str(a).left(200), var_to_str(b).left(200)]

func test_save() -> bool:
	var city: City = nation()
	var crown: Dictionary = first(city)
	agree(city, crown, "peace")
	crown["regard"] = 80.0
	for household: Household in city.households:
		household.larder = 5000.0
	ForeignAffairs.send(city, int(crown["id"]), "alliance", ForeignAffairs.get_candidates(city, crown)[0].id, 1)
	_check(not (city.defense.front["abroad"] as Dictionary).is_empty(), "an envoy is on the road")
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	var apart: String = ""
	for month in range(25, 52):
		for one: City in [city, restored]:
			# The town's own months are left out: families with no homes here would leave, and the nation with them.
			for _day in range(30):
				one.tick()
			one.resources["migration_month_index"] = month
			places[0]["city"] = one
			TownFront.advance_month(world, places, month / 12, month % 12 + 1)
		if apart == "":
			apart = find_difference(GameState.capture_city(city), GameState.capture_city(restored), "month %d" % month)
		# No army ends the nation here.
		for one: City in [city, restored]:
			one.defense.front["siege"] = {}
			one.defense.end_raid()
			# Nor does silence: an ally left without an answer is an ally lost.
			for crown_met: Dictionary in ForeignAffairs.get_crowns(one).values():
				crown_met["ask"] = {}
	_check(apart == "", "saved with an envoy on the road, play goes on the same: " + apart)
	_check((city.defense.front["pacts"] as Dictionary).size() > 0, "and its treaties were kept: %s; %d families, a nation %s" % [str(city.defense.front["pacts"]), city.households.size(), OwnNation.is_ruled(city)])
	return true
