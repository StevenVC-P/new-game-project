class_name CraftWays
extends RefCounted

# A way of working a craft (docs/MASTERS_AND_WAYS.md): what a master knows that practice alone doesn't teach. Any
# family can learn a trade by doing it (HouseholdEconomy.learn), and is as good at it as anyone needs. A way is more.
#
# - It lives in families and nowhere else. A master brings it (TownMasters); a pupil learns it in years; a child who
#   sets up its own home takes it along if it took the trade along (HouseholdEconomy.ensure_seeded).
# - Whoever holds it makes more in the same day, the better it knows the trade.
# - The town's goods of that craft are worth more to other towns, by how many hold it, and more again once it is old
#   and widely held: a tradition. A tradition also draws families to the town.
# - A family that leaves the trade forgets it in some years. When the last who holds it is gone, it is gone from the
#   town, and only another master can bring it back.
# - Families who hold one are worth having. Other towns send for them (TownMasters, bids).
#
# Kept in City.product_lines["ways"]: {craft: {"holders": {id: {"from": id, "day"}}, "name" (who brought it), "since",
# "old" (whether it became a tradition)}}, and ["ways_lost"]: {craft: {"name", "day"}}. A town without the lines keeps
# nothing.

const KEY: String = "ways"
const LOST: String = "ways_lost"

static func get_ways(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_way(city: City, craft: String) -> Dictionary:
	return get_ways(city).get(craft, {})

static func holds(city: City, household: Household, craft: String) -> bool:
	return household != null and (get_way(city, craft).get("holders", {}) as Dictionary).has(str(household.id))

# The crafts whose way a family holds, in name order.
static func get_held(city: City, household: Household) -> Array:
	var held: Array = get_ways(city).keys().filter(func(craft: String) -> bool: return holds(city, household, craft))
	held.sort()
	return held

static func get_holders(city: City, craft: String) -> Array[Household]:
	var holders: Array[Household] = []
	for household: Household in TownPetitions.get_ordered(city):
		if holds(city, household, craft):
			holders.append(household)
	return holders

# --- Coming by it ------------------------------------------------------------------------------------------

static func give(city: City, household: Household, craft: String, from: int) -> void:
	var ways: Dictionary = ProductLines.get_table(city, KEY)
	if not ways.has(craft):
		ways[craft] = {"holders": {}, "name": FamilyNames.get_full(city, household), "since": city.construction.day, "old": false}
		(city.product_lines.get(LOST, {}) as Dictionary).erase(craft)
	ways[craft]["holders"][str(household.id)] = {"from": from, "day": city.construction.day}

# A child setting up its own home (HouseholdEconomy.ensure_seeded, once it has its share of the parent's trades).
static func pass_on(city: City, parent: Household, child: Household) -> void:
	for craft: String in get_held(city, parent):
		if not holds(city, child, craft) and HouseholdEconomy.get_level(child, craft) >= EconomyBalance.WAY_KEPT_FROM:
			give(city, child, craft, parent.id)

# --- What it does ------------------------------------------------------------------------------------------

# In HouseholdEconomy.get_output_factor: nothing for a novice, all of it for one who has the trade whole.
static func get_output_factor(city: City, household: Household, building_type: String) -> float:
	if get_ways(city).is_empty():
		return 1.0
	var craft: String = BuildingTiers.get_base_type(building_type)
	if not holds(city, household, craft):
		return 1.0
	var level: float = HouseholdEconomy.get_level(household, craft)
	return 1.0 + EconomyBalance.WAY_OUTPUT * clampf((level - EconomyBalance.WAY_KEPT_FROM) / (1.0 - EconomyBalance.WAY_KEPT_FROM), 0.0, 1.0)

# What a good made here fetches elsewhere (NationTrade.get_price), beside the town's own name for how it lives.
static func get_renown(city: City, good: String) -> float:
	var best: float = 1.0
	for craft: String in get_ways(city):
		if TownOrders.makes(craft, good):
			var way: Dictionary = get_way(city, craft)
			var worth: float = EconomyBalance.WAY_WORTH * float(mini((way["holders"] as Dictionary).size(), EconomyBalance.WAY_COMMON_HOLDERS))
			best = maxf(best, 1.0 + worth * (EconomyBalance.WAY_OLD_WORTH if bool(way["old"]) else 1.0))
	return best

# Word of a tradition draws families (HouseholdMigration.get_attractiveness).
static func get_draw(city: City) -> int:
	return EconomyBalance.WAY_DRAWS_FAMILIES if get_ways(city).values().any(func(way: Dictionary) -> bool: return bool(way["old"])) else 0

# In a family's choice of work (FamilyInitiative.get_work_desire). `comfort` falls to 0 as hunger nears.
static func add_term(city: City, household: Household, occupation: String, comfort: float, terms: Array) -> void:
	if comfort > 0.0 and holds(city, household, occupation):
		FamilyInitiative.add(terms, EconomyBalance.WAY_WORK_WEIGHT * comfort, "it holds a way of the craft few know")

# --- The month --------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	for craft: String in get_ways(city).keys():
		var way: Dictionary = get_way(city, craft)
		var holders: Dictionary = way["holders"]
		for key: String in holders.keys():
			var household: Household = city.get_household_by_id(int(key))
			if household == null or HouseholdEconomy.get_level(household, craft) < EconomyBalance.WAY_KEPT_FROM:
				holders.erase(key)
		if holders.is_empty():
			lose(city, craft)
		elif not bool(way["old"]) and holders.size() >= EconomyBalance.WAY_COMMON_HOLDERS and city.construction.day - int(way["since"]) >= EconomyBalance.WAY_OLD_DAYS:
			way["old"] = true
			city.settlement.record("way_old_%s_%d" % [craft, city.construction.day], "What %s once brought was now the town's own tradition: the %s's trade, known for miles" % [way["name"], name_craft(craft)])
			for household: Household in get_holders(city, craft):
				household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)

static func lose(city: City, craft: String) -> void:
	var way: Dictionary = get_way(city, craft)
	ProductLines.get_table(city, LOST)[craft] = {"name": way["name"], "day": city.construction.day}
	get_ways(city).erase(craft)
	city.settlement.record("way_gone_%s_%d" % [craft, city.construction.day], "No one was left who worked the %s's trade the way %s did, and the town's work was plainer for it" % [name_craft(craft), way["name"]])

# --- For the player --------------------------------------------------------------------------------------

static func name_craft(craft: String) -> String:
	return FamilyInitiative.describe_type(craft, false)

static func describe(city: City, craft: String) -> String:
	var way: Dictionary = get_way(city, craft)
	var holders: Array[Household] = get_holders(city, craft)
	if holders.size() == 1:
		return "Only %s holds it. If that family goes, it goes too." % FamilyNames.get_full(city, holders[0])
	if bool(way["old"]):
		return "A tradition of the town, held by %d families." % holders.size()
	var left: int = ceili(float(EconomyBalance.WAY_OLD_DAYS - (city.construction.day - int(way["since"]))) / float(Calendar.DAYS_PER_YEAR))
	if holders.size() < EconomyBalance.WAY_COMMON_HOLDERS:
		return "Held by %s." % " and ".join(holders.map(func(h: Household) -> String: return FamilyNames.get_full(city, h)))
	return "Held by %d families. In %d more year%s it will be a tradition." % [holders.size(), maxi(1, left), "" if left <= 1 else "s"]

static func get_cards(city: City) -> Array:
	var cards: Array = []
	var crafts: Array = get_ways(city).keys()
	crafts.sort()
	for craft: String in crafts:
		var way: Dictionary = get_way(city, craft)
		var lines: Array = [describe(city, craft)]
		var worth: float = 1.0
		for recipe: Dictionary in ProductLines.get_recipes(craft):
			worth = maxf(worth, get_renown(city, str(recipe["good"])))
		if worth > 1.0 and NationTrade.is_on(city):
			lines.append("Its goods fetch %d%% more in other towns." % roundi((worth - 1.0) * 100.0))
		cards.append({"kind": "card", "title": "The %s's way" % name_craft(craft), "tag": "a tradition" if bool(way["old"]) else "", "lines": lines, "muted": ["Brought by %s. It passes to pupils and to children who take up the trade." % way["name"]]})
	var lost: Dictionary = city.product_lines.get(LOST, {})
	if not lost.is_empty():
		var gone: Array = lost.keys()
		gone.sort()
		cards.append({"kind": "text", "text": "Lost to the town: %s." % ", ".join(gone.map(func(craft: String) -> String: return "the %s's way %s brought" % [name_craft(craft), lost[craft]["name"]])), "muted": true})
	return cards
