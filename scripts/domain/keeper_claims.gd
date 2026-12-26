class_name KeeperClaims
extends RefCounted

# Who names a town's keeper (docs/REALM.md, R5). A keeper sent by the player (TownSteward) rules people who may want
# someone else, and may say so.
#
# - Once a keeper has had a year, families who would sooner have another ask for it by name at a council. The player gives
#   that family the town, or keeps the one they sent. Silence is a refusal, and those who asked remember.
# - A town founded from the player's own can be granted the choice for good, and then it isn't the player's to make:
#   its people name the keeper each year (it likes the realm better, and its keeper owes the player nothing), or one
#   house holds it for its line (loyal while the gift is fresh, and every year more its own master).
# - Taking a grant back is a broken word to the whole town.
#
# Kept in City.steward: "claim" ({"id", "until"}), "claims" (how many were ever made), "refused" (the day of the last
# refusal), "named" (the day its people last chose). In City.realm: "grant" and "granted" (the day).

const TOWN: String = "town"
const HOUSE: String = "house"
const GRANTS: Array[String] = [TOWN, HOUSE]

static func get_grant(city: City) -> String:
	return str(city.realm.get("grant", ""))

static func get_claim(city: City) -> Dictionary:
	return city.steward.get("claim", {})

# The family asked for, while the asking stands.
static func get_claimant(city: City) -> Household:
	return null if get_claim(city).is_empty() else city.get_household_by_id(int(get_claim(city)["id"]))

static func get_claims_made(city: City) -> int:
	return int(city.steward.get("claims", 0))

# --- What the families think ------------------------------------------------------------------------------------------

static func judge(city: City, observer: Household, chosen: Household) -> float:
	return float(TownRegard.judge_appointment(city, observer, chosen, false)["score"])

# The families that would clearly sooner have the one than the other: {"rival": [Household], "keeper": [Household]}.
static func get_sides(city: City, rival: Household, keeper: Household) -> Dictionary:
	var sides: Dictionary = {"rival": [], "keeper": []}
	for observer: Household in city.households:
		if observer == rival or observer == keeper:
			continue
		var prefers: float = judge(city, observer, rival) - judge(city, observer, keeper)
		if absf(prefers) >= EconomyBalance.CLAIM_PREFERS:
			sides["rival" if prefers > 0.0 else "keeper"].append(observer)
	return sides

static func count_lead(sides: Dictionary) -> int:
	return (sides["rival"] as Array).size() - (sides["keeper"] as Array).size()

# The family most clearly wanted over the keeper, or null when none is wanted by enough.
static func find_rival(city: City, keeper: Household) -> Household:
	var best: Household = null
	var most: int = maxi(EconomyBalance.CLAIM_LEAST, ceili(EconomyBalance.CLAIM_LEAD * city.households.size())) - 1
	for candidate: Household in TownSteward.get_candidates(city):
		var lead: int = count_lead(get_sides(city, candidate, keeper))
		if lead > most:
			best = candidate
			most = lead
	return best

# Whom its people would name: the best thought of, and the one who has it unless another is clearly better thought of.
static func find_choice(city: City) -> Household:
	var best: Household = TownSteward.get_keeper(city)
	if best != null and best.working_adults <= 0:
		best = null
	var most: float = -INF if best == null else get_liking(city, best) + EconomyBalance.CLAIM_CHOICE_EDGE
	for candidate: Household in TownSteward.get_candidates(city):
		var liking: float = get_liking(city, candidate)
		if liking > most:
			best = candidate
			most = liking
	return best

# What the other families think of its having the town, on the average.
static func get_liking(city: City, household: Household) -> float:
	var sum: float = 0.0
	for observer: Household in city.households:
		if observer != household:
			sum += judge(city, observer, household)
	return sum / maxi(1, city.households.size() - 1)

# --- Its days -----------------------------------------------------------------------------------------------------------

# Before a kept town's day (TownSteward.advance_day), so whoever has the town by then rules it.
static func advance_day(city: City, council: bool) -> void:
	var today: int = city.construction.day
	if get_grant(city) == TOWN:
		if council and today - int(city.steward.get("named", -Calendar.DAYS_PER_YEAR)) >= Calendar.DAYS_PER_YEAR:
			hold_choice(city)
		return
	if not get_claim(city).is_empty():
		if get_claimant(city) == null:
			city.steward.erase("claim")
		elif today >= int(get_claim(city)["until"]):
			refuse(city)
		return
	if not council or get_grant(city) != "" or today - int(city.steward["since"]) < Calendar.DAYS_PER_YEAR or today - int(city.steward.get("refused", -Calendar.DAYS_PER_YEAR)) < Calendar.DAYS_PER_YEAR:
		return
	var rival: Household = find_rival(city, TownSteward.get_keeper(city))
	if rival != null:
		city.steward["claim"] = {"id": rival.id, "until": today + EconomyBalance.CLAIM_WAITS}
		# The player hears of it at once (main.pause_for_new_decision).
		city.steward["claims"] = get_claims_made(city) + 1
		city.settlement.record("claim_%d_%d" % [rival.id, today], "Families asked for %s to keep the town" % FamilyNames.get_full(city, rival))

# The town names its keeper. One who loses it so takes it far better than one dismissed.
static func hold_choice(city: City) -> void:
	var keeper: Household = TownSteward.get_keeper(city)
	var chosen: Household = find_choice(city)
	city.steward["named"] = city.construction.day
	if chosen == null:
		return
	if chosen == keeper:
		city.steward["news"] = "The town chose %s again." % FamilyNames.get_full(city, chosen)
		return
	pass_on(city, chosen, "%s was chosen by the town to keep it")
	city.steward["news"] = "The town chose %s to keep it." % FamilyNames.get_full(city, chosen)
	if keeper != null:
		city.social.adjust_trust(keeper, -EconomyBalance.CLAIM_FELT, "the town chose another to keep it")

static func pass_on(city: City, chosen: Household, line: String) -> void:
	TownSteward.take_post(city, chosen, str(city.steward.get("charge", TownSteward.FREE)), line)
	HouseholdMemory.experience(city, chosen, "honoured", "The town was given into its keeping", null, {"benefit": 1, "category": TownSocial.RECOGNITION_CIVIC})

# --- The player's answers -----------------------------------------------------------------------------------------------

static func move_bond(city: City, by: float) -> void:
	if Realm.is_held(city):
		city.realm["bond"] = clampf(Realm.get_bond(city) + by, 0.0, 100.0)

static func accept(city: City) -> bool:
	var rival: Household = get_claimant(city)
	var keeper: Household = TownSteward.get_keeper(city)
	if rival == null or keeper == null or rival.working_adults <= 0:
		return false
	var sides: Dictionary = get_sides(city, rival, keeper)
	pass_on(city, rival, "%s was given the keeping of the town, as its families asked")
	city.social.adjust_trust(keeper, -EconomyBalance.STEWARD_DISMISSED, "the town was taken out of its keeping")
	for household: Household in sides["rival"]:
		city.social.adjust_trust(household, EconomyBalance.CLAIM_FELT, "you gave the town the keeper it asked for")
	for household: Household in sides["keeper"]:
		city.social.adjust_trust(household, -EconomyBalance.CLAIM_FELT, "a keeper it backed was set aside")
	move_bond(city, EconomyBalance.CLAIM_HEARD_BOND)
	return true

static func refuse(city: City) -> void:
	var rival: Household = get_claimant(city)
	var keeper: Household = TownSteward.get_keeper(city)
	city.steward.erase("claim")
	city.steward["refused"] = city.construction.day
	if rival == null or keeper == null:
		return
	for household: Household in get_sides(city, rival, keeper)["rival"] + [rival]:
		city.social.adjust_trust(household, -EconomyBalance.CLAIM_FELT, "it asked for another keeper, and you kept yours")
	move_bond(city, -EconomyBalance.CLAIM_REFUSED_BOND)

static func can_grant(city: City) -> bool:
	return Realm.is_held(city) and TownSteward.is_kept(city) and get_grant(city) == ""

static func grant(city: City, to: String) -> bool:
	if not can_grant(city) or not GRANTS.has(to):
		return false
	city.realm["grant"] = to
	city.realm["granted"] = city.construction.day
	city.steward.erase("claim")
	if to == TOWN:
		city.settlement.record("grant_town", "The town won the right to name its own keeper")
		move_bond(city, EconomyBalance.GRANT_BOND)
		hold_choice(city)
	else:
		var keeper: Household = TownSteward.get_keeper(city)
		city.settlement.record("grant_house", "The keeping of the town was given to %s and its line" % FamilyNames.get_full(city, keeper))
		city.social.adjust_trust(keeper, EconomyBalance.GRANT_HOUSE_TRUST, "you gave the town to its house for good")
	return true

# The player takes the town back in hand over what they granted (TownSteward.dismiss).
static func take_back(city: City) -> void:
	if get_grant(city) == "":
		return
	var had: String = get_grant(city)
	lapse(city)
	var keeper: Household = TownSteward.get_keeper(city)
	for household: Household in city.households:
		if had == TOWN or household == keeper or (keeper != null and (household.parent_household_id == keeper.id or HouseholdMemory.is_kin(household, keeper))):
			city.social.adjust_trust(household, -EconomyBalance.GRANT_BROKEN_TRUST, "you took back what you had granted")
	move_bond(city, -EconomyBalance.GRANT_BROKEN_BOND)
	city.settlement.record("grant_broken_%d" % city.construction.day, "What had been granted to the town was taken back")

# Nothing was broken: there is no one left of the house it was given to.
static func lapse(city: City) -> void:
	city.realm.erase("grant")
	city.realm.erase("granted")

# --- What a grant does over time ------------------------------------------------------------------------------------------

# On how far the keeper yields to the player's charge (TownSteward.get_loyalty).
static func add_loyalty(city: City, household: Household, terms: Array) -> void:
	if household.id != int(city.steward.get("id", -1)):
		return
	if get_grant(city) == TOWN:
		FamilyInitiative.add(terms, -EconomyBalance.GRANT_TOWN_LOYALTY, "its town named it, not you")
	elif get_grant(city) == HOUSE:
		FamilyInitiative.add(terms, EconomyBalance.GRANT_HOUSE_LOYALTY, "you gave the town to its house")

static func get_years(city: City) -> float:
	return float(city.construction.day - int(city.realm.get("granted", city.construction.day))) / Calendar.DAYS_PER_YEAR

# On the bond, each month (Realm.weigh).
static func add_bond(city: City, terms: Array) -> void:
	if get_grant(city) == TOWN:
		FamilyInitiative.add(terms, EconomyBalance.GRANT_TOWN_FELT, "it names its own keeper")
	elif get_grant(city) == HOUSE:
		var felt: float = minf(EconomyBalance.GRANT_HOUSE_MOST, EconomyBalance.GRANT_HOUSE_FELT * get_years(city))
		if felt >= 0.05:
			FamilyInitiative.add(terms, -felt, "one house has held it so long it thinks it its own")

# --- For the player ----------------------------------------------------------------------------------------------------

# {"do": "claim_yes", "claim_no", "grant_town" or "grant_house"} (TownSteward.act).
static func act(city: City, what: String) -> void:
	match what:
		"claim_yes":
			accept(city)
		"claim_no":
			refuse(city)
		"grant_town":
			grant(city, TOWN)
		"grant_house":
			grant(city, HOUSE)

static func get_claim_card(city: City) -> Dictionary:
	var rival: Household = get_claimant(city)
	var keeper: Household = TownSteward.get_keeper(city)
	if rival == null or keeper == null:
		return {}
	var sides: Dictionary = get_sides(city, rival, keeper)
	var asked: String = FamilyNames.get_full(city, rival)
	var sent: String = FamilyNames.get_full(city, keeper)
	var lines: Array = [
		"%s would sooner have %s than %s, and %s." % [TownPetitions.plural((sides["rival"] as Array).size(), "family", "families"), asked, sent, "no one the other way about" if (sides["keeper"] as Array).is_empty() else "%d the other way about" % (sides["keeper"] as Array).size()],
		"%s: %s" % [asked, TownSteward.describe_view(rival)],
		"%s: %s" % [sent, TownSteward.describe_view(keeper)],
		"Those you refuse will remember it. No answer in %s is a refusal." % TownPetitions.plural(maxi(1, int(get_claim(city)["until"]) - city.construction.day), "day", "days"),
	]
	var buttons: Array = [TownSteward.button("Give it to %s" % asked, {"do": "claim_yes"}), TownSteward.button("Keep %s" % sent, {"do": "claim_no"})]
	if can_grant(city):
		lines.append("Or let the town name its keeper itself, this year and every year. It will like you better for it, and its keepers will owe you less.")
		buttons.append(TownSteward.button("Let the town choose from now on", {"do": "grant_town"}))
	return {"title": "Families want another keeper", "lines": lines, "buttons": buttons}

static func get_grant_card(city: City) -> Dictionary:
	if not Realm.is_held(city) or not TownSteward.is_kept(city):
		return {}
	var card: Dictionary = {"kind": "card", "title": "Who names its keeper", "lines": [], "buttons": [], "columns": 1}
	match get_grant(city):
		TOWN:
			card["tag"] = "The town"
			card["lines"] = ["Its people choose each year, and like the realm better for it. Whoever they choose owes you nothing, and may not do as you ask."]
			card["muted"] = ["If you take the town back, every family there will hold it against you."]
		HOUSE:
			card["tag"] = "One house"
			card["lines"] = ["%s and its line hold it for good. It does as you ask more readily, but each year the house thinks the town more its own." % FamilyNames.get_full(city, TownSteward.get_keeper(city))]
			card["muted"] = ["If you take the town back, the house and its kin will hold it against you, and so will the town."]
		_:
			card["tag"] = "You"
			card["lines"] = ["Its families may still ask for another.", "Let the town choose: its people name someone each year. It draws closer to you; its keepers owe you less.", "Give it to the house: the family keeping it, and its children after it, hold it for good. It does as you ask more readily; each year it thinks the town more its own."]
			card["buttons"] = [TownSteward.button("Let the town choose", {"do": "grant_town"}), TownSteward.button("Give it to the house", {"do": "grant_house"})]
	return card
