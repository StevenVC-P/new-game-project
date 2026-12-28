class_name YearTale
extends RefCounted

# What a year came to, and through whom (docs/MIDDLE_YEARS.md; the switch "year_tale", on by default).
# At each year's end the Overview tells the player who fed the town, whose hands it could least spare,
# what became of its woods, what the player's own decisions did, and how much of the stores is the
# player's to govern. Every figure is counted, and nothing here changes the town.
#
# Saved in City.year_tale: "start" (the figures when the year began), "made" ({good: {family id: units}}),
# "did" ({what the player's decisions came to: times}), "past" ([{year, lines}], oldest first),
# "called" on a year of "past" is what the town remembers it by (YearNames),
# "last_made" ({good: units}, the year before) and "read" (whether the latest has been put away).

const SWITCH: String = "year_tale"
const GOODS: Array[String] = ["food", "wood", "tools"]
const MADE_LINES: Dictionary = {"food": "%s fed more of the town than anyone: %d of every 100 food came from that family's work.", "wood": "%s cut the most wood, %d of every 100 loads.", "tools": "%s made the most tools, %d of every 100."}
const ALONE_LINES: Dictionary = {
	"food": "%s grew or caught %d of every 100 food. The rest of the town is advised to be polite.",
	"wood": "%s brought in %d of every 100 loads of wood. If that back gives out, so do the hearths.",
	"tools": "%s made %d of every 100 tools. Nobody has mentioned this to them, in case they ask for something.",
}
const QUIET_LINES: Array[String] = [
	"Nothing much happened, which took a great deal of work.",
	"No one will sing about this year. Several people slept well in it.",
	"The oldest among them called it a fair year, and could not be got to say more.",
]

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH) and TownCompact.is_set(city)

# --- Counting ---------------------------------------------------------------------------------------

static func note_made(city: City, household: Household, good: String, units: int) -> void:
	if city.year_tale.is_empty() or not GOODS.has(good):
		return
	var made: Dictionary = city.year_tale["made"]
	if not made.has(good):
		made[good] = {}
	made[good][household.id] = int(made[good].get(household.id, 0)) + units

static func note_did(city: City, what: String) -> void:
	if not city.year_tale.is_empty():
		city.year_tale["did"][what] = int(city.year_tale["did"].get(what, 0)) + 1

static func take_figures(city: City) -> Dictionary:
	var ids: Array[int] = []
	var trust: float = 0.0
	for household: Household in city.households:
		ids.append(household.id)
		trust += float(household.trust) + household.trust_progress
	var deaths: int = 0
	for cause: String in city.hardship_deaths:
		deaths += int(city.hardship_deaths[cause])
	return {
		"day": city.construction.day,
		"families": ids,
		"people": TownQuarters.get_town_people(city),
		"quarters": TownQuarters.get_town_people(city) > city.get_total_population(),
		"tools": int(city.resources.get("tools", 0)),
		"timber": int(CommonWoods.get_outlook(city)["timber"]) if city.woodland.has_map() else 0,
		"trust": trust / maxf(1.0, float(ids.size())),
		"reasons": city.social.trust_by_source.duplicate(),
		"deaths": deaths,
		"feeds": FamilyInitiative.get_food_ratio(city),
	}

static func begin(city: City) -> void:
	city.year_tale["start"] = take_figures(city)
	city.year_tale["made"] = {}
	city.year_tale["did"] = {}

static func advance_day(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	if city.year_tale.is_empty():
		begin(city)
		return
	var day: int = city.construction.day
	if day % Calendar.DAYS_PER_YEAR != 0:
		return
	# A town that took this up late in a year has too little of it to tell.
	if day - int(city.year_tale["start"]["day"]) >= Calendar.DAYS_PER_YEAR / 2:
		var past: Array = city.year_tale.get("past", [])
		var entry: Dictionary = {"year": day / Calendar.DAYS_PER_YEAR, "lines": tell(city)}
		var now: Dictionary = take_figures(city)
		var called: Dictionary = YearNames.name_year(city, int(city.year_tale["start"]["day"]), int(now["deaths"]) - int(city.year_tale["start"]["deaths"]), int(city.year_tale["start"]["people"]), YearNames.get_used(city))
		if not called.is_empty():
			entry["called"] = called
		past.append(entry)
		city.year_tale["past"] = past
		city.year_tale["read"] = false
		var totals: Dictionary = {}
		for good: String in GOODS:
			totals[good] = get_total(city, good)
		city.year_tale["last_made"] = totals
	begin(city)

static func act(city: City, _option: Dictionary) -> void:
	if not city.year_tale.is_empty():
		city.year_tale["read"] = true

# --- Reading the year -------------------------------------------------------------------------------

static func get_total(city: City, good: String) -> int:
	var total: int = 0
	for units: int in (city.year_tale["made"].get(good, {}) as Dictionary).values():
		total += units
	return total

# {"id", "part"}: the family that made most of a good, and its part of the whole; id -1 for none.
static func get_most(city: City, good: String) -> Dictionary:
	var by: Dictionary = city.year_tale["made"].get(good, {})
	var most: int = -1
	for id: int in by:
		if most < 0 or int(by[id]) > int(by[most]) or (int(by[id]) == int(by[most]) and id < most):
			most = id
	return {"id": most, "part": 0.0 if most < 0 else float(by[most]) / maxf(1.0, float(get_total(city, good)))}

# What of the stores is the community's, by worth.
static func get_common_part(city: City) -> float:
	var common: float = 0.0
	var all: float = 0.0
	for good: String in GOODS:
		var worth: float = TownCompact.get_value(good)
		common += worth * float(TownLedger.get_community(city, good))
		all += worth * float(city.resources.get(good, 0))
	return common / all if all > 0.0 else 0.0

# The reason that moved families' trust furthest over the year, in the direction it went.
static func get_trust_reason(city: City, start: Dictionary, up: bool) -> String:
	var best: String = ""
	var most: float = 0.25
	var reasons: Array = city.social.trust_by_source.keys()
	reasons.sort()
	for reason: String in reasons:
		var moved: float = float(city.social.trust_by_source[reason]) - float((start["reasons"] as Dictionary).get(reason, 0.0))
		if (moved if up else -moved) > most:
			most = moved if up else -moved
			best = reason
	return best

static func tell(city: City) -> Array[String]:
	var lines: Array[String] = []
	var start: Dictionary = city.year_tale["start"]
	var now: Dictionary = take_figures(city)
	lines.append(tell_people(start, now))
	lines.append(TownPetitions.get_table_line(city))
	# The families it stood on: whoever fed it, then the good most in one family's hands.
	var alone: String = ""
	var alone_part: float = 0.5
	for good: String in GOODS:
		var most: Dictionary = get_most(city, good)
		if int(most["id"]) >= 0 and float(most["part"]) >= alone_part and (now["families"] as Array).size() >= 4:
			alone = good
			alone_part = float(most["part"])
	var told: Array[String] = ["food"]
	if alone != "" and alone != "food":
		told.append(alone)
	for good: String in told:
		var most: Dictionary = get_most(city, good)
		if int(most["id"]) >= 0:
			var hundredth: int = int(round(100.0 * float(most["part"])))
			var line: String = str((ALONE_LINES if good == alone else MADE_LINES)[good]) % [city.get_household_label(int(most["id"])), hundredth]
			lines.append(line.replace("100 of every 100 loads of wood", "every load of wood").replace("100 of every 100 tools", "every tool").replace("100 of every 100 food", "all the food") if hundredth == 100 else line)
	var woods: String = tell_woods(city, start, now)
	if woods != "":
		lines.append(woods)
	var last: Dictionary = city.year_tale.get("last_made", {})
	if int(last.get("tools", 0)) > 0 and int(last.get("wood", 0)) > 0:
		var tools: float = float(get_total(city, "tools")) / float(last["tools"])
		var wood: float = float(get_total(city, "wood")) / float(last["wood"])
		if tools < 0.8 and wood < 0.9:
			lines.append("Less wood came in than last year (%d, was %d), and fewer tools were made of it (%d, was %d)." % [get_total(city, "wood"), int(last["wood"]), get_total(city, "tools"), int(last["tools"])])
	lines.append_array(tell_leaders(city, start, now))
	lines.append(tell_moral(city, start, now, alone))
	return lines

static func tell_people(start: Dictionary, now: Dictionary) -> String:
	var gone: int = (start["families"] as Array).filter(func(id: int) -> bool: return not (now["families"] as Array).has(id)).size()
	var came: int = (now["families"] as Array).filter(func(id: int) -> bool: return not (start["families"] as Array).has(id)).size()
	var text: String = "%d famil%s, %d people (%d a year ago)." % [now["families"].size(), "y" if now["families"].size() == 1 else "ies", now["people"], start["people"]]
	if bool(now.get("quarters", false)):
		# Most of a grown town lives in its quarters; the families counted here are the old town's.
		text = "%s people (%s a year ago), with %d families in the old town." % [TakenTown.format_people(now["people"]), TakenTown.format_people(start["people"]), now["families"].size()]
	if came > 0:
		text += " %d new home%s." % [came, "" if came == 1 else "s"]
	if gone > 0:
		text += " %d famil%s gone." % [gone, "y" if gone == 1 else "ies"]
	var deaths: int = int(now["deaths"]) - int(start["deaths"])
	if deaths > 0:
		text += " Hunger and cold took %d." % deaths
	return text

static func tell_woods(city: City, start: Dictionary, now: Dictionary) -> String:
	if int(start["timber"]) < 200 or get_total(city, "wood") <= 0:
		return ""
	var left: float = float(now["timber"]) / float(start["timber"])
	if left < 0.9:
		return "Of every 100 timber standing near the cutters a year ago, %d still stands." % int(round(100.0 * left))
	return "The woods near the cutters stand about as they did." if CommonWoods.is_coppiced(city) else ""

static func tell_leaders(city: City, start: Dictionary, now: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var did: Array[String] = []
	var counts: Dictionary = city.year_tale["did"]
	for part: Array in [["ask", "asked families to give %s"], ["buy", "bought from families %s"], ["levy", "levied families' goods %s"], ["train", "saw wagons home %s"], ["train_lost", "waited for wagons that never came %s"], ["fine", "came down on a family over the woods %s"], ["pass", "looked away in the woods %s"]]:
		var times: int = int(counts.get(part[0], 0))
		if times > 0:
			did.append(str(part[1]) % ("once" if times == 1 else ("twice" if times == 2 else "%d times" % times)))
	if not did.is_empty():
		lines.append("The leaders %s." % (did[0] if did.size() == 1 else ", ".join(did.slice(0, -1)) + " and " + did[-1]))
	var moved: float = float(now["trust"]) - float(start["trust"])
	if absf(moved) >= 0.25:
		var reason: String = get_trust_reason(city, start, moved > 0.0)
		lines.append("Families trust the leaders %s than a year ago%s." % ["more" if moved > 0.0 else "less", "" if reason == "" else "; the biggest reason: " + reason])
	lines.append("Of what the stores hold, %d parts in 100 are the community's to use. The rest belongs to families." % int(round(100.0 * get_common_part(city))))
	return lines

# One closing line, for what mattered most.
static func tell_moral(city: City, start: Dictionary, now: Dictionary, alone: String) -> String:
	var counts: Dictionary = city.year_tale["did"]
	var trust: float = float(now["trust"]) - float(start["trust"])
	if int(now["deaths"]) - int(start["deaths"]) > 0:
		return "There are places at tables that nobody sits in."
	# What brought most led towns down (docs/MIDDLE_YEARS.md), told while there is still food in store.
	if float(now["feeds"]) < 0.9 and int(now["people"]) > int(start["people"]):
		return "The town opened its door wider than its fields."
	if int(counts.get("levy", 0)) > 0 and trust < 0.0:
		return "A levy fills the store. It has to be done again, and each time to people who saw the last one."
	if int(start["timber"]) >= 200 and float(now["timber"]) < 0.8 * float(start["timber"]) and not CommonWoods.is_coppiced(city):
		return "Nobody decided to fell the woods. Everybody just needed one more cartload."
	if CommonWoods.is_coppiced(city) and int(start["timber"]) >= 200 and float(now["timber"]) >= 0.9 * float(start["timber"]):
		return "The rule kept the woods, and the families kept the rule."
	if (now["families"] as Array).size() < (start["families"] as Array).size():
		return "A town is only the families who have not left it."
	if alone != "":
		return "A town is as strong as the family it can least spare."
	if trust >= 0.25:
		return "People who trust you will carry more than people you make carry it."
	return QUIET_LINES[absi(hash([city.tile, city.construction.day])) % QUIET_LINES.size()]

# --- What the player reads --------------------------------------------------------------------------

static func get_card(city: City) -> Dictionary:
	var past: Array = city.year_tale.get("past", [])
	if past.is_empty() or bool(city.year_tale.get("read", true)) or not is_on(city):
		return {}
	return {"title": "What the town's year %d came to" % int(past[-1]["year"]), "called": past[-1].get("called", {}), "lines": describe_name(past[-1]) + past[-1]["lines"], "buttons": [{"text": "Put it away", "action": {"action": "year_tale"}}]}

# How the town will speak of the year, and what happened to make it so.
static func describe_name(entry: Dictionary) -> Array:
	var called: Dictionary = entry.get("called", {})
	if called.is_empty():
		return []
	# "The year it became a village. Became a village." says it twice.
	var says_it: bool = str(called["name"]).to_lower().contains(str(called["event"]).trim_suffix(".").to_lower())
	return ["They will call it %s.%s" % [called["name"], "" if says_it else " " + str(called["event"])]]

static func get_past(city: City) -> Array:
	var blocks: Array = []
	var past: Array = city.year_tale.get("past", []).duplicate()
	past.reverse()
	for entry: Dictionary in past:
		var called: Dictionary = entry.get("called", {})
		if not called.is_empty():
			blocks.append({"kind": "picture", "name": YearNames.get_scene(called)})
		blocks.append({"kind": "card", "title": "Year %d%s" % [int(entry["year"]), "" if called.is_empty() else ", " + str(called["name"])], "tag": "", "lines": [] if called.is_empty() else [called["event"]], "muted": entry["lines"]})
	return blocks
