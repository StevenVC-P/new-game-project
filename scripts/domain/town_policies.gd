class_name TownPolicies
extends RefCounted

# Standing policies (POL1a; owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md). As a
# town grows, the player can settle the petitions it has outgrown with a standing answer, so their
# attention moves to the new problems growth brings. A policy is one kind of petition put under a
# rule: it gives that kind's generous answer while its readings hold (the same numbers its card
# shows, TownPetitions.get_reading), and otherwise brings the petition to the player as before,
# saying why the rule didn't decide it. Its answer goes through TownPetitions.apply_answer, so it has
# the player's answer's effects and is remembered as the player's (trust, lessons, fairness judged);
# it doesn't pause the game, and counts toward neither the petitions' gap nor their caps.
#
# Hamlet rules (the first tier) unlock once the town is a Hamlet, every family housed; they stay
# unlocked (earned), while the institution each needs is read live: the gathering for all three, and
# a compact for relief, as relief petitions need. A Hamlet rule tests one reading and only says yes.
#
# Village by-laws (POL1b) unlock on the first monthly check that finds the town a Village and a
# new-problem signal read (get_signal: a family's long walk for water under URB1a, a weaver short of
# wool under IND1a, or the stand-ins that exist without them, a workplace far from the stores or one
# waiting for its successor); policies must be on for the signals to be read, so a town without them
# is untouched. They add, for a rule kept in a meeting hall (a common work the player builds):
# conditions on up to three of its kind's readings (EconomyBalance.POLICY_READINGS); a fallback that
# gives the other answer instead of asking; a newcomer quota (N welcomed by rule a year); relief with
# a seasonal budget (B days of the town's eating), which also needs a storehouse standing; and two
# kinds of their own, backing work the town lacks and callings by their cost card. A rule using any
# of these is a by-law: while the town has no meeting hall it pauses, and its petitions come to the
# player, the council saying why (Town offices, POL1c, are shown locked).
#
# A rule's answer is watched for POLICY_REVIEW_DAYS: food falling below the rule's own days, or a
# family starting to think of leaving, after a welcome or a home; the community's food falling below
# the rule's days, or the family leaving anyway, after relief; the family leaving or ending after a
# refusal; the town running out after backing was declined; food falling after a calling was built.
# A misfire raises a notice, and the rule comes up for review at the next council (at most
# POLICY_REVIEWS_MAX a council): keep it, change it a step, or suspend it. Nothing adjusts itself.
# Misfires and reviews are tallied in City.petition_counts ("newcomer:misfire:policy",
# "newcomer:review:policy"), as answers by rule are, so a run's record outlasts the log.
#
# Off unless the town's saved choice City.policies_enabled is on (until measured, only the meta
# "pol1a_policies" turns it on, noting it in the field on the first day so it saves). Switched off,
# the rules and the log are kept for when it is on again. With no rule set the town plays
# exactly as without policies (tests/town_policies_validation.gd). Numbers in EconomyBalance
# (Policies).

const HAMLET: String = "hamlet"
const VILLAGE: String = "village"
const EARLY_TOWN: String = "early_town"
const TIERS: Array[String] = [HAMLET, VILLAGE, EARLY_TOWN]
# The fallback a Hamlet rule always has: the petition is brought to the player.
const ASK: String = "ask"

const ACTIVE: String = "active"
const OFF: String = "off"
const SUSPENDED: String = "suspended"
const PAUSED: String = "paused"
const LOCKED: String = "locked"

const BY_RULE: String = "rule"
const PASSED: String = "passed"

# A rule's settings outside its conditions, stepped like them (change): the newcomer quota, the
# relief budget.
const QUOTA: String = "quota"
const BUDGET: String = "budget"
# In City.policy_unlocked beside a tier's day: the signal that unlocked it ("village_signal").
const SIGNAL_SUFFIX: String = "_signal"

const KINDS: Dictionary = {HAMLET: [TownPetitions.NEWCOMER, TownPetitions.SETTLER, TownPetitions.RELIEF], VILLAGE: [TownPetitions.WORK, TownPetitions.CALLING]}
const KIND_NAMES: Dictionary = {TownPetitions.NEWCOMER: "Newcomers", TownPetitions.SETTLER: "Homes for settlers", TownPetitions.RELIEF: "Relief", TownPetitions.WORK: "Backing work", TownPetitions.CALLING: "Callings"}
const RULE_NAMES: Dictionary = {TownPetitions.NEWCOMER: "welcome rule", TownPetitions.SETTLER: "homes rule", TownPetitions.RELIEF: "relief rule", TownPetitions.WORK: "backing by-law", TownPetitions.CALLING: "callings by-law"}
const TIER_NAMES: Dictionary = {HAMLET: "Hamlet rules", VILLAGE: "Village by-laws", EARLY_TOWN: "Town offices"}
# What a locked tier will hold and what unlocks it (the brief's tiers table), shown, never asked.
const LOCKED_TIERS: Dictionary = {
	VILLAGE: ["Rules on up to three readings, a fallback that gives the other answer, a newcomer quota, backing work, callings by their cost, relief with a budget.", "Needs a Village facing a new trouble (a long walk for water, a workshop short of its input, work far from the stores, a workplace waiting for its successor), and a meeting hall."],
	EARLY_TOWN: ["Delegating a kind to the Speaker, one stores budget, conditions that read families' values.", "Needs an Early Town."],
}
# What the "no" a by-law can give instead of asking says, per kind.
const OTHERWISE_NAMES: Dictionary = {TownPetitions.NEWCOMER: "turn them away", TownPetitions.SETTLER: "not now", TownPetitions.RELIEF: "refuse", TownPetitions.WORK: "decline", TownPetitions.CALLING: "not now"}
const READING_NAMES: Dictionary = {"days": "days", "leaving": "families leaving", "work": "has work here", "grants": "relief before", "shortage": "shortage", "essential": "spares essential work", "after": "food made after", "covered": "good covered", "tools": "tools cover", "deficit": "tools deficit", QUOTA: "quota", BUDGET: "budget"}
const SIGNAL_NAMES: Dictionary = {"water": "a family walks far for its water", "input": "a workshop is short of its input", "travel": "work lies far from the stores", "succession": "a workplace waits for its successor"}
const ESSENTIAL: Array[String] = [TownInfluence.ACTIVITY_FOOD, TownInfluence.ACTIVITY_WOOD, TownInfluence.ACTIVITY_TOOLS]

static func is_on(city: City) -> bool:
	return TownPetitions.is_on(city) and (city.policies_enabled or city.has_meta("pol1a_policies"))

# The player's switch (Community page, Policies; main.gd's "set_policies"). Off keeps the rules and
# the log for when it is on again.
static func set_enabled(city: City, on: bool) -> bool:
	if city.policies_enabled == on:
		return false
	city.policies_enabled = on
	return true

static func get_tier(kind: String) -> String:
	for tier: String in KINDS.keys():
		if (KINDS[tier] as Array).has(kind):
			return tier
	return ""

# --- The day -------------------------------------------------------------------------------------

# Daily, from TownPetitions.advance_day. The founders' values and the day the Hamlet tier unlocked
# are noted whether or not policies are on (so a town with policies on and no rule set is
# field-for-field the town without them). Monthly, with policies on: the Village unlock's signals
# (only then, so a town without policies is untouched), and the misfire check where a rule has
# answered.
static func advance_day(city: City, today: int) -> void:
	if city.has_meta("pol1a_policies"):
		city.policies_enabled = true
	if city.founders_values.is_empty() and not city.households.is_empty():
		for household: Household in city.households:
			for value_id: String in CultureValues.count_values([household.values]).keys():
				city.founders_values[value_id] = true
	if not city.policy_unlocked.has(HAMLET) and city.settlement != null and city.settlement.stage >= SettlementStage.HAMLET:
		city.policy_unlocked[HAMLET] = today
	if not is_on(city) or today % Calendar.DAYS_PER_MONTH != TownPetitions.MONTH_DAY:
		return
	if not city.policy_unlocked.has(VILLAGE) and city.settlement != null and city.settlement.stage >= SettlementStage.VILLAGE:
		var signal_id: String = get_signal(city)
		if signal_id != "":
			city.policy_unlocked[VILLAGE] = today
			city.policy_unlocked[VILLAGE + SIGNAL_SUFFIX] = signal_id
	if not city.policy_log.is_empty():
		check_misfires(city, today)
		prune_log(city, today)

# The Village tier's new-problem signal read now, "" none (EconomyBalance, Policies). URB1a's and
# IND1a's are read only where their systems are on; the stand-ins always.
static func get_signal(city: City) -> String:
	if TownWater.is_on(city):
		for household: Household in city.households:
			if household.water_share >= EconomyBalance.POLICY_SIGNAL_WATER_SHARE:
				return "water"
	if Industries.is_cloth_on(city) and int(city.resources.get("wool", 0)) <= 0:
		for building: Building in city.buildings:
			if Industries.TRADE_INPUT.has(BuildingTiers.get_base_type(building.type)) and building.assigned_household_id >= 0:
				return "input"
	for building: Building in city.buildings:
		if building.succession_vacancy_months >= 0:
			return "succession"
	for building: Building in city.buildings:
		if building.is_production_building() and building.assigned_household_id >= 0 and city.logistics.get_travel_share(building) >= EconomyBalance.POLICY_SIGNAL_TRAVEL_SHARE:
			return "travel"
	return ""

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
			TownPetitions.count(city, "%s:review:policy" % kind)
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

# What the rule needs and the town lacks now, in words; "" when it has it. Read live: a hall or a
# storehouse gone pauses the rules that need it until there is one again.
static func get_missing_institution(city: City, kind: String) -> String:
	if not city.social.enabled:
		return "the gathering"
	if kind == TownPetitions.RELIEF and not TownCompact.is_set(city):
		return "a compact"
	if is_bylaw(city, kind) and not has_meeting_hall(city):
		return "a meeting hall"
	if kind == TownPetitions.RELIEF and get_setting(city, kind, BUDGET) >= 0 and not city.buildings.any(func(b: Building) -> bool: return b.is_store()):
		return "a storehouse"
	return ""

# A Village kind's rule, or a Hamlet rule using anything a Hamlet rule can't (a second condition, the
# "no" fallback, a quota or a budget): a by-law, kept in the meeting hall.
static func is_bylaw(city: City, kind: String) -> bool:
	if get_tier(kind) == VILLAGE:
		return true
	var rule: Dictionary = city.policies.get(kind, {})
	if rule.is_empty():
		return false
	return (rule.get("conditions", {}) as Dictionary).keys().filter(func(id: String) -> bool: return get_readings(kind, city).has(id)).size() > 1 or str(rule.get("otherwise", ASK)) != ASK or int(rule.get(QUOTA, -1)) >= 0 or int(rule.get(BUDGET, -1)) >= 0

static func has_meeting_hall(city: City) -> bool:
	return city.buildings.any(func(b: Building) -> bool: return b.is_meeting_hall() and TownHalls.is_plain(city, b))

# The rules paused for want of a meeting hall, in the Policies order; [] with policies off. Commissioned
# commons (C2b, TownCommissions) read it for the hall petition and the council's line.
static func get_waiting_for_hall(city: City) -> Array[String]:
	var waiting: Array[String] = []
	if not is_on(city) or has_meeting_hall(city):
		return waiting
	for kind: String in get_kinds():
		if get_state(city, kind) == PAUSED and get_missing_institution(city, kind) == "a meeting hall":
			waiting.append(kind)
	return waiting

# Whether a rule stands ready to answer this kind.
static func answers(city: City, kind: String) -> bool:
	return is_on(city) and city.policies.has(kind) and get_state(city, kind) == ACTIVE

# The readings a kind's rule may test. With `tools_outlook` the newcomer and settler rules also have
# "tools" (the months the tools hold); without it, or with no city given, they don't.
static func get_readings(kind: String, city: City = null) -> Array:
	var readings: Array = EconomyBalance.POLICY_READINGS.get(kind, [])
	if city != null and ToolOutlook.is_on(city) and (kind == TownPetitions.NEWCOMER or kind == TownPetitions.SETTLER):
		return readings + ["tools"]
	if city != null and ToolOutlook.is_work_on(city) and kind == TownPetitions.WORK:
		return readings + ["deficit"]
	if city != null and ToolOutlook.is_calling_cost_on(city) and kind == TownPetitions.CALLING:
		return readings + ["tools"]
	return readings

# The settings a kind's rule has beyond its conditions (QUOTA, BUDGET).
static func get_extras(kind: String) -> Array[String]:
	if kind == TownPetitions.NEWCOMER:
		return [QUOTA]
	if kind == TownPetitions.RELIEF:
		return [BUDGET]
	return []

static func get_steps(reading: String) -> Array:
	if reading == QUOTA:
		return EconomyBalance.POLICY_QUOTA_STEPS
	if reading == BUDGET:
		return EconomyBalance.POLICY_BUDGET_STEPS
	return EconomyBalance.POLICY_READING_STEPS[reading]

static func get_default(kind: String, reading: String) -> int:
	if reading == "days":
		return int(EconomyBalance.POLICY_DEFAULT_DAYS.get(kind, 30))
	if reading == QUOTA:
		return EconomyBalance.POLICY_DEFAULT_QUOTA
	if reading == BUDGET:
		return EconomyBalance.POLICY_DEFAULT_BUDGET
	return int(EconomyBalance.POLICY_READING_DEFAULTS.get(reading, 0))

# A condition's threshold: the rule's, else where a new one starts.
static func get_value(city: City, kind: String, reading: String) -> int:
	var conditions: Dictionary = city.policies.get(kind, {}).get("conditions", {})
	return int(conditions.get(reading, get_default(kind, reading)))

static func get_days(city: City, kind: String) -> int:
	return get_value(city, kind, "days")

# A quota or budget, -1 when the rule has none.
static func get_setting(city: City, kind: String, setting: String) -> int:
	return int(city.policies.get(kind, {}).get(setting, -1))

# --- Describing ----------------------------------------------------------------------------------

# The rule in one line: "Welcome while food holds 30 days counting them, else bring it to me".
static func describe_rule(city: City, kind: String) -> String:
	var rule: Dictionary = city.policies.get(kind, {})
	var conditions: Dictionary = rule.get("conditions", {get_readings(kind, city)[0]: get_default(kind, get_readings(kind, city)[0])})
	var parts: Array[String] = []
	for reading: String in get_readings(kind, city):
		if conditions.has(reading):
			parts.append(describe_condition(kind, reading, int(conditions[reading])))
			if kind == TownPetitions.SETTLER and reading == "days":
				parts.append("timber covers it")
	var heads: Dictionary = {TownPetitions.NEWCOMER: "Welcome", TownPetitions.SETTLER: "Build a home", TownPetitions.RELIEF: "Give", TownPetitions.WORK: "Back a family in work the town lacks", TownPetitions.CALLING: "Build a family's calling"}
	var line: String = "%s while %s" % [heads[kind], " and ".join(parts)]
	if int(rule.get(QUOTA, -1)) >= 0:
		line += ", up to %d a year" % int(rule[QUOTA])
	if int(rule.get(BUDGET, -1)) >= 0:
		line += ", up to %d days of the town's eating a season" % int(rule[BUDGET])
	var otherwise: String = str(rule.get("otherwise", ASK))
	return line + ", else " + ("bring it to me" if otherwise == ASK else str(OTHERWISE_NAMES[kind]))

static func describe_condition(kind: String, reading: String, value: int) -> String:
	match reading:
		"days":
			if kind == TownPetitions.NEWCOMER:
				return "food holds %d days counting them" % value
			if kind == TownPetitions.RELIEF:
				return "the community keeps %d days of food after giving" % value
			return "food holds %d days" % value
		"leaving":
			return "no family thinks of leaving" if value == 0 else "no more than %d families think of leaving" % value
		"work":
			return "they have taken up work here"
		"grants":
			return "it has had no relief before" if value == 0 else "it has had relief no more than %s" % TownPetitions.plural(value, "time", "times")
		"shortage":
			return "the town would run short by %d%% or more" % value
		"essential":
			return "the family's own work isn't food, wood or tools"
		"after":
			return "a food producer leaving still leaves %d%% of what the town eats" % value
		"covered":
			return "another maker leaving, its good still covers the season"
		"tools":
			return "tools hold %d months or more" % value
		"deficit":
			return "a tools deficit is %d%% of use or more" % value
	return reading

# --- Deciding ------------------------------------------------------------------------------------

# Before a petition opens (TownPetitions.bring): a rule standing for its kind answers it if its
# conditions hold, and returns true; a by-law whose conditions fail gives its fallback answer, if
# it has one, and returns true too. Otherwise the record is marked with why the rule didn't decide
# it ("policy_note", shown on its card) and false is returned; a record with no rule is untouched.
# A newcomer on arrival (allow_fallback false) is only ever welcomed by rule: the "no" waits for the
# council, when the family has had its chance at work and days here.
static func decide(city: City, record: Dictionary, today: int, allow_fallback: bool = true) -> bool:
	var kind: String = str(record["kind"])
	if not answers(city, kind):
		return false
	var rule: Dictionary = city.policies[kind]
	var reading: Dictionary = TownPetitions.get_reading(city, record)
	var why_not: String = get_why_not(city, kind, reading)
	var choice: String = str(rule.get("answer", TownPetitions.ANSWERS[kind][0]))
	if why_not != "":
		var otherwise: String = str(rule.get("otherwise", ASK))
		if otherwise == ASK or not allow_fallback:
			record["policy_note"] = why_not
			return false
		choice = otherwise
	var name: String = city.get_household_label(int(record["household"])) if int(record["household"]) != TownPetitions.NO_HOUSEHOLD else ""
	var given: int = mini(int(record.get("amount", 0)), TownLedger.get_community(city, "food"))
	if not TownPetitions.apply_answer(city, record, choice, true):
		return false
	city.petition_recent["%s:%d" % [kind, int(record["household"])]] = today
	if choice == TownPetitions.GIVE and int(rule.get(BUDGET, -1)) >= 0:
		rule["budget_spent"] = get_budget_spent(city, rule) + given
		rule["budget_season"] = city.get_season_index()
		rule["budget_day"] = city.construction.day
	if choice == TownPetitions.WELCOME and int(rule.get(QUOTA, -1)) >= 0:
		rule["quota_taken"] = get_quota_taken(city, rule) + 1
		rule["quota_day_of_year"] = city.get_day_of_year()
		rule["quota_day"] = city.construction.day
	add_log(city, {"day": today, "season": city.get_season_index(), "kind": kind, "household": int(record["household"]), "name": name, "answer": choice, "by": BY_RULE, "days": get_days(city, kind), "reading": reading, "text": describe_answer(kind, name, record, reading, choice, why_not), "checked": false, "misfire": "", "misfire_day": -1, "note": why_not, "detail": str(record.get("activity", record.get("building", "")))})
	return true

# "" when the rule's conditions (and its quota or budget) hold; otherwise the first that doesn't, in
# the card's words.
static func get_why_not(city: City, kind: String, reading: Dictionary) -> String:
	var rule: Dictionary = city.policies.get(kind, {})
	var conditions: Dictionary = rule.get("conditions", {})
	for id: String in get_readings(kind, city):
		if not conditions.has(id):
			continue
		# A tools deficit petition is read against the rule's own deficit reading when it has one.
		if id == "shortage" and bool(reading.get("deficit", false)) and conditions.has("deficit"):
			continue
		var why: String = test_condition(kind, id, int(conditions[id]), reading)
		if why != "":
			return why
		if kind == TownPetitions.SETTLER and id == "days" and int(reading["timber"]) < int(reading["home_cost"]):
			return "the store holds %d timber and a home needs %d" % [int(reading["timber"]), int(reading["home_cost"])]
	if kind == TownPetitions.NEWCOMER and int(rule.get(QUOTA, -1)) >= 0 and get_quota_taken(city, rule) >= int(rule[QUOTA]):
		return "the rule has welcomed %d this year, its quota" % get_quota_taken(city, rule) if int(rule[QUOTA]) > 0 else "the town's quota is no newcomers"
	if kind == TownPetitions.RELIEF and int(rule.get(BUDGET, -1)) >= 0:
		var budget: int = get_budget_food(city, rule)
		if get_budget_spent(city, rule) + int(reading["amount"]) > budget:
			return "this season's relief budget would be spent: %d of %d food given" % [get_budget_spent(city, rule), budget]
	return ""

static func test_condition(kind: String, id: String, value: int, reading: Dictionary) -> String:
	match id:
		"days":
			if kind == TownPetitions.RELIEF:
				if float(reading["after_days"]) < float(value):
					return "after giving, the community would keep %d days of food; your rule asks for %d" % [floori(float(reading["after_days"])), value]
			elif float(reading["food_days"]) < float(value):
				if kind == TownPetitions.NEWCOMER:
					return "food would hold %d days counting them; your rule asks for %d" % [floori(float(reading["food_days"])), value]
				return "food holds %d days; your rule asks for %d" % [floori(float(reading["food_days"])), value]
		"leaving":
			if int(reading["leaving"]) > value:
				return "%s thinking of leaving; your rule allows %d" % [TownPetitions.plural(int(reading["leaving"]), "family is", "families are"), value]
		"work":
			if str(reading["work"]) == "":
				return "they have taken up no work here yet"
		"grants":
			if int(reading["grants"]) > value:
				return "it has had relief %s; your rule allows %d" % [TownPetitions.plural(int(reading["grants"]), "time", "times"), value]
		"shortage":
			if roundi(100.0 * float(reading["shortage"])) < value:
				if bool(reading.get("deficit", false)):
					return "the makers fall short of the workplaces' use of tools by %d%%; your rule asks for %d%%" % [roundi(100.0 * float(reading["shortage"])), value]
				return "the town would run short by %d%% of its use; your rule asks for %d%%" % [roundi(100.0 * float(reading["shortage"])), value]
		"essential":
			if bool(reading["essential"]):
				return "they make %s now, essential work" % str(TownPetitions.WORK_NAMES.get(str(reading["own"]), reading["own"]))
		"after":
			if str(reading["good"]) == TownInfluence.ACTIVITY_FOOD and roundi(100.0 * float(reading["after"])) < value:
				return "the town would make %d%% of what it eats; your rule asks for %d%%" % [roundi(100.0 * float(reading["after"])), value]
		"tools":
			# A reading without the field (the switch since turned off) holds.
			if reading.has("tools_months") and not bool(reading["tools_keeps_up"]) and float(reading["tools_months"]) < float(value):
				return "the tools would hold about %d months at this size; your rule asks for %d" % [floori(float(reading["tools_months"])), value]
		"deficit":
			if bool(reading.get("deficit", false)) and roundi(100.0 * float(reading["shortage"])) < value:
				return "the makers fall short of the workplaces' use of tools by %d%%; your rule asks for %d%%" % [roundi(100.0 * float(reading["shortage"])), value]
		"covered":
			if str(reading["good"]) != "" and str(reading["good"]) != TownInfluence.ACTIVITY_FOOD and not bool(reading["covered"]):
				return "the town would run short of %s within the season" % str(TownPetitions.WORK_NAMES.get(str(reading["good"]), reading["good"]))
	return ""

# The budget's season and the quota's year are the calendar's, the one the councils keep
# (City.get_season_index, get_day_of_year), so a budget is new on the council's day. What was spent
# counts while the season is the same and less than a season has passed since; what was welcomed,
# while less than a year has passed and the year hasn't turned (the day of the year hasn't gone back).
static func get_quota_taken(city: City, rule: Dictionary) -> int:
	if not rule.has("quota_day") or city.construction.day - int(rule["quota_day"]) >= Calendar.DAYS_PER_YEAR or city.get_day_of_year() < int(rule.get("quota_day_of_year", 0)):
		return 0
	return int(rule.get("quota_taken", 0))

static func get_budget_spent(city: City, rule: Dictionary) -> int:
	if not rule.has("budget_day") or int(rule.get("budget_season", -1)) != city.get_season_index() or city.construction.day - int(rule["budget_day"]) >= Calendar.DAYS_PER_MONTH * 3:
		return 0
	return int(rule.get("budget_spent", 0))

# The season's budget in food: its days of the town's eating as the town eats now.
static func get_budget_food(city: City, rule: Dictionary) -> int:
	return int(ceil(float(int(rule.get(BUDGET, 0))) * get_eating(city)))

static func describe_answer(kind: String, name: String, record: Dictionary, reading: Dictionary, choice: String, why_not: String) -> String:
	if why_not != "":
		var did: Dictionary = {TownPetitions.NEWCOMER: "turned %s away" % name, TownPetitions.SETTLER: "built no home for settlers", TownPetitions.RELIEF: "refused %s food" % name, TownPetitions.WORK: "declined to back %s" % name, TownPetitions.CALLING: "put off %s's calling" % name}
		return "The %s %s: %s." % [RULE_NAMES[kind], did[kind], why_not]
	match kind:
		TownPetitions.NEWCOMER:
			return "The welcome rule took in %s: food holds %d days." % [name, floori(float(reading["food_days"]))]
		TownPetitions.SETTLER:
			return "The homes rule planned a home for settlers: food holds %d days, timber %d." % [floori(float(reading["food_days"])), int(reading["timber"])]
		TownPetitions.RELIEF:
			return "The relief rule gave %s %d food: the community keeps %d days." % [name, int(record.get("amount", 0)), floori(float(reading["after_days"]))]
		TownPetitions.WORK:
			if bool(reading.get("deficit", false)):
				return "The backing by-law backed %s in tools: the makers fall short of the workplaces' use by %d%%." % [name, roundi(100.0 * float(reading["shortage"]))]
			return "The backing by-law backed %s in %s: the town would run short by %d%%." % [name, TownPetitions.WORK_NAMES.get(str(record["activity"]), record["activity"]), roundi(100.0 * float(reading["shortage"]))]
		TownPetitions.CALLING:
			return "The callings by-law is building %s's %s: food holds %d days." % [name, FamilyInitiative.describe_type(str(record["building"]), false), floori(float(reading["food_days"]))]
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
# against. A misfire is noted on the entry and tallied, and its rule is flagged for review at the
# next council.
static func check_misfires(city: City, today: int) -> void:
	for entry: Dictionary in city.policy_log:
		if str(entry["by"]) != BY_RULE or bool(entry["checked"]):
			continue
		var why: String = find_misfire(city, entry)
		if why != "":
			entry["misfire"] = why
			entry["misfire_day"] = today
			entry["checked"] = true
			TownPetitions.count(city, "%s:misfire:policy" % entry["kind"])
			var rule: Dictionary = city.policies.get(str(entry["kind"]), {})
			if not rule.is_empty() and str(rule.get("review", "")) == "":
				rule["review"] = why
		elif today - int(entry["day"]) >= EconomyBalance.POLICY_REVIEW_DAYS:
			entry["checked"] = true

static func find_misfire(city: City, entry: Dictionary) -> String:
	var days: int = int(entry["days"])
	var name: String = str(entry["name"])
	var kind: String = str(entry["kind"])
	var said_yes: bool = str(entry["answer"]) == TownPetitions.ANSWERS[kind][0]
	match kind:
		TownPetitions.NEWCOMER, TownPetitions.SETTLER:
			# A family turned away is gone, and a home not built leaves nothing to watch.
			if not said_yes:
				return ""
			var food_days: float = get_food_days(city)
			if food_days < float(days):
				return "food fell to %d days after it %s, below the rule's %d" % [floori(food_days), "took in " + name if name != "" else "planned a home", days]
			if int(city.resources.get("households_considering_departure", 0)) > int((entry["reading"] as Dictionary).get("leaving", 0)):
				return "a family began to think of leaving after it %s" % ("took in " + name if name != "" else "planned a home")
			# A rule with the tools reading (tools_outlook) is wrong if the tools then fall under half the months it asked for.
			var asked: int = int((city.policies.get(kind, {}).get("conditions", {}) as Dictionary).get("tools", 0))
			if asked > 0 and ToolOutlook.is_on(city):
				var outlook: Dictionary = ToolOutlook.read(city)
				if float(outlook["balance"]) < 0.0 and float(outlook["cover_months"]) < float(asked) / 2.0:
					return "the tools fell to about %d months after it %s, under half the %d the rule asked for" % [floori(float(outlook["cover_months"])), "took in " + name if name != "" else "planned a home", asked]
		TownPetitions.RELIEF:
			if city.get_household_by_id(int(entry["household"])) == null:
				return ("%s left anyway after the rule gave it food" if said_yes else "%s left or came to its end after the rule refused it food") % name
			if not said_yes:
				return ""
			var after: float = float(TownLedger.get_community(city, "food")) / get_eating(city)
			if after < float(days):
				return "the community's food fell to %d days after it gave %s food, below the rule's %d" % [floori(after), name, days]
		TownPetitions.WORK:
			var activity: String = str(entry.get("detail", ""))
			# A tools deficit the by-law declined to back (tools_deficit_work): wrong if the tools then ran out, or
			# fell under half of the petition's months of cover.
			if not said_yes and bool((entry["reading"] as Dictionary).get("deficit", false)):
				var outlook: Dictionary = ToolOutlook.read(city)
				if int(outlook["tools"]) <= 0 or (float(outlook["balance"]) < 0.0 and float(outlook["cover_months"]) < EconomyBalance.TOOL_WORK_PETITION_MONTHS / 2.0):
					return "the tools fell to about %d months after the by-law declined to back %s in tools" % [floori(minf(float(outlook["cover_months"]), 999.0)), name]
			if not said_yes and activity != "" and int(city.resources.get(activity, 0)) <= 0 and FamilyInitiative.count_producers(city, activity) == 0:
				return "the town ran out of %s after the by-law declined to back %s" % [TownPetitions.WORK_NAMES.get(activity, activity), name]
		TownPetitions.CALLING:
			if said_yes:
				var food_days: float = get_food_days(city)
				if food_days < float(days):
					return "food fell to %d days after it built %s's calling, below the by-law's %d" % [floori(food_days), name, days]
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

# {"kind", "change": "set" | "remove" | "step" (with "steps", and "reading", default the kind's
# first) | "add" / "drop" (with "reading": a condition, QUOTA or BUDGET; Village only) | "otherwise"
# (with "to": ASK or the kind's other answer; Village only) | "suspend" | "resume" | "keep"}.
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
			var first: String = get_readings(kind, city)[0]
			city.policies[kind] = {"answer": TownPetitions.ANSWERS[kind][0], "conditions": {first: get_default(kind, first)}, "otherwise": ASK, "set_day": city.construction.day, "suspended": false, "review": "", "reviewing": false}
			return true
		"remove":
			return city.policies.erase(kind)
	if rule.is_empty():
		return false
	var village: bool = is_unlocked(city, VILLAGE)
	var reading: String = str(data.get("reading", get_readings(kind, city)[0]))
	var conditions: Dictionary = rule["conditions"]
	var extra: bool = get_extras(kind).has(reading)
	match str(data.get("change", "")):
		"step":
			var current: int = int(rule.get(reading, -1)) if extra else int(conditions.get(reading, -1))
			if (extra and current < 0) or (not extra and not conditions.has(reading)):
				return false
			var steps: Array = get_steps(reading)
			var at: int = steps.find(current)
			if at < 0:
				at = steps.bsearch(current)
			var to: int = clampi(at + int(data.get("steps", 0)), 0, steps.size() - 1)
			if int(steps[to]) == current:
				return false
			if extra:
				rule[reading] = int(steps[to])
			else:
				conditions[reading] = int(steps[to])
		"add":
			if not village:
				return false
			if extra:
				if int(rule.get(reading, -1)) >= 0:
					return false
				rule[reading] = get_default(kind, reading)
			else:
				if not get_readings(kind, city).has(reading) or conditions.has(reading):
					return false
				conditions[reading] = get_default(kind, reading)
		"drop":
			if extra:
				if int(rule.get(reading, -1)) < 0:
					return false
				rule[reading] = -1
			else:
				if reading == get_readings(kind, city)[0] or not conditions.erase(reading):
					return false
		"otherwise":
			var to: String = str(data.get("to", ""))
			if not village or not [ASK, TownPetitions.ANSWERS[kind][1]].has(to) or to == str(rule.get("otherwise", ASK)):
				return false
			rule["otherwise"] = to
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

# The council card's lines: a tier's unlock since the last council (once), the rules' state, and
# each rule paused for want of its institution.
static func get_council_lines(city: City) -> Array:
	var lines: Array = []
	if not is_on(city):
		return lines
	for tier: String in KINDS.keys():
		if is_unlocked(city, tier) and int(city.policy_unlocked[tier]) > city.council_day - Calendar.DAYS_PER_MONTH * 3:
			if tier == VILLAGE:
				var signal_id: String = str(city.policy_unlocked.get(VILLAGE + SIGNAL_SUFFIX, ""))
				lines.append("The village faces new troubles%s; its old ones can now be settled by by-law, kept in a meeting hall (Community page, Policies)." % (" (%s)" % SIGNAL_NAMES[signal_id] if SIGNAL_NAMES.has(signal_id) else ""))
			else:
				lines.append("The hamlet faces new troubles; its old ones can now be settled by standing rules (Community page, Policies).")
	var active: int = 0
	for kind: String in get_kinds():
		active += 1 if get_state(city, kind) == ACTIVE else 0
	var reviewing: int = get_reviewing(city).size()
	if active > 0 or reviewing > 0:
		lines.append("Policies: %d active%s." % [active, ", %d to review" % reviewing if reviewing > 0 else ""])
	# What rules answered in the player's name last season, refusals included.
	var yes: int = 0
	var no: int = 0
	for kind: String in get_kinds():
		var tally: Dictionary = get_tally(city, kind)
		yes += int(tally["yes"])
		no += int(tally["no"])
	if yes + no > 0:
		lines.append("Rules answered %d last season: %d yes, %d no." % [yes + no, yes, no])
	for kind: String in get_kinds():
		if get_state(city, kind) == PAUSED:
			lines.append("The %s is paused: it needs %s, so its petitions come to you." % [RULE_NAMES[kind], get_missing_institution(city, kind)])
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
	for index in range(city.policy_log.size() - 1, -1, -1):
		var entry: Dictionary = city.policy_log[index]
		if str(entry["kind"]) != kind:
			continue
		var reading: Dictionary = entry["reading"]
		var what: String = "passed to you" if str(entry["by"]) == PASSED else ("answered yes" if str(entry["answer"]) == TownPetitions.ANSWERS[kind][0] else "answered no")
		var who: String = " (%s)" % entry["name"] if str(entry["name"]) != "" else ""
		var figures: String = ""
		if kind == TownPetitions.WORK:
			figures = "short by %d%% then" % roundi(100.0 * float(reading.get("shortage", 0.0)))
		else:
			figures = "%d days then, %d now" % [floori(float(reading.get("after_days" if kind == TownPetitions.RELIEF else "food_days", 0.0))), floori(get_reading_now(city, kind))]
		var line: String = "%s: %s%s, %s" % [SettlementStage.format_entry_time(city, entry), what, who, figures]
		if str(entry.get("note", "")) != "":
			line += "; " + str(entry["note"])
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
