class_name TownStalls
extends RefCounted

# Whose market is it? (docs/LAWS.md, The market place; numbers in EconomyBalance, The market place.) What a market town
# of a thousand asks that no village does: its stalls are worth a stranger's journey now, and the player settles who may
# sell from them.
#
# - its own people only: nothing comes in and nothing goes out. The crafts have the town to themselves, and the town has
#   to make everything it needs.
# - all comers: carts come every month with what is dear here, and go home with what is cheap. What the town lacks it
#   gets, what it makes too much of it sells, and its crafts must do as well as other people's. Some who come stay.
# - all comers, for a tenth: fewer come, and a tenth of every load is left in the chest.
# - one great fair a year, after the harvest: a season's carts at once. People love it, and fever comes with crowds.
#
# What is dear and what is cheap is told against the town's other prices: where bread, wood and stone all lie in heaps,
# it is still the pots nobody makes that carts are welcome for. A cart goes home with as much as it brought, so nothing
# comes from nowhere. A town that lacks nothing sells what it has too much of for fine things no one here makes, salt and
# spice and silk, which the worldly love and the austere can't abide; and what was sold isn't there in a bad year.
# Strangers bring fever with them, and no one drives a cart through a war. The country round can only fill so many carts:
# they matter to a town of thousands and are lost in a city of a hundred thousand, which is then asked where its bread
# comes from (CityBread). Prices stay the town's own (QuarterLife.deal).
# On City.quarters["stalls"]: {"way", "since" (day), "last" ({"came", "went": goods by name, "worth", "chest"}: the last
# market), "fine" (how much of strangers' fine things homes are used to, 0 to 1)}.

const OWN: String = "own"
const OPEN: String = "open"
const TENTH: String = "tenth"
const FAIR: String = "fair"

const WAYS: Dictionary = {
	"own": {"name": "Only the town's own people sell here", "carts": 0.0, "does": {},
		"means": "No stranger undercuts the town's crafts. What it can't make it goes without, and what it makes too much of it can't sell.",
		"felt": {"insular": 0.4, "keepers_of_craft": 0.4, "clannish": 0.3, "self_reliant": 0.3, "cosmopolitan": -0.4, "road": -0.4, "coin_minded": -0.2}},
	"open": {"name": "Anyone may sell here", "carts": 1.0, "fever": 1.3, "does": {"arrivals": 1.1},
		"means": "Carts bring what is dear and take what is cheap. The town's crafts must do as well as other people's. Some who come stay, and some bring fever.",
		"felt": {"cosmopolitan": 0.4, "welcoming": 0.4, "coin_minded": 0.3, "road": 0.4, "acquisitive": 0.2, "insular": -0.4, "clannish": -0.3, "keepers_of_craft": -0.3}},
	"tenth": {"name": "Anyone may sell here, for a tenth", "carts": 0.6, "fever": 1.15, "does": {},
		"means": "Fewer carts come, and each leaves a tenth of its load in the common chest, which feeds the hungry and raises great works.",
		"felt": {"common_stores": 0.4, "charitable": 0.2, "hierarchical": 0.3, "sharing": 0.1, "private_holdings": -0.3, "coin_minded": -0.2, "insular": -0.2}},
	"fair": {"name": "One great fair a year, after the harvest", "carts": 1.0, "does": {},
		"means": "A whole season's carts at once, and a holiday. The rest of the year the stalls are the town's own. Fever travels with crowds.",
		"felt": {"festive": 0.5, "traditionalist": 0.2, "ancestral": 0.1, "worldly": 0.2, "austere": -0.4, "industrious": -0.2, "insular": -0.1}},
}

static func is_open(city: City) -> bool:
	return TownQuarters.is_open(city) and TownLaws.is_on(city) and city.settlement.stage >= SettlementStage.TOWN and not city.has_meta("no_stalls")

static func get_state(city: City) -> Dictionary:
	return city.quarters.get("stalls", {})

static func get_way(city: City) -> String:
	return str(get_state(city).get("way", OWN))

const FINE_FELT: Dictionary = {"worldly": 0.4, "acquisitive": 0.3, "festive": 0.2, "cosmopolitan": 0.2, "proud": 0.1, "austere": -0.5, "egalitarian": -0.2, "devout": -0.2, "self_reliant": -0.2}

static func get_factor(city: City, what: String) -> float:
	if what == "ease":
		return 1.0 + EconomyBalance.STALLS_FINE_EASE * get_fine(city)
	return float((WAYS[get_way(city)]["does"] as Dictionary).get(what, 1.0))

# How used homes are to what strangers bring, 0 to 1.
static func get_fine(city: City) -> float:
	return float(get_state(city).get("fine", 0.0))

# The month the fair is held in, the last of autumn, when the harvest is home.
static func is_fair_month(city: City) -> bool:
	return get_way(city) == FAIR and posmod(city.day_of_year - 1, Calendar.DAYS_PER_YEAR) / Calendar.DAYS_PER_MONTH == EconomyBalance.STALLS_FAIR_MONTH

# How much likelier fever is while strangers crowd the town.
static func get_fever(city: City) -> float:
	if not is_open(city):
		return 1.0
	return EconomyBalance.STALLS_FAIR_FEVER if is_fair_month(city) else float(WAYS[get_way(city)].get("fever", 1.0))

# --- The month ------------------------------------------------------------------------------------------------------------------

# What the carts of the country round can carry here this month, in this town's own prices: a cart holds no more bread
# where bread is cheap.
static func get_carts(city: City) -> float:
	var carts: float = float(WAYS[get_way(city)]["carts"])
	if get_way(city) == FAIR:
		carts *= EconomyBalance.STALLS_FAIR_MONTHS if is_fair_month(city) else 0.0
	if is_road_shut(city):
		return 0.0
	if TownArms.is_at_war(city):
		carts *= 0.5
	# Even a small town's market is worth the journey, for as much as the town itself deals in.
	return carts * minf(EconomyBalance.STALLS_CARTS_MOST, float(TownQuarters.get_people(city)) * EconomyBalance.STALLS_WORTH_EACH) * get_level(city)

static func is_road_shut(city: City) -> bool:
	return TownFront.is_besieged(city)

# How dear everything is here together: a town in plenty and a town in want each trade by what stands out.
static func get_level(city: City) -> float:
	var sum_of: float = 0.0
	for good: String in QuarterLife.BOUGHT:
		sum_of += log(QuarterLife.get_price(city, good) / QuarterLife.worth_of(good))
	return exp(sum_of / float(QuarterLife.BOUGHT.size()))

# What strangers ask for a good here and what they give for it. Bread is dear everywhere in a bad year.
static func get_asked(city: City, good: String) -> float:
	var scarce: float = 1.0
	if good == "food" and TownWeather.is_on(city):
		scarce = 1.0 / clampf(TownWeather.get_crop_factor(city, false), 0.4, 1.2)
	return QuarterLife.worth_of(good) * EconomyBalance.STALLS_ASK * scarce * get_level(city)

static func get_given(city: City, good: String) -> float:
	return get_asked(city, good) / EconomyBalance.STALLS_ASK * EconomyBalance.STALLS_GIVE

# After the quarters have dealt with each other (QuarterLife.advance_month): `rows` is who they are and what they want.
static func hold(city: City, rows: Array) -> void:
	if get_state(city).is_empty() or not is_open(city):
		return
	var state: Dictionary = get_state(city)
	var carts: float = get_carts(city)
	if get_way(city) != FAIR or is_fair_month(city):
		grow_used(city, state, 0.0)
	if carts <= 0.0:
		return
	var asks: Dictionary = {}
	for good: String in QuarterLife.BOUGHT:
		asks[good] = get_asked(city, good)
	# What is dearer here than strangers ask comes in, as far as people can pay; what is cheaper than they give goes out.
	var comes: Dictionary = {}
	var goes: Dictionary = {}
	var worth_in: float = 0.0
	var worth_out: float = 0.0
	for good: String in QuarterLife.BOUGHT:
		var price: float = QuarterLife.get_price(city, good)
		var given: float = float(asks[good]) / EconomyBalance.STALLS_ASK * EconomyBalance.STALLS_GIVE
		if price > float(asks[good]):
			comes[good] = rows.map(func(row: Dictionary) -> float: return QuarterLife.get_claim(row, good, asks[good]))
			worth_in += sum(comes[good]) * float(asks[good])
		else:
			goes[good] = rows.map(func(row: Dictionary) -> float: return maxf(0.0, TownQuarters.get_goods(row["cohort"], good) - float(row["wanted"][good]) * float(EconomyBalance.STALLS_KEEPS.get(good, 1.0))))
			worth_out += sum(goes[good]) * given
	var dealt: float = minf(carts, minf(worth_in, worth_out))
	# With what they need in hand, homes sell some of the rest for fine things.
	var fine: float = minf(carts - dealt, (worth_out - dealt) * EconomyBalance.STALLS_FINE_SPENDS)
	state["last"] = {"came": {}, "went": {}, "worth": dealt, "chest": 0.0, "fine": fine}
	if dealt + fine < 1.0:
		return
	grow_used(city, state, fine / maxf(0.001, get_level(city)))
	var kept: float = EconomyBalance.STALLS_TENTH if get_way(city) == TENTH else 0.0
	for good: String in comes:
		var brought: float = 0.0
		for index: int in rows.size():
			var amount: float = float(comes[good][index]) * dealt / maxf(0.001, worth_in)
			brought += amount
			TownQuarters.add_goods(rows[index]["cohort"], good, amount * (1.0 - kept))
			rows[index]["cohort"]["purse"] = float(rows[index]["cohort"]["purse"]) - amount * (1.0 - kept) * float(asks[good])
		city.quarters["chest"][good] = float((city.quarters["chest"] as Dictionary).get(good, 0.0)) + brought * kept
		state["last"]["chest"] += brought * kept * float(asks[good])
		state["last"]["came"][good] = brought
	# The tenth of what is fine is left in kind, as bread or stone.
	if kept > 0.0 and fine > 0.0:
		for good: String in goes:
			city.quarters["chest"][good] = float((city.quarters["chest"] as Dictionary).get(good, 0.0)) + sum(goes[good]) * fine / worth_out * kept
		state["last"]["chest"] += fine * kept
	for good: String in goes:
		var given: float = float(asks[good]) / EconomyBalance.STALLS_ASK * EconomyBalance.STALLS_GIVE
		for index: int in rows.size():
			var amount: float = float(goes[good][index]) * dealt / worth_out
			TownQuarters.add_goods(rows[index]["cohort"], good, -float(goes[good][index]) * fine / worth_out)
			TownQuarters.add_goods(rows[index]["cohort"], good, -amount)
			# The town's sellers bear the tenth: a cart that leaves a part behind gives less for what it takes.
			rows[index]["cohort"]["purse"] = float(rows[index]["cohort"]["purse"]) + amount * (1.0 - kept) * given
		state["last"]["went"][good] = sum(goes[good]) * (dealt + fine) / worth_out

# Homes grow used to fine things slowly, and do without them as slowly.
static func grow_used(city: City, state: Dictionary, fine: float) -> void:
	var months: float = 12.0 if get_way(city) == FAIR else 1.0
	var had: float = float(state.get("fine", 0.0))
	if fine <= 0.0:
		state["fine"] = had * pow(1.0 - EconomyBalance.STALLS_FINE_GROWS, months)
		return
	var enough: float = float(TownQuarters.get_families(city)) * EconomyBalance.STALLS_FINE_FULL * months
	# The month's fading was taken already.
	state["fine"] = minf(1.0, had + EconomyBalance.STALLS_FINE_GROWS * months * clampf(fine / maxf(1.0, enough), 0.0, 1.0))
	TownLaws.feel_as(city, FINE_FELT, EconomyBalance.STALLS_FINE_FELT * float(state["fine"]) * months, "strangers' fine things in every home")

static func sum(amounts: Array) -> float:
	return float(amounts.reduce(func(total: float, amount: float) -> float: return total + amount, 0.0))

# --- Deciding ---------------------------------------------------------------------------------------------------------------------

static func may_change(city: City) -> bool:
	return is_open(city) and (get_state(city).is_empty() or city.construction.day - int(get_state(city)["since"]) >= EconomyBalance.STALLS_KEEPS_DAYS)

static func choose(city: City, way: String) -> void:
	if not may_change(city) or not WAYS.has(way):
		return
	var was: String = get_way(city)
	var is_first: bool = get_state(city).is_empty()
	city.quarters["stalls"] = {"way": way, "since": city.construction.day, "last": {}, "fine": get_fine(city)}
	if way == was and not is_first:
		return
	TownLaws.feel_as(city, WAYS[way]["felt"], EconomyBalance.STALLS_FELT, "whose market it is")
	city.settlement.record("stalls_%d" % city.construction.day, "It was settled whose market it is: %s" % str(WAYS[way]["name"]).to_lower())

static func act(city: City, option: Dictionary) -> void:
	choose(city, str(option.get("way", "")))

static func is_asked(city: City) -> bool:
	return is_open(city) and get_state(city).is_empty()

# How far the town's prices stand from other people's, 0 to 1: what a market of its own costs it.
static func get_strain(city: City) -> float:
	var apart: float = 0.0
	for good: String in QuarterLife.BOUGHT:
		apart += get_apart(city, good)
	return clampf(apart / float(QuarterLife.BOUGHT.size()), 0.0, 1.0)

static func get_best(city: City, beliefs: Dictionary = {}) -> String:
	var best: String = OWN
	var most: float = -INF
	for way: String in WAYS:
		var liked: float = TownLaws.get_feeling(city, WAYS[way]["felt"]) + TownRule.will(beliefs, WAYS[way]["felt"]) + EconomyBalance.STALLS_NEED * get_strain(city) * minf(1.0, float(WAYS[way]["carts"]))
		if liked > most:
			best = way
			most = liked
	return best

static func rule(city: City, beliefs: Dictionary) -> String:
	if not is_asked(city):
		return ""
	var way: String = get_best(city, beliefs)
	choose(city, way)
	return "stalls_" + way

# --- What the player reads ------------------------------------------------------------------------------------------------------

static func name_goods(city: City, wanted: Callable) -> String:
	var goods: Array = Array(QuarterLife.BOUGHT).filter(wanted)
	goods.sort_custom(func(a: String, b: String) -> bool: return get_apart(city, a) > get_apart(city, b))
	return " and ".join(goods.slice(0, 2).map(func(good: String) -> String: return NAMES[good]))

const NAMES: Dictionary = {"food": "bread", "wood": "firewood", "tools": "tools", "clothing": "cloth", "stone_blocks": "stone", "wares": "wares"}

static func get_apart(city: City, good: String) -> float:
	return absf(log(QuarterLife.get_price(city, good) / QuarterLife.worth_of(good) / get_level(city)))

# What is dear and what is cheap here, which is what carts would bring and take.
static func describe_prices(city: City) -> String:
	var dear: String = name_goods(city, func(good: String) -> bool: return QuarterLife.get_price(city, good) > get_asked(city, good))
	var cheap: String = name_goods(city, func(good: String) -> bool: return QuarterLife.get_price(city, good) < get_given(city, good))
	if dear == "" and cheap == "":
		return "Prices here are much as they are elsewhere: carts would find little to do."
	if dear == "":
		return "%s would fetch more elsewhere. Carts would bring salt, spice and silk for it." % (cheap[0].to_upper() + cheap.substr(1))
	if cheap == "":
		return "%s would come if they could, but the town makes nothing they would take home." % ("Carts with " + dear)
	return "Carts would bring %s, dear here, and take home %s, cheap here." % [dear, cheap]

static func get_buttons(city: City, asked: bool = false) -> Array:
	var buttons: Array = []
	for way: String in WAYS:
		if way != get_way(city) or asked:
			buttons.append({"text": WAYS[way]["name"], "detail": WAYS[way]["means"], "action": {"action": "quarters", "do": "stalls", "way": way}})
	return buttons

static func get_notices(city: City) -> Array[Dictionary]:
	if not is_asked(city):
		return []
	return [{"priority": 76, "title": "Whose market is it?", "lines": ["The town is worth a stranger's journey now, and carts have begun to stop at its gate.", describe_prices(city), "It can be settled again in %d years." % (EconomyBalance.STALLS_KEEPS_DAYS / Calendar.DAYS_PER_YEAR)], "buttons": get_buttons(city, true)}]

static func describe_load(load: Dictionary) -> String:
	var goods: Array = load.keys().filter(func(good: String) -> bool: return roundi(float(load[good])) >= 1)
	goods.sort_custom(func(a: String, b: String) -> bool: return float(load[a]) * QuarterLife.worth_of(a) > float(load[b]) * QuarterLife.worth_of(b))
	return ", ".join(goods.slice(0, 3).map(func(good: String) -> String: return "%s %s" % [TakenTown.format_people(roundi(float(load[good]))), NAMES[good]]))

static func get_blocks(city: City) -> Array:
	if not is_open(city):
		return []
	var lines: Array = [WAYS[get_way(city)]["means"]]
	var last: Dictionary = get_state(city).get("last", {})
	var came: String = describe_load(last.get("came", {}))
	if came != "":
		lines.append("The last market brought in %s, for %s." % [came, describe_load(last["went"])])
		if float(last["chest"]) >= 1.0:
			lines.append("Its tenth left goods worth %s food in the chest." % TakenTown.format_people(roundi(float(last["chest"]))))
	elif float(last.get("fine", 0.0)) < 1.0:
		lines.append(describe_prices(city))
	if float(last.get("fine", 0.0)) >= 1.0:
		lines.append("Homes sold %s of what they had to spare for salt, spice and silk." % TakenTown.format_people(roundi(float(last["fine"]))) if came != "" else "Homes sold %s for salt, spice and silk." % describe_load(last["went"]))
	if get_fine(city) >= 0.3:
		lines.append("People are used to fine things now. The austere say the town has gone soft.")
	if is_road_shut(city):
		lines.append("No carts come while soldiers stand at the gate.")
	elif TownArms.is_at_war(city) and get_way(city) != OWN:
		lines.append("The war keeps half the carts away.")
	return [{"kind": "heading", "text": "The market place"}, {"kind": "card", "title": WAYS[get_way(city)]["name"], "lines": lines, "buttons": get_buttons(city) if may_change(city) else []}]
