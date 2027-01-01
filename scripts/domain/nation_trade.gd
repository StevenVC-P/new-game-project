class_name NationTrade
extends RefCounted

# Trade between the towns of one nation (owner, 2026-12-23; docs/COINS_AND_NATIONS.md, Trade). A town of
# a nation knows the nation's nearest towns. Independent traders come from them and deal with the
# families and with the community; and the player and those towns make each other offers, only ever of
# the community's goods. Everyone may refuse.
#
# A few towns abroad stand beside them, one for each neighbour nation ("coin" names its coin): the same
# trade, under two nations' laws and duties, with two coins (ForeignCoin).
#
# The other towns are not played out family by family. Each is a stock of every good against what a town
# its size wants, so its prices follow supply and demand as they do at home: some goods it makes (plenty,
# cheap), some it lacks (scarce, dear), by its own nature, which never changes. Trade moves its stocks,
# and they drift back over the months. Selling one town the same good again and again pays less and less.
#
# Kept in City.nation as plain values: "towns" [{id, name, people, days, stocks}], "trader" {town, bought,
# sold, kept}, "offers" [{id, town, give, give_amount, get, get_amount, until}], "journeys" [{town, get,
# get_amount, arrives}], "draft" (the offer the player is making up), "news" (what came of the last deals).
# "give" and "get" are always the player's town's side.

const COIN: String = NationCoin.COIN
const PLENTY: String = "plenty"
const SCARCE: String = "scarce"
const USUAL: String = "usual"

static func is_on(city: City) -> bool:
	return not get_towns(city).is_empty()

static func get_towns(city: City) -> Array:
	return city.nation.get("towns", [])

# --- The nation's towns ----------------------------------------------------------------------------

# The nearest towns of the nation, with the days a cart takes to each by road or river (get_days).
static func meet_towns(city: City, world: WorldMapData, position: Vector2) -> void:
	if not NationCoin.is_on(city) or world == null:
		return
	var found: Array[Dictionary] = []
	for settlement: WorldMapData.Settlement in world.settlements:
		if settlement.kingdom_id != int(city.nation["id"]):
			continue
		found.append(describe_town(settlement, world.wrapped_distance(position, settlement.position)))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]) if int(a["days"]) == int(b["days"]) else int(a["days"]) < int(b["days"]))
	city.nation["towns"] = found.slice(0, EconomyBalance.TRADE_TOWNS_KNOWN) + ForeignCoin.meet(city, world, position)
	TradeLands.mark(city, world)
	PeopleWants.mark(city, world)
	city.nation["offers"] = []
	city.nation["journeys"] = []
	city.nation["news"] = ""

# After borders move (TownFront): known towns that changed hands trade under their new crown, where the town
# knows its coin. They keep their places in the list, which offers and carts on the road point to.
static func redraw_towns(city: City, world: WorldMapData) -> void:
	for town: Dictionary in get_towns(city):
		var settlement: WorldMapData.Settlement = world.get_settlement(int(town["id"]))
		if settlement == null:
			continue
		town.erase("crown")
		if settlement.kingdom_id == int(city.nation["id"]):
			town.erase("coin")
		elif settlement.kingdom_id == NationCoin.get_coin_id(city):
			town.erase("coin")
			town["crown"] = settlement.kingdom_id
		elif not ForeignCoin.get_nation(city, ForeignCoin.PREFIX + str(settlement.kingdom_id)).is_empty():
			town["coin"] = ForeignCoin.PREFIX + str(settlement.kingdom_id)

static func describe_town(settlement: WorldMapData.Settlement, distance: float) -> Dictionary:
	var days: int = maxi(1, int(ceil(distance / RegionalTerrain.TILE_WORLD_UNITS / EconomyBalance.TRADE_TILES_PER_DAY)))
	return {"id": settlement.id, "name": settlement.name, "people": settlement.population, "days": days, "stocks": {}}

static func is_abroad(town: Dictionary) -> bool:
	return town.has("coin")

# Whether it lives by laws other than this town's: abroad, or, seen from a town of no nation, under the crown whose coin
# that town uses (FreeCoin).
static func has_own_law(town: Dictionary) -> bool:
	return is_abroad(town) or FreeCoin.is_issuers(town)

# The policies a town lives under: its own nation's.
static func get_policy(city: City, town: Dictionary) -> Dictionary:
	if FreeCoin.is_issuers(town):
		return FreeCoin.get_issuer(city)["policy"]
	return ForeignCoin.get_nation(city, town["coin"])["policy"] if is_abroad(town) else NationPolicy.get_policy(city)

# Why either nation's law forbids a deal, "" when neither does. "Give" goes to the town, "wanted" comes here.
static func get_ban(city: City, town: Dictionary, give: String, wanted: String) -> String:
	if bool(town.get("market", false)) and not ForeignAffairs.is_open_to(city, town):
		return "Their great market is open to you only under a trading treaty."
	var ban: String = TradeWake.get_promise(city, town, give)
	if ban == "":
		ban = NationPolicy.get_ban(city, give, wanted)
	if ban != "":
		return ban
	if ForeignCoin.is_foreign(wanted) and ForeignCoin.get_law(city) == ForeignCoin.BARRED:
		return "The nation's law: no foreign coin may come in."
	var policy: Dictionary = get_policy(city, town)
	if ForeignCoin.is_coin(give) and give != str(town.get("coin", COIN)) and policy["foreign"] == ForeignCoin.BARRED:
		return "Their law: no foreign coin may come in." if has_own_law(town) else "The nation's law: foreign coin can only go abroad."
	if has_own_law(town) and not ForeignAffairs.is_open_to(city, town):
		for good: String in [give, wanted]:
			if good == str(policy["crown_good"]):
				return "There, only the crown may trade %s." % NationPolicy.name_good(good)
		if policy["payment"] == "coin" and not ForeignCoin.is_coin(give) and not ForeignCoin.is_coin(wanted):
			return "Their law: one side must be paid in coin."
	return ""

# What the nations' duties leave of a deal in goods, and their exchange fees of one in foreign coin.
# Money changed for money pays no duty.
static func get_after_crowns(city: City, town: Dictionary, give: String, wanted: String) -> float:
	var kept: float = 1.0 if ForeignCoin.is_coin(give) and ForeignCoin.is_coin(wanted) else 1.0 - get_duty(city, town)
	if ForeignCoin.is_foreign(wanted) or (ForeignCoin.is_foreign(give) and not is_abroad(town)):
		kept *= ForeignCoin.get_after_fee(ForeignCoin.get_law(city))
	if has_own_law(town) and ForeignCoin.is_coin(give) and give != str(town.get("coin", COIN)):
		kept *= ForeignCoin.get_after_fee(get_policy(city, town)["foreign"])
	return kept

# The duty on trade with a town: the nation's, and abroad the other nation's on top.
static func get_duty(city: City, town: Dictionary) -> float:
	var duty: float = NationPolicy.get_duty(city)
	if not has_own_law(town):
		return duty
	# Under a trading treaty each side takes half (ForeignAffairs).
	var left: float = EconomyBalance.TREATY_DUTY if ForeignAffairs.is_open_to(city, town) else 1.0
	return 1.0 - (1.0 - duty * left) * (1.0 - float(get_policy(city, town)["duty"]) * left)

# The same on a visiting trader's deals (TownTrade).
static func get_visit_duty(city: City) -> float:
	return get_duty(city, get_trader_town(city)) if is_on(city) and city.nation.has("trader") else NationPolicy.get_duty(city)

# The days to a town: twice as long over open country, until a road or river links this one.
static func get_days(city: City, town: Dictionary) -> int:
	return int(town["days"]) * (1 if city.trade.get_link() != TownTrade.LINK_NONE else 2)

# The goods the nation's towns deal in: those of every town, and the product lines' where they are on.
static func get_goods(city: City) -> Array[String]:
	var goods: Array[String] = []
	for good: String in EconomyBalance.VALUE_IN_GRAIN:
		if not [IronLine.IRON, IronLine.ORE, IronLine.CHARCOAL].has(good) or ProductLines.is_on(city):
			goods.append(good)
	if ProductLines.is_on(city):
		for good: String in KeptCatch.get_line_goods(city):
			goods.append(good)
	return goods.filter(func(good: String) -> bool: return not NationPolicy.is_crown_good(city, good))

# Whether a town has plenty of a good or goes short of it, by its own nature.
static func get_lean(town: Dictionary, good: String) -> String:
	if good == COIN:
		return USUAL
	# Known by its land (TradeLands), or by lot.
	if town.has("land"):
		return TradeLands.get_lean(town, good)
	var roll: int = posmod(hash([int(town["id"]), str(town["name"]), good]), 100)
	if roll < EconomyBalance.TRADE_PLENTY_PERCENT:
		return PLENTY
	return SCARCE if roll < EconomyBalance.TRADE_PLENTY_PERCENT + EconomyBalance.TRADE_SCARCE_PERCENT else USUAL

static func get_worth(city: City, good: String) -> float:
	if ForeignCoin.is_foreign(good):
		return ForeignCoin.get_metal_worth(ForeignCoin.get_nation(city, good))
	return NationCoin.get_metal_worth(city) if good == COIN else TownMarket.get_base_price(good)

# What a town its size wants to have of a good, and what it settles at.
static func get_wanted(city: City, town: Dictionary, good: String) -> float:
	var size: float = clampf(sqrt(float(town["people"]) / EconomyBalance.TRADE_USUAL_PEOPLE), 0.5, 3.0)
	return maxf(1.0, EconomyBalance.TRADE_TOWN_WORTH * size / get_worth(city, good) * (ForeignCoin.get_town_want(city, town, good) if ForeignCoin.is_coin(good) else 1.0))

static func get_settled(city: City, town: Dictionary, good: String) -> float:
	# None of a free town's own coin is anywhere else, but for what its trade took there.
	if good == COIN and FreeCoin.is_struck_here(city):
		return 0.0
	return get_wanted(city, town, good) * (ForeignCoin.get_town_fill(city, town, good) if ForeignCoin.is_coin(good) else get_usual_fill(town, good))

# Where makers of a good have given up (TradeWake) the town goes shorter of it, down to a place that never made any.
static func get_usual_fill(town: Dictionary, good: String) -> float:
	var fill: float = EconomyBalance.TRADE_STOCK_BY_LEAN[get_lean(town, good)]
	var makers: Dictionary = (town.get("makers", {}) as Dictionary).get(TradeWake.get_trade(good), {})
	return fill if makers.is_empty() else lerpf(fill, minf(fill, EconomyBalance.TRADE_STOCK_BY_LEAN[SCARCE]), clampf(float(makers["gone"]) / float(makers["all"]), 0.0, 1.0))

static func get_stock(city: City, town: Dictionary, good: String) -> float:
	return float((town["stocks"] as Dictionary).get(good, get_settled(city, town, good)))

static func change_stock(city: City, town: Dictionary, good: String, amount: int) -> void:
	town["stocks"][good] = snappedf(maxf(0.0, get_stock(city, town, good) + float(amount)), 0.01)
	TradeWake.note(city, town, good, amount)

# A unit's price there, by the same rule as at home, with `change` units more or fewer in stock.
static func get_price(city: City, town: Dictionary, good: String, change: float = 0.0) -> float:
	# A free town's own coin is only metal to anyone else.
	if good == COIN and FreeCoin.is_struck_here(city):
		return NationCoin.get_worth_of(str(city.nation["metal"]), NationMint.get_weight(city))
	return get_price_unstocked(city, town, good) * sqrt(get_wanted(city, town, good) / maxf(1.0, get_stock(city, town, good) + change))

# Before how much of it the town has.
static func get_price_unstocked(city: City, town: Dictionary, good: String) -> float:
	return get_worth(city, good) * WayOfLife.get_renown(city, good) * CraftWays.get_renown(city, good) * NationPolicy.get_eagerness(get_policy(city, town), good) * PeopleWants.get_factor(city, town, good)

# What some units are worth to the town: each more it takes is worth less, each more it gives costs more.
static func get_worth_to(city: City, town: Dictionary, good: String, amount: int, taking: bool) -> float:
	return float(amount) * get_price(city, town, good, 0.5 * float(amount) * (1.0 if taking else -1.0))

# --- Offers either way ------------------------------------------------------------------------------

# The most of a good the town would part with for what it is given, always gaining a little itself, and
# never more than part of its stock. Duties and exchange fees come off what is given back.
static func get_most(city: City, town: Dictionary, give: String, give_amount: int, wanted: String) -> int:
	if give == wanted or give_amount <= 0 or get_ban(city, town, give, wanted) != "":
		return 0
	var worth: float = get_worth_to(city, town, give, give_amount, true) * get_after_crowns(city, town, give, wanted) / EconomyBalance.TRADE_PARTNER_GAIN
	var low: int = 0
	var stock: float = get_stock(city, town, wanted)
	var high: int = int(stock * EconomyBalance.TRADE_STOCK_PART)
	if high <= 0:
		return 0
	# As get_worth_to for each amount tried, with what doesn't change with the amount asked once.
	var price: float = get_price_unstocked(city, town, wanted)
	var needed: float = get_wanted(city, town, wanted)
	while low < high:
		var middle: int = (low + high + 1) / 2
		if float(middle) * (price * sqrt(needed / maxf(1.0, stock - 0.5 * float(middle)))) <= worth:
			low = middle
		else:
			high = middle - 1
	return low

# The goods leave with the cart, and what was agreed comes back with it.
static func strike(city: City, town_index: int, give: String, give_amount: int, wanted: String, amount: int) -> bool:
	var town: Dictionary = get_towns(city)[town_index]
	if give_amount <= 0 or amount <= 0 or get_ban(city, town, give, wanted) != "" or TownLedger.get_community(city, give) < give_amount or get_stock(city, town, wanted) < float(amount):
		return false
	city.remove_resource(give, give_amount, "traded")
	change_stock(city, town, give, give_amount)
	change_stock(city, town, wanted, -amount)
	var journeys: Array = city.nation["journeys"]
	journeys.append({"town": town_index, "get": wanted, "get_amount": amount, "arrives": city.construction.day + 2 * get_days(city, town)})
	ForeignCoin.note_dealt(city, town)
	city.trade.trades_made += 1
	if city.trade.first_trade_day < 0:
		city.trade.first_trade_day = city.construction.day
	city.nation["news"] = "A cart left for %s with %s, for %s." % [town["name"], name_amount(city, give, give_amount), name_amount(city, wanted, amount)]
	return true

static func accept(city: City, offer_id: int) -> bool:
	var offers: Array = city.nation["offers"]
	for offer: Dictionary in offers:
		if int(offer["id"]) == offer_id:
			if not strike(city, int(offer["town"]), offer["give"], int(offer["give_amount"]), offer["get"], int(offer["get_amount"])):
				return false
			offers.erase(offer)
			return true
	return false

static func decline(city: City, offer_id: int) -> void:
	city.nation["offers"] = (city.nation["offers"] as Array).filter(func(offer: Dictionary) -> bool: return int(offer["id"]) != offer_id)

# --- The player's own offer ---------------------------------------------------------------------------

static func get_draft(city: City) -> Dictionary:
	if (city.nation.get("draft", {}) as Dictionary).is_empty():
		var givable: Array[String] = get_givable(city)
		var give: String = givable[0] if not givable.is_empty() else "wood"
		city.nation["draft"] = {"town": 0, "give": give, "give_amount": get_step(city, give), "get": COIN if give != COIN else "food", "get_amount": 1}
		city.nation["draft"]["get_amount"] = get_fair(city)
	return city.nation["draft"]

# What the community holds that others deal in, and what may be asked for.
static func get_givable(city: City) -> Array[String]:
	return get_askable(city).filter(func(good: String) -> bool: return TownLedger.get_community(city, good) > 0)

static func get_askable(city: City) -> Array[String]:
	var goods: Array[String] = [COIN]
	goods.append_array(ForeignCoin.get_goods(city))
	goods.append_array(get_goods(city))
	return goods

# How many units one press adds: about a lot's worth.
static func get_step(city: City, good: String) -> int:
	return maxi(1, roundi(EconomyBalance.TRADE_STEP_WORTH / get_worth(city, good)))

static func get_fair(city: City) -> int:
	var draft: Dictionary = city.nation["draft"]
	return maxi(1, get_most(city, get_towns(city)[int(draft["town"])], draft["give"], int(draft["give_amount"]), draft["get"]))

# What stands in the way of the draft, "" when the town would take it.
static func get_refusal(city: City) -> String:
	var draft: Dictionary = get_draft(city)
	var town: Dictionary = get_towns(city)[int(draft["town"])]
	if TownLedger.get_community(city, draft["give"]) < int(draft["give_amount"]):
		return "The community holds only %s." % name_amount(city, draft["give"], TownLedger.get_community(city, draft["give"]))
	var ban: String = get_ban(city, town, draft["give"], draft["get"])
	if ban != "":
		return ban
	var most: int = get_most(city, town, draft["give"], int(draft["give_amount"]), draft["get"])
	if most <= 0:
		return "%s has no use for that trade." % town["name"]
	if int(draft["get_amount"]) > most:
		return "%s would give no more than %s." % [town["name"], name_amount(city, draft["get"], most)]
	return ""

static func change_draft(city: City, part: String, steps: int) -> void:
	var draft: Dictionary = get_draft(city)
	if part == "town":
		draft["town"] = posmod(int(draft["town"]) + steps, get_towns(city).size())
	elif part == "fair":
		draft["get_amount"] = get_fair(city)
	elif part == "give_amount" or part == "get_amount":
		var good: String = draft["give" if part == "give_amount" else "get"]
		var step: int = get_step(city, good)
		var amount: int = int(draft[part]) + steps * step
		# From a single unit the first step up lands on a round lot.
		draft[part] = maxi(1, amount - 1 if int(draft[part]) == 1 and steps > 0 and step > 1 else amount)
	else:
		var goods: Array[String] = get_givable(city) if part == "give" else get_askable(city)
		goods.erase(draft["get" if part == "give" else "give"])
		if goods.is_empty():
			return
		draft[part] = goods[posmod(goods.find(draft[part]) + steps, goods.size())]
		draft["give_amount" if part == "give" else "get_amount"] = get_step(city, draft[part])
	# A new town, good or amount given starts from a fair asking.
	if part != "get_amount":
		draft["get_amount"] = get_fair(city)

static func send_draft(city: City) -> bool:
	if get_refusal(city) != "":
		return false
	var draft: Dictionary = get_draft(city)
	return strike(city, int(draft["town"]), draft["give"], int(draft["give_amount"]), draft["get"], int(draft["get_amount"]))

# --- Time --------------------------------------------------------------------------------------------

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var today: int = city.construction.day
	for journey: Dictionary in (city.nation["journeys"] as Array).duplicate():
		if int(journey["arrives"]) <= today:
			(city.nation["journeys"] as Array).erase(journey)
			city.add_resource(journey["get"], int(journey["get_amount"]), "traded")
			city.nation["news"] = "The cart is back from %s with %s." % [get_towns(city)[int(journey["town"])]["name"], name_amount(city, journey["get"], int(journey["get_amount"]))]
	city.nation["offers"] = (city.nation["offers"] as Array).filter(func(offer: Dictionary) -> bool: return int(offer["until"]) >= today)

# Stocks drift back toward what each town settles at, and now and then a town sends an offer.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	for town: Dictionary in get_towns(city):
		for good: String in (town["stocks"] as Dictionary).keys():
			var settled: float = get_settled(city, town, good)
			var stock: float = lerpf(float(town["stocks"][good]), settled, EconomyBalance.TRADE_STOCK_DRIFT)
			if absf(stock - settled) < 0.02 * settled:
				town["stocks"].erase(good)
			else:
				town["stocks"][good] = snappedf(stock, 0.01)
	receive_offer(city)

static func make_rng(city: City, salt: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), city.construction.day, salt])
	return rng

# A town asks for something it is short of that the community holds, for coin or a good it has plenty of.
static func receive_offer(city: City) -> void:
	var offers: Array = city.nation["offers"]
	var rng: RandomNumberGenerator = make_rng(city, "offer")
	if offers.size() >= EconomyBalance.TRADE_OFFERS_STANDING or rng.randf() > EconomyBalance.TRADE_OFFER_CHANCE:
		return
	var index: int = rng.randi_range(0, get_towns(city).size() - 1)
	var town: Dictionary = get_towns(city)[index]
	var asks: Array[String] = get_givable(city).filter(func(good: String) -> bool: return get_offer_amount(city, good) > 0 and ((good == COIN and not is_abroad(town)) or get_price(city, town, good) > get_worth(city, good)))
	if asks.is_empty():
		return
	var give: String = asks[rng.randi_range(0, asks.size() - 1)]
	var pays: Array[String] = get_goods(city).filter(func(good: String) -> bool: return good != give and get_lean(town, good) == PLENTY and get_ban(city, town, give, good) == "")
	# A town abroad pays in its own coin where that may come in; money for money, if it wants its own back.
	var coin: String = str(town["coin"]) if is_abroad(town) and give != str(town["coin"]) and get_ban(city, town, give, town["coin"]) == "" else COIN
	if give != coin and (pays.is_empty() or rng.randf() < EconomyBalance.TRADE_OFFER_COIN_CHANCE):
		pays = [coin]
	if coin == COIN and FreeCoin.is_struck_here(city):
		pays.erase(COIN)
	if pays.is_empty():
		return
	var wanted: String = pays[rng.randi_range(0, pays.size() - 1)]
	var amount: int = get_offer_amount(city, give)
	var most: int = int(float(get_most(city, town, give, amount, wanted)) * rng.randf_range(EconomyBalance.TRADE_OFFER_MEANEST, 1.0))
	if most <= 0 or not is_worth_sending(city, town, float(amount) * get_worth(city, give), float(most) * get_worth(city, wanted)):
		return
	var id: int = int(city.nation.get("offers_made", 0)) + 1
	city.nation["offers_made"] = id
	offers.append({"id": id, "town": index, "give": give, "give_amount": amount, "get": wanted, "get_amount": most, "until": city.construction.day + EconomyBalance.TRADE_OFFER_DAYS})

# No one sends a cart for less than the road costs, nor asks for much while paying little.
static func is_worth_sending(city: City, town: Dictionary, given: float, got: float) -> bool:
	return minf(given, got) >= EconomyBalance.TRADE_OFFER_ROAD_COST * 2.0 * get_days(city, town) and got >= given * EconomyBalance.TRADE_OFFER_FAIREST

# What a town asks for at once: a cart's worth, more carts of a bigger place, and never more than part of what
# the community holds.
static func get_offer_amount(city: City, good: String) -> int:
	var carts: float = clampf(TownQuarters.get_town_people(city) / EconomyBalance.TRADE_OFFER_CART_PEOPLE, 1.0, EconomyBalance.TRADE_OFFER_MOST_CARTS)
	return mini(int(EconomyBalance.TRADE_OFFER_WORTH * carts / get_worth(city, good)), int(float(TownLedger.get_community(city, good)) * EconomyBalance.TRADE_OFFER_PART))

# --- Independent traders -------------------------------------------------------------------------------

# A trader from one of the nation's towns (TownTrade.arrive): it carries what is cheap there and dear
# here, looks for what is dear there and cheap here, and has a purse of the nation's coin (one from abroad
# has some of that and more of its own, unless the nation's law stands in the way). It deals with
# the families first, each on its own terms, then stays some days for the community's trade.
# Returns the parts of its dealing with the families (DayRunner).
static func trader_arrives(trade: TownTrade) -> Array:
	var city: City = trade.city
	var index: int = trade.make_rng("nation").randi_range(0, get_towns(city).size() - 1)
	# None come from a great market that is shut (ForeignAffairs); a town of its own nation's, or the first known, sends one.
	if bool(get_towns(city)[index].get("market", false)) and not ForeignAffairs.is_open_to(city, get_towns(city)[index]):
		index = 0
	var town: Dictionary = get_towns(city)[index]
	trade.partner_name = town["name"]
	city.nation["trader"] = {"town": index, "bought": {}, "sold": {}}
	trade.wants = {}
	trade.offers = {}
	var gains: Dictionary = {}
	for good: String in get_goods(city):
		if get_ban(city, town, good, COIN) != "":
			continue
		gains[good] = TownMarket.get_price(city, good) / get_home_price(city, good)
	var by_gain: Array = gains.keys()
	by_gain.sort_custom(func(a: String, b: String) -> bool: return a < b if is_equal_approx(gains[a], gains[b]) else float(gains[a]) > float(gains[b]))
	for good: String in by_gain:
		if trade.offers.size() < EconomyBalance.TRADE_TRADER_KINDS and float(gains[good]) >= EconomyBalance.TRADE_TRADER_MARGIN:
			trade.offers[good] = maxi(1, mini(int(get_stock(city, town, good) * EconomyBalance.TRADE_STOCK_PART), int(EconomyBalance.TRADER_GRAIN_PER_GOOD / get_worth(city, good))))
	by_gain.reverse()
	for good: String in by_gain:
		if trade.wants.size() < EconomyBalance.TRADE_TRADER_KINDS and float(gains[good]) * EconomyBalance.TRADE_TRADER_MARGIN <= 1.0 and int(city.resources.get(good, 0)) > 0:
			trade.wants[good] = maxi(1, int(EconomyBalance.TRADER_GRAIN_PER_GOOD / get_worth(city, good)))
	fill_purse(trade, town)
	KeptCatch.bring_buyers(trade, gains)
	ForeignCoin.note_dealt(city, town)
	# Half of what it would buy and sell, and half its purse, waits for the community.
	var kept: Dictionary = {}
	for goods: Dictionary in [trade.wants, trade.offers]:
		for good: String in goods:
			kept[good] = int(goods[good]) / 2
	city.nation["trader"]["kept"] = kept
	return get_dealing_parts(trade)

static func fill_purse(trade: TownTrade, town: Dictionary) -> void:
	var city: City = trade.city
	var local: float = EconomyBalance.TRADE_TRADER_PURSE
	if is_abroad(town):
		match ForeignCoin.get_law(city):
			ForeignCoin.FREE:
				local *= EconomyBalance.FOREIGN_TRADER_LOCAL_PART
				trade.offers[town["coin"]] = maxi(1, int((EconomyBalance.TRADE_TRADER_PURSE - local) / get_worth(city, town["coin"])))
			ForeignCoin.CHANGED:
				# It changed its money on the way in, and paid for it.
				local *= ForeignCoin.get_after_fee(ForeignCoin.CHANGED)
			_:
				local *= EconomyBalance.FOREIGN_TRADER_LOCAL_PART
	if FreeCoin.is_struck_here(city):
		# Its own coin is only ever in a trader's purse once it has been paid there.
		var out: int = int(get_stock(city, town, COIN) * EconomyBalance.TRADE_STOCK_PART)
		if out > 0:
			trade.offers[COIN] = out
		return
	trade.offers[COIN] = maxi(1, int(local / get_worth(city, COIN)))

# What of a good (or of its purse) the trader still has for the families.
static func get_for_families(trade: TownTrade, goods: Dictionary, good: String) -> int:
	return maxi(0, int(goods.get(good, 0)) - int((trade.city.nation["trader"]["kept"] as Dictionary).get(good, 0)))

static func get_trader_town(city: City) -> Dictionary:
	return get_towns(city)[int((city.nation["trader"] as Dictionary).get("town", 0))]

# A good's price in the trader's own town, in food there; coin's too.
static func get_home_price(city: City, good: String) -> float:
	var town: Dictionary = get_trader_town(city)
	return get_price(city, town, good) / get_price(city, town, "food")

# Each family sells the trader what it has to spare and buys what it lacks, where a price suits both:
# they meet halfway between the least the seller takes and the most the buyer gives, in whichever coin
# suits the family best.
static func get_dealing_parts(trade: TownTrade) -> Array:
	var city: City = trade.city
	if not TownMarket.is_on(city):
		return []
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var in_turn: Array[Household] = []
	for step in range(ordered.size()):
		in_turn.append(ordered[(trade.visits + step) % ordered.size()])
	return DayRunner.each(in_turn, func(household: Household) -> void:
		sell_to_trader(trade, household)
		buy_from_trader(trade, household))

static func sell_to_trader(trade: TownTrade, household: Household) -> void:
	var city: City = trade.city
	var spare: Dictionary = TownMarket.scale(CoinMarket.get_offers(city, household), TownMarket.get_market_share(household))
	for good: String in trade.wants.keys():
		var units: int = mini(int(spare.get(good, 0)), get_for_families(trade, trade.wants, good))
		if units <= 0:
			continue
		var coin: String = get_best_coin(trade, household, good, true)
		if coin == "":
			continue
		var most: float = trade.get_bid(good) / get_home_price(city, coin)
		var least: float = get_local_price(city, good) * CoinMarket.get_ask(household) / (get_coin_worth(city, household, coin) * (CommunityLevers.get_after_toll(city) if coin == COIN else 1.0))
		if least > most:
			continue
		var price: float = 0.5 * (least + most)
		units = mini(units, int(floor(float(get_for_families(trade, trade.offers, coin)) / price)))
		var coins: int = int(round(float(units) * price))
		if units <= 0 or coins <= 0 or float(coins) > float(units) * most + 0.0001:
			continue
		city.remove_resource(good, units, "traded")
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) - units)
		TownLedger.credit(city, household, coin, coins, "traded")
		if coin == COIN:
			CommunityLevers.take_toll(city, household, coins)
		household.market_sales += units
		settle(trade, good, units, coin, coins)
		CoinMarket.note(city.nation["trader"]["bought"], good, units)

static func buy_from_trader(trade: TownTrade, household: Household) -> void:
	var city: City = trade.city
	var wants: Dictionary = CoinMarket.get_wants(city, household, trade.offers)
	var hungry: bool = CoinMarket.is_hungry(household)
	for good: String in trade.offers.keys():
		if ForeignCoin.is_coin(good):
			continue
		var units: int = mini(int(wants.get(good, 0)), get_for_families(trade, trade.offers, good))
		if units <= 0:
			continue
		var coin: String = get_best_coin(trade, household, good, false)
		if coin == "":
			continue
		var least: float = trade.get_ask(good) / get_home_price(city, coin)
		var limit: float = EconomyBalance.COIN_HUNGRY_LIMIT if good == "food" and hungry else EconomyBalance.COIN_WORTH_LIMIT
		var most: float = get_local_price(city, good) * limit / get_coin_worth(city, household, coin)
		if least > most:
			continue
		var price: float = 0.5 * (least + most)
		var purse: int = TownLedger.get_share(household, coin)
		if CoinMarket.is_for_home(good) and coin == COIN:
			purse -= CoinMarket.get_wanted_coins(city, household) / 2
		units = mini(units, int(floor(float(purse) / price)))
		var coins: int = int(ceil(float(units) * price - 0.0001))
		if units <= 0 or coins > purse or float(coins) > float(units) * most + 0.0001:
			continue
		city.remove_resource(coin, coins, "traded")
		TownLedger.set_share(household, coin, TownLedger.get_share(household, coin) - coins)
		TownLedger.credit(city, household, good, units, "traded")
		settle(trade, coin, coins, good, units)
		CoinMarket.note(city.nation["trader"]["sold"], good, units)

static func get_local_price(city: City, good: String) -> float:
	return 1.0 if good == "food" else TownMarket.get_price(city, good)

# The coin a family would rather be paid in, or pay with, dealing with the trader: the one worth most to
# it, or least, against what the trader reckons it at. "" when there is none they can both use.
static func get_best_coin(trade: TownTrade, household: Household, good: String, selling: bool) -> String:
	var city: City = trade.city
	var town: Dictionary = get_trader_town(city)
	var best: String = ""
	var best_gain: float = 0.0
	for coin: String in [COIN, str(town.get("coin", COIN))]:
		var usable: bool = get_for_families(trade, trade.offers, coin) > 0 if selling else TownLedger.get_share(household, coin) > 0
		if not usable or (ForeignCoin.is_foreign(coin) and ForeignCoin.get_law(city) != ForeignCoin.FREE) or get_ban(city, town, good if selling else coin, coin if selling else good) != "":
			continue
		var gain: float = get_coin_worth(city, household, coin) / get_home_price(city, coin)
		gain = gain * (CommunityLevers.get_after_toll(city) if coin == COIN else 1.0) if selling else 1.0 / maxf(0.0001, gain)
		if gain > best_gain:
			best = coin
			best_gain = gain
	return best

# A coin's worth in food to this family today.
static func get_coin_worth(city: City, household: Household, coin: String = COIN) -> float:
	if ForeignCoin.is_foreign(coin):
		return maxf(0.0001, TownMarket.get_price(city, coin) * ForeignCoin.get_feeling(city, household, coin))
	return maxf(0.0001, NationCoin.get_value(city)) * CoinMarket.feel(NationCoin.get_taste(household) * NationMint.get_faith(city, household), NationCoin.get_purse(household), CoinMarket.get_wanted_coins(city, household))

# The trader's own books after a deal, with a family or the community: what it took and what it gave.
static func settle(trade: TownTrade, took: String, took_amount: int, gave: String, gave_amount: int) -> void:
	var town: Dictionary = get_trader_town(trade.city)
	change_stock(trade.city, town, took, took_amount)
	change_stock(trade.city, town, gave, -gave_amount)
	if ForeignCoin.is_coin(took):
		trade.offers[took] = int(trade.offers.get(took, 0)) + took_amount
	else:
		trade.wants[took] = maxi(0, int(trade.wants.get(took, 0)) - took_amount)
		trade.taken[took] = int(trade.taken.get(took, 0)) + took_amount
	trade.offers[gave] = maxi(0, int(trade.offers.get(gave, 0)) - gave_amount)
	if not ForeignCoin.is_coin(gave):
		trade.sold[gave] = int(trade.sold.get(gave, 0)) + gave_amount
	for goods: Dictionary in [trade.wants, trade.offers]:
		for good: String in goods.keys():
			if int(goods[good]) <= 0:
				goods.erase(good)

# What the community may trade with the trader: a lot of what it wants for coin, coin for a lot of what
# it carries, one money for another with a trader from abroad, and then goods for goods.
static func get_lots(trade: TownTrade) -> Array[Dictionary]:
	var city: City = trade.city
	var town: Dictionary = get_trader_town(city)
	var lots: Array[Dictionary] = []
	var barter: Array[Dictionary] = []
	var coins: Array[String] = [COIN]
	if is_abroad(town):
		coins.append(str(town["coin"]))
		for pair: Array in [[coins[1], COIN], [COIN, coins[1]]]:
			var amount: int = mini(get_step(city, pair[0]), TownLedger.get_community(city, pair[0]))
			var worth: float = float(amount) * get_home_price(city, pair[0]) * EconomyBalance.FOREIGN_TRADER_CHANGE * get_after_crowns(city, town, pair[0], pair[1])
			add_lot(trade, lots, pair[0], amount, pair[1], int(floor(worth / get_home_price(city, pair[1]))))
	for coin: String in coins:
		for give: String in trade.wants:
			var amount: int = mini(int(trade.wants[give]), get_step(city, give))
			add_lot(trade, lots, give, amount, coin, int(floor(float(amount) * trade.get_bid(give) * get_after_changing(city, coin) / get_home_price(city, coin))))
		for wanted: String in trade.offers:
			if not ForeignCoin.is_coin(wanted):
				var units: int = mini(int(trade.offers[wanted]), get_step(city, wanted))
				add_lot(trade, lots, coin, int(ceil(float(units) * trade.get_ask(wanted) / get_home_price(city, coin))), wanted, units)
	for give: String in trade.wants:
		var amount: int = mini(int(trade.wants[give]), get_step(city, give))
		for wanted: String in trade.offers:
			if not ForeignCoin.is_coin(wanted):
				add_lot(trade, barter, give, amount, wanted, int(float(amount) * trade.get_bid(give) / trade.get_ask(wanted)))
	lots.append_array(barter)
	return lots.slice(0, EconomyBalance.FOREIGN_LOTS_SHOWN if is_abroad(town) else EconomyBalance.TRADE_LOTS_SHOWN)

# What is left of foreign coin the community is paid, once the crown has had its part.
static func get_after_changing(city: City, coin: String) -> float:
	return ForeignCoin.get_after_fee(ForeignCoin.get_law(city)) if ForeignCoin.is_foreign(coin) else 1.0

# A lot the community can pay, the trader can meet and the law allows.
static func add_lot(trade: TownTrade, lots: Array[Dictionary], give: String, give_amount: int, wanted: String, amount: int) -> void:
	amount = mini(amount, int(trade.offers.get(wanted, 0)))
	if give_amount > 0 and amount > 0 and TownLedger.get_community(trade.city, give) >= give_amount and get_ban(trade.city, get_trader_town(trade.city), give, wanted) == "":
		lots.append({"give": give, "give_amount": give_amount, "get": wanted, "get_amount": amount})

# --- Words ----------------------------------------------------------------------------------------------

static func name_good(city: City, good: String) -> String:
	if ForeignCoin.is_foreign(good):
		return str(ForeignCoin.get_nation(city, good)["many"])
	return str(city.nation["many"]) if good == COIN else GoodsNeedBucketHelper.get_good_display_name(good).to_lower()

static func name_amount(city: City, good: String, amount: int) -> String:
	if ForeignCoin.is_foreign(good) and amount == 1:
		return "1 %s" % ForeignCoin.get_nation(city, good)["one"]
	return NationCoin.name_amount(city, amount) if good == COIN else "%d %s" % [amount, name_good(city, good)]

static func list_amounts(city: City, goods: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in goods:
		parts.append(name_amount(city, good, int(goods[good])))
	return ", ".join(parts)

static func list_purse(trade: TownTrade) -> String:
	var purse: Dictionary = {COIN: int(trade.offers.get(COIN, 0))}
	for good: String in trade.offers:
		if ForeignCoin.is_foreign(good):
			purse[good] = trade.offers[good]
	return list_amounts(trade.city, purse)

# The player's choices on the Trade page (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option["do"]):
		"accept":
			accept(city, int(option["offer"]))
		"decline":
			decline(city, int(option["offer"]))
		"draft":
			change_draft(city, str(option["part"]), int(option.get("steps", 0)))
		"send":
			send_draft(city)
