class_name TownLife
extends RefCounted

# What life in a town is like (docs/FAMILY_TO_WORLD.md, What life is like here; numbers in EconomyBalance, What life is
# like). Before it a town counted as doing well if it was large and fed, which a harsh one can be.
#
# - Five questions (ASKS), and each family has its own answer to each: what the town's rules, its goods and what happened
#   there come to for that family, with the one thing that weighs most. Never what a family believes of it, and nothing
#   is marked good or bad for being believed.
# - The report groups families by their answer, so one town can be the best place there is for its own and a hard one for
#   a stranger. There is no total for the player to read or to raise.
# - Families act on it, each by what it cares for (CARES): one that finds life hard here stands hard times worse, and
#   after long enough of it goes; what is told of the town elsewhere, and who comes because of it, follow.
#
# City.product_lines["life"]: {"homes": {family id: [how hungry it has been of late, how much of that beside a full
# store, months it has found life hard]}, "feels": {family id: -1 to 1}, "town": {ask: -1 to 1}, "back": how open the common store has been of late (0 to 1), "said_no" and "gave_way":
# the day the leaders last refused or granted what the families demanded, "left": the day one last went over it}.

const PART: String = "town_life"
const KEY: String = "life"
const WORK: String = "work"
const SPEAK: String = "speak"
const CHILDREN: String = "children"
const BAD_YEAR: String = "bad_year"
const OTHERS: String = "others"
const ASKS: Dictionary = {
	WORK: "Is their work their own?",
	SPEAK: "Can they speak against who leads?",
	CHILDREN: "What becomes of their children?",
	BAD_YEAR: "Who looks after them in a bad year?",
	OTHERS: "What is it like to be different?",
}
# The same, as what a family says it left over, and as what is told of the town elsewhere.
const LEFT_OVER: Dictionary = {WORK: "its work was never its own here", SPEAK: "no one here would hear it", CHILDREN: "it saw nothing here for its children", BAD_YEAR: "no one here looked after it", OTHERS: "it was never let be one of them"}
# What a family must hold to care about one of them more than the rest.
const CARES: Dictionary = {
	WORK: ["private_holdings", "self_reliant", "free_spirited", "daring", "acquisitive", "keepers_of_craft", "industrious"],
	SPEAK: ["self_governing", "reformist", "egalitarian", "honor_bound", "negotiation"],
	CHILDREN: ["many_children", "hearth_proud", "youth_ascendant", "hopeful", "cautious"],
	BAD_YEAR: ["charitable", "sharing", "common_stores", "communal_labor", "close_knit"],
	OTHERS: ["welcoming", "cosmopolitan", "solitary", "each_to_their_own", "road"],
}
const KEEP_TO_THEIR_OWN: Array[String] = ["insular", "clannish", "traditionalist"]
const TAKE_ANYONE: Array[String] = ["welcoming", "cosmopolitan", "each_to_their_own"]

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city)

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

# --- A family's answers ---------------------------------------------------------------------------------------------

# What every family's answers draw on, looked up once for them all.
static func get_facts(city: City) -> Dictionary:
	var facts: Dictionary = {"state": get_state(city), "day": city.construction.day, "take": TownMood.get_take(city) if TownCompact.is_set(city) else 0.0, "back": float(get_state(city).get("back", TownRelease.get_release(city))), "levies": CommonCall.count_calls(city, CommonCall.LEVY), "speaker": TownRegard.get_speaker(city), "say": CitySay.get_way(city) if CitySay.is_open(city) else "", "food_days": city.get_food_days_stored()}
	var work: Dictionary = {}
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and not work.has(building.assigned_household_id):
			work[building.assigned_household_id] = building
	facts["at_work"] = work
	var counts: Dictionary = {}
	var closed: int = 0
	var open: int = 0
	for household: Household in city.households:
		var holds: Array = HouseholdCharacter.get_held_values(household)
		closed += 1 if KEEP_TO_THEIR_OWN.any(func(value: String) -> bool: return holds.has(value)) else 0
		open += 1 if TAKE_ANYONE.any(func(value: String) -> bool: return holds.has(value)) else 0
		for value: String in holds:
			if not CultureValues.get_category_of(value) in ["", CultureValues.CATEGORY_CALLING]:
				counts[value] = int(counts.get(value, 0)) + 1
	facts["held"] = counts
	facts["homes"] = maxi(1, city.households.size())
	facts["closed"] = float(closed) / float(facts["homes"])
	facts["open"] = float(open) / float(facts["homes"])
	return facts

# {"reading": -1 to 1, "why": the thing that weighs most toward it, of several families: "they ..."}
static func answer(city: City, household: Household, ask: String, facts: Dictionary) -> Dictionary:
	var terms: Array = []
	match ask:
		WORK: add_work(city, household, facts, terms)
		SPEAK: add_speech(city, household, facts, terms)
		CHILDREN: add_children(city, household, facts, terms)
		BAD_YEAR: add_bad_year(city, household, facts, terms)
		OTHERS: add_others(city, household, facts, terms)
	var sum: float = terms.reduce(func(total: float, term: Array) -> float: return total + float(term[0]), 0.0)
	var why: String = ""
	var most: float = 0.0
	for term: Array in terms:
		if (sum >= 0.0) == (float(term[0]) >= 0.0) and absf(float(term[0])) > most:
			most = absf(float(term[0]))
			why = term[1]
	return {"reading": clampf(sum, -1.0, 1.0), "why": why}

static func add_work(city: City, household: Household, facts: Dictionary, terms: Array) -> void:
	terms.append([0.25, "they choose their own work"])
	if household.kept_at_work:
		terms.append([-0.9, "the town keeps them at their work"])
	var building: Building = (facts["at_work"] as Dictionary).get(household.id)
	if TownTenure.is_on(city) and TownTenure.is_workshop(building) and not TownTenure.get_hold(city, building).is_empty():
		var owners: Array = TownTenure.get_owners(city, building)
		if owners.has(household.id):
			terms.append([0.4, "they own the shop they work"])
		elif owners.is_empty():
			terms.append([-0.25, "the shop they work is the town's"])
		else:
			terms.append([-0.55, "they work in another family's shop and pay for it"])
	elif building == null and household.labor_capacity > 0:
		terms.append([-0.3, "they have no work of their own"])
	# What the town takes and gives out again to whoever needs it isn't lost to them: a common store is hard to live by
	# only as far as it stays shut (TownRelease).
	var take: float = float(facts["take"])
	var lost: float = take * (1.0 - EconomyBalance.LIFE_GIVEN_BACK * float(facts["back"]))
	if lost > EconomyBalance.LIFE_FAIR_TAKE:
		terms.append([-(lost - EconomyBalance.LIFE_FAIR_TAKE) * EconomyBalance.LIFE_TAKE, "the town takes %d in every hundred they make%s" % [roundi(take * 100.0), "" if float(facts["back"]) > 0.5 else ", and keeps its store shut"]])
	elif take > EconomyBalance.LIFE_FAIR_TAKE:
		terms.append([0.05, "what they make goes into one store, and it is open to them"])
	elif take > 0.0:
		terms.append([0.15, "they keep most of what they make"])
	if TownLaws.has_law(city, "masters_only") and (building == null or not TownTenure.is_workshop(building)):
		terms.append([-0.35, "the law keeps the crafts for masters' pupils"])

static func add_speech(city: City, household: Household, facts: Dictionary, terms: Array) -> void:
	var state: Dictionary = facts["state"]
	match str(facts["say"]):
		"": pass
		CitySay.LEADER: terms.append([-0.3, "one person decides, and no one asks them"])
		_: terms.append([0.3, "there are people to speak for them"])
	if facts["speaker"] != null:
		terms.append([0.35, "%s speaks for the families" % city.get_household_label((facts["speaker"] as Household).id)])
	elif str(facts["say"]) == "":
		terms.append([-0.1, "no one speaks for the families"])
	var years: float = float(Calendar.DAYS_PER_YEAR * EconomyBalance.LIFE_REMEMBERS_YEARS)
	for told: Array in [["said_no", -0.6, "the families made a demand and were refused"], ["gave_way", 0.45, "the families made a demand and were heard"]]:
		if state.has(told[0]):
			var left: float = 1.0 - float(int(facts["day"]) - int(state[told[0]])) / years
			if left > 0.0:
				terms.append([float(told[1]) * left, told[2]])
	if int(facts["levies"]) > 0:
		terms.append([-0.25 * mini(3, int(facts["levies"])), "the town has come to their sheds and taken what it wanted"])
	var asked: int = 0
	for memory: Dictionary in household.memories:
		match str(memory["kind"]):
			"unheard": asked -= 1
			"food_received", "land_given", "promise_kept": asked += 1
	if asked != 0:
		terms.append([0.3 * clampi(asked, -2, 1), "they asked the town for something and got it" if asked > 0 else "they asked the town for something and no one answered"])

static func add_children(city: City, household: Household, facts: Dictionary, terms: Array) -> void:
	if household.hardship_deaths > 0:
		terms.append([-0.8, "they have buried someone here"])
	var home: Array = ((facts["state"] as Dictionary).get("homes", {}) as Dictionary).get(str(household.id), [0.0, 0.0, 0])
	if float(home[0]) > 0.25:
		terms.append([-0.7 * minf(1.0, float(home[0])), "there have been hungry days at their tables"])
	match household.ladder_rung:
		HomeLadder.SETTLERS: terms.append([-0.1, "they still live as settlers do"])
		HomeLadder.PROSPEROUS: terms.append([0.6, "their homes want for nothing"])
		_: terms.append([0.3, "they are fed, clothed and warm"])
	if household.rough_housing_months > EconomyBalance.ROUGH_HOUSING_GRACE_MONTHS:
		terms.append([-0.35, "they are bringing them up in huts and tents"])
	var parents: Household = city.get_household_by_id(household.parent_household_id) if household.parent_household_id >= 0 else null
	if parents != null and parents.ladder_rung != household.ladder_rung:
		terms.append([0.25, "they live better than their parents do"] if household.ladder_rung > parents.ladder_rung else [-0.25, "they live worse than their parents do"])
	if household.adult_children + household.older_children >= 2 and TownLaws.has_law(city, "one_heir"):
		terms.append([-0.3, "one child will have the home, and the others nothing"])

static func add_bad_year(city: City, household: Household, facts: Dictionary, terms: Array) -> void:
	terms.append([-0.1, "no one has promised them anything"])
	var home: Array = ((facts["state"] as Dictionary).get("homes", {}) as Dictionary).get(str(household.id), [0.0, 0.0, 0])
	if float(home[1]) > 0.1:
		terms.append([-1.1 * minf(1.0, float(home[1]) * 2.0), "they went hungry while the common store held food"])
	elif float(home[0]) > 0.25 and household.grants_received == 0:
		terms.append([-0.5, "they went hungry and no one came"])
	if household.grants_received > 0:
		terms.append([0.4, "the town has fed them when they were short"])
	if household.ties.any(func(tie: Dictionary) -> bool: return bool(tie.get("kin", false)) and city.get_household_by_id(int(tie["with"])) != null):
		terms.append([0.35, "they have kin here"])
	elif household.help_received > 0:
		terms.append([0.3, "neighbours have helped them before"])
	if FamilyDebts.is_on(city) and FamilyDebts.get_owed_by(city, household.id) > 0.0:
		terms.append([-0.2, "they eat on a neighbour's loan"])
	if float(facts["food_days"]) >= EconomyBalance.LIFE_STORED_DAYS:
		terms.append([0.2, "there is food put by"])

static func add_others(city: City, household: Household, facts: Dictionary, terms: Array) -> void:
	var odd: String = get_difference(household, facts)
	if odd == "":
		terms.append([0.4, "they hold what most here hold"])
	else:
		var closed: float = float(facts["closed"]) - float(facts["open"])
		if closed > EconomyBalance.LIFE_CLOSED:
			terms.append([-0.3 - 0.6 * closed, "they hold to other ways, and most here keep to their own"])
		else:
			terms.append([0.3, "they hold to other ways, and no one minds"])
		if TownLaws.has_law(city, "vouched_for"):
			terms.append([-0.25, "the law wants someone to speak for a stranger"])
		if TownLaws.has_law(city, "year_and_a_day"):
			terms.append([0.3, "the law makes anyone one of the town in a year"])
	var foes: int = household.ties.filter(func(tie: Dictionary) -> bool: return HouseholdMemory.get_tie_kind(tie) in ["feud", "rival"]).size()
	if foes > 0:
		terms.append([-0.25 * mini(3, foes), "they have made enemies here"])

# The belief that sets a family apart from most of the town: one whose opposite many hold. "" for one that fits.
static func get_difference(household: Household, facts: Dictionary) -> String:
	for value: String in HouseholdCharacter.get_held_values(household):
		var opposite: String = HouseholdCharacter.get_opposite(value)
		if opposite != "" and float((facts["held"] as Dictionary).get(opposite, 0)) >= EconomyBalance.LIFE_MOST_HOLD * float(facts["homes"]):
			return value
	return ""

static func get_care(household: Household, ask: String) -> float:
	var care: float = EconomyBalance.LIFE_CARES_LEAST
	for value: String in CARES[ask]:
		if HouseholdCharacter.get_strength(household, value) > 0:
			care += 1.0
	return care

# What a family makes of it all, by what it cares for.
static func weigh(household: Household, answers: Dictionary) -> float:
	var sum: float = 0.0
	var cares: float = 0.0
	for ask: String in ASKS:
		var care: float = get_care(household, ask)
		sum += care * float(answers[ask]["reading"])
		cares += care
	return sum / cares

static func answer_all(city: City, household: Household, facts: Dictionary) -> Dictionary:
	var answers: Dictionary = {}
	for ask: String in ASKS:
		answers[ask] = answer(city, household, ask, facts)
	return answers

# --- What comes of it -----------------------------------------------------------------------------------------------

# With the month, before its hungry days are cleared.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var state: Dictionary = city.product_lines.get_or_add(KEY, {"homes": {}, "feels": {}, "town": {}})
	var full: bool = TownLedger.get_community(city, "food") > city.get_food_consumption_for_population(city.get_total_population()) * EconomyBalance.LIFE_FULL_STORE_DAYS
	var homes: Dictionary = {}
	for household: Household in city.households:
		var was: Array = (state["homes"] as Dictionary).get(str(household.id), [0.0, 0.0, 0])
		var hungry: float = minf(1.0, float(household.short_days_this_month) / EconomyBalance.LIFE_HUNGRY_DAYS)
		homes[str(household.id)] = [snappedf(float(was[0]) * EconomyBalance.LIFE_FADES + hungry * 0.5, 0.001), snappedf(float(was[1]) * EconomyBalance.LIFE_FADES + (hungry * 0.5 if full else 0.0), 0.001), int(was[2])]
	state["homes"] = homes
	# A store is shut for a season by any careful town, so it is the year's habit that counts.
	state["back"] = snappedf(lerpf(float(state.get("back", TownRelease.get_release(city))), TownRelease.get_release(city), EconomyBalance.LIFE_HABIT), 0.001)
	var facts: Dictionary = get_facts(city)
	var feels: Dictionary = {}
	var town: Dictionary = {}
	for household: Household in city.households:
		var answers: Dictionary = answer_all(city, household, facts)
		var feel: float = snappedf(weigh(household, answers), 0.001)
		feels[str(household.id)] = feel
		homes[str(household.id)][2] = int(homes[str(household.id)][2]) + 1 if feel <= EconomyBalance.LIFE_HARD else 0
		for ask: String in ASKS:
			town[ask] = float(town.get(ask, 0.0)) + float(answers[ask]["reading"]) / city.households.size()
	state["feels"] = feels
	for ask: String in town:
		town[ask] = snappedf(town[ask], 0.001)
	state["town"] = town

static func get_feel(city: City, household: Household) -> float:
	return float((get_state(city).get("feels", {}) as Dictionary).get(str(household.id), 0.0))

# How much worse or better a family stands a hard month for what life is like here otherwise.
static func get_strain(city: City, household: Household) -> int:
	if not is_on(city):
		return 0
	var feel: float = get_feel(city, household)
	return 1 if feel <= EconomyBalance.LIFE_HARD else (-1 if feel >= EconomyBalance.LIFE_GOOD else 0)

# A family that has found life hard here for long enough goes, fed or not: at most one a year.
static func get_leaver(city: City) -> Household:
	if not is_on(city) or city.households.size() < EconomyBalance.LIFE_LEAVES_FROM:
		return null
	var state: Dictionary = get_state(city)
	if state.is_empty() or city.construction.day < int(state.get("left", -Calendar.DAYS_PER_YEAR)) + Calendar.DAYS_PER_YEAR:
		return null
	var leaving: Household = null
	for household: Household in city.households:
		if int(((state["homes"] as Dictionary).get(str(household.id), [0.0, 0.0, 0]) as Array)[2]) >= EconomyBalance.LIFE_LEAVES_MONTHS and (leaving == null or get_feel(city, household) < get_feel(city, leaving)):
			leaving = household
	if leaving != null:
		state["left"] = city.construction.day
		city.settlement.record("life_%d" % leaving.id, "%s left: %s" % [city.get_household_label(leaving.id), LEFT_OVER[get_worst(city, leaving)]])
	return leaving

# What weighs on a family most, by what it cares for.
static func get_worst(city: City, household: Household) -> String:
	var facts: Dictionary = get_facts(city)
	var worst: String = WORK
	var least: float = INF
	for ask: String in ASKS:
		var heavy: float = float(answer(city, household, ask, facts)["reading"]) * get_care(household, ask)
		if heavy < least:
			least = heavy
			worst = ask
	return worst

# What is told of it elsewhere, as part of the town's name (GoodName).
static func get_name_points(city: City) -> float:
	var feels: Dictionary = get_state(city).get("feels", {})
	if not is_on(city) or feels.is_empty():
		return 0.0
	return (feels.values().reduce(func(sum: float, feel: float) -> float: return sum + feel, 0.0) / feels.size() - EconomyBalance.LIFE_USUAL) * EconomyBalance.LIFE_NAME

# Who comes because of it: more of those who care for what is good here, fewer of those who care for what isn't.
static func lean(city: City, counts: Dictionary) -> Dictionary:
	var town: Dictionary = get_state(city).get("town", {})
	if not is_on(city) or town.is_empty():
		return counts
	var leaning: Dictionary = counts.duplicate()
	for ask: String in town:
		for value: String in CARES[ask]:
			if leaning.has(value):
				leaning[value] = maxi(0, roundi(float(leaning[value]) * (1.0 + EconomyBalance.LIFE_LEANS * float(town[ask]))))
	return leaning

# The leaders answered what the families demanded (TownMood).
static func note_demand(city: City, granted: bool) -> void:
	if is_on(city):
		(city.product_lines.get_or_add(KEY, {"homes": {}, "feels": {}, "town": {}}) as Dictionary)["gave_way" if granted else "said_no"] = city.construction.day

# Whether life is hard for so many here that no one should call the town a good one, however large and fed it is.
static func is_harsh(city: City) -> bool:
	return get_part(city, func(feel: float) -> bool: return feel <= EconomyBalance.LIFE_HARD) >= EconomyBalance.LIFE_HARSH_PART or (get_state(city).get("town", {}) as Dictionary).values().any(func(reading: float) -> bool: return reading <= EconomyBalance.LIFE_HARSH)

static func get_part(city: City, which: Callable) -> float:
	var feels: Array = (get_state(city).get("feels", {}) as Dictionary).values()
	return float(feels.filter(which).size()) / maxf(1.0, feels.size())

# --- For the player -------------------------------------------------------------------------------------------------

# [{"ask", "groups": [{"state": 1 well, 0 middling, -1 hard, "why", "who": [families]}], the largest first}]
static func read(city: City) -> Array:
	var facts: Dictionary = get_facts(city)
	var report: Array = []
	for ask: String in ASKS:
		var groups: Dictionary = {}
		for household: Household in city.households:
			var found: Dictionary = answer(city, household, ask, facts)
			var state: int = 1 if float(found["reading"]) >= EconomyBalance.LIFE_WELL else (-1 if float(found["reading"]) <= -EconomyBalance.LIFE_WELL else 0)
			var group: Dictionary = groups.get_or_add("%d %s" % [state, found["why"]], {"state": state, "why": found["why"], "who": []})
			(group["who"] as Array).append(household)
		var sorted: Array = groups.values()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["who"].size() > b["who"].size() or (a["who"].size() == b["who"].size() and str(a["why"]) < str(b["why"])))
		report.append({"ask": ask, "groups": sorted})
	return report

static func name_group(city: City, who: Array) -> String:
	if who.size() == city.households.size() and who.size() > 1:
		return "All %d families" % who.size()
	if who.size() == 1:
		return city.get_household_label((who[0] as Household).id)
	if who.size() == 2:
		return "%s and %s" % [city.get_household_label((who[0] as Household).id), city.get_household_label((who[1] as Household).id)]
	return "%d families, %s's among them" % [who.size(), city.get_household_label((who[0] as Household).id)]

const STATES: Dictionary = {1: "Well", 0: "So-so", -1: "Hard"}

# One card: what stands out at each end, and every answer behind it when asked.
static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_state(city).is_empty() or city.households.is_empty():
		return []
	var report: Array = read(city)
	var lines: Array = []
	var more: Array = []
	for state: int in [-1, 1]:
		var most: Dictionary = {}
		var asked: String = ""
		for entry: Dictionary in report:
			for group: Dictionary in entry["groups"]:
				if int(group["state"]) == state and (most.is_empty() or group["who"].size() > most["who"].size()):
					most = group
					asked = entry["ask"]
		if not most.is_empty():
			lines.append("%s %s: %s." % ["Hardest," if state < 0 else "Best,", lower(ASKS[asked]), describe_group(city, most)])
	for entry: Dictionary in report:
		more.append(ASKS[entry["ask"]])
		for group: Dictionary in (entry["groups"] as Array).slice(0, EconomyBalance.LIFE_GROUPS_SHOWN):
			more.append("   %s. %s." % [STATES[int(group["state"])], describe_group(city, group)])
		var rest: int = (entry["groups"] as Array).slice(EconomyBalance.LIFE_GROUPS_SHOWN).reduce(func(sum: int, group: Dictionary) -> int: return sum + group["who"].size(), 0)
		if rest > 0:
			more.append("   %s more, each for its own reason." % TownPetitions.plural(rest, "family", "families"))
	var away: int = int(city.resources.get("turned_away_households", 0))
	if away > 0:
		more.append("   At the gate: %s turned away since the founding." % TownPetitions.plural(away, "family has been", "families have been"))
	var hard: int = (get_state(city)["feels"] as Dictionary).values().filter(func(feel: float) -> bool: return feel <= EconomyBalance.LIFE_HARD).size()
	return [{"kind": "card", "title": "What life is like here", "tag": "" if hard == 0 else "%s it hard" % ("one family finds" if hard == 1 else "%d families find" % hard), "tone": "caution" if is_harsh(city) else "", "lines": lines,
		"muted": ["Answered family by family, from the town's rules and what has happened to each. Families weigh it, each by what it cares for, when they stay, leave or come."],
		"more": {"id": "town_life", "title": "All five questions", "lines": more}, "buttons": [], "columns": 1}]

static func lower(words: String) -> String:
	return words.left(1).to_lower() + words.substr(1).trim_suffix("?")

# "3 families, Ada Radley's among them: they own the shop they work". One family is "it".
static func describe_group(city: City, group: Dictionary) -> String:
	var why: String = group["why"] if group["why"] != "" else "nothing either way"
	return "%s: %s" % [name_group(city, group["who"]), why]

# --- A town of other people's --------------------------------------------------------------------------------------

# The same questions of a town the player doesn't rule, from what is on record of it (WorldTowns): two lines at most, by
# kind of family, for the world map.
static func describe_far(world: WorldMapData, state: Dictionary, id: int) -> Array[String]:
	var town: Dictionary = (state.get("towns", {}) as Dictionary).get(id, {})
	if town.is_empty() or int(town.get("empty", -1)) >= 0 or (town.get("folk", {}) as Dictionary).is_empty():
		return []
	var troubles: Array[String] = []
	var log: Array = state.get("town_log", [])
	for index: int in range(log.size() - 1, -1, -1):
		var entry: Dictionary = log[index]
		if int(entry["year"]) < int(log[-1]["year"]) - EconomyBalance.LIFE_FAR_YEARS:
			break
		var told: String = {WorldTowns.HUNGER: "hunger", WorldTowns.FEVER: "fever", WorldTowns.SACK: "soldiers"}.get(entry["kind"], "")
		if int(entry["town"]) == id and told != "" and not troubles.has(told):
			troubles.append(told)
	var counts: Dictionary = WorldPeoples.mix(world, town["folk"])
	var sum: Callable = func(values: Array[String]) -> int: return values.reduce(func(total: int, value: String) -> int: return total + int(counts.get(value, 0)), 0)
	var closed: bool = int(sum.call(KEEP_TO_THEIR_OWN)) > int(sum.call(TAKE_ANYONE))
	var own: String = {TradeWake.KEPT: "their neighbours feed them in a bad year", TradeWake.LEFT: "each has the trade it was born to, and no other", TradeWake.TURNED: "anyone may take up any trade"}[TradeWake.get_fate(world, town["folk"])]
	return [
		"Life there, for its own: %s. %s" % [own, "No child has died of want or war of late." if troubles.is_empty() else "Children have died of %s these last years." % " and ".join(troubles)],
		"For a stranger: %s." % ("most keep to their own, and a stranger stays one" if closed else "people of other ways live there and are let be"),
	]
