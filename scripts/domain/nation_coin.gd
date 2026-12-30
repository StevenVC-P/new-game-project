class_name NationCoin
extends RefCounted

# Each nation's coin, and what belonging to a nation means for a town (owner, 2026-12-23;
# docs/COINS_AND_NATIONS.md). Every kingdom strikes one coin, of one metal. A town on a kingdom's land
# belongs to it and uses its coin; a town on land no kingdom holds uses what coins it can get (FreeCoin).
# The player decides for the town, never for the nation, which sets its own policies (NationPolicy).
#
# City.nation is empty for a town that uses no money (those from before this play and save as they did), else
# plain values: "id", "name", "metal", "one" and "many" (the coin's name), "value" (a coin's
# worth in food at the last market day), "wanted" and "held" (coins), and "month" (how deals were paid).
#
# Coin is a good like any other: City.resources["coin"] is all of it in town, each family's purse is its
# share (TownLedger), and the rest is the community's. What a coin is worth starts from its metal and
# moves with the town's want of coin against the coin there is, as every price does (CoinMarket).

const COIN: String = "coin"
const METALS: Array[String] = ["copper", "bronze", "tin", "iron", "steel"]
const NAMES: Dictionary = {
	"copper": ["penny", "pennies"], "bronze": ["mark", "marks"], "tin": ["bit", "bits"],
	"iron": ["groat", "groats"], "steel": ["crown", "crowns"],
}

# Whether the town uses money.
static func is_on(city: City) -> bool:
	return not city.nation.is_empty()

# Whether it answers to a nation, the player's own among them.
static func has_crown(city: City) -> bool:
	return is_on(city) and not FreeCoin.is_on(city)

# The metal a kingdom strikes: its own by the world and its place in it, so neighbours differ and the
# same world always gives the same coins.
static func get_metal(world_seed: int, kingdom_id: int) -> String:
	return METALS[posmod(hash([world_seed, "coin"]) + kingdom_id, METALS.size())]

static func describe(world_seed: int, kingdom: WorldMapData.Kingdom) -> Dictionary:
	# A nation of the player's own strikes the metal it chose.
	var metal: String = kingdom.key.trim_prefix(OwnNation.KEY) if OwnNation.is_own(kingdom) else get_metal(world_seed, kingdom.id)
	return {"id": kingdom.id, "name": kingdom.name, "metal": metal, "one": "%s %s" % [metal, NAMES[metal][0]], "many": "%s %s" % [metal, NAMES[metal][1]]}

# What founding on a site means for coin, for the founding window.
static func describe_site(world_seed: int, kingdom: WorldMapData.Kingdom) -> Array[String]:
	if kingdom == null:
		return ["No nation: any coin that comes, or its own"]
	var nation: Dictionary = describe(world_seed, kingdom)
	return ["%s land: uses %s" % [kingdom.name, nation["many"]], NationPolicy.describe_nation(nation)]

# The town joins the nation that holds its land: its founders bring purses, and the community a chest.
static func join(city: City, world_seed: int, kingdom: WorldMapData.Kingdom) -> void:
	if kingdom == null or is_on(city):
		return
	city.nation = describe(world_seed, kingdom)
	NationPolicy.adopt(city)
	city.nation["value"] = get_metal_worth(city)
	city.nation["month"] = {}
	for household: Household in city.households:
		give_purse(city, household)
	city.add_resource(COIN, to_coins(city, EconomyBalance.COIN_CHEST_PER_FAMILY * float(city.households.size())), "brought")
	CoinMarket.read_coin(city, {})

# The land changed hands (TownFront): the town is another nation's, with its coin, laws and neighbours. What
# carts were bringing is counted in first. Each family keeps the money it had: the old nation's is foreign now,
# the new one's is its own, and any that no one here knows is changed for its metal.
static func change_nation(city: City, world: WorldMapData, kingdom: WorldMapData.Kingdom, position: Vector2) -> void:
	if not is_on(city):
		join(city, world.world_seed, kingdom)
		NationTrade.meet_towns(city, world, position)
		if OwnNation.is_own(kingdom):
			OwnNation.take_office(city, {})
		return
	var laws: Dictionary = NationPolicy.get_policy(city)
	var old: int = int(city.nation["id"])
	for journey: Dictionary in city.nation.get("journeys", []):
		city.add_resource(journey["get"], int(journey["get_amount"]), "traded")
	var serving: Array = city.nation.get("serving", [])
	var money: Dictionary = take_money(city)
	var debts: Dictionary = TownCredit.get_kept(city.nation)
	city.nation = describe(world.world_seed, kingdom)
	city.nation.merge(debts)
	NationPolicy.adopt(city)
	if OwnNation.is_own(kingdom):
		OwnNation.take_office(city, laws)
	city.nation["value"] = get_metal_worth(city)
	city.nation["month"] = {}
	NationTrade.meet_towns(city, world, position)
	if not serving.is_empty():
		city.nation["serving"] = serving
	# A new nation strikes its old crown's coin again.
	give_money(city, money, old if OwnNation.is_own(kingdom) else UNKNOWN)
	CoinMarket.read_coin(city, {})

# --- When the town's usual coin changes ---------------------------------------------------------------

const UNKNOWN: int = -2

# Whose coin the town's usual one is: its nation's, or in a town of no nation the one it uses (FreeCoin).
static func get_coin_id(city: City) -> int:
	return int(city.nation.get("coin_of", city.nation["id"]))

# All the money in town, taken up to be given back once the usual coin is another:
# {the coin's good: {"id" of its nation, "worth", "held", "shares"}}.
static func take_money(city: City) -> Dictionary:
	var money: Dictionary = {COIN: {"id": get_coin_id(city), "worth": get_metal_worth(city)}}
	for nation: Dictionary in ForeignCoin.get_nations(city):
		money[nation["good"]] = {"id": int(nation["id"]), "worth": ForeignCoin.get_metal_worth(nation)}
	for good: String in money:
		var shares: Dictionary = {}
		for household: Household in city.households:
			shares[household.id] = TownLedger.get_share(household, good)
			TownLedger.set_share(household, good, 0)
		money[good]["shares"] = shares
		money[good]["held"] = int(city.resources.get(good, 0))
		city.resources[good] = 0
		city.market_prices.erase(good)
	return money

# Each coin back to whoever held it, under the name it goes by here now. Money no one here knows is changed for its
# metal, and so is that of the nation `restruck`.
static func give_money(city: City, money: Dictionary, restruck: int = UNKNOWN) -> void:
	for good: String in money:
		var purse: Dictionary = money[good]
		var now: String = get_name_here(city, int(purse["id"]))
		var rate: float = 1.0
		if now == "" or (now != COIN and int(purse["id"]) == restruck):
			now = COIN
			rate = float(purse["worth"]) / get_metal_worth(city)
		var given: int = 0
		for household: Household in city.households:
			var coins: int = int(float(purse["shares"][household.id]) * rate)
			TownLedger.set_share(household, now, TownLedger.get_share(household, now) + coins)
			given += coins
		city.resources[now] = int(city.resources.get(now, 0)) + maxi(given, int(float(purse["held"]) * rate))
	for nation: Dictionary in ForeignCoin.get_nations(city):
		city.market_prices[nation["good"]] = nation["value"]

# The good a nation's coin is in this town, "" where no one knows it.
static func get_name_here(city: City, id: int) -> String:
	if id < 0:
		return ""
	if id == get_coin_id(city):
		return COIN
	var good: String = ForeignCoin.PREFIX + str(id)
	return "" if ForeignCoin.get_nation(city, good).is_empty() else good

# What someone's goods are once carried from one of the player's towns to another: {"good", "amount"}. A coin keeps its
# maker's name, and one no one knows there goes for its metal. A town that uses no money has no use for any.
static func carry(from: City, to: City, good: String, amount: int) -> Dictionary:
	if not ForeignCoin.is_coin(good):
		return {"good": good, "amount": amount}
	if not is_on(from) or not is_on(to):
		return {"good": COIN, "amount": 0}
	var issuer: Dictionary = ForeignCoin.get_nation(from, good)
	if good != COIN and issuer.is_empty():
		return {"good": COIN, "amount": 0}
	var now: String = get_name_here(to, get_coin_id(from) if good == COIN else int(issuer["id"]))
	if now != "":
		return {"good": now, "amount": amount}
	return {"good": COIN, "amount": int(float(amount) * (get_metal_worth(from) if good == COIN else ForeignCoin.get_metal_worth(issuer)) / get_metal_worth(to))}

# What a coin's metal is worth, in food: where its value starts before supply and demand.
static func get_metal_worth(city: City) -> float:
	# The player's own coin passes at home for more than its metal while it is trusted (NationMint).
	return get_worth_of(str(city.nation["metal"]), NationMint.get_passing_weight(city) if NationMint.is_ours(city) else NationPolicy.get_weight(city))

static func get_worth_of(metal: String, weight: float) -> float:
	return TownCompact.get_value(metal) / TownCompact.get_value("food") / float(EconomyBalance.COINS_PER_METAL) * weight

# What a coin buys in food, as of the last market day.
static func get_value(city: City) -> float:
	return float(city.nation.get("value", 0.0))

# How many coins of this metal carry a worth in food.
static func to_coins(city: City, worth: float) -> int:
	return maxi(1, int(round(worth / get_metal_worth(city))))

static func get_purse(household: Household) -> int:
	return TownLedger.get_share(household, COIN)

static func name_amount(city: City, coins: int) -> String:
	return "%s %s" % [TownLenses.thousands(coins), str(city.nation["one"] if coins == 1 else city.nation["many"])]

# --- Purses come and go with families --------------------------------------------------------------

# How warmly a family takes to coin: above 1 it likes to hold it, below 1 it would rather have goods.
static func get_taste(household: Household) -> float:
	var likes: int = HouseholdCharacter.get_strength(household, "coin_minded") + HouseholdCharacter.get_strength(household, "hard_money")
	var doubts: int = HouseholdCharacter.get_strength(household, "old_ways")
	return maxf(EconomyBalance.COIN_TASTE_MIN, 1.0 + EconomyBalance.COIN_TASTE_PER_POINT * float(likes - doubts))

# The worth, in food, of the coin a family likes to keep by it before this month's buying.
static func get_purse_worth(household: Household) -> float:
	return float(household.total_population) * EconomyBalance.COIN_PURSE_PER_PERSON * get_taste(household)

# In a town of no nation nobody brings one: coin comes with those who trade (FreeCoin).
static func give_purse(city: City, household: Household) -> void:
	if has_crown(city):
		TownLedger.credit(city, household, COIN, to_coins(city, get_purse_worth(household)), "brought")

# A family that moves away takes its purse; one that dies out leaves it to the community, as its goods.
static func take_purse_away(city: City, household: Household) -> void:
	ForeignCoin.take_away(city, household)
	var purse: int = get_purse(household)
	if purse > 0:
		city.remove_resource(COIN, purse, "taken_away")
		TownLedger.set_share(household, COIN, 0)

# A new family sets up with part of its parents' purse.
static func give_dowry(parent: Household, child: Household) -> void:
	var dowry: int = int(float(get_purse(parent)) * EconomyBalance.COIN_DOWRY_SHARE)
	if dowry > 0:
		TownLedger.set_share(parent, COIN, get_purse(parent) - dowry)
		TownLedger.set_share(child, COIN, get_purse(child) + dowry)
