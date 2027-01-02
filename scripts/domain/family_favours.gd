class_name FamilyFavours
extends RefCounted

# What the player does for one family, from that family's own page (docs/FAMILIES_IN_PLAY.md): what it thinks of them and why,
# what it would do if asked, an honour, a house on ground it likes, its workplace for its own. Its friends are glad of what is
# done for it, and those at odds with it mind, a little each time, and the button says who before it is pressed.
# State: Household.trust_log and City.favours {"honour_day", "honoured" (the last one: "household", "category", "glad", "mind")}.

const PART: String = "family_favours"
const ACTION: String = "family"
const ASKS_KEPT: String = "family_asks"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and city.social.enabled

# --- What it thinks of you, and why ---------------------------------------------------------------------------------

# TownSocial.adjust_trust: what moved this family's trust: [{"day", "amount", "why"}], the newest last. The same cause
# within a year is one entry.
static func record(city: City, household: Household, amount: float, why: String) -> void:
	if not is_on(city) or why == "" or is_zero_approx(amount):
		return
	var day: int = city.construction.day
	for entry: Dictionary in household.trust_log:
		if str(entry["why"]) == why and day - int(entry["day"]) < EconomyBalance.TRUST_LOG_DAYS:
			entry["amount"] = float(entry["amount"]) + amount
			entry["day"] = day
			household.trust_log.erase(entry)
			household.trust_log.append(entry)
			return
	household.trust_log.append({"day": day, "amount": amount, "why": why})
	if household.trust_log.size() > EconomyBalance.TRUST_LOG_KEPT:
		household.trust_log.pop_front()

# What weighed most within the year, up to `most`: [{"text", "good"}].
static func get_trust_reasons(city: City, household: Household, most: int = 3) -> Array:
	var lately: Array = household.trust_log.filter(func(entry: Dictionary) -> bool: return city.construction.day - int(entry["day"]) < EconomyBalance.TRUST_LOG_DAYS and absf(float(entry["amount"])) >= EconomyBalance.TRUST_LOG_SHOWN)
	lately.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(float(a["amount"])) > absf(float(b["amount"])))
	return lately.slice(0, most).map(func(entry: Dictionary) -> Dictionary:
		var why: String = WHYS.get(entry["why"], entry["why"])
		return {"text": why.left(1).to_upper() + why.substr(1), "good": float(entry["amount"]) > 0.0})

# The causes the simulation names in few words, as the family would put them to the player.
const WHYS: Dictionary = {
	"petition answered": "You gave it what it asked for",
	"neighbours of its ways": "You housed it beside families of its ways",
	"neighbours it can't abide": "You housed it beside families it can't abide",
	"petition refused": "You refused what it asked for",
	"petition unheard": "You never answered what it asked",
	"honoured": "You honoured it",
	"deserved recognition": "You honoured a family that earned it",
	"undeserved recognition": "You honoured a family that hadn't earned it",
	"favouritism": "You favoured another family",
	"hardship answered": "Families in need were helped",
	"arbitrary requirement": "Land was taken for the town",
	"promise kept": "A promise was kept",
	"promise broken": "A promise was broken",
	"held back in hardship": "The store held back while it was in want",
	"steady decisions": "You keep to what you decide",
	"decisions keep changing": "You keep changing what you decide",
	"shared work finished": "The town finished a work together",
	"poor ground": "It was given poor ground",
	"what it may do abroad": "How you answered its venture abroad",
	"who plans the town": "Who plans the town",
	"the woods": "What you had done with the woods",
}

# --- Its friends are glad, and its rivals mind ------------------------------------------------------------------------

# Those a favour to this family touches: {"glad": [Household], "mind": [Household]}, by what they feel for it.
static func get_watchers(city: City, household: Household) -> Dictionary:
	var watchers: Dictionary = {"glad": [], "mind": []}
	for other: Household in city.households:
		if other == household:
			continue
		var feels: int = HouseholdMemory.get_disposition(other, household.id)
		if feels >= (1 if HouseholdMemory.is_kin(other, household) else EconomyBalance.FAVOUR_FRIEND_AT):
			watchers["glad"].append(other)
		elif feels <= -EconomyBalance.FAVOUR_RIVAL_AT:
			watchers["mind"].append(other)
	return watchers

static func feel(city: City, household: Household) -> void:
	if not is_on(city):
		return
	var watchers: Dictionary = get_watchers(city, household)
	var label: String = city.get_household_label(household.id)
	for other: Household in watchers["glad"]:
		city.social.adjust_trust(other, EconomyBalance.FAVOUR_GLAD, "a friend favoured", "you did well by %s" % label)
	for other: Household in watchers["mind"]:
		city.social.adjust_trust(other, -EconomyBalance.FAVOUR_MINDED, "a rival favoured", "you favoured %s, whom it can't abide" % label)

# "Ewan Reed will be glad of it; Tom Ash will mind." for a button, "" when it touches no one.
static func describe_watchers(city: City, household: Household) -> String:
	if not is_on(city):
		return ""
	var watchers: Dictionary = get_watchers(city, household)
	var parts: Array[String] = []
	if not watchers["glad"].is_empty():
		parts.append("%s will be glad of it" % name_some(city, watchers["glad"]))
	if not watchers["mind"].is_empty():
		parts.append("%s will mind" % name_some(city, watchers["mind"]))
	return "; ".join(parts) + "." if not parts.is_empty() else ""

static func name_some(city: City, families: Array) -> String:
	var first: String = city.get_household_label(families[0].id)
	match families.size():
		1:
			return first
		2:
			return "%s and %s" % [first, city.get_household_label(families[1].id)]
	return "%s and %d others" % [first, families.size() - 1]

# --- Asking it for work -------------------------------------------------------------------------------------------------

# Why it can't be asked for any work now, "" when it can.
static func get_why_not_asked(city: City, household: Household) -> String:
	var bargain: Dictionary = Bargains.get_bound(city, household)
	if not bargain.is_empty():
		return "It gave you its word on %s, until %s." % [GoodsNeedBucketHelper.get_good_display_name(bargain["good"]).to_lower(), SettlementStage.format_day(city, int(bargain["until"]))]
	if household.labor_capacity <= 0:
		return "No one in it can take up work."
	if household.kept_at_work:
		return "You keep it at the work it has."
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if household.work_change_from >= 0 or FamilyInitiative.has_own_project(city, household) or city.construction.is_promised_to_workplace(household.id):
		return "It is building, and can be asked when that is done."
	if holding != null and FamilyInitiative.is_last_maker(city, FamilyInitiative.get_activity(holding.type)) and Bargains.get_idle_for(city, holding) == "":
		return "No one else here does its work, so it stays."
	if Bargains.count_lately(city) >= EconomyBalance.BARGAINS_A_SEASON:
		return "You have struck %d bargains this season. Families will hear no more for now." % EconomyBalance.BARGAINS_A_SEASON
	return ""

# Why none of the kinds of work the town could use may be asked of it, where nothing above stands in the way.
static func get_why_none(city: City, household: Household) -> String:
	if TownCommons.is_in_danger(household):
		return "It is in want, and sees to its own table first."
	if FoundingStakes.is_asking(city, household, false) or GroundMarks.is_waiting(city, household, false):
		return "It is waiting to begin a place of its own."
	return "It does already what the town is short of."

# What is worth asking for: what every town lives on, and what this one goes without.
static func get_wanted(city: City) -> Array:
	var needs: Dictionary = FocusedAppeal.get_needs(city)
	return FocusedAppeal.get_askable(city).filter(func(good: String) -> bool: return FocusedAppeal.ESSENTIALS.has(good) or needs.has(good))

# What this family says to each kind of work, the nearest to yes first: Bargains.get_offer's, with "good". Worked out once
# while nothing changes: each trade is weighed once, not once for every good.
static func get_asks(city: City, household: Household) -> Array:
	if not is_on(city) or not Bargains.is_on(city) or get_why_not_asked(city, household) != "":
		return []
	var key: Array = [household.id, city.construction.day, city.construction.projects.size(), household.trust, Bargains.get_struck(city).size(), household.assigned_building_ids.size()]
	var kept: Dictionary = city._notes.get(ASKS_KEPT, {})
	if kept.get("key", []) == key:
		return kept["asks"]
	var asks: Array = []
	var known: Dictionary = {}
	var own_memo: bool = not FamilyInitiative.has_memo(city)
	if own_memo:
		FamilyInitiative.open_memo(city)
	for good: String in get_wanted(city):
		if not Bargains.can_be_asked(city, household, good):
			continue
		var offer: Dictionary = Bargains.get_offer(city, household, FamilyInitiative.get_occupations(city).filter(func(occupation: String) -> bool: return FamilyInitiative.get_activity(occupation) == good), known)
		if not offer.is_empty():
			offer["good"] = good
			asks.append(offer)
	if own_memo:
		FamilyInitiative.close_memo(city)
	asks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["gap"]) < float(b["gap"]) or (float(a["gap"]) == float(b["gap"]) and str(a["good"]) < str(b["good"])))
	city._notes[ASKS_KEPT] = {"key": key, "asks": asks}
	return asks

# The family's answer stands on its page, so pressing it strikes the bargain at once.
static func ask(city: City, household: Household, good: String) -> bool:
	for offer: Dictionary in get_asks(city, household):
		if str(offer["good"]) != good:
			continue
		var before: Dictionary = city.bargains.get("table", {})
		city.bargains["table"] = {"good": good, "day": city.construction.day, "offers": [offer]}
		var struck: bool = Bargains.strike(city, household.id)
		city.bargains.erase("table")
		if not before.is_empty():
			city.bargains["table"] = before
		return struck
	return false

# --- Honouring it -------------------------------------------------------------------------------------------------------

# Honoured for what, by TownSocial's kinds.
const HONOURED_FOR: Dictionary = {"service": "the help they gave", "achievement": "what they built up", "craft": "their craft", "civic": "keeping the peace"}

static func get_days_to_honour(city: City) -> int:
	return maxi(0, int(city.favours.get("honour_day", -EconomyBalance.HONOUR_EVERY_DAYS)) + EconomyBalance.HONOUR_EVERY_DAYS - city.construction.day)

# What it has done most of beside the town's middle, and how the others would take it being honoured for that:
# {"category", "glad": [Household], "mind": [[Household, why]]}; {} while it has done nothing that stands out.
static func weigh_honour(city: City, household: Household) -> Dictionary:
	var social: TownSocial = city.social
	var best: String = ""
	var most: float = 0.0
	for category: String in TownSocial.RECOGNITIONS:
		var merit: float = social.get_merit(household, category)
		if merit >= 1.0 and merit - social.get_middle_merit(category) >= most and (best == "" or merit - social.get_middle_merit(category) > most):
			most = merit - social.get_middle_merit(category)
			best = category
	if best == "":
		return {}
	var honour: Dictionary = {"category": best, "glad": [], "mind": []}
	var middle: float = social.get_middle_merit(best)
	for observer: Household in city.households:
		if observer == household:
			continue
		var weighed: Dictionary = social.weigh_recognition(observer, household, best, middle, social.is_prosperous(household), social.serves_town(household, best), 1)
		if float(weighed["score"]) >= TownSocial.HONOUR_FAIR_AT:
			honour["glad"].append(observer)
		elif float(weighed["score"]) <= TownSocial.HONOUR_UNFAIR_AT:
			var why: Array[String] = FamilyInitiative.get_reasons(weighed["terms"], false, 1)
			honour["mind"].append([observer, why[0] if not why.is_empty() else ""])
	return honour

static func honour(city: City, household: Household) -> bool:
	var weighed: Dictionary = weigh_honour(city, household)
	if weighed.is_empty() or not can_honour(city) or get_days_to_honour(city) > 0:
		return false
	city.social.recognize(household, weighed["category"])
	city.favours["honour_day"] = city.construction.day
	city.favours["honoured"] = {"household": household.id, "category": weighed["category"], "glad": weighed["glad"].size(), "mind": weighed["mind"].size()}
	return true

# The camp has nothing behind it to honour yet.
static func can_honour(city: City) -> bool:
	return is_on(city) and city.settlement.stage >= SettlementStage.HAMLET

# --- A house for it ------------------------------------------------------------------------------------------------------

static func can_house(city: City, household: Household) -> bool:
	return is_on(city) and FounderBuilds.is_on(city) and household.housing_status != Household.RESIDENCE_HOUSED and city.construction.get_home_project_for(household.id) == null

# How it takes this ground: {"loss" (tiles of walk it is worse by than its own choice), "why"}. `favourite`: its own choice,
# which takes a while to look for.
static func judge_ground(city: City, household: Household, tile: Vector2i, favourite: Dictionary = {}) -> Dictionary:
	if favourite.is_empty():
		favourite = HomeSites.choose(city, household, FounderBuilds.HOME)
	var terms: Array = HomeSites.get_terms(city, household, tile, HomeSites.get_context(city, household), true)
	if (favourite["tile"] as Vector2i).x < 0 or terms.is_empty():
		return {"tile": tile, "loss": 0.0, "why": ""}
	return {"tile": tile, "loss": FamilyInitiative.sum(favourite["terms"]) - FamilyInitiative.sum(terms), "why": FoundingStakes.find_worst(favourite["terms"], terms)}

static func put_house(city: City, household: Household, tile: Vector2i) -> ConstructionProject:
	if not can_house(city, household) or FounderBuilds.check(city, FounderBuilds.HOME, tile)["is_valid"] != true:
		return null
	var found: Dictionary = judge_ground(city, household, tile)
	if not FoundingStakes.suits(household, found):
		return null
	var project: ConstructionProject = city.construction.request_building(FounderBuilds.HOME, tile)
	if project == null:
		return null
	project.claimant_household_id = household.id
	city.founding["built_day"] = city.construction.day
	if NextDoor.is_on(city):
		NextDoor.remember(city, household, TownLogistics.center_tile(project.tile, project.size))
	var asked: Dictionary = FoundingStakes.get_ask(city, household.id, true)
	if not asked.is_empty():
		FoundingStakes.get_list(city, "asks").erase(asked)
	FoundingStakes.feel(city, household, found, true, project)
	city.social.adjust_trust(household, EconomyBalance.FAVOUR_HOUSE_TRUST, "the house you built for it")
	feel(city, household)
	return project

# The ground under the pointer, as this family sees it: {"text", "bad"}.
static func describe_ground(city: City, household: Household, tile: Vector2i, favourite: Dictionary) -> Dictionary:
	var found: Dictionary = judge_ground(city, household, tile, favourite)
	var why: String = str(found["why"])
	var beside: String = NextDoor.describe(city, household, tile)
	if not FoundingStakes.suits(household, found):
		return {"text": "They won't live here%s. %s" % [": " + why if why != "" else "", beside], "bad": true}
	if float(found["loss"]) >= EconomyBalance.STAKE_POOR * FoundingStakes.get_patience(household):
		return {"text": "They would take it, but think it poor ground%s. %s" % [": " + why if why != "" else "", beside], "bad": false}
	return {"text": "They would live here gladly. " + beside, "bad": false}

# --- Its workplace for its own ---------------------------------------------------------------------------------------------

# The town's own place this family works, {} when it works its own, or may buy it already.
static func get_lent_place(city: City, household: Household) -> Dictionary:
	if not is_on(city) or not FounderBuilds.is_on(city):
		return {}
	var place: Dictionary = FounderBuilds.get_place(city, FamilyInitiative.get_holding(city, household))
	return place if not place.is_empty() and int(place["household"]) == household.id and str(place["terms"]) != FounderBuilds.BUY else {}

# FamilyAmbitions: a family that prizes its own holdings comes to want the place it has worked for a while.
static func wants_own(city: City, household: Household) -> bool:
	var place: Dictionary = get_lent_place(city, household)
	if place.is_empty() or int(place["since"]) < 0 or city.construction.day - int(place["since"]) < EconomyBalance.OWN_PLACE_DAYS:
		return false
	var prizes: int = 0
	for value: String in EconomyBalance.OWN_PLACE_VALUES:
		prizes += HouseholdCharacter.get_strength(household, value)
	return prizes >= EconomyBalance.OWN_PLACE_PRIZED

static func has_own(city: City, household: Household) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return holding != null and not holding.is_tier0() and FounderBuilds.get_place(city, holding).is_empty()

static func give_place(city: City, household: Household) -> bool:
	var place: Dictionary = get_lent_place(city, household)
	if place.is_empty():
		return false
	var building: Building = FamilyInitiative.get_holding(city, household)
	FounderBuilds.hand_over(city, place, building, household)
	city.founding["given"] = int(city.founding.get("given", 0)) + 1
	city.social.adjust_trust(household, EconomyBalance.FAVOUR_PLACE_TRUST, "you gave it its %s for its own" % FamilyInitiative.describe_type(building.type, false))
	city.social.note(household, "Was given its %s by the town" % FamilyInitiative.describe_type(building.type, false))
	HouseholdMemory.remember(city, household, "place_given", "The town gave us our %s for our own" % FamilyInitiative.describe_type(building.type, false), null, 2.0, [] as Array[String])
	feel(city, household)
	return true

# --- From the page ------------------------------------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	var household: Household = city.get_household_by_id(int(option["household"]))
	if household == null or not is_on(city):
		return
	match str(option["do"]):
		"ask":
			ask(city, household, str(option["good"]))
		"honour":
			honour(city, household)
		"give_place":
			give_place(city, household)
