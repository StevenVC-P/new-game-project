class_name SentFor
extends RefCounted

# Choosing who comes (docs/FAMILIES_IN_PLAY.md, What is built). Where the player builds and a house stands empty, three families
# who would settle are known: where they are from, what they hold to, and who here they would get on with. One a season may be
# sent for, paid in food from the common store; it is on the road three weeks, and thinks well of whoever asked for it. Nobody has
# to: an empty house still goes to whoever comes of their own accord (HouseholdMigration.resolve_arrival).
#
# Kept in City.favours["sent"]: {"since" (the day these three were first known), "round", "offers" [{"values", "personality",
# "strengths", "people", "children", "stage", "source"}], "coming" {"offer", "day"} or {}}.

const PART: String = "sent_for"
const ACTION: String = "send_for"
const KEY: String = "sent"
const OFFERED: int = 3

static func is_on(city: City) -> bool:
	return FounderBuilds.is_on(city) and WholeWorld.has_part(city, PART)

static func get_state(city: City) -> Dictionary:
	return city.favours.get(KEY, {})

static func get_coming(city: City) -> Dictionary:
	return get_state(city).get("coming", {})

# The houses nobody lives in, but for the one kept for whoever is on the road.
static func count_free_houses(city: City) -> int:
	return city.get_empty_house_building_ids().size() - (0 if get_coming(city).is_empty() else 1)

# The last empty house waits for the family sent for, whoever else is on the road.
static func keeps_the_house(city: City) -> bool:
	return not get_coming(city).is_empty() and count_free_houses(city) <= 0

# Those who may be sent for today; none while one is on the road, or with no house to give.
static func get_offers(city: City) -> Array:
	return get_state(city).get("offers", []) if is_on(city) and get_coming(city).is_empty() and count_free_houses(city) > 0 else []

# Days of the whole town's food, so that it is a price in a village as in a camp.
static func get_price(city: City) -> int:
	return maxi(EconomyBalance.SENT_FOR_LEAST, roundi(EconomyBalance.SENT_FOR_DAYS * city.get_food_consumption_for_population(city.get_total_population())))

# --- The day ------------------------------------------------------------------------------------------------------------

# With FoundingStakes' parts of the day: whoever is due arrives, and each season three others are heard of.
static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var coming: Dictionary = get_coming(city)
	if not coming.is_empty():
		if city.construction.day >= int(coming["day"]):
			city.favours[KEY]["coming"] = {}
			arrive(city, coming["offer"])
		return
	var state: Dictionary = get_state(city)
	if count_free_houses(city) > 0 and (state.is_empty() or city.construction.day - int(state["since"]) >= EconomyBalance.SENT_FOR_ROUND):
		var number: int = int(state.get("round", 0)) + 1
		city.favours[KEY] = {"since": city.construction.day, "round": number, "offers": range(OFFERED).map(func(place: int) -> Dictionary: return draw(city, number, place)), "coming": {}}

static func draw(city: City, number: int, place: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), "sent for", number, place])
	var children: int = rng.randi_range(0, 2)
	var source: Dictionary = WorldTowns.choose_source(city, 50000 + number * OFFERED + place)
	var drawn: Household = Household.new(-1, -1, Household.WORK_PREF_NEUTRAL, 2 + children)
	drawn.set_values(CultureValues.inherit_profile([], rng, source.get("counts", HouseholdMigration.get_regional_value_counts(city))))
	HouseholdCharacter.draw(drawn, rng)
	return {"values": drawn.values, "personality": drawn.personality, "strengths": drawn.value_strengths, "people": 2 + children, "children": children, "stage": Household.LIFECYCLE_NEWLYWED if children == 0 else Household.LIFECYCLE_YOUNG_FAMILY, "source": source.duplicate(true)}

# The family itself, to be judged on the page or to move in.
static func make(offer: Dictionary, id: int) -> Household:
	var household: Household = Household.new(id, -1, Household.WORK_PREF_NEUTRAL, int(offer["people"]), Household.RESIDENCE_TEMPORARY)
	household.working_adults = 2
	household.young_children = int(offer["children"])
	household.lifecycle_stage = offer["stage"]
	household.origin_household_id = id
	household.generation = 0
	household.set_values((offer["values"] as Dictionary).duplicate(true))
	household.personality = (offer["personality"] as Dictionary).duplicate()
	household.value_strengths = (offer["strengths"] as Dictionary).duplicate()
	household.family_trade = HouseholdMigration.get_family_trade_for_calling(household.values)
	household.update_labor_capacity()
	return household

static func send(city: City, place: int) -> bool:
	var offers: Array = get_offers(city)
	var price: int = get_price(city)
	if place < 0 or place >= offers.size() or TownLedger.get_community(city, "food") < price:
		return false
	city.remove_resource("food", price, "sent_for")
	city.favours[KEY]["coming"] = {"offer": offers[place], "day": city.construction.day + EconomyBalance.SENT_FOR_ROAD}
	city.favours[KEY]["offers"] = []
	return true

# It moves into an empty house, or into a tent if the last was taken meanwhile by a couple of the town's own.
static func arrive(city: City, offer: Dictionary) -> Household:
	var household: Household = make(offer, city.get_next_household_id())
	var house: int = choose_house(city, household)
	if house >= 0:
		household.move_to_house(house)
	city.households.append(household)
	if house >= 0 and NextDoor.is_on(city):
		NextDoor.remember(city, household, city.logistics.get_home_tile(household))
	WorldTowns.remember_origin(city, household, offer["source"])
	NationCoin.give_purse(city, household)
	city.resources["arrived_households"] = int(city.resources["arrived_households"]) + 1
	city.log_household_lifecycle_event(0, household.id, "HouseholdArrived", "sent for, size=%d family_trade=%s" % [household.total_population, household.family_trade])
	city.update_shelter_counts()
	city.update_worker_counts()
	city.auto_assign_workers()
	city.social.adjust_trust(household, EconomyBalance.SENT_FOR_TRUST, "sent for", "you sent for it")
	city.settlement.record("sent_for_%d" % household.id, "%s came%s, sent for" % [FamilyNames.get_full(city, household), " from " + household.came_from if not (offer["source"] as Dictionary).is_empty() else ""])
	return household

# Of the empty houses, the one whose neighbours suit it best; -1 with none. The player chose who comes, so it holds them to its
# neighbours (NextDoor.remember): only the founders are ever housed by name, and no choice of neighbours was left after them.
static func choose_house(city: City, household: Household) -> int:
	var best: int = -1
	var most: int = -1000
	for id: int in city.get_empty_house_building_ids():
		var house: Building = city.buildings[id]
		var sum: int = NextDoor.sum_sides(city, household, TownLogistics.center_tile(house.tile, house.size))
		if sum > most:
			most = sum
			best = id
	return best

# --- For the player -----------------------------------------------------------------------------------------------------

# Who here it would get on with, and who not: {"good": [Household], "bad": [Household]}, as NextDoor judges them from its side.
static func get_fits(city: City, offer: Dictionary) -> Dictionary:
	var fits: Dictionary = {"good": [], "bad": []}
	var family: Household = make(offer, -1)
	for other: Household in city.households:
		var side: int = int(NextDoor.judge(city, family, other)["side"])
		if side != 0:
			fits["good" if side == NextDoor.GOOD else "bad"].append(other)
	return fits

static func describe_fits(city: City, offer: Dictionary) -> String:
	var fits: Dictionary = get_fits(city, offer)
	var parts: Array[String] = []
	var family: Household = make(offer, -1)
	var id: int = choose_house(city, family)
	if id >= 0:
		parts.append(NextDoor.describe(city, family, TownLogistics.center_tile(city.buildings[id].tile, city.buildings[id].size)))
	if not fits["good"].is_empty() or not fits["bad"].is_empty():
		parts.append("In all the town, %d it would get on with and %d it would not." % [fits["good"].size(), fits["bad"].size()])
	return " ".join(parts).strip_edges() if not fits["good"].is_empty() or not fits["bad"].is_empty() else "Neither close to anyone here in its ways, nor against them."

static func describe_coming(city: City) -> String:
	var coming: Dictionary = get_coming(city)
	if coming.is_empty():
		return ""
	var days: int = maxi(1, int(coming["day"]) - city.construction.day)
	return "The family you sent for%s is %d day%s away." % [" from " + str(coming["offer"]["source"]["name"]) if coming["offer"]["source"].has("name") else "", days, "" if days == 1 else "s"]
