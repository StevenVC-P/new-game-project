class_name HouseholdEffort
extends RefCounted

# Working to need (owner, 2026-11-19: docs/WORK_TO_NEED.md). "Families may only work as hard as
# they need. If they need nothing, they may not work much." Under a compact, once a month, each
# family settles how hard it works: dedicated, eager, satisfied or lazy. Its stage scales all it
# produces (its holding and its side work); building and helping are unchanged.
#
# What it needs is its own: food and winter fuel for as long as its culture thinks enough, the
# materials its own sites wait for, and tools for the holding it keeps up. A good it lacks counts at
# the market's price in food, whether or not it makes that good: a farming family short of wood works
# harder to have food to trade for it. What it has is its own share, its larder, and the stores it
# counts on (the release, by its stance: hoarders count on all of their part, ordinary families on
# half, proud ones on none).
#
# How far need moves it is cultural: diligence, ambition, perfectionist, keepers of craft and
# expedient, and the town's wisdoms, each where it bears on the family (add_wisdom_appeals).
# A family short of food to eat works as hard as it can: everyone survives first.

const DEDICATED: int = 0
const EAGER: int = 1
const SATISFIED: int = 2
const LAZY: int = 3
const STAGE_NAMES: Array[String] = ["Dedicated", "Eager", "Satisfied", "Lazy"]
# How much of their part of the community's stores families of each stance count as theirs.
const COUNTED_STORES: Dictionary = {TownRelease.ORDINARY: 0.5, TownRelease.HOARDS: 1.0, TownRelease.PROUD: 0.0}
# Values that move a family to work beyond its need (positive) or stop at it (negative), a point of
# strength each.
const CRAFT_VALUES: Dictionary = {
	"perfectionist": [0.25, "it takes pride in its work"],
	"keepers_of_craft": [0.25, "it keeps its craft"],
	"expedient": [-0.25, "it does what is needed and no more"],
}

static func is_on(city: City) -> bool:
	return TownCompact.is_set(city) and not city.has_meta("no_work_to_need")

static func get_stage_name(household: Household) -> String:
	return STAGE_NAMES[clampi(household.effort_stage, DEDICATED, LAZY)]

# The share of a full effort's output (City.apply_building_output_modifiers, side work).
static func get_output_factor(city: City, household: Household) -> float:
	if household == null or not is_on(city):
		return 1.0
	return float(EconomyBalance.EFFORT_OUTPUT[clampi(household.effort_stage, DEDICATED, LAZY)])

# --- Need -------------------------------------------------------------------------------------

static func get_enough_days(household: Household) -> float:
	var lean: int = HouseholdCharacter.get_strength(household, "thrifty") - HouseholdCharacter.get_strength(household, "lavish")
	return maxf(EconomyBalance.EFFORT_ENOUGH_MIN_DAYS, EconomyBalance.EFFORT_ENOUGH_DAYS + EconomyBalance.EFFORT_ENOUGH_PER_THRIFT * float(lean))

# good -> units the family wants to hold.
static func get_needs(city: City, household: Household) -> Dictionary:
	var days: float = get_enough_days(household)
	var needs: Dictionary = {"food": HouseholdEconomy.get_daily_need(household) * days}
	if TownFuel.is_on(city):
		needs["wood"] = TownFuel.get_household_need(city, household, 3) * days
	for good: String in TownLedger.SHOWN_GOODS:
		var site_need: int = TownMarket.get_project_need(city, household, good)
		if site_need > 0:
			needs[good] = float(needs.get(good, 0.0)) + float(site_need)
	var holding: Building = FamilyInitiative.get_holding(city, household)
	# Under "upkeep_tools_reach" (TOOLS2) also the upkeep the community's tools can't pay.
	if TownMarket.wants_upkeep_tools(city, household, holding):
		needs["tools"] = float(needs.get("tools", 0.0)) + 2.0 * float(holding.get_maintenance_tool_cost())
	# Under "workshop_inputs_at_market" (TOOLS2): a month of its workshop's inputs.
	if holding != null and city.has_meta(TownMarket.WORKSHOP_INPUTS_AT_MARKET):
		var chain: Dictionary = EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(holding.type), {})
		for good: String in (chain.get("inputs", {}) as Dictionary).keys():
			var input_need: int = TownMarket.get_workshop_input_need(city, household, good)
			if input_need > 0:
				needs[good] = float(needs.get(good, 0.0)) + float(input_need)
	return needs

# What the family has of a good, counting the stores it counts on.
static func get_have(city: City, household: Household, good: String) -> float:
	var have: float = float(TownLedger.get_share(household, good))
	if good == "food":
		have += household.larder
	var counted: float = float(COUNTED_STORES.get(TownRelease.get_stance(city, household), 0.5))
	if counted > 0.0 and not city.households.is_empty():
		have += float(maxi(0, TownLedger.get_community(city, good))) * TownRelease.get_release(city) * counted / float(city.households.size())
	return have

# {met: share of the need's worth it has (0-1), plenty: its worth held against its need, counted to
# twice the need, short: the good it lacks most by worth ("" if none)}.
static func get_coverage(city: City, household: Household) -> Dictionary:
	var needs: Dictionary = get_needs(city, household)
	var wanted: float = 0.0
	var met: float = 0.0
	var held: float = 0.0
	var short: String = ""
	var worst: float = 0.0
	for good: String in needs.keys():
		var need: float = float(needs[good])
		if need <= 0.0:
			continue
		var price: float = TownMarket.get_price(city, good)
		var have: float = get_have(city, household, good)
		wanted += need * price
		met += minf(have, need) * price
		held += minf(have, 2.0 * need) * price
		var lack: float = (need - have) * price
		if lack > worst:
			worst = lack
			short = good
	if wanted <= 0.0:
		return {"met": 1.0, "plenty": 2.0, "short": ""}
	return {"met": met / wanted, "plenty": held / wanted, "short": short}

static func get_food_days(household: Household) -> float:
	return (float(TownLedger.get_share(household, "food")) + household.larder) / maxf(0.5, HouseholdEconomy.get_daily_need(household))

# --- The decision -----------------------------------------------------------------------------

# Scored terms for working harder (positive) or easing off (negative).
static func get_desire(city: City, household: Household) -> Dictionary:
	var terms: Array = []
	var coverage: Dictionary = get_coverage(city, household)
	var met: float = float(coverage["met"])
	var plenty: float = float(coverage["plenty"])
	if met < 1.0:
		SocialDecisions.add(terms, EconomyBalance.EFFORT_NEED_WEIGHT * (1.0 - met), "it is short of %s" % GoodsNeedBucketHelper.get_good_display_name(str(coverage["short"])).to_lower())
	elif plenty > 1.0:
		SocialDecisions.add(terms, -EconomyBalance.EFFORT_PLENTY_WEIGHT * minf(1.0, plenty - 1.0), "it has what it needs")
	var diligence: int = SocialDecisions.axis(household, HouseholdCharacter.DILIGENCE)
	if diligence != 0:
		SocialDecisions.add(terms, 0.75 * diligence, "it is glad of the work" if diligence > 0 else "it guards its rest")
	var ambition: int = SocialDecisions.axis(household, HouseholdCharacter.AMBITION)
	if ambition != 0:
		SocialDecisions.add(terms, 0.25 * ambition, "it wants to get on" if ambition > 0 else "it is content with little")
	for value_id: String in CRAFT_VALUES.keys():
		var strength: int = HouseholdCharacter.get_strength(household, value_id)
		if strength > 0:
			SocialDecisions.add(terms, float(CRAFT_VALUES[value_id][0]) * strength, str(CRAFT_VALUES[value_id][1]))
	TownMood.add_work_term(city, household, terms)
	var appeals: Dictionary = add_wisdom_appeals(city, household, plenty, terms)
	var survival: bool = get_food_days(household) < EconomyBalance.EFFORT_SURVIVAL_DAYS and met < 1.0
	return {"score": SocialDecisions.sum(terms) + FamilyInitiative.get_noise(city, household, "effort"), "terms": terms, "appeals": appeals, "survival": survival}

# Each wisdom gives its own reason to work on (owner, 2026-11-20: "the other wisdoms should find a
# means to increase the production as well"), each only where it bears on the family, through the
# wisdom's appeal as in every other decision. wisdom -> appeal added.
# - Take Pride in Your Work: always; doing work well is its own reason.
# - Prepare for Hard Times: while the family hasn't put by half again what it needs.
# - We Endure Together: while the town runs dangerously short of food or wood, for the neighbours.
# - Respect What Others Build: while the family has less of its own than the town's middle, or its
#   own site waits for materials: something of its own to show.
static func add_wisdom_appeals(city: City, household: Household, plenty: float, terms: Array) -> Dictionary:
	var appeals: Dictionary = {GuidingWisdom.PRIDE: GuidingWisdom.add_appeal(city, household, GuidingWisdom.PRIDE, terms)}
	if plenty < EconomyBalance.EFFORT_PREPARED_PLENTY:
		appeals[GuidingWisdom.PREPARE] = GuidingWisdom.add_appeal(city, household, GuidingWisdom.PREPARE, terms)
	if GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_FOOD) or GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_WOOD):
		appeals[GuidingWisdom.ENDURE] = GuidingWisdom.add_appeal(city, household, GuidingWisdom.ENDURE, terms)
	if is_below_middle(city, household) or has_waiting_site(city, household):
		appeals[GuidingWisdom.RESPECT] = GuidingWisdom.add_appeal(city, household, GuidingWisdom.RESPECT, terms)
	return appeals

static func is_below_middle(city: City, household: Household) -> bool:
	if city.households.size() < 2:
		return false
	var wealth: Array[float] = []
	for other: Household in city.households:
		wealth.append(TownMarket.get_wealth(other, city))
	wealth.sort()
	return TownMarket.get_wealth(household, city) < wealth[wealth.size() / 2]

static func has_waiting_site(city: City, household: Household) -> bool:
	for good: String in TownLedger.SHOWN_GOODS:
		if TownMarket.get_project_need(city, household, good) > TownLedger.get_share(household, good):
			return true
	return false

static func get_target(score: float) -> int:
	for stage: int in EconomyBalance.EFFORT_STAGE_SCORES.size():
		if score >= EconomyBalance.EFFORT_STAGE_SCORES[stage]:
			return stage
	return LAZY

# Monthly (HouseholdMigration.advance_month), after the market day: each family moves one stage at
# most toward what it wants now.
static func advance_month(city: City) -> void:
	DayRunner.run_all(get_month_parts(city))

static func get_month_parts(city: City) -> Array:
	if not is_on(city):
		return []
	var parts: Array = [FamilyInitiative.open_memo.bind(city)]
	parts.append_array(DayRunner.each(city.households, func(household: Household) -> void: decide(city, household)))
	parts.append(FamilyInitiative.close_memo.bind(city))
	return parts

static func decide(city: City, household: Household) -> void:
	var desire: Dictionary = get_desire(city, household)
	var score: float = float(desire["score"])
	var target: int = DEDICATED if bool(desire["survival"]) else get_target(score)
	household.effort_stage = clampi(household.effort_stage + signi(target - household.effort_stage), DEDICATED, LAZY)
	var appeals: Dictionary = desire["appeals"]
	for wisdom: String in appeals.keys():
		GuidingWisdom.record_if_at_stake(city, household, wisdom, target <= EAGER, score, EconomyBalance.EFFORT_STAGE_SCORES[EAGER], float(appeals[wisdom]))
	var harder: bool = household.effort_stage <= EAGER
	var reasons: Array[String] = ["it must eat first"]
	if not bool(desire["survival"]):
		reasons = FamilyInitiative.get_reasons(desire["terms"], harder, 2)
	household.effort_note = get_stage_name(household) + (": " + "; ".join(reasons) if not reasons.is_empty() else "")

# Families at each stage: [dedicated, eager, satisfied, lazy].
static func count_stages(city: City) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0]
	for household: Household in city.households:
		counts[clampi(household.effort_stage, DEDICATED, LAZY)] += 1
	return counts
