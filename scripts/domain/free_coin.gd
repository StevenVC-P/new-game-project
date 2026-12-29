class_name FreeCoin
extends RefCounted

# Money in a town of no nation (owner, 2026-12-29; docs/COINS_AND_NATIONS.md, A town of no nation). It either uses
# coins others strike, whichever it chooses among those it can get, or has its own smiths strike one.
#
# - No coin is there at the start. It comes in the purses of traders, who buy what families have to spare, and with
#   anyone who brings some. Until then families barter, as they always may.
# - One coin is the town's usual one (NationCoin.COIN): prices are told in it, and the community takes and pays it. The
#   others go on passing beside it, each at its own rate (ForeignCoin). Left to themselves, families make the coin
#   they hold most of the usual one; the player may settle on another instead.
# - Using a nation's coin brings none of its laws, but all of its coin's fortunes: when that crown strikes light, so are
#   the coins here. Its own towns still ask its duty.
# - A coin of the town's own is work for a smith, from metal the community holds. It starts with little trust
#   (NationMint), and no one elsewhere takes it for more than its metal.
#
# Kept in City.nation, as a nation's town keeps its own: "free" (true), "id" (NO_CROWN), "coin_of" (whose the usual coin is,
# NO_CROWN for the town's own), "issuer" (that nation, as in "abroad", which the others stay in) and "chosen" (what the
# player settled on: "" to leave it to families, a coin's good, or OWN and a metal). NationCoin.is_on says a town uses
# money; NationCoin.has_crown that it answers to a nation.

const PART: String = "free_coin"
const NO_CROWN: int = -1
const OWN: String = "own:"

static func is_on(city: City) -> bool:
	return bool(city.nation.get("free", false))

# Whether the usual coin is one the town strikes.
static func is_struck_here(city: City) -> bool:
	return is_on(city) and int(city.nation["coin_of"]) == NO_CROWN

# The nation whose coin the town uses, {} for its own.
static func get_issuer(city: City) -> Dictionary:
	return city.nation.get("issuer", {}) if is_on(city) else {}

# Whose laws a known town lives by, where it is the issuer's: its coin isn't foreign here, but its duty still is.
static func is_issuers(town: Dictionary) -> bool:
	return town.has("crown")

# --- Beginning -----------------------------------------------------------------------------------------

# A town no nation holds hears of the coins nearest to it. Any coin already there (settlers', from before this was
# known) is taken for the first of them.
static func begin(city: City, world: WorldMapData, position: Vector2) -> void:
	if world == null or NationCoin.is_on(city) or not WholeWorld.has_part(city, PART):
		return
	var policy: Dictionary = NationPolicy.NEUTRAL.duplicate()
	policy.merge(NationArms.NEUTRAL)
	city.nation = {"free": true, "id": NO_CROWN, "name": city.name, "coin_of": NO_CROWN, "issuer": {}, "chosen": "", "policy": policy, "event": NationPolicy.PEACE, "coming": {}, "month": {}, "value": 0.0, "wanted": 0, "held": 0}
	NationTrade.meet_towns(city, world, position)
	if ForeignCoin.get_nations(city).is_empty():
		city.nation = {}
		return
	take_up(city, ForeignCoin.get_goods(city)[0])
	city.nation["value"] = NationCoin.get_metal_worth(city)
	CoinMarket.read_coin(city, {})

# --- Which coin ----------------------------------------------------------------------------------------

# The good this usual coin would be known by, were it not the usual one.
static func get_current(city: City) -> String:
	return OWN + str(city.nation["metal"]) if is_struck_here(city) else ForeignCoin.PREFIX + str(int(city.nation["coin_of"]))

# Changes the usual coin. What each family and the community hold stays theirs: the old coin passes beside the new
# one, and one of the town's own that it gives up goes for its metal.
static func change(city: City, to: String) -> void:
	if to == get_current(city) or not can_use(city, to):
		return
	var before: String = get_current(city)
	var worth: float = NationCoin.get_metal_worth(city)
	var money: Dictionary = NationCoin.take_money(city)
	if to.begins_with(OWN):
		give_up(city)
		strike_own(city, to.trim_prefix(OWN))
	else:
		take_up(city, to)
	city.nation["value"] = NationCoin.get_metal_worth(city)
	city.nation["offers"] = []
	city.nation["draft"] = {}
	NationCoin.give_money(city, money)
	# Carts bring what was agreed, under the name it goes by now.
	for journey: Dictionary in city.nation.get("journeys", []):
		if journey["get"] == to:
			journey["get"] = NationCoin.COIN
		elif journey["get"] == NationCoin.COIN:
			if ForeignCoin.get_nation(city, before).is_empty():
				journey["get_amount"] = maxi(1, int(float(journey["get_amount"]) * worth / NationCoin.get_metal_worth(city)))
			else:
				journey["get"] = before
	# So do the coins other towns hold, and those on the way from the player's own.
	for town: Dictionary in NationTrade.get_towns(city):
		rename(city, town["stocks"], before, to)
	for cart: Dictionary in city.trade.sisters.get("carts", []):
		rename(city, cart["goods"], before, to)
	CoinMarket.read_coin(city, {})
	city.settlement.record("town_coin_%d" % city.construction.day, "The town's smiths struck %s of its own" % city.nation["many"] if is_struck_here(city) else "The town took to dealing in %s" % city.nation["many"])

# {good: amount}, once the usual coin is `to` and no longer `before`. A coin given up that no one knows is left out.
static func rename(city: City, amounts: Dictionary, before: String, to: String) -> void:
	var old: Variant = amounts.get(NationCoin.COIN)
	var new: Variant = amounts.get(to)
	amounts.erase(NationCoin.COIN)
	amounts.erase(to)
	if new != null:
		amounts[NationCoin.COIN] = new
	if old != null and not ForeignCoin.get_nation(city, before).is_empty():
		amounts[before] = old

static func can_use(city: City, to: String) -> bool:
	return NationCoin.METALS.has(to.trim_prefix(OWN)) if to.begins_with(OWN) else not ForeignCoin.get_nation(city, to).is_empty()

# A neighbour's coin becomes the usual one, and its towns' coin with it.
static func take_up(city: City, good: String) -> void:
	give_up(city)
	var nation: Dictionary = ForeignCoin.get_nation(city, good)
	(city.nation["abroad"] as Array).erase(nation)
	city.nation["issuer"] = nation
	city.nation["coin_of"] = int(nation["id"])
	for part: String in ["metal", "one", "many"]:
		city.nation[part] = nation[part]
	city.nation.erase(NationMint.KEY)
	for town: Dictionary in NationTrade.get_towns(city):
		if str(town.get("coin", "")) == good:
			town.erase("coin")
			town["crown"] = int(nation["id"])
	follow_issuer(city)

# The usual coin goes back among the others.
static func give_up(city: City) -> void:
	var nation: Dictionary = get_issuer(city)
	if nation.is_empty():
		return
	(city.nation["abroad"] as Array).append(nation)
	city.nation["issuer"] = {}
	city.market_prices[nation["good"]] = nation["value"]
	for town: Dictionary in NationTrade.get_towns(city):
		if is_issuers(town):
			town.erase("crown")
			town["coin"] = nation["good"]

static func strike_own(city: City, metal: String) -> void:
	city.nation["coin_of"] = NO_CROWN
	city.nation["metal"] = metal
	for index: int in 2:
		city.nation[["one", "many"][index]] = "%s %s" % [city.name, NationCoin.NAMES[metal][index]]
	city.nation["policy"]["weight"] = "full"
	city.nation["policy"]["mint"] = "steady"
	city.nation[NationMint.KEY] = NationMint.begin(city.nation["policy"])

# How heavy the coins are, and how many are struck, is the issuer's doing. Nothing else of its law holds here.
static func follow_issuer(city: City) -> void:
	for part: String in ["weight", "mint"]:
		city.nation["policy"][part] = get_issuer(city)["policy"][part]

# --- Time ----------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if is_struck_here(city):
		NationMint.advance_month(city)
	else:
		ForeignCoin.advance_nation(city, get_issuer(city))
		follow_issuer(city)

# What was settled on comes in once no trader is in town, whose purse is counted in the old coin.
static func advance_day(city: City) -> void:
	if city.trade.is_trader_here():
		return
	var to: String = str(city.nation["chosen"])
	if to == "" and city.construction.day % Calendar.DAYS_PER_MONTH == 0:
		to = get_families_choice(city)
	if to != "":
		change(city, to)

# The coin families hold most of, by its worth, if it is well ahead of the usual one; "" to leave things as they are.
static func get_families_choice(city: City) -> String:
	var best: String = ""
	var most: float = maxf(1.0, get_held_worth(city, NationCoin.COIN) * EconomyBalance.FREE_COIN_LEAD)
	for good: String in ForeignCoin.get_goods(city):
		var worth: float = get_held_worth(city, good)
		if worth > most:
			best = good
			most = worth
	return best

static func get_held_worth(city: City, good: String) -> float:
	var held: int = 0
	for household: Household in city.households:
		held += TownLedger.get_share(household, good)
	return float(held) * (NationCoin.get_value(city) if good == NationCoin.COIN else TownMarket.get_price(city, good))

# --- A coin of its own ---------------------------------------------------------------------------------

# The family that strikes it: one with a toolmaker's shop at work. null where there is none.
static func get_smith(city: City) -> Household:
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and BuildingTiers.get_base_type(holding.type) == Building.BUILDING_TOOLMAKER and holding.can_produce():
			return household
	return null

# The smith keeps a part of what it strikes; the rest is the community's.
static func pay_smith(city: City, coins: int) -> void:
	var smith: Household = get_smith(city)
	var part: int = int(float(coins) * EconomyBalance.FREE_COIN_SMITH_PART)
	if smith != null and part > 0:
		TownLedger.set_share(smith, NationCoin.COIN, NationCoin.get_purse(smith) + part)

# --- The player's choice --------------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	var part: String = str(option["part"])
	var value: String = str(option["value"])
	if part == "coin" and (value == "" or value == get_current(city) or can_use(city, value)):
		city.nation["chosen"] = value
	elif part in ["weight", "mint"] and is_struck_here(city) and (OwnNation.LAWS[part] as Array).has(value):
		city.nation["policy"][part] = value

static func get_card(city: City) -> Dictionary:
	var chosen: String = str(city.nation["chosen"])
	var current: String = get_current(city)
	var held: int = int(city.resources.get(NationCoin.COIN, 0))
	var lines: Array = ["No crown holds this land, so the town may use any coin it can get, or strike its own."]
	if held > 0:
		lines.append("%s are worth %s food each." % [city.nation["many"], String.num(NationCoin.get_value(city), 2)])
		lines.append("Families hold %d and want %d; the community holds %d." % [int(city.nation["held"]), int(city.nation["wanted"]), TownLedger.get_community(city, NationCoin.COIN)])
	elif is_struck_here(city):
		lines.append("None of the town's own coin is about yet.")
	else:
		lines.append("There are no %s here yet. Traders bring coin when they buy what families can spare." % city.nation["many"])
	if chosen != "" and chosen != current:
		lines.append("The change comes when the trader has left.")
	var buttons: Array = [make_button("Leave it to families", "coin", "", chosen == "")]
	if not is_struck_here(city):
		buttons.append(make_button("Use %s" % city.nation["many"], "coin", current, chosen == current))
	for nation: Dictionary in ForeignCoin.get_nations(city):
		buttons.append(make_button("Use %s" % nation["many"], "coin", nation["good"], chosen == nation["good"]))
	# Striking is offered in the metals the town has, and the one it strikes.
	for metal: String in NationCoin.METALS:
		if TownLedger.get_community(city, metal) > 0 or current == OWN + metal or chosen == OWN + metal:
			buttons.append(make_button("Strike our own, in %s" % metal, "coin", OWN + metal, chosen == OWN + metal))
	var muted: Array = ["Other coins still pass beside it, each at its own rate." + ("" if is_struck_here(city) else " A nation's coin brings none of its laws, but if that crown strikes light coin, yours is light too.")]
	muted.append("A coin of your own takes a toolmaker, metal from the community, and years to be trusted. Elsewhere it goes for its metal." if get_smith(city) != null else "To strike your own, the town needs a family with a toolmaker's shop.")
	return {"kind": "card", "title": "The town's coin", "tag": str(city.nation["many"]), "lines": lines, "buttons": buttons, "columns": 1, "muted": muted}

# How the town's own coin is struck: beside NationMint's card.
static func get_striking_card(city: City) -> Dictionary:
	var policy: Dictionary = city.nation["policy"]
	var buttons: Array = []
	for weight: String in OwnNation.LAWS["weight"]:
		buttons.append(make_button({"full": "Full weight", "light": "Light"}[weight], "weight", weight, policy["weight"] == weight))
	for mint: String in OwnNation.LAWS["mint"]:
		buttons.append(make_button({"scarce": "Strike little", "steady": "Strike steadily", "plentiful": "Strike much"}[mint], "mint", mint, policy["mint"] == mint))
	var smith: Household = get_smith(city)
	return {"kind": "card", "title": "Striking the coin", "lines": ["%s strikes it, and keeps %d coins in every 100." % [city.get_household_label(smith.id), roundi(EconomyBalance.FREE_COIN_SMITH_PART * 100.0)] if smith != null else "No family has a toolmaker's shop at work, so none is struck."], "buttons": buttons, "columns": 2}

static func make_button(text: String, part: String, value: String, active: bool) -> Dictionary:
	return {"text": text, "toggle": true, "active": active, "action": {"action": "community_lever", "do": "money", "part": part, "value": value}}
