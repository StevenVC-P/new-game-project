class_name ChoiceEchoes
extends RefCounted

# What came of what the player chose, told some weeks on ("What came of it", on the Overview). A choice in this game works
# through families, slowly, so by the time it has worked the player has forgotten it, or never knew it had: the first
# stranger to play asked for wool, welcomed a family and raised the town's share, and could not say afterwards what any of
# it did. Only what the player does from the panel is followed. It reads the town and changes nothing in it.
#
# Kept in City.record["echoes"]: {"waiting": [{"what", "day", "due", ...}], "told": [{"day", "text"}]}; a town with no
# record keeps none.

const KEY: String = "echoes"
const ASK: String = "ask"
const WELCOMED: String = "welcomed"
const FED: String = "fed"
const REFUSED: String = "refused"
const BACKED: String = "backed"
const SHARE: String = "share"
const RELEASE: String = "release"
# Days until there is something to tell; an ask is told when it ends.
const DAYS: Dictionary = {ASK: 0, WELCOMED: 60, FED: 30, REFUSED: 30, BACKED: 45, SHARE: 60, RELEASE: 60}
const SHOWN_DAYS: int = 45
const TOLD_MOST: int = 3
const WAITING_MOST: int = 12
# The good that shows what a share of each kind of work comes to.
const SHARE_GOODS: Dictionary = {TownCompact.FOOD: "food", TownCompact.WOOD: "wood", TownCompact.TOOLS: "tools"}

static func is_on(city: City) -> bool:
	return TownRecord.is_on(city)

static func get_kept(city: City) -> Dictionary:
	return city.record.get(KEY, {})

# --- Noting a choice ------------------------------------------------------------------------------------------

# What must be known before the town changes: a petition is gone once it is answered. {} for a choice not followed.
static func foresee(city: City, action: Dictionary) -> Dictionary:
	if not is_on(city):
		return {}
	match str(action.get("action", "")):
		"make_appeal", "ask_more":
			var good: String = str(action["good"])
			return {"what": ASK, "good": good, "makers": get_makers(city, good)}
		"petition":
			var record: Dictionary = TownPetitions.get_petition(city, int(action["id"]))
			var what: String = {
				TownPetitions.NEWCOMER + TownPetitions.WELCOME: WELCOMED,
				TownPetitions.RELIEF + TownPetitions.GIVE: FED,
				TownPetitions.RELIEF + TownPetitions.REFUSE: REFUSED,
				TownPetitions.WORK + TownPetitions.BACK: BACKED,
			}.get(str(record.get("kind", "")) + str(action.get("answer", "")), "")
			if what == "" or city.get_household_by_id(int(record["household"])) == null:
				return {}
			var id: int = int(record["household"])
			return {"what": what, "household": id, "name": city.get_household_label(id), "good": str(record.get("activity", ""))}
		"change_compact_rate", "set_compact_preset":
			var category: String = str(action.get("category", TownCompact.FOOD))
			if SHARE_GOODS.has(category):
				return {"what": SHARE, "category": category, "held": TownLedger.get_community(city, SHARE_GOODS[category])}
		"change_release":
			return {"what": RELEASE, "short": count_short(city)}
	return {}

# After the town has changed.
static func note(city: City, facts: Dictionary) -> void:
	if facts.is_empty():
		return
	if not city.record.has(KEY):
		city.record[KEY] = {"waiting": [], "told": []}
	var waiting: Array = city.record[KEY]["waiting"]
	# Pressed three times running, a share or an ask is one choice, counted from the first press.
	for echo: Dictionary in waiting:
		if echo["what"] == facts["what"] and echo["what"] in [ASK, SHARE, RELEASE] and echo.get("good", "") == facts.get("good", "") and echo.get("category", "") == facts.get("category", ""):
			return
	waiting.append(facts.merged({"day": city.construction.day, "due": city.construction.day + int(DAYS[facts["what"]])}))
	if waiting.size() > WAITING_MOST:
		waiting.pop_front()

# --- What came of it -------------------------------------------------------------------------------------------

static func advance_day(city: City) -> void:
	var kept: Dictionary = get_kept(city)
	if kept.is_empty():
		return
	for echo: Dictionary in (kept["waiting"] as Array).duplicate():
		if not is_due(city, echo):
			continue
		(kept["waiting"] as Array).erase(echo)
		(kept["told"] as Array).append({"day": city.construction.day, "text": tell(city, echo)})
		if (kept["told"] as Array).size() > TOLD_MOST:
			(kept["told"] as Array).pop_front()

static func is_due(city: City, echo: Dictionary) -> bool:
	if echo["what"] == ASK:
		return city.construction.day > int(echo["day"]) and not FocusedAppeal.is_active(city, str(echo["good"]))
	return city.construction.day >= int(echo["due"])

static func tell(city: City, echo: Dictionary) -> String:
	var when: String = "in " + SettlementStage.SEASON_NAMES[int(SettlementStage.get_date(city, int(echo["day"]))["season"])]
	var household: Household = city.get_household_by_id(int(echo["household"])) if echo.has("household") else null
	match str(echo["what"]):
		ASK:
			var names: Array[String] = []
			for id: int in get_makers(city, str(echo["good"])):
				if not (echo["makers"] as Array).has(id):
					names.append(city.get_household_label(id))
			var good: String = GoodsNeedBucketHelper.get_good_display_name(str(echo["good"])).to_lower()
			if names.is_empty():
				return " ".join(["You asked for %s %s, and no family took it up." % [good, when]] + FocusedAppeal.get_held_back(city, str(echo["good"])))
			return "You asked for %s %s, and %s took it up." % [good, when, name_all(names)]
		WELCOMED:
			if household == null:
				return "%s, whom you welcomed %s, moved on again." % [echo["name"], when]
			var holding: Building = FamilyInitiative.get_holding(city, household)
			return "%s, whom you welcomed %s, %s." % [echo["name"], when, "took up %s" % FamilyInitiative.describe_type(holding.type, true) if holding != null else "has no work of its own yet"]
		FED:
			if household == null:
				return "%s, whom you fed %s, left all the same." % [echo["name"], when]
			return "%s, whom you fed %s, %s." % [echo["name"], when, "has eaten every day this month" if household.short_days_this_month == 0 else "is short of food again: %s this month" % TownPetitions.plural(household.short_days_this_month, "day", "days")]
		REFUSED:
			if household == null:
				return "%s, whom you refused food %s, has gone." % [echo["name"], when]
			return "%s, whom you refused food %s, %s." % [echo["name"], when, "found its own way and eats" if household.short_days_this_month == 0 else "has gone short on %s this month" % TownPetitions.plural(household.short_days_this_month, "day", "days")]
		BACKED:
			var took_up: bool = household != null and get_makers(city, str(echo["good"])).has(household.id)
			return "You backed %s %s to make %s, %s" % [echo["name"], when, GoodsNeedBucketHelper.get_good_display_name(str(echo["good"])).to_lower(), "and it does." if took_up else "but it has not taken it up."]
		SHARE:
			var category: String = str(echo["category"])
			return "The community held %d %s when you set %s at %d%% %s, and holds %d now." % [int(echo["held"]), SHARE_GOODS[category], str(TownCompact.CATEGORY_NAMES[category]).to_lower(), roundi(TownCompact.get_category_rate(city, category) * 100.0), when, TownLedger.get_community(city, SHARE_GOODS[category])]
	return "%s went short in the month before you changed what families may draw %s, and %d in this one." % [TownPetitions.plural(int(echo["short"]), "family", "families"), when, count_short(city)]

static func name_all(names: Array[String]) -> String:
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]

static func get_makers(city: City, good: String) -> Array:
	var makers: Array = []
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) == good:
			makers.append(household.id)
	return makers

static func count_short(city: City) -> int:
	return city.households.filter(func(household: Household) -> bool: return household.short_days_this_month > 0).size()

# {} when there is nothing new to tell.
static func get_card(city: City) -> Dictionary:
	var lines: Array = []
	for told: Dictionary in get_kept(city).get("told", []):
		if city.construction.day - int(told["day"]) <= SHOWN_DAYS:
			lines.append(str(told["text"]))
	lines.reverse()
	return {} if lines.is_empty() else {"kind": "card", "title": "What came of it", "tag": "your choices", "lines": lines}
