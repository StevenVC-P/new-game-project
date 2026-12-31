class_name CouncilVoices
extends RefCounted

# What is said at the season's council (TownPetitions; the council's card on the Overview). The families differ over what
# the town should put first (CommunityPriority.get_view), each for its own reasons, and the council is where the player
# hears them and settles it. Before this the card only pointed at a page, and a stranger pressed "Carry on" all year.
#
# Reads the town and changes nothing. A great town's families are heard through those of its old town.

# How many ways forward are put to the player, beside what the town does already.
const MOST: int = 2
const OPENINGS: Dictionary = {
	CommunityPriority.FOOD: "Food first",
	CommunityPriority.HOUSING: "Homes first",
	CommunityPriority.INVESTMENT: "Better workplaces first",
	CommunityPriority.COOPERATION: "Neighbours' work first",
}
const MEANS: Dictionary = {
	CommunityPriority.FOOD: "Families choosing or improving their work lean toward food, and away from tools.",
	CommunityPriority.HOUSING: "Families give spare time and long days to home sites. Long days wear them out.",
	CommunityPriority.INVESTMENT: "Families working by hand lean toward proper workplaces. It takes wood and tools.",
	CommunityPriority.COOPERATION: "Families give time to each other's sites, a fifth of their own working day.",
}
# What each costs, for its button; MEANS says the whole of it.
const PRICES: Dictionary = {
	CommunityPriority.FOOD: "Fewer take up tools.",
	CommunityPriority.HOUSING: "Long days wear families out.",
	CommunityPriority.INVESTMENT: "Takes wood and tools.",
	CommunityPriority.COOPERATION: "A fifth of each helper's day.",
}
const TIPPED: Dictionary = {"help": "days of help", "long_days": "long days on homes", "improve": "better workplaces", "work": "changes of work", "secondary": "days of other work"}

# Worked out once a day and kept in the town's notes: the card is redrawn far more often.
const HEARD: String = "council_heard"

# [{"priority", "for": [families], "against": [families], "reason" (of the first for it), "backing"}], the most wanted
# first, without what the town puts first now.
static func get_voices(city: City) -> Array:
	var state: Array = [city.construction.day, city.influence.priority, city.households.size()]
	var heard: Dictionary = city._notes.get(HEARD, {})
	if heard.get("state", []) == state:
		return heard["voices"]
	var voices: Array = []
	for priority: String in CommunityPriority.ALL:
		if priority == city.influence.priority:
			continue
		var voice: Dictionary = {"priority": priority, "for": [], "against": [], "reason": "", "reason_against": "", "strength": 0.0}
		var strongest: float = 0.0
		var most_against: float = 0.0
		for view: Dictionary in CommunityPriority.get_views(city, priority):
			var score: float = view["score"]
			voice["strength"] = float(voice["strength"]) + score
			var why: String = str(view["reasons"][0]) if not (view["reasons"] as Array).is_empty() else ""
			if view["stance"] == CommunityPriority.SUPPORTS:
				if score > strongest:
					strongest = score
					(voice["for"] as Array).push_front(view["household"])
					voice["reason"] = why
				else:
					(voice["for"] as Array).append(view["household"])
			elif view["stance"] == CommunityPriority.OPPOSES:
				if score < most_against:
					most_against = score
					(voice["against"] as Array).push_front(view["household"])
					voice["reason_against"] = why
				else:
					(voice["against"] as Array).append(view["household"])
		if not (voice["for"] as Array).is_empty():
			voices.append(voice)
	voices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["strength"]) > float(b["strength"]) if a["strength"] != b["strength"] else str(a["priority"]) < str(b["priority"]))
	city._notes[HEARD] = {"state": state, "voices": voices.slice(0, MOST)}
	return city._notes[HEARD]["voices"]

static func get_lines(city: City) -> Array[String]:
	var lines: Array[String] = []
	var current: String = city.influence.priority
	if current != CommunityPriority.NONE:
		var came: Array[String] = []
		for decision: String in TIPPED:
			var count: int = int(city.influence.swayed.get("%s:%s" % [current, decision], 0))
			if count > 0:
				came.append("%d %s" % [count, TIPPED[decision]])
		lines.append("You put %s first. %s" % [CommunityPriority.PHRASES[current], "Nothing has come of it yet." if came.is_empty() else "What it has brought about so far: %s." % ", ".join(came)])
	for voice: Dictionary in get_voices(city):
		var line: String = "%s for %s: %s." % [name_some(city, voice["for"]), CommunityPriority.PHRASES[voice["priority"]], voice["reason"]]
		if not (voice["against"] as Array).is_empty():
			line += " %s against%s." % [name_some(city, voice["against"]), ": " + str(voice["reason_against"]) if voice["reason_against"] != "" else ""]
		lines.append(line)
	for voice: Dictionary in get_voices(city):
		lines.append("%s. %s" % [OPENINGS[voice["priority"]], MEANS[voice["priority"]]])
	return lines

static func get_buttons(city: City) -> Array:
	return get_voices(city).map(func(voice: Dictionary) -> Dictionary:
		return {"text": OPENINGS[voice["priority"]], "detail": "%s %d for, %d against." % [PRICES[voice["priority"]], (voice["for"] as Array).size(), (voice["against"] as Array).size()], "action": {"action": "set_priority", "priority": voice["priority"], "council": true}})

# "Dorothy Wick is", "Dorothy Wick and 3 others are".
static func name_some(city: City, families: Array) -> String:
	var first: String = city.get_household_label((families[0] as Household).id)
	if families.size() == 1:
		return first + " is"
	return "%s and %d other%s are" % [first, families.size() - 1, "" if families.size() == 2 else "s"]
