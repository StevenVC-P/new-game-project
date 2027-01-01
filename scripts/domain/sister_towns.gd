class_name SisterTowns
extends RefCounted

# The player's own towns supplying one another (docs/COINS_AND_NATIONS.md, Your own towns): what one town can't make
# another can. The player only says how a town deals with a sister: not at all, sharing what it can spare, or
# selling it for coin. Each month a cart takes what the one has beyond its own needs of what the other lacks, the most
# pressing first, and is days on the road.
#
# - Only the community's goods go, and only beyond what the town keeps for itself.
# - Sharing costs. Families who hold with it are glad, others resent feeding strangers; more so when nothing
#   comes back. A sale needs both towns in one nation, and coin in the other's chest.
#
# Kept in TownTrade.sisters: "towns" ([{key, name, days, lacks, spares}], renewed monthly), "deals" ({key: {"how",
# "what", "sent", "got" (food's worth)}}) and "carts" (on their way here: [{from, goods, arrives}]).

const NONE: String = "none"
const SHARE: String = "share"
const SELL: String = "sell"
const WAYS: Array[String] = [NONE, SHARE, SELL]
const WAY_NAMES: Dictionary = {NONE: "Send nothing", SHARE: "Share what it can spare", SELL: "Sell what it can spare"}
const EVERYTHING: String = "everything"
const NEEDS: String = "needs"
const STAPLES: Array[String] = ["food", "wood", "tools"]

static func get_key(city: City) -> String:
	return "%d,%d" % [city.global_site.x, city.global_site.y]

static func get_towns(city: City) -> Array:
	return city.trade.sisters.get("towns", [])

static func get_deal(city: City, key: String) -> Dictionary:
	return (city.trade.sisters.get("deals", {}) as Dictionary).get(key, {"how": NONE, "what": EVERYTHING, "sent": 0.0, "got": 0.0})

static func change_deal(city: City, key: String, change: Dictionary) -> void:
	if not city.trade.sisters.has("deals"):
		city.trade.sisters["deals"] = {}
	var deal: Dictionary = get_deal(city, key)
	deal.merge(change, true)
	city.trade.sisters["deals"][key] = deal

# --- What a town lacks and can spare ------------------------------------------------------------------------

# What a town wants to hold of a good for its own use.
static func get_wanted(city: City, good: String) -> float:
	match good:
		"food":
			return float(city.get_food_consumption_for_population(city.get_total_population()) * EconomyBalance.SISTER_FOOD_DAYS)
		"wood":
			return TownFuel.get_need_over(city, EconomyBalance.SISTER_WOOD_DAYS) + float(city.households.size() * EconomyBalance.SISTER_WOOD_PER_FAMILY)
		"tools":
			return maxf(4.0, float(city.households.size()) * EconomyBalance.SISTER_TOOLS_PER_FAMILY)
	return ProductLines.get_target(city, good) if ProductLines.is_on(city) else float(city.households.size())

static func get_goods(city: City) -> Array[String]:
	var goods: Array[String] = STAPLES.duplicate()
	for good: String in NationTrade.get_goods(city):
		if not goods.has(good) and not ForeignCoin.is_foreign(good) and good != NationCoin.COIN:
			goods.append(good)
	return goods

static func get_coming(city: City, good: String) -> int:
	var coming: int = 0
	for cart: Dictionary in city.trade.sisters.get("carts", []):
		coming += int((cart["goods"] as Dictionary).get(good, 0))
	return coming

# What a town wants of a good, from `wants` where it is there (list_lacks).
static func read_wanted(city: City, good: String, wants: Dictionary) -> float:
	var known: Variant = (wants.get(city, {}) as Dictionary).get(good)
	return get_wanted(city, good) if known == null else float(known)

static func get_lack(city: City, good: String, wants: Dictionary = {}) -> int:
	return maxi(0, floori(read_wanted(city, good, wants)) - int(city.resources.get(good, 0)) - get_coming(city, good))

static func get_spare(city: City, good: String, wants: Dictionary = {}) -> int:
	# Most towns hold nothing in common of most goods.
	var held: int = TownLedger.get_community(city, good)
	return 0 if held <= 0 else maxi(0, mini(held, int(city.resources.get(good, 0)) - ceili(read_wanted(city, good, wants) * EconomyBalance.SISTER_KEEPS)))

static func fill_wants(city: City, wants: Dictionary) -> void:
	if wants.has(city):
		return
	wants[city] = {}
	for good: String in get_goods(city):
		wants[city][good] = get_wanted(city, good)

# The goods a town is shortest of, the staples before the rest, by how little of what it wants it has.
# `wants` keeps what the towns want of each good ({city: {good: amount}}) while carts go round: that doesn't change with them.
static func list_lacks(city: City, wants: Dictionary = {}) -> Array[String]:
	var goods: Array[String] = []
	var fill: Dictionary = {}
	fill_wants(city, wants)
	for good: String in wants[city]:
		var wanted: float = wants[city][good]
		var lack: float = maxf(0.0, floorf(wanted) - float(int(city.resources.get(good, 0)) + get_coming(city, good)))
		if lack >= maxf(1.0, wanted * EconomyBalance.SISTER_LACKS_FROM):
			goods.append(good)
			fill[good] = 1.0 - lack / maxf(1.0, wanted) + (0.0 if STAPLES.has(good) else 1.0)
	goods.sort_custom(func(a: String, b: String) -> bool: return fill[a] < fill[b] or (fill[a] == fill[b] and a < b))
	return goods

# --- The month ----------------------------------------------------------------------------------------------

# places: the player's towns, [{"city", "position"}] (main.get_town_places).
static func advance_month(places: Array[Dictionary], month: int) -> void:
	DayRunner.run_all(get_month_parts(places, month))

# A part a town (DayRunner). What each lacks is worked out once for all who ask, or the work grows with the square of the
# towns: seven of them took a fifth of a second.
static func get_month_parts(places: Array[Dictionary], month: int) -> Array:
	var towns: Array[Dictionary] = places.filter(func(place: Dictionary) -> bool: return not (place["city"] as City).households.is_empty())
	if places.size() < 2:
		return []
	var lacks: Dictionary = {}
	# What each lacks as the carts go round: worked out anew only once a cart has changed it.
	var short: Dictionary = {}
	var wants: Dictionary = {}
	# And what each could send, likewise: most towns hold little in common, and each is asked by every other.
	var spares: Dictionary = {}
	var parts: Array = DayRunner.each(towns, func(place: Dictionary) -> void:
		for other: Dictionary in towns:
			if place["city"] != other["city"] and not send(place["city"], other["city"], get_days(place, other), short, wants, spares).is_empty():
				short.erase(place["city"])
				short.erase(other["city"])
				spares.erase(place["city"])
				spares.erase(other["city"]))
	if month % 3 == 0:
		parts.append_array(DayRunner.each(towns, func(place: Dictionary) -> void: judge(place["city"])))
	var people: Dictionary = {}
	parts.append_array(DayRunner.each(towns, func(place: Dictionary) -> void:
		lacks[place["city"]] = list_lacks(place["city"])
		people[place["city"]] = TownQuarters.get_town_people(place["city"])))
	parts.append_array(DayRunner.each(places, func(place: Dictionary) -> void: meet(place, towns, lacks, people)))
	return parts

static func get_days(from: Dictionary, to: Dictionary) -> int:
	return maxi(1, ceili((from["position"] as Vector2).distance_to(to["position"]) / RegionalTerrain.TILE_WORLD_UNITS / EconomyBalance.TRADE_TILES_PER_DAY))

# What each town knows of the others, for the page.
static func meet(place: Dictionary, towns: Array[Dictionary], all_lacks: Dictionary, people: Dictionary) -> void:
	var city: City = place["city"]
	var spare: Dictionary = {}
	var can_spare: Callable = func(good: String) -> bool:
		if not spare.has(good):
			spare[good] = get_spare(city, good) > 0
		return spare[good]
	var known: Array = []
	for other: Dictionary in towns:
		var sister: City = other["city"]
		if sister == city:
			continue
		var lacks: Array[String] = all_lacks[sister]
		known.append({"key": get_key(sister), "name": sister.name, "days": get_days(place, other), "people": people[sister], "lacks": lacks.slice(0, 4), "spares": lacks.filter(can_spare).slice(0, 4), "buys": can_sell(city, sister)})
	city.trade.sisters["towns"] = known

static func can_sell(city: City, sister: City) -> bool:
	return NationCoin.is_on(city) and NationCoin.is_on(sister) and NationCoin.get_coin_id(city) >= 0 and NationCoin.get_coin_id(city) == NationCoin.get_coin_id(sister)

# One cart, loaded with what the other lacks most. `short` holds what towns were last found to lack ({city: list_lacks}).
static func send(city: City, sister: City, days: int, short: Dictionary = {}, wants: Dictionary = {}, spares: Dictionary = {}) -> Dictionary:
	var key: String = get_key(sister)
	var deal: Dictionary = get_deal(city, key)
	if deal["how"] == NONE or (deal["how"] == SELL and not can_sell(city, sister)):
		return {}
	fill_wants(city, wants)
	var room: float = EconomyBalance.SISTER_CART
	var goods: Dictionary = {}
	var worth: float = 0.0
	if not short.has(sister):
		short[sister] = list_lacks(sister, wants)
	var has_spare: Dictionary = spares.get_or_add(city, {})
	for good: String in short[sister]:
		if not has_spare.has(good):
			has_spare[good] = get_spare(city, good, wants) > 0 and may_leave(city, good)
		if not has_spare[good] or (deal["what"] == NEEDS and not STAPLES.has(good)):
			continue
		var each: float = TownMarket.get_base_price(good)
		var amount: int = mini(mini(get_spare(city, good, wants), get_lack(sister, good, wants)), floori(room / maxf(each, 0.01)))
		if deal["how"] == SELL and amount > 0:
			var price: float = each / NationCoin.get_metal_worth(city)
			amount = mini(amount, floori(float(TownLedger.get_community(sister, NationCoin.COIN)) / price))
			var coins: int = ceili(price * float(amount))
			if amount <= 0 or coins > TownLedger.get_community(sister, NationCoin.COIN):
				continue
			sister.remove_resource(NationCoin.COIN, coins, "sister_town")
			city.add_resource(NationCoin.COIN, coins, "sister_town")
		if amount <= 0:
			continue
		city.remove_resource(good, amount, "sister_town")
		goods[good] = amount
		room -= float(amount) * each
		worth += float(amount) * each
	if goods.is_empty():
		return {}
	if not sister.trade.sisters.has("carts"):
		sister.trade.sisters["carts"] = []
	sister.trade.sisters["carts"].append({"from": city.name, "goods": goods, "arrives": sister.construction.day + days})
	if deal["how"] == SHARE:
		change_deal(city, key, {"sent": float(deal["sent"]) + worth})
		var back: Dictionary = get_deal(sister, get_key(city))
		change_deal(sister, get_key(city), {"got": float(back["got"]) + worth})
	return goods

# A good the crown keeps to itself doesn't leave by cart.
static func may_leave(city: City, good: String) -> bool:
	return not NationCoin.is_on(city) or not NationPolicy.is_crown_good(city, good)

static func advance_day(city: City) -> void:
	var carts: Array = city.trade.sisters.get("carts", [])
	if carts.is_empty():
		return
	for cart: Dictionary in carts.duplicate():
		if city.construction.day >= int(cart["arrives"]):
			carts.erase(cart)
			for good: String in cart["goods"]:
				city.add_resource(good, int(cart["goods"][good]), "sister_town")
			Realm.on_cart(city, cart["goods"])
			city.trade.sisters["news"] = "A cart came from %s with %s." % [cart["from"], TownDefense.list_loot(cart["goods"])]

# Each season families weigh what the town has given and what came back. The account slowly closes.
static func judge(city: City) -> void:
	var given: float = 0.0
	for key: String in city.trade.sisters.get("deals", {}):
		var deal: Dictionary = city.trade.sisters["deals"][key]
		given += float(deal["sent"]) - float(deal["got"])
		deal["sent"] = float(deal["sent"]) * EconomyBalance.SISTER_FORGETS
		deal["got"] = float(deal["got"]) * EconomyBalance.SISTER_FORGETS
	var a_family: float = given / maxf(1.0, float(city.households.size()))
	if a_family < EconomyBalance.SISTER_NOTICED:
		return
	for household: Household in city.households:
		var view: int = get_view(household)
		if view > 0 and household.contentment < EconomyBalance.WAY_CONTENT:
			household.contentment += 1
		elif view < 0 or (view == 0 and a_family >= EconomyBalance.SISTER_TOO_MUCH):
			household.contentment = maxi(0, household.contentment - 1)

static func get_view(household: Household) -> int:
	var view: int = 0
	for value: String in EconomyBalance.SISTER_GLAD:
		view += HouseholdCharacter.get_strength(household, value)
	for value: String in EconomyBalance.SISTER_LOATH:
		view -= HouseholdCharacter.get_strength(household, value)
	return signi(view)

# --- For the player -----------------------------------------------------------------------------------------

# {"sister": key, "how": one of WAYS} or {"sister": key, "what": EVERYTHING or NEEDS} (TownDefense.set_training).
static func answer(city: City, change: Dictionary) -> void:
	if not change.has("sister") or not get_towns(city).any(func(town: Dictionary) -> bool: return town["key"] == change["sister"]):
		return
	if WAYS.has(change.get("how", "")):
		change_deal(city, change["sister"], {"how": change["how"]})
	if change.get("what", "") in [EVERYTHING, NEEDS]:
		change_deal(city, change["sister"], {"what": change["what"]})

static func get_blocks(city: City) -> Array:
	if get_towns(city).is_empty():
		return []
	var glad: int = city.households.filter(func(h: Household) -> bool: return get_view(h) > 0).size()
	var loath: int = city.households.filter(func(h: Household) -> bool: return get_view(h) < 0).size()
	var blocks: Array = [{"kind": "heading", "text": "Your other towns"}, {"kind": "text", "text": "A cart goes each month with what the community can spare of what the other town lacks. %d families would gladly share, %d would mind." % [glad, loath], "muted": true}]
	if city.trade.sisters.has("news"):
		blocks.append({"kind": "text", "text": str(city.trade.sisters["news"]), "tone": "info"})
	for town: Dictionary in get_towns(city):
		var deal: Dictionary = get_deal(city, town["key"])
		var lines: Array = ["%d people, %s away." % [int(town["people"]), TownPetitions.plural(int(town["days"]), "day", "days")], "It lacks %s." % list_goods(town["lacks"]) if not (town["lacks"] as Array).is_empty() else "It lacks nothing much."]
		if not (town["lacks"] as Array).is_empty():
			lines.append("This town could spare it %s." % list_goods(town["spares"]) if not (town["spares"] as Array).is_empty() else "This town has none of that to spare.")
		if float(deal["sent"]) + float(deal["got"]) >= 1.0:
			lines.append("Of late it was given %d food's worth, and gave %d." % [roundi(float(deal["sent"])), roundi(float(deal["got"]))])
		var buttons: Array = []
		for way: String in WAYS:
			if way != SELL or bool(town["buys"]) or deal["how"] == SELL:
				buttons.append({"text": WAY_NAMES[way], "toggle": true, "active": deal["how"] == way, "action": {"action": "train", "sister": town["key"], "how": way}})
		if deal["how"] != NONE:
			buttons.append({"text": "Only food, wood and tools", "toggle": true, "active": deal["what"] == NEEDS, "action": {"action": "train", "sister": town["key"], "what": EVERYTHING if deal["what"] == NEEDS else NEEDS}})
		blocks.append({"kind": "card", "title": town["name"], "tag": {NONE: "", SHARE: "sharing", SELL: "selling"}[deal["how"]], "lines": lines, "buttons": buttons, "columns": 1})
	return blocks

static func list_goods(goods: Array) -> String:
	return ", ".join(goods.map(func(good: String) -> String: return ProductLines.name_good(good)))
