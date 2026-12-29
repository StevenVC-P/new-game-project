class_name WagonTrain
extends RefCounted

# The wagon train (docs/MIDDLE_YEARS.md; the switch "wagon_train", on by default): the player sends
# families to the market town with what the community has too much of, for what it lacks.
# Why: towns starved beside thousands of wood, or froze beside a year's food. A visiting trader's lots
# are worth a few days' eating, so a frontier town had no way to turn one plenty into another.
#
# The player chooses what goes, what to bring back, how many wagons, and which family leads. A family
# goes with each wagon and does no work at home meanwhile. Who leads matters:
# - one with a head for a bargain gets more, and one that keeps what it can may keep more than its due;
# - one used to arms, and more wagons together, put robbers off;
# - one that doesn't trust the leaders may sell the goods and not come home at all.
# The wagon families keep a tenth as their due. The market town pays less the more of a good it was sold
# in the last year, and a nation takes its duty. (NationTrade's carts are the finer trade: one town's
# own offer, haggled over.)
#
# Saved in City.wagon_train: "rested" (the day it may go again), "draft" ({give, get, wagons, leader}), "road" (the train away: {give,
# give_amount, get, get_amount, families, leader, left, arrives, tale}), "sold" ([{day, good, worth}])
# and "news" ({day, lines, good}).

const SWITCH: String = "wagon_train"
const GETS: Array[String] = ["food", "wood", "tools"]
const FAIR: String = "fair"
const ROBBED: String = "robbed"
const MIRED: String = "mired"
const LUCKY: String = "lucky"
const SKIMMED: String = "skimmed"
const GONE: String = "gone"
const TALES: Dictionary = {
	FAIR: ["The road was dull, which is how a road should be.", "It rained both ways. Nobody has been allowed to forget it.", "One wheel was lost and found, by different people."],
	LUCKY: ["The market was short of just what they carried, and they had the sense not to look pleased.", "A buyer mistook them for someone important, and nobody corrected him."],
	MIRED: ["They spent some days in a ditch and became good friends with it.", "The short way was the long way."],
	ROBBED: ["Men stopped them on the road and were very polite about it until the end.", "They gave up part of the load and kept the wagons, which the ox did not think a fair trade."],
	SKIMMED: ["The count came up short. The new boots were a gift from an aunt, it seems.", "The tally had a hole in it about the size of a good winter coat."],
	GONE: ["The others came home on foot. Word is the wagons went on west.", "Their hearth was found swept and cold, which should have told someone something."],
}

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH) and city.influence.enabled and TownCompact.is_set(city)

static func is_out(city: City) -> bool:
	return city.wagon_train.has("road")

# The days until the beasts are fit to go again.
static func get_rest(city: City) -> int:
	return maxi(0, int(city.wagon_train.get("rested", 0)) - city.construction.day)

static func is_away(city: City, household_id: int) -> bool:
	return is_out(city) and (city.wagon_train["road"]["families"] as Array).has(household_id)

# --- What the town has too much of, and too little ---------------------------------------------------

# What the community should hold of a good before any of it goes.
static func get_wanted(city: City, good: String) -> float:
	match good:
		"food":
			return CommonCall.get_eating(city) * float(EconomyBalance.WAGON_KEEPS_FOOD_DAYS)
		"wood":
			return TownFuel.get_need_over(city, EconomyBalance.WAGON_KEEPS_WOOD_DAYS) + CommonCall.get_toolmakers_wood(city)
		"tools":
			var per_day: float = 0.0
			for building: Building in city.buildings:
				if building.needs_maintenance() and building.receives_maintenance:
					per_day += float(building.get_maintenance_tool_cost()) / float(building.get_maintenance_interval())
			return per_day * float(EconomyBalance.WAGON_KEEPS_TOOLS_DAYS)
	return 0.0

# No tools go while the town wears out more than it makes, unless it has years of them.
static func get_surplus(city: City, good: String) -> int:
	if good == "tools" and float(ToolOutlook.read(city)["cover_months"]) < EconomyBalance.WAGON_KEEPS_TOOLS_MONTHS:
		return 0
	return maxi(0, TownLedger.get_community(city, good) - int(ceil(get_wanted(city, good))))

# How much of what it wants the community has, 1 for enough.
static func get_cover(city: City, good: String) -> float:
	var wanted: float = get_wanted(city, good)
	return 1.0 if wanted <= 0.0 else minf(1.0, float(TownLedger.get_community(city, good)) / wanted)

# The goods the community could send, most worth first.
static func get_gives(city: City) -> Array[String]:
	var goods: Array[String] = []
	var worth: Dictionary = {}
	for good: String in EconomyBalance.VALUE_IN_GRAIN.keys():
		worth[good] = float(get_surplus(city, good)) * TownTrade.get_value(good)
		if worth[good] >= EconomyBalance.WAGON_LEAST_WORTH:
			goods.append(good)
	goods.sort_custom(func(a: String, b: String) -> bool:
		return a < b if is_equal_approx(worth[a], worth[b]) else worth[a] > worth[b])
	return goods

# What the town lacks most of what a train could bring, "" for nothing.
static func get_lack(city: City) -> String:
	var worst: String = ""
	var least: float = EconomyBalance.WAGON_LACKS_BELOW
	for good: String in GETS:
		var cover: float = get_cover(city, good)
		if cover < least:
			least = cover
			worst = good
	return worst

# --- Who may lead -----------------------------------------------------------------------------------

# Never one whose work the town can't do without for a month: the only family making something it lives
# on, or any making tools.
static func can_go(city: City, household: Household) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		var activity: String = FamilyInitiative.get_activity(holding.type)
		if activity == TownInfluence.ACTIVITY_TOOLS or (activity == TownInfluence.ACTIVITY_WOOD and FamilyInitiative.count_producers(city, activity) <= 1):
			return false
	return household.get_fit_adults() > 0 and not household.is_laid_up() and not WarWounds.is_away(household) and not city.defense.is_called_up(household.id) and household.housing_status == Household.RESIDENCE_HOUSED

# How well a family bargains: what it adds to the price.
static func get_bargain(household: Household) -> float:
	var lean: float = 0.0
	for value_id: String in ["acquisitive", "cosmopolitan", "adaptable"]:
		lean += float(HouseholdCharacter.get_strength(household, value_id))
	for value_id: String in ["insular", "sharing"]:
		lean -= float(HouseholdCharacter.get_strength(household, value_id))
	return clampf(EconomyBalance.WAGON_BARGAIN * lean, -EconomyBalance.WAGON_BARGAIN_MOST, EconomyBalance.WAGON_BARGAIN_MOST)

static func is_armed(household: Household) -> bool:
	return household.military_proficiency.values().any(func(level: float) -> bool: return level >= EconomyBalance.MILITARY_BANDS[0])

static func may_skim(household: Household) -> bool:
	return household.trust <= 0 and HouseholdCharacter.get_strength(household, "acquisitive") > 0

static func may_vanish(household: Household) -> bool:
	return household.trust <= -2

# The families worth sending, each for its own reason: the one that trusts the leaders most, the best
# bargainer, and the one best used to arms; fewer where one family is several of these.
static func get_candidates(city: City) -> Array[Household]:
	var able: Array[Household] = []
	for household: Household in city.households:
		if can_go(city, household):
			able.append(household)
	able.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var chosen: Array[Household] = []
	var by_trust: Callable = func(h: Household) -> float: return float(h.trust) + h.trust_progress - (0.5 if may_skim(h) else 0.0)
	var by_arms: Callable = func(h: Household) -> float: return float(h.military_proficiency.values().reduce(func(best: float, level: float) -> float: return maxf(best, level), 0.0))
	for rank: Callable in [by_trust, get_bargain, by_arms]:
		var best: Household = null
		for household: Household in able:
			if not chosen.has(household) and (best == null or float(rank.call(household)) > float(rank.call(best))):
				best = household
		if best != null and (rank == by_trust or float(rank.call(best)) > 0.0):
			chosen.append(best)
	# There is always someone else to ask, where anyone else can go.
	for household: Household in able:
		if chosen.size() < 2 and not chosen.has(household):
			chosen.append(household)
	return chosen

# --- The journey ------------------------------------------------------------------------------------

static func get_most_wagons(city: City) -> int:
	return clampi(city.households.size() / EconomyBalance.WAGON_FAMILIES_EACH, 1, EconomyBalance.WAGON_MOST)

static func get_days(city: City) -> int:
	var days: float = float(EconomyBalance.WAGON_DAYS.get(city.trade.get_link(), EconomyBalance.WAGON_DAYS[""]))
	return int(ceil(days * (EconomyBalance.WAGON_WINTER_SLOWS if city.get_season_index() == 3 else 1.0)))

# The part of a good's worth the market town still pays: less for each load of it sold there in a year.
static func get_glut(city: City, good: String) -> float:
	var worth: float = 0.0
	for sale: Dictionary in city.wagon_train.get("sold", []):
		if str(sale["good"]) == good and city.construction.day - int(sale["day"]) < Calendar.DAYS_PER_YEAR:
			worth += float(sale["worth"])
	return 1.0 / (1.0 + worth / EconomyBalance.WAGON_GLUT_WORTH)

# How likely robbers are to stop the train.
static func get_danger(city: City, leader: Household, wagons: int) -> float:
	var danger: float = EconomyBalance.WAGON_DANGER * (EconomyBalance.WAGON_WILD_ROAD if city.trade.get_link() == TownTrade.LINK_NONE else 1.0) / (1.0 + 0.25 * float(wagons - 1))
	return danger * (0.4 if is_armed(leader) else 1.0)

# What a train would carry and bring: {"give_amount", "get_amount"}. No wagon carries more than its load
# either way.
static func get_plan(city: City, give: String, get: String, wagons: int, leader: Household) -> Dictionary:
	var load: int = EconomyBalance.WAGON_LOAD * wagons
	var rate: float = TownTrade.get_value(give) * EconomyBalance.WAGON_PRICE * get_glut(city, give) * (1.0 - NationTrade.get_visit_duty(city)) * (1.0 + get_bargain(leader)) / TownTrade.get_value(get)
	var give_amount: int = mini(load, get_surplus(city, give))
	if rate * float(give_amount) > float(load):
		give_amount = int(ceil(float(load) / rate))
	return {"give_amount": give_amount, "get_amount": mini(load, int(floor(rate * float(give_amount))))}

# The journey the player is making up, made good for today's stores: {} when nothing can go.
static func get_draft(city: City) -> Dictionary:
	var gives: Array[String] = get_gives(city)
	var leaders: Array[Household] = get_candidates(city)
	if gives.is_empty() or leaders.is_empty():
		return {}
	var draft: Dictionary = city.wagon_train.get("draft", {})
	var get_good: String = str(draft.get("get", ""))
	if get_good == "":
		get_good = get_lack(city) if get_lack(city) != "" else GETS[0]
	gives.erase(get_good)
	if gives.is_empty():
		return {}
	var give: String = str(draft.get("give", ""))
	var ids: Array = leaders.map(func(h: Household) -> int: return h.id)
	return {"give": give if gives.has(give) else gives[0], "get": get_good, "wagons": clampi(int(draft.get("wagons", get_most_wagons(city))), 1, get_most_wagons(city)), "leader": int(draft["leader"]) if ids.has(int(draft.get("leader", -1))) else int(ids[0])}

# --- What the player does ----------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"give":
			var gives: Array[String] = get_gives(city)
			var draft: Dictionary = get_draft(city)
			if not draft.is_empty():
				gives.erase(str(draft["get"]))
				set_draft(city, "give", gives[posmod(gives.find(draft["give"]) + int(option["steps"]), gives.size())])
		"get":
			set_draft(city, "get", GETS[posmod(GETS.find(str(get_draft(city).get("get", GETS[0]))) + int(option["steps"]), GETS.size())])
		"wagons":
			set_draft(city, "wagons", clampi(int(get_draft(city).get("wagons", 1)) + int(option["steps"]), 1, get_most_wagons(city)))
		"send":
			var draft: Dictionary = get_draft(city)
			if not draft.is_empty():
				send(city, str(draft["give"]), str(draft["get"]), int(draft["wagons"]), int(option["leader"]))
		# From the Overview's card: for what the town lacks, whatever was last made up.
		"send_suggested":
			var idea: Dictionary = get_suggestion(city)
			if not idea.is_empty():
				send(city, str(idea["give"]), str(idea["get"]), int(idea["wagons"]), int(option["leader"]))

static func set_draft(city: City, part: String, value: Variant) -> void:
	var draft: Dictionary = city.wagon_train.get("draft", {})
	draft[part] = value
	city.wagon_train["draft"] = draft

static func send(city: City, give: String, get: String, wagons: int, leader_id: int) -> bool:
	var leader: Household = city.get_household_by_id(leader_id)
	if not is_on(city) or is_out(city) or get_rest(city) > 0 or leader == null or not can_go(city, leader) or give == get or not GETS.has(get):
		return false
	wagons = clampi(wagons, 1, get_most_wagons(city))
	var plan: Dictionary = get_plan(city, give, get, wagons, leader)
	if int(plan["give_amount"]) <= 0 or int(plan["get_amount"]) <= 0:
		return false
	var families: Array[int] = [leader_id]
	# The hands that go with the leader.
	var others: Array[Household] = []
	for household: Household in city.households:
		if household.id != leader_id and can_go(city, household):
			others.append(household)
	# Those without a workplace of their own first, then those that trust the leaders most.
	var idle: Callable = func(h: Household) -> bool: return FamilyInitiative.get_holding(city, h) == null
	others.sort_custom(func(a: Household, b: Household) -> bool:
		if bool(idle.call(a)) != bool(idle.call(b)):
			return bool(idle.call(a))
		return a.id < b.id if a.trust == b.trust else a.trust > b.trust)
	for household: Household in others.slice(0, wagons - 1):
		families.append(household.id)
	var today: int = city.construction.day
	city.remove_resource(give, int(plan["give_amount"]), "sent_off")
	var sold: Array = (city.wagon_train.get("sold", []) as Array).filter(func(sale: Dictionary) -> bool: return today - int(sale["day"]) < Calendar.DAYS_PER_YEAR)
	sold.append({"day": today, "good": give, "worth": float(plan["give_amount"]) * TownTrade.get_value(give)})
	city.wagon_train["sold"] = sold
	var tale: String = foresee(city, leader, wagons)
	city.wagon_train["road"] = {"give": give, "give_amount": plan["give_amount"], "get": get, "get_amount": plan["get_amount"], "families": families, "leader": leader_id, "name": city.get_household_label(leader_id), "left": today, "arrives": today + get_days(city) + (EconomyBalance.WAGON_MIRED_DAYS if tale == MIRED else 0), "tale": tale}
	city.wagon_train.erase("draft")
	city.settlement.record("first_wagon_train", "%s led the first wagons to %s" % [city.get_household_label(leader_id), city.trade.partner_name])
	return true

# How the journey goes, settled as it leaves by the town's own dice (the player can't see it).
static func foresee(city: City, leader: Household, wagons: int) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), city.construction.day, leader.id, "wagon train"])
	var honesty: float = rng.randf()
	if may_vanish(leader) and honesty < EconomyBalance.WAGON_VANISHES:
		return GONE
	if rng.randf() < get_danger(city, leader, wagons):
		return ROBBED
	if may_skim(leader) and honesty < EconomyBalance.WAGON_SKIMS:
		return SKIMMED
	var luck: float = rng.randf()
	return LUCKY if luck < 0.12 else (MIRED if luck > 0.88 else FAIR)

static func advance_day(city: City) -> void:
	if is_out(city) and city.construction.day >= int(city.wagon_train["road"]["arrives"]):
		come_home(city)

static func come_home(city: City) -> void:
	var road: Dictionary = city.wagon_train["road"]
	city.wagon_train.erase("road")
	city.wagon_train["rested"] = city.construction.day + EconomyBalance.WAGON_REST_DAYS
	var tale: String = str(road["tale"])
	var good: String = str(road["get"])
	var name: String = str(road["name"])
	var leader: Household = city.get_household_by_id(int(road["leader"]))
	var brought: int = int(road["get_amount"])
	var lines: Array[String] = []
	match tale:
		LUCKY:
			brought = int(round(float(brought) * EconomyBalance.WAGON_LUCK))
		ROBBED:
			brought = int(round(float(brought) * (1.0 - EconomyBalance.WAGON_ROBBED)))
		SKIMMED:
			var kept: int = int(round(float(brought) * EconomyBalance.WAGON_SKIMMED))
			brought -= kept
			if leader != null:
				TownLedger.credit(city, leader, good, kept, "brought")
		GONE:
			brought = 0
	if tale == GONE:
		lines.append("%s did not come back, and nor did the %d %s." % [name, int(road["give_amount"]), road["give"]])
		if leader != null:
			TownPetitions.send_on(city, leader, "departed_households")
	else:
		var due: int = 0
		var here: Array[Household] = []
		for id: int in road["families"]:
			if city.get_household_by_id(id) != null:
				here.append(city.get_household_by_id(id))
		for household: Household in here:
			var part: int = int(floor(float(brought) * EconomyBalance.WAGON_DUE / float(here.size())))
			TownLedger.credit(city, household, good, part, "brought")
			due += part
			city.social.adjust_trust(household, EconomyBalance.WAGON_TRUST, "the leaders sent it with the wagons")
		city.add_resource(good, brought - due, "brought")
		lines.append("%s is home from %s with %d %s for %d %s; the wagon families keep %d as their due." % [name, city.trade.partner_name, brought, good, int(road["give_amount"]), road["give"], due])
		if leader != null:
			city.social.adjust_standing(leader, -EconomyBalance.WAGON_STANDING if tale == SKIMMED else EconomyBalance.WAGON_STANDING)
	YearTale.note_did(city, "train_lost" if tale == GONE else "train")
	var tales: Array = TALES[tale]
	lines.append(str(tales[absi(hash([road["left"], road["leader"], "tale"])) % tales.size()]))
	city.wagon_train["news"] = {"day": city.construction.day, "lines": lines, "good": tale != GONE and tale != ROBBED and tale != SKIMMED}

# --- What the player reads ----------------------------------------------------------------------------

# The journey the Overview proposes when the town lacks one thing and has another to spare, {} for none.
static func get_suggestion(city: City) -> Dictionary:
	if not is_on(city) or is_out(city) or get_rest(city) > 0:
		return {}
	var lack: String = get_lack(city)
	var gives: Array[String] = get_gives(city)
	gives.erase(lack)
	if lack == "" or gives.is_empty():
		return {}
	# No more wagons than bring what is lacking.
	var short: float = get_wanted(city, lack) - float(TownLedger.get_community(city, lack))
	return {"give": gives[0], "get": lack, "wagons": clampi(int(ceil(short / float(EconomyBalance.WAGON_LOAD))), 1, get_most_wagons(city))}

static func describe_leader(city: City, household: Household, wagons: int, plan: Dictionary, get: String) -> String:
	var parts: Array[String] = []
	var bargain: float = get_bargain(household)
	parts.append("drives a hard bargain" if bargain > 0.05 else ("is no bargainer" if bargain < -0.05 else "bargains fairly"))
	if is_armed(household):
		parts.append("knows how to use a spear")
	if may_vanish(household):
		parts.append("distrusts the leaders and might not come back")
	elif may_skim(household):
		parts.append("likes to keep what it can")
	elif household.trust > 0:
		parts.append("trusts the leaders")
	return "%s would bring about %d %s: it %s. Robbers: %s." % [city.get_household_label(household.id), int(plan["get_amount"]), get, " and ".join(parts) if parts.size() < 3 else ", ".join(parts), describe_danger(get_danger(city, household, wagons))]

static func describe_danger(danger: float) -> String:
	return "a small risk" if danger < 0.07 else ("some risk" if danger < 0.15 else "a real risk")

static func get_leader_lines(city: City, journey: Dictionary, action: String) -> Dictionary:
	var lines: Array = []
	var buttons: Array = []
	for household: Household in get_candidates(city):
		var plan: Dictionary = get_plan(city, str(journey["give"]), str(journey["get"]), int(journey["wagons"]), household)
		if int(plan["get_amount"]) <= 0:
			continue
		lines.append(describe_leader(city, household, int(journey["wagons"]), plan, str(journey["get"])))
		buttons.append({"text": "Send %s" % city.get_household_label(household.id), "action": {"action": "wagon_train", "do": action, "leader": household.id}})
	return {"lines": lines, "buttons": buttons}

static func describe_journey(city: City, journey: Dictionary) -> String:
	var wagons: int = int(journey["wagons"])
	return "%d wagon%s of %s to %s, %d days there and back. %s no work at home meanwhile." % [wagons, "" if wagons == 1 else "s", TownTrade.get_good_name(str(journey["give"])), city.trade.partner_name, get_days(city), "One family does" if wagons == 1 else "%d families do" % wagons]

# Cards for Needs attention: {"title", "lines", "buttons", "alert"}.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var news: Dictionary = city.wagon_train.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "The wagons are home", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	var idea: Dictionary = get_suggestion(city)
	if idea.is_empty():
		return cards
	var choices: Dictionary = get_leader_lines(city, idea, "send_suggested")
	if (choices["buttons"] as Array).is_empty():
		return cards
	var give: String = TownTrade.get_good_name(str(idea["give"]))
	# In plain amounts: "11% of the food it should hold" stood under a bar that said the town had food for 90 days.
	var lines: Array = ["The common store has %d %s to spare. It holds %d %s of the %d a careful town keeps; what families hold of their own is not counted." % [get_surplus(city, str(idea["give"])), give, TownLedger.get_community(city, str(idea["get"])), idea["get"], roundi(get_wanted(city, str(idea["get"])))], describe_journey(city, idea)]
	cards.append({"title": "Plenty of %s, too little %s" % [give, idea["get"]], "lines": lines + (choices["lines"] as Array), "buttons": (choices["buttons"] as Array) + [{"text": "Plan it on the Trade page", "action": {"action": "show_tab", "tab": "trade"}}], "alert": true})
	return cards

# The Trade page's section.
static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "The wagon train"}, {"kind": "text", "text": "Families take what the community can spare to %s and bring back what it lacks. The more of one good it is sold in a year, the less it pays." % city.trade.partner_name, "muted": true}]
	if is_out(city):
		var road: Dictionary = city.wagon_train["road"]
		blocks.append({"kind": "card", "title": "On the road", "lines": ["%s left with %d %s for %s, and should be back in about %d days." % [road["name"], int(road["give_amount"]), TownTrade.get_good_name(str(road["give"])), road["get"], maxi(1, int(road["arrives"]) - city.construction.day)]]})
		return blocks
	if get_rest(city) > 0:
		blocks.append({"kind": "text", "text": "The oxen are resting. They can go again in %d days." % get_rest(city), "muted": true})
		return blocks
	var draft: Dictionary = get_draft(city)
	if draft.is_empty():
		blocks.append({"kind": "text", "text": "The community has nothing to spare worth the journey, or no family free to go.", "muted": true})
		return blocks
	var choices: Dictionary = get_leader_lines(city, draft, "send")
	var step: Callable = func(label: String, value: String, part: String, choice: bool) -> Dictionary: return {"label": label, "value": value, "choice": choice, "less": {"action": "wagon_train", "do": part, "steps": -1}, "more": {"action": "wagon_train", "do": part, "steps": 1}}
	blocks.append({"kind": "card", "title": "%s for %s" % [TownTrade.get_good_name(str(draft["give"])).capitalize(), draft["get"]], "lines": [describe_journey(city, draft), "The market town pays %d%% of the usual for %s now." % [roundi(100.0 * get_glut(city, str(draft["give"]))), TownTrade.get_good_name(str(draft["give"]))] + ("" if NationTrade.get_visit_duty(city) <= 0.0 else " The crown takes %d%% of it." % roundi(100.0 * NationTrade.get_visit_duty(city)))] + (choices["lines"] as Array), "columns": 2, "steppers": [step.call("Send", TownTrade.get_good_name(str(draft["give"])), "give", true), step.call("Bring back", TownTrade.get_good_name(str(draft["get"])), "get", true), step.call("Wagons", str(int(draft["wagons"])), "wagons", false)], "buttons": choices["buttons"]})
	return blocks
