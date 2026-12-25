extends RefCounted

# Ten ways of playing (docs/PLAYSTYLES.md; owner, 2026-12-25: tests that drive direction must cover a wider
# range of players). The older stand-ins answer cards and plug whatever is short, alike on every map, so what
# they showed was true of one kind of player. Each style here is somebody's honest attempt at a good town, not
# a strawman, but for hands_off. All act once a week, only through controls the game gives the player.
#
# divergence_check plays them as --policies=style_<name>. Every style plays in the same town: one with
# commissions on, as a real founding has, and in a nation with neighbours to trade with (set_the_world).

const PREFIX: String = "style_"

# What each does, by lever. A lever left out is never touched.
# "load", "founders": the wagons and the founders' trades: "land" suits them to the land's plenty.
# "compact": the share of work the community takes; "hold": the release from autumn to spring; "reserve": the
# table's days kept back; "grants", "relief"; "wisdoms"; "priority".
# "ask": "needs" asks for what runs short, "main" for hands at the land's main work too.
# "welcome": who is let in: "all", "fed" (30 days of food), "skill" (fed, and brings a trade the town lacks),
# "kin" (fed, and shares the town's ways).
# "give": relief petitions: "all", "spare". "callings": "all", "covered" (while others cover its work).
# "call": how the families' stores are called on, "food_call" for food. "wagons"; "woods"; "breakers".
# "trade": "needs" buys what is short with what is spare, "plenty" also sells the spare for coin.
# "food_days": how much food it wants in hand before it is content. "works": commissioned in turn.
# "drill", "band" ("fight", "pay"); "toll"; "kept": the families kept at their work.
const STYLES: Dictionary = {
	"hands_off": {},
	# The older led player's habits, in the same world: the baseline to compare the rest with.
	"firefighter": {"load": "mixed", "founders": "balanced", "compact": "shared", "hold": 0.7, "ask": "needs", "homes": true, "welcome": "fed", "give": "spare", "callings": "covered",
		"call": "buy", "wagons": true, "food_days": 60, "kept": "toolmaker", "wisdoms": ["endure_together", "respect_what_others_build"]},
	# Picks the spot for its plenty, puts hands to it, and sells it for what the land lacks.
	"land_first": {"load": "land", "founders": "land", "compact": "shared", "ask": "main", "homes": true, "welcome": "skill", "give": "spare", "callings": "covered",
		"call": "buy", "wagons": true, "woods": "plant", "breakers": "fine", "trade": "plenty", "food_days": 120, "works": ["storehouse"], "kept": "main", "wisdoms": ["pride_in_work", "prepare_for_hard_times"]},
	# Winter first: full stores, slow growth.
	"granary": {"load": "grain", "founders": "balanced", "compact": "shared", "food_rate_up": 2, "reserve": 60, "grants": "in_need", "ask": "needs", "homes": true, "welcome": "skill", "give": "spare", "callings": "covered",
		"call": "ask", "food_call": "ask", "wagons": true, "woods": "coppice", "breakers": "talk", "trade": "needs", "food_days": 240, "works": ["storehouse", "storehouse"], "priority": "food", "wisdoms": ["prepare_for_hard_times", "endure_together"]},
	# Lives by the road.
	"trader": {"load": "tools", "founders": "land", "compact": "shared", "ask": "main", "homes": true, "welcome": "skill", "give": "spare", "callings": "all",
		"call": "buy", "wagons": true, "woods": "coppice", "breakers": "fine", "trade": "plenty", "toll": 0.05, "food_days": 90, "works": ["storehouse", "watch_post"], "priority": "investment", "wisdoms": ["pride_in_work", "respect_what_others_build"]},
	# All for one: everything shared, every door open.
	"commons": {"load": "grain", "founders": "balanced", "compact": "communal", "grants": "equal", "relief": true, "ask": "needs", "homes": true, "welcome": "all", "give": "all", "callings": "covered",
		"call": "ask", "food_call": "ask", "woods": "coppice", "breakers": "talk", "trade": "needs", "food_days": 90, "works": ["storehouse"], "priority": "cooperation", "wisdoms": ["endure_together", "prepare_for_hard_times"]},
	# What a family makes is its own; the office does little, but keeps the land open.
	"free_hand": {"load": "mixed", "founders": "calling", "compact": "private", "homes": true, "welcome": "all", "callings": "all", "band": "fight",
		"wisdoms": ["respect_what_others_build", "pride_in_work"]},
	# A strong office: it takes, it fines, it drills, and few are let in.
	"iron_hand": {"load": "tools", "founders": "land", "compact": "shared", "food_rate_up": 1, "hold": 0.5, "reserve": 30, "ask": "main", "homes": true, "welcome": "skill",
		"call": "levy", "food_call": "levy", "wagons": true, "woods": "coppice", "breakers": "fine", "trade": "needs", "food_days": 120, "works": ["watch_post", "storehouse", "watch_post"], "drill": "regular", "band": "fight", "toll": 0.1, "wisdoms": ["prepare_for_hard_times", "pride_in_work"]},
	# A city as fast as it will go.
	"boomer": {"load": "timber", "founders": "balanced", "compact": "shared", "ask": "needs", "homes": true, "welcome": "all", "give": "spare", "callings": "all",
		"call": "buy", "food_call": "levy", "wagons": true, "trade": "needs", "food_days": 60, "works": ["storehouse", "meeting_hall"], "priority": "housing", "wisdoms": ["endure_together", "pride_in_work"]},
	# A people before a place: families follow their callings, and newcomers must share their ways.
	"tradition": {"load": "mixed", "founders": "calling", "compact": "shared", "grants": "in_need", "ask": "needs", "homes": true, "welcome": "kin", "give": "all", "callings": "all",
		"call": "ask", "food_call": "ask", "woods": "plant", "breakers": "talk", "food_days": 90, "works": ["meeting_hall"], "priority": "cooperation", "speaker": true, "wisdoms": ["endure_together", "pride_in_work"]},
}

# A site's plenty, against the ordinary site of the pool (its upper quarter; divergence_check --survey, 240 sites).
const PLENTY_AT: Dictionary = {"farmland": 0.225, "woods": 0.207, "stone": 0.012}
# Land with none of it at half that strength is grazed.
const PLENTY_LEAST: float = 0.5
# The good each kind of land gives, the trade that takes it, and the part of the families a player who lives off
# it wants at that work.
const LIVING: Dictionary = {
	"farmland": {"good": "food", "trade": "farm", "part": 0.65, "load": "grain"},
	"woods": {"good": "wood", "trade": "woodcutter", "part": 0.3, "load": "tools"},
	"stone": {"good": "stone_blocks", "trade": "quarry", "part": 0.25, "load": "tools"},
	"grazing": {"good": "wool", "trade": "herder", "part": 0.25, "load": "grain"},
}
const NEIGHBOURS: Array[Array] = [["Ashford", 900, 45.0], ["Millbridge", 2400, 80.0], ["Corran", 600, 100.0], ["Highmarket", 5200, 170.0]]
const HOMES_ROOM: int = 3
const DEAL_UNITS: int = 4

static func is_style(policy: String) -> bool:
	return policy.begins_with(PREFIX)

static func get_style(policy: String) -> Dictionary:
	return STYLES[policy.trim_prefix(PREFIX)]

# The land's plenty: a key of LIVING.
static func read_land(land: Dictionary) -> String:
	var best: String = "grazing"
	var most: float = PLENTY_LEAST
	for kind: String in PLENTY_AT:
		# Ten times the ordinary stone is still one quarry's worth of reason: enough is enough.
		var plenty: float = minf(2.0, float(land.get(kind, 0.0)) / float(PLENTY_AT[kind]))
		if plenty > most:
			most = plenty
			best = kind
	return best

# --- Before the first day ---------------------------------------------------------------------------------

# The same for every style: what a real founding turns on, and the nation's nearest towns, which the harness
# has no world map to find. The site's seed sets what each has plenty of and lacks.
static func set_the_world(city: City, site_seed: int) -> void:
	city.commissions_enabled = true
	if not NationCoin.is_on(city):
		return
	var towns: Array[Dictionary] = []
	for index in range(NEIGHBOURS.size()):
		var town: WorldMapData.Settlement = WorldMapData.Settlement.new()
		town.id = absi(hash([site_seed, index])) % 1000000
		town.name = NEIGHBOURS[index][0]
		town.population = NEIGHBOURS[index][1]
		towns.append(NationTrade.describe_town(town, float(NEIGHBOURS[index][2]) * RegionalTerrain.TILE_WORLD_UNITS))
	city.nation["towns"] = towns
	city.nation["offers"] = []
	city.nation["journeys"] = []
	city.nation["news"] = ""

static func found(city: City, style: Dictionary, living: String) -> void:
	var load_id: String = str(style.get("load", FoundingLoad.DEFAULT))
	FoundingLoad.apply(city, str(LIVING[living]["load"]) if load_id == "land" else load_id)
	TownCompact.set_preset(city, str(style.get("compact", EconomyBalance.DEFAULT_COMPACT_PRESET)))
	if style.has("food_rate_up"):
		TownCompact.change_rate(city, TownCompact.FOOD, int(style["food_rate_up"]))
	if style.has("reserve"):
		TownCommons.set_reserve_days(city, int(style["reserve"]))
	if style.has("grants"):
		TownCommons.set_grants(city, str(style["grants"]))
	if style.has("priority"):
		city.influence.set_priority(str(style["priority"]))
	FoundingPreparation.apply(city, choose_trades(city, str(style.get("founders", "")), living))

# The founders' trades: "calling" leaves each to its own; "balanced" is a toolmaker, a woodcutter and farmers;
# "land" puts one more at the land's own work where founders can take it up. The family it suits best goes first.
static func choose_trades(city: City, how: String, living: String) -> Dictionary:
	var choices: Dictionary = {}
	if how == "" or how == "calling":
		return choices
	var slots: Array[String] = ["toolmaker", "woodcutter"]
	var trade: String = str(LIVING[living]["trade"])
	if how == "land" and trade != "farm" and FoundingPreparation.TRADES.has(trade):
		slots.append(trade)
	while slots.size() < city.households.size():
		slots.append("farm")
	var free: Array[Household] = city.households.duplicate()
	for slot: String in slots:
		if free.is_empty():
			break
		var best: Household = free[0]
		for household: Household in free:
			if get_fit(household, slot) > get_fit(best, slot):
				best = household
		choices[best.id] = slot
		free.erase(best)
	return choices

static func get_fit(household: Household, trade: String) -> int:
	var quality: String = household.get_match_quality(trade)
	return 1 if quality == CultureEffects.MATCH_GOOD else (-1 if quality == CultureEffects.MATCH_POOR else 0)

# --- The week ---------------------------------------------------------------------------------------------

static func act(city: City, day: int, style: Dictionary, living: String, note: Callable) -> void:
	if style.is_empty():
		return
	answer_petitions(city, style, note)
	if TownPetitions.is_council_open(city):
		sit_in_council(city, style, note)
	ask_for_work(city, style, living, note)
	if style.get("homes", false):
		open_home_land(city, note)
	keep_at_work(city, style, living, note)
	if style.get("relief", false) and not city.commons_relief:
		TownCommons.set_relief(city, true)
		note.call("relief_work")
	mind_the_woods(city, style, note)
	call_on_stores(city, style, note)
	send_wagons(city, style, note)
	commission(city, style, note)
	guard(city, style, note)
	if style.has("toll") and NationCoin.is_on(city) and not is_equal_approx(CommunityLevers.get_toll(city), float(style["toll"])):
		CommunityLevers.set_toll(city, float(style["toll"]))
		note.call("toll")
	if day % 28 == 0:
		trade(city, style, living, note)

static func get_eating(city: City) -> float:
	return maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))

static func get_food_days(city: City) -> float:
	return float(int(city.resources.get("food", 0))) / get_eating(city)

static func answer_petitions(city: City, style: Dictionary, note: Callable) -> void:
	for record: Dictionary in city.petitions.duplicate():
		var kind: String = str(record["kind"])
		var answers: Array = TownPetitions.ANSWERS[kind]
		var choice: String = answers[0] if says_yes(city, style, record) else answers[1]
		if TownPetitions.answer(city, int(record["id"]), choice):
			note.call("petition_%s_%s" % [kind, choice])

static func says_yes(city: City, style: Dictionary, record: Dictionary) -> bool:
	match str(record["kind"]):
		TownPetitions.RELIEF:
			var after: float = float(TownLedger.get_community(city, "food") - int(record["amount"]))
			return style.get("give", "") == "all" or (style.get("give", "") == "spare" and after >= 30.0 * get_eating(city))
		TownPetitions.NEWCOMER:
			return lets_in(city, style, record)
		TownPetitions.SETTLER:
			return bool(style.get("homes", false)) and (style.get("welcome", "") == "all" or get_food_days(city) >= 45.0)
		TownPetitions.CALLING:
			if style.get("callings", "") == "all":
				return true
			var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
			if str(cost["good"]) == TownInfluence.ACTIVITY_FOOD:
				return float(cost["after"]) >= 1.1
			return bool(cost["covered"])
	return true

static func lets_in(city: City, style: Dictionary, record: Dictionary) -> bool:
	var how: String = str(style.get("welcome", ""))
	if how == "all":
		return true
	if get_food_days(city) < 30.0 or int(city.resources.get("households_considering_departure", 0)) > 0:
		return false
	if how == "fed":
		return true
	var newcomer: Household = city.get_household_by_id(int(record["household"]))
	if newcomer == null:
		return false
	if how == "skill":
		return not TownPetitions.get_brings(city, newcomer, FamilyInitiative.get_holding(city, newcomer)).is_empty()
	return shares_ways(city, newcomer)

# Holds at least one of the three values commonest in the town.
static func shares_ways(city: City, newcomer: Household) -> bool:
	var profiles: Array = []
	for household: Household in city.households:
		if household != newcomer and household.has_values():
			profiles.append(household.values)
	if profiles.is_empty() or not newcomer.has_values():
		return true
	var counts: Dictionary = CultureValues.count_values(profiles)
	var common: Array = counts.keys()
	common.sort_custom(func(a, b) -> bool: return str(a) < str(b) if int(counts[a]) == int(counts[b]) else int(counts[a]) > int(counts[b]))
	return common.slice(0, 3).any(func(value) -> bool: return CultureValues.has_value(newcomer.values, str(value)))

static func sit_in_council(city: City, style: Dictionary, note: Callable) -> void:
	if style.has("hold") and TownCompact.is_set(city):
		var target: float = float(style["hold"]) if city.council_season == 2 else (1.0 if city.council_season == 0 else TownRelease.get_release(city))
		var steps: int = roundi((target - TownRelease.get_release(city)) / EconomyBalance.RELEASE_STEP)
		if steps != 0:
			TownRelease.change_release(city, steps)
			note.call("council_release")
	for wisdom: String in style.get("wisdoms", []):
		if GuidingWisdom.choose(city, wisdom):
			note.call("council_wisdom")
			break
	if style.get("speaker", false) and TownRegard.can_appoint(city) and TownRegard.get_speaker(city) == null:
		var candidates: Array[Household] = TownRegard.get_candidates(city)
		if not candidates.is_empty() and TownRegard.appoint(city, candidates[0]):
			note.call("speaker")
	TownPetitions.close_council(city)
	note.call("council")

static func ask_for_work(city: City, style: Dictionary, living: String, note: Callable) -> void:
	if not style.has("ask"):
		return
	var food: String = TownInfluence.ACTIVITY_FOOD
	var tools: String = TownInfluence.ACTIVITY_TOOLS
	var wood: String = TownInfluence.ACTIVITY_WOOD
	var days: float = get_food_days(city)
	if FamilyInitiative.get_food_ratio(city) < 1.0 and days < float(style["food_days"]):
		ask(city, food, 2, note)
	if FamilyInitiative.count_producers(city, tools) == 0 and int(city.resources["tools"]) < 20:
		ask(city, tools, 1, note)
	if float(int(city.resources["wood"])) < FamilyInitiative.get_wood_need(city):
		ask(city, wood, 1, note)
	# The land's own work, once nobody will go hungry for it.
	var main: Dictionary = LIVING[living]
	var hands: int = FamilyInitiative.count_producers(city, str(main["good"]))
	if style["ask"] == "main" and days >= 45.0 and float(hands) < float(main["part"]) * float(city.households.size()):
		ask(city, str(main["good"]), 1, note)

static func ask(city: City, good: String, wanted: int, note: Callable) -> void:
	if not FocusedAppeal.is_active(city, good) and FocusedAppeal.make(city, good, wanted):
		note.call("ask_" + good)

static func open_home_land(city: City, note: Callable) -> void:
	if HomeSites.count_room(city) >= HOMES_ROOM:
		return
	var best: Vector2i = HomeSites.find_home_block(city)
	if best.x >= 0 and HomeSites.mark(city, best, best + Vector2i(6, 6), HomeSites.LAND_PERMITTED) > 0:
		note.call("home_land")

static func keep_at_work(city: City, style: Dictionary, living: String, note: Callable) -> void:
	if not style.has("kept"):
		return
	var trades: Array[String] = ["toolmaker"]
	if style["kept"] == "main" and str(LIVING[living]["trade"]) != "farm":
		trades.append(str(LIVING[living]["trade"]))
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and not household.kept_at_work and trades.has(BuildingTiers.get_base_type(holding.type)):
			KeptAtWork.set_kept(household, true)
			note.call("keep_at_work")

static func mind_the_woods(city: City, style: Dictionary, note: Callable) -> void:
	if not style.has("woods"):
		return
	if city.common_woods.has("caught"):
		CommonWoods.answer(city, str(style["breakers"]))
		note.call("woods_answer")
	if CommonWoods.get_rule(city) == CommonWoods.FREE and not CommonWoods.get_cards(city).is_empty():
		CommonWoods.set_rule(city, str(style["woods"]))
		note.call("woods_rule")

static func call_on_stores(city: City, style: Dictionary, note: Callable) -> void:
	var good: String = CommonCall.find(city)
	var how: String = str(style.get("food_call" if good == "food" else "call", ""))
	if good != "" and how != "" and CommonCall.answer(city, good, how) > 0:
		note.call("call_%s_%s" % [good, how])

static func send_wagons(city: City, style: Dictionary, note: Callable) -> void:
	if not style.has("wagons"):
		return
	var idea: Dictionary = WagonTrain.get_suggestion(city)
	var leaders: Array[Household] = WagonTrain.get_candidates(city) if not idea.is_empty() else ([] as Array[Household])
	if not leaders.is_empty() and WagonTrain.send(city, str(idea["give"]), str(idea["get"]), int(idea["wagons"]), leaders[0].id):
		note.call("wagons_for_" + str(idea["get"]))

# Its works in turn, one at a time, once the first months are past; twice in the list, two of them.
static func commission(city: City, style: Dictionary, note: Callable) -> void:
	if city.construction.day < 60 or not TownCommissions.is_on(city) or TownCommissions.count_open(city) > 0:
		return
	var counted: Dictionary = {}
	for work: String in style.get("works", []):
		counted[work] = int(counted.get(work, 0)) + 1
		# The second storehouse or post waits for a town that needs it.
		if int(counted[work]) > 1 and city.households.size() < 12 * (int(counted[work]) - 1):
			return
		var have: int = city.buildings.filter(func(b: Building) -> bool: return b.type == work).size() + city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.building_type == work).size()
		if have >= int(counted[work]) or not TownCommissions.get_works(city).has(work):
			continue
		var area: String = TownCommissions.EDGE if work == Building.BUILDING_WATCH_POST else TownCommissions.HOMES
		if TownCommissions.get_sites(city, work, TownCommissions.get_area(city, area)).is_empty():
			area = TownCommissions.ANYWHERE
		if not TownCommissions.commission(city, work, area).is_empty():
			note.call("commission_" + work)
		return

static func guard(city: City, style: Dictionary, note: Callable) -> void:
	if style.has("drill") and city.defense.drill != str(style["drill"]):
		city.defense.set_training({"drill": style["drill"]})
		note.call("drill")
	if style.get("band", "") == "fight" and city.defense.is_band_coming() and city.defense.call_militia():
		note.call("militia")

# --- Trade with the neighbours ----------------------------------------------------------------------------

# Once a month, up to a few carts, each a fair offer the town at the other end would take: what is short first,
# food above all, and then, for one who lives by it, the land's plenty for coin.
static func trade(city: City, style: Dictionary, living: String, note: Callable) -> void:
	if not style.has("trade") or not NationTrade.is_on(city):
		return
	var wants: Array[String] = []
	if get_food_days(city) + get_coming(city, "food") / get_eating(city) < float(style["food_days"]):
		wants.append("food")
	if TownLedger.get_community(city, "tools") + int(get_coming(city, "tools")) < city.buildings.size() / 2:
		wants.append("tools")
	if float(TownLedger.get_community(city, "wood")) + get_coming(city, "wood") < FamilyInitiative.get_wood_need(city):
		wants.append("wood")
	for good: String in wants:
		var deal: Dictionary = find_deal(city, good, wants, style)
		if send_cart(city, deal):
			note.call("cart_for_" + good)
	if style["trade"] == "plenty":
		var main: String = str(LIVING[living]["good"])
		if not wants.has(main) and get_spare(city, main, style) > 0:
			if send_cart(city, find_best(city, main, get_spare(city, main, style), NationCoin.COIN)):
				note.call("cart_sells_" + main)

static func get_coming(city: City, good: String) -> float:
	var units: int = 0
	for journey: Dictionary in city.nation.get("journeys", []):
		units += int(journey["get_amount"]) if str(journey["get"]) == good else 0
	return float(units)

# What the community could part with, leaving it what it lives on.
static func get_spare(city: City, good: String, style: Dictionary) -> int:
	var held: int = TownLedger.get_community(city, good)
	match good:
		"food":
			return maxi(0, held - int(float(style["food_days"]) * get_eating(city)))
		"wood":
			var need: float = FamilyInitiative.get_wood_need(city)
			return maxi(0, held - int(need + FamilyInitiative.get_wood_margin(need)))
		"tools":
			return maxi(0, held - maxi(10, city.buildings.size() / 2))
	return held

# The most of a good to be had for any one thing the community can spare, at worth.
static func find_deal(city: City, good: String, short: Array[String], style: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for give: String in NationTrade.get_givable(city):
		if give == good or short.has(give) or ForeignCoin.is_foreign(give):
			continue
		var deal: Dictionary = find_best(city, give, get_spare(city, give, style), good)
		if not deal.is_empty() and (best.is_empty() or int(deal["get_amount"]) > int(best["get_amount"])):
			best = deal
	return best

static func find_best(city: City, give: String, spare: int, good: String) -> Dictionary:
	var best: Dictionary = {}
	var amount: int = mini(spare, DEAL_UNITS * NationTrade.get_step(city, give))
	var towns: Array = NationTrade.get_towns(city)
	for index in range(towns.size()):
		var get_amount: int = NationTrade.get_most(city, towns[index], give, amount, good) if amount > 0 else 0
		if get_amount > int(best.get("get_amount", 0)):
			best = {"town": index, "give": give, "give_amount": amount, "get": good, "get_amount": get_amount}
	return best

# As the player's own offer on the Trade page.
static func send_cart(city: City, deal: Dictionary) -> bool:
	if deal.is_empty():
		return false
	city.nation["draft"] = deal
	return NationTrade.send_draft(city)
