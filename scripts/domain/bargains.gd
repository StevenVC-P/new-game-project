class_name Bargains
extends RefCounted

# Asking a family for work, and what it wants for it (docs/BARGAINS.md). An ask (FocusedAppeal) goes to everyone and weighs
# a little; here the families nearest to yes answer it by name, each with its price, and the player strikes a bargain with
# one or none. State in City.bargains: "table" (the answers to the last ask), "struck" (bargains, each binding for a year),
# "broken" (the last day a promise was broken).

const PART: String = "bargains"
const ACTION: String = "bargain"
# What a family says.
const ANYWAY: String = "anyway"
const FREE: String = "free"
const FOOD: String = "food"
const WOOD: String = "wood"
const SHARE: String = "share"
const NEVER: String = "never"
# Behind every family that could be asked.
const NEEDED_GAP: float = 1000.0
const ORDER: Array[String] = [ANYWAY, FREE, FOOD, WOOD, SHARE, NEVER]

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and city.influence.enabled and TownCompact.is_set(city) and TownQuarters.get_people(city) == 0

static func get_struck(city: City) -> Array:
	return city.bargains.get("struck", [])

# --- Asking -------------------------------------------------------------------------------------------------------

# The player has asked for `good`: who would, and for what.
static func ask(city: City, good: String) -> void:
	if not is_on(city):
		return
	var offers: Array = get_offers(city, good)
	city.bargains["table"] = {"good": good, "day": city.construction.day, "offers": offers}

static func get_table(city: City) -> Dictionary:
	var table: Dictionary = city.bargains.get("table", {})
	return table if not table.is_empty() and city.construction.day - int(table["day"]) < EconomyBalance.BARGAIN_TABLE_DAYS else {}

# One in want sees to its food first, whatever it is offered. Cold is no reason to refuse to cut wood.
static func is_in_want(household: Household, good: String) -> bool:
	if good == TownInfluence.ACTIVITY_WOOD and household.short_days_this_month < EconomyBalance.DANGER_SHORT_DAYS and household.severe_hunger_months <= 0:
		return false
	return good != TownInfluence.ACTIVITY_FOOD and TownCommons.is_in_danger(household)

static func can_be_asked(city: City, household: Household, good: String) -> bool:
	if household.labor_capacity <= 0 or household.kept_at_work or household.work_change_from >= 0 or not get_bound(city, household).is_empty():
		return false
	if is_in_want(household, good):
		return false
	if FamilyInitiative.has_own_project(city, household) or city.construction.is_promised_to_workplace(household.id) or FoundingStakes.is_asking(city, household, false) or GroundMarks.is_waiting(city, household, false):
		return false
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		return household.assigned_workers <= 0
	var own: String = FamilyInitiative.get_activity(holding.type)
	if own == "" or own == good or (FamilyInitiative.is_last_maker(city, own) and get_idle_for(city, holding) != good):
		return false
	return not (TownMasters.is_bound(city, household) and TownMasters.opens(city, BuildingTiers.get_base_type(holding.type)))

# [{"household", "says", "amount", "why", "occupation"}], the nearest to yes first. Those without work are looked at first,
# then those newest at theirs, and only so many: weighing every trade for every family takes a second in a new town.
static func get_offers(city: City, good: String) -> Array:
	var occupations: Array = FamilyInitiative.get_occupations(city).filter(func(occupation: String) -> bool: return FamilyInitiative.get_activity(occupation) == good)
	var families: Array = city.households.filter(func(household: Household) -> bool: return can_be_asked(city, household, good))
	families.sort_custom(func(a: Household, b: Household) -> bool:
		var a_free: bool = FamilyInitiative.get_holding(city, a) == null
		return a_free if a_free != (FamilyInitiative.get_holding(city, b) == null) else (a.work_since > b.work_since if a.work_since != b.work_since else a.id < b.id))
	var own_memo: bool = not FamilyInitiative.has_memo(city)
	if own_memo:
		FamilyInitiative.open_memo(city)
	var offers: Array = []
	for household: Household in families.slice(0, EconomyBalance.BARGAIN_LOOKED_AT):
		var offer: Dictionary = get_offer(city, household, occupations)
		if not offer.is_empty():
			offers.append(offer)
	if own_memo:
		FamilyInitiative.close_memo(city)
	offers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["gap"]) < float(b["gap"]) or (float(a["gap"]) == float(b["gap"]) and int(a["household"]) < int(b["household"])))
	return offers.slice(0, EconomyBalance.BARGAIN_ANSWERS)

# `known`: each trade's desire, once weighed, for one family asked about several goods (FamilyFavours.get_asks).
static func get_offer(city: City, household: Household, occupations: Array, known: Dictionary = {}) -> Dictionary:
	var asked: Dictionary = get_best(city, household, occupations, known)
	if asked.is_empty():
		return {}
	var holding: Building = FamilyInitiative.get_holding(city, household)
	var others: Array = FamilyInitiative.get_occupations(city).filter(func(occupation: String) -> bool: return not occupations.has(occupation))
	var instead: Dictionary = get_best(city, household, others, known) if holding == null else OccupationReview.get_stay_desire(city, household, holding)
	var needed: String = get_needed(city, holding, str(instead.get("occupation", "")), FamilyInitiative.get_activity(asked["occupation"]))
	if needed != "":
		return {"household": household.id, "gap": NEEDED_GAP, "occupation": asked["occupation"], "amount": 0, "says": NEVER, "why": needed}
	# How far it is from wanting the work itself. One at work has its year to weigh too, so a wish alone never moves it today.
	var gap: float = (float(instead["score"]) if not instead.is_empty() else 0.0) - float(asked["score"]) + (OccupationReview.CHANGE_MARGIN if holding != null else 0.0)
	var heeds: float = EconomyBalance.BARGAIN_HEEDS * float(FamilyInitiative.get_receptiveness(household, city, CommunityPriority.KIND_DIRECTING)["factor"])
	var offer: Dictionary = {"household": household.id, "gap": gap, "occupation": asked["occupation"], "amount": 0, "why": ""}
	if holding == null and gap <= -FamilyInitiative.NOISE * 2.0:
		offer["says"] = ANYWAY
	elif gap <= heeds:
		offer["says"] = FREE
	elif gap <= heeds + EconomyBalance.BARGAIN_DOUBLE_REACH:
		offer.merge(get_price(city, household, gap > heeds + EconomyBalance.BARGAIN_PRICE_REACH), true)
	else:
		offer["says"] = NEVER
	if offer["says"] != ANYWAY and offer["says"] != FREE:
		offer["why"] = get_why_not(city, holding, asked, instead)
	return offer

# What a maker's work stands still for, "" for nothing: none in the store, and nobody bringing it in. Nobody needs it at its
# work then. Found 2027-01-02: a town's one woodcutter left, and its toolmaker wouldn't be asked to cut the wood it waited for.
static func get_idle_for(city: City, holding: Building) -> String:
	if holding == null:
		return ""
	for good: String in (EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(holding.type), {}) as Dictionary).get("inputs", {}):
		if TownLedger.get_community(city, good) <= 0 and not city.buildings.any(func(building: Building) -> bool: return building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == good):
			return good
	return ""

# Why the town can't spare it: nobody leaves the food, or turns from taking it up, while the town without them grows less
# than it eats, nor leaves anything else the town is waiting on, except to grow food. "" when it can. Measured 2026-12-31:
# with food's hands leaving for the woods at a price, towns went hungry five times as often (docs/BARGAINS.md).
static func get_needed(city: City, holding: Building, instead: String, good: String) -> String:
	if good == TownInfluence.ACTIVITY_FOOD or get_idle_for(city, holding) == good:
		return ""
	if holding == null:
		return "it means to grow food, and the town grows less than it eats" if FamilyInitiative.get_activity(instead) == TownInfluence.ACTIVITY_FOOD and FamilyInitiative.get_food_ratio(city) < 1.0 else ""
	var own: String = FamilyInitiative.get_activity(holding.type)
	if own == TownInfluence.ACTIVITY_FOOD:
		var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
		var without: float = FamilyInitiative.get_working_output(city, own) - FamilyInitiative.get_building_output(city, holding)
		return "the town would grow less than it eats" if without < eats else ""
	return "the town is short of what it makes" if GuidingWisdom.is_short_of(city, own) else ""

static func get_best(city: City, household: Household, occupations: Array, known: Dictionary = {}) -> Dictionary:
	var best: Dictionary = {}
	for occupation: String in occupations:
		if FamilyInitiative.is_vetoed(city, household, occupation):
			continue
		if not known.has(occupation):
			known[occupation] = FamilyInitiative.get_work_desire(city, household, occupation)
		var desire: Dictionary = known[occupation]
		if bool(desire["available"]) and (best.is_empty() or float(desire["score"]) > float(best["score"])):
			best = desire
			best["occupation"] = occupation
	return best

# What it goes without, or else what it believes in.
static func get_price(city: City, household: Household, is_double: bool) -> Dictionary:
	var times: int = 2 if is_double else 1
	if TownLedger.get_share(household, "food") < HouseholdEconomy.get_daily_need(household) * EconomyBalance.BARGAIN_THIN_DAYS:
		return {"says": FOOD, "amount": EconomyBalance.BARGAIN_FOOD * times}
	if household.housing_status != Household.RESIDENCE_HOUSED or FamilyDevelopment.get_hut(city, household) != null and FamilyDevelopment.wants_better_home(household):
		return {"says": WOOD, "amount": EconomyBalance.BARGAIN_WOOD * times}
	if HouseholdCharacter.get_strength(household, "private_holdings") > 0:
		return {"says": SHARE, "amount": 0}
	return {"says": FOOD, "amount": EconomyBalance.BARGAIN_FOOD * times}

static func get_why_not(city: City, holding: Building, asked: Dictionary, instead: Dictionary) -> String:
	var against: Array[String] = FamilyInitiative.get_reasons(asked["terms"], false, 1)
	if not against.is_empty():
		return against[0]
	var keeps: Array[String] = FamilyInitiative.get_reasons(instead.get("terms", []), true, 1)
	return keeps[0] if not keeps.is_empty() else "it has work" if holding != null else "it wants other work more"

# --- Striking one -------------------------------------------------------------------------------------------------

static func count_lately(city: City) -> int:
	return get_struck(city).filter(func(one: Dictionary) -> bool: return city.construction.day - int(one["day"]) < EconomyBalance.BARGAIN_SEASON).size()

static func is_word_doubted(city: City) -> bool:
	return city.bargains.has("broken") and city.construction.day - int(city.bargains["broken"]) < EconomyBalance.BARGAIN_BROKEN_DAYS

static func can_pay(city: City, offer: Dictionary) -> bool:
	return not str(offer["says"]) in [FOOD, WOOD] or TownLedger.get_community(city, offer["says"]) >= int(offer["amount"])

static func can_strike(city: City, offer: Dictionary) -> bool:
	var household: Household = city.get_household_by_id(int(offer["household"]))
	if household == null or str(offer["says"]) in [ANYWAY, NEVER] or count_lately(city) >= EconomyBalance.BARGAINS_A_SEASON:
		return false
	return (can_pay(city, offer) or not is_word_doubted(city)) and can_be_asked(city, household, str(city.bargains["table"]["good"]))

# The family takes the work up now. False, and nothing paid, when there is no ground for it.
static func strike(city: City, household_id: int) -> bool:
	var table: Dictionary = get_table(city)
	for offer: Dictionary in table.get("offers", []):
		if int(offer["household"]) != household_id or not can_strike(city, offer):
			continue
		var household: Household = city.get_household_by_id(household_id)
		var good: String = table["good"]
		var day: int = city.construction.day
		var bargain: Dictionary = {"household": household_id, "good": good, "says": offer["says"], "amount": int(offer["amount"]), "day": day, "until": day + EconomyBalance.BARGAIN_BOUND_DAYS, "due": -1}
		(city.bargains.get_or_add("struck", []) as Array).append(bargain)
		if not take_up(city, household, str(offer["occupation"])):
			get_struck(city).erase(bargain)
			table["no_ground"] = household_id
			return false
		if can_pay(city, offer):
			pay(city, household, bargain)
		else:
			bargain["due"] = day + EconomyBalance.BARGAIN_PROMISE_DAYS
		city.bargains.erase("table")
		if str(offer["says"]) in [FOOD, WOOD, SHARE]:
			FamilyFavours.feel(city, household)
		return true
	return false

static func take_up(city: City, household: Household, occupation: String) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		# The ground may be gone since it answered: it would only take up something else.
		if not bool(FamilyInitiative.get_work_desire(city, household, occupation)["available"]):
			return false
		FamilyInitiative.take_up_work(city, household)
		return is_at(city, household, FamilyInitiative.get_activity(occupation))
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, occupation)
	var staying: Dictionary = OccupationReview.get_stay_desire(city, household, holding)
	var decision: Dictionary = {"change": true, "activity": occupation, "margin": float(desire["score"]) - float(staying["score"]), "stay_terms": staying["terms"], "alternative_terms": desire["terms"], "appeal": 0.0, "stay_appeal": 0.0, "focused": 0.0}
	if desire.has("site"):
		decision["site"] = desire["site"]
	return OccupationReview.change_work(city, household, holding, decision)

# The family makes `good`, or is building, marking or asking for a place to. It may have been given a neighbour's.
static func is_at(city: City, household: Household, good: String) -> bool:
	var types: Array = city.construction.projects.filter(func(project: ConstructionProject) -> bool: return project.claimant_household_id == household.id and not project.is_home()).map(func(project: ConstructionProject) -> String: return project.building_type)
	for waiting: Dictionary in [GroundMarks.get_mark(city, household.id, false), FoundingStakes.get_ask(city, household.id, false)]:
		if not waiting.is_empty():
			types.append(waiting["type"])
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		types.append(holding.type)
	return types.any(func(type: String) -> bool: return FamilyInitiative.get_activity(type) == good)

static func pay(city: City, household: Household, bargain: Dictionary) -> void:
	var good: String = bargain["says"]
	if good in [FOOD, WOOD]:
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) + int(bargain["amount"]))
	var promised: bool = int(bargain["due"]) >= 0
	bargain["due"] = -1
	if promised:
		city.social.adjust_trust(household, EconomyBalance.BARGAIN_KEPT_TRUST, "a promise kept")
		HouseholdMemory.remember(city, household, "promise_kept", "We were promised %s for our work, and had it" % describe_goods(bargain), null, 1.0, [] as Array[String])

# --- What binds, and what is owed ---------------------------------------------------------------------------------

static func get_bound(city: City, household: Household) -> Dictionary:
	for bargain: Dictionary in get_struck(city):
		if int(bargain["household"]) == household.id and city.construction.day < int(bargain["until"]):
			return bargain
	return {}

# In a family's choice of work, and of staying at it (FamilyInitiative.get_work_desire). Hunger frees it.
static func add_term(city: City, household: Household, occupation: String, terms: Array) -> void:
	if city.bargains.is_empty():
		return
	var bargain: Dictionary = get_bound(city, household)
	if not bargain.is_empty() and FamilyInitiative.get_activity(occupation) == str(bargain["good"]) and (str(bargain["good"]) == TownInfluence.ACTIVITY_FOOD or not is_freed(city, household)):
		FamilyInitiative.add(terms, EconomyBalance.BARGAIN_WEIGHT, "it gave you its word")

static func is_freed(city: City, household: Household) -> bool:
	return TownCommons.is_in_danger(household) or TownRule.get_food_days(city) < EconomyBalance.BARGAIN_THIN_DAYS

# TownCompact.deliver_output: the community's part of what this family makes.
static func get_rate_factor(city: City, household: Household) -> float:
	if city.bargains.is_empty():
		return 1.0
	return 0.0 if str(get_bound(city, household).get("says", "")) == SHARE else 1.0

# WhoPlans.forget: it is going, and takes its bargains with it.
static func forget(city: City, household: Household) -> void:
	if city.bargains.has("struck"):
		city.bargains["struck"] = get_struck(city).filter(func(one: Dictionary) -> bool: return int(one["household"]) != household.id)
	if city.bargains.has("table"):
		city.bargains["table"]["offers"] = (city.bargains["table"]["offers"] as Array).filter(func(one: Dictionary) -> bool: return int(one["household"]) != household.id)

# Once a day (City.get_day_parts).
static func advance_day(city: City) -> void:
	if city.bargains.is_empty():
		return
	var day: int = city.construction.day
	for bargain: Dictionary in get_struck(city).duplicate():
		var household: Household = city.get_household_by_id(int(bargain["household"]))
		# A new family can be given the number of one that has left.
		if household == null or (day >= int(bargain["until"]) and int(bargain["due"]) < 0):
			get_struck(city).erase(bargain)
		elif int(bargain["due"]) >= 0 and day >= int(bargain["due"]):
			break_word(city, household, bargain)
	if city.bargains.has("table") and get_table(city).is_empty():
		city.bargains.erase("table")

static func break_word(city: City, household: Household, bargain: Dictionary) -> void:
	get_struck(city).erase(bargain)
	city.bargains["broken"] = city.construction.day
	city.bargains["broken_to"] = city.get_household_label(household.id)
	city.social.adjust_trust(household, -EconomyBalance.BARGAIN_BROKEN_TRUST, "a promise broken")
	HouseholdMemory.remember(city, household, "promise_broken", "We were promised %s for our work, and never had it" % describe_goods(bargain), null, 2.0, [] as Array[String])
	for other: Household in city.households:
		if other != household:
			city.social.adjust_trust(other, -EconomyBalance.BARGAIN_BROKEN_TRUST_OTHERS, "a promise broken to a neighbour")

static func keep_word(city: City, household_id: int) -> bool:
	for bargain: Dictionary in get_struck(city):
		var household: Household = city.get_household_by_id(household_id)
		if int(bargain["household"]) == household_id and int(bargain["due"]) >= 0 and household != null and can_pay(city, bargain):
			pay(city, household, bargain)
			return true
	return false

static func act(city: City, option: Dictionary) -> void:
	match str(option["do"]):
		"strike":
			strike(city, int(option["household"]))
		"pay":
			keep_word(city, int(option["household"]))
		"close":
			city.bargains.erase("table")

# --- For the player -----------------------------------------------------------------------------------------------

static func describe_goods(offer: Dictionary) -> String:
	return "%d %s" % [int(offer["amount"]), offer["says"]]

# "taking up a woodcutter's place"
static func name_work(occupation: String) -> String:
	return FamilyInitiative.describe_type(BuildingTiers.get_hand_work_type(occupation))

# What was promised and isn't paid yet, even in a town grown too large for new bargains: its word still binds it.
static func get_cards(city: City) -> Array:
	var cards: Array = []
	for bargain: Dictionary in get_struck(city):
		if int(bargain["due"]) >= 0 and city.get_household_by_id(int(bargain["household"])) != null:
			cards.append(get_promise_card(city, bargain))
	return cards

static func get_promise_card(city: City, bargain: Dictionary) -> Dictionary:
	var left: int = int(bargain["due"]) - city.construction.day
	var name: String = city.get_household_label(int(bargain["household"]))
	var goods: String = describe_goods(bargain)
	var held: int = TownLedger.get_community(city, bargain["says"])
	var buttons: Array = []
	if can_pay(city, bargain):
		buttons.append({"text": "Pay them %s" % goods, "detail": "Your word kept. They trust you more.", "action": {"action": ACTION, "do": "pay", "household": int(bargain["household"])}})
	return {"title": "You promised %s %s" % [name, goods], "lines": ["They took up the work on your word. The community holds %d %s." % [held, bargain["says"]]], "buttons": buttons, "household": int(bargain["household"]),
		"muted": ["Unpaid in %d day%s, your word is broken: they go back to their own ways, and for a year no family takes a promise." % [left, "" if left == 1 else "s"]], "pressing": left <= 15 or can_pay(city, bargain)}

# The answers to the last ask, at the top of the Overview: a button for each family that would, and a word on those that
# needn't be asked or won't. {} when none stand.
static func get_table_card(city: City) -> Dictionary:
	var table: Dictionary = get_table(city)
	if table.is_empty() or not is_on(city):
		return {}
	var good: String = GoodsNeedBucketHelper.get_good_display_name(table["good"]).to_lower()
	var lines: Array = []
	var buttons: Array = []
	for offer: Dictionary in table["offers"]:
		var household: Household = city.get_household_by_id(int(offer["household"]))
		if household == null:
			continue
		if can_strike(city, offer):
			buttons.append(get_button(city, household, offer))
		else:
			lines.append(describe_offer(city, household, offer))
	var muted: Array = []
	if lines.is_empty() and buttons.is_empty():
		lines.append("No one can be asked now: each family is building, or at work the town can't spare.")
	elif count_lately(city) >= EconomyBalance.BARGAINS_A_SEASON:
		muted.append("You have struck %d bargains this season, and families will hear no more for now." % EconomyBalance.BARGAINS_A_SEASON)
	elif is_word_doubted(city):
		muted.append("You broke your word to %s, so nobody takes a promise." % city.bargains.get("broken_to", "a family"))
	if table.has("no_ground"):
		muted.append("%s found no ground for it." % city.get_household_label(int(table["no_ground"])))
	muted.append("The town has been asked too: others may take it up in their own time.")
	buttons.append({"text": "Leave it at asking", "detail": "Costs nothing.", "action": {"action": ACTION, "do": "close"}})
	return {"kind": "card", "title": "Who would work for %s?" % good, "tag": "their answers", "lines": lines, "buttons": buttons, "muted": muted, "columns": 1}

static func describe_offer(city: City, household: Household, offer: Dictionary) -> String:
	var name: String = city.get_household_label(household.id)
	match str(offer["says"]):
		ANYWAY:
			return "%s means to take up %s as it is. It needs no asking." % [name, name_work(offer["occupation"])]
		FREE:
			return "%s would take up %s because you ask." % [name, name_work(offer["occupation"])]
		NEVER:
			return "%s won't for any price: %s." % [name, offer["why"]]
		SHARE:
			return "%s would, if it keeps all it makes for a year. Against it: %s." % [name, offer["why"]]
	return "%s would for %s%s. Against it: %s." % [name, describe_goods(offer), " toward a house" if offer["says"] == WOOD else "", offer["why"]]

static func get_button(city: City, household: Household, offer: Dictionary) -> Dictionary:
	var name: String = city.get_household_label(household.id)
	var holding: Building = FamilyInitiative.get_holding(city, household)
	var leaves: String = " They leave their %s." % FamilyInitiative.describe_type(holding.type, false) if holding != null else ""
	var text: String = "Ask %s" % name
	var work: String = name_work(offer["occupation"])
	var detail: String = "Would take up %s because you ask." % work
	if offer["says"] == SHARE:
		text = "Agree with %s" % name
		detail = "Would take up %s and keep all it makes for a year. Against it: %s." % [work, offer["why"]]
	elif offer["says"] != FREE:
		var pays: bool = can_pay(city, offer)
		text = "%s %s %s" % ["Pay" if pays else "Promise", name, describe_goods(offer)]
		detail = "For %s. Against it: %s. In store: %d%s." % [work, offer["why"], TownLedger.get_community(city, offer["says"]), "" if pays else ", so you have %d days to find the rest" % EconomyBalance.BARGAIN_PROMISE_DAYS]
	var watchers: String = FamilyFavours.describe_watchers(city, household) if offer["says"] != FREE else ""
	return {"text": text, "detail": detail + leaves + (" " + watchers if watchers != "" else ""), "action": {"action": ACTION, "do": "strike", "household": household.id}}
