class_name FocusedAppeal
extends RefCounted

# Focused appeals (owner, 2026-11-01): the gathering asks the community for one thing the town lacks,
# for a while: someone to take up toolmaking, families to grow food, someone to cut wood. It is a
# request, not an order and not a priority:
#
# - it concerns one good, and pulls only on work that makes it (FamilyInitiative.get_work_desire),
#   weighed by each family's receptiveness like any ask (FamilyInitiative.get_receptiveness), in a
#   family's first choice of work and in a review it has its own reason for. It starts no review;
# - it lasts at most APPEAL_DAYS, and ends once as many families as it asks for have taken up the
#   work, so an answered ask stops pulling on everyone else;
# - it leaves the Community Priority, its stores rule and the Guiding Wisdoms as they are.
#
# The community's asks (docs/PLAYER_AUTHORITY_INVESTIGATION.md, owner 2026-11-08): an ask has a size
# ("two more families on food"), and under the gathering's view of the town (TownInfluence.town_view)
# asks are how families learn what the town needs. The gathering raises them itself at its monthly
# meeting (gather), from what its families can all see; the player may post an ask before the need
# shows, ask for more, or tell the gathering to leave one. The player's asks weigh no more than the
# gathering's: what a leader adds is timing, size and the choice of good, not weight.
#
# Before asking, the player sees which families are likely to answer and why (get_responses).

const APPEAL_DAYS: int = 90
# An ask's weight under the direct view (the rules before 2026-11-08).
const WEIGHT: float = 2.0
# Under the gathering's view an ask carries the weight of the town-need term it stands in for (fixed
# 2026-11-08, before any comparison): URGENT as a shortage within the season (SHORTAGE_WEIGHT), NEED
# as an essential good no one makes or food falling short (a calling's 3.0), COMFORT as what the town
# only goes without (COMFORT_NONE_WEIGHT + COMFORT_UNMET_WEIGHT).
const URGENT_WEIGHT: float = 4.0
const NEED_WEIGHT: float = 3.0
const COMFORT_WEIGHT: float = 1.5
const GATHERING_INTERVAL_DAYS: int = 30
# How long the gathering leaves an ask the player set aside.
const SET_ASIDE_DAYS: int = 90
const MAX_WANTED: int = 4
const BY_PLAYER: String = "player"
const BY_GATHERING: String = "gathering"
const ESSENTIALS: Array[String] = [TownInfluence.ACTIVITY_FOOD, TownInfluence.ACTIVITY_WOOD, TownInfluence.ACTIVITY_TOOLS]
# What each good's appeal asks for, in the gathering's words and on the card.
const ASKS: Dictionary = {
	"tools": "asks someone to take up toolmaking",
	"food": "asks families to grow food",
	"wood": "asks someone to cut wood",
}
const LIKELY: String = "likely"
const MIGHT: String = "might"
const UNLIKELY: String = "unlikely"
const NOT_LOOKING: String = "not looking again yet"

static func is_gathering_view(city: City) -> bool:
	return city.influence.town_view == TownInfluence.VIEW_GATHERING

static func is_active(city: City, good: String) -> bool:
	var appeal: Dictionary = city.influence.appeals.get(good, {})
	return not appeal.is_empty() and city.construction.day < get_until(appeal)

static func get_until(appeal: Dictionary) -> int:
	return int(appeal.get("until", int(appeal["day"]) + APPEAL_DAYS))

static func is_by_player(appeal: Dictionary) -> bool:
	return str(appeal.get("by", BY_PLAYER)) == BY_PLAYER

# Families the ask still waits for.
static func get_remaining(city: City, good: String) -> int:
	var appeal: Dictionary = city.influence.appeals.get(good, {})
	if appeal.is_empty():
		return 0
	return maxi(0, int(appeal["producers"]) + int(appeal.get("wanted", 1)) - FamilyInitiative.count_producers(city, good))

# Goods families can be asked for: what the work they may take up makes.
static func get_askable(city: City) -> Array[String]:
	var goods: Array[String] = []
	for occupation: String in FamilyInitiative.get_occupations(city):
		var good: String = FamilyInitiative.get_activity(occupation)
		if good != "" and not goods.has(good):
			goods.append(good)
	return goods

static func get_ask_text(good: String) -> String:
	return str(ASKS.get(good, "asks someone to make %s" % GoodsNeedBucketHelper.get_good_display_name(good).to_lower()))

static func make(city: City, good: String, wanted: int = 1) -> bool:
	if not (ASKS.has(good) or get_askable(city).has(good)) or is_active(city, good):
		return false
	var day: int = city.construction.day
	var weight: float = NEED_WEIGHT if ESSENTIALS.has(good) else COMFORT_WEIGHT
	city.influence.appeals[good] = {"day": day, "producers": FamilyInitiative.count_producers(city, good), "wanted": clampi(wanted, 1, MAX_WANTED), "by": BY_PLAYER, "weight": weight, "until": day + APPEAL_DAYS, "reason": ""}
	city.influence.asks_set_aside.erase(good)
	city.influence.appeals_made += 1
	return true

# The player asks for one more family than the standing ask does (or makes one), and takes it over
# from the gathering: it then lasts the player's APPEAL_DAYS, at no less than the gathering's weight.
static func ask_more(city: City, good: String) -> bool:
	if not is_active(city, good):
		return make(city, good)
	var appeal: Dictionary = city.influence.appeals[good]
	if get_remaining(city, good) >= MAX_WANTED:
		return false
	appeal["wanted"] = int(appeal.get("wanted", 1)) + 1
	appeal["by"] = BY_PLAYER
	appeal["until"] = city.construction.day + APPEAL_DAYS
	if ESSENTIALS.has(good):
		appeal["weight"] = maxf(float(appeal.get("weight", NEED_WEIGHT)), NEED_WEIGHT)
	city.influence.appeals_made += 1
	return true

# The player takes an ask back; under the gathering's view the gathering leaves it for SET_ASIDE_DAYS.
static func withdraw(city: City, good: String) -> void:
	city.influence.appeals.erase(good)
	if is_gathering_view(city):
		city.influence.asks_set_aside[good] = city.construction.day

# Daily (City.tick, after families' weekly choices): an ask ends once as many families as it asks for
# have taken up the work, or when its time is out; the gathering meets once a month.
static func advance_day(city: City) -> void:
	for good: String in city.influence.appeals.keys():
		var appeal: Dictionary = city.influence.appeals[good]
		if get_remaining(city, good) <= 0:
			city.influence.appeals_answered += 1
			city.influence.appeals.erase(good)
		elif city.construction.day >= get_until(appeal):
			city.influence.appeals.erase(good)
	gather(city)

# The gathering's monthly meeting, under its view of the town: it raises an ask for each need its
# families can all see, sized to the need, and lets its own asks the town no longer needs lapse. It
# never overrides an ask the player made, nor raises one the player set aside. What it sees of the
# town's hunger stands until its next meeting (gathering_food_danger): the lag is up to a month.
static func gather(city: City) -> void:
	var influence: TownInfluence = city.influence
	var day: int = city.construction.day
	if not is_gathering_view(city) or (influence.gathering_day >= 0 and day - influence.gathering_day < GATHERING_INTERVAL_DAYS):
		return
	influence.gathering_day = day
	influence.gathering_food_danger = get_food_danger(city)
	var needs: Dictionary = get_needs(city)
	for good: String in influence.appeals.keys():
		if not is_by_player(influence.appeals[good]) and not needs.has(good):
			influence.appeals.erase(good)
	for good: String in needs.keys():
		var need: Dictionary = needs[good]
		var standing: Dictionary = influence.appeals.get(good, {})
		if not standing.is_empty() and is_by_player(standing):
			continue
		if influence.asks_set_aside.has(good) and day - int(influence.asks_set_aside[good]) < SET_ASIDE_DAYS:
			continue
		if standing.is_empty():
			influence.asks_raised += 1
		influence.appeals[good] = {"day": day, "producers": FamilyInitiative.count_producers(city, good), "wanted": int(need["wanted"]), "by": BY_GATHERING, "weight": float(need["weight"]), "until": day + GATHERING_INTERVAL_DAYS + 1, "reason": str(need["reason"]), "voice": city.social.speaker_id if city.social.enabled else -1}

# How near hunger the town is, as its families judge it at the meeting: hunger near (the outlook) or
# a town growing less than it eats, the larger (as FamilyInitiative.get_hardship weighs them).
static func get_food_danger(city: City) -> float:
	var deficit: float = clampf((1.0 - FamilyInitiative.get_food_ratio(city)) * FamilyInitiative.DEFICIT_WEIGHT, 0.0, 1.0)
	return maxf(FamilyInitiative.get_food_outlook(city), deficit)

# What the gathering sees the town needs, from what all its families can see: good -> {"wanted",
# "weight", "reason"}. The same readings each family made for itself under the direct view.
static func get_needs(city: City) -> Dictionary:
	var needs: Dictionary = {}
	var food: String = TownInfluence.ACTIVITY_FOOD
	var ratio: float = FamilyInitiative.get_food_ratio(city)
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	var producers: int = FamilyInitiative.count_producers(city, food)
	var eats: float = float(city.get_food_consumption_for_population(city.get_total_population()))
	if ratio < 1.0 or coverage < 1.0:
		var output: float = FamilyInitiative.get_working_output(city, food)
		var per_family: float = output / producers if producers > 0 and output > 0.0 else city.get_base_building_output_amount("forager_garden")
		var wanted: int = clampi(ceili((eats - output) / maxf(0.5, per_family)), 1, MAX_WANTED)
		needs[food] = {"wanted": wanted, "weight": NEED_WEIGHT, "reason": "the town grows less food than it eats" if ratio < 1.0 else "the town will go hungry before the next harvest is in"}
	elif ratio < 1.25 or coverage < 1.25:
		needs[food] = {"wanted": 1, "weight": COMFORT_WEIGHT, "reason": "the town's food will only just last"}
	for good: String in [TownInfluence.ACTIVITY_WOOD, TownInfluence.ACTIVITY_TOOLS]:
		if FamilyInitiative.count_producers(city, good) > 0:
			continue
		var shortage: float = FamilyInitiative.get_shortage(city, good)
		var low: bool = int(city.resources.get(good, 0)) < (20 if good == TownInfluence.ACTIVITY_WOOD else 10)
		if shortage > 0.0:
			needs[good] = {"wanted": 1, "weight": URGENT_WEIGHT, "reason": "the town will run out of %s within the season, and no one here makes any" % TownInfluence.get_activity_name(good)}
		elif good == TownInfluence.ACTIVITY_WOOD:
			needs[good] = {"wanted": 1, "weight": NEED_WEIGHT, "reason": "no one cuts wood"}
		elif low:
			needs[good] = {"wanted": 1, "weight": NEED_WEIGHT, "reason": "tools are running out, and no one makes any"}
		else:
			needs[good] = {"wanted": 1, "weight": COMFORT_WEIGHT, "reason": "no one makes tools"}
	for good: String in get_askable(city):
		if ESSENTIALS.has(good) or FamilyInitiative.count_producers(city, good) > 0:
			continue
		var unmet: String = FamilyInitiative.get_unmet_need(city, good)
		var waiting_for: int = int(city.construction.get_committed_materials().get(good, 0)) - int(city.resources.get(good, 0))
		if unmet != "":
			needs[good] = {"wanted": 1, "weight": COMFORT_WEIGHT, "reason": "the town goes without " + unmet}
		elif waiting_for > 0:
			needs[good] = {"wanted": 1, "weight": COMFORT_WEIGHT, "reason": "the town's building waits for " + GoodsNeedBucketHelper.get_good_display_name(good).to_lower()}
	return needs

# The ask's weight in a family's wish to take up work making `good`; returns the weight added. What
# the town only goes without counts for less as hunger nears (`comfort`, as the terms it stands for).
static func add_appeal(city: City, household: Household, good: String, terms: Array, comfort: float = 1.0) -> float:
	if not is_active(city, good) or get_remaining(city, good) <= 0:
		return 0.0
	var appeal: Dictionary = city.influence.appeals[good]
	var base: float = WEIGHT
	if is_gathering_view(city):
		base = float(appeal.get("weight", NEED_WEIGHT))
		if base <= COMFORT_WEIGHT:
			base *= comfort
	if base <= 0.0:
		return 0.0
	var receptive: Dictionary = FamilyInitiative.get_receptiveness(household, city, CommunityPriority.KIND_DIRECTING)
	var weight: float = base * float(receptive["factor"])
	FamilyInitiative.add(terms, weight, "the gathering %s%s" % [describe_ask(city, good), receptive["note"]])
	return weight

# The ask in words: "asks families to grow food (2 more families): the town grows less food than it eats".
static func describe_ask(city: City, good: String) -> String:
	var appeal: Dictionary = city.influence.appeals.get(good, {})
	var remaining: int = get_remaining(city, good)
	var text: String = get_ask_text(good)
	if remaining > 1:
		text += " (%d more families)" % remaining
	var reason: String = str(appeal.get("reason", ""))
	if reason != "":
		text += ": " + reason
	return text

# The families who have answered a standing ask: taken up its work since it was made.
static func get_answered(city: City, good: String) -> Array[Household]:
	var answered: Array[Household] = []
	var appeal: Dictionary = city.influence.appeals.get(good, {})
	if appeal.is_empty():
		return answered
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) == good and household.work_since >= int(appeal["day"]):
			answered.append(household)
	return answered

# How each family would likely answer an appeal for `good`, as if it were made now, with its
# reasons: [{"household", "outlook", "reasons"}], most likely first. A family without work weighs
# it in its next choice; a family at work only when it next looks at its work for its own reasons.
# Changes nothing: the appeal is set and taken back as predict_improvement does.
static func get_responses(city: City, good: String) -> Array[Dictionary]:
	var had: Dictionary = city.influence.appeals.get(good, {})
	city.influence.appeals[good] = {"day": city.construction.day, "producers": FamilyInitiative.count_producers(city, good)}
	# The panel asks this of every family and trade: without the memo it took over a second in a new town.
	var own_memo: bool = not FamilyInitiative.has_memo(city)
	if own_memo:
		FamilyInitiative.open_memo(city)
	var responses: Array[Dictionary] = []
	for household: Household in city.households:
		if household.labor_capacity <= 0:
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) == good:
			continue
		var best_asked: Dictionary = {}
		var best_asked_score: float = -INF
		for occupation: String in FamilyInitiative.get_occupations(city):
			if FamilyInitiative.get_activity(occupation) != good:
				continue
			var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, occupation)
			if bool(desire["available"]) and float(desire["score"]) > best_asked_score:
				best_asked_score = float(desire["score"])
				best_asked = desire
		if best_asked.is_empty():
			continue
		var outlook: String = UNLIKELY
		if holding == null:
			var best_other: float = -INF
			for occupation: String in FamilyInitiative.get_occupations(city):
				if FamilyInitiative.get_activity(occupation) == good:
					continue
				var other: Dictionary = FamilyInitiative.get_work_desire(city, household, occupation)
				if bool(other["available"]):
					best_other = maxf(best_other, float(other["score"]))
			var lead: float = best_asked_score - best_other
			outlook = LIKELY if lead >= FamilyInitiative.NOISE * 2.0 else MIGHT if lead > -FamilyInitiative.NOISE * 2.0 else UNLIKELY
		elif FamilyInitiative.get_activity(holding.type) != "":
			var margin: float = best_asked_score - float(OccupationReview.get_stay_desire(city, household, holding)["score"])
			var looking: bool = OccupationReview.is_due(city, household) or OccupationReview.is_due_in_danger(city, household)
			if margin >= OccupationReview.CHANGE_MARGIN + 1.0:
				outlook = LIKELY if looking else NOT_LOOKING
			elif margin >= OccupationReview.CHANGE_MARGIN - 1.5:
				outlook = MIGHT if looking else NOT_LOOKING
		responses.append({"household": household, "outlook": outlook, "reasons": FamilyInitiative.get_reasons(best_asked["terms"], outlook != UNLIKELY, 2)})
	if own_memo:
		FamilyInitiative.close_memo(city)
	if had.is_empty():
		city.influence.appeals.erase(good)
	else:
		city.influence.appeals[good] = had
	var order: Dictionary = {LIKELY: 0, MIGHT: 1, NOT_LOOKING: 2, UNLIKELY: 3}
	responses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(order[a["outlook"]]) < int(order[b["outlook"]]) or (a["outlook"] == b["outlook"] and (a["household"] as Household).id < (b["household"] as Household).id))
	return responses

const HELD_BACK: String = " held back"
# How long an ask stands before it is told who hasn't taken it up.
const HEARD_AFTER_DAYS: int = 12

# Why the families readiest for other work haven't taken this up, in their own reasons, a line each: those without work
# first, then those newest at theirs. Changes nothing.
static func get_held_back(city: City, good: String, most: int = 3) -> Array[String]:
	var lines: Array[String] = []
	var families: Array = city.households.filter(func(household: Household) -> bool:
		var held: Building = FamilyInitiative.get_holding(city, household)
		return household.labor_capacity > 0 and (held == null or FamilyInitiative.get_activity(held.type) != good) and not FamilyInitiative.has_own_project(city, household))
	families.sort_custom(func(a: Household, b: Household) -> bool:
		var a_free: bool = FamilyInitiative.get_holding(city, a) == null
		return a_free if a_free != (FamilyInitiative.get_holding(city, b) == null) else (a.work_since > b.work_since if a.work_since != b.work_since else a.id < b.id))
	var occupations: Array = FamilyInitiative.get_occupations(city).filter(func(occupation: String) -> bool: return FamilyInitiative.get_activity(occupation) == good)
	for household: Household in families.slice(0, most):
		lines.append("%s %s." % [city.get_household_label(household.id), get_why_held_back(city, household, occupations)])
	return lines

static func get_why_held_back(city: City, household: Household, occupations: Array) -> String:
	var best: Dictionary = {}
	for occupation: String in occupations:
		var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, occupation)
		if bool(desire["available"]) and (best.is_empty() or float(desire["score"]) > float(best["score"])):
			best = desire
	if best.is_empty():
		return "found no ground for it within reach"
	var holding: Building = FamilyInitiative.get_holding(city, household)
	var against: Array[String] = FamilyInitiative.get_reasons(best["terms"], false, 1)
	if holding != null:
		var keeps: Array[String] = FamilyInitiative.get_reasons(OccupationReview.get_stay_desire(city, household, holding)["terms"], true, 1)
		return "keeps %s%s" % [FamilyInitiative.describe_type(holding.type, true), ": " + keeps[0] if not keeps.is_empty() else ": " + against[0] if not against.is_empty() else ""]
	return "holds back: %s" % against[0] if not against.is_empty() else "wants other work more"

# The card's lines about an appeal for `good`: the one standing, or who would likely answer one.
static func describe(city: City, good: String) -> Array:
	var lines: Array = []
	if is_active(city, good):
		var appeal: Dictionary = city.influence.appeals[good]
		var who: String = "at your word" if is_by_player(appeal) else "at its own meeting"
		var voice: int = int(appeal.get("voice", -1))
		if not is_by_player(appeal) and voice >= 0 and city.social.find(voice) != null:
			who = "at the Speaker's call, %s" % city.get_household_label(voice)
		lines.append("The gathering %s (%s, %d days ago, for %d more); families weigh it for themselves." % [describe_ask(city, good), who, city.construction.day - int(appeal["day"]), get_until(appeal) - city.construction.day])
		var answered: Array[String] = []
		for household: Household in get_answered(city, good):
			answered.append(city.get_household_label(household.id))
		if not answered.is_empty():
			lines.append("Answered so far by " + ", ".join(answered) + ".")
		elif city.construction.day - int(appeal["day"]) >= HEARD_AFTER_DAYS:
			var why: Dictionary = _likely.get(good + HELD_BACK, {})
			if not in_passing and (why.is_empty() or why["town"] != city.get_instance_id() or city.construction.day - int(why["day"]) >= LIKELY_DAYS):
				why = {"town": city.get_instance_id(), "day": city.construction.day, "lines": get_held_back(city, good)}
				_likely[good + HELD_BACK] = why
			if not why.is_empty() and why["town"] == city.get_instance_id():
				lines.append_array(why["lines"])
		return lines
	# Asking every family what it would do is slow, and the panel redraws every day: the answer stands for some days,
	# or until someone's work, home or the town's asks change.
	var state: Array = [city.get_instance_id(), city.households.size(), city.buildings.size(), city.construction.projects.size(), city.influence.priority, city.influence.appeals.keys()]
	var kept: Dictionary = _likely.get(good, {})
	# While the clock runs the last answer stands, or none: asking would hold the game up for up to a second.
	if in_passing:
		var still_here: bool = not kept.is_empty() and kept["state"][0] == city.get_instance_id() and absi(city.construction.day - int(kept["day"])) <= Calendar.DAYS_PER_MONTH
		return (kept["lines"] as Array).duplicate() if still_here else ["Stop the clock to hear who would likely answer an appeal."]
	if kept.is_empty() or kept["state"] != state or absi(city.construction.day - int(kept["day"])) >= LIKELY_DAYS:
		kept = {"state": state, "day": city.construction.day, "lines": describe_likely(city, good)}
		_likely[good] = kept
	return (kept["lines"] as Array).duplicate()

const LIKELY_DAYS: int = 5
static var in_passing: bool = false
static var _likely: Dictionary = {}

static func describe_likely(city: City, good: String) -> Array:
	var lines: Array = []
	var responses: Array[Dictionary] = get_responses(city, good)
	var likely: Array = responses.filter(func(r: Dictionary) -> bool: return r["outlook"] == LIKELY or r["outlook"] == MIGHT)
	if likely.is_empty():
		lines.append("If the gathering %s, no family is likely to answer now." % get_ask_text(good))
	else:
		var names: Array[String] = []
		for response: Dictionary in likely.slice(0, 2):
			names.append("%s %s answer (%s)" % [city.get_household_label((response["household"] as Household).id), "would likely" if response["outlook"] == LIKELY else "might", "; ".join(response["reasons"])])
		lines.append("If the gathering %s: %s." % [get_ask_text(good), "; ".join(names)])
	return lines
