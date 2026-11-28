class_name TownPolicies
extends RefCounted

# Standing policies (POL1a; owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md). As a
# town grows, the player can settle the petitions it has outgrown with a standing answer, so their
# attention moves to the new problems growth brings. A policy is one kind of petition put under a
# rule: it gives that kind's generous answer while one reading holds (the same number its card shows,
# TownPetitions.get_reading), and otherwise brings the petition to the player as before, saying why
# the rule didn't decide it. Its answer goes through TownPetitions.apply_answer, so it has the
# player's answer's effects and is remembered as the player's (trust, lessons, fairness judged); it
# doesn't pause the game, and counts toward neither the petitions' gap nor their caps.
#
# Hamlet rules (the first tier) unlock once the town is a Hamlet, every family housed; they stay
# unlocked (earned), while the institution each needs is read live: the gathering for all three, and
# a compact for relief, as relief petitions need. A rule only says yes; Village by-laws and Town
# offices (POL1b, POL1c) are shown locked, with what unlocks them.
#
# A rule's answer is watched for POLICY_REVIEW_DAYS: food falling below the rule's own days, or a
# family starting to think of leaving, after a welcome or a home; the community's food falling below
# the rule's days, or the family leaving anyway, after relief. A misfire raises a notice, and the rule
# comes up for review at the next council (at most POLICY_REVIEWS_MAX a council): keep it, change it
# a step, or suspend it. Nothing adjusts itself.
#
# Off unless the town's saved choice City.policies_enabled is on (until measured, only the meta
# "pol1a_policies" turns it on, noting it in the field on the first day so it saves). Switched off,
# the rules and the log are kept for when it is on again. With no rule set the town plays
# exactly as without policies (tests/town_policies_validation.gd). Numbers in EconomyBalance
# (Policies).

const HAMLET: String = "hamlet"
const VILLAGE: String = "village"
const EARLY_TOWN: String = "early_town"
# The only fallback a Hamlet rule has: the petition is brought to the player.
const ASK: String = "ask"

const ACTIVE: String = "active"
const OFF: String = "off"
const SUSPENDED: String = "suspended"
const PAUSED: String = "paused"
const LOCKED: String = "locked"

const BY_RULE: String = "rule"
const PASSED: String = "passed"

const KINDS: Dictionary = {HAMLET: [TownPetitions.NEWCOMER, TownPetitions.SETTLER, TownPetitions.RELIEF]}
const KIND_NAMES: Dictionary = {TownPetitions.NEWCOMER: "Newcomers", TownPetitions.SETTLER: "Homes for settlers", TownPetitions.RELIEF: "Relief"}
const RULE_NAMES: Dictionary = {TownPetitions.NEWCOMER: "welcome rule", TownPetitions.SETTLER: "homes rule", TownPetitions.RELIEF: "relief rule"}
const TIER_NAMES: Dictionary = {HAMLET: "Hamlet rules", VILLAGE: "Village by-laws", EARLY_TOWN: "Town offices"}
# What a locked tier will hold and what unlocks it (the brief's tiers table), shown, never asked.
const LOCKED_TIERS: Dictionary = {
	VILLAGE: ["Rules on up to three readings, a fallback that gives the other answer, a newcomer quota, backing work, callings by their cost, relief with a budget.", "Needs a Village and a meeting hall."],
	EARLY_TOWN: ["Delegating a kind to the Speaker, one stores budget, conditions that read families' values.", "Needs an Early Town."],
}

static func is_on(city: City) -> bool:
	return TownPetitions.is_on(city) and (city.policies_enabled or city.has_meta("pol1a_policies"))

static func get_tier(kind: String) -> String:
	for tier: String in KINDS.keys():
		if (KINDS[tier] as Array).has(kind):
			return tier
	return ""

# --- The day -------------------------------------------------------------------------------------

# Daily, from TownPetitions.advance_day. The founders' values and the day a tier unlocked are noted
# whether or not policies are on (so a town with policies on and no rule set is field-for-field the
# town without them); the misfire check runs only where a rule has answered.
static func advance_day(city: City, today: int) -> void:
	if city.has_meta("pol1a_policies"):
		city.policies_enabled = true
	if city.founders_values.is_empty() and not city.households.is_empty():
		for household: Household in city.households:
			for value_id: String in CultureValues.count_values([household.values]).keys():
				city.founders_values[value_id] = true
	if not city.policy_unlocked.has(HAMLET) and city.settlement != null and city.settlement.stage >= SettlementStage.HAMLET:
		city.policy_unlocked[HAMLET] = today
	if not is_on(city) or city.policy_log.is_empty():
		return
	if today % Calendar.DAYS_PER_MONTH == TownPetitions.MONTH_DAY:
		check_misfires(city, today)
		prune_log(city, today)

# When a season's council opens: up to POLICY_REVIEWS_MAX rules a misfire flagged come up for review.
static func on_council(city: City) -> void:
	if not is_on(city):
		return
	var up: int = get_reviewing(city).size()
	for kind: String in get_kinds():
		if up >= EconomyBalance.POLICY_REVIEWS_MAX:
			return
		var rule: Dictionary = city.policies.get(kind, {})
		if not rule.is_empty() and str(rule.get("review", "")) != "" and not bool(rule.get("reviewing", false)):
			rule["reviewing"] = true
			up += 1

static func get_kinds() -> Array[String]:
	var kinds: Array[String] = []
	for tier: String in KINDS.keys():
		kinds.append_array(KINDS[tier])
	return kinds

static func is_unlocked(city: City, tier: String) -> bool:
	return city.policy_unlocked.has(tier)

# --- A rule's state ------------------------------------------------------------------------------

static func get_state(city: City, kind: String) -> String:
	if not is_unlocked(city, get_tier(kind)):
		return LOCKED
	var rule: Dictionary = city.policies.get(kind, {})
	if rule.is_empty():
		return OFF
	if bool(rule.get("suspended", false)):
		return SUSPENDED
	if get_missing_institution(city, kind) != "":
		return PAUSED
	return ACTIVE

# What the rule needs and the town lacks now, in words; "" when it has it.
static func get_missing_institution(city: City, kind: String) -> String:
	if not city.social.enabled:
		return "the gathering"
	if kind == TownPetitions.RELIEF and not TownCompact.is_set(city):
		return "a compact"
	return ""

# Whether a rule stands ready to answer this kind.
static func answers(city: City, kind: String) -> bool:
	return is_on(city) and city.policies.has(kind) and get_state(city, kind) == ACTIVE

static func get_days(city: City, kind: String) -> int:
	return int((city.policies.get(kind, {}).get("conditions", {}) as Dictionary).get("days", EconomyBalance.POLICY_DEFAULT_DAYS.get(kind, 30)))

# The rule in one line: "Welcome while food holds 30 days, else bring it to me".
static func describe_rule(city: City, kind: String) -> String:
	var days: int = get_days(city, kind)
	match kind:
		TownPetitions.NEWCOMER:
			return "Welcome while food holds %d days counting them, else bring it to me" % days
		TownPetitions.SETTLER:
			return "Build a home while food holds %d days and timber covers it, else bring it to me" % days
		TownPetitions.RELIEF:
			return "Give while the community keeps %d days of food after giving, else bring it to me" % days
	return ""

# --- Deciding ------------------------------------------------------------------------------------

# Before a petition opens (TownPetitions.bring): a rule standing for its kind answers it if its
# condition holds, and returns true. Otherwise the record is marked with why the rule didn't decide
# it ("policy_note", shown on its card) and false is returned; a record with no rule is untouched.
static func decide(city: City, record: Dictionary, today: int) -> bool:
	var kind: String = str(record["kind"])
	if not answers(city, kind):
		return false
	var rule: Dictionary = city.policies[kind]
	var days: int = get_days(city, kind)
	var reading: Dictionary = TownPetitions.get_reading(city, record)
	var why_not: String = get_why_not(kind, days, reading)
	if why_not != "":
		record["policy_note"] = why_not
		return false
	var name: String = city.get_household_label(int(record["household"])) if int(record["household"]) != TownPetitions.NO_HOUSEHOLD else ""
	var choice: String = str(rule.get("answer", TownPetitions.ANSWERS[kind][0]))
	if not TownPetitions.apply_answer(city, record, choice, true):
		return false
	city.petition_recent["%s:%d" % [kind, int(record["household"])]] = today
	add_log(city, {"day": today, "season": city.get_season_index(), "kind": kind, "household": int(record["household"]), "name": name, "answer": choice, "by": BY_RULE, "days": days, "reading": reading, "text": describe_answer(kind, name, record, reading), "checked": false, "misfire": "", "misfire_day": -1})
	return true

# "" when the rule's condition holds; otherwise why not, in the card's words.
static func get_why_not(kind: String, days: int, reading: Dictionary) -> String:
	match kind:
		TownPetitions.NEWCOMER:
			if float(reading["food_days"]) < float(days):
				return "food would hold %d days counting them; your rule asks for %d" % [floori(float(reading["food_days"])), days]
		TownPetitions.SETTLER:
			if float(reading["food_days"]) < float(days):
				return "food holds %d days; your rule asks for %d" % [floori(float(reading["food_days"])), days]
			if int(reading["timber"]) < int(reading["home_cost"]):
				return "the store holds %d timber and a home needs %d" % [int(reading["timber"]), int(reading["home_cost"])]
		TownPetitions.RELIEF:
			if float(reading["after_days"]) < float(days):
				return "after giving, the community would keep %d days of food; your rule asks for %d" % [floori(float(reading["after_days"])), days]
	return ""

static func describe_answer(kind: String, name: String, record: Dictionary, reading: Dictionary) -> String:
	match kind:
		TownPetitions.NEWCOMER:
			return "The welcome rule took in %s: food holds %d days." % [name, floori(float(reading["food_days"]))]
		TownPetitions.SETTLER:
			return "The homes rule planned a home for settlers: food holds %d days, timber %d." % [floori(float(reading["food_days"])), int(reading["timber"])]
		TownPetitions.RELIEF:
			return "The relief rule gave %s %d food: the community keeps %d days." % [name, int(record.get("amount", 0)), floori(float(reading["after_days"]))]
	return ""

# A petition its rule passed up has opened (TownPetitions.open).
static func note_passed(city: City, record: Dictionary, today: int) -> void:
	var kind: String = str(record["kind"])
	TownPetitions.count(city, "%s:%s:policy" % [kind, PASSED])
	var name: String = city.get_household_label(int(record["household"])) if int(record["household"]) != TownPetitions.NO_HOUSEHOLD else ""
	add_log(city, {"day": today, "season": city.get_season_index(), "kind": kind, "household": int(record["household"]), "name": name, "answer": "", "by": PASSED, "days": get_days(city, kind), "reading": TownPetitions.get_reading(city, record), "text": "", "checked": true, "misfire": "", "misfire_day": -1})

static func add_log(city: City, entry: Dictionary) -> void:
	city.policy_log.append(entry)
	while city.policy_log.size() > EconomyBalance.POLICY_LOG_MAX:
		city.policy_log.pop_front()

static func prune_log(city: City, today: int) -> void:
	city.policy_log = city.policy_log.filter(func(e: Dictionary) -> bool: return today - int(e["day"]) < EconomyBalance.POLICY_LOG_DAYS)

# --- Misfires ------------------------------------------------------------------------------------

# Monthly: each answer by rule still within POLICY_REVIEW_DAYS is read against what it guarded
# against. A misfire is noted on the entry, and its rule is flagged for review at the next council.
static func check_misfires(city: City, today: int) -> void:
	for entry: Dictionary in city.policy_log:
		if str(entry["by"]) != BY_RULE or bool(entry["checked"]):
			continue
		var why: String = find_misfire(city, entry)
		if why != "":
			entry["misfire"] = why
			entry["misfire_day"] = today
			entry["checked"] = true
			var rule: Dictionary = city.policies.get(str(entry["kind"]), {})
			if not rule.is_empty() and str(rule.get("review", "")) == "":
				rule["review"] = why
		elif today - int(entry["day"]) >= EconomyBalance.POLICY_REVIEW_DAYS:
			entry["checked"] = true

static func find_misfire(city: City, entry: Dictionary) -> String:
	var days: int = int(entry["days"])
	var name: String = str(entry["name"])
	match str(entry["kind"]):
		TownPetitions.NEWCOMER, TownPetitions.SETTLER:
			var food_days: float = get_food_days(city)
			if food_days < float(days):
				return "food fell to %d days after it %s, below the rule's %d" % [floori(food_days), "took in " + name if name != "" else "planned a home", days]
			if int(city.resources.get("households_considering_departure", 0)) > int((entry["reading"] as Dictionary).get("leaving", 0)):
				return "a family began to think of leaving after it %s" % ("took in " + name if name != "" else "planned a home")
		TownPetitions.RELIEF:
			if city.get_household_by_id(int(entry["household"])) == null:
				return "%s left anyway after the rule gave it food" % name
			var after: float = float(TownLedger.get_community(city, "food")) / get_eating(city)
			if after < float(days):
				return "the community's food fell to %d days after it gave %s food, below the rule's %d" % [floori(after), name, days]
	return ""

static func get_eating(city: City) -> float:
	return maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))

static func get_food_days(city: City) -> float:
	return float(int(city.resources.get("food", 0))) / get_eating(city)

# The rules up for review at this council.
static func get_reviewing(city: City) -> Array[String]:
	var kinds: Array[String] = []
	for kind: String in get_kinds():
		if bool(city.policies.get(kind, {}).get("reviewing", false)):
			kinds.append(kind)
	return kinds

# --- The player's changes (main.gd's apply_city_action, "policy") --------------------------------

# {"kind", "change": "set" | "remove" | "step" (with "steps") | "suspend" | "resume" | "keep"}.
# Changing, suspending or keeping a rule settles its review. Returns whether anything changed.
static func change(city: City, data: Dictionary) -> bool:
	var kind: String = str(data.get("kind", ""))
	if not is_on(city) or get_tier(kind) == "" or get_state(city, kind) == LOCKED:
		return false
	var rule: Dictionary = city.policies.get(kind, {})
	match str(data.get("change", "")):
		"set":
			if not rule.is_empty():
				return false
			city.policies[kind] = {"answer": TownPetitions.ANSWERS[kind][0], "conditions": {"days": int(EconomyBalance.POLICY_DEFAULT_DAYS.get(kind, 30))}, "otherwise": ASK, "set_day": city.construction.day, "suspended": false, "review": "", "reviewing": false}
			return true
		"remove":
			return city.policies.erase(kind)
	if rule.is_empty():
		return false
	match str(data.get("change", "")):
		"step":
			var steps: Array[int] = EconomyBalance.POLICY_DAY_STEPS
			var at: int = steps.find(get_days(city, kind))
			if at < 0:
				at = steps.bsearch(get_days(city, kind))
			var to: int = clampi(at + int(data.get("steps", 0)), 0, steps.size() - 1)
			if steps[to] == get_days(city, kind):
				return false
			rule["conditions"] = {"days": steps[to]}
		"suspend":
			rule["suspended"] = true
		"resume":
			rule["suspended"] = false
		"keep":
			pass
		_:
			return false
	rule["review"] = ""
	rule["reviewing"] = false
	return true

# --- What the player sees ------------------------------------------------------------------------

# The council card's lines: the rules' state, and a tier's unlock since the last council (once).
static func get_council_lines(city: City) -> Array:
	var lines: Array = []
	if not is_on(city):
		return lines
	for tier: String in KINDS.keys():
		if is_unlocked(city, tier) and int(city.policy_unlocked[tier]) > city.council_day - Calendar.DAYS_PER_MONTH * 3:
			lines.append("The %s faces new troubles; its old ones can now be settled by standing rules (Community page, Policies)." % ("hamlet" if tier == HAMLET else "town"))
	var active: int = 0
	for kind: String in get_kinds():
		active += 1 if get_state(city, kind) == ACTIVE else 0
	var reviewing: int = get_reviewing(city).size()
	if active > 0 or reviewing > 0:
		lines.append("Policies: %d active%s." % [active, ", %d to review" % reviewing if reviewing > 0 else ""])
	return lines

# The notices the rules raise, newest first: an answer by rule, or a misfire ({"text", "kind",
# "misfire"}). They don't pause the game, and pass after POLICY_NOTICE_DAYS.
static func get_notices(city: City) -> Array[Dictionary]:
	var notices: Array[Dictionary] = []
	if not is_on(city):
		return notices
	var today: int = city.construction.day
	for index in range(city.policy_log.size() - 1, -1, -1):
		var entry: Dictionary = city.policy_log[index]
		if str(entry["misfire"]) != "" and today - int(entry["misfire_day"]) < EconomyBalance.POLICY_NOTICE_DAYS:
			notices.append({"text": "The %s may be wrong: %s. It comes up at the next council." % [RULE_NAMES[entry["kind"]], entry["misfire"]], "kind": entry["kind"], "misfire": true})
		elif str(entry["by"]) == BY_RULE and today - int(entry["day"]) < EconomyBalance.POLICY_NOTICE_DAYS:
			notices.append({"text": str(entry["text"]), "kind": entry["kind"], "misfire": false})
		if notices.size() >= EconomyBalance.POLICY_NOTICES_SHOWN:
			break
	notices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bool(a["misfire"]) and not bool(b["misfire"]))
	return notices

# Last season's tally for one kind: {"yes", "no", "passed", "misfires"}.
static func get_tally(city: City, kind: String) -> Dictionary:
	var tally: Dictionary = {"yes": 0, "no": 0, "passed": 0, "misfires": 0}
	var since: int = city.construction.day - Calendar.DAYS_PER_MONTH * 3
	for entry: Dictionary in city.policy_log:
		if str(entry["kind"]) != kind:
			continue
		if int(entry["day"]) >= since:
			if str(entry["by"]) == PASSED:
				tally["passed"] += 1
			elif str(entry["answer"]) == TownPetitions.ANSWERS[kind][0]:
				tally["yes"] += 1
			else:
				tally["no"] += 1
		if str(entry["misfire"]) != "" and int(entry["misfire_day"]) >= since:
			tally["misfires"] += 1
	return tally

# The rule's last two seasons of answers, newest first, with the reading then and now.
static func get_history_lines(city: City, kind: String, limit: int = 6) -> Array[String]:
	var lines: Array[String] = []
	var now: float = get_reading_now(city, kind)
	for index in range(city.policy_log.size() - 1, -1, -1):
		var entry: Dictionary = city.policy_log[index]
		if str(entry["kind"]) != kind:
			continue
		var then: float = float((entry["reading"] as Dictionary).get("after_days" if kind == TownPetitions.RELIEF else "food_days", 0.0))
		var what: String = "passed to you" if str(entry["by"]) == PASSED else ("answered yes" if str(entry["answer"]) == TownPetitions.ANSWERS[kind][0] else "answered no")
		var who: String = " (%s)" % entry["name"] if str(entry["name"]) != "" else ""
		var line: String = "%s: %s%s, %d days then, %d now" % [SettlementStage.format_entry_time(entry), what, who, floori(then), floori(now)]
		if str(entry["misfire"]) != "":
			line += "; misfire: " + str(entry["misfire"])
		lines.append(line)
		if lines.size() >= limit:
			break
	return lines

# The rule's reading for the town as it stands (no petition): food days, or the community's.
static func get_reading_now(city: City, kind: String) -> float:
	if kind == TownPetitions.RELIEF:
		return float(TownLedger.get_community(city, "food")) / get_eating(city)
	return get_food_days(city)

# Read-only (the brief's addition a): how far families heed the community, the mean of their
# receptiveness to its priority (FamilyInitiative.get_receptiveness), and the share of the values
# the town's families hold that the founders held.
static func get_heed(city: City) -> Dictionary:
	var heed: float = 0.0
	var kind: String = CommunityPriority.get_kind(city.influence.priority)
	var held: int = 0
	var founders: int = 0
	for household: Household in city.households:
		heed += float(FamilyInitiative.get_receptiveness(household, city, kind)["factor"])
		var counts: Dictionary = CultureValues.count_values([household.values])
		for value_id: String in counts.keys():
			held += int(counts[value_id])
			founders += int(counts[value_id]) if city.founders_values.has(value_id) else 0
	return {"heed": heed / maxf(1.0, float(city.households.size())), "founders_share": float(founders) / maxf(1.0, float(held))}
