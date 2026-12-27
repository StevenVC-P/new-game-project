class_name CitySay
extends RefCounted

# Who has a say in a city (docs/LAWS.md, Who has a say; numbers in EconomyBalance, A say in the city). To about ten
# thousand people one leader can hear everyone. Past that somebody sits for the rest, and who it is decides who pays.
#
# - What the town takes shifts from those who are heard to those who aren't. Nobody votes to be taxed.
# - How a quarter feels about the town moves toward how well it is heard, and what its people believe of the way chosen.
#   One that feels nothing either way is the ordinary case; feelings fade in a town too small for any of this.
# - Quarters that trust the town work a little harder. Bitter ones work slower and hold back part of what they owe.
# - One bitter for half a year bars its gates and asks for another way. The player grants it, opens the chest to them,
#   or sends the watch in. Left waiting, they take their seats themselves.
# - Those who sit also make laws easier or harder to keep, as they feel about them.
#
# Belongs to the whole world with its laws. On City.quarters["say"], made when first needed: {"way", "since" (day),
# "asked" (day the city asked, -1 never), "answered", "sour" ({quarter id: months}), "rising" {"quarter", "way", "day"} or
# {}, "quiet_until" (day), "common" (how well the middle family lives), "on_laws" ({law: how those who sit feel})}.

const LEADER: String = "leader"
const QUARTERS: String = "quarters"

# "takes" is what the whole of the quarters pays against an ordinary town; "heard" how well each is heard, 0 to 1.
const WAYS: Dictionary = {
	"leader": {"name": "I decide, as before", "short": "The leader alone", "takes": 1.0,
		"means": "Everyone pays alike, and no one in the quarters is heard.",
		"felt": {"deferential": 0.5, "hierarchical": 0.3, "self_governing": -0.5, "egalitarian": -0.3, "free_spirited": -0.3, "reformist": -0.2}},
	"old_town": {"name": "The old town's families sit for the city", "short": "The old families", "takes": 1.25,
		"means": "They know the town, and they load the quarters: those pay a quarter more. The chest fills.",
		"felt": {"ancestral": 0.4, "elder_reverence": 0.4, "traditionalist": 0.4, "hierarchical": 0.3, "egalitarian": -0.5, "youth_ascendant": -0.4, "reformist": -0.3}},
	"wealth": {"name": "Those with most to lose sit for the city", "short": "The well-off", "takes": 1.0,
		"means": "Streets that live well are heard and pay less. The poor pay it for them.",
		"felt": {"acquisitive": 0.4, "private_holdings": 0.4, "coin_minded": 0.3, "hierarchical": 0.1, "egalitarian": -0.5, "sharing": -0.3, "charitable": -0.3}},
	"trades": {"name": "Every craft sends its master", "short": "The crafts", "takes": 1.0,
		"means": "Workshops are heard and pay less. Those who farm, fish and cut wood pay it for them.",
		"felt": {"keepers_of_craft": 0.5, "industrious": 0.3, "loom": 0.4, "forge_bench": 0.4, "soil": -0.4, "water": -0.3, "egalitarian": -0.1}},
	"quarters": {"name": "Every quarter sends one of its own", "short": "The quarters", "takes": 0.8,
		"means": "All are heard, and they vote themselves lighter dues: a fifth less comes to the chest.",
		"felt": {"self_governing": 0.5, "egalitarian": 0.5, "sharing": 0.2, "reformist": 0.2, "deferential": -0.3, "hierarchical": -0.5, "traditionalist": -0.2}},
}

static func is_on(city: City) -> bool:
	return TownQuarters.is_open(city) and TownLaws.is_on(city)

# The size at which anyone asks for a say.
static func is_open(city: City) -> bool:
	return is_on(city) and city.settlement.stage >= SettlementStage.CITY

static func get_state(city: City) -> Dictionary:
	return city.quarters.get("say", {})

static func own_state(city: City) -> Dictionary:
	if not city.quarters.has("say"):
		city.quarters["say"] = {"way": LEADER, "since": city.construction.day, "asked": -1, "answered": false, "sour": {}, "rising": {}, "quiet_until": 0, "on_laws": {}}
	return city.quarters["say"]

static func get_way(city: City) -> String:
	return str(get_state(city).get("way", LEADER))

static func get_rising(city: City) -> Dictionary:
	return get_state(city).get("rising", {})

# --- Who is heard, and what it does -------------------------------------------------------------------------------------

# `common` is how well the middle family of the town lives: it is living better than others that gets one heard.
static func get_heard(way: String, livelihood: String, cohort: Dictionary, common: float = 1.0) -> float:
	match way:
		"old_town": return 0.1
		"wealth": return clampf(0.35 + 0.9 * (float(cohort["rung"]) / maxf(1.0, float(TownQuarters.count_families(cohort))) - common), 0.05, 1.0)
		"trades": return 0.85 if TownLaws.CRAFTS.has(livelihood) else 0.2
		"quarters": return 0.75
	return 0.4

static func get_common_rung(city: City) -> float:
	var sum: float = 0.0
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		sum += float(cohort["rung"])
	return sum / maxf(1.0, float(TownQuarters.get_families(city)))

# How well the middle family is heard: who pays less and who pays more is told against it.
static func get_mean_heard(city: City) -> float:
	var way: String = get_way(city)
	if way not in ["wealth", "trades"]:
		return get_heard(way, "", {})
	var sum: float = 0.0
	var families: int = 0
	var common: float = get_common(city)
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var here: int = TownQuarters.count_families(quarter["cohorts"][livelihood])
			sum += get_heard(way, livelihood, quarter["cohorts"][livelihood], common) * here
			families += here
	return sum / maxf(1.0, families)

# As settled each month.
static func get_common(city: City) -> float:
	return float(get_state(city).get("common", 1.0))

# A cohort's mean trust, -3 to 3.
static func get_feeling(cohort: Dictionary) -> float:
	return float(cohort["trust"]) / maxf(1.0, float(TownQuarters.count_families(cohort)))

static func get_bitterness(cohort: Dictionary) -> float:
	return clampf(-get_feeling(cohort) / EconomyBalance.SAY_BITTER, 0.0, 1.0)

static func get_work_factor(cohort: Dictionary) -> float:
	return 1.0 - EconomyBalance.SAY_SLACK * get_bitterness(cohort) + EconomyBalance.SAY_WILLING * clampf(get_feeling(cohort) / EconomyBalance.SAY_BITTER, 0.0, 1.0)

# What a cohort gives to the chest against what the town asks of everyone alike.
static func get_dues_factor(city: City, quarter: Dictionary, livelihood: String, mean_heard: float) -> float:
	var cohort: Dictionary = quarter["cohorts"][livelihood]
	if int(get_rising(city).get("quarter", 0)) == int(quarter["id"]):
		return 0.0
	var given: float = 1.0 - EconomyBalance.SAY_WITHHELD * get_bitterness(cohort)
	if not is_open(city):
		return given
	var way: String = get_way(city)
	return given * float(WAYS[way]["takes"]) * maxf(0.2, 1.0 + EconomyBalance.SAY_SHIFTS * (mean_heard - get_heard(way, livelihood, cohort, get_common(city))))

# How those who sit bear on keeping a law, as settled each month.
static func get_law_lean(city: City, id: String) -> float:
	return float((get_state(city).get("on_laws", {}) as Dictionary).get(id, 0.0))

static func get_seat_feeling(city: City, felt: Dictionary) -> float:
	var way: String = get_way(city)
	if way == LEADER:
		return 0.0
	var sum: float = 0.0
	var weight: float = 0.0
	if way == "old_town":
		for household: Household in city.households:
			sum += TownTenure.get_lean(household, felt)
		return sum / maxf(1.0, city.households.size())
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var heard: float = get_heard(way, livelihood, cohort, get_common(city))
			sum += heard * sum_lean(cohort, felt)
			weight += heard * TownQuarters.count_families(cohort)
	return sum / maxf(1.0, weight)

# What a cohort's families together feel about something, by what they believe.
static func sum_lean(cohort: Dictionary, felt: Dictionary) -> float:
	var sum: float = 0.0
	for value: String in felt:
		sum += float(felt[value]) * float((cohort["values"] as Dictionary).get(value, 0))
	return sum

# --- The month --------------------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var open: bool = is_open(city)
	if open:
		own_state(city)["common"] = get_common_rung(city)
	var way: String = get_way(city)
	# One leader hears less of a city the larger it is.
	var adrift: float = 0.0
	if way == LEADER and open:
		adrift = EconomyBalance.SAY_OUT_OF_HEARING * maxf(0.0, log(float(TownQuarters.get_town_people(city)) / float(SettlementStage.SIZES[SettlementStage.CITY])) / log(10.0))
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var families: float = float(TownQuarters.count_families(cohort))
			if families > 0.0:
				var toward: float = get_target(way, livelihood, cohort, get_common(city), adrift) * families if open else 0.0
				cohort["trust"] = lerpf(float(cohort["trust"]), toward, EconomyBalance.SAY_MOVES)
	if not open:
		return
	var say: Dictionary = own_state(city)
	if int(say["asked"]) < 0:
		say["asked"] = city.construction.day
	elif not bool(say["answered"]) and city.construction.day - int(say["asked"]) >= EconomyBalance.LAW_WAIT_DAYS:
		say["answered"] = true
	say["on_laws"] = {}
	for law: Dictionary in TownLaws.get_book(city):
		say["on_laws"][law["id"]] = get_seat_feeling(city, TownLaws.LAWS[law["id"]]["felt"])
	watch(city, say)

# What a cohort comes to feel, a family, if things stay as they are.
static func get_target(way: String, livelihood: String, cohort: Dictionary, common: float, adrift: float = 0.0) -> float:
	var hungry: float = EconomyBalance.SAY_HUNGER if int(cohort["hungry"]) > 0 else 0.0
	return clampf(EconomyBalance.SAY_HEARD * (get_heard(way, livelihood, cohort, common) - adrift - EconomyBalance.SAY_FAIR) + EconomyBalance.SAY_BELIEF * sum_lean(cohort, WAYS[way]["felt"]) / maxf(1.0, TownQuarters.count_families(cohort)) - hungry, -3.0, 3.0)

static func get_quarter_feeling(quarter: Dictionary) -> float:
	var sum: float = 0.0
	var families: int = 0
	for livelihood: String in quarter["cohorts"]:
		sum += float(quarter["cohorts"][livelihood]["trust"])
		families += TownQuarters.count_families(quarter["cohorts"][livelihood])
	return sum / maxf(1.0, families)

static func watch(city: City, say: Dictionary) -> void:
	var day: int = city.construction.day
	var rising: Dictionary = say["rising"]
	if not rising.is_empty():
		if TownQuarters.get_quarter(city, int(rising["quarter"])).is_empty():
			say["rising"] = {}
		elif day - int(rising["day"]) >= EconomyBalance.SAY_WAIT_DAYS:
			take_seats(city, "Nobody answered %s, and its people took their seats themselves" % get_rising_name(city))
		return
	var worst: Dictionary = {}
	for quarter: Dictionary in TownQuarters.get_list(city):
		var id: String = str(quarter["id"])
		say["sour"][id] = int(say["sour"].get(id, 0)) + 1 if get_quarter_feeling(quarter) <= -EconomyBalance.SAY_RISES else 0
		if int(say["sour"][id]) >= EconomyBalance.SAY_SOUR_MONTHS and (worst.is_empty() or get_quarter_feeling(quarter) < get_quarter_feeling(worst)):
			worst = quarter
	if worst.is_empty() or day < int(say["quiet_until"]):
		return
	say["rising"] = {"quarter": int(worst["id"]), "way": get_wanted_way(worst, str(say["way"]), get_common(city)), "day": day}
	city.settlement.record("bars_%d" % day, "%s barred its gates to the town's reeves" % worst["name"])

# The way a quarter would have: the one under which its people would feel best.
static func get_wanted_way(quarter: Dictionary, but: String, common: float) -> String:
	var best: String = QUARTERS
	var most: float = -INF
	for way: String in WAYS:
		if way in [but, LEADER]:
			continue
		var sum: float = 0.0
		for livelihood: String in quarter["cohorts"]:
			sum += get_target(way, livelihood, quarter["cohorts"][livelihood], common) * TownQuarters.count_families(quarter["cohorts"][livelihood])
		if sum > most:
			best = way
			most = sum
	return best

static func get_rising_name(city: City) -> String:
	return str(TownQuarters.get_quarter(city, int(get_rising(city).get("quarter", 0))).get("name", "the quarter"))

# --- Deciding -------------------------------------------------------------------------------------------------------------------

static func may_change(city: City) -> bool:
	var state: Dictionary = get_state(city)
	return is_open(city) and (not bool(state.get("answered", false)) or city.construction.day - int(state["since"]) >= EconomyBalance.SAY_KEEPS_DAYS)

static func choose(city: City, way: String) -> void:
	if not WAYS.has(way) or not is_open(city):
		return
	var say: Dictionary = own_state(city)
	var was: String = say["way"]
	say["answered"] = true
	say["since"] = city.construction.day
	if way == was:
		return
	say["way"] = way
	say["sour"] = {}
	TownLaws.feel_as(city, WAYS[way]["felt"], EconomyBalance.SAY_FELT, "who has a say in the city")
	city.settlement.record("say_%d" % city.construction.day, "It was settled who has a say: %s" % str(WAYS[way]["short"]).to_lower())

static func take_seats(city: City, told: String) -> void:
	var way: String = get_rising(city)["way"]
	city.settlement.record("seats_taken_%d" % city.construction.day, told)
	settle_rising(city, 0.0, 0)
	choose(city, way)

# Moves the risen quarter's feeling by so much a family and ends the rising; none comes for so many days.
static func settle_rising(city: City, by: float, quiet_days: int) -> void:
	var say: Dictionary = own_state(city)
	var quarter: Dictionary = TownQuarters.get_quarter(city, int(get_rising(city).get("quarter", 0)))
	for livelihood: String in quarter.get("cohorts", {}):
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var families: float = float(TownQuarters.count_families(cohort))
		cohort["trust"] = clampf(float(cohort["trust"]) + by * families, -3.0 * families, 3.0 * families)
	say["rising"] = {}
	say["sour"] = {}
	say["quiet_until"] = city.construction.day + maxi(quiet_days, EconomyBalance.SAY_QUIET_DAYS)

static func get_bread_asked(city: City) -> float:
	var asked: float = 0.0
	for cohort: Dictionary in (TownQuarters.get_quarter(city, int(get_rising(city).get("quarter", 0))).get("cohorts", {}) as Dictionary).values():
		asked += QuarterLife.get_use(city, cohort, "food") * EconomyBalance.SAY_BREAD_MONTHS
	return asked

static func open_chest(city: City) -> void:
	var asked: float = get_bread_asked(city)
	var chest: Dictionary = city.quarters["chest"]
	if asked <= 0.0 or float(chest.get("food", 0.0)) < asked:
		return
	chest["food"] = float(chest["food"]) - asked
	var quarter: Dictionary = TownQuarters.get_quarter(city, int(get_rising(city)["quarter"]))
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		TownQuarters.add_goods(cohort, "food", QuarterLife.get_use(city, cohort, "food") * EconomyBalance.SAY_BREAD_MONTHS)
	city.settlement.record("bars_fed_%d" % city.construction.day, "The chest was opened to %s, and its gates with it" % quarter["name"])
	settle_rising(city, EconomyBalance.SAY_BREAD_FELT, 0)

static func get_watch_needed(city: City) -> int:
	return EconomyBalance.SAY_WATCH_LEAST + int(TownQuarters.count_quarter(TownQuarters.get_quarter(city, int(get_rising(city).get("quarter", 0))))["families"]) / EconomyBalance.SAY_WATCH_FAMILIES

# The watch goes in. Too few, and they are thrown out again, and the quarter has its way.
static func send_watch(city: City) -> void:
	var quarter: Dictionary = TownQuarters.get_quarter(city, int(get_rising(city).get("quarter", 0)))
	if quarter.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), city.construction.day, "rising"])
	var won: bool = city.defense.get_guard() >= get_watch_needed(city)
	var dead: int = 0
	var tale: Dictionary = {"died": 0, "families_left": 0, "left": 0, "used": {}}
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var killed: int = TownQuarters.draw(rng, TownQuarters.count_families(cohort), EconomyBalance.SAY_WATCH_KILLS)
		dead += killed
		if killed > 0:
			QuarterLife.lose_adults(cohort, killed, rng, tale)
	TownLaws.feel_as(city, {"peaceable": -0.6, "charitable": -0.4, "self_governing": -0.4, "egalitarian": -0.3, "martial": 0.2, "hierarchical": 0.3}, 1.0, "the watch sent into %s" % quarter["name"], -0.1)
	if not won:
		take_seats(city, "The watch went into %s and was thrown out again, and %d died. Its people took their seats" % [quarter["name"], dead])
		return
	city.settlement.record("bars_broken_%d" % city.construction.day, "The watch broke %s's gates, and %d died" % [quarter["name"], dead])
	settle_rising(city, -EconomyBalance.SAY_WATCH_FELT, EconomyBalance.SAY_COWED_DAYS)

static func act(city: City, option: Dictionary) -> void:
	if not is_open(city):
		return
	match str(option.get("do", "")):
		"say":
			if may_change(city):
				choose(city, str(option.get("way", "")))
		"grant":
			if not get_rising(city).is_empty():
				var way: String = get_rising(city)["way"]
				settle_rising(city, EconomyBalance.SAY_GRANTED, 0)
				choose(city, way)
		"chest": open_chest(city)
		"watch": send_watch(city)

# The way a leader who asks everyone would settle on; one with beliefs of its own weighs those too.
static func get_best(city: City, beliefs: Dictionary = {}) -> String:
	var best: String = LEADER
	var most: float = -INF
	for way: String in WAYS:
		var liked: float = TownLaws.get_feeling(city, WAYS[way]["felt"]) + TownRule.will(beliefs, WAYS[way]["felt"])
		if liked > most:
			best = way
			most = liked
	return best

# What a scripted leader or a keeper does about it. Returns what it did, "" for nothing.
static func rule(city: City, beliefs: Dictionary) -> String:
	if not is_open(city) or get_state(city).is_empty():
		return ""
	if not get_rising(city).is_empty():
		var asked: String = get_rising(city)["way"]
		var answer: String = "grant"
		if TownRule.will(beliefs, WAYS[asked]["felt"]) < 0.0:
			var forceful: bool = TownRule.will(beliefs, {"martial": 1.0, "hierarchical": 0.5, "peaceable": -1.0, "charitable": -0.5}) > 0.0
			if forceful and city.defense.get_guard() >= get_watch_needed(city):
				answer = "watch"
			elif float((city.quarters["chest"] as Dictionary).get("food", 0.0)) >= get_bread_asked(city):
				answer = "chest"
		act(city, {"do": answer})
		return "rising_" + answer
	if bool(get_state(city)["answered"]) or int(get_state(city)["asked"]) < 0:
		return ""
	var way: String = get_best(city, beliefs)
	choose(city, way)
	return "say_" + way

# --- What the player reads ------------------------------------------------------------------------------------------------

static func describe_feeling(quarter: Dictionary) -> String:
	var feeling: float = get_quarter_feeling(quarter)
	if feeling <= -EconomyBalance.SAY_RISES:
		return "They are bitter at how the town is run. They work slower and hold back what they owe."
	if feeling <= -0.5 * EconomyBalance.SAY_RISES:
		return "They grumble at how the town is run."
	return "They are glad of how the town is run, and work the harder for it." if feeling >= EconomyBalance.SAY_RISES else ""

static func get_way_buttons(city: City) -> Array:
	var buttons: Array = []
	for way: String in WAYS:
		if way == get_way(city) and bool(get_state(city).get("answered", false)):
			continue
		var liked: float = TownLaws.get_feeling(city, WAYS[way]["felt"])
		var support: String = "Most would have it so." if liked >= 0.12 else "More like it than don't." if liked >= 0.03 else "Few care either way." if liked > -0.03 else "More are against it than for it."
		buttons.append({"text": WAYS[way]["name"], "detail": "%s %s" % [WAYS[way]["means"], support], "action": {"action": "quarters", "do": "say", "way": way}})
	return buttons

static func get_notices(city: City) -> Array[Dictionary]:
	if not is_open(city) or get_state(city).is_empty():
		return []
	var rising: Dictionary = get_rising(city)
	if not rising.is_empty():
		return [get_rising_card(city, rising)]
	if bool(get_state(city)["answered"]) or int(get_state(city)["asked"]) < 0:
		return []
	return [{"priority": 86, "title": "Who has a say in the city?", "lines": ["%s is too many people for one leader to hear, and they ask who will sit for them." % city.name,
		"Those who are heard pay less to the chest, and those who aren't pay it for them. It can be settled again in %d years." % (EconomyBalance.SAY_KEEPS_DAYS / Calendar.DAYS_PER_YEAR)], "buttons": get_way_buttons(city)}]

static func get_rising_card(city: City, rising: Dictionary) -> Dictionary:
	var named: String = get_rising_name(city)
	var days: int = maxi(0, EconomyBalance.SAY_WAIT_DAYS - (city.construction.day - int(rising["day"])))
	var asked: float = get_bread_asked(city)
	var has_bread: bool = float((city.quarters["chest"] as Dictionary).get("food", 0.0)) >= asked
	var guard: int = city.defense.get_guard()
	var needed: int = get_watch_needed(city)
	var buttons: Array = [{"text": "Grant it", "detail": "%s %s" % [WAYS[rising["way"]]["name"] + ".", WAYS[rising["way"]]["means"]], "action": {"action": "quarters", "do": "grant"}}]
	if has_bread:
		buttons.append({"text": "Open the chest to them", "detail": "%d food, %d months of their bread. It buys time and changes nothing else." % [ceili(asked), int(EconomyBalance.SAY_BREAD_MONTHS)], "action": {"action": "quarters", "do": "chest"}})
	buttons.append({"text": "Send the watch in", "detail": "People will die. You can send %d, and it takes %d. %s" % [guard, needed, "It would hold them quiet for years, and they won't forget." if guard >= needed else "They would be thrown out again, and the quarter would have its way."], "action": {"action": "quarters", "do": "watch"}})
	return {"priority": 92, "alert": true, "title": "%s has barred its gates" % named, "lines": ["Nothing it owes comes to the chest. It asks for another way: %s." % str(WAYS[rising["way"]]["name"]).to_lower(),
		"Leave it unanswered for %d more days and they will take their seats themselves." % days], "buttons": buttons}

static func get_blocks(city: City) -> Array:
	if not is_open(city) or get_state(city).is_empty():
		return []
	var way: String = get_way(city)
	var lines: Array = [WAYS[way]["means"]]
	var sour: Array = TownQuarters.get_list(city).filter(func(quarter: Dictionary) -> bool: return get_quarter_feeling(quarter) <= -EconomyBalance.SAY_RISES).map(func(quarter: Dictionary) -> String: return str(quarter["name"]))
	if not sour.is_empty():
		lines.append("Bitter: %s%s." % [", ".join(sour.slice(0, 4)), " and %d more" % (sour.size() - 4) if sour.size() > 4 else ""])
	var blocks: Array = [{"kind": "heading", "text": "Who has a say"}]
	var buttons: Array = get_way_buttons(city) if may_change(city) and get_rising(city).is_empty() else []
	if buttons.is_empty() and get_rising(city).is_empty():
		lines.append("It can be settled again in %d years." % ceili(float(EconomyBalance.SAY_KEEPS_DAYS - (city.construction.day - int(get_state(city)["since"]))) / Calendar.DAYS_PER_YEAR))
	blocks.append({"kind": "card", "title": WAYS[way]["short"], "tone": "" if sour.is_empty() else "warning", "lines": lines, "buttons": buttons})
	return blocks
