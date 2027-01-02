class_name HomeLadder
extends RefCounted

# How well each home lives (docs/archive/BUILDER_DIRECTION.md, milestone B1; owner, 2026-11-16). It runs in
# every town with a map; each family says what it needs, and a home that has had its needs for a season
# climbs a rung:
#
# - Settlers: every family starts here.
# - Established: housed, fed, warm through the cold, and working a proper workplace kept in tools.
# - Prosperous: also clothed (wool) and with household goods (carved goods).
#
# A rung is earned, not bought: each day records which of its needs a home had, and a month counts
# a need as had when the home had it on nearly every day. RISE_MONTHS such months of every need of
# the next rung lift a home; FALL_MONTHS short of a need of its own rung drop it. A higher rung
# works better and endures hard times longer, a rise makes the family more content, and homes that
# live well draw newcomers (HouseholdMigration). Owner, decision 3: better work and contentment
# only for now; building upgrades and keeping higher tiers come later.
#
# On in every town with a town map, whether the player builds or families lead (owner, 2026-11-21:
# docs/FAMILIES_LEAD_PLAY.md, decision 7; it was the builder's alone from 2026-11-16); comparisons
# switch it off with the meta "no_home_ladder". Numbers in EconomyBalance (Home ladder).

const SETTLERS: int = 0
const ESTABLISHED: int = 1
const PROSPEROUS: int = 2
const NAMES: Array[String] = ["Settlers", "Established", "Prosperous"]

const HOUSED: String = "housed"
const FED: String = "fed"
const WARM: String = "warm"
const TOOLS: String = "tools"
const CLOTHING: String = "clothing"
const GOODS: String = "goods"
# What a home must have to stand on each rung (cumulative: a rung needs the ones below too).
const NEEDS: Array = [
	[],
	[HOUSED, FED, WARM, TOOLS],
	[HOUSED, FED, WARM, TOOLS, CLOTHING, GOODS],
]
# What each need is, and what answers it, in the player's terms.
const NEED_NAMES: Dictionary = {
	HOUSED: "a proper home",
	FED: "enough food",
	WARM: "a warm hearth",
	TOOLS: "proper work kept in tools",
	CLOTHING: "clothing",
	GOODS: "household goods",
}
const ANSWERS: Dictionary = {
	HOUSED: "Open land for homes. The family builds there itself, once it has timber.",
	FED: "More families raising food. Ask for it, and open land that can be farmed.",
	WARM: "Firewood. Ask for more wood, or give some from the common store.",
	TOOLS: "A proper workshop in place of hand work. The family builds it when it has timber, and tools keep it up.",
	CLOTHING: "Wool, from a family that keeps sheep.",
	GOODS: "Household goods, from a carver. Each takes a tool and a wood, so somebody has to make tools first.",
}
# Where wool must be worked before it is worn (Industries, meta "ind1_cloth").
const CLOTH_ANSWER: String = "Cloth: a hand loom or weaver's shed, with wool from a fold or a trader."
# Where pots are made (Industries, meta "ind1_pottery"): the store keeps the jars its food fills first.
const GOODS_POTTERY_ANSWER: String = "Household goods: a carver (a tool and a wood for every item, so add a toolmaker first), or a potter on clay. The store keeps the jars its food needs before homes get pots."
# The day a home last put on cloth of its own (Household.ladder_supplied, under ind1_cloth).
const OWN_CLOTHING: String = "own_clothing"
# A month counts a need as had when the home had it on this share of its days.
const MONTH_SHARE: float = 0.9
# Days into a month before the month so far stands for what a home lacks (before that, last month).
const LIVE_AFTER_DAYS: int = 5

static func is_on(city: City) -> bool:
	return not city.local_map.is_empty() and not city.has_meta("no_home_ladder")

# --- The day --------------------------------------------------------------------------------------

# What each home had today (City.tick, after the soft needs are met).
static func record_day(city: City) -> void:
	if not is_on(city):
		return
	var clothed: Dictionary = get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING)
	var furnished: Dictionary = get_supplied(city, GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS)
	var town_short: bool = city.resources["food_shortage"] == true
	for household: Household in city.households:
		household.ladder_days += 1
		var had: Dictionary = {
			HOUSED: household.housing_status == Household.RESIDENCE_HOUSED and not city.is_household_in_rough_housing(household),
			FED: not town_short and not household.short_today,
			WARM: not household.cold_today,
			TOOLS: has_proper_work(city, household),
			CLOTHING: wear_own(city, household) or keeps(city, household, CLOTHING, clothed.has(household.id)),
			GOODS: keeps(city, household, GOODS, HomeNeeds.is_furnished(city, household) if HomeNeeds.is_on(city) else furnished.has(household.id)),
		}
		for need: String in had:
			if had[need]:
				household.ladder_met[need] = int(household.ladder_met.get(need, 0)) + 1

# Clothes and household goods last: a home supplied in the last LADDER_SOFT_GOODS_KEEP_DAYS still
# has them, so a day the store had none to give takes nothing away.
static func keeps(city: City, household: Household, need: String, supplied_today: bool) -> bool:
	var today: int = city.construction.day
	if supplied_today:
		household.ladder_supplied[need] = today
	# Honest counting (Industries, "ind1_needs"): the share reached already is the last
	# LADDER_SOFT_GOODS_KEEP_DAYS of draw, so a home has what the town reached it with today.
	if Industries.is_needs_on(city):
		return supplied_today
	return household.ladder_supplied.has(need) and today - int(household.ladder_supplied[need]) <= EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS

# Wear your own first (Industries, "ind1_cloth"): a home whose family holds cloth of its own is
# clothed by it, and puts on a new unit (from its share in the store, TownLedger) when the last one's
# LADDER_SOFT_GOODS_KEEP_DAYS lapse. Its people are not counted in the town's draw
# (City.get_people_clothed_by_town), so side-work cloth clothes its makers before anyone else.
static func clothes_itself(city: City, household: Household) -> bool:
	if not wears_own_cloth(city):
		return false
	return wears_own_still(city, household) or TownLedger.get_share(household, "clothing") >= 1

# Families wear their own cloth only where the ladder records what homes have (is_on) and wool is
# worked first (ind1_cloth): elsewhere nothing would put it on, so the town's draw counts them too.
static func wears_own_cloth(city: City) -> bool:
	return Industries.is_cloth_on(city) and is_on(city)

static func wears_own_still(city: City, household: Household) -> bool:
	return household.ladder_supplied.has(OWN_CLOTHING) and city.construction.day - int(household.ladder_supplied[OWN_CLOTHING]) < EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS

# Whether a home is clothed by its own today, putting on a new unit if it is due (idempotent within
# a day).
static func wear_own(city: City, household: Household) -> bool:
	if not wears_own_cloth(city):
		return false
	if wears_own_still(city, household):
		return true
	if TownLedger.get_share(household, "clothing") < 1 or int(city.resources.get("clothing", 0)) < 1:
		return false
	city.remove_resource("clothing", 1, "need_" + GoodsNeedBucketHelper.BUCKET_CLOTHING)
	TownLedger.charge(household, "clothing", 1)
	household.ladder_supplied[OWN_CLOTHING] = city.construction.day
	city.own_clothing_worn += 1
	return true

# The homes a soft need reached today. The town's store is shared out whole homes at a time, best
# off first (they need it to keep or climb their rung), then oldest family first. Homes clothed by
# their own cloth (ind1_cloth) take none of the town's.
static func get_supplied(city: City, bucket: String) -> Dictionary:
	var result: Dictionary = city.soft_need_results.get(bucket, {})
	var ratio: float = float(result.get("satisfaction_ratio", 0.0)) if str(result.get("status", "")) in ["met", "low"] else 0.0
	var homes: Array[Household] = city.households.duplicate()
	if bucket == GoodsNeedBucketHelper.BUCKET_CLOTHING and Industries.is_cloth_on(city):
		homes = homes.filter(func(h: Household) -> bool: return not wear_own(city, h))
	homes.sort_custom(func(a: Household, b: Household) -> bool: return a.ladder_rung > b.ladder_rung or (a.ladder_rung == b.ladder_rung and a.id < b.id))
	var reached: int = roundi(ratio * homes.size())
	var supplied: Dictionary = {}
	for i in range(mini(reached, homes.size())):
		supplied[homes[i].id] = true
	return supplied

# What answers a need, in the player's terms (ANSWERS; the cloth answer where wool is worked first,
# and the potter where pots are made).
static func get_answer(city: City, need: String) -> String:
	if need == CLOTHING and Industries.is_cloth_on(city):
		return CLOTH_ANSWER
	if need == GOODS and Industries.is_pottery_on(city):
		return GOODS_POTTERY_ANSWER
	if need == HOUSED and FounderBuilds.is_on(city):
		return "Build a house, or answer the family when it asks where to build its own."
	if need == TOOLS and FounderBuilds.is_on(city):
		return "A proper workshop in place of hand work. Build one of its trade and it may move there; tools keep it up."
	return str(ANSWERS[need])

# Works a proper workplace (not hand work) that is kept up.
static func has_proper_work(city: City, household: Household) -> bool:
	for building: Building in city.buildings:
		if building.assigned_household_id == household.id and building.needs_maintenance() and building.maintenance_level >= EconomyBalance.LADDER_KEPT_UP_LEVEL:
			return true
	return false

# --- The month ------------------------------------------------------------------------------------

# Rungs rise and fall (HouseholdMigration.advance_month, before hardship is counted).
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	for household: Household in city.households:
		var had: Array[String] = get_had(household)
		household.ladder_wants = get_missing_from(household, had)
		household.ladder_days = 0
		household.ladder_met = {}
		if household.ladder_rung < PROSPEROUS and needs_met(had, household.ladder_rung + 1):
			household.ladder_ready_months += 1
		else:
			household.ladder_ready_months = 0
		if household.ladder_ready_months >= EconomyBalance.LADDER_RISE_MONTHS:
			household.ladder_rung += 1
			household.ladder_ready_months = 0
			household.ladder_short_months = 0
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + EconomyBalance.FULFILLED_CONTENTMENT)
			city.log_household_lifecycle_event(0, household.id, "HomeRose", NAMES[household.ladder_rung])
			continue
		if household.ladder_rung > SETTLERS and not needs_met(had, household.ladder_rung):
			household.ladder_short_months += 1
		else:
			household.ladder_short_months = 0
		if household.ladder_short_months >= EconomyBalance.LADDER_FALL_MONTHS:
			household.ladder_rung -= 1
			household.ladder_short_months = 0
			household.contentment = maxi(0, household.contentment - 1)
			city.log_household_lifecycle_event(0, household.id, "HomeFell", NAMES[household.ladder_rung])

# The needs a home had over the month so far.
static func get_had(household: Household) -> Array[String]:
	var had: Array[String] = []
	if household.ladder_days <= 0:
		return had
	for need: String in household.ladder_met:
		if float(household.ladder_met[need]) >= float(household.ladder_days) * MONTH_SHARE:
			had.append(need)
	return had

static func needs_met(had: Array[String], rung: int) -> bool:
	for need: String in NEEDS[rung]:
		if not had.has(need):
			return false
	return true

# What a home lacks: for the rung it stands on first (it would slip), then for the next.
static func get_missing_from(household: Household, had: Array[String]) -> Array[String]:
	var missing: Array[String] = []
	var rung: int = mini(PROSPEROUS, household.ladder_rung + 1)
	for need: String in NEEDS[rung]:
		if not had.has(need):
			missing.append(need)
	return missing

# What a home lacks now: this month's days once there are enough of them, else last month's.
static func get_missing(household: Household) -> Array[String]:
	if household.ladder_days >= LIVE_AFTER_DAYS:
		return get_missing_from(household, get_had(household))
	return household.ladder_wants.duplicate()

# Whether there is anything yet to say a home has or lacks: a family that came today has had no day counted.
static func is_judged(household: Household) -> bool:
	return household.ladder_days > 0 or household.ladder_ready_months > 0 or household.ladder_rung > SETTLERS or not household.ladder_wants.is_empty()

# What to tell the player a home lacks. In a family's first days last month's list is empty because there was no last
# month, which read as "has all it needs" to a family in a tent; the days so far are told instead. Decisions go by
# get_missing, as they always have.
static func get_shown_missing(household: Household) -> Array[String]:
	if household.ladder_days > 0 and household.ladder_days < LIVE_AFTER_DAYS and household.ladder_wants.is_empty() and household.ladder_ready_months == 0 and household.ladder_rung == SETTLERS:
		return get_missing_from(household, get_had(household))
	return get_missing(household)

# --- Effects --------------------------------------------------------------------------------------

# A family that lives better works better (City.apply_building_output_modifiers).
static func get_output_factor(city: City, household: Household) -> float:
	if household == null or not is_on(city):
		return 1.0
	return 1.0 + float(EconomyBalance.LADDER_OUTPUT_BONUS[clampi(household.ladder_rung, 0, PROSPEROUS)])

# Hardship a family endures beyond its values (HouseholdMigration.get_departure_threshold): more on
# a higher rung, less while it is slipping from it.
static func get_endurance(household: Household) -> int:
	var endurance: int = household.ladder_rung * EconomyBalance.LADDER_ENDURANCE_PER_RUNG
	if household.ladder_short_months >= EconomyBalance.LADDER_SLIPPING_MONTHS:
		endurance -= EconomyBalance.LADDER_SLIPPING_STRAIN
	return endurance

# Homes that live well draw newcomers (HouseholdMigration.get_attractiveness).
static func get_attraction(city: City) -> int:
	if not is_on(city):
		return 0
	var rungs: int = 0
	for household: Household in city.households:
		rungs += household.ladder_rung
	return mini(EconomyBalance.LADDER_ATTRACTION_MAX, rungs * EconomyBalance.LADDER_ATTRACTION_PER_RUNG)

# The household goods the town's homes use a day (City.get_household_goods_need_demand): one item
# each home every LADDER_GOODS_DAYS_PER_HOME, as clothing is counted.
static func get_goods_demand(housed_homes: int) -> int:
	if housed_homes <= 0:
		return 0
	return maxi(1, ceili(float(housed_homes) / EconomyBalance.LADDER_GOODS_DAYS_PER_HOME))

# --- For the player -------------------------------------------------------------------------------

static func get_rung_name(household: Household) -> String:
	return NAMES[clampi(household.ladder_rung, 0, PROSPEROUS)]

# How many homes stand on each rung.
static func count_rungs(city: City) -> Array[int]:
	var counts: Array[int] = [0, 0, 0]
	for household: Household in city.households:
		counts[clampi(household.ladder_rung, 0, PROSPEROUS)] += 1
	return counts

# What the town's homes lack, most homes first: [{"need", "homes", "slipping", "answer"}]. A home
# lacking a need of the rung it stands on is slipping.
static func get_needs(city: City) -> Array[Dictionary]:
	var by_need: Dictionary = {}
	for household: Household in city.households:
		for need: String in get_missing(household):
			var entry: Dictionary = by_need.get(need, {"need": need, "homes": 0, "slipping": 0, "answer": get_answer(city, need)})
			entry["homes"] = int(entry["homes"]) + 1
			if household.ladder_rung > SETTLERS and NEEDS[household.ladder_rung].has(need):
				entry["slipping"] = int(entry["slipping"]) + 1
			by_need[need] = entry
	var needs: Array[Dictionary] = []
	for need: String in NEEDS[PROSPEROUS]:
		if by_need.has(need):
			needs.append(by_need[need])
	needs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slipping"]) > int(b["slipping"]) or (int(a["slipping"]) == int(b["slipping"]) and int(a["homes"]) > int(b["homes"])))
	return needs

# One line for a family's card: its rung, and what it lacks for the next or to keep this one.
static func describe(household: Household) -> String:
	var missing: Array[String] = get_shown_missing(household)
	var line: String = get_rung_name(household)
	if not is_judged(household):
		return line + ": only just arrived"
	if missing.is_empty():
		if household.ladder_rung >= PROSPEROUS:
			return line + ": has all it needs"
		return line + ": has all it needs for %s (%d of %d months)" % [NAMES[household.ladder_rung + 1].to_lower(), household.ladder_ready_months, EconomyBalance.LADDER_RISE_MONTHS]
	var names: Array[String] = []
	for need: String in missing:
		names.append(NEED_NAMES[need])
	var slipping: bool = household.ladder_rung > SETTLERS and not needs_met_by_missing(missing, household.ladder_rung)
	if slipping:
		return line + ", slipping: lacks " + ", ".join(names)
	return line + ": needs " + ", ".join(names) + " to become " + NAMES[household.ladder_rung + 1].to_lower()

static func needs_met_by_missing(missing: Array[String], rung: int) -> bool:
	for need: String in NEEDS[rung]:
		if missing.has(need):
			return false
	return true
