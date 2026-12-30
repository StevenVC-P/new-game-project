class_name TradeLands
extends RefCounted

# What a far town has plenty of and what it goes short of, from the land it stands on (docs/REALM.md, R4). Before, each
# town drew its goods by lot. Here a mountain town sells stone and ore and wants grain, the steppe sells horses and
# wants timber, the coast sells salt, and a great city sells what crafts make and wants food. Neighbours on the same
# land have the same goods, so what is dear is mostly far away: that is what a long road, and a treaty, are worth.
#
# Each side of the land a town stands on speaks for some goods and against others; a good most of them speak for is
# plentiful there. A town here and there differs from its land, the same way every time.
#
# A town known by its land keeps it as town["land"] (NationTrade.meet_towns), so a town met before this was chosen
# trades as it did. On with the product lines, once chosen: kept in City.product_lines[KEY].

const KEY: String = "trade_lands"
const HAS: String = "has"
const LACKS: String = "lacks"

const LANDS: Dictionary = {
	"Mountains": {HAS: ["stone_blocks", "cut_stone", "ore", "iron", "copper", "tin", "coal", "millstones", "grindstones", "steel"], LACKS: ["food", "flour", "ale", "horses", "oxen", "straw", "flax", "dried_fish"]},
	"Highlands": {HAS: ["stone_blocks", "wool", "fine_wool", "ore", "millstones", "tin", "milk"], LACKS: ["flour", "wine", "ale", "straw", "boats", "dried_fish"]},
	"Hills": {HAS: ["wool", "coal", "stone_blocks", "grindstones", "copper", "cider"], LACKS: ["boats", "salt"]},
	"Plains": {HAS: ["food", "flour", "ale", "straw", "bricks", "oxen", "flax"], LACKS: ["stone_blocks", "cut_stone", "millstones", "grindstones", "ore", "iron", "copper", "tin", "coal", "dried_fish", "smoked_meat"]},
	"Ice": {HAS: ["furs", "fur_coats", "lamp_oil", "dried_fish", "smoked_meat"], LACKS: ["food", "flour", "wood", "logs", "planks", "ale", "wine", "tools"]},
	"forest": {HAS: ["wood", "logs", "planks", "beams", "bark", "charcoal", "pitch", "resin", "potash", "furs", "honey", "bows", "smoked_meat"], LACKS: ["straw", "horses", "wool", "bricks"]},
	"jungle": {HAS: ["logs", "resin", "lacquerware", "beams", "honey"], LACKS: ["wool", "horses", "flour", "salt"]},
	"woodland": {HAS: ["wood", "honey", "charcoal", "baskets", "cider"], LACKS: ["horses"]},
	"grassland": {HAS: ["hides", "milk", "tallow", "wool"], LACKS: ["logs", "beams", "pitch"]},
	"steppe": {HAS: ["horses", "hides", "wool", "felt", "tallow", "leather", "bows"], LACKS: ["wood", "logs", "planks", "beams", "charcoal", "ale", "boats", "dried_fish"]},
	"savanna": {HAS: ["hides", "oxen", "leather", "honey"], LACKS: ["wood", "beams", "wool"]},
	"desert": {HAS: ["salt", "glass", "sand", "copper"], LACKS: ["food", "wood", "logs", "planks", "charcoal", "ale", "leather", "milk", "dried_fish", "smoked_meat"]},
	"tundra": {HAS: ["furs", "fur_coats", "hides", "smoked_meat"], LACKS: ["food", "flour", "wood", "ale", "flax", "linen", "honey"]},
	"Polar": {HAS: ["furs"], LACKS: ["wine", "cider", "linen", "bricks"]},
	"Subarctic": {HAS: ["furs", "pitch", "smoked_meat"], LACKS: ["wine", "cider", "flax"]},
	"Cool temperate": {HAS: ["ale", "wool"], LACKS: ["wine", "lamp_oil"]},
	"Warm temperate": {HAS: ["wine", "lamp_oil", "soap"], LACKS: ["furs", "fur_coats"]},
	"Tropical": {HAS: ["lacquerware", "resin"], LACKS: ["furs", "fur_coats", "wool", "felt", "ale"]},
	"dry": {HAS: ["salt"], LACKS: ["flax", "milk"]},
	"arid": {HAS: ["salt"], LACKS: ["flax", "wood", "ale", "dried_fish"]},
	"wet": {HAS: ["flax", "linen"], LACKS: ["salt", "horses"]},
	"coast": {HAS: ["salt", "boats", "sand", "lamp_oil", "rope", "dried_fish"], LACKS: ["furs", "honey", "smoked_meat"]},
	"river": {HAS: ["flour", "leather", "bricks", "boats"], LACKS: ["smoked_meat"]},
	"city": {HAS: ["tools", "iron_tools", "metalware", "weapons", "furniture", "fine_cloth", "glazed_ware", "carved_goods", "mail", "helmets", "carts", "candles"], LACKS: ["food", "wood", "hides", "charcoal", "flour", "oxen", "logs", "dried_fish", "smoked_meat"]},
	"village": {HAS: ["food", "wood", "milk", "baskets"], LACKS: ["tools", "iron_tools", "metalware", "fine_cloth", "glazed_ware", "salt", "weapons"]},
}
const NAMES: Dictionary = {"Ice": "on the ice", "coast": "by the sea", "river": "on a river", "city": "a great city"}

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and bool(city.product_lines.get(KEY, false))

# The sides of a settlement's land that speak for its goods, as LANDS names them.
static func read(world: WorldMapData, settlement: WorldMapData.Settlement) -> Array[String]:
	var land: Array[String] = []
	var region: WorldMapData.Region = world.get_region(settlement.region_id)
	if region != null:
		for part: String in region.landscape.split(" and "):
			if LANDS.has(part):
				land.append(part)
		for part: String in region.climate.split(", "):
			if LANDS.has(part):
				land.append(part)
	if settlement.is_port:
		land.append("coast")
	elif region != null and region.has_river:
		land.append("river")
	if settlement.population >= EconomyBalance.TRADE_CITY_PEOPLE:
		land.append("city")
	elif settlement.population < EconomyBalance.TRADE_VILLAGE_PEOPLE:
		land.append("village")
	return land

# Writes each known town's land down, once.
static func mark(city: City, world: WorldMapData) -> void:
	if not is_on(city) or world == null:
		return
	for town: Dictionary in NationTrade.get_towns(city):
		var settlement: WorldMapData.Settlement = world.get_settlement(int(town["id"]))
		if settlement != null and not town.has("land"):
			town["land"] = read(world, settlement)

static func get_lean(town: Dictionary, good: String) -> String:
	var score: int = 0
	for part: String in town["land"]:
		score += 1 if (LANDS[part][HAS] as Array).has(good) else 0
		score -= 1 if (LANDS[part][LACKS] as Array).has(good) else 0
	# Its own way: one good in eight is a step more or less than its land says.
	var roll: int = posmod(hash([int(town["id"]), str(town["name"]), good, KEY]), 16)
	score += 1 if roll == 0 else (-1 if roll == 1 else 0)
	return NationTrade.PLENTY if score > 0 else (NationTrade.SCARCE if score < 0 else NationTrade.USUAL)

# "mountains and forest, cool temperate, by the sea"
static func describe(town: Dictionary) -> String:
	var parts: PackedStringArray = []
	for part: String in town["land"]:
		if part != "village":
			parts.append(str(NAMES.get(part, part.to_lower())))
	return ", ".join(parts)
