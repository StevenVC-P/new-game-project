class_name TownRule
extends RefCounted

# How a town is run by someone with a view of how people should live: each week, through the controls the player has and
# no others. A leader the player sends to keep a town rules by it (TownSteward, from its family's values), and so do the
# stand-in players of the simulations (tests/sim/playstyles.gd; docs/PLAYSTYLES.md).
#
# - The view: an answer to each of five questions (QUESTIONS); MIDDLE on any left open.
# - The living: what the town is built on (LIVING), if anything.

# What a player does who leans no way. The levers:
# "load": the wagons. "compact": the share of work the community takes; "hold": the release from autumn to
# spring; "reserve": the table's days kept back; "grants", "relief"; "priority"; "wisdoms".
# "ask": asks for work that runs short. "keep": keeps the toolmaker (and the living's trade) at it.
# "welcome": who is let in: "all", "fed" (30 days of food, or open ground that would feed them), "kin" (fed, and shares the
# town's ways).
# "give": relief petitions: "all", "spare", "". "callings": "all", "covered" (while others cover its work).
# "call": how the families' stores are called on, "food_call" for food. "woods", "breakers".
# "trade": carts to the neighbours: "needs" for what is short, "plenty" sells what is spare for coin too, "" none;
# "wagons". "food_days": the food it wants in hand; below "buy_below" it buys. "works": commissioned in turn.
# "drill"; "fight": calls the militia; "toll"; "speaker". "failing": the answer when crops fail (TownWeather).
# "demands": what an angry town is told (TownMood). "restrained": false takes without a thought for trust. "tenure": who owns the workshops, else it follows from the rest.
const MIDDLE: Dictionary = {"load": "mixed", "compact": "shared", "grants": "none", "ask": true, "keep": true, "welcome": "fed", "give": "spare", "callings": "covered", "call": "buy", "food_call": "ask",
	"woods": "coppice", "breakers": "talk", "trade": "needs", "wagons": true, "food_days": 90, "buy_below": 30, "works": ["storehouse"], "wisdoms": ["endure_together"], "failing": "save", "demands": "grant"}

const QUESTIONS: Dictionary = {
	# Who owns what's made?
	"own": {
		"family": {"compact": "private", "grants": "none", "give": "", "call": "buy", "food_call": ""},
		"common": {"compact": "communal", "grants": "equal", "relief": true, "give": "all"},
	},
	# Who decides?
	"decide": {
		"families": {"ask": false, "keep": false, "callings": "all", "call": "", "food_call": "", "woods": "", "failing": "leave", "wisdoms": ["respect_what_others_build"]},
		"office": {"callings": "", "demands": "refuse", "call": "levy", "food_call": "levy", "breakers": "fine", "hold": 0.5, "toll": 0.1, "wisdoms": ["prepare_for_hard_times"]},
	},
	# Who belongs?
	"belong": {
		"anyone": {"welcome": "all"},
		"ours": {"welcome": "kin", "speaker": true, "failing": "rites"},
	},
	# What's a good life?
	"good": {
		"growth": {"load": "timber", "priority": "investment", "food_days": 45, "settlers": "eager", "works": ["storehouse", "meeting_hall"], "wisdoms": ["pride_in_work"]},
		"security": {"load": "grain", "priority": "food", "reserve": 60, "food_days": 240, "buy_below": 120, "works": ["storehouse", "storehouse"], "wisdoms": ["prepare_for_hard_times"]},
	},
	# How do we treat outsiders?
	"outsiders": {
		"trade": {"trade": "plenty", "buy_below": 90, "toll": 0.05},
		"apart": {"trade": "", "wagons": false},
		"arm": {"works": ["watch_post", "storehouse", "watch_post"], "drill": "regular", "fight": true},
	},
}

# What someone who answers so believes, on the families' own scale of 1 to 3: it decides which laws they make, what they
# raise and what they have the town swear to. A keeper goes by what its family believes instead (TownSteward).
const BELIEFS: Dictionary = {
	"own": {"family": {"private_holdings": 2, "self_reliant": 1}, "common": {"common_stores": 2, "sharing": 2, "egalitarian": 1}},
	"decide": {"families": {"self_governing": 2, "free_spirited": 1}, "office": {"hierarchical": 2, "lawful": 1}},
	"belong": {"anyone": {"welcoming": 2, "cosmopolitan": 1}, "ours": {"clannish": 2, "traditionalist": 1}},
	"good": {"growth": {"industrious": 1, "daring": 1, "acquisitive": 1}, "security": {"cautious": 2, "steady": 1}},
	"outsiders": {"trade": {"road": 1, "coin_minded": 2}, "apart": {"insular": 2, "simple_living": 1}, "arm": {"martial": 2, "defenders": 2}},
}

# Ten views with an answer to every question, each somebody's honest attempt at a good town. Any two differ
# on two questions or more. With the ten livings below: a hundred ways to play (owner, 2026-12-25).
const VIEWS: Dictionary = {
	# We hold it together, and need no one else.
	"commune": {"own": "common", "decide": "families", "belong": "anyone", "good": "security", "outsiders": "apart"},
	# Bring what you have. There is work, and a road out for what we make.
	"open_house": {"own": "common", "decide": "families", "belong": "anyone", "good": "growth", "outsiders": "trade"},
	# What a family makes is its own, and nobody's business.
	"free_town": {"own": "family", "decide": "families", "belong": "anyone", "good": "growth", "outsiders": "apart"},
	# As our grandparents did.
	"old_ways": {"own": "family", "decide": "families", "belong": "ours", "good": "security", "outsiders": "apart"},
	# One store, one word, one wall.
	"strong_office": {"own": "common", "decide": "office", "belong": "ours", "good": "security", "outsiders": "arm"},
	# The office makes the town rich, and the families with it.
	"merchant_lord": {"own": "family", "decide": "office", "belong": "anyone", "good": "growth", "outsiders": "trade"},
	# Land is for those who can hold it.
	"march": {"own": "family", "decide": "office", "belong": "ours", "good": "growth", "outsiders": "arm"},
	# Our craft, our members, our price.
	"guild": {"own": "family", "decide": "families", "belong": "ours", "good": "growth", "outsiders": "trade"},
	# Whoever comes through the gate is safe behind it.
	"refuge": {"own": "family", "decide": "families", "belong": "anyone", "good": "security", "outsiders": "arm"},
	# Nobody starves under this roof: the office sees to it.
	"provider": {"own": "common", "decide": "office", "belong": "anyone", "good": "security", "outsiders": "trade"},
}
const LEANS_NO_WAY: String = "middle"

# What a town may be built on: the good it gives, the trade that takes it, the part of the families the player
# wants at that work, and the wagons that suit it. Only the first five and bricks can be
# asked of families; the other four are ordered, where the town gives orders (meta "town_orders"). Fish
# and game are food to the game's controls, so no player can yet choose to live by them apart from grain.
const LIVING: Dictionary = {
	"grain": {"good": "food", "trade": "farm", "part": 0.65, "load": "grain"},
	"timber": {"good": "wood", "trade": "woodcutter", "part": 0.3, "load": "tools"},
	"stone": {"good": "stone_blocks", "trade": "quarry", "part": 0.25, "load": "tools"},
	"herds": {"good": "wool", "trade": "herder", "part": 0.25, "load": "grain"},
	"tools": {"good": "tools", "trade": "toolmaker", "part": 0.25, "load": "timber"},
	"carving": {"good": "carved_goods", "trade": "carver", "part": 0.25, "load": "timber"},
	"bricks": {"good": "bricks", "trade": "brickworks", "part": 0.2, "load": "timber"},
	"lime": {"good": "lime", "trade": "lime_kiln", "part": 0.2, "load": "timber"},
	"masonry": {"good": "cut_stone", "trade": "stonecutter", "part": 0.2, "load": "tools"},
	"statues": {"good": "statues", "trade": "sculptor", "part": 0.2, "load": "tools"},
}
const HOMES_ROOM: int = 3
# Tools kept for each building before any are sold, and the part of the wood needed below which it is bought: felling one's
# own keeps the toolmaker supplied, and families stop once carts bring it.
const TOOLS_KEPT_EACH: int = 3
const WOOD_BOUGHT_BELOW: float = 0.2
const DEAL_UNITS: int = 4
# How long a new farm needs, with its field to break and a season to grow.
const DAYS_TO_HARVEST: float = 120.0

# The levers of someone who answers so, building on `living` ("" for no one trade).
# What a ruler who keeps the town's word does for each aim it swore (TownCharter), whatever it would do otherwise. "all"
# lets in everyone; "creed" those who hold what the founders held, and others while enough do.
const FOR_AIM: Dictionary = {
	"our_ways": {"welcome": "creed"}, "open_gate": {"welcome": "all"}, "no_landlord": {"tenure": TownTenure.FAMILIES, "landlords": false},
	"light_hand": {"light_hand": true}, "ready": {"drill": "regular"}, "none_want": {"give": "all", "buy_below": 60},
	"full_store": {"food_days": 150, "buy_below": 75},
}
# Two aims no town can keep both of.
const CLASHING: Array = [["our_ways", "open_gate"]]

# The careless and the bold don't heed it ("heeds").
static func keep_word(city: City, style: Dictionary) -> Dictionary:
	if not bool(style.get("heeds", true)) or not TownCharter.is_sworn(city):
		return style
	var kept: Dictionary = style.duplicate()
	for aim: Dictionary in TownCharter.get_aims(city):
		var levers: Dictionary = FOR_AIM.get(str(aim["id"]), {})
		for lever: String in levers:
			kept[lever] = maxi(int(style.get(lever, 0)), int(levers[lever])) if lever in ["food_days", "buy_below"] else levers[lever]
	if kept.has("light_hand"):
		for lever: String in ["call", "food_call"]:
			if str(kept.get(lever, "")) == CommonCall.LEVY:
				kept[lever] = CommonCall.ASK
	return kept

# Whether letting a family in leaves enough who hold the founders' first belief.
static func keeps_creed(city: City, newcomer: Household) -> bool:
	var creed: String = str(city.charter.get("creed", ""))
	if creed == "" or HouseholdCharacter.get_strength(newcomer, creed) > 0:
		return true
	var others: Array = city.households.filter(func(household: Household) -> bool: return household != newcomer)
	var holders: int = others.filter(func(household: Household) -> bool: return HouseholdCharacter.get_strength(household, creed) > 0).size()
	return float(holders) >= EconomyBalance.LEADER_CREED_MARGIN * float(others.size() + 1)

static func build_style(answers: Dictionary, living: String = "") -> Dictionary:
	var style: Dictionary = MIDDLE.duplicate(true)
	var wisdoms: Array = []
	style["beliefs"] = {}
	for question: String in QUESTIONS:
		if answers.has(question):
			(style["beliefs"] as Dictionary).merge(BELIEFS[question][answers[question]])
			var levers: Dictionary = QUESTIONS[question][answers[question]]
			for wisdom: String in levers.get("wisdoms", []):
				if not wisdoms.has(wisdom):
					wisdoms.append(wisdom)
			style.merge(levers, true)
	style["wisdoms"] = wisdoms if not wisdoms.is_empty() else MIDDLE["wisdoms"]
	if living != "":
		style["main"] = living
		style["load"] = LIVING[living]["load"]
	return style

# What a leader's own beliefs add to the town's wishes, for something each belief feels so about.
static func will(beliefs: Dictionary, felt: Dictionary) -> float:
	var lean: float = 0.0
	for value: String in felt:
		lean += float(felt[value]) * float(beliefs.get(value, 0))
	return lean * EconomyBalance.LEADER_WILL

# --- The week ---------------------------------------------------------------------------------------------

static func act(city: City, day: int, own_style: Dictionary, note: Callable) -> void:
	DayRunner.run_all(get_act_parts(city, day, own_style, note))

# The week's round, a matter at a time, so that a keeper's never holds up a frame (DayRunner).
static func get_act_parts(city: City, day: int, own_style: Dictionary, note: Callable) -> Array:
	# One who looks in only every few weeks ("every").
	if own_style.is_empty() or (day / 7) % int(own_style.get("every", 1)) != 0:
		return []
	var style: Dictionary = keep_word(city, own_style)
	var parts: Array = [mind_the_take, answer_petitions, sit_if_open, ask_for_work, open_home_land, make_law, settle_the_city, begin_work, open_quarter, keep_at_work, give_relief, mind_the_woods, raise_stones, meet_the_weather, hear_the_families, settle_feuds, settle_ground, settle_tenure, keep_the_charter, put_by_for_settlers, call_on_stores, send_wagons, commission_unless_stretched, guard, keep_a_master, mind_the_toll]
	if day % 28 == 0:
		parts.append(trade)
	return parts.map(func(part: Callable) -> Callable: return part.bind(city, style, note))

static func mind_the_take(city: City, style: Dictionary, note: Callable) -> void:
	if style.get("light_hand", false) and TownCompact.is_set(city) and TownMood.get_take(city) > 0.4001:
		TownMood.lower_take(city, 1)
		note.call("take_lowered")

static func sit_if_open(city: City, style: Dictionary, note: Callable) -> void:
	if TownPetitions.is_council_open(city):
		sit_in_council(city, style, note)

static func make_law(city: City, style: Dictionary, note: Callable) -> void:
	if (city.laws.get("asked", {}) as Dictionary).is_empty():
		return
	var law: String = TownLaws.get_best(city, style.get("beliefs", {}))
	TownLaws.act(city, {"do": "make" if law != "" else "leave", "law": law})
	note.call("law_" + law if law != "" else "law_none")

# Whose a market town's stalls are, who has a say in a city, a quarter that has risen over it, where a great city's bread comes from, and what holds a realm together.
static func settle_the_city(city: City, style: Dictionary, note: Callable) -> void:
	for done: String in [CitySay.rule(city, style.get("beliefs", {})), CityBread.rule(city, style.get("beliefs", {})), TownStalls.rule(city, style.get("beliefs", {})), RealmTies.rule(city, style.get("beliefs", {}))]:
		if done != "":
			note.call(done)

static func begin_work(city: City, style: Dictionary, note: Callable) -> void:
	if GreatWorks.get_notices(city).is_empty():
		return
	var work: Array = GreatWorks.get_best(city, style.get("beliefs", {}))
	GreatWorks.act(city, {"do": "begin", "work": work[0], "quarter": work[1]} if not work.is_empty() else {"do": "later"})
	note.call("work_" + str(work[0]) if not work.is_empty() else "work_none")

static func open_quarter(city: City, _style: Dictionary, note: Callable) -> void:
	if TownQuarters.is_wanted(city) and not TownQuarters.open(city, TownQuarters.get_best_side(city)).is_empty():
		note.call("quarter")

static func give_relief(city: City, style: Dictionary, note: Callable) -> void:
	if style.get("relief", false) and not city.commons_relief:
		TownCommons.set_relief(city, true)
		note.call("relief_work")

static func commission_unless_stretched(city: City, style: Dictionary, note: Callable) -> void:
	if not is_stretched(city, style):
		commission(city, style, note)

static func mind_the_toll(city: City, style: Dictionary, note: Callable) -> void:
	if style.has("toll") and NationCoin.is_on(city) and not is_equal_approx(CommunityLevers.get_toll(city), float(style["toll"])):
		CommunityLevers.set_toll(city, float(style["toll"]))
		note.call("toll")

# Who may learn follows who owns what's made and who decides; a town that stands apart sends for no one.
static func keep_a_master(city: City, style: Dictionary, note: Callable) -> void:
	if not TownMasters.is_on(city) or not style.get("wagons", false):
		return
	var bid: Dictionary = TownMasters.get_part(city, "bid")
	if not bid.is_empty():
		var alone: bool = CraftWays.get_holders(city, str(bid["craft"])).size() == 1
		var answer: String = "match" if alone and get_food_days(city) >= float(style["food_days"]) else ("forbid" if alone and style.get("call", "") == "levy" else "choose")
		if TownMasters.answer_bid(city, answer):
			note.call("bid_" + answer)
	if TownMasters.get_master(city) != null:
		var record: Dictionary = TownMasters.get_part(city, "master")
		var candidates: Array = TownMasters.get_candidates(city)
		if str(record["teach"]) == TownMasters.PUPIL and int(record["pupil"]) < 0 and not candidates.is_empty() and TownMasters.choose_pupil(city, candidates[0]["household"].id):
			note.call("master_pupil")
		return
	if is_stretched(city, style) or not TownMasters.get_part(city, "offer").is_empty() or get_food_days(city) < 60.0 or TownMasters.get_crafts(city).is_empty():
		return
	var crafts: Array[String] = TownMasters.get_crafts(city)
	var wanted: String = ProductLines.get_converted(str(LIVING[style["main"]]["trade"])) if style.has("main") else ""
	if wanted != "" and not CraftWays.get_way(city, wanted).is_empty():
		return
	# As the card shows: no promise the community plainly can't keep. Short of food, it has the pupil's family pay.
	if TownLedger.get_community(city, "wood") < TownMasters.get_home_timber(city):
		return
	var months: float = float(TownLedger.get_community(city, "food")) / float(maxi(1, TownMasters.get_keep_cost(city, EconomyBalance.MASTER_PEOPLE, TownMasters.PLAIN)))
	var teach: String = TownMasters.OPEN if style.get("compact", "") == "communal" else (TownMasters.OWN if style.get("call", "") == "levy" else TownMasters.PUPIL)
	if teach == TownMasters.OWN and months < 12.0:
		teach = TownMasters.PUPIL
	# To compare the three on the same towns (--meta=masters_own, masters_pupil or masters_open).
	for fixed: String in TownMasters.TEACHING:
		if city.has_meta("masters_" + fixed):
			teach = fixed
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": wanted if crafts.has(wanted) else crafts[0], "teach": teach, "keep": TownMasters.PLAIN}
	if TownMasters.send(city):
		note.call("master_sent_for")

static func get_eating(city: City) -> float:
	return maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))

static func get_food_days(city: City) -> float:
	return float(int(city.resources.get("food", 0))) / get_eating(city)

static func answer_petitions(city: City, own_style: Dictionary, note: Callable) -> void:
	var style: Dictionary = keep_word(city, own_style)
	# A stand-in player who never answers, or only ever with no (tests/sim/playstyles.gd).
	if style.get("answers", "") == "silent":
		return
	for record: Dictionary in city.petitions.duplicate():
		var kind: String = str(record["kind"])
		var answers: Array = TownPetitions.ANSWERS[kind]
		var choice: String = answers[0] if style.get("answers", "") != "no" and says_yes(city, style, record) else answers[1]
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
			return get_food_days(city) >= (15.0 if style.get("settlers", "") == "eager" else 45.0) and (style.get("settlers", "") == "eager" or feeds_all(city))
		TownPetitions.CALLING:
			if style["callings"] != "covered":
				return style["callings"] == "all"
			var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
			if str(cost["good"]) == TownInfluence.ACTIVITY_FOOD:
				return float(cost["after"]) >= 1.1
			return bool(cost["covered"])
	return true

static func lets_in(city: City, style: Dictionary, record: Dictionary) -> bool:
	var how: String = str(style.get("welcome", ""))
	if how == "all":
		return true
	if get_food_days(city) < 30.0:
		return false
	var newcomer: Household = city.get_household_by_id(int(record["household"]))
	if newcomer == null:
		return false
	# A town that doesn't feed itself still has room for a family that would, if stores last until its first harvest.
	if not feeds_all(city) and (OpenFields.feeds(city, newcomer) <= newcomer.total_population or not lasts_to_harvest(city, newcomer)):
		return false
	return how == "fed" or (keeps_creed(city, newcomer) if how == "creed" else shares_ways(city, newcomer))

# Whether the stores cover what the town's own work falls short by, and all the newcomers eat, until their first
# harvest. Asking for that many days of everyone's food instead refused 114 families in six games of eight years whose own
# fields would have fed them, in towns where hardly anyone was hungry (docs/M1_BALANCE.md, section 14).
static func lasts_to_harvest(city: City, newcomer: Household) -> bool:
	var short: float = get_eating(city) * maxf(0.0, 1.0 - FamilyInitiative.get_food_ratio(city))
	var guests: float = float(city.get_food_consumption_for_population(newcomer.total_population))
	return float(int(city.resources.get("food", 0))) >= (short + guests) * DAYS_TO_HARVEST

# As the card says (TownPetitions.get_table_line): what stands in store hides a town that can't feed itself.
static func feeds_all(city: City) -> bool:
	return FamilyInitiative.get_food_ratio(city) >= 1.0

# Too few hands on the land for anything else to be asked of them, as the overview's food card warns. The careless and the
# bold don't heed it ("heeds").
static func is_stretched(city: City, style: Dictionary) -> bool:
	return bool(style.get("heeds", true)) and not feeds_all(city)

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
		var target: float = float(style["hold"]) if city.council_season == 2 else (1.0 if city.council_season == 0 and bool(style.get("restrained", true)) else TownRelease.get_release(city))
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

static func ask_for_work(city: City, style: Dictionary, note: Callable) -> void:
	if not style["ask"] and not style.has("main"):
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
	if not style.has("main") or is_stretched(city, style):
		return
	# The town's living, once nobody will go hungry for it.
	var main: Dictionary = LIVING[style["main"]]
	var hands: int = FamilyInitiative.count_producers(city, str(main["good"]))
	if days >= 45.0 and float(hands) < float(main["part"]) * float(city.households.size()):
		ask(city, str(main["good"]), 1, note)
		order(city, str(main["good"]), note)

# A living families can't be asked for is ordered instead (TownOrders), where the town may give orders.
static func order(city: City, good: String, note: Callable) -> void:
	if not TownOrders.is_on(city) or good in FamilyInitiative.ACTIVITIES or not TownOrders.get_order(city).is_empty() or not TownOrders.get_goods(city).has(good):
		return
	city.town_orders["draft"] = {"good": good, "amount": 10, "pays": NationCoin.COIN if TownOrders.can_pay_in_coin(city) and TownOrders.get_purse(city, NationCoin.COIN) > 0 else "food", "term": 720}
	if TownOrders.place(city):
		note.call("order_" + good)

static func ask(city: City, good: String, wanted: int, note: Callable) -> void:
	if not FocusedAppeal.is_active(city, good) and FocusedAppeal.make(city, good, wanted):
		note.call("ask_" + good)

static func open_home_land(city: City, _style: Dictionary, note: Callable) -> void:
	if HomeSites.count_room(city) >= HOMES_ROOM:
		return
	var best: Vector2i = HomeSites.find_home_block(city)
	if best.x >= 0 and HomeSites.mark(city, best, best + Vector2i(6, 6), HomeSites.LAND_PERMITTED) > 0:
		note.call("home_land")

# A stretched town keeps one of each such trade fed first, and an easy one keeps them all. The toolmaker makes no food,
# and neither does a town's only woodcutter: once it goes hungry it is kept too, or it leaves the axe for a garden and the
# tools end with the wood.
static func keep_at_work(city: City, style: Dictionary, note: Callable) -> void:
	if not style["keep"]:
		return
	var trades: Array[String] = ["toolmaker"]
	if style.has("main") and str(LIVING[style["main"]]["trade"]) != "farm":
		trades.append(str(LIVING[style["main"]]["trade"]))
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var trade: String = "" if holding == null else BuildingTiers.get_base_type(holding.type)
		var last_cutter: bool = holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_WOOD and FamilyInitiative.is_last_maker(city, TownInfluence.ACTIVITY_WOOD)
		if last_cutter and not household.kept_at_work and household.short_days_this_month > 0:
			KeptAtWork.set_kept(household, true)
			note.call("keep_at_work")
		elif household.kept_at_work and trades.has(trade) and is_stretched(city, style) and count_kept(city, trade) > 1:
			KeptAtWork.set_kept(household, false)
			note.call("let_go_from_work")
		elif holding != null and not household.kept_at_work and trades.has(trade) and not (is_stretched(city, style) and count_kept(city, trade) > 0):
			KeptAtWork.set_kept(household, true)
			note.call("keep_at_work")

static func count_kept(city: City, trade: String) -> int:
	return city.households.filter(func(household: Household) -> bool:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		return household.kept_at_work and holding != null and BuildingTiers.get_base_type(holding.type) == trade).size()

# What a year is remembered to have meant: what the town would say of it, and what this leader would.
static func raise_stones(city: City, style: Dictionary, note: Callable) -> void:
	if TownMonuments.is_loud(city):
		var says: String = TownMonuments.choose(city, style.get("beliefs", {}))
		TownMonuments.act(city, {"do": says})
		note.call("stone_" + says)

static func mind_the_woods(city: City, style: Dictionary, note: Callable) -> void:
	# A place to be left alone, or opened again: it goes with the more families.
	if LandWays.is_loud(city):
		LandWays.act(city, {"yes": LandWays.is_wanted(city)})
		note.call("land_answer")
	var land: Dictionary = LandCompanies.choose(city)
	if not land.is_empty():
		LandCompanies.act(city, land)
		note.call("land_%s_%s" % [land["part"], land["say"]])
	if style["woods"] == "":
		return
	if city.common_woods.has("caught"):
		CommonWoods.answer(city, str(style["breakers"]))
		note.call("woods_answer")
	if CommonWoods.get_rule(city) == CommonWoods.FREE and not CommonWoods.get_cards(city).is_empty():
		CommonWoods.set_rule(city, str(style["woods"]))
		note.call("woods_rule")

# When the crops fail: everyone out, the rites, or each family for itself. Rites the store can't pay for aren't held.
static func meet_the_weather(city: City, style: Dictionary, note: Callable) -> void:
	if TownShocks.can_answer(city):
		# Who would call everyone out for the crops would for a broken town.
		TownShocks.act(city, {"do": TownShocks.MEND if str(style.get("failing", TownWeather.LEAVE)) == TownWeather.SAVE_CROPS else TownShocks.LEAVE})
		if not TownShocks.can_answer(city):
			note.call("shock_" + str(TownShocks.get_shock(city)["answer"]))
	if not TownWeather.can_answer(city):
		return
	TownWeather.act(city, {"do": str(style.get("failing", TownWeather.LEAVE))})
	if not TownWeather.can_answer(city):
		note.call("weather_" + str(city.weather["answer"]))

# What a feud between great families brings a ruler to do: one who holds with law and rank rules for the family with more
# homes, one who holds with sharing pays for a feast if the store can bear it, and the rest leave families to themselves.
const FEUD_JUDGES: Dictionary = {"hierarchical": 1.0, "lawful": 1.0, "deferential": 0.5}
const FEUD_FEASTS: Dictionary = {"communal_labor": 1.0, "common_stores": 0.5, "sharing": 1.0, "charitable": 1.0, "festive": 1.0, "peaceable": 1.0}

# A quarrel over ground (GroundQuarrels), by what the ruler believes.
static func settle_ground(city: City, style: Dictionary, note: Callable) -> void:
	var how: String = GroundQuarrels.choose(city, style.get("beliefs", {}))
	if how != "":
		note.call("ground_%s_%s" % [GroundQuarrels.get_open(city)["kind"], how])
		GroundQuarrels.answer(city, how)

static func settle_feuds(city: City, style: Dictionary, note: Callable) -> void:
	if GreatFamilies.get_cards(city).is_empty():
		return
	var judges: float = will(style.get("beliefs", {}), FEUD_JUDGES)
	var feasts: float = will(style.get("beliefs", {}), FEUD_FEASTS)
	for key: String in GreatFamilies.get_table(city, "feuds").keys():
		var feud: Dictionary = GreatFamilies.get_table(city, "feuds")[key]
		if feud.has("left") or int(feud["feast"]) >= 0:
			continue
		var sides: Array = GreatFamilies.get_sides(key)
		var larger: int = sides[0] if GreatFamilies.get_homes(city, sides[0]).size() >= GreatFamilies.get_homes(city, sides[1]).size() else sides[1]
		if feasts > 0.0 and feasts >= judges and GreatFamilies.can_feast(city, key) and get_food_days(city) > float(style["food_days"]) * 0.5:
			GreatFamilies.answer(city, {"feud": key, "feast": true})
			note.call("feud_feast")
		elif judges > 0.0:
			GreatFamilies.answer(city, {"feud": key, "judge": larger})
			note.call("feud_judged")
		else:
			GreatFamilies.answer(city, {"feud": key, "leave": true})
			note.call("feud_left")

# Who owns the workshops (TownTenure): what is held in common is the town's where an office rules, the neighbours' where
# families do.
static func settle_tenure(city: City, style: Dictionary, note: Callable) -> void:
	if not TownTenure.is_on(city):
		return
	var common: bool = style.get("compact", "") == "communal"
	var way: String = str(style.get("tenure", TownTenure.FAMILIES if not common else (TownTenure.TOWN if style.get("call", "") == "levy" else TownTenure.NEIGHBOURS)))
	if way != TownTenure.get_way(city) and TownTenure.can_change(city):
		TownTenure.act(city, {"do": "way", "way": way})
		note.call("tenure_" + way)
	if not TownTenure.get_cards(city).is_empty():
		var forbids: bool = common or not bool(style.get("landlords", true))
		TownTenure.act(city, {"do": "limit", "limit": true} if forbids else {"do": "leave"})
		note.call("landlord_forbidden" if forbids else "landlord_let_be")

# What the town is for (TownCharter): what the founders put first, and later whatever most hold to. A line no one keeps
# is struck out.
# Stores for a town of their own (SettlersChest), where the player could send one: the bold all they can, the cautious none,
# and nobody while families here go hungry beside it.
static func put_by_for_settlers(city: City, style: Dictionary, note: Callable) -> void:
	if not SettlersChest.is_on(city) or not city.is_player_city() or TownSteward.is_kept(city) or city.households.size() < EconomyBalance.DAUGHTER_KEEPS:
		return
	# Hungry families beside a full store are no reason to stop: the chest takes only what the town can spare, and what
	# they lack is not in it.
	var hungry: bool = TownCommons.is_town_hungry(city, CommonCall.count_hungry(city)) and get_food_days(city) < float(style["food_days"])
	if SettlersChest.get_held(city, "food") > 0 and hungry:
		SettlersChest.open(city)
		note.call("chest_opened")
		return
	var pace: String = str({"eager": SettlersChest.ALL, "": SettlersChest.NONE}.get(str(style.get("settlers", "some")), SettlersChest.SOME))
	if hungry:
		pace = SettlersChest.NONE
	if pace != SettlersChest.get_pace(city):
		SettlersChest.act(city, {"do": "pace", "pace": pace})
		note.call("chest_" + pace)

static func keep_the_charter(city: City, style: Dictionary, note: Callable) -> void:
	var beliefs: Dictionary = style.get("beliefs", {})
	if not TownCharter.is_on(city) or city.households.is_empty():
		return
	if not TownCharter.is_sworn(city):
		var offers: Array[String] = TownCharter.get_offers(city)
		var wished: Dictionary = {}
		for id: String in offers:
			wished[id] = TownCharter.get_support(city, id) + will(beliefs, TownCharter.AIMS[id]["felt"])
		if not beliefs.is_empty():
			offers.sort_custom(func(a: String, b: String) -> bool: return a < b if is_equal_approx(wished[a], wished[b]) else float(wished[a]) > float(wished[b]))
		var chosen: Array[String] = []
		for id: String in offers:
			if chosen.size() < EconomyBalance.CHARTER_MOST_AT_FIRST and not CLASHING.any(func(pair: Array) -> bool: return pair.has(id) and chosen.any(func(other: String) -> bool: return pair.has(other))):
				chosen.append(id)
				TownCharter.act(city, {"do": "choose", "aim": id})
		TownCharter.act(city, {"do": "swear"})
		note.call("charter_sworn")
	elif not TownCharter.get_dead_letter(city).is_empty():
		TownCharter.act(city, {"do": "strike", "aim": str(TownCharter.get_dead_letter(city)["id"])})
		note.call("charter_struck")
	elif TownCharter.is_generation_due(city):
		TownCharter.act(city, {"do": "add", "aim": TownCharter.get_offers(city, 1)[0]})
		note.call("charter_added")

# An angry town's demand (TownMood).
static func hear_the_families(city: City, style: Dictionary, note: Callable) -> void:
	if TownMood.is_on(city) and not (city.mood["demand"] as Dictionary).is_empty():
		TownMood.act(city, {"do": str(style.get("demands", TownMood.GRANT))})
		note.call("demand_" + str(style.get("demands", TownMood.GRANT)))

static func call_on_stores(city: City, style: Dictionary, note: Callable) -> void:
	var good: String = CommonCall.find(city)
	var how: String = get_call(city, style, good)
	if how != "" and CommonCall.answer(city, good, how) > 0:
		note.call("call_%s_%s" % [good, how])

# How to call on the families' stores for `good`, "" to leave them be. It reads what each answer would bring, as the
# player's card shows it: a call that brings nothing only puts off the next one.
static func get_call(city: City, style: Dictionary, good: String) -> String:
	var how: String = str(style.get("food_call" if good == "food" else "call", ""))
	if good == "" or how == "":
		return ""
	if how == CommonCall.LEVY and not bool(style.get("restrained", true)):
		return how if int(CommonCall.get_forecast(city, good, how)["units"]) > 0 else ""
	# No sensible ruler levies a town that is already grumbling over it.
	if how == CommonCall.LEVY and TownMood.get_stage(city) > TownMood.CALM:
		how = CommonCall.ASK if good == "food" else CommonCall.BUY
	# Nor takes what most would give for the asking: a levy costs trust, and trust is what brings families here (GoodName).
	if how == CommonCall.LEVY and int(CommonCall.get_forecast(city, good, CommonCall.ASK)["units"]) >= ceili(CommonCall.get_want(city, good) * EconomyBalance.LEADER_ASK_ENOUGH):
		how = CommonCall.ASK
	# Nor levies twice in a year what nobody starves for: each one costs more trust than the last, and the card says so.
	if how == CommonCall.LEVY and good != "food" and CommonCall.count_calls(city, CommonCall.LEVY) > 0:
		how = CommonCall.ASK
	if how == CommonCall.BUY and int(CommonCall.get_forecast(city, good, how)["units"]) <= 0:
		how = CommonCall.ASK
	# Those who have it won't give, and others starve beside a full store: it is taken, whatever the town swore about it.
	if how == CommonCall.ASK and good == "food" and is_starving(city) and int(CommonCall.get_forecast(city, good, how)["units"]) < ceili(CommonCall.get_want(city, good) * EconomyBalance.LEADER_ASK_ENOUGH):
		how = CommonCall.LEVY
	return how if int(CommonCall.get_forecast(city, good, how)["units"]) > 0 else ""

static func is_starving(city: City) -> bool:
	return city.households.any(func(household: Household) -> bool: return household.short_days_this_month >= EconomyBalance.LEADER_STARVING_DAYS)

static func send_wagons(city: City, style: Dictionary, note: Callable) -> void:
	if not style["wagons"]:
		return
	var idea: Dictionary = WagonTrain.get_suggestion(city)
	var leaders: Array[Household] = WagonTrain.get_candidates(city) if not idea.is_empty() else ([] as Array[Household])
	if not leaders.is_empty() and WagonTrain.send(city, str(idea["give"]), str(idea["get"]), int(idea["wagons"]), leaders[0].id):
		note.call("wagons_for_" + str(idea["get"]))

# One who reads the cards has a roof put over food that is rotting, before anything else.
static func is_storehouse_wanted(city: City, style: Dictionary) -> bool:
	return bool(style.get("heeds", true)) and TownFood.is_rotting(city)

static func get_works(city: City, style: Dictionary) -> Array:
	var works: Array = (style.get("works", []) as Array).duplicate()
	if is_storehouse_wanted(city, style):
		works.push_front(Building.BUILDING_STOREHOUSE)
	return works

# Its works in turn, one at a time, once the first months are past; twice in the list, two of them.
static func commission(city: City, style: Dictionary, note: Callable) -> void:
	if city.construction.day < 60 or not TownCommissions.is_on(city) or TownCommissions.count_open(city) > 0:
		return
	var counted: Dictionary = {}
	for work: String in get_works(city, style):
		counted[work] = int(counted.get(work, 0)) + 1
		# The second storehouse or post waits for a town that needs it.
		var is_wanted: bool = work == Building.BUILDING_STOREHOUSE and is_storehouse_wanted(city, style)
		if int(counted[work]) > 1 and city.households.size() < 12 * (int(counted[work]) - 1) and not is_wanted:
			return
		var have: int = city.buildings.filter(func(b: Building) -> bool: return b.type == work).size() + city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.building_type == work).size()
		if have >= int(counted[work]) and not is_wanted or not TownCommissions.get_works(city).has(work):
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
	# An army is another matter than a band: everyone but the careless calls up all they can.
	if (style.get("fight", false) or (TownFront.is_besieged(city) and style.get("heeds", true))) and city.defense.is_band_coming() and city.defense.call_militia():
		note.call("militia")

# --- Trade with the neighbours ----------------------------------------------------------------------------

# Once a month, up to a few carts, each a fair offer the town at the other end would take: what is short first,
# food above all, and then, for one who lives by it, the land's plenty for coin.
# A part for each good, as looking round every town for one takes a while (DayRunner).
static func trade(city: City, style: Dictionary, note: Callable) -> Array:
	if style["trade"] == "" or not NationTrade.is_on(city):
		return []
	var wants: Array[String] = []
	if get_food_days(city) + get_coming(city, "food") / get_eating(city) < float(style["buy_below"]):
		wants.append("food")
	if TownLedger.get_community(city, "tools") + int(get_coming(city, "tools")) < city.buildings.size() / 2:
		wants.append("tools")
	if float(TownLedger.get_community(city, "wood")) + get_coming(city, "wood") < WOOD_BOUGHT_BELOW * FamilyInitiative.get_wood_need(city):
		wants.append("wood")
	var parts: Array = DayRunner.each(wants, func(good: String) -> void:
		if send_cart(city, find_deal(city, good, wants, style)):
			note.call("cart_for_" + good))
	parts.append(sell_plenty.bind(city, style, note, wants))
	return parts

static func sell_plenty(city: City, style: Dictionary, note: Callable, wants: Array[String]) -> void:
	# One who lives by trade, or by one good, sells what is spare for coin: the town's living first.
	if style["trade"] == "plenty" or style.has("main"):
		var sells: Array[String] = []
		if style.has("main"):
			sells.append(str(LIVING[style["main"]]["good"]))
		if style["trade"] == "plenty":
			for good: String in NationTrade.get_givable(city):
				if not sells.has(good) and good != NationCoin.COIN and not ForeignCoin.is_foreign(good):
					sells.append(good)
		for good: String in sells:
			if not wants.has(good) and send_cart(city, find_best(city, good, get_spare(city, good, style), NationCoin.COIN)):
				note.call("cart_sells_" + good)
				break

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
			# A year's mending is kept. A town that sold its last tools for wood stopped felling its own, its toolmaker
			# had none to work with, and it had no tools for years (docs/M1_BALANCE.md, section 4).
			return maxi(0, held - maxi(20, city.buildings.size() * TOOLS_KEPT_EACH))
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
