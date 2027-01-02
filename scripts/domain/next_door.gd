class_name NextDoor
extends RefCounted

# Who lives beside whom comes to matter (docs/FAMILIES_IN_PLAY.md). Until 2027-01-02 nothing between two families came of
# living side by side, so it hardly mattered where a house went. Once a season a family draws a little closer to, or away
# from, its nearest few neighbours by how far their ways agree (SocialDecisions.get_likeness, get_pair_clashes); what a tie
# does after that (help, shared food, quarrels, whom a favour pleases) was there before. It never makes a feud or the
# closest of friends: that takes something that happened.

const PART: String = "next_door"
const GOOD: int = 1
const BAD: int = -1
const NOWHERE: Vector2i = Vector2i(-1, -1)

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and city.social.enabled

# How a family would get on beside another: {"side" (GOOD, BAD or 0), "why"}.
static func judge(city: City, household: Household, other: Household) -> Dictionary:
	var clashes: Array = SocialDecisions.get_pair_clashes(city, household, other)
	var score: float = SocialDecisions.get_likeness(city, household, other) - EconomyBalance.NEXT_DOOR_CLASH * clashes.size()
	if score >= EconomyBalance.NEXT_DOOR_AGREE:
		return {"side": GOOD, "why": "both hold to %s" % name_shared(city, household, other)}
	# Kin put up with each other.
	if score > -EconomyBalance.NEXT_DOOR_AGREE or HouseholdMemory.is_kin(household, other):
		return {"side": 0, "why": ""}
	return {"side": BAD, "why": "%s against %s" % [CultureValues.get_display_name(clashes[0][0]), CultureValues.get_display_name(clashes[0][1])] if not clashes.is_empty() else "few ways in common"}

# What both hold, the strongest first.
static func name_shared(city: City, household: Household, other: Household) -> String:
	var mine: Dictionary = SocialDecisions.get_held(city, household)
	var theirs: Dictionary = SocialDecisions.get_held(city, other)
	var best: String = ""
	var most: int = 0
	for value_id: String in mine:
		var both: int = int(mine[value_id]) + int(theirs.get(value_id, -9))
		if both > most:
			most = both
			best = value_id
	return CultureValues.get_display_name(best) if best != "" else "the same ways"

# Where a family lives, or will once its house is up; NOWHERE for one in a tent. A new town orders most of its houses in one week,
# and with only finished ones counted nobody had neighbours while the player chose the ground.
static func get_place(city: City, household: Household) -> Vector2i:
	if household.housing_status == Household.RESIDENCE_HOUSED and household.residence_building_id >= 0:
		return city.logistics.get_home_tile(household)
	var site: ConstructionProject = city.construction.get_home_project_for(household.id)
	return TownLogistics.center_tile(site.tile, site.size) if site != null else NOWHERE

# The families whose houses stand, or go up, nearest to `tile`, the nearest first: [Household].
static func get_beside(city: City, household: Household, tile: Vector2i) -> Array:
	var near: Array = []
	for other: Household in city.households:
		var at: Vector2i = get_place(city, other) if other != household else NOWHERE
		if at == NOWHERE:
			continue
		var off: Vector2i = (at - tile).abs()
		if maxi(off.x, off.y) <= EconomyBalance.NEXT_DOOR_TILES:
			near.append([off.x + off.y, other])
	near.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and a[1].id < b[1].id))
	return near.slice(0, EconomyBalance.NEXT_DOOR_MOST).map(func(one: Array) -> Household: return one[1])

# HomeSites.get_context: where those it would get on with live, and those it wouldn't: [[tile, side]].
static func get_sides(city: City, household: Household) -> Array:
	var sides: Array = []
	if is_on(city):
		for other: Household in city.households:
			var at: Vector2i = get_place(city, other) if other != household else NOWHERE
			if at != NOWHERE:
				var side: int = int(judge(city, household, other)["side"])
				if side != 0:
					sides.append([at, side])
	return sides

# HomeSites.get_terms.
static func add_term(terms: Array, tile: Vector2i, sides: Array) -> void:
	var sum: int = 0
	for one: Array in sides:
		var off: Vector2i = ((one[0] as Vector2i) - tile).abs()
		if maxi(off.x, off.y) <= EconomyBalance.NEXT_DOOR_TILES:
			sum += int(one[1])
	if sum != 0:
		HomeSites.add(terms, "beside", EconomyBalance.NEXT_DOOR_SITE * clampi(sum, -EconomyBalance.NEXT_DOOR_MOST, EconomyBalance.NEXT_DOOR_MOST), "beside families of its own ways", "beside families it would not get on with")

# Once a month (HouseholdMigration.get_month_parts); ties move at the season's turn.
static func advance_month(city: City) -> void:
	if not is_on(city) or (city.construction.day / Calendar.DAYS_PER_MONTH) % EconomyBalance.NEXT_DOOR_MONTHS != 0:
		return
	for household: Household in city.households:
		if household.housing_status != Household.RESIDENCE_HOUSED or household.residence_building_id < 0:
			continue
		var sum: int = 0
		for other: Household in get_beside(city, household, city.logistics.get_home_tile(household)):
			if other.housing_status != Household.RESIDENCE_HOUSED:
				continue
			var judged: Dictionary = judge(city, household, other)
			sum += int(judged["side"])
			var now: int = HouseholdMemory.get_disposition(household, other.id)
			if int(judged["side"]) == GOOD and now < EconomyBalance.NEXT_DOOR_CLOSEST:
				HouseholdMemory.touch_tie(city, household, other, 1, "good neighbours: " + str(judged["why"]))
			elif int(judged["side"]) == BAD and now > -EconomyBalance.NEXT_DOOR_CLOSEST:
				HouseholdMemory.touch_tie(city, household, other, -1, "uneasy neighbours: " + str(judged["why"]))
		thank(city, household, sum)

# A family the player chose the ground for (FamilyFavours.put_house) holds its neighbours to their credit, or against them, for its
# first seasons there: [{"household", "tile", "seasons"}] in City.favours. Ties alone hid it: families help each other so often
# that homes put beside friends and beside foes ended two years alike (measured 2027-01-02).
static func remember(city: City, household: Household, tile: Vector2i) -> void:
	var housed: Array = city.favours.get_or_add("housed", [])
	housed.assign(housed.filter(func(one: Dictionary) -> bool: return int(one["household"]) != household.id))
	housed.append({"household": household.id, "tile": tile, "seasons": 0})

static func thank(city: City, household: Household, sum: int) -> void:
	for one: Dictionary in city.favours.get("housed", []):
		if int(one["household"]) != household.id:
			continue
		one["seasons"] = int(one["seasons"]) + 1
		if int(one["seasons"]) > EconomyBalance.NEXT_DOOR_SEASONS or city.logistics.get_home_tile(household) != one["tile"]:
			city.favours["housed"].erase(one)
		elif sum != 0:
			city.social.adjust_trust(household, EconomyBalance.NEXT_DOOR_TRUST * signi(sum), "neighbours of its ways" if sum > 0 else "neighbours it can't abide")
		return

# How many of those who would be its neighbours at `tile` it gets on with, less those it can't abide.
static func sum_sides(city: City, household: Household, tile: Vector2i) -> int:
	return get_beside(city, household, tile).reduce(func(sum: int, other: Household) -> int: return sum + int(judge(city, household, other)["side"]), 0)

# For the strip: "Next door: gets on with Tom Ash, not with Ewan Reed."
static func describe(city: City, household: Household, tile: Vector2i) -> String:
	if not is_on(city):
		return ""
	var good: Array[String] = []
	var bad: Array[String] = []
	for other: Household in get_beside(city, household, tile):
		var side: int = int(judge(city, household, other)["side"])
		if side != 0:
			(good if side == GOOD else bad).append(city.get_household_label(other.id))
	if good.is_empty() and bad.is_empty():
		return ""
	if bad.is_empty():
		return "Next door: would get on with %s." % " and ".join(good)
	if good.is_empty():
		return "Next door: would not get on with %s." % " or ".join(bad)
	return "Next door: would get on with %s, not with %s." % [" and ".join(good), " or ".join(bad)]
