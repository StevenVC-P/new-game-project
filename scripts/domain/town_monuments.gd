class_name TownMonuments
extends RefCounted

# What a town sets in stone, and what that makes of its children (owner, 2026-12-30; docs/MONUMENTS.md). A year people name
# (YearNames) can be given a stone. What happened is a fact; what the stone says it meant is the player's to settle.
#
# - Where one comes from. Families who lived through a year that weighs on them ask for it, soon after.
# - What it does. Its words are one more thing the town lives by (LivedBy): those who fare well beside it come to believe
#   them, and the hungry turn against them. The more stones a town has, the less each is looked at.
# - What time does. The words wear. While they can be read faintly the children ask to have them cut again, or cut otherwise,
#   for they may not believe what their grandparents did. Left alone, a stone goes on standing with no one able to say what
#   for, and is wondered at. Wood rots and is gone.
# - What others do. Soldiers who take a town throw down what it raised to its wars and its laws.
#
# Kept in City.product_lines["monuments"]: {"list": [{"id", "event" (the year's name), "year", "group", "says", "words" [{"day",
# "says"}], "at", "day", "cut" (day its words were last cut), "form", "by" (the name of who asked), "lost" (day, -1 standing),
# "how"}], "next" (id), "asked" [years already asked about], "ask" {"kind", "day", "family", ...}, "quiet" (the day the next may
# come), "seen" (the last day looked over for soldiers), "news" {"day", "lines"}}.

const PART: String = "monuments"
const KEY: String = "monuments"

const RAISE: String = "raise"
const WORDS: String = "words"

const LOSS: String = "loss"
const WON: String = "won"
const LOST: String = "lost"
const ORDER: String = "order"
const LEAVING: String = "leaving"
const KIN: String = "kin"
const FEUD: String = "feud"
const GONE: String = "gone"
const WORK: String = "work"

# What kind of year it was, by the picture that goes with its name.
const GROUPS: Dictionary = {"fire": LOSS, "fever": LOSS, "drought": LOSS, "flood": LOSS, "snow": LOSS, "hunger": LOSS, "battle": WON, "raid": WON, "lost": LOST,
	"oath": ORDER, "gates": ORDER, "leaving": LEAVING, "wedding": KIN, "feud": FEUD, "feast": KIN, "building": WORK, "wagons": WORK, "coin": WORK, "craft": WORK}

# Kinds of event (YearNames.KINDS) whose picture says too little.
const GROUPS_OF_KIND: Dictionary = {"way_gone_": GONE}

# What the same year can be said to have meant. "felt" is what it teaches, as a law's is.
const READINGS: Dictionary = {
	LOSS: {
		"names": {"words": "Say their names", "sign": "names", "felt": {"ancestral": 0.5, "close_knit": 0.4, "elder_reverence": 0.2, "worldly": -0.3}},
		"store": {"words": "Lay by, for it comes again", "sign": "sheaf", "felt": {"thrifty": 0.5, "common_stores": 0.4, "cautious": 0.4, "lavish": -0.3, "daring": -0.2}},
		"spring": {"words": "We were still here in spring", "sign": "sun", "felt": {"hopeful": 0.5, "proud": 0.4, "rooted": 0.2, "fatalistic": -0.4}},
	},
	WON: {
		"glory": {"words": "They came, and they ran", "sign": "sword", "felt": {"martial": 0.5, "proud": 0.4, "conquerors": 0.2, "peaceable": -0.4}},
		"watch": {"words": "Keep the watch", "sign": "shield", "felt": {"defenders": 0.5, "communal_labor": 0.3, "cautious": 0.2, "conquerors": -0.3}},
		"never": {"words": "Let no child see this", "sign": "branch", "felt": {"peaceable": 0.5, "charitable": 0.2, "pragmatic": 0.2, "martial": -0.5}},
	},
	LOST: {
		"back": {"words": "What was ours will be ours", "sign": "sword", "felt": {"martial": 0.4, "honor_bound": 0.5, "clannish": 0.3, "peaceable": -0.3, "welcoming": -0.3}},
		"bent": {"words": "We bent, and we live", "sign": "branch", "felt": {"pragmatic": 0.5, "adaptable": 0.4, "peaceable": 0.2, "honor_bound": -0.3, "proud": -0.3}},
		"dead": {"words": "They stood here", "sign": "names", "felt": {"ancestral": 0.5, "close_knit": 0.3, "defenders": 0.3, "worldly": -0.3}},
	},
	ORDER: {
		"law": {"words": "One word for all", "sign": "scales", "felt": {"lawful": 0.5, "egalitarian": 0.4, "free_spirited": -0.3, "hierarchical": -0.2}},
		"rule": {"words": "Honour those who lead", "sign": "crown", "felt": {"hierarchical": 0.5, "deferential": 0.4, "self_governing": -0.4, "egalitarian": -0.3}},
		"asked": {"words": "We asked, and were heard", "sign": "hands", "felt": {"self_governing": 0.5, "reformist": 0.4, "deferential": -0.4}},
	},
	LEAVING: {
		"road": {"words": "The road is open", "sign": "wheel", "felt": {"wanderlust": 0.5, "daring": 0.4, "leave_the_nest": 0.2, "rooted": -0.3}},
		"stay": {"words": "We are those who stayed", "sign": "tree", "felt": {"rooted": 0.5, "traditionalist": 0.3, "insular": 0.2, "wanderlust": -0.4}},
		"kin": {"words": "One blood, two hearths", "sign": "hands", "felt": {"close_knit": 0.5, "sharing": 0.3, "each_to_their_own": -0.3}},
	},
	KIN: {
		"table": {"words": "There is room at the table", "sign": "hands", "felt": {"welcoming": 0.5, "sharing": 0.4, "clannish": -0.4, "acquisitive": -0.2}},
		"house": {"words": "Remember which houses these were", "sign": "crown", "felt": {"hierarchical": 0.4, "clannish": 0.4, "proud": 0.3, "egalitarian": -0.3}},
		"feast": {"words": "Dance here", "sign": "sun", "felt": {"festive": 0.5, "hopeful": 0.4, "austere": -0.4, "industrious": -0.2}},
	},
	FEUD: {
		"cost": {"words": "Count what this cost us", "sign": "branch", "felt": {"peaceable": 0.5, "charitable": 0.3, "honor_bound": -0.4, "clannish": -0.2}},
		"side": {"words": "Know whose side you are on", "sign": "sword", "felt": {"clannish": 0.5, "honor_bound": 0.4, "welcoming": -0.3, "peaceable": -0.3}},
		"judge": {"words": "Let a judge settle it", "sign": "scales", "felt": {"lawful": 0.5, "deferential": 0.3, "free_spirited": -0.3, "self_reliant": -0.2}},
	},
	GONE: {
		"ask": {"words": "Ask them while they live", "sign": "hands", "felt": {"teachers": 0.5, "elder_reverence": 0.4, "self_reliant": -0.2}},
		"lost": {"words": "There was a better way than ours", "sign": "hammer", "felt": {"keepers_of_craft": 0.5, "traditionalist": 0.4, "reformist": -0.3, "expedient": -0.2}},
		"on": {"words": "We found another way", "sign": "sun", "felt": {"curious": 0.5, "reformist": 0.4, "adaptable": 0.2, "traditionalist": -0.4}},
	},
	WORK: {
		"made": {"words": "Our hands made this", "sign": "hammer", "felt": {"industrious": 0.5, "keepers_of_craft": 0.4, "proud": 0.2, "leisurely": -0.3}},
		"gain": {"words": "Whoever dares, eats", "sign": "coin", "felt": {"acquisitive": 0.5, "coin_minded": 0.4, "daring": 0.3, "sharing": -0.3, "old_ways": -0.2}},
		"gate": {"words": "Strangers brought us this", "sign": "wheel", "felt": {"cosmopolitan": 0.5, "curious": 0.3, "welcoming": 0.3, "insular": -0.4}},
	},
}
# What a stone no one can read teaches.
const WONDER: Dictionary = {"ancestral": 0.3, "omen_watchers": 0.3, "traditionalist": 0.2}

# The poorest first. A town raises the best its size and its common store allow; field stones cost nothing.
const FORMS: Array[String] = ["cairn", "post", "stone", "pillar", "figure"]
const FORM_NAMES: Dictionary = {"cairn": "a cairn", "post": "a carved post", "stone": "a standing stone", "pillar": "a pillar", "figure": "a figure in stone"}

const FRESH: int = 0
const FAINT: int = 1
const OLD: int = 2

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city)

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_list(city: City) -> Array:
	return get_state(city).get("list", [])

static func get_standing(city: City) -> Array:
	return get_list(city).filter(func(one: Dictionary) -> bool: return int(one["lost"]) < 0)

static func get_one(city: City, id: int) -> Dictionary:
	for one: Dictionary in get_list(city):
		if int(one["id"]) == id:
			return one
	return {}

static func get_reading(one: Dictionary, says: String = "") -> Dictionary:
	return READINGS[one["group"]][says if says != "" else one["says"]]

# How far its words have worn.
static func get_wear(city: City, one: Dictionary) -> int:
	var years: float = float(city.construction.day - int(one["cut"])) / Calendar.DAYS_PER_YEAR
	return clampi(int(years / float(EconomyBalance.MONUMENT_LASTS[one["form"]])), FRESH, OLD)

static func get_readable(city: City) -> Array:
	return get_standing(city).filter(func(one: Dictionary) -> bool: return get_wear(city, one) < OLD)

static func get_most(city: City) -> int:
	return mini(EconomyBalance.MONUMENTS_MOST, 1 + TownQuarters.get_town_families(city) / EconomyBalance.MONUMENTS_PER)

# "the stone to the year of the fire"
static func get_title(one: Dictionary) -> String:
	return "the %s to %s" % [{"figure": "statue"}.get(one["form"], one["form"]), one["event"]]

# --- What it does (LivedBy.get_institutions) ----------------------------------------------------------------------------------

static func get_institutions(city: City) -> Array:
	if not is_on(city):
		return []
	var standing: Array = get_standing(city)
	var weight: float = 1.0 / (1.0 + EconomyBalance.MONUMENT_CROWDS * maxf(0.0, standing.size() - 1.0))
	return standing.map(func(one: Dictionary) -> Dictionary:
		var wear: int = get_wear(city, one)
		return {"name": get_title(one) if wear < OLD else "the stone no one can read", "felt": get_reading(one)["felt"] if wear < OLD else WONDER, "weight": weight * (EconomyBalance.MONUMENT_FAINT if wear == FAINT else 1.0)})

# --- Month by month ----------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	if get_state(city).is_empty():
		city.product_lines[KEY] = {"list": [], "next": 1, "asked": [], "quiet": 0, "seen": city.construction.day}
	var state: Dictionary = get_state(city)
	var today: int = city.construction.day
	weather(city)
	if today - int(state["seen"]) >= Calendar.DAYS_PER_YEAR:
		mind_the_soldiers(city, state)
	if is_loud(city):
		if today - int(state["ask"]["day"]) >= EconomyBalance.PETITION_EXPIRY_DAYS * 2:
			close(city)
		return
	if today < int(state["quiet"]):
		return
	var ask: Dictionary = find_words(city)
	if ask.is_empty():
		ask = find_year(city, state)
	if not ask.is_empty():
		ask["day"] = today
		state["ask"] = ask

static func is_loud(city: City) -> bool:
	return not (get_state(city).get("ask", {}) as Dictionary).is_empty()

# What is asked goes unanswered, or has been answered. A year isn't asked about twice, nor the same worn words.
static func close(city: City) -> void:
	var state: Dictionary = get_state(city)
	var ask: Dictionary = state["ask"]
	if ask["kind"] == RAISE:
		(state["asked"] as Array).append(int(ask["year"]))
	else:
		var one: Dictionary = get_one(city, int(ask["id"]))
		if not one.is_empty():
			one["let"] = city.construction.day
	state.erase("ask")
	state["quiet"] = city.construction.day + EconomyBalance.MONUMENT_ASKS_EVERY

# What wind and rain do. A town keeps a few stones no one can read; the oldest beyond that go into somebody's wall.
static func weather(city: City) -> void:
	for one: Dictionary in get_standing(city):
		if get_wear(city, one) < OLD or one.get("old", false):
			continue
		if one["form"] == "post":
			lose(city, one, "rotted where it stood")
			continue
		one["old"] = true
		city.settlement.record("monument_old_%d" % int(one["id"]), "No one was left who could read %s" % get_title(one))
	var old: Array = get_standing(city).filter(func(one: Dictionary) -> bool: return one.get("old", false))
	if old.size() > EconomyBalance.MONUMENTS_OLD:
		lose(city, old[0], "was taken for its stone, and went into a wall")

# Soldiers who took the town since it was last looked at.
static func mind_the_soldiers(city: City, state: Dictionary) -> void:
	var since: int = int(state["seen"])
	state["seen"] = city.construction.day
	if not RealmTelling.get_events(city).any(func(event: Dictionary) -> bool: return int(event["day"]) > since and str(event["key"]).begins_with("passed_to_")):
		return
	for one: Dictionary in get_readable(city):
		if one["group"] in [WON, ORDER, LOST]:
			lose(city, one, "was thrown down by the soldiers who took the town")

static func lose(city: City, one: Dictionary, how: String) -> void:
	one["lost"] = city.construction.day
	one["how"] = how
	set_ground(city, one["at"], false)
	city.settlement.record("monument_lost_%d" % int(one["id"]), "%s %s" % [TownHalls.capitalize(get_title(one)), how])
	if is_loud(city) and int(get_state(city)["ask"].get("id", -1)) == int(one["id"]):
		close(city)

# --- What is asked ---------------------------------------------------------------------------------------------------------

# A year of late that weighs on the town, and hasn't been asked about.
static func find_year(city: City, state: Dictionary) -> Dictionary:
	if get_readable(city).size() >= get_most(city):
		return {}
	var this_year: int = city.construction.day / Calendar.DAYS_PER_YEAR
	# Where people love a monument, or live with their dead, less will do.
	var least: float = EconomyBalance.MONUMENT_LEAST - EconomyBalance.MONUMENT_LOVED * YearNames.get_part_holding(city, ["monument_makers", "ancestral"], {})
	var best: Dictionary = {}
	for entry: Dictionary in city.year_tale.get("past", []):
		var called: Dictionary = entry.get("called", {})
		if called.is_empty() or this_year - int(entry["year"]) > EconomyBalance.MONUMENT_SOON or float(called["weight"]) < float(best.get("weight", 0.0)) or (state["asked"] as Array).has(int(entry["year"])):
			continue
		var group: String = get_group(called)
		# A second fever is only worth a second stone if it was far the worse.
		if float(called["weight"]) < least + (EconomyBalance.MONUMENT_AGAIN if has_group(city, group) else 0.0):
			continue
		var asker: Household = find_asker(city, group)
		if asker != null:
			best = {"kind": RAISE, "year": int(entry["year"]), "event": str(called["name"]), "group": group, "weight": float(called["weight"]), "family": asker.id}
	return best

static func has_group(city: City, group: String) -> bool:
	return get_readable(city).any(func(one: Dictionary) -> bool: return one["group"] == group)

static func get_group(called: Dictionary) -> String:
	for start: String in GROUPS_OF_KIND:
		if (YearNames.KINDS[start] as Array).has(called.get("name", "")):
			return GROUPS_OF_KIND[start]
	return str(GROUPS.get(called.get("scene", ""), WORK))

# Whoever feels the most for any of what might be said of such a year; null unless some feel for it at all.
static func find_asker(city: City, group: String) -> Household:
	var best: Household = null
	var most: float = 0.0
	var count: int = 0
	for household: Household in city.households:
		var lean: float = get_strongest(household, group)
		if lean > 0.0:
			count += 1
		if lean > most:
			most = lean
			best = household
	return best if count >= EconomyBalance.MONUMENT_ASKERS else null

static func get_strongest(household: Household, group: String) -> float:
	var most: float = 0.0
	for says: String in READINGS[group]:
		most = maxf(most, TownTenure.get_lean(household, READINGS[group][says]["felt"]))
	return most

# A stone whose words are going, or are no longer what the town believes.
static func find_words(city: City) -> Dictionary:
	for one: Dictionary in get_readable(city):
		var today: int = city.construction.day
		var is_faint: bool = get_wear(city, one) == FAINT and int(one.get("let", -1)) < int(one["cut"]) + int(EconomyBalance.MONUMENT_LASTS[one["form"]]) * Calendar.DAYS_PER_YEAR
		var other: String = get_best_reading(city, one["group"])
		var has_turned: bool = other != one["says"] and get_feeling(city, one["group"], one["says"]) < EconomyBalance.MONUMENT_TURNED and today - maxi(int(one["cut"]), int(one.get("let", -1))) >= EconomyBalance.MONUMENT_TURNS_AFTER * Calendar.DAYS_PER_YEAR
		if not is_faint and not has_turned:
			continue
		var asker: Household = null
		var most: float = -INF
		for household: Household in city.households:
			var lean: float = TownTenure.get_lean(household, get_reading(one, other)["felt"]) + (0.05 if household.generation > 0 else 0.0)
			if lean > most:
				most = lean
				asker = household
		return {"kind": WORDS, "id": int(one["id"]), "why": "turned" if has_turned else "faint", "other": other if other != one["says"] else "", "family": asker.id}
	return {}

static func get_feeling(city: City, group: String, says: String) -> float:
	return TownLaws.get_feeling(city, READINGS[group][says]["felt"])

# What most of the town would have it say, with a leader's own `beliefs` weighed in if there are any.
static func get_best_reading(city: City, group: String, beliefs: Dictionary = {}) -> String:
	var best: String = ""
	var most: float = -INF
	for says: String in READINGS[group]:
		var worth: float = get_feeling(city, group, says) + (TownRule.will(beliefs, READINGS[group][says]["felt"]) if not beliefs.is_empty() else 0.0)
		if worth > most:
			most = worth
			best = says
	return best

# --- What the player answers -------------------------------------------------------------------------------------------------

# {"action": "monuments", "do": a reading, "again", "let" or "down"} (main).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city) or not is_loud(city):
		return
	var ask: Dictionary = get_state(city)["ask"]
	var what: String = str(option.get("do", "let"))
	var line: String = ""
	if ask["kind"] == RAISE:
		if (READINGS[ask["group"]] as Dictionary).has(what):
			var one: Dictionary = raise(city, ask, what)
			line = "%s went up: \"%s.\"" % [TownHalls.capitalize(get_title(one)), get_reading(one)["words"]]
		else:
			line = "Nothing was raised to %s. Those who were there will tell it their own way, while they can." % ask["event"]
			for household: Household in city.households:
				if get_strongest(household, ask["group"]) > 0.0:
					city.social.adjust_trust(household, -EconomyBalance.MONUMENT_REFUSED, "a stone the town would not raise")
	else:
		var one: Dictionary = get_one(city, int(ask["id"]))
		if one.is_empty():
			close(city)
			return
		if what == "again" or (READINGS[one["group"]] as Dictionary).has(what):
			line = recut(city, one, one["says"] if what == "again" else what)
		elif what == "down":
			TownLaws.feel_as(city, get_reading(one)["felt"], -EconomyBalance.MONUMENT_TRUST, "a stone taken down")
			lose(city, one, "was taken down")
			line = "%s was taken down. For a while people still walked round where it had been." % TownHalls.capitalize(get_title(one))
		else:
			line = "%s was left to the weather." % TownHalls.capitalize(get_title(one))
	if is_loud(city):
		close(city)
	get_state(city)["news"] = {"day": city.construction.day, "lines": [line]}

static func raise(city: City, ask: Dictionary, says: String) -> Dictionary:
	var state: Dictionary = get_state(city)
	var form: String = choose_form(city)
	pay(city, form)
	var today: int = city.construction.day
	var at: Vector2i = find_ground(city)
	var one: Dictionary = {"id": int(state["next"]), "event": ask["event"], "year": int(ask["year"]), "group": ask["group"], "says": says, "words": [{"day": today, "says": says}],
		"at": at, "day": today, "cut": today, "form": form, "by": city.get_household_label(int(ask["family"])), "lost": -1, "how": ""}
	state["next"] = int(state["next"]) + 1
	(state["list"] as Array).append(one)
	set_ground(city, at, true)
	city.settlement.record("monument_%d" % int(one["id"]), "%s was raised to %s, and it says \"%s\"" % [TownHalls.capitalize(FORM_NAMES[form]), one["event"], get_reading(one)["words"]])
	TownLaws.feel_as(city, get_reading(one)["felt"], EconomyBalance.MONUMENT_TRUST, "what the stone says")
	return one

# The same stone with its words cut again, or with others. A rotting post is replaced by the best the town can now raise.
static func recut(city: City, one: Dictionary, says: String) -> String:
	var before: String = one["says"]
	if one["form"] == "post":
		one["form"] = choose_form(city)
		pay(city, one["form"])
	one["cut"] = city.construction.day
	one["says"] = says
	(one["words"] as Array).append({"day": city.construction.day, "says": says})
	if says == before:
		city.settlement.record("monument_cut_%d_%d" % [int(one["id"]), city.construction.day], "The words on %s were cut again" % get_title(one))
		return "The words on %s were cut again: \"%s.\"" % [get_title(one), get_reading(one)["words"]]
	TownLaws.feel_as(city, get_reading(one, before)["felt"], -EconomyBalance.MONUMENT_TRUST, "words cut away")
	TownLaws.feel_as(city, get_reading(one)["felt"], EconomyBalance.MONUMENT_TRUST, "what the stone says")
	city.settlement.record("monument_cut_%d_%d" % [int(one["id"]), city.construction.day], "Where %s had said \"%s\", it was made to say \"%s\"" % [get_title(one), get_reading(one, before)["words"], get_reading(one)["words"]])
	return "%s had said \"%s.\" Now it says \"%s.\"" % [TownHalls.capitalize(get_title(one)), get_reading(one, before)["words"], get_reading(one)["words"]]

# What a leader of these beliefs would answer (TownRule).
static func choose(city: City, beliefs: Dictionary = {}) -> String:
	var ask: Dictionary = get_state(city)["ask"]
	var group: String = ask["group"] if ask["kind"] == RAISE else get_one(city, int(ask["id"]))["group"]
	var best: String = get_best_reading(city, group, beliefs)
	if ask["kind"] == RAISE:
		return best
	return "again" if best == get_one(city, int(ask["id"]))["says"] else best

# --- Stone and ground --------------------------------------------------------------------------------------------------------

static func choose_form(city: City) -> String:
	for index: int in range(FORMS.size() - 1, 0, -1):
		var form: String = FORMS[index]
		var cost: Dictionary = EconomyBalance.MONUMENT_COST[form]
		if city.settlement.stage >= int(EconomyBalance.MONUMENT_FROM[form]) and cost.keys().all(func(good: String) -> bool: return TownLedger.get_community(city, good) >= int(cost[good])):
			return form
	return FORMS[0]

static func pay(city: City, form: String) -> void:
	for good: String in EconomyBalance.MONUMENT_COST[form]:
		city.remove_resource(good, int(EconomyBalance.MONUMENT_COST[form][good]), "monument")

# Open ground by the heart with room round it, clear of the others and of the plough. (-1, -1) if there is none.
static func find_ground(city: City) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	if not city.construction.has_map():
		return best
	var heart: Vector2i = city.logistics.stockpile_tile if city.logistics.stockpile_tile.x >= 0 else city.logistics.map_size() / 2
	var least: float = INF
	var reach: int = EconomyBalance.MONUMENT_REACH
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var at: Vector2i = heart + Vector2i(x, y)
			if not KeptCatch.is_open(city, at) or get_list(city).any(func(one: Dictionary) -> bool: return ((one["at"] as Vector2i) - at).length_squared() < EconomyBalance.MONUMENTS_APART * EconomyBalance.MONUMENTS_APART):
				continue
			var worth: float = Vector2(x, y).length() + (4.0 if bool(city.local_map[at.y][at.x].get("is_fertile", false)) else 0.0)
			for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				worth += 0.0 if KeptCatch.is_open(city, at + side) else 2.0
			if worth < least:
				least = worth
				best = at
	return best

static func set_ground(city: City, at: Vector2i, taken: bool) -> void:
	if at.x >= 0:
		city.construction.set_occupied([at], taken)
		city.logistics.mark_layout_changed()

# What the map shows of them, to know when to draw it again.
static func get_look(city: City) -> Array:
	return get_list(city).map(func(one: Dictionary) -> Array: return [one["at"], one["form"], one["says"], one["lost"], get_wear(city, one)])

# --- What the player reads ----------------------------------------------------------------------------------------------------

static func describe_felt(felt: Dictionary) -> String:
	var name: Callable = func(value: String) -> String: return CultureValues.get_display_name(value).to_lower()
	var toward: Array = felt.keys().filter(func(value: String) -> bool: return float(felt[value]) > 0.0).map(name)
	var against: Array = felt.keys().filter(func(value: String) -> bool: return float(felt[value]) < 0.0).map(name)
	return "Teaches %s; against %s." % [", ".join(toward), ", ".join(against)]

static func describe_support(city: City, group: String, says: String) -> String:
	var support: float = get_feeling(city, group, says)
	if support >= 0.12:
		return "Most would say so."
	if support >= 0.03:
		return "More would say so than not."
	return "They are split over it." if support > -0.03 else "More would not say so."

static func make_button(city: City, group: String, says: String, start: String = "") -> Dictionary:
	return {"text": "%s\"%s\"" % [start, READINGS[group][says]["words"]], "detail": "%s %s" % [describe_felt(READINGS[group][says]["felt"]), describe_support(city, group, says)], "action": {"action": "monuments", "do": says}}

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var state: Dictionary = get_state(city)
	var news: Dictionary = state.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "Set in stone", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	if not is_loud(city):
		return cards
	var ask: Dictionary = state["ask"]
	var name: String = city.get_household_label(int(ask["family"]))
	var buttons: Array = []
	if ask["kind"] == RAISE:
		for says: String in READINGS[ask["group"]]:
			buttons.append(make_button(city, ask["group"], says))
		buttons.append({"text": "Raise nothing", "detail": "Those who asked trust you a little less.", "action": {"action": "monuments", "do": "let"}})
		var form: String = choose_form(city)
		var cost: Dictionary = EconomyBalance.MONUMENT_COST[form]
		cards.append({"title": "%s asks for a stone to %s" % [name, ask["event"]], "lines": ["\"We were there. Put something up while we can still say what it should tell them.\"",
			"It would be %s, %s." % [FORM_NAMES[form], "of stones from the fields, and costs nothing" if cost.is_empty() else "for %s" % ", ".join(cost.keys().map(func(good: String) -> String: return "%d %s" % [int(cost[good]), good.replace("_", " ")]))],
			"What it says is what the children will be told. Those who live well beside it come to believe it."], "buttons": buttons, "alert": false})
		return cards
	var one: Dictionary = get_one(city, int(ask["id"]))
	var since: int = int(one["day"]) / Calendar.DAYS_PER_YEAR + 1
	var turned: bool = ask["why"] == "turned"
	if not turned:
		buttons.append({"text": "Cut the same words again", "detail": describe_support(city, one["group"], one["says"]), "action": {"action": "monuments", "do": "again"}})
	if str(ask["other"]) != "":
		buttons.append(make_button(city, one["group"], ask["other"], "Cut "))
	buttons.append({"text": "Leave it as it is" if turned else "Let it weather", "detail": "" if turned else "In time no one will know what it was for.", "action": {"action": "monuments", "do": "let"}})
	if turned:
		buttons.append({"text": "Take it down", "detail": "Those who still hold with it won't forget that.", "action": {"action": "monuments", "do": "down"}})
	cards.append({"title": "%s asks about %s" % [name, get_title(one)], "lines": ["\"%s\"" % ("My grandmother may have thought so. We walk past it every day, and we don't." if turned else "The children put their fingers in the letters and make up what it says."),
		"It has stood since year %d, and says \"%s.\"" % [since, get_reading(one)["words"]]], "buttons": buttons, "alert": false})
	return cards

# "raised in year 7 and says ..." with what it said before.
static func describe(city: City, one: Dictionary) -> String:
	var words: Array = one["words"]
	var told: Array[String] = []
	var last: String = ""
	for cut: Dictionary in words:
		if cut["says"] != last:
			told.append("%s \"%s\"" % ["it said" if told.is_empty() else "from year %d," % (int(cut["day"]) / Calendar.DAYS_PER_YEAR + 1), get_reading(one, cut["says"])["words"]])
			last = cut["says"]
	var start: String = "%s, raised in year %d for %s" % [TownHalls.capitalize(get_title(one)), int(one["day"]) / Calendar.DAYS_PER_YEAR + 1, one["by"]]
	if int(one["lost"]) >= 0:
		return "%s: %s. In year %d it %s." % [start, "; ".join(told), int(one["lost"]) / Calendar.DAYS_PER_YEAR + 1, one["how"]]
	if get_wear(city, one) == OLD:
		return "A stone from year %d. No one can say what it was for." % (int(one["day"]) / Calendar.DAYS_PER_YEAR + 1)
	return "%s: %s%s" % [start, "; ".join(told) if told.size() > 1 else "\"%s\"" % get_reading(one)["words"], ". The words are wearing away." if get_wear(city, one) == FAINT else "."]

static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_list(city).is_empty():
		return []
	var lines: Array = get_standing(city).map(func(one: Dictionary) -> String: return describe(city, one))
	var muted: Array = get_list(city).filter(func(one: Dictionary) -> bool: return int(one["lost"]) >= 0).slice(-EconomyBalance.MONUMENTS_TOLD).map(func(one: Dictionary) -> String: return describe(city, one))
	return [{"kind": "card", "title": "Set in stone", "lines": lines if not lines.is_empty() else ["Nothing stands today."], "muted": muted, "columns": 1}]

# For the ground panel: what stands on this tile. "" for nothing.
static func describe_at(city: City, tile: Vector2i) -> String:
	for one: Dictionary in get_standing(city):
		if one["at"] == tile:
			return get_title(one) + ": \"%s\"" % get_reading(one)["words"] if get_wear(city, one) < OLD else "a stone no one can read"
	return ""
