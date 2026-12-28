class_name RealmTies
extends RefCounted

# What holds a realm of many towns together (docs/REALM.md, What holds it together; numbers in EconomyBalance, The
# realm's ties). Dues, carts and keepers are settled town by town. This is the one thing settled for all of them:
#
# - the leader's word: nothing binds them but what each has of you. As it was.
# - kin: each keeper's house marries into yours. Towns that look to family hold closer. A governor who is your kin has a
#   greater following, and when one town turns on you its cousins in the others hear of it.
# - offices: people sent from elsewhere sit beside every keeper. Dues are paid in full, whatever the keeper thinks of you,
#   and no governor makes a province its own. The clerks eat a part of what they gather.
# - a meeting: every town sends a family. They vote themselves lighter dues, and every few years they ask for one thing,
#   whatever pulls most towns away from you. Granted, all are closer for it; refused, all have met and all know.
#
# May be settled from a few towns on, and is asked of a great realm. In the seat's City.realm, "ties": {"way", "since"
# (day), "met" (day of the last meeting), "ask" ({"what", "key", "town", "day", "answer"}), "free_until" (day)}. Each other
# town keeps "tied" (the way) and "dues_free", set before its month, so that its month looks at no town but itself.

const WORD: String = "word"
const KIN: String = "kin"
const OFFICES: String = "offices"
const MEETING: String = "meeting"
const DUES: String = "dues"
const BREAD: String = "bread"
const KEEPER: String = "keeper"
const GRANT: String = "grant"
const REFUSE: String = "refuse"

const WAYS: Dictionary = {
	"word": {"name": "My word, and what I do for each", "bond": 0.0, "why": "",
		"means": "Nothing binds them to you but what each has had from you.",
		"felt": {"hierarchical": 0.2, "martial": 0.2, "deferential": 0.2, "self_governing": -0.2}},
	"kin": {"name": "Marriage: their first houses into mine", "bond": 0.3, "why": "its first house is married into yours",
		"means": "Towns that look to family hold closer. A governor who is kin is followed more, and when one town turns on you, its cousins hear of it.",
		"felt": {"ancestral": 0.5, "elder_reverence": 0.3, "traditionalist": 0.3, "honor_bound": 0.3, "egalitarian": -0.4, "reformist": -0.3, "self_reliant": -0.2}},
	"offices": {"name": "Offices, held by people sent from elsewhere", "bond": 0.1, "why": "your officers sit in it",
		"means": "Dues are paid in full whoever keeps the town, and no governor makes the land its own. The clerks eat three tenths of what they gather.",
		"felt": {"hierarchical": 0.4, "reformist": 0.3, "cosmopolitan": 0.3, "coin_minded": 0.2, "self_governing": -0.5, "insular": -0.4, "ancestral": -0.3, "free_spirited": -0.3}},
	"meeting": {"name": "A meeting, where every town has a voice", "bond": 0.4, "why": "it has a voice at the meeting of the towns",
		"means": "They vote themselves lighter dues, by three tenths. Every three years they ask you for one thing, together, and remember the answer together.",
		"felt": {"self_governing": 0.5, "egalitarian": 0.4, "sharing": 0.2, "peaceable": 0.2, "hierarchical": -0.4, "deferential": -0.2, "martial": -0.2}},
}

const NO_FELT: Dictionary = {"self_governing": 0.5, "egalitarian": 0.3, "peaceable": 0.3, "hierarchical": -0.5, "martial": -0.4}

static func get_state(seat: City) -> Dictionary:
	return seat.realm.get("ties", {})

static func get_way(seat: City) -> String:
	return str(get_state(seat).get("way", WORD))

# How a town that isn't the seat is bound.
static func get_tie(town: City) -> String:
	return str(town.realm.get("tied", WORD))

static func is_open(city: City) -> bool:
	return WholeWorld.has_part(city, "realm_ties") and not Realm.is_held(city) and int(city.realm.get("towns", 1)) >= EconomyBalance.TIES_TOWNS

static func may_change(seat: City) -> bool:
	return is_open(seat) and (get_state(seat).is_empty() or seat.construction.day - int(get_state(seat)["since"]) >= EconomyBalance.TIES_KEEP_DAYS)

# --- What a tie does in a town (Realm, Governors) ---------------------------------------------------------------------------------

# The part of the dues set for it that a town is asked for.
static func get_dues_part(town: City) -> float:
	if town.realm.get("dues_free", false):
		return 0.0
	return EconomyBalance.TIES_VOTED_DUES if get_tie(town) == MEETING else 1.0

# The part of what it is asked for that ever leaves it.
static func get_arriving(town: City) -> float:
	return 1.0 - EconomyBalance.TIES_CLERKS_EAT if get_tie(town) == OFFICES else 1.0

static func add_bond(town: City, terms: Array) -> void:
	var tie: String = get_tie(town)
	if tie == WORD:
		return
	var way: Dictionary = WAYS[tie]
	var felt: float = float(way["bond"]) + EconomyBalance.TIES_FELT * clampf(TownLaws.get_feeling(town, way["felt"]), -1.0, 1.0)
	if absf(felt) >= 0.05:
		FamilyInitiative.add(terms, felt, str(way["why"]))

static func add_following(governor: City, terms: Array) -> void:
	match get_tie(governor):
		KIN:
			FamilyInitiative.add(terms, EconomyBalance.TIES_KIN_FOLLOWED, "its house is married into yours")
		OFFICES:
			FamilyInitiative.add(terms, -EconomyBalance.TIES_CLERKS_WATCH, "your officers watch over it")

# --- The month ------------------------------------------------------------------------------------------------------------------------

static func get_held(places: Array[Dictionary]) -> Array[City]:
	var held: Array[City] = []
	for place: Dictionary in places.slice(1):
		if Realm.is_held(place["city"]):
			held.append(place["city"])
	return held

# Before the governors and the dues (Realm.get_month_parts): what was answered is done, and each town told how it is bound.
static func prepare(places: Array[Dictionary]) -> void:
	var seat: City = places[0]["city"]
	var towns: Array[City] = get_held(places)
	var way: String = get_way(seat)
	if is_asked(seat) and not seat.realm.has("ties_told"):
		seat.realm["ties_told"] = true
		seat.decisions_opened += 1
	if way == MEETING:
		settle(places)
		meet(seat, towns)
	var free: bool = way == MEETING and seat.construction.day < int(get_state(seat).get("free_until", 0))
	for town: City in towns:
		if way == WORD:
			town.realm.erase("tied")
		else:
			town.realm["tied"] = way
		if free:
			town.realm["dues_free"] = true
		else:
			town.realm.erase("dues_free")

# After the dues: a town that has turned on its kin turns them a little too.
static func judge(places: Array[Dictionary]) -> void:
	if get_way(places[0]["city"]) != KIN:
		return
	var towns: Array[City] = get_held(places)
	for turned: City in towns.filter(Realm.has_just_refused):
		for town: City in towns:
			if town != turned:
				feel(town, -EconomyBalance.TIES_KIN_HEAR)

static func feel(town: City, by: float) -> void:
	town.realm["bond"] = clampf(Realm.get_bond(town) + by, 0.0, 100.0)

# What pulls the towns away from the player that the player could change, added up over all of them: [what, its town].
static func find_ask(towns: Array[City]) -> Array:
	var pulls: Dictionary = {DUES: 0.0, BREAD: 0.0, KEEPER: 0.0}
	var worst: Dictionary = {}
	var most: Dictionary = {}
	for town: City in towns:
		for term: Dictionary in town.realm.get("terms", []):
			var what: String = str({Realm.WHY_DUES: DUES, Realm.WHY_HUNGER: BREAD, Realm.WHY_KEEPER: KEEPER}.get(str(term["reason"]), ""))
			var pull: float = -float(term["weight"])
			if what == "" or pull <= 0.0:
				continue
			pulls[what] += pull
			if pull > float(most.get(what, 0.0)):
				most[what] = pull
				worst[what] = town
	var best: String = DUES
	for what: String in pulls:
		if float(pulls[what]) > float(pulls[best]):
			best = what
	return [] if float(pulls[best]) < EconomyBalance.TIES_ASK_LEAST else [best, worst[best]]

static func meet(seat: City, towns: Array[City]) -> void:
	var ties: Dictionary = get_state(seat)
	var day: int = seat.construction.day
	if ties.has("ask") or day - int(ties["met"]) < EconomyBalance.TIES_MEET_DAYS:
		return
	ties["met"] = day
	var found: Array = find_ask(towns)
	if found.is_empty():
		for town: City in towns:
			feel(town, EconomyBalance.TIES_CONTENT)
		seat.realm["news"] = "The towns met, and had nothing to ask of you."
		return
	ties["ask"] = {"what": found[0], "key": SisterTowns.get_key(found[1]), "town": (found[1] as City).name, "day": day, "answer": ""}
	seat.decisions_opened += 1

# What was answered since last month. Not answered in a season is a refusal.
static func settle(places: Array[Dictionary]) -> void:
	var seat: City = places[0]["city"]
	var ties: Dictionary = get_state(seat)
	if not ties.has("ask"):
		return
	var ask: Dictionary = ties["ask"]
	if str(ask["answer"]) == "" and seat.construction.day - int(ask["day"]) < EconomyBalance.TIES_WAIT_DAYS:
		return
	ties.erase("ask")
	var done: bool = str(ask["answer"]) == GRANT and give(places, ask)
	for town: City in get_held(places):
		feel(town, EconomyBalance.TIES_GRANTED if done else -EconomyBalance.TIES_REFUSED)
	seat.settlement.record("met_%d" % seat.construction.day, ("The towns met and asked for %s, and were given it" if done else "The towns met and asked for %s, and went home without it") % describe_ask(ask))

static func give(places: Array[Dictionary], ask: Dictionary) -> bool:
	var seat: City = places[0]["city"]
	if ask["what"] == DUES:
		get_state(seat)["free_until"] = seat.construction.day + EconomyBalance.TIES_FREE_DAYS
		return true
	for place: Dictionary in places.slice(1):
		var town: City = place["city"]
		if SisterTowns.get_key(town) != str(ask["key"]) or not Realm.is_held(town):
			continue
		if ask["what"] == KEEPER:
			if TownSteward.is_kept(town):
				TownSteward.vacate(town, "The meeting of the towns asked you to take its keeper away.")
			return true
		var food: int = mini(SisterTowns.get_spare(seat, "food"), ceili(Realm.get_month_food(town) * EconomyBalance.TIES_BREAD_MONTHS))
		if food <= 0:
			return false
		seat.remove_resource("food", food, "sister_town")
		(town.trade.sisters.get_or_add("carts", []) as Array).append({"from": seat.name, "goods": {"food": food}, "arrives": town.construction.day + SisterTowns.get_days(places[0], place)})
		return true
	return false

static func describe_ask(ask: Dictionary) -> String:
	match str(ask["what"]):
		DUES:
			return "two years without dues"
		BREAD:
			return "bread for %s" % ask["town"]
	return "another keeper for %s" % ask["town"]

# --- Deciding ---------------------------------------------------------------------------------------------------------------------------

static func choose(seat: City, way: String) -> void:
	if not may_change(seat) or not WAYS.has(way):
		return
	var was: String = get_way(seat)
	seat.realm["ties"] = {"way": way, "since": seat.construction.day, "met": seat.construction.day}
	if way == was:
		return
	TownLaws.feel_as(seat, WAYS[way]["felt"], EconomyBalance.SAY_FELT, "what holds the realm together", -EconomyBalance.TIES_SENT_HOME if was == MEETING else 0.0)
	seat.settlement.record("ties_%d" % seat.construction.day, "It was settled what holds the towns together: %s" % str(WAYS[way]["name"]).to_lower())

# {"do": "ties", "way"} or {"do": "ties_answer", "answer"} (Realm.act). An answer reaches the towns with the month's carts.
static func act(seat: City, option: Dictionary) -> void:
	match str(option.get("do", "")):
		"ties":
			choose(seat, str(option.get("way", "")))
		"ties_answer":
			if get_state(seat).has("ask") and str(option.get("answer", "")) in [GRANT, REFUSE]:
				get_state(seat)["ask"]["answer"] = option["answer"]

static func is_asked(seat: City) -> bool:
	return is_open(seat) and int(seat.realm.get("people", 0)) >= EconomyBalance.TIES_ASKED and get_state(seat).is_empty()

static func has_unanswered(seat: City) -> bool:
	return str((get_state(seat).get("ask", {}) as Dictionary).get("answer", "-")) == ""

# What a leader with these beliefs does (TownRule.settle_the_city).
static func rule(seat: City, beliefs: Dictionary) -> String:
	if has_unanswered(seat):
		var answer: String = GRANT if TownRule.will(beliefs, NO_FELT) >= 0.0 else REFUSE
		act(seat, {"do": "ties_answer", "answer": answer})
		return "ties_" + answer
	if not is_asked(seat):
		return ""
	var best: String = WORD
	var most: float = -INF
	for way: String in WAYS:
		var liked: float = TownLaws.get_feeling(seat, WAYS[way]["felt"]) + TownRule.will(beliefs, WAYS[way]["felt"])
		if liked > most:
			best = way
			most = liked
	choose(seat, best)
	return "ties_" + best

# --- What the player reads ------------------------------------------------------------------------------------------------------------

static func get_buttons(seat: City, asked: bool = false) -> Array:
	var buttons: Array = []
	for way: String in WAYS:
		if way != get_way(seat) or asked:
			buttons.append({"text": WAYS[way]["name"], "detail": WAYS[way]["means"], "action": {"action": "realm", "do": "ties", "way": way}})
	return buttons

static func get_answers(seat: City) -> Array:
	var ask: Dictionary = get_state(seat)["ask"]
	var cost: String = "No town pays dues until then."
	if ask["what"] == BREAD:
		var spare: int = SisterTowns.get_spare(seat, "food")
		cost = "From this town's store, which can spare %s food." % TakenTown.format_people(spare) if spare > 0 else "This town's store has none to spare: carts must be found by the month's end, or it counts as a refusal."
	elif ask["what"] == KEEPER:
		cost = "The family there loses its post, and you name another."
	return [{"text": "Grant it", "detail": cost + " Every town is closer to you for it.", "action": {"action": "realm", "do": "ties_answer", "answer": GRANT}},
		{"text": "Send them home without it", "detail": "Every town holds it against you.", "action": {"action": "realm", "do": "ties_answer", "answer": REFUSE}}]

static func get_notices(seat: City) -> Array[Dictionary]:
	if has_unanswered(seat):
		return [{"priority": 86, "title": "The towns have met, and ask for %s" % describe_ask(get_state(seat)["ask"]), "lines": ["It is what pulls most of them away from you.", "No answer in a season is an answer."], "buttons": get_answers(seat)}]
	if not is_asked(seat):
		return []
	return [{"priority": 84, "title": "What holds the realm together?", "lines": ["You are %d towns and %s people now, and most of them have never seen you." % [int(seat.realm["towns"]), TakenTown.format_people(int(seat.realm["people"]))], "It can be settled again in %d years." % (EconomyBalance.TIES_KEEP_DAYS / Calendar.DAYS_PER_YEAR)], "buttons": get_buttons(seat, true)}]

static func get_blocks(seat: City) -> Array:
	if not is_open(seat):
		return []
	var ties: Dictionary = get_state(seat)
	var lines: Array = [WAYS[get_way(seat)]["means"]]
	if int(ties.get("free_until", 0)) > seat.construction.day:
		lines.append("No town pays dues for %d more months: the meeting asked for it." % ceili(float(int(ties["free_until"]) - seat.construction.day) / Calendar.DAYS_PER_MONTH))
	if ties.has("ask"):
		lines.append("The meeting asked for %s." % describe_ask(ties["ask"]))
	elif get_way(seat) == MEETING:
		lines.append("The towns meet again in %d months." % maxi(1, ceili(float(int(ties["met"]) + EconomyBalance.TIES_MEET_DAYS - seat.construction.day) / Calendar.DAYS_PER_MONTH)))
	return [{"kind": "heading", "text": "What holds the realm together"}, {"kind": "card", "title": WAYS[get_way(seat)]["name"], "lines": lines, "buttons": get_buttons(seat) if may_change(seat) else []}]
