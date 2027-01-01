class_name TownMood
extends RefCounted

# What families do about leaders they trust or resent (docs/DEFINITION_OF_DONE.md, line 3; numbers in EconomyBalance,
# Mood). Trust already moved for some fifty reasons (TownSocial.adjust_trust) and changed little. Now:
#
# - Work: under a compact part of what a family makes goes to the community, so a family works harder for leaders it
#   trusts and eases off for those it doesn't (add_work_term, in HouseholdEffort). Those who prize standing on their
#   own feel it most; the deferential least.
# - Time and full tables mend a grudge slowly. Going hungry beside a full common store makes one.
# - When enough families have lost faith the town grumbles, then is angry and sends its demand: what it asks follows
#   what the angry families hold. Those who believe in giving want the stores opened; those who believe in keeping
#   want the community to take less. Granting costs the town something and offends those who believe the other.
# - A town that stays defiant with its demand unmet takes it: families stop paying part of what the community asks.
#
# On City.mood, {} when off: {"stage", "months" (at this stage), "why" (causes, worst first), "was" (what each cause
# had moved when last looked at), "demand": {"kind", "month"}, "quiet_until" (month)}.

const CALM: int = 0
const GRUMBLING: int = 1
const ANGRY: int = 2
const DEFIANT: int = 3
const STAGE_NAMES: Array[String] = ["Calm", "Grumbling", "Angry", "Defiant"]

const OPEN_STORES: String = "stores"
const TAKE_LESS: String = "take_less"
const GRANT: String = "grant"
const REFUSE: String = "refuse"

const HUNGRY_BESIDE_PLENTY: String = "it went hungry while the common store held food"

static func is_on(city: City) -> bool:
	return not city.mood.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.mood = {"stage": CALM, "months": 0, "why": [], "was": {}, "demand": {}, "quiet_until": 0}

static func get_stage(city: City) -> int:
	return int(city.mood.get("stage", CALM))

static func get_month(city: City) -> int:
	return int(city.resources.get("migration_month_index", 0))

# --- Work ---------------------------------------------------------------------------------------------------

static func add_work_term(city: City, household: Household, terms: Array) -> void:
	if not is_on(city) or household.trust == 0:
		return
	var weight: float = EconomyBalance.MOOD_WORK_WEIGHT
	for value: String in EconomyBalance.MOOD_WORK_LEANS:
		weight += float(EconomyBalance.MOOD_WORK_LEANS[value]) * HouseholdCharacter.get_strength(household, value)
	SocialDecisions.add(terms, maxf(0.0, weight) * household.trust, "it trusts who it works for" if household.trust > 0 else "it won't sweat for leaders it doesn't trust")

# --- The month ------------------------------------------------------------------------------------------------

# After the month's hardship is reckoned, before its counts are cleared (HouseholdMigration.advance_month).
static func advance_month(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	var plenty: bool = float(TownLedger.get_community(city, "food")) >= EconomyBalance.MOOD_PLENTY_DAYS * TownRule.get_eating(city)
	for household: Household in city.households:
		if household.short_days_this_month >= EconomyBalance.MOOD_HUNGRY_DAYS and plenty:
			city.social.adjust_trust(household, -EconomyBalance.MOOD_HUNGER_GRUDGE, HUNGRY_BESIDE_PLENTY)
		elif household.trust < 0 and not household.suffered_hardship_this_month:
			city.social.adjust_trust(household, EconomyBalance.MOOD_MENDS, "time and full tables")
	var stage: int = read_stage(city)
	city.mood["months"] = int(city.mood["months"]) + 1 if stage == get_stage(city) else 0
	if stage > get_stage(city) and stage >= ANGRY:
		city.settlement.record("mood_%d_%d" % [stage, get_month(city)], "The families were angry with their leaders" if stage == ANGRY else "The families would not be led")
	city.mood["stage"] = stage
	read_causes(city)
	press_demand(city)

# How many have lost faith: one who distrusts the leaders deeply counts whole, one who doubts them in part.
static func get_disaffected(city: City) -> float:
	var lost: float = 0.0
	for household: Household in city.households:
		lost += 1.0 if household.trust <= -2 else (EconomyBalance.MOOD_DOUBT_COUNTS if household.trust == -1 else 0.0)
	return lost / maxf(1.0, city.households.size())

static func read_stage(city: City) -> int:
	var lost: float = get_disaffected(city)
	var stage: int = CALM
	for step: int in range(EconomyBalance.MOOD_STAGES.size()):
		if lost >= EconomyBalance.MOOD_STAGES[step]:
			stage = step + 1
	return stage

# What has cost the leaders most trust since they were last looked at, worst first; looked at once a season.
static func read_causes(city: City) -> void:
	if get_month(city) % 3 != 0 and not (city.mood["was"] as Dictionary).is_empty():
		return
	var was: Dictionary = city.mood["was"]
	var moved: Dictionary = {}
	for cause: String in city.social.trust_by_source:
		var by: float = float(city.social.trust_by_source[cause]) - float(was.get(cause, 0.0))
		if by <= -EconomyBalance.MOOD_CAUSE_WORTH_NAMING:
			moved[cause] = by
	var causes: Array = moved.keys()
	causes.sort_custom(func(a: String, b: String) -> bool: return a < b if is_equal_approx(moved[a], moved[b]) else float(moved[a]) < float(moved[b]))
	city.mood["why"] = causes.slice(0, 2)
	city.mood["was"] = city.social.trust_by_source.duplicate()

# --- The demand -----------------------------------------------------------------------------------------------

static func get_angry(city: City) -> Array[Household]:
	return city.households.filter(func(household: Household) -> bool: return household.trust <= -1)

static func press_demand(city: City) -> void:
	var month: int = get_month(city)
	var demand: Dictionary = city.mood["demand"]
	if not demand.is_empty():
		if get_stage(city) < ANGRY:
			city.mood["demand"] = {}
		elif month - int(demand["month"]) >= EconomyBalance.MOOD_DEMAND_MONTHS:
			answer(city, "")
		return
	if month < int(city.mood["quiet_until"]) or get_stage(city) < ANGRY:
		return
	var kind: String = choose_demand(city)
	if kind != "":
		city.mood["demand"] = {"kind": kind, "month": month}

# What the angry hold decides what they ask, where the town has it to give.
static func choose_demand(city: City) -> String:
	var lean: float = 0.0
	for household: Household in get_angry(city):
		for value: String in TownCompact.GIVING_VALUES:
			lean += float(HouseholdCharacter.get_strength(household, value))
		for value: String in TownCompact.KEEPING_VALUES:
			lean -= float(HouseholdCharacter.get_strength(household, value))
	var can_open: bool = get_stores_part(city) >= city.get_total_population()
	var can_lower: bool = TownCompact.is_set(city) and get_take(city) > 0.0
	if can_open and (lean > 0.0 or not can_lower):
		return OPEN_STORES
	return TAKE_LESS if can_lower else ""

# The community's food beyond what it must keep, and the part of it a demand opens.
static func get_stores_part(city: City) -> int:
	return maxi(0, floori((float(TownLedger.get_community(city, "food")) - EconomyBalance.MOOD_STORES_KEEP_DAYS * TownRule.get_eating(city)) * EconomyBalance.MOOD_STORES_PART))

# The community's part of what families make, over all goods.
static func get_take(city: City) -> float:
	var total: float = 0.0
	for category: String in TownCompact.CATEGORIES:
		total += TownCompact.get_category_rate(city, category)
	return total / TownCompact.CATEGORIES.size()

static func lower_take(city: City, steps: int) -> void:
	for category: String in TownCompact.CATEGORIES:
		TownCompact.change_rate(city, category, -steps)

# The goods stay in the store; whose they are changes, by the head.
static func open_stores(city: City) -> void:
	var part: int = get_stores_part(city)
	var people: int = maxi(1, city.get_total_population())
	for household: Household in city.households:
		TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + part * household.total_population / people)

static func act(city: City, option: Dictionary) -> void:
	if is_on(city) and not (city.mood["demand"] as Dictionary).is_empty() and str(option.get("do", "")) in [GRANT, REFUSE]:
		answer(city, str(option["do"]))

# "" when the leaders let the season pass without a word, which is taken as a refusal and an insult.
static func answer(city: City, given: String) -> void:
	var kind: String = city.mood["demand"]["kind"]
	var angry: Array[Household] = get_angry(city)
	city.mood["demand"] = {}
	city.mood["quiet_until"] = get_month(city) + EconomyBalance.MOOD_QUIET_MONTHS
	TownLife.note_demand(city, given == GRANT)
	if given == GRANT:
		if kind == OPEN_STORES:
			open_stores(city)
		else:
			lower_take(city, 1)
		for household: Household in city.households:
			if angry.has(household):
				city.social.adjust_trust(household, EconomyBalance.MOOD_GRANTED, "the leaders gave way to the families")
			elif would_mind(household, kind):
				city.social.adjust_trust(household, -EconomyBalance.MOOD_MINDED, "the leaders gave way to the angry")
		city.settlement.record("demand_%d" % get_month(city), "The leaders gave way: %s" % ("the common store was opened" if kind == OPEN_STORES else "the community takes less"))
		return
	var defiant: bool = get_stage(city) == DEFIANT
	for household: Household in city.households:
		if angry.has(household):
			city.social.adjust_trust(household, -(EconomyBalance.MOOD_REFUSED if given == REFUSE else EconomyBalance.MOOD_IGNORED), "the leaders refused the families" if given == REFUSE else "the leaders would not even answer")
		elif given == REFUSE and (HouseholdCharacter.get_strength(household, "hierarchical") > 0 or HouseholdCharacter.get_strength(household, "deferential") > 0):
			city.social.adjust_trust(household, EconomyBalance.MOOD_MINDED, "the leaders stood firm")
	if defiant:
		take_it(city, kind)

# Those who lead no longer decide this: the families have.
static func take_it(city: City, kind: String) -> void:
	if kind == OPEN_STORES:
		open_stores(city)
	elif TownCompact.is_set(city):
		lower_take(city, EconomyBalance.MOOD_TAKEN_STEPS)
	for household: Household in get_angry(city):
		city.social.adjust_trust(household, EconomyBalance.MOOD_GRANTED, "the families had their way")
	city.settlement.record("taken_%d" % get_month(city), "The families broke open the common store" if kind == OPEN_STORES else "The families stopped paying what the community asked")

static func would_mind(household: Household, kind: String) -> bool:
	for value: String in (TownCompact.KEEPING_VALUES if kind == OPEN_STORES else TownCompact.GIVING_VALUES):
		if HouseholdCharacter.get_strength(household, value) >= 2:
			return true
	return false

# --- What the player reads --------------------------------------------------------------------------------------

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city) or get_stage(city) == CALM:
		return cards
	var angry: Array[Household] = get_angry(city)
	var why: Array = city.mood["why"]
	var lines: Array = ["%d of %d families have lost faith in their leaders, and work the less for it." % [angry.size(), city.households.size()]]
	if not why.is_empty():
		lines.append("What cost you most this season: %s." % "; ".join(why))
	var demand: Dictionary = city.mood["demand"]
	if demand.is_empty():
		cards.append({"title": "The families are %s" % STAGE_NAMES[get_stage(city)].to_lower(), "lines": lines, "buttons": [], "alert": get_stage(city) >= ANGRY})
		return cards
	var minding: int = city.households.filter(func(household: Household) -> bool: return not angry.has(household) and would_mind(household, demand["kind"])).size()
	var asked: String = "They want the common store opened: %d food, shared out by the head." % get_stores_part(city) if demand["kind"] == OPEN_STORES else "They want the community to take less: %d%% of what they make instead of %d%%." % [roundi(maxf(0.0, get_take(city) - EconomyBalance.COMPACT_RATE_STEP) * 100.0), roundi(get_take(city) * 100.0)]
	lines.append(asked)
	lines.append("Give way: the angry come round a little; %s." % ("no one else minds" if minding == 0 else "%d other %s think less of you" % [minding, "family would" if minding == 1 else "families would"]))
	lines.append("Stand firm: the angry grow angrier%s." % (", and they are ready to take it whatever you say" if get_stage(city) == DEFIANT else ""))
	var left: int = EconomyBalance.MOOD_DEMAND_MONTHS - (get_month(city) - int(demand["month"]))
	lines.append("They will wait %d more %s. No answer is worse than a refusal." % [left, "month" if left == 1 else "months"])
	cards.append({"title": "The families have come to the hall", "lines": lines, "buttons": [
		{"text": "Give way", "action": {"action": "mood", "do": GRANT}},
		{"text": "Stand firm", "action": {"action": "mood", "do": REFUSE}}], "alert": true})
	return cards
