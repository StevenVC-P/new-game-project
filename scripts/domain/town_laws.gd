class_name TownLaws
extends RefCounted

# The town's law book (docs/LAWS.md; numbers in EconomyBalance, Laws). A law is only ever proposed because something
# happened here: a fire, a fever, a hungry winter, more strangers than the town could take in. So the book a town ends
# with is its own history, and no two towns have the same one.
#
# - Each law helps with what it was made for and costs somebody something. Families feel about it as their beliefs lean.
# - Each is kept by a family of the old town, by name. An upright keeper makes it bite; one who loses by it looks away.
# - A law may be struck out, and those who held to it feel that more the longer it has stood.
# - The price of bread is one of them. Prices still come from supply and demand: a law holds bread below them, and those
#   who grow it keep some back, sell some at the back door, and in time turn to other work.
#
# On City.laws, {} when off: {"book": [{"id", "day", "after", "keeper"}], "asked": {"why", "event", "day"} or {},
# "last" (day of the last answer), "remembered": {why: day}, "struck": count}.

const LAWS: Dictionary = {
	"no_thatch": {"name": "No thatch in the town", "after": "fire", "office": "Fire warden",
		"does": {"fire": 0.35, "burn": 0.6, "homes": 0.8}, "means": "Fires come a third as often. Every new home needs stone, and the poor wait longer for one.",
		"felt": {"cautious": 0.3, "hearth_proud": 0.3, "town_loving": 0.2, "lawful": 0.2, "stone": 0.2, "simple_living": -0.4, "old_ways": -0.3, "free_spirited": -0.3, "forest": -0.2}},
	"night_watch": {"name": "One from every house walks the night watch", "after": "fire", "office": "Captain of the watch",
		"does": {"burn": 0.45, "work": 0.98}, "means": "A fire takes half as many homes. Everyone does a little less work by day.",
		"felt": {"defenders": 0.3, "communal_labor": 0.4, "martial": 0.2, "shield": 0.3, "cautious": 0.2, "leisurely": -0.3, "solitary": -0.3, "each_to_their_own": -0.3}},
	"clean_wells": {"name": "No filth within forty paces of a well", "after": "fever", "office": "Keeper of the wells",
		"does": {"fever": 0.55, "fever_deaths": 0.85, "work": 0.99}, "means": "Fever comes about half as often. Hauling the filth out takes every house some time.",
		"felt": {"lawful": 0.2, "water": 0.3, "communal_labor": 0.3, "steady": 0.2, "charitable": 0.1, "expedient": -0.4, "leisurely": -0.2, "omen_watchers": -0.2}},
	"foul_trades": {"name": "Tanners and dyers beyond the walls", "after": "fever", "office": "Reeve of the trades",
		"does": {"fever": 0.75, "cloth": 0.85}, "means": "Fever comes a quarter less often. Those who live by cloth and leather make less.",
		"felt": {"town_loving": 0.3, "hearth_proud": 0.3, "hierarchical": 0.2, "loom": -0.6, "industrious": -0.2, "egalitarian": -0.2}},
	"shut_gates": {"name": "The gates of a sick quarter are shut", "after": "fever", "office": "Warden of the gates",
		"does": {}, "means": "Fever spreads a fifth as fast. No food goes in while it lasts, and people starve behind the gates.",
		"felt": {"cautious": 0.4, "insular": 0.3, "each_to_their_own": 0.2, "pragmatic": 0.3, "charitable": -0.5, "sharing": -0.3, "close_knit": -0.3, "welcoming": -0.2}},
	"bread_usual": {"name": "Bread at its usual price, whatever the year", "after": "hunger", "office": "Reeve of the market", "against": "farming", "group": "bread",
		"does": {"bread": 1.0}, "means": "Bread may never cost more than in an ordinary year. In a bad one growers keep it back or sell at the back door, and some leave the fields.",
		"felt": {"sharing": 0.4, "charitable": 0.4, "egalitarian": 0.3, "common_stores": 0.3, "fair_dealers": 0.2, "soil": -0.4, "acquisitive": -0.4, "hagglers": -0.3, "coin_minded": -0.3, "private_holdings": -0.3}},
	"bread_half": {"name": "Bread at no more than half again its price", "after": "hunger", "office": "Reeve of the market", "against": "farming", "group": "bread",
		"does": {"bread": 1.5}, "means": "The worst prices are cut off. Growers mind it only in the worst years, and so do the hungry.",
		"felt": {"fair_dealers": 0.4, "pragmatic": 0.3, "steady": 0.2, "sharing": 0.1, "charitable": 0.2, "soil": -0.2, "acquisitive": -0.3, "hagglers": -0.3}},
	"rest_day": {"name": "One day in seven no one works", "after": "hunger", "office": "Keeper of the day",
		"does": {"work": 0.94, "ease": 1.6}, "means": "Everything made is a little less. Hard times are forgotten sooner.",
		"felt": {"devout": 0.5, "leisurely": 0.4, "festive": 0.3, "close_knit": 0.2, "ancestral": 0.2, "industrious": -0.4, "worldly": -0.3, "acquisitive": -0.3}},
	"vouched_for": {"name": "No stranger settles unless a family speaks for them", "after": "strangers", "office": "Reeve of strangers", "group": "gate",
		"does": {"arrivals": 0.45}, "means": "Fewer than half as many come to live here.",
		"felt": {"insular": 0.4, "clannish": 0.5, "traditionalist": 0.3, "cautious": 0.2, "close_knit": 0.1, "welcoming": -0.5, "cosmopolitan": -0.4, "charitable": -0.2, "road": -0.2}},
	"year_and_a_day": {"name": "A year and a day makes anyone one of us", "after": "leaving", "office": "Reeve of strangers", "group": "gate",
		"does": {"arrivals": 1.6}, "means": "Half as many again come to live here, and none can be fetched back by a lord.",
		"felt": {"welcoming": 0.4, "cosmopolitan": 0.4, "egalitarian": 0.3, "self_governing": 0.3, "adaptable": 0.2, "clannish": -0.4, "insular": -0.4, "hierarchical": -0.3, "traditionalist": -0.2}},
	"seventh_year": {"name": "Every seventh year, debts are forgiven", "after": "debt", "office": "Keeper of the reckonings",
		"does": {"credit": 0.6}, "means": "No family stays in debt for life. Those with something to lend lend less.",
		"felt": {"egalitarian": 0.4, "charitable": 0.3, "devout": 0.2, "sharing": 0.3, "free_spirited": 0.1, "hard_money": -0.5, "acquisitive": -0.4, "private_holdings": -0.3, "honor_bound": -0.3}},
	"one_heir": {"name": "A home passes whole to one heir", "after": "estate", "office": "Keeper of the deeds", "group": "heirs",
		"does": {"riches": 1.6, "craft_moves": 1.3, "homes": 0.9}, "means": "Fortunes stay whole and grow. The other children must look for a trade and a home of their own, and wait longer for both.",
		"felt": {"fathers_line": 0.4, "mothers_line": 0.4, "strongest_line": 0.5, "elder_reverence": 0.3, "hierarchical": 0.3, "private_holdings": 0.2, "egalitarian": -0.5, "sharing": -0.3, "youth_ascendant": -0.3, "leave_the_nest": -0.2}},
	"equal_shares": {"name": "Every child has an equal share", "after": "estate", "office": "Keeper of the deeds", "group": "heirs",
		"does": {"riches": 0.5, "homes": 1.15, "work": 0.98}, "means": "No family grows very rich, and couples build sooner. Land and tools cut up among many are a little worse worked.",
		"felt": {"egalitarian": 0.5, "sharing": 0.4, "charitable": 0.2, "youth_ascendant": 0.2, "many_children": 0.3, "fathers_line": -0.3, "mothers_line": -0.3, "strongest_line": -0.5, "hierarchical": -0.3, "acquisitive": -0.2}},
	"no_seizure": {"name": "No one's workshop is taken for a debt", "after": "debt", "office": "Keeper of the reckonings",
		"does": {"credit": 0.75}, "means": "A family in debt keeps its bench. Those with something to lend lend less, for they may never see it again.",
		"felt": {"egalitarian": 0.4, "sharing": 0.3, "charitable": 0.3, "communal_labor": 0.1, "self_reliant": 0.1, "private_holdings": -0.4, "acquisitive": -0.4, "hard_money": -0.3, "honor_bound": -0.2}},
	"masters_only": {"name": "Only a master's pupil may open a shop", "after": "glut", "office": "Master of the guilds",
		"does": {"craft_moves": 0.35, "wares": 1.08}, "means": "Few new hands come to the crafts, and those in them do better work. The rest stay at the land.",
		"felt": {"keepers_of_craft": 0.5, "perfectionist": 0.4, "hierarchical": 0.3, "traditionalist": 0.2, "teachers": 0.1, "daring": -0.3, "self_reliant": -0.4, "egalitarian": -0.2, "youth_ascendant": -0.3}},
}
const CRAFTS: Array[String] = ["tools", "cloth", "stone", "crafts"]

static func is_on(city: City) -> bool:
	return not city.laws.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.laws = {"book": [], "asked": {}, "last": -1, "remembered": {}, "struck": 0}

static func get_book(city: City) -> Array:
	return city.laws.get("book", [])

static func get_law(city: City, id: String) -> Dictionary:
	for law: Dictionary in get_book(city):
		if law["id"] == id:
			return law
	return {}

static func has_law(city: City, id: String) -> bool:
	return not get_law(city, id).is_empty()

# --- What the laws do ------------------------------------------------------------------------------------------------

# All the laws' weight on one thing, 1 for none. A slack keeper lets a law do only part of its work, good and bad.
static func get_factor(city: City, what: String) -> float:
	var factor: float = 1.0
	for law: Dictionary in get_book(city):
		var does: Dictionary = LAWS[law["id"]]["does"]
		if does.has(what):
			factor *= 1.0 + (float(does[what]) - 1.0) * get_strength(city, law)
	return factor

static func get_factors(city: City) -> Dictionary:
	return {"work": get_factor(city, "work"), "cloth": get_factor(city, "cloth"), "wares": get_factor(city, "wares")}

# The most bread may cost, as so many times its price in an ordinary year. 0 when no law holds it.
static func get_bread_limit(city: City) -> float:
	for law: Dictionary in get_book(city):
		if (LAWS[law["id"]]["does"] as Dictionary).has("bread"):
			return float(LAWS[law["id"]]["does"]["bread"])
	return 0.0

static func get_bread_strength(city: City) -> float:
	for law: Dictionary in get_book(city):
		if (LAWS[law["id"]]["does"] as Dictionary).has("bread"):
			return get_strength(city, law)
	return 0.0

# In the old town goods are reckoned in food, so dear bread shows as everything else being cheap. The law sets the least
# food any good must fetch. Those with food to spare may buy less at that price, and the law can't make them.
static func hold_price(city: City, good: String, price: float) -> float:
	var limit: float = get_bread_limit(city)
	return price if limit <= 0.0 else maxf(price, TownMarket.get_base_price(good) / limit)

# How much bread growers keep off the market when the law pays them less than it would fetch.
static func get_kept_back(city: City, fair: float, allowed: float) -> float:
	return clampf((fair / maxf(0.01, allowed) - 1.0) * EconomyBalance.LAW_KEPT_BACK, 0.0, EconomyBalance.LAW_KEPT_BACK_MOST)

# --- Who keeps them ---------------------------------------------------------------------------------------------------

static func get_strength(city: City, law: Dictionary) -> float:
	var keeper: Household = city.get_household_by_id(int(law["keeper"]))
	var kept: float = EconomyBalance.LAW_UNKEPT if keeper == null else get_fitness(keeper, str(law["id"]))
	# Those who sit for the city stand behind a law they want, and find ways round one they don't.
	return clampf(kept + EconomyBalance.SAY_ON_LAWS * CitySay.get_law_lean(city, str(law["id"])), 0.2, 1.0)

static func get_fitness(household: Household, id: String) -> float:
	var fitness: float = EconomyBalance.LAW_KEPT + 0.25 * TownTenure.get_lean(household, {"lawful": 1.0, "steady": 0.6, "honor_bound": 0.8, "fair_dealers": 0.5, "expedient": -0.8, "free_spirited": -0.8, "hagglers": -0.4})
	fitness += 0.3 * TownTenure.get_lean(household, LAWS[id]["felt"])
	if loses_by(household, id):
		fitness -= 0.3
	return clampf(fitness, 0.3, 1.0)

static func loses_by(household: Household, id: String) -> bool:
	return household.family_trade == str(LAWS[id].get("against", "none"))

# The families best fitted to keep a law, best first. No family keeps two while another could.
static func get_candidates(city: City, id: String, most: int = 3) -> Array[Household]:
	var busy: Array = get_book(city).map(func(law: Dictionary) -> int: return int(law["keeper"]))
	var score: Callable = func(household: Household) -> float: return get_fitness(household, id) + 0.02 * float(household.standing) - (0.5 if busy.has(household.id) else 0.0)
	var able: Array[Household] = city.households.filter(func(household: Household) -> bool: return household.working_adults >= 1)
	able.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id if is_equal_approx(score.call(a), score.call(b)) else score.call(a) > score.call(b))
	return able.slice(0, most)

static func set_keeper(city: City, id: String, household_id: int) -> void:
	var law: Dictionary = get_law(city, id)
	var household: Household = city.get_household_by_id(household_id)
	if law.is_empty() or household == null or int(law["keeper"]) == household_id:
		return
	law["keeper"] = household_id
	city.social.adjust_trust(household, EconomyBalance.LAW_KEEPER_TRUST, "keeping a law of the town")
	city.settlement.record("law_keeper_%s_%d" % [id, city.construction.day], "%s became %s" % [city.get_household_label(household_id), str(LAWS[id]["office"]).to_lower()])

# --- How people feel ----------------------------------------------------------------------------------------------------

# The mean feeling of every family, in the old town and the quarters: above nothing, more would have it than not.
static func get_support(city: City, id: String) -> float:
	return get_feeling(city, LAWS[id]["felt"])

static func get_feeling(city: City, felt: Dictionary) -> float:
	var sum: float = 0.0
	for household: Household in city.households:
		sum += TownTenure.get_lean(household, felt)
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		for value: String in felt:
			sum += float(felt[value]) * float(cohort["values"].get(value, 0))
	return sum / maxf(1.0, TownQuarters.get_town_families(city))

static func feel(city: City, id: String, by: float, why: String) -> void:
	feel_as(city, LAWS[id]["felt"], by, why)

# `all` is what everyone feels besides, whatever they believe.
static func feel_as(city: City, felt: Dictionary, by: float, why: String, all: float = 0.0) -> void:
	for household: Household in city.households:
		var amount: float = by * clampf(TownTenure.get_lean(household, felt), -1.0, 1.0) + all
		if absf(amount) >= 0.05:
			city.social.adjust_trust(household, amount, why)
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		var sum: float = 0.0
		for value: String in felt:
			sum += float(felt[value]) * float(cohort["values"].get(value, 0))
		cohort["trust"] = clampf(float(cohort["trust"]) + by * sum + all * TownQuarters.count_families(cohort), -3.0 * TownQuarters.count_families(cohort), 3.0 * TownQuarters.count_families(cohort))

# --- What happened, and what is asked for ----------------------------------------------------------------------------------

# Something happened that people will not forget. They ask for a law if the town is large enough to have one, none has
# been asked for lately, and there is one to ask for.
static func remember(city: City, why: String, event: String) -> void:
	if not is_on(city):
		return
	var day: int = city.construction.day
	var before: int = int(city.laws["remembered"].get(why, -EconomyBalance.LAW_SAME_DAYS))
	if city.settlement.stage < SettlementStage.VILLAGE or not (city.laws["asked"] as Dictionary).is_empty() or day - before < EconomyBalance.LAW_SAME_DAYS:
		return
	if int(city.laws["last"]) >= 0 and day - int(city.laws["last"]) < EconomyBalance.LAW_GAP_DAYS or get_proposals(city, why).is_empty():
		return
	city.laws["remembered"][why] = day
	city.laws["asked"] = {"why": why, "event": event, "day": day}

static func get_proposals(city: City, why: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in LAWS:
		if LAWS[id]["after"] == why and not has_law(city, id):
			found.append(id)
	return found

# Before the month's work (City's lifecycle month): what the year has been like, and an asking nobody answered.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var asked: Dictionary = city.laws["asked"]
	var day: int = city.construction.day
	if not asked.is_empty() and day - int(asked["day"]) >= EconomyBalance.LAW_WAIT_DAYS:
		let_be(city)
	for law: Dictionary in get_book(city):
		if city.get_household_by_id(int(law["keeper"])) == null:
			var next: Array[Household] = get_candidates(city, law["id"], 1)
			if not next.is_empty():
				set_keeper(city, law["id"], next[0].id)
	if has_law(city, "seventh_year") and (day - int(get_law(city, "seventh_year")["day"])) / Calendar.DAYS_PER_MONTH % 84 == 83:
		forgive(city)
	watch_year(city, day)

static func watch_year(city: City, day: int) -> void:
	var families: float = maxf(1.0, TownQuarters.get_town_families(city))
	var hungry: int = city.households.filter(func(household: Household) -> bool: return household.severe_hunger_months > 0).size()
	var in_debt: int = 0
	var living: int = 0
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		var here: int = TownQuarters.count_families(cohort)
		living += here
		hungry += here if int(cohort["hungry"]) > 0 else 0
		if float(cohort["purse"]) < -EconomyBalance.LAW_DEBT_MONTHS * QuarterLife.get_use(city, cohort, "food"):
			in_debt += here
	var year: int = day / Calendar.DAYS_PER_YEAR + 1
	if hungry / families >= EconomyBalance.LAW_HUNGER_SHARE:
		remember(city, "hunger", "the hungry %s of year %d" % [["spring", "summer", "autumn", "winter"][city.get_season_index()], year])
	if living >= 60 and in_debt >= living * EconomyBalance.LAW_DEBT_SHARE:
		remember(city, "debt", "the year half the quarters owed for their bread")
	# A young quarter's few shops are often idle a month or two; only a long slump is a trouble of the crafts'.
	var slump: bool = living >= EconomyBalance.LAW_GLUT_FAMILIES and QuarterLife.get_price(city, "wares") < float(EconomyBalance.QUARTER_WORTH["wares"]) * EconomyBalance.LAW_GLUT
	city.laws["slump"] = int(city.laws.get("slump", 0)) + 1 if slump else 0
	if int(city.laws["slump"]) >= EconomyBalance.LAW_GLUT_MONTHS:
		remember(city, "glut", "the year of too many shops")
	var last: Dictionary = city.quarters.get("last", {})
	if last.is_empty():
		return
	var tally: Dictionary = city.laws.get("tally", {"came": 0.0, "left": 0.0})
	# A year's running count, the older months fading.
	tally["came"] = float(tally["came"]) * 11.0 / 12.0 + float(last["families_came"]) / families
	tally["left"] = float(tally["left"]) * 11.0 / 12.0 + float(last["families_left"]) / families
	city.laws["tally"] = tally
	if float(tally["came"]) >= EconomyBalance.LAW_CAME_SHARE:
		remember(city, "strangers", "the year the strangers came")
	elif float(tally["left"]) >= EconomyBalance.LAW_LEFT_SHARE:
		remember(city, "leaving", "the year so many left")

# Debts within the quarters are owed to others there, so what the poor are let off, the better off lose.
static func forgive(city: City) -> void:
	if FamilyDebts.forgive_all(city) > 0:
		city.settlement.record("forgiven_old_%d" % city.construction.day, "The seventh year came, and neighbours' debts were forgiven")
	var cohorts: Array = QuarterLife.get_cohorts(city)
	var owed: float = 0.0
	var held: float = 0.0
	for cohort: Dictionary in cohorts:
		owed += maxf(0.0, -float(cohort["purse"]))
		held += maxf(0.0, float(cohort["purse"]))
	if owed <= 0.0 or held <= 0.0:
		return
	var part: float = minf(1.0, held / owed)
	for cohort: Dictionary in cohorts:
		var purse: float = float(cohort["purse"])
		cohort["purse"] = purse * (1.0 - part) if purse < 0.0 else purse * (1.0 - owed * part / held)
	city.settlement.record("forgiven_%d" % city.construction.day, "The seventh year came, and the town's debts were forgiven")

# --- Making and striking out ---------------------------------------------------------------------------------------------------

static func make_law(city: City, id: String) -> void:
	var asked: Dictionary = city.laws["asked"]
	if asked.is_empty() or not get_proposals(city, str(asked["why"])).has(id):
		return
	var group: String = str(LAWS[id].get("group", ""))
	for law: Dictionary in get_book(city).duplicate():
		if group != "" and str(LAWS[law["id"]].get("group", "")) == group:
			get_book(city).erase(law)
	var keepers: Array[Household] = get_candidates(city, id, 1)
	get_book(city).append({"id": id, "day": city.construction.day, "after": str(asked["event"]), "keeper": -1})
	city.settlement.record("law_%s_%d" % [id, city.construction.day], "After %s the town made a law: %s" % [asked["event"], str(LAWS[id]["name"]).to_lower()])
	if not keepers.is_empty():
		set_keeper(city, id, keepers[0].id)
	feel(city, id, EconomyBalance.LAW_FELT, "a law the town made")
	close(city)

static func let_be(city: City) -> void:
	close(city)

static func close(city: City) -> void:
	city.laws["asked"] = {}
	city.laws["last"] = city.construction.day

static func get_age(city: City, law: Dictionary) -> int:
	return (city.construction.day - int(law["day"])) / Calendar.DAYS_PER_YEAR

static func strike(city: City, id: String) -> void:
	var law: Dictionary = get_law(city, id)
	if law.is_empty():
		return
	get_book(city).erase(law)
	city.laws["struck"] = int(city.laws["struck"]) + 1
	# What has long been law has become the way things are done.
	feel(city, id, -EconomyBalance.LAW_FELT * (1.0 + minf(1.0, get_age(city, law) / 20.0)), "a law struck out")
	city.settlement.record("law_struck_%s_%d" % [id, city.construction.day], "The town struck out a law: %s" % str(LAWS[id]["name"]).to_lower())

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"make": make_law(city, str(option.get("law", "")))
		"leave": let_be(city)
		"strike": strike(city, str(option.get("law", "")))
		"keeper": set_keeper(city, str(option.get("law", "")), int(option.get("household", -1)))

# The law a leader who asks everyone would make, "" for none; one with beliefs of its own weighs those too.
static func get_best(city: City, beliefs: Dictionary = {}) -> String:
	var asked: Dictionary = city.laws.get("asked", {})
	if asked.is_empty():
		return ""
	var best: String = ""
	var most: float = 0.0
	for id: String in get_proposals(city, str(asked["why"])):
		var support: float = get_support(city, id) + TownRule.will(beliefs, LAWS[id]["felt"])
		if support > most:
			best = id
			most = support
	return best

# --- What the player reads ---------------------------------------------------------------------------------------------------------

static func describe_support(city: City, id: String) -> String:
	var support: float = get_support(city, id)
	if support >= 0.12:
		return "Most want it."
	if support >= 0.03:
		return "More want it than don't."
	return "They are split over it." if support > -0.03 else ("More are against it than for it." if support > -0.12 else "Most are against it.")

static func get_cards(city: City) -> Array[Dictionary]:
	var asked: Dictionary = city.laws.get("asked", {})
	if asked.is_empty():
		return []
	var buttons: Array = []
	for id: String in get_proposals(city, str(asked["why"])):
		var keepers: Array[Household] = get_candidates(city, id, 1)
		var keeper: String = "" if keepers.is_empty() else " %s would keep it%s." % [city.get_household_label(keepers[0].id), ", though it loses by it" if loses_by(keepers[0], id) else ""]
		buttons.append({"text": LAWS[id]["name"], "detail": "%s %s%s" % [LAWS[id]["means"], describe_support(city, id), keeper], "action": {"action": "laws", "do": "make", "law": id}})
	buttons.append({"text": "Make no law", "detail": "They may ask again, if it happens again.", "action": {"action": "laws", "do": "leave"}})
	return [{"title": "After %s, people want a law" % asked["event"], "lines": ["Everyone has to live by it, and a family of the town will keep it."], "buttons": buttons, "alert": true}]

static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_book(city).is_empty():
		return []
	var blocks: Array = [{"kind": "heading", "text": "The law book", "note": "%d laws" % get_book(city).size() if get_book(city).size() > 1 else ""}]
	for law: Dictionary in get_book(city):
		var id: String = law["id"]
		var keeper: Household = city.get_household_by_id(int(law["keeper"]))
		var strength: float = get_strength(city, law)
		var kept: String = "No one keeps it, and few mind it."
		if keeper != null:
			kept = "%s: %s. %s" % [LAWS[id]["office"], city.get_household_label(keeper.id), "It is kept to the letter." if strength >= 0.8 else "It is kept well enough." if strength >= 0.6 else ("The keeper loses by it, and looks away." if loses_by(keeper, id) else "The keeper often looks away.")]
		var age: int = get_age(city, law)
		var buttons: Array = []
		for other: Household in get_candidates(city, id, 2):
			if keeper == null or other.id != keeper.id:
				buttons.append({"text": "Give it to %s" % city.get_household_label(other.id), "action": {"action": "laws", "do": "keeper", "law": id, "household": other.id}})
				break
		buttons.append({"text": "Strike it out", "action": {"action": "laws", "do": "strike", "law": id}})
		blocks.append({"kind": "card", "title": LAWS[id]["name"], "tag": "" if age < 1 else TownPetitions.plural(age, "year", "years") + " old", "lines": [LAWS[id]["means"], kept], "muted": ["Made after %s. %s" % [law["after"], describe_support(city, id)]], "buttons": buttons})
	return blocks
