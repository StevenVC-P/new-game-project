class_name PeopleWants
extends RefCounted

# What a far town's people will pay for a good, by what they believe and how they live (docs/FAMILY_TO_WORLD.md, FW5).
# The land says what a town has (TradeLands); this says what it cares for. A devout town pays more for candles and a
# peaceable one little for weapons, so the same load is a good trade in one town and a poor one in the next, and no
# good is the best to carry everywhere.
#
# A known town keeps its people's leanings as town["asks"] = {value: 0 to 1}: written when it is first known
# (NationTrade.meet_towns) and again as each year opens (TradeWake.hear), since newcomers bring their own. A town without
# it pays as before. Off in a comparison with the meta "no_people_wants".

const PART: String = "people_wants"
const LIKES: String = "likes"
const SPURNS: String = "spurns"
const WHY: String = "why"

# Only what follows from a way of life in a real town. A value that says nothing about goods isn't here. "why" follows
# "its people".
const WANTS: Dictionary = {
	"deep_earth": {LIKES: ["lamp_oil", "ale", "candles"], WHY: "work underground, by lamplight"},
	"stone": {LIKES: ["iron_tools", "ale"], WHY: "wear out their tools on stone"},
	"soil": {LIKES: ["ploughs", "oxen"], SPURNS: ["lacquerware"], WHY: "live by the plough"},
	"forest": {LIKES: ["bows", "iron_tools"], SPURNS: ["bricks"], WHY: "live by the forest"},
	"road": {LIKES: ["horses", "harness", "felt"], SPURNS: ["furniture"], WHY: "move with their herds, and own little that can't be carried"},
	"shield": {LIKES: ["weapons", "fur_coats", "shields"], WHY: "keep watch on a hard border"},
	"thrifty": {LIKES: ["treenware", "mats", "tools"], SPURNS: ["jewellery", "fine_cloth", "lacquerware"], WHY: "buy what lasts and no more"},
	"lavish": {LIKES: ["jewellery", "fine_cloth", "wine", "furniture"], SPURNS: ["treenware", "mats"], WHY: "like to be seen spending"},
	"sharing": {LIKES: ["food", "blankets"], SPURNS: ["jewellery"], WHY: "share what they have"},
	"acquisitive": {LIKES: ["jewellery", "fine_ware", "lacquerware"], WHY: "count a family by what it owns"},
	"common_stores": {LIKES: ["casks", "salt", "flour"], WHY: "fill one store for all"},
	"private_holdings": {LIKES: ["furniture", "cutlery"], WHY: "keep their own house and everything in it"},
	"landholding": {LIKES: ["oxen", "ploughs", "horses"], WHY: "put their wealth into land"},
	"old_ways": {LIKES: ["wool", "leather", "treenware"], SPURNS: ["paper", "lacquerware"], WHY: "want things as their grandparents had them"},
	"coin_minded": {LIKES: ["paper", "books"], SPURNS: ["treenware"], WHY: "keep accounts of everything"},
	"hard_money": {LIKES: ["jewellery", "metalware", "copper"], WHY: "trust what is made of metal"},
	"insular": {LIKES: ["wool"], SPURNS: ["wine", "lacquerware", "glass"], WHY: "mistrust what comes from far away"},
	"cosmopolitan": {LIKES: ["lacquerware", "glass", "wine", "fine_ware"], WHY: "like what comes from far away"},
	"traditionalist": {LIKES: ["carved_goods", "linen"], SPURNS: ["paper"], WHY: "hold to the old customs"},
	"reformist": {LIKES: ["paper", "books", "iron_tools"], WHY: "want what is new and better"},
	"self_governing": {LIKES: ["paper", "shields"], WHY: "rule and guard themselves"},
	"lawful": {LIKES: ["paper", "books"], WHY: "want every bargain written down"},
	"free_spirited": {LIKES: ["wine", "ale"], WHY: "live as they please"},
	"hierarchical": {LIKES: ["fine_cloth", "fur_coats", "jewellery"], WHY: "wear their rank"},
	"egalitarian": {LIKES: ["food", "linen"], SPURNS: ["jewellery", "fine_cloth", "fur_coats"], WHY: "let no one dress above a neighbour"},
	"martial": {LIKES: ["weapons", "mail", "helmets", "horses"], WHY: "honour arms"},
	"peaceable": {LIKES: ["honey", "linen"], SPURNS: ["weapons", "mail", "helmets", "crossbows"], WHY: "will not take up arms"},
	"honor_bound": {LIKES: ["weapons"], WHY: "answer for their word with a blade"},
	"pragmatic": {LIKES: ["iron_tools", "salt"], SPURNS: ["carved_goods"], WHY: "want what is useful"},
	"defenders": {LIKES: ["mail", "crossbows", "cut_stone"], WHY: "wall themselves in"},
	"conquerors": {LIKES: ["weapons", "horses", "steel"], WHY: "mean to take more land"},
	"mercenary": {LIKES: ["mail", "helmets", "weapons"], WHY: "fight for pay"},
	"devout": {LIKES: ["candles", "honey", "linen"], SPURNS: ["jewellery"], WHY: "burn lights to their god"},
	"worldly": {LIKES: ["furniture", "wine", "soap"], SPURNS: ["candles"], WHY: "want comfort in this life"},
	"festive": {LIKES: ["ale", "wine", "honey_cakes", "honey"], WHY: "keep every feast"},
	"austere": {LIKES: ["felt", "salt"], SPURNS: ["wine", "ale", "jewellery", "fine_cloth"], WHY: "own little and are proud of it"},
	"ancestral": {LIKES: ["cut_stone", "carved_goods", "candles"], WHY: "raise stones to their dead"},
	"omen_watchers": {LIKES: ["candles", "glass"], WHY: "read signs in every light"},
	"welcoming": {LIKES: ["ale", "blankets", "furniture"], WHY: "keep a bed for whoever comes"},
	"clannish": {LIKES: ["wool", "shields"], SPURNS: ["glass"], WHY: "buy from their own first"},
	"charitable": {LIKES: ["food", "blankets", "shoes"], WHY: "feed and clothe their poor"},
	"proud": {LIKES: ["cut_stone", "fine_cloth", "glass"], WHY: "want their town admired"},
	"strongest_line": {LIKES: ["weapons", "horses"], WHY: "follow the strongest"},
	"elder_reverence": {LIKES: ["blankets", "felt"], WHY: "keep their old people warm"},
	"youth_ascendant": {LIKES: ["tailored_clothes", "shoes"], WHY: "let the young lead"},
	"many_children": {LIKES: ["blankets", "shoes", "milk"], WHY: "raise many children"},
	"few_children": {LIKES: ["books", "soap"], WHY: "raise few children, with care"},
	"close_knit": {LIKES: ["furniture", "blankets"], WHY: "live several generations to a house"},
	"leave_the_nest": {LIKES: ["carts", "buckets"], WHY: "send their young out to new homes"},
}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART)

# How strongly a mixed crowd holds each value that bears on goods.
static func read(world: WorldMapData, folk: Dictionary) -> Dictionary:
	var counts: Dictionary = WorldPeoples.mix(world, folk)
	var asks: Dictionary = {}
	for value: String in counts:
		if WANTS.has(value) and int(counts[value]) > 0:
			asks[value] = snappedf(clampf(float(counts[value]) / float(EconomyBalance.PEOPLE_LEAN * EconomyBalance.PEOPLE_VALUES), 0.0, 1.0), 0.01)
	return asks

# Writes down what the people of each known town care for, before anything has moved them: those whose land it is.
static func mark(city: City, world: WorldMapData) -> void:
	if not is_on(city) or world == null:
		return
	for town: Dictionary in NationTrade.get_towns(city):
		var settlement: WorldMapData.Settlement = world.get_settlement(int(town["id"]))
		var people: int = WorldPeoples.get_of_region(world, settlement.region_id) if settlement != null else -1
		if people >= 0 and not town.has("asks"):
			town["asks"] = read(world, {people: 1.0})

# As a year opens: `folk`, who lives there now.
static func hear(city: City, world: WorldMapData, town: Dictionary, folk: Dictionary) -> void:
	if is_on(city) and not folk.is_empty():
		town["asks"] = read(world, folk)

# What the town would pay for a good, against a town with no feeling about it.
static func get_factor(city: City, town: Dictionary, good: String) -> float:
	var asks: Dictionary = town.get("asks", {})
	if asks.is_empty() or not is_on(city):
		return 1.0
	var lean: float = 0.0
	for value: String in asks:
		lean += get_lean(value, good) * float(asks[value])
	return clampf(1.0 + lean, EconomyBalance.WANTS_LEAST, EconomyBalance.WANTS_MOST)

static func get_lean(value: String, good: String) -> float:
	var wants: Dictionary = WANTS.get(value, {})
	if (wants.get(LIKES, []) as Array).has(good):
		return EconomyBalance.WANTS_LIKED
	return -EconomyBalance.WANTS_SPURNED if (wants.get(SPURNS, []) as Array).has(good) else 0.0

# --- For the player -----------------------------------------------------------------------------------------

# "Hallowmere pays about 50% more for candles than most: its people burn lights to their god." "" where nothing is out of the way.
static func describe(city: City, town: Dictionary, good: String) -> String:
	var factor: float = get_factor(city, town, good)
	var points: int = roundi(absf(factor - 1.0) * 100.0)
	if points < EconomyBalance.WANTS_WORTH_SAYING:
		return ""
	var most: String = ""
	for value: String in town["asks"]:
		var weight: float = get_lean(value, good) * float(town["asks"][value]) * signf(factor - 1.0)
		if weight > 0.0 and (most == "" or weight > get_lean(most, good) * float(town["asks"][most]) * signf(factor - 1.0)):
			most = value
	return "%s pays about %d%% %s for %s than most: its people %s." % [town["name"], points, "more" if factor > 1.0 else "less", NationTrade.name_good(city, good), WANTS[most][WHY]]

# For the town's card: what its people are like, and what they pay more and less for.
static func get_lines(city: City, town: Dictionary) -> Array:
	var asks: Dictionary = town.get("asks", {})
	if asks.is_empty() or not is_on(city):
		return []
	var values: Array = asks.keys()
	values.sort_custom(func(a: String, b: String) -> bool: return float(asks[a]) > float(asks[b]) or (float(asks[a]) == float(asks[b]) and a < b))
	var told: Array[String] = []
	for value: String in values.slice(0, EconomyBalance.WANTS_TOLD):
		told.append(str(WANTS[value][WHY]))
	var lines: Array = ["Its people %s." % ", and ".join(told)]
	var priced: Array = NationTrade.get_goods(city).map(func(good: String) -> Dictionary: return {"good": good, "factor": get_factor(city, town, good)})
	for more: bool in [true, false]:
		var found: Array = priced.filter(func(one: Dictionary) -> bool: return (float(one["factor"]) - 1.0) * (1.0 if more else -1.0) * 100.0 >= EconomyBalance.WANTS_WORTH_SAYING)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(float(a["factor"]) - 1.0) > absf(float(b["factor"]) - 1.0) or (is_equal_approx(a["factor"], b["factor"]) and str(a["good"]) < str(b["good"])))
		if not found.is_empty():
			lines.append("%s: %s" % ["Pays more for" if more else "Gives little for", ", ".join(found.slice(0, EconomyBalance.WANTS_GOODS_TOLD).map(func(one: Dictionary) -> String: return NationTrade.name_good(city, one["good"])))])
	return lines

# The known town where a good fetches most against bread, of those that may buy it; {} where there is none.
static func get_best_town(city: City, good: String) -> Dictionary:
	var best: Dictionary = {}
	var most: float = 0.0
	for town: Dictionary in NationTrade.get_towns(city):
		var price: float = NationTrade.get_price(city, town, good) / maxf(0.0001, NationTrade.get_price(city, town, "food")) * NationTrade.get_after_crowns(city, town, good, "food")
		if price > most and NationTrade.get_ban(city, town, good, "food") == "":
			most = price
			best = town
	return best

static func describe_best(city: City, good: String) -> String:
	var best: Dictionary = get_best_town(city, good) if good != "food" and is_on(city) else {}
	return "" if best.is_empty() else "%s would fetch the most food in %s." % [NationTrade.name_good(city, good).capitalize(), best["name"]]
