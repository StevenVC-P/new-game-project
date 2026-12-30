class_name KeptCatch
extends RefCounted

# Fish and game as goods of their own (owner, 2026-12-30: "could it make good money exporting game or fish"; docs/LAND_WAYS.md,
# LW3). What a town's water and woods give beyond what it eats is split, dried and smoked by those who caught it: it keeps for
# years, and inland, on the steppe and in great cities it is worth several times its weight in grain. So a town with no land
# to farm lives by selling what it has and buying bread, for as long as the water and the woods hold (TownLand). In a hungry
# season it opens its own casks first.
#
# On in a whole world (WholeWorld.PARTS). Nothing is kept but the goods themselves, in the stores and the families' shares.

const PART: String = "kept_catch"
const FISH: String = "dried_fish"
const MEAT: String = "smoked_meat"
const KEPT_OF: Dictionary = {"fisher": FISH, "hunter": MEAT}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city)

# The product lines' goods in this town, these among them where it knows them.
static func get_line_goods(city: City) -> Array[String]:
	var goods: Array[String] = []
	goods.assign(EconomyBalance.LINE_VALUE_IN_GRAIN.keys())
	if is_on(city):
		goods.assign(goods + EconomyBalance.KEPT_VALUE_IN_GRAIN.keys())
	return goods

# What this trade keeps its catch as, "" where it keeps none.
static func get_good(city: City, base_type: String) -> String:
	return str(KEPT_OF[base_type]) if KEPT_OF.has(base_type) and is_on(city) else ""

# As the day's catch is landed (City.apply_building_production): once the town has its days of eating by it, and until it has
# all it means to sell, the catch goes on the racks and never to the store. Fresh, it would be eaten before the grain and
# nothing would be left to keep. Whoever's catch it was, it is theirs dried. Returns how much of the catch was put by.
static func put_by(city: City, building: Building, made: int) -> int:
	var good: String = get_good(city, BuildingTiers.get_base_type(building.type))
	if good == "" or made <= 0:
		return 0
	var room: int = ceili((ProductLines.get_target(city, good) - float(ProductLines.get_stock(city, good))) / EconomyBalance.KEPT_LEFT)
	var spare: int = int(city.resources.get("food", 0)) - get_days_worth(city, EconomyBalance.KEPT_FOOD_LEFT_DAYS)
	var amount: int = mini(made, mini(room, spare))
	if amount <= 0:
		return 0
	var household: Household = city.get_household_by_id(building.assigned_household_id)
	if household != null:
		var own: int = roundi(float(amount) * (1.0 - TownCompact.get_rate(city, "food")))
		TownLedger.set_share(household, "food", maxi(0, TownLedger.get_share(household, "food") - own))
	city.remove_resource("food", amount, "dried")
	var kept: int = ProductLines.take_whole(city, "%d:%s" % [building.id, good], float(amount) * EconomyBalance.KEPT_LEFT)
	TownCompact.deliver_output(city, building, good, kept, {})
	var tally: Dictionary = ProductLines.get_table(city, ProductLines.MADE)
	tally[good] = int(tally.get(good, 0)) + kept
	return amount

static func get_days_worth(city: City, days: float) -> int:
	return ceili(float(city.get_food_consumption_for_population(city.get_total_population())) * days)

# Before the day's reckoning of food (TownFood.advance_day): with little left in store the casks are opened, the common ones
# first and then each family's own, into the food of whoever held them.
static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var short: int = get_days_worth(city, EconomyBalance.KEPT_OPEN_DAYS) - int(city.resources.get("food", 0))
	for good: String in EconomyBalance.KEPT_VALUE_IN_GRAIN:
		if short <= 0:
			return
		var common: int = mini(short, TownLedger.get_community(city, good))
		if common > 0:
			city.remove_resource(good, common, "eaten")
			city.add_resource("food", common, "opened")
			short -= common
		for household: Household in city.households:
			var own: int = mini(short, TownLedger.get_share(household, good))
			if own <= 0:
				continue
			city.remove_resource(good, own, "eaten")
			TownLedger.set_share(household, good, TownLedger.get_share(household, good) - own)
			TownLedger.credit(city, household, "food", own, "opened")
			short -= own

# A town with loads of it ready draws those who deal in it: a trader from a place that pays more for it (`gains`, a good's price
# here over the price there) comes for a wagonload, whatever else it wants, with the coin for that beside its own purse.
static func bring_buyers(trade: TownTrade, gains: Dictionary) -> void:
	if not is_on(trade.city):
		return
	for good: String in EconomyBalance.KEPT_VALUE_IN_GRAIN:
		var held: int = ProductLines.get_stock(trade.city, good)
		if held < int(EconomyBalance.KEPT_RACK_HOLDS) or float(gains.get(good, INF)) * EconomyBalance.TRADE_TRADER_MARGIN > 1.0:
			continue
		var load: int = mini(held, int(EconomyBalance.KEPT_TRADER_GRAIN / NationTrade.get_worth(trade.city, good)))
		trade.wants[good] = maxi(int(trade.wants.get(good, 0)), load)
		if trade.offers.has(NationTrade.COIN) and not FreeCoin.is_struck_here(trade.city):
			trade.offers[NationTrade.COIN] += int(float(load) * NationTrade.get_worth(trade.city, good) / NationTrade.get_worth(trade.city, NationTrade.COIN))

# Racks by the huts of those who catch it, one for so much in store: [{"at", "what"}], on open ground, for the town map.
static func get_racks(city: City) -> Array[Dictionary]:
	var racks: Array[Dictionary] = []
	if not is_on(city):
		return racks
	var taken: Dictionary = {}
	for good: String in EconomyBalance.KEPT_VALUE_IN_GRAIN:
		var left: int = mini(EconomyBalance.KEPT_RACKS_MOST, ceili(float(city.resources.get(good, 0)) / EconomyBalance.KEPT_RACK_HOLDS))
		var trade: String = Building.BUILDING_FISHER if good == FISH else Building.BUILDING_HUNTER
		for ring: int in [1, 2]:
			for building: Building in city.buildings:
				if left <= 0:
					break
				if BuildingTiers.get_base_type(building.type) != trade or building.assigned_household_id < 0:
					continue
				var size: Vector2i = building.size
				for y: int in range(-ring, size.y + ring):
					for x: int in range(-ring, size.x + ring):
						var at: Vector2i = building.tile + Vector2i(x, y)
						if left > 0 and (x == -ring or y == -ring or x == size.x + ring - 1 or y == size.y + ring - 1) and not taken.has(at) and is_open(city, at):
							taken[at] = true
							racks.append({"at": at, "what": "fish" if good == FISH else "hams"})
							left -= 1
	return racks

static func is_open(city: City, at: Vector2i) -> bool:
	if at.y < 0 or at.y >= city.local_map.size() or at.x < 0 or at.x >= (city.local_map[at.y] as Array).size():
		return false
	var tile: Dictionary = city.local_map[at.y][at.x]
	return tile["type"] == "ground" and tile.get("occupied", false) != true and tile.get("has_road", false) != true and tile.get("has_trees", false) != true
