class_name TownOrders
extends RefCounted

# The town's order (docs/TOWN_TRADES_PROPOSAL.md, T1). The community promises to buy so much of one good each month,
# for a year or two, and pays in food or in the nation's coin.
#
# - It promises the sale and never the price: it pays what the market pays that day (the player sets no price).
# - Families read it as a sure customer. It draws them to the trade while the order is short, stands against "others
#   already make it", and is a reason to look at their work again: a price alone never was one. It asks for no one
#   in particular, and it fades as the family's hunger nears or the town's food runs thin.
# - Workshops and second crafts make more of the good while it stands (ProductLines.get_target).
# - The community's share of what they make counts first, and is paid for; then it buys what they can spare. Both as
#   far as the community can pay: goods it can't pay for cost trust.
# - Called off early it costs the trust of all who sold to it, and most of those who live by it. Run out, it costs
#   nothing, and those families look at their work again.
#
# Kept in City.town_orders, so it is saved: "on", "draft" and "order" ({"good", "amount" (a month), "pays", "start",
# "until", "bought", "paid", "last" (bought last month), "unpaid" (last month), "given" (this month's share, {id: units}),
# "sellers" ({id: units})}), "news".

const META: String = "town_orders"
const FOOD: String = "food"
const TERMS: Array[int] = [360, 720]
const REASON: String = "town_order"

static func is_on(city: City) -> bool:
	return city != null and TownCompact.is_set(city) and (bool(city.town_orders.get("on", false)) or city.has_meta(META))

static func turn_on(city: City) -> void:
	city.town_orders["on"] = true

static func get_order(city: City) -> Dictionary:
	return city.town_orders.get("order", {})

static func is_ordered(city: City, good: String) -> bool:
	return str(get_order(city).get("good", "")) == good and good != "" and is_on(city)

# --- What can be ordered ---------------------------------------------------------------------------

static func makes(trade: String, good: String) -> bool:
	return good != "" and (str((EconomyBalance.PRODUCTION.get(trade, {}) as Dictionary).get("output", "")) == good or KeptCatch.KEPT_OF.get(trade, "") == good or ProductLines.get_recipes(trade).any(func(r: Dictionary) -> bool: return r["good"] == good))

# Whether a family of this trade could work to an order here: with the product lines off, only its own good.
static func is_maker(city: City, trade: String, good: String) -> bool:
	return makes(trade, good) if ProductLines.is_on(city) else good != "" and str((EconomyBalance.PRODUCTION.get(trade, {}) as Dictionary).get("output", "")) == good

# Every good but food that a trade families may take up here, or a craft at home, can make. In name order.
static func get_goods(city: City) -> Array[String]:
	var found: Dictionary = {}
	for trade: String in FamilyInitiative.get_occupations(city):
		found[FamilyInitiative.get_activity(trade)] = true
		if ProductLines.is_on(city):
			found[KeptCatch.get_good(city, trade)] = true
			for recipe: Dictionary in ProductLines.get_recipes(trade):
				if not bool(recipe.get("food", false)) and ProductLines.has_land(city, recipe):
					found[str(recipe["good"])] = true
	if SecondCraft.is_on(city):
		for good: String in SecondCraft.get_crafts():
			found[good] = true
	found.erase("")
	found.erase(FOOD)
	var goods: Array[String] = []
	goods.assign(found.keys())
	goods.sort_custom(func(a: String, b: String) -> bool: return GoodsNeedBucketHelper.get_good_display_name(a) < GoodsNeedBucketHelper.get_good_display_name(b))
	return goods

# --- Paying ----------------------------------------------------------------------------------------

static func can_pay_in_coin(city: City) -> bool:
	return NationCoin.is_on(city)

# What the community may spend: its coin, or its food beyond a month of the town's eating.
static func get_purse(city: City, pays: String) -> int:
	if pays != FOOD:
		return TownLedger.get_community(city, NationCoin.COIN)
	var kept: int = city.get_food_consumption_for_population(city.get_total_population()) * EconomyBalance.ORDER_FOOD_LEFT_DAYS
	return maxi(0, mini(TownLedger.get_community(city, FOOD), int(city.resources.get(FOOD, 0)) - kept))

# One unit's price now, in what the order pays.
static func get_price(city: City, good: String, pays: String) -> float:
	return maxf(0.0001, TownMarket.get_price(city, good) / (1.0 if pays == FOOD else maxf(0.0001, NationCoin.get_value(city))))

static func get_month_cost(city: City, order: Dictionary) -> int:
	return int(ceil(float(order["amount"]) * get_price(city, str(order["good"]), str(order["pays"])) - 0.0001))

# --- The player's choices ----------------------------------------------------------------------------

static func get_draft(city: City) -> Dictionary:
	var goods: Array[String] = get_goods(city)
	var draft: Dictionary = {"good": "", "amount": EconomyBalance.ORDER_AMOUNTS[0], "pays": FOOD, "term": TERMS[0]}
	draft.merge(city.town_orders.get("draft", {}), true)
	if not goods.has(str(draft["good"])):
		draft["good"] = goods[0] if not goods.is_empty() else ""
	if str(draft["pays"]) != FOOD and not can_pay_in_coin(city):
		draft["pays"] = FOOD
	return draft

static func change_draft(city: City, part: String, steps: int) -> void:
	var draft: Dictionary = get_draft(city)
	var choices: Array = []
	match part:
		"good":
			choices = get_goods(city)
		"amount":
			choices = EconomyBalance.ORDER_AMOUNTS
		"term":
			choices = TERMS
		"pays":
			choices = [FOOD, NationCoin.COIN] if can_pay_in_coin(city) else [FOOD]
	if choices.is_empty():
		return
	draft[part] = choices[posmod(choices.find(draft[part]) + steps, choices.size())]
	city.town_orders["draft"] = draft

static func place(city: City) -> bool:
	var draft: Dictionary = get_draft(city)
	if not is_on(city) or not get_order(city).is_empty() or str(draft["good"]) == "":
		return false
	city.town_orders["order"] = {"good": str(draft["good"]), "amount": int(draft["amount"]), "pays": str(draft["pays"]), "start": city.construction.day, "until": city.construction.day + int(draft["term"]), "bought": 0, "paid": 0, "last": 0, "unpaid": 0, "given": {}, "sellers": {}}
	city.town_orders["news"] = ""
	return true

# Called off before its time: a broken word.
static func call_off(city: City) -> bool:
	var order: Dictionary = get_order(city)
	if order.is_empty():
		return false
	var good: String = str(order["good"])
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var lives_by_it: bool = holding != null and is_maker(city, BuildingTiers.get_base_type(holding.type), good) and (order["sellers"] as Dictionary).has(str(household.id))
		if lives_by_it or (order["sellers"] as Dictionary).has(str(household.id)):
			city.social.adjust_trust(household, -(EconomyBalance.ORDER_BROKEN_MAKER if lives_by_it else EconomyBalance.ORDER_BROKEN_SELLER), "the town broke its order")
	end(city, "The town called off its order for %s. Those who sold to it trust its word less." % name_good(good))
	return true

static func end(city: City, news: String) -> void:
	city.town_orders.erase("order")
	city.town_orders["news"] = news

# {"do": "draft", "part", "steps"}, {"do": "place"} or {"do": "call_off"} (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"draft":
			change_draft(city, str(option["part"]), int(option["steps"]))
		"place":
			place(city)
		"call_off":
			call_off(city)

# --- The month --------------------------------------------------------------------------------------

# After the market day: the community buys what families still have to spare, up to its order and its purse.
static func advance_month(city: City) -> void:
	if not is_on(city) or get_order(city).is_empty():
		return
	var order: Dictionary = get_order(city)
	var good: String = str(order["good"])
	var pays: String = str(order["pays"])
	if pays != FOOD and not can_pay_in_coin(city):
		pays = FOOD
		order["pays"] = pays
	var amount: int = int(order["amount"])
	var price: float = get_price(city, good, pays)
	var ids: Array[int] = CommunityLevers.get_ids(city)
	# The community's share of what they made this month is a delivery too, and paid for first.
	var given: Dictionary = {}
	for id: int in ids:
		var units: int = int((order["given"] as Dictionary).get(str(id), 0))
		if units > 0:
			given[id] = units
	order["given"] = {}
	var from_share: int = buy(city, order, given, mini(amount, CommunityLevers.count(given)), price, false)
	var spare: Dictionary = {}
	for household: Household in city.households:
		var units: int = int((CoinMarket.get_offers(city, household) if NationCoin.is_on(city) else TownMarket.get_offers(city, household)).get(good, 0))
		if units > 0:
			spare[household.id] = units
	var from_spare: int = buy(city, order, spare, mini(amount - mini(amount, CommunityLevers.count(given)), CommunityLevers.count(spare)), price, true)
	order["last"] = from_share + from_spare
	order["unpaid"] = mini(amount, CommunityLevers.count(given) + CommunityLevers.count(spare)) - int(order["last"])
	if int(order["unpaid"]) > 0:
		for id: int in ids:
			if given.has(id) or spare.has(id):
				city.social.adjust_trust(city.get_household_by_id(id), -EconomyBalance.ORDER_UNPAID, "the town could not pay for what it ordered")
	if city.construction.day >= int(order["until"]):
		end(city, "The town's order for %s has run its term: %s for %s." % [name_good(good), name_amount(city, good, int(order["bought"])), name_amount(city, pays, int(order["paid"]))])

# The community pays for `wanted` of what families bring ({id: units}), as far as its purse goes, each by what it
# brought; `takes`: the goods are still theirs, and pass to the community now. Returns the units paid for.
static func buy(city: City, order: Dictionary, brought: Dictionary, wanted: int, price: float, takes: bool) -> int:
	var good: String = str(order["good"])
	var pays: String = str(order["pays"])
	var purse: int = get_purse(city, pays)
	var units: int = mini(wanted, int(floor(float(purse) / price)))
	if units <= 0:
		return 0
	var ids: Array[int] = CommunityLevers.get_ids(city)
	var sold: Dictionary = TownMarket.allocate_ids(brought, CommunityLevers.count(brought), units, ids)
	var weights: Dictionary = {}
	for id: int in sold:
		if int(sold[id]) > 0:
			weights[id] = float(sold[id])
	var cost: int = mini(purse, int(ceil(float(units) * price - 0.0001)))
	var paid: Dictionary = TownMarket.split_ids(cost, weights, ids)
	for id: int in weights:
		var household: Household = city.get_household_by_id(id)
		if takes:
			TownLedger.set_share(household, good, TownLedger.get_share(household, good) - int(sold[id]))
		TownLedger.set_share(household, pays, TownLedger.get_share(household, pays) + int(paid.get(id, 0)))
		household.market_sales += int(sold[id])
		order["sellers"][str(id)] = int((order["sellers"] as Dictionary).get(str(id), 0)) + int(sold[id])
	order["bought"] = int(order["bought"]) + units
	order["paid"] = int(order["paid"]) + cost
	return units

# The community's share of a family's day's work (TownCompact.deliver_output).
static func note_share(city: City, household: Household, good: String, units: int) -> void:
	if units > 0 and is_ordered(city, good):
		var given: Dictionary = get_order(city)["given"]
		given[str(household.id)] = int(given.get(str(household.id), 0)) + units

# --- What families make of it ------------------------------------------------------------------------

# How far the order still wants makers, 0 to 1: what it went short of last month, as far as the community can pay
# for the next, and while the town's own food is safe.
static func get_pull(city: City, for_maker: bool) -> float:
	var order: Dictionary = get_order(city)
	if order.is_empty() or not is_on(city):
		return 0.0
	var short: float = 1.0 if for_maker else 1.0 - float(order["last"]) / float(order["amount"])
	var pays: float = clampf(float(get_purse(city, str(order["pays"]))) / maxf(1.0, float(get_month_cost(city, order))), 0.0, 1.0)
	return clampf(short, 0.0, 1.0) * pays * (1.0 - FamilyInitiative.get_food_insecurity(city))

# In a family's choice of work (FamilyInitiative.get_work_desire). `comfort` falls to 0 as its hunger nears.
static func add_term(city: City, occupation: String, own: Building, comfort: float, terms: Array) -> void:
	var good: String = str(get_order(city).get("good", ""))
	if comfort <= 0.0 or not is_ordered(city, good) or not is_maker(city, occupation, good):
		return
	var weight: float = EconomyBalance.ORDER_WEIGHT * comfort * get_pull(city, own != null and BuildingTiers.get_base_type(own.type) == occupation)
	if weight >= 0.05:
		FamilyInitiative.add(terms, weight, "the town has promised to buy " + name_good(good))

# In what a workshop turns into (LineSpecialties.choose).
static func add_specialty_term(city: City, goods: Array, terms: Array) -> void:
	var good: String = str(get_order(city).get("good", ""))
	if is_ordered(city, good) and goods.has(good) and get_pull(city, false) > 0.0:
		FamilyInitiative.add(terms, EconomyBalance.ORDER_WEIGHT * get_pull(city, false), "the town has promised to buy " + name_good(good))

# How much of "the town has enough of that" still counts, for a family weighing work and a maker pacing itself.
static func get_enough_part(city: City, occupation: String, own: Building) -> float:
	var good: String = str(get_order(city).get("good", ""))
	return 1.0 - get_pull(city, own != null and BuildingTiers.get_base_type(own.type) == occupation) if is_ordered(city, good) and is_maker(city, occupation, good) else 1.0

# A reason to look at its work again (OccupationReview): the order goes short, and the family is at other work.
static func calls_for(city: City, holding: Building) -> bool:
	var good: String = str(get_order(city).get("good", ""))
	return is_ordered(city, good) and holding != null and not is_maker(city, BuildingTiers.get_base_type(holding.type), good) and get_pull(city, false) >= EconomyBalance.ORDER_CALLS_FROM

# What the order adds to what the town wants in store (ProductLines.get_target): the months ahead, over what it has
# already bought and still holds.
static func get_wanted(city: City, good: String) -> float:
	if not is_ordered(city, good):
		return 0.0
	var order: Dictionary = get_order(city)
	return float(order["amount"]) * EconomyBalance.ORDER_MONTHS_AHEAD + float(mini(int(order["bought"]), TownLedger.get_community(city, good)))

# --- How a trade stands here --------------------------------------------------------------------------

# Read from the town as it is; it opens nothing and closes nothing.
static func describe_standing(city: City, good: String) -> String:
	var full: int = 0
	var home: int = 0
	var known: bool = false
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and is_maker(city, BuildingTiers.get_base_type(holding.type), good) and (not ProductLines.is_on(city) or ProductLines.get_craft(city, household.id, good) > 0.0 or ProductLines.get_own_good(BuildingTiers.get_base_type(holding.type)) == good):
			full += 1
		elif household.secondary_activity == SecondCraft.PREFIX + good:
			home += 1
		known = known or household.proficiency.keys().any(func(trade: String) -> bool: return makes(trade, good) and float(household.proficiency[trade]) >= HouseholdEconomy.FORGOTTEN_BELOW)
	if full >= 2:
		return "Specialized: %d families live by it." % full
	if full == 1:
		return "Established: one family lives by it."
	if home > 0:
		return "A home craft: %d famil%s in spare hours." % [home, "y makes it" if home == 1 else "ies make it"]
	return "Known: someone here has the skill, and no one works at it." if known else "Unknown: no one here has the skill."

# --- For the player ----------------------------------------------------------------------------------

static func name_good(good: String) -> String:
	return GoodsNeedBucketHelper.get_good_display_name(good).to_lower()

static func name_amount(city: City, good: String, amount: int) -> String:
	return NationCoin.name_amount(city, amount) if good == NationCoin.COIN else "%d %s" % [amount, name_good(good)]

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	return [{"kind": "heading", "text": "The town's order"}, get_draft_card(city) if get_order(city).is_empty() else get_order_card(city)]

static func button(text: String, part: String, steps: int) -> Dictionary:
	return {"text": text, "action": {"action": "town_order", "do": "draft", "part": part, "steps": steps}}

static func stepper(label: String, value: String, part: String, choice: bool = false) -> Dictionary:
	return {"label": label, "value": value, "choice": choice, "less": button("", part, -1)["action"], "more": button("", part, 1)["action"]}

static func get_draft_card(city: City) -> Dictionary:
	var draft: Dictionary = get_draft(city)
	var good: String = str(draft["good"])
	if good == "":
		return {"kind": "card", "title": "Nothing to order", "lines": ["No one here could make anything but food."]}
	var pays: String = str(draft["pays"])
	var month: int = get_month_cost(city, draft)
	var months: int = int(draft["term"]) / Calendar.DAYS_PER_MONTH
	var lines: Array = [
		"%d a month for %d months, paid in %s at the market's price." % [int(draft["amount"]), months, "food" if pays == FOOD else "coin"],
		"At today's price: %s a month, %s in all." % [name_amount(city, pays, month), name_amount(city, pays, month * months)],
		"The community can spend %s now." % name_amount(city, pays, get_purse(city, pays)),
		describe_standing(city, good),
	]
	var muted: Array = ["Families choose for themselves whether to work to it. Hands that go to it leave other work. Calling it off early costs trust."]
	if str(city.town_orders.get("news", "")) != "":
		muted.append(str(city.town_orders["news"]))
	var steppers: Array = [stepper("Good", name_good(good), "good", true), stepper("A month", str(int(draft["amount"])), "amount"), stepper("For", "1 year" if int(draft["term"]) == TERMS[0] else "2 years", "term", true)]
	if can_pay_in_coin(city):
		steppers.append(stepper("Paid in", "food" if pays == FOOD else "coin", "pays", true))
	return {"kind": "card", "title": "Ask for something to be made", "lines": ["The town promises to buy a good every month, so that a family can risk making it."] + lines, "muted": muted, "steppers": steppers, "buttons": [{"text": "Place the order", "action": {"action": "town_order", "do": "place"}}]}

static func get_order_card(city: City) -> Dictionary:
	var order: Dictionary = get_order(city)
	var good: String = str(order["good"])
	var pays: String = str(order["pays"])
	var lines: Array = [
		"%d a month, for %d more days." % [int(order["amount"]), maxi(0, int(order["until"]) - city.construction.day)],
		"Last month %d were bought. So far: %s for %s." % [int(order["last"]), name_amount(city, good, int(order["bought"])), name_amount(city, pays, int(order["paid"]))],
		"Next month may cost %s; the community can spend %s." % [name_amount(city, pays, get_month_cost(city, order)), name_amount(city, pays, get_purse(city, pays))],
		describe_standing(city, good),
	]
	if int(order["unpaid"]) > 0:
		lines.append("%d brought last month went unpaid, and the families hold it against the town." % int(order["unpaid"]))
	return {"kind": "card", "title": "The town buys " + name_good(good), "lines": lines, "muted": ["Calling it off costs the trust of everyone who has sold to it, most of all those who live by it."], "buttons": [{"text": "Call it off", "action": {"action": "town_order", "do": "call_off"}}]}
