class_name TownPetitions
extends RefCounted

# Petitions and councils (owner, 2026-11-21: docs/FAMILIES_LEAD_PLAY.md). Where families lead, the
# player's play was mostly watching: levers set once, nothing brought to them. Here families bring
# the player small decisions, and the seasons bring a council.
#
# A petition grows out of the town's real state, never an invented event or a shortage made to
# order. Each has two answers, and each answer acts through a system that already exists; the family
# remembers it (trust in the gathering, TownSocial.adjust_trust) and draws its own lesson from it
# (HouseholdMemory.experience), so the player's answers shape the town's culture over a playthrough:
# - relief: a family in danger, its own means spent, asks for food from the community's stores
#   (TownLedger shares: give, or refuse);
# - land: a family waits for a home and the town has no room left on its residential land (HomeSites:
#   set a block aside, or not now);
# - work: the town makes none of something essential and will run short within the season, and the
#   family best suited could take it up if the town backs it (the backing is a term in its choice of
#   work, as keeping a family at its work is, and brings its review forward: OccupationReview);
# - newcomer: a family has arrived and asks to stay (welcome it, or turn it away). Its values
#   join the town's mix if it stays;
# - settler: a family from the region would settle, but no house stands empty (build a home for
#   newcomers, or not now). Growth against the timber and hands a home costs;
# - calling: a family wants work of its calling that only the town builds, a carver's shop, a
#   quarry, a watch post (build it, with the family to work it, or not now). The player building
#   what families can't is the commons this game gives the player.
# - commons (C2b, with commissions on: TownCommissions): a family asks for a common work near its
#   home (a well, a storehouse, a watch post, a meeting hall) from a reading the town already shows
#   (commission it near the family's home, or not now). It waits for the council.
# Relief, work and land arise in trouble; settlers and callings in a town doing well, so a well-led
# town still brings the player decisions.
#
# A petition no one answers lapses after PETITION_EXPIRY_DAYS, and the family goes on as it would
# have without one: no food is given, no land set aside, no backing, the newcomer stays. So a town
# no player answers plays exactly as before. The pace is governed (PETITION_MIN_GAP_DAYS,
# PETITION_MAX_OPEN), so the player decides often without being swamped.
#
# Silence counts as an answer (docs/DECISION_CARDS.md, fix 1; the part "silence_counts", on in a whole
# world): a family's request that lapses costs what "no" costs (lapse), once a season from one family at
# most, and a newcomer left waiting goes as if turned away. Until then an honest "no" did worse than
# saying nothing. No cost where nobody is there to mind (a settler) or a standing answer covers the kind.
#
# A council opens at each season's start (after the first), for COUNCIL_DAYS: the moment to set the
# town's course with the levers that exist (the tax, giving back, the priority, a wisdom). It changes
# nothing by itself; it is the management spike, and the levers stay changeable at any time.
#
# FL2 (owner decisions 9b and 10, docs/FAMILIES_LEAD_PLAY.md). FL1 brought petitions one at a time, a
# steady drip that would pause the game every 1.5-2 minutes. Now only urgent petitions (relief, a
# newcomer) come as they arise, paced among themselves as before; the others (work, land, calling,
# a settler blocked since the last council) wait for the season's council and are brought to it
# together, up to PETITION_COUNCIL_MAX, so the council is a spike and the game pauses for councils
# and urgent petitions only. And a calling's card shows what the town would lose (get_calling_cost):
# FL1's "yes" took a food producer off the land with no warning. The meta "no_calling_cost" restores
# FL1's calling card.
#
# FL3 (owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md). Newcomers' petitions were
# most of FL2's pauses. Now a newcomer is noted on arrival (City.newcomers_waiting) and brought to the
# next council, first among the kinds it takes in turn; one not brought stays, as an unanswered one
# does. Its card says how long it has lived here and what work it would leave.
#
# Standing policies (POL1a, TownPolicies, behind the meta "pol1a_policies"): before a petition opens
# (bring), a rule for its kind may answer it through apply_answer, the player's own answer, without a
# pause or a place in the governor's gap or caps; a petition it passes up opens as before, its card
# saying why the rule didn't decide it. Each kind's reading (get_reading) is the numbers its card
# shows and its rule tests. Village by-laws (POL1b) answer work and calling petitions too, and may
# give the "no"; a work petition a by-law answered at a council isn't brought for another family.
# Numbers in EconomyBalance (Petitions and councils).

const RELIEF: String = "relief"
const LAND: String = "land"
const WORK: String = "work"
const NEWCOMER: String = "newcomer"
const SETTLER: String = "settler"
const CALLING: String = "calling"
# C2b (TownCommissions): a family asks for a common work near its home.
const COMMONS: String = "commons"
const COUNCIL: String = "council"

const GIVE: String = "give"
const REFUSE: String = "refuse"
const SET_ASIDE: String = "set_aside"
const NOT_NOW: String = "not_now"
const BACK: String = "back"
const DECLINE: String = "decline"
const WELCOME: String = "welcome"
const BUILD_HOME: String = "build_home"
const BUILD_IT: String = "build_it"
const TURN_AWAY: String = "turn_away"
const LAPSED: String = "lapsed"
const SILENCE: String = "silence_counts"
const COMMISSION: String = "commission"

# Each kind's answers, the first the generous one.
const ANSWERS: Dictionary = {RELIEF: [GIVE, REFUSE], LAND: [SET_ASIDE, NOT_NOW], WORK: [BACK, DECLINE], NEWCOMER: [WELCOME, TURN_AWAY], SETTLER: [BUILD_HOME, NOT_NOW], CALLING: [BUILD_IT, NOT_NOW], COMMONS: [COMMISSION, NOT_NOW]}
# The workplace each essential activity is petitioned for.
# The iron line's stages (C3b, under "c3_iron_line"; IronLine.STAGE_WORK): the good a stage makes is the
# petition's activity, as food, wood and tools are.
const WORK_OCCUPATIONS: Dictionary = {TownInfluence.ACTIVITY_TOOLS: "toolmaker", TownInfluence.ACTIVITY_WOOD: "woodcutter", TownInfluence.ACTIVITY_FOOD: "farm", "ore": "mine", "charcoal": "collier", "iron": "bloomery"}
const WORK_NAMES: Dictionary = {TownInfluence.ACTIVITY_TOOLS: "tools", TownInfluence.ACTIVITY_WOOD: "wood", TownInfluence.ACTIVITY_FOOD: "food", "ore": "ore digging", "charcoal": "charcoal burning", "iron": "smelting"}
# A backed family's pull toward the work it is backed in (as strong as a calling).
const BACKED_WEIGHT: float = 3.0
# Relief is looked for weekly, on this day of the week; work and land monthly, on this day.
const RELIEF_WEEKDAY: int = 3
const MONTH_DAY: int = 12
# A family does not bring the same kind of petition again for this long.
const REPEAT_DAYS: int = 120
const SEASON_NAMES: Array[String] = ["spring", "summer", "autumn", "winter"]
# A calling waits this many months before the family petitions for it.
const CALLING_PETITION_MONTHS: int = 2
# Calling work the town builds, and what each needs standing first to have anything to work. Hand
# work families take up themselves (FamilyInitiative.get_occupations) never needs a petition.
const CALLING_NEEDS: Dictionary = {
	"quarry": [], "carver": [], "watch_post": [], "brickworks": [], "lime_kiln": [],
	"stonecutter": ["quarry"], "mason_yard": ["quarry"], "sculptor": ["quarry"],
	"tileworks": ["brickworks"], "mortar_yard": ["lime_kiln"], "paver_yard": ["quarry"],
}
# How far from the stockpile a workshop's site is looked for.
const SITE_RADIUS: int = 20
# The petition with no family yet (a settler) carries this household id.
const NO_HOUSEHOLD: int = -1
# The kinds that wait for the council (FL2; newcomers first, FL3), in the order the council's scan
# takes them.
const COUNCIL_KINDS: Array[String] = [NEWCOMER, WORK, LAND, CALLING, SETTLER, COMMONS]
# In City.petition_recent: the day a settler was last turned back for want of a house, kept until the
# next council brings it (FL2). Not a "kind:household" key, so it never reads as a recent petition.
const SETTLER_BLOCKED_KEY: String = "settler_blocked"

static func is_on(city: City) -> bool:
	return city.influence.enabled and city.role == City.ROLE_PLAYER and not city.has_meta("no_petitions")

# Daily, at the end of City.tick.
static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var today: int = city.construction.day
	expire(city, today)
	var council_opened: bool = update_council(city, today)
	if today % Calendar.DAYS_PER_MONTH == MONTH_DAY:
		clear_backing(city, today)
	if council_opened:
		TownPolicies.on_council(city)
		gather_for_council(city, today)
	TownPolicies.advance_day(city, today)
	var paced: bool = can_open(city, today)
	# Relief is looked for weekly. A rule's answer counts toward neither the gap nor the cap, so where
	# a relief rule stands the scan runs even while the pace holds petitions back.
	if today % 7 == RELIEF_WEEKDAY and (paced or TownPolicies.answers(city, RELIEF)):
		var relief: Dictionary = find_relief(city, today)
		if not relief.is_empty() and not TownPolicies.decide(city, relief, today) and paced:
			open(city, relief, today)

# A family has just arrived (HouseholdMigration.resolve_arrival): it asks to stay. With FL3 it waits
# for the next council, unless a welcome rule takes it in now.
static func on_arrival(city: City, household: Household) -> void:
	if not is_on(city):
		return
	var today: int = city.construction.day
	var record: Dictionary = {"kind": NEWCOMER, "household": household.id}
	record["arrived"] = today
	# On arrival a rule may only welcome; its "no" waits for the council (find_newcomer, bring).
	if not TownPolicies.decide(city, record, today, false):
		city.newcomers_waiting.append({"household": household.id, "day": today})

# A family from the region would have come this month (the arrival roll passed) but no house stands
# empty (HouseholdMigration.resolve_arrival).
# The family's coming waits for the next council (gather_for_council).
static func on_settler_blocked(city: City) -> void:
	var today: int = city.construction.day
	if not is_on(city):
		return
	# A house for them is already going up: asking for another would only add to what stands unbuilt.
	if FounderBuilds.is_on(city) and FounderBuilds.count_empty_houses(city) > 0:
		return
	# A homes rule builds now, rather than at the council, if it can; a record it passes up keeps why.
	var record: Dictionary = {}
	if TownPolicies.answers(city, SETTLER):
		record = find_settler(city, today)
		if not record.is_empty() and TownPolicies.decide(city, record, today):
			return
	city.petition_recent[SETTLER_BLOCKED_KEY] = today

# A settler petition, unless one is open or was brought within REPEAT_DAYS.
static func find_settler(city: City, today: int) -> Dictionary:
	if city.petitions.any(func(r: Dictionary) -> bool: return str(r["kind"]) == SETTLER):
		return {}
	var key: String = "%s:%d" % [SETTLER, NO_HOUSEHOLD]
	if city.petition_recent.has(key) and today - int(city.petition_recent[key]) < REPEAT_DAYS:
		return {}
	return {"kind": SETTLER, "household": NO_HOUSEHOLD}

# The pace of petitions as they arise. Petitions brought to a council are the council's own batch and
# count toward neither the gap nor the cap (with FL1's pacing there are none).
static func can_open(city: City, today: int) -> bool:
	if city.petitions.filter(func(r: Dictionary) -> bool: return not bool(r.get("council", false))).size() >= EconomyBalance.PETITION_MAX_OPEN:
		return false
	return city.petition_last_day < 0 or today - city.petition_last_day >= EconomyBalance.PETITION_MIN_GAP_DAYS

static func open(city: City, record: Dictionary, today: int, at_council: bool = false) -> void:
	record["id"] = city.petition_next_id
	record["day"] = today
	if at_council:
		record["council"] = true
	city.petition_next_id += 1
	city.petitions.append(record)
	if not at_council:
		city.petition_last_day = today
	city.petition_recent["%s:%d" % [record["kind"], int(record["household"])]] = today
	city.decisions_opened += 1
	if record.has("policy_note"):
		TownPolicies.note_passed(city, record, today)

# A petition found: a standing rule answers it, or it opens. Returns whether it opened.
static func bring(city: City, record: Dictionary, today: int, at_council: bool = false) -> bool:
	if TownPolicies.decide(city, record, today):
		return false
	open(city, record, today, at_council)
	return true

# At a council's opening (FL2): the non-urgent scans run, and up to PETITION_COUNCIL_MAX of what they
# find open with it the same day, taking the kinds in turn so one kind doesn't crowd out the rest. A
# settler is brought only if one was turned back since the last council and no house stands empty now.
# Newcomers waiting (FL3) come first in each turn; those not brought stay, as unanswered ones do. What
# a standing rule answers (bring) doesn't take a place.
static func gather_for_council(city: City, today: int) -> void:
	var settler_waiting: bool = city.petition_recent.has(SETTLER_BLOCKED_KEY) and city.get_empty_house_building_ids().is_empty()
	var settler_reached: bool = false
	# Work a by-law has answered at this council, yes or no (POL1b): another family isn't asked for it.
	var ruled_work: Array[String] = []
	var brought: int = 0
	var found_any: bool = true
	while found_any and brought < EconomyBalance.PETITION_COUNCIL_MAX:
		found_any = false
		for kind: String in COUNCIL_KINDS:
			if brought >= EconomyBalance.PETITION_COUNCIL_MAX:
				break
			var record: Dictionary = {}
			match kind:
				NEWCOMER:
					record = find_newcomer(city)
				WORK:
					record = find_work(city, today, ruled_work)
				LAND:
					record = find_land(city, today)
				CALLING:
					record = find_calling(city, today)
				SETTLER:
					settler_reached = true
					record = find_settler(city, today) if settler_waiting else {}
				COMMONS:
					record = find_commons(city, today)
			if record.is_empty():
				continue
			found_any = true
			if bring(city, record, today, true):
				brought += 1
			elif kind == WORK:
				ruled_work.append(str(record["activity"]))
	# The settler's wait ends once the council reaches it (brought, answered by rule, or no longer
	# needed). Newcomers lead each turn, so the places can fill first: then it waits for the
	# next council.
	if settler_reached or not settler_waiting:
		city.petition_recent.erase(SETTLER_BLOCKED_KEY)
	for entry: Dictionary in city.newcomers_waiting:
		if city.get_household_by_id(int(entry["household"])) != null:
			count(city, "newcomer:not_brought")
	city.newcomers_waiting.clear()

# The first newcomer waiting (FL3) still in town and not petitioning already; those gone are dropped.
static func find_newcomer(city: City) -> Dictionary:
	while not city.newcomers_waiting.is_empty():
		var entry: Dictionary = city.newcomers_waiting.pop_front()
		var household: Household = city.get_household_by_id(int(entry["household"]))
		if household == null:
			continue
		if is_petitioning(city, household):
			count(city, "newcomer:not_brought")
			continue
		return {"kind": NEWCOMER, "household": household.id, "arrived": int(entry["day"])}
	return {}

static func get_petition(city: City, id: int) -> Dictionary:
	for record: Dictionary in city.petitions:
		if int(record["id"]) == id:
			return record
	return {}

static func is_petitioning(city: City, household: Household, kind: String = "") -> bool:
	for record: Dictionary in city.petitions:
		if int(record["household"]) == household.id and (kind == "" or str(record["kind"]) == kind):
			return true
	return false

# Whether a petition of this kind stands open (with `field` equal to `value`, when given), so a
# council's batch doesn't bring the same thing twice. Under FL1's pacing one never could: the gap
# outlasts a petition.
static func has_open(city: City, kind: String, field: String = "", value: String = "") -> bool:
	return city.petitions.any(func(r: Dictionary) -> bool: return str(r["kind"]) == kind and (field == "" or str(r.get(field, "")) == value))

static func petitioned_recently(city: City, kind: String, household: Household, today: int) -> bool:
	var key: String = "%s:%d" % [kind, household.id]
	return city.petition_recent.has(key) and today - int(city.petition_recent[key]) < REPEAT_DAYS

static func count(city: City, key: String) -> void:
	city.petition_counts[key] = int(city.petition_counts.get(key, 0)) + 1

# Unanswered petitions lapse; ones whose family has gone are dropped.
static func expire(city: City, today: int) -> void:
	for index in range(city.petitions.size() - 1, -1, -1):
		var record: Dictionary = city.petitions[index]
		if int(record["household"]) != NO_HOUSEHOLD and city.get_household_by_id(int(record["household"])) == null:
			city.petitions.remove_at(index)
			count(city, "%s:gone" % record["kind"])
		elif today - int(record["day"]) >= EconomyBalance.PETITION_EXPIRY_DAYS:
			city.petitions.remove_at(index)
			count(city, "%s:%s" % [record["kind"], LAPSED])
			if silence_costs(city, record):
				lapse(city, record, today)

# Whether leaving this petition unanswered costs what "no" does, read for the day it lapses, so its card
# says from the first day what will happen on the last.
static func silence_costs(city: City, record: Dictionary) -> bool:
	if not WholeWorld.has_part(city, SILENCE) or int(record["household"]) == NO_HOUSEHOLD or TownPolicies.answers(city, str(record["kind"])):
		return false
	var last: int = int(city.petition_recent.get(get_silence_key(record), -EconomyBalance.SILENCE_REST_DAYS))
	return str(record["kind"]) == NEWCOMER or int(record["day"]) + EconomyBalance.PETITION_EXPIRY_DAYS - last >= EconomyBalance.SILENCE_REST_DAYS

# In City.petition_recent, beside the "kind:household" keys: the day a family last took silence for a no.
static func get_silence_key(record: Dictionary) -> String:
	return "%s:%d" % [SILENCE, int(record["household"])]

static func lapse(city: City, record: Dictionary, today: int) -> void:
	var household: Household = city.get_household_by_id(int(record["household"]))
	count(city, "%s:unheard" % record["kind"])
	if str(record["kind"]) == NEWCOMER:
		turn_away(city, household)
		return
	city.petition_recent[get_silence_key(record)] = today
	refuse(city, household, str(record["kind"]), record, true)

# What a "no" does to the family that asked, said or left unsaid.
static func refuse(city: City, household: Household, kind: String, record: Dictionary, unheard: bool = false) -> void:
	match kind:
		RELIEF:
			var could_not: bool = TownLedger.get_community(city, "food") < int(record["amount"])
			HouseholdMemory.experience(city, household, "food_refused", "We asked the town for food and no one answered" if unheard else "The town refused us food from its stores", null, {"could_not": could_not and not unheard})
		LAND:
			HouseholdMemory.experience(city, household, "land_refused", "We asked for land for our home and no one answered" if unheard else "The town had no land for our home", null, {"accepted": not unheard})
		_:
			if unheard:
				HouseholdMemory.remember(city, household, "unheard", "We asked the town and no one answered", null, 1.0, [] as Array[String])
	city.social.adjust_trust(household, -get_no_trust(kind), "petition unheard" if unheard else "petition refused")

static func get_no_trust(kind: String) -> float:
	return EconomyBalance.RELIEF_NO_TRUST if kind == RELIEF else EconomyBalance.PETITION_NO_TRUST

# --- Finding petitions ---------------------------------------------------------------------------

# A family in danger whose own means are spent, while the community holds enough food to give it
# RELIEF_PETITION_DAYS of its own eating. Needs a compact: without one there is nothing the family
# doesn't already share.
static func find_relief(city: City, today: int) -> Dictionary:
	if not TownCompact.is_set(city):
		return {}
	var community: int = TownLedger.get_community(city, "food")
	for household: Household in get_ordered(city):
		if not TownCommons.is_in_danger(household) or is_petitioning(city, household) or petitioned_recently(city, RELIEF, household, today):
			continue
		if TownLedger.get_share(household, "food") > 0:
			continue
		var amount: int = get_relief_amount(city, household)
		if amount > 0 and community >= amount:
			return {"kind": RELIEF, "household": household.id, "amount": amount}
	return {}

static func get_relief_amount(city: City, household: Household) -> int:
	return int(ceil(float(city.get_food_consumption_for_population(household.total_population)) * EconomyBalance.RELIEF_PETITION_DAYS))

# The town makes none of something essential and will run short of it within the season: the family
# best suited, whose leaving its own work wouldn't leave the town without something else essential.
static func find_work(city: City, today: int, skip: Array[String] = []) -> Dictionary:
	for activity: String in [TownInfluence.ACTIVITY_TOOLS, TownInfluence.ACTIVITY_FOOD, TownInfluence.ACTIVITY_WOOD]:
		if skip.has(activity):
			continue
		if not is_work_wanted(city, activity):
			continue
		if is_backing_pending(city, activity) or has_open(city, WORK, "activity", activity):
			continue
		var backer: Household = choose_backer(city, activity, today)
		if backer != null:
			return {"kind": WORK, "household": backer.id, "activity": activity}
	return find_line_work(city, today, skip)

# The iron line (C3b, under "c3_iron_line"; off: nothing): while the tools outlook is short (cover under
# TOOL_WORK_PETITION_MONTHS) and the toolmakers waited on the line this month or last, a family is asked
# to take up the stage the line note blames (IronLine.get_short_stages), its occupation from
# WORK_OCCUPATIONS. Only where that work has somewhere to stand (find_site: ore for an ore pit or a
# smelting hearth, woods for a clamp): a "yes" must build. The next stage blamed if the first can't.
static func find_line_work(city: City, today: int, skip: Array[String] = []) -> Dictionary:
	if not IronLine.smiths_waited(city):
		return {}
	var stages: Array[String] = IronLine.get_short_stages(city)
	if stages.is_empty() or not ToolOutlook.is_short(ToolOutlook.read(city), EconomyBalance.TOOL_WORK_PETITION_MONTHS):
		return {}
	for stage: String in stages:
		if skip.has(stage) or is_backing_pending(city, stage) or has_open(city, WORK, "activity", stage):
			continue
		if find_site(city, BuildingTiers.get_hand_work_type(ProductLines.get_trade_for(city, str(WORK_OCCUPATIONS[stage])))).x < 0:
			continue
		var backer: Household = choose_backer(city, stage, today)
		if backer != null:
			return {"kind": WORK, "household": backer.id, "activity": stage}
	return {}

# A family backed in this work who hasn't taken it up yet (clear_backing ends it once they do). With
# `tools_deficit_work` a tools backing blocks a new tools petition only while it is pending: one that
# has taken tools up no longer holds a deficit that is still there back from the next family.
static func is_backing_pending(city: City, activity: String) -> bool:
	var tools_deficit: bool = activity == TownInfluence.ACTIVITY_TOOLS and ToolOutlook.is_work_on(city)
	return city.households.any(func(h: Household) -> bool:
		if h.backed_activity != activity:
			return false
		if not tools_deficit:
			return true
		var holding: Building = FamilyInitiative.get_holding(city, h)
		return holding == null or FamilyInitiative.get_activity(holding.type) != activity)

# Whether the town lacks this good enough to ask a family to take it up. Nothing made and a shortage
# the season would feel (get_shortage, unchanged: the owner's narrow rule). With `tools_deficit_work`
# (TOOLW), tools too while some families make them but the workplaces use more than are made and the
# store lasts under TOOL_WORK_PETITION_MONTHS.
static func is_work_wanted(city: City, activity: String) -> bool:
	if FamilyInitiative.count_producers(city, activity) > 0:
		return activity == TownInfluence.ACTIVITY_TOOLS and ToolOutlook.is_work_on(city) and ToolOutlook.is_short(ToolOutlook.read(city), EconomyBalance.TOOL_WORK_PETITION_MONTHS)
	return FamilyInitiative.get_shortage(city, activity) >= EconomyBalance.WORK_PETITION_SHORTAGE

static func choose_backer(city: City, activity: String, today: int) -> Household:
	var occupation: String = ProductLines.get_trade_for(city, str(WORK_OCCUPATIONS[activity]))
	var best: Household = null
	var best_score: int = -1
	var best_rank: int = 99
	# TOOLW (tools_deficit_work): the family asked for tools comes first from those with no work, then
	# from hand work, before a farm that was built (whose food the town then loses).
	var ranked: bool = activity == TownInfluence.ACTIVITY_TOOLS and ToolOutlook.is_work_on(city)
	for household: Household in get_ordered(city):
		if household.labor_capacity <= 0 or household.kept_at_work or household.backed_activity != "" or is_petitioning(city, household) or petitioned_recently(city, WORK, household, today):
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var own: String = FamilyInitiative.get_activity(holding.type) if holding != null else ""
		if own == activity:
			continue
		if FamilyInitiative.is_last_maker(city, own):
			continue
		# Nor the iron line's only family at a stage (C3b): asking it to move only breaks the line elsewhere.
		if IronLine.is_split(city) and IronLine.is_line_good(own) and FamilyInitiative.count_producers(city, own) <= 1:
			continue
		var quality: String = household.get_match_quality(occupation)
		var score: int = 2 if quality == CultureEffects.MATCH_GOOD else (0 if quality == CultureEffects.MATCH_POOR else 1)
		var rank: int = 0
		if ranked:
			rank = 0 if holding == null else (1 if holding.is_tier0() else 2)
		if rank < best_rank or (rank == best_rank and score > best_score):
			best = household
			best_score = score
			best_rank = rank
	return best

# A family waiting for a home while no spot is left on the town's residential land.
static func find_land(city: City, today: int) -> Dictionary:
	if has_open(city, LAND):
		return {}
	var waiting: Household = null
	for household: Household in get_ordered(city):
		if household.ambition == FamilyAmbitions.HOME and household.ambition_months >= 1 and not is_petitioning(city, household) and not petitioned_recently(city, LAND, household, today):
			waiting = household
			break
	if waiting == null or HomeSites.count_room(city) > 0:
		return {}
	return {"kind": LAND, "household": waiting.id}

# A family whose wish for work of its calling has waited, where that work is something only the town
# builds, can run here, has a site, and isn't already standing empty or being built.
static func find_calling(city: City, today: int) -> Dictionary:
	var hand_work: Array[String] = FamilyInitiative.get_occupations(city)
	for household: Household in get_ordered(city):
		if household.ambition != FamilyAmbitions.CALLING or household.ambition_months < CALLING_PETITION_MONTHS or household.labor_capacity <= 0:
			continue
		if is_petitioning(city, household) or petitioned_recently(city, CALLING, household, today):
			continue
		for building_type: String in FamilyAmbitions.get_calling_work(household, city):
			if hand_work.has(building_type) or not CALLING_NEEDS.has(building_type) or not can_run(city, building_type) or has_open(city, CALLING, "building", building_type):
				continue
			if city.buildings.any(func(b: Building) -> bool: return b.type == building_type and b.assigned_workers <= 0) or city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.building_type == building_type):
				continue
			# Only work that has somewhere to stand (a quarry needs its deposit): a "yes" must build.
			if find_site(city, building_type).x < 0:
				continue
			return {"kind": CALLING, "household": household.id, "building": building_type}
	return {}

# C2b (TownCommissions): a family asks for a common work near its home, from a reading the town
# already shows (TownCommissions.get_needs: food in the open, a long walk for water, rules waiting for a
# hall, raids or wolves). At most one at a time; not a family already petitioning or that asked within
# REPEAT_DAYS, nor where no open ground near its home could take the work. {} with commissions off.
static func find_commons(city: City, today: int) -> Dictionary:
	if has_open(city, COMMONS):
		return {}
	# Each ground check reads the town map: at most COMMISSION_SHORTLIST of them a scan.
	var looked: int = 0
	for need: Dictionary in TownCommissions.get_needs(city):
		var household: Household = city.get_household_by_id(int(need["household"]))
		if household == null or is_petitioning(city, household) or petitioned_recently(city, COMMONS, household, today):
			continue
		if looked >= EconomyBalance.COMMISSION_SHORTLIST:
			break
		looked += 1
		if not TownCommissions.has_ground_near(city, str(need["work"]), household.id):
			continue
		return {"kind": COMMONS, "household": household.id, "work": str(need["work"]), "why": str(need["why"])}
	return {}

static func can_run(city: City, building_type: String) -> bool:
	for needed: String in CALLING_NEEDS[building_type]:
		if not city.buildings.any(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == needed):
			return false
	return true

# The nearest valid site for a workplace, out from the stockpile; Vector2i(-1, -1) if none.
static func find_site(city: City, building_type: String) -> Vector2i:
	city.logistics.ensure_ready()
	var heart: Vector2i = city.logistics.stockpile_tile
	for radius in range(1, SITE_RADIUS + 1):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var tile: Vector2i = heart + Vector2i(dx, dy)
				if city.construction.is_inside(tile) and city.construction.validate(building_type, tile)["is_valid"] == true:
					return tile
	return Vector2i(-1, -1)

# The nearest spot on residential land a home can be built on, setting a block aside if none is left.
static func find_home_site(city: City) -> Vector2i:
	for attempt in range(2):
		city.logistics.ensure_ready()
		var heart: Vector2 = Vector2(city.logistics.stockpile_tile)
		var best: Vector2i = Vector2i(-1, -1)
		for tile: Vector2i in HomeSites.get_candidates(city, Building.BUILDING_HOUSE):
			if city.construction.validate(Building.BUILDING_HOUSE, tile)["is_valid"] == true and (best.x < 0 or Vector2(tile).distance_to(heart) < Vector2(best).distance_to(heart)):
				best = tile
		if best.x >= 0 or attempt == 1:
			return best
		var block: Vector2i = HomeSites.find_home_block(city)
		if block.x < 0:
			return best
		HomeSites.mark(city, block, block + Vector2i(6, 6), HomeSites.LAND_PERMITTED)
	return Vector2i(-1, -1)

# What a calling's "yes" would cost the town (FL2, owner decision 9b): the good the family makes at
# its present work, and the town's daily making of it against its daily use, now and once the family
# leaves for the calling (its share of FamilyInitiative.get_working_output taken away: its holding
# and what of that good it is building; the workplace stands empty until someone takes it up). Food is set against what the
# town eats (FamilyInitiative.get_food_ratio); another good against what the town will use of it
# over FamilyInitiative.SHORTAGE_HORIZON_DAYS (get_use), and "covered" says whether what it holds
# with what it would still make sees it through that time. Computed from the town's state whenever
# asked. The family's pace reads the day's working values (spare time, secondary work), which aren't
# saved, so right after a load, before the first day passes, the numbers can differ; from the next
# day on a loaded game draws the card the original would.
# {"good": "" when the family makes nothing the town counts, "work", "now", "after", "loss" (the share
# of the town's making lost), "covered"}; "now" and "after" are -1 when the town uses none.
static func get_calling_cost(city: City, record: Dictionary) -> Dictionary:
	var cost: Dictionary = get_leaving_cost(city, record)
	# LEAD3 (calling_tools_cost): what the new work draws in tools, and the tools' months now and after (ToolOutlook).
	# A work petition (no "building") has no new work. Off, the cost is exactly what it was.
	if ToolOutlook.is_calling_cost_on(city) and str(record.get("building", "")) != "":
		var lost: float = 0.0
		if str(cost["good"]) == TownInfluence.ACTIVITY_TOOLS:
			var household: Household = city.get_household_by_id(int(record.get("household", NO_HOUSEHOLD)))
			lost = minf(FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_TOOLS), FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_TOOLS, false, household.id)) * float(Calendar.DAYS_PER_MONTH)
		cost.merge(ToolOutlook.get_calling_tools(city, str(record["building"]), lost), true)
	return cost

# What the family's leaving costs the town (the card's first line); get_calling_cost adds the new work's tools.
static func get_leaving_cost(city: City, record: Dictionary) -> Dictionary:
	var cost: Dictionary = {"good": "", "work": "", "now": -1.0, "after": -1.0, "loss": 0.0, "covered": true}
	var household: Household = city.get_household_by_id(int(record.get("household", NO_HOUSEHOLD)))
	var holding: Building = FamilyInitiative.get_holding(city, household) if household != null else null
	if holding == null:
		return cost
	var good: String = FamilyInitiative.get_activity(holding.type)
	cost["work"] = holding.type
	if good == "":
		return cost
	cost["good"] = good
	var making: float = FamilyInitiative.get_working_output(city, good)
	# The family's whole share: its holding and any work of that good it is building or has claimed
	# (an upgrade of its field counts the proper field's part), as `making` counts them.
	var own: float = minf(making, FamilyInitiative.get_working_output(city, good, false, household.id))
	cost["loss"] = own / making if making > 0.0 else 0.0
	var horizon: int = FamilyInitiative.SHORTAGE_HORIZON_DAYS
	var daily_use: float = 0.0
	if good == TownInfluence.ACTIVITY_FOOD:
		daily_use = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	else:
		daily_use = FamilyInitiative.get_use(city, good, horizon) / float(horizon)
	if daily_use > 0.0:
		cost["now"] = making / daily_use
		cost["after"] = (making - own) / daily_use
		cost["covered"] = float(int(city.resources.get(good, 0))) + (making - own) * horizon >= daily_use * horizon
	return cost

# The card's line for a calling's cost, or "" when the family's leaving costs the town nothing it counts.
static func describe_calling_cost(cost: Dictionary) -> String:
	if str(cost["work"]) == "":
		return ""
	var work: String = FamilyInitiative.describe_type(str(cost["work"]), false)
	var good: String = str(cost["good"])
	if good == "" or roundi(100.0 * float(cost["loss"])) <= 0:
		return "They would leave their %s; the town would lose little it makes." % work
	var name: String = str(WORK_NAMES.get(good, good))
	var line: String = "They would leave their %s: the town would make about %d%% less %s" % [work, roundi(100.0 * float(cost["loss"])), name]
	if float(cost["now"]) < 0.0:
		return line + "."
	var uses: String = "eats" if good == TownInfluence.ACTIVITY_FOOD else "uses"
	line += ", %d%% of what it %s, against %d%% now" % [roundi(100.0 * float(cost["after"])), uses, roundi(100.0 * float(cost["now"]))]
	if good == TownInfluence.ACTIVITY_FOOD:
		return line + "."
	return line + (", and with what it holds it would have enough for the coming season." if bool(cost["covered"]) else ", and even with what it holds it would run short within the season.")

# The card's line for the new work's tools (calling_tools_cost), or "" when the cost carries none or the
# work draws none.
static func describe_calling_tools(cost: Dictionary) -> String:
	if not cost.has("tools_draw_year") or roundi(float(cost["tools_draw_year"])) <= 0:
		return ""
	var drawn: String = "Their new work would wear out about %d tools a year; " % roundi(float(cost["tools_draw_year"]))
	if bool(cost["tools_keeps_up"]):
		return drawn + "the toolmakers would still keep up with the workplaces' use."
	var now: String = "no limit (the toolmakers keep up)" if bool(cost["tools_keeps_up_now"]) else "%d months" % floori(float(cost["tools_months_now"]))
	return drawn + "the town's tools would last about %d months, against %s now." % [floori(float(cost["tools_months"])), now]

static func shows_calling_cost(city: City) -> bool:
	return not city.has_meta("no_calling_cost")

# The numbers a petition's card shows, and its standing rule tests (TownPolicies), so the two can't
# disagree. Worked out from the town as it stands, counting everyone in it (a newcomer is already).
# - newcomer: {"food_days" (the store's, in days of the town's eating), "leaving" (families thinking
#   of leaving), "empty_houses", "days_here", "work" (its holding's type, "" none), "values"};
# - settler: {"food_days", "timber" (wood in store), "home_cost" (a home's wood), "leaving"};
# - relief: {"after_days" (the community's food after giving, in days of the town's eating),
#   "community", "amount", "grants" (relief the family has had before)};
# - work (POL1b): {"activity", "shortage" (FamilyInitiative.get_shortage), "own" (what the backer
#   makes now, "" nothing counted), "essential" (whether that is food, wood or tools)};
# - calling: get_calling_cost, with "food_days". Land: {}.
static func get_reading(city: City, record: Dictionary) -> Dictionary:
	var eating: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var food_days: float = float(int(city.resources.get("food", 0))) / eating
	var leaving: int = int(city.resources.get("households_considering_departure", 0))
	match str(record["kind"]):
		NEWCOMER:
			var household: Household = city.get_household_by_id(int(record["household"]))
			var holding: Building = FamilyInitiative.get_holding(city, household) if household != null else null
			var values: Array[String] = []
			var fit: Dictionary = {"shared": [] as Array[String], "clashing": [] as Array[String], "town_values": [] as Array[String]}
			var brings: Dictionary = {}
			if household != null:
				var counts: Dictionary = CultureValues.count_values(city.households.map(func(h: Household) -> Dictionary: return h.values))
				values = CultureValues.get_defining_values(household.values, counts, city.households.size(), 3)
				fit = get_value_fit(city, household)
				brings = get_brings(city, household, holding)
			var newcomer: Dictionary = {"food_days": food_days, "leaving": leaving, "empty_houses": city.get_empty_house_building_ids().size(), "days_here": city.construction.day - int(record.get("arrived", city.construction.day)), "work": holding.type if holding != null else "", "values": values, "brings": brings, "shared": fit["shared"], "clashing": fit["clashing"], "town_values": fit["town_values"]}
			if ToolOutlook.is_on(city):
				newcomer.merge(ToolOutlook.get_reading_fields(city))
			return newcomer
		SETTLER:
			var settler: Dictionary = {"food_days": food_days, "timber": int(city.resources.get("wood", 0)), "home_cost": int(EconomyBalance.get_build_cost(Building.BUILDING_HOUSE).get("wood", 0)), "leaving": leaving}
			if ToolOutlook.is_on(city):
				settler.merge(ToolOutlook.get_reading_fields(city))
			return settler
		RELIEF:
			var community: int = TownLedger.get_community(city, "food")
			var family: Household = city.get_household_by_id(int(record["household"]))
			return {"after_days": float(community - int(record.get("amount", 0))) / eating, "community": community, "amount": int(record.get("amount", 0)), "grants": family.grants_received if family != null else 0}
		WORK:
			var backer: Household = city.get_household_by_id(int(record["household"]))
			var own_holding: Building = FamilyInitiative.get_holding(city, backer) if backer != null else null
			var own: String = FamilyInitiative.get_activity(own_holding.type) if own_holding != null else ""
			var work: Dictionary = {"activity": str(record["activity"]), "shortage": FamilyInitiative.get_shortage(city, str(record["activity"])), "own": own, "essential": [TownInfluence.ACTIVITY_FOOD, TownInfluence.ACTIVITY_WOOD, TownInfluence.ACTIVITY_TOOLS].has(own)}
			# Tools while some families make them (tools_deficit_work): the shortage is the share of
			# the workplaces' use the makers fall short by, and the card says why it was brought.
			# The iron line (C3b): the share of a month the stage held the line up, so a backing by-law's
			# "shortage" reads the line's want and not 0 (its goods are never essential shortages).
			if IronLine.is_line_good(str(record["activity"])):
				work["shortage"] = clampf(float(IronLine.get_waits(city)[str(record["activity"])]) / float(Calendar.DAYS_PER_MONTH), 0.0, 1.0)
			var makers: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS)
			if str(record["activity"]) == TownInfluence.ACTIVITY_TOOLS and ToolOutlook.is_work_on(city) and makers > 0:
				var outlook: Dictionary = ToolOutlook.read(city)
				var use: float = float(outlook["use"])
				var share: float = clampf(-float(outlook["balance"]) / use, 0.0, 1.0) if use > 0.0 and float(outlook["balance"]) < 0.0 else 0.0
				work.merge({"shortage": share, "deficit": true, "makers": ToolOutlook.count_maker_families(city), "use": use, "making": float(outlook["making"]), "cover_months": minf(float(outlook["cover_months"]), EconomyBalance.TOOL_OUTLOOK_READING_CAP)}, true)
			return work
		CALLING:
			var cost: Dictionary = get_calling_cost(city, record)
			cost["food_days"] = food_days
			return cost
	return {}

# POL1e: what a newcomer brings that the town lacks. Its work (the activity of its holding), or its
# trade's good while it has no work yet, when 0 or 1 other households make that. {} when it brings
# nothing the town lacks. {"activity", "how": "none" | "only one", "from": "work" | "trade"}.
const TRADE_ACTIVITIES: Dictionary = {"farming": TownInfluence.ACTIVITY_FOOD, "woodcraft": TownInfluence.ACTIVITY_WOOD}

static func get_brings(city: City, household: Household, holding: Building) -> Dictionary:
	var activity: String = FamilyInitiative.get_activity(holding.type) if holding != null else ""
	var source: String = "work"
	if activity == "" and holding == null:
		activity = str(TRADE_ACTIVITIES.get(household.family_trade, ""))
		source = "trade"
	if activity == "":
		return {}
	# Households, not workplaces: one family with two workplaces is one family.
	var others: Dictionary = {}
	for building: Building in city.buildings:
		if building.is_production_building() and building.assigned_household_id != household.id and building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == activity:
			others[building.assigned_household_id] = true
	if others.size() > 1:
		return {}
	return {"activity": activity, "how": "only one" if others.size() == 1 else "none", "from": source}

# POL1e: how a newcomer's values fit the town's: CultureValues.get_fit over the OTHER households
# (count_values, the POL1d stand-in's count), "against" naming the town's value each clash opposes.
static func get_value_fit(city: City, household: Household) -> Dictionary:
	var profiles: Array = []
	for other: Household in city.households:
		if other.id != household.id and other.has_values():
			profiles.append(other.values)
	var held: Dictionary = {}
	for value_id: String in HouseholdCharacter.get_held_values(household):
		if CultureValues.get_category_of(value_id) != "" and HouseholdCharacter.get_strength(household, value_id) > 0:
			held[value_id] = HouseholdCharacter.get_strength(household, value_id)
	var fit: Dictionary = CultureValues.get_fit(held, CultureValues.count_values(profiles), profiles.size())
	return {"shared": fit["shared"], "clashing": fit["clashing"], "town_values": fit["against"], "fit": fit["fit"]}

static func join_names(value_ids: Array) -> String:
	var names: Array[String] = []
	for value_id: String in value_ids:
		# Two of a family's values may clash with the same town value; name it once.
		var display: String = CultureValues.get_display_name(value_id).to_lower()
		if not names.has(display):
			names.append(display)
	if names.size() <= 1:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names.back()]

static func plural(count: int, one: String, many: String) -> String:
	return "%d %s" % [count, one if count == 1 else many]

static func get_ordered(city: City) -> Array[Household]:
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	return ordered

# --- Answering -----------------------------------------------------------------------------------

# The player's answer to an open petition. Returns whether it was taken.
static func answer(city: City, id: int, choice: String) -> bool:
	var record: Dictionary = get_petition(city, id)
	if record.is_empty() or not (ANSWERS[str(record["kind"])] as Array).has(choice):
		return false
	city.petitions.erase(record)
	return apply_answer(city, record, choice)

# Food or wood from the community's stores to a family in want, asked for or offered (Partings); the rest judge whether it
# was fair.
static func give(city: City, household: Household, good: String, wanted: int) -> void:
	var amount: int = mini(wanted, TownLedger.get_community(city, good))
	if amount > 0:
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) + amount)
		city.social.count_grant(household)
	HouseholdMemory.experience(city, household, "food_received" if good == "food" else "helped", "The town gave us %s from its stores" % good)
	city.social.adjust_trust(household, 0.5, "petition answered")
	city.social.judge_distribution(household, "%s from the stores" % good, null, true)

# An answer's effects, the same whether the player gives it or a standing rule does (TownPolicies);
# only the tally tells them apart ("newcomer:welcome:policy"). The family can't.
static func apply_answer(city: City, record: Dictionary, choice: String, by_policy: bool = false) -> bool:
	var household: Household = city.get_household_by_id(int(record["household"]))
	if household == null and int(record["household"]) != NO_HOUSEHOLD:
		count(city, "%s:gone" % record["kind"])
		return false
	count(city, "%s:%s%s" % [record["kind"], choice, ":policy" if by_policy else ""])
	match choice:
		GIVE:
			give(city, household, "food", int(record["amount"]))
		REFUSE, DECLINE:
			refuse(city, household, str(record["kind"]), record)
		SET_ASIDE:
			var block: Vector2i = HomeSites.find_home_block(city)
			if block.x >= 0:
				HomeSites.mark(city, block, block + Vector2i(6, 6), HomeSites.LAND_PERMITTED)
				HouseholdMemory.experience(city, household, "land_given", "The town set land aside for our home")
				city.social.adjust_trust(household, 0.5, "petition answered")
			else:
				count(city, "land:no_room")
		NOT_NOW:
			if household != null:
				refuse(city, household, str(record["kind"]), record)
		BUILD_HOME:
			# Where the player plans, on the player's stake while one stands free.
			var staked: Array = city.construction.get_open_plots() if WhoPlans.is_planned(city) else []
			var spot: Vector2i = find_home_site(city) if staked.is_empty() else staked[0]["tile"]
			if spot.x < 0 or city.construction.request_building(Building.BUILDING_HOUSE, spot, ConstructionProject.REQUESTED_BY_PLAYER) == null:
				count(city, "settler:no_room")
		BUILD_IT:
			var building_type: String = str(record["building"])
			var site: Vector2i = find_site(city, building_type)
			if site.x >= 0 and city.construction.request_building(building_type, site, ConstructionProject.REQUESTED_BY_PLAYER, -1, household.id) != null:
				city.social.adjust_trust(household, 0.5, "petition answered")
			else:
				count(city, "calling:no_site")
		BACK:
			household.backed_activity = str(record["activity"])
			household.backed_until = city.construction.day + EconomyBalance.BACKED_DAYS
			city.social.adjust_trust(household, 0.25, "petition answered")
		WELCOME:
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
			city.social.adjust_trust(household, 0.5, "petition answered")
		COMMISSION:
			# C2b: the work is commissioned near the family's home; a family sites it the next day.
			var commissioned: Dictionary = TownCommissions.commission(city, str(record["work"]), TownCommissions.NEAR, TownCommissions.SOURCE_PETITION, household.id)
			if commissioned.is_empty():
				count(city, "commons:not_commissioned")
			else:
				city.social.adjust_trust(household, 0.5, "petition answered")
		TURN_AWAY:
			turn_away(city, household)
	return true

# A newcomer turned away leaves at once, back to the region's families looking for a home.
static func turn_away(city: City, household: Household) -> void:
	send_on(city, household, "turned_away_households")

# A family leaves the town for the region's pool; `tally` is the resource that counts it.
static func send_on(city: City, household: Household, tally: String) -> void:
	HouseholdMigration.release_departing_household_work(city, household, 0)
	city.let_go_of(household)
	city.resources[tally] = int(city.resources.get(tally, 0)) + 1
	city.resources["regional_migrant_families"] = mini(HouseholdMigration.POOL_MAX_FAMILIES, int(city.resources["regional_migrant_families"]) + 1)
	city.update_shelter_counts()
	city.auto_assign_workers()

# --- Backing -------------------------------------------------------------------------------------

# In a family's choice of work (FamilyInitiative.get_work_desire): the town backs it in this work.
static func add_backed_term(city: City, household: Household, occupation: String, terms: Array) -> void:
	if not is_backed(city, household) or FamilyInitiative.get_activity(occupation) != household.backed_activity:
		return
	terms.append({"weight": BACKED_WEIGHT, "reason": "the town backs it in this work"})

static func is_backed(city: City, household: Household) -> bool:
	return household.backed_activity != "" and city.construction.day <= household.backed_until

# A review reason (OccupationReview): the family is backed in work other than its own.
static func is_backed_elsewhere(city: City, household: Household, holding: Building) -> bool:
	return is_backed(city, household) and (holding == null or FamilyInitiative.get_activity(holding.type) != household.backed_activity)

# Monthly: backing ends once the family works what it was backed in, or when it runs out.
static func clear_backing(city: City, today: int) -> void:
	for household: Household in city.households:
		if household.backed_activity == "":
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var taken_up: bool = holding != null and FamilyInitiative.get_activity(holding.type) == household.backed_activity
		if taken_up or today > household.backed_until:
			count(city, "work:%s" % ("taken_up" if taken_up else "backing_ended"))
			household.backed_activity = ""
			household.backed_until = -1

# --- Councils ------------------------------------------------------------------------------------

# Returns whether a council opened today.
static func update_council(city: City, today: int) -> bool:
	var season: int = city.get_season_index()
	var opened: bool = false
	if city.council_season < 0:
		city.council_season = season
	elif season != city.council_season:
		city.council_season = season
		city.council_day = today
		city.decisions_opened += 1
		opened = true
	if city.council_day >= 0 and today - city.council_day >= EconomyBalance.COUNCIL_DAYS:
		city.council_day = -1
		count(city, "council:%s" % LAPSED)
	return opened

static func is_council_open(city: City) -> bool:
	return is_on(city) and city.council_day >= 0

static func close_council(city: City) -> void:
	if city.council_day < 0:
		return
	city.council_day = -1
	count(city, "council:held")

# --- What the player sees ------------------------------------------------------------------------

# Each open petition as a card for the sidebar's Needs attention, and the council while it sits:
# {"title", "lines", "buttons"} (buttons carry their action for main.gd's apply_city_action).
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	if is_council_open(city):
		cards.append({
			"title": "The %s council" % SEASON_NAMES[clampi(city.council_season, 0, 3)],
			"lines": get_council_lines(city),
			"buttons": CouncilVoices.get_buttons(city) + [
				{"text": "Carry on as we are", "detail": "Costs nothing. So does no answer: it closes in %s." % plural(maxi(1, EconomyBalance.COUNCIL_DAYS - (city.construction.day - city.council_day)), "day", "days"), "action": {"action": "council_done"}},
				{"text": "Open the Community page", "action": {"action": "show_tab", "tab": "community"}},
			] + ([{"text": "Review policies", "action": {"action": "show_policies", "review": true}}] if TownPolicies.is_on(city) and not TownPolicies.get_reviewing(city).is_empty() else []),
		})
	for record: Dictionary in city.petitions:
		var household: Household = city.get_household_by_id(int(record["household"]))
		if household == null and int(record["household"]) != NO_HOUSEHOLD:
			continue
		var card: Dictionary = describe(city, record, household)
		var speaks: String = QuarterHouses.describe(city, household)
		if speaks != "":
			(card["lines"] as Array).append(speaks)
		var buttons: Array = []
		for index in range((ANSWERS[str(record["kind"])] as Array).size()):
			var choice: String = ANSWERS[str(record["kind"])][index]
			buttons.append({"text": (card["answers"] as Array)[index], "detail": get_price(city, record, choice), "action": {"action": "petition", "id": int(record["id"]), "answer": choice}})
		var days_left: int = EconomyBalance.PETITION_EXPIRY_DAYS - (city.construction.day - int(record["day"]))
		var costly: bool = silence_costs(city, record)
		var loud: bool = costly and days_left <= EconomyBalance.SILENCE_LOUD_DAYS
		var silence: String = get_lapse_line(days_left, str(record["kind"]), costly)
		# Passed up by its standing rule (TownPolicies): why the rule didn't decide it.
		if record.has("policy_note"):
			(card["lines"] as Array).append("Your %s didn't decide it: %s." % [TownPolicies.RULE_NAMES.get(str(record["kind"]), "rule"), record["policy_note"]])
			buttons.append({"text": "Open the rule", "action": {"action": "show_policies", "kind": str(record["kind"])}})
		var shown: Dictionary = {"title": card["title"], "lines": card["lines"], "buttons": buttons, "household": int(record["household"])}
		# Where silence has a price the days left always show; what it costs is said outright only as they run out.
		if costly:
			shown["tag"] = plural(maxi(1, days_left), "day left", "days left")
		if loud:
			shown["muted"] = [silence]
		else:
			(shown["lines"] as Array).append(silence)
		cards.append(shown)
	return cards

# What the card says leaving a petition unanswered does.
static func get_lapse_line(days_left: int, kind: String = "", costly: bool = false) -> String:
	var days: String = plural(maxi(1, days_left), "day", "days")
	if not costly:
		return "Unanswered in %s, it is let go and costs nothing." % days
	if kind == NEWCOMER:
		return "Unanswered in %s, they go, as if turned away." % days
	return "Unanswered in %s, it counts as a no." % days

# What an answer costs, for its button: read from the numbers apply_answer uses.
static func get_price(city: City, record: Dictionary, choice: String) -> String:
	match choice:
		REFUSE, NOT_NOW, DECLINE:
			if int(record["household"]) == NO_HOUSEHOLD:
				return "Costs nothing."
			var amount: float = get_no_trust(str(record["kind"]))
			return "They trust you a little less." if amount <= EconomyBalance.PETITION_NO_TRUST else "They trust you less, %d times what another no costs, and remember it." % roundi(amount / EconomyBalance.PETITION_NO_TRUST)
		TURN_AWAY:
			return "They leave at once." + (" People elsewhere hear of it." if GoodName.is_on(city) else "")
		GIVE:
			return "The community keeps %d days of the town's eating." % maxi(0, floori(float(get_reading(city, record)["after_days"])))
		SET_ASIDE:
			return "No field or workshop can stand there."
		BACK:
			return "It may leave the work it does now." if str(get_reading(city, record)["own"]) != "" else "Costs nothing."
		WELCOME:
			var household: Household = city.get_household_by_id(int(record["household"]))
			var days: float = float(get_reading(city, record)["food_days"])
			return "Food lasts %d days with them, %d without." % [floori(days), floori(days * float(city.get_total_population()) / maxf(1.0, float(city.get_total_population() - household.total_population)))]
		BUILD_HOME:
			var home: Dictionary = get_reading(city, record)
			return "Takes %d of the town's %d wood, and brings more mouths." % [int(home["home_cost"]), int(home["timber"])]
		BUILD_IT:
			return "Takes %s." % describe_build(city, str(record["building"])) + (" " + get_calling_price(city, record) if shows_calling_cost(city) else "")
		COMMISSION:
			return "Takes %s." % describe_build(city, str(record["work"]))
	return ""

static func describe_build(city: City, building_type: String) -> String:
	var material: String = city.construction.resolve_material(building_type, ConstructionProject.REQUESTED_BY_PLAYER, "")
	return TownCommissions.describe_cost(EconomyBalance.get_build_cost(building_type, material), EconomyBalance.get_build_work_days(building_type, material))

# The good the town would lose, in a few words (describe_calling_cost has the rest).
static func get_calling_price(city: City, record: Dictionary) -> String:
	var cost: Dictionary = get_calling_cost(city, record)
	var loss: int = roundi(100.0 * float(cost["loss"]))
	return "" if str(cost["good"]) == "" or loss <= 0 else "The town makes %d%% less %s." % [loss, WORK_NAMES.get(str(cost["good"]), str(cost["good"]))]

# How many people the town's food work feeds, against how many live here (docs/MIDDLE_YEARS.md: led towns
# fell by welcoming families their fields could not feed). Days of food in store hide it until winter.
static func get_table_line(city: City) -> String:
	var people: int = city.get_total_population()
	var feeds: int = floori(float(people) * FamilyInitiative.get_food_ratio(city))
	if feeds >= people:
		return "The town's work feeds about %d people; %d live here." % [feeds, people]
	return "The town's work feeds about %d people, and %d live here. The store makes up the rest while it lasts." % [feeds, people]

static func describe(city: City, record: Dictionary, household: Household) -> Dictionary:
	var name: String = city.get_household_label(household.id) if household != null else "A family"
	match str(record["kind"]):
		SETTLER:
			var settler: Dictionary = get_reading(city, record)
			return {"title": "A family would settle here, if there were a home", "lines": [
				"Families from the region are looking for a place, and no house stands empty.",
				"A home costs timber and builders' days. A new family brings hands, mouths and its own values.",
				"Food holds %d days; a home takes %d timber, and the town holds %d." % [floori(float(settler["food_days"])), int(settler["home_cost"]), int(settler["timber"])],
				get_table_line(city)] + get_tools_lines(settler), "answers": ["Build a home for newcomers", "Not now"]}
		CALLING:
			var building_type: String = str(record["building"])
			var holding: Building = FamilyInitiative.get_holding(city, household)
			var lines: Array = [
				"It is its calling%s." % (", and it works %s now" % FamilyInitiative.describe_type(holding.type) if holding != null else ""),
				"The town builds it with the family's help and the family works it; its present work goes to whoever takes it up."]
			if shows_calling_cost(city):
				var calling_cost: Dictionary = get_calling_cost(city, record)
				var cost_line: String = describe_calling_cost(calling_cost)
				if cost_line != "":
					lines.append(cost_line)
				var tools_line: String = describe_calling_tools(calling_cost)
				if tools_line != "":
					lines.append(tools_line)
			return {"title": "%s would work a %s, if the town builds one" % [name, FamilyInitiative.describe_type(building_type, false)], "lines": lines, "answers": ["Build it", "Not now"]}
		COMMONS:
			# C2b: what the family has seen, and what a "yes" sets going (TownCommissions).
			var work_type: String = str(record["work"])
			var work_name: String = BuildingTiers.get_display_name(work_type).to_lower()
			var material: String = city.construction.resolve_material(work_type, ConstructionProject.REQUESTED_BY_PLAYER, "")
			var cost: String = TownCommissions.describe_cost(EconomyBalance.get_build_cost(work_type, material), EconomyBalance.get_build_work_days(work_type, material))
			return {"title": "%s asks for a %s near its home" % [name, work_name], "lines": [
				str(record.get("why", "")),
				"Commissioned, a family sites it within %d tiles of their home and builders raise it from the stores: %s." % [roundi(EconomyBalance.COMMISSION_NEAR_RADIUS), cost],
				"Commissions open: %d of %d." % [TownCommissions.count_open(city), EconomyBalance.COMMISSIONS_OPEN_MAX]], "answers": ["Commission it", "Not now"]}
		RELIEF:
			var amount: int = int(record["amount"])
			return {"title": "%s asks for food from the stores" % name, "lines": [
				"It is going hungry and its own food is spent.",
				"%d food feeds its %d people for %d days. The community holds %d." % [amount, household.total_population, int(EconomyBalance.RELIEF_PETITION_DAYS), TownLedger.get_community(city, "food")],
				"Others will judge whether it was fair."], "answers": ["Give %d food" % amount, "Refuse"]}
		LAND:
			return {"title": "%s has nowhere to build a home" % name, "lines": [
				"No spot is left on the land set aside for homes.",
				"Setting a block aside lets families build there; it is land no field or workplace can use."], "answers": ["Set a block aside", "Not now"]}
		WORK:
			var activity: String = str(record["activity"])
			var work: Dictionary = get_reading(city, record)
			var why: String = "No family makes %s, and the town will run short within the season, by about %d%% of what it uses." % [WORK_NAMES[activity], roundi(100.0 * float(work["shortage"]))]
			if bool(work.get("deficit", false)):
				why = "%s tools, but the workplaces use about %d a month against %d made; the store lasts about %d months." % [("One family makes" if int(work["makers"]) == 1 else "%d families make" % int(work["makers"])), roundi(float(work["use"])), roundi(float(work["making"])), floori(float(work["cover_months"]))]
			# The iron line (C3b): which stage held it up, and what taking it up unblocks.
			var unblocks: String = ""
			if IronLine.is_line_good(activity):
				var waits: Dictionary = IronLine.get_waits(city)
				var outlook: Dictionary = ToolOutlook.read(city)
				why = "The iron line is short of %s: it held the line up on %d days of a month, and the toolmakers waited on %d. The tools in store last about %d months." % [WORK_NAMES[activity], int(waits[activity]), int(waits[IronLine.SMITH_WAITS]), floori(minf(float(outlook["cover_months"]), EconomyBalance.TOOL_OUTLOOK_READING_CAP))]
				unblocks = "Taken up, %s." % ("the toolmakers get iron to work, five tools a bar" if activity == IronLine.IRON else "the bloomery smelts bought ore and charcoal at six times its own pace")
			var cost_line: String = ""
			# A backer who farms (tools_deficit_work): what the town gives up in food, the calling card's reading.
			if bool(work.get("deficit", false)) and str(work["own"]) == TownInfluence.ACTIVITY_FOOD:
				cost_line = describe_calling_cost(get_calling_cost(city, record))
			return {"title": "%s would take up %s, if the town backs it" % [name, WORK_NAMES[activity]], "lines": [
				why,
				"It makes %s now." % (WORK_NAMES.get(str(work["own"]), str(work["own"])) if str(work["own"]) != "" else "nothing the town counts"),
				"Backed, it weighs the change as strongly as a calling and looks at its work now. Its present work goes to whoever takes it up."] + ([unblocks] if unblocks != "" else []) + ([cost_line] if cost_line != "" else []), "answers": ["Back it", "Decline"]}
		NEWCOMER:
			var reading: Dictionary = get_reading(city, record)
			var defining: Array[String] = []
			for value_id: String in reading["values"]:
				defining.append(CultureValues.get_display_name(value_id))
			var lines: Array = [
				"%d people, %s." % [household.total_population, household.family_trade],
				"They %shold to %s." % ["came %s, and " % WorldTowns.get_origin(city, household) if WorldTowns.get_origin(city, household) != "" else "", ", ".join(defining) if not defining.is_empty() else "the ways of the region"] + GoodName.get_heard(city, household.id),
				"Food lasts %d days with them to feed, %d without. %s thinking of leaving; %s empty." % [floori(float(reading["food_days"])), floori(float(reading["food_days"]) * float(city.get_total_population()) / maxf(1.0, float(city.get_total_population() - household.total_population))), plural(int(reading["leaving"]), "family is", "families are"), plural(int(reading["empty_houses"]), "house stands", "houses stand")]]
			lines.append(get_table_line(city))
			var ground: String = OpenFields.get_line(city, household)
			if ground != "":
				lines.append(ground)
			# POL1e: where their work and their values meet the town's, after the line on their ways.
			var brings: Dictionary = reading["brings"]
			var at: int = 2
			if not brings.is_empty():
				var good: String = TownInfluence.get_activity_name(str(brings["activity"]))
				lines.insert(at, "They %s %s; %s." % ["are used to making" if brings["from"] == "trade" else "make", good, "no other family does" if brings["how"] == "none" else "only one other family does"])
				at += 1
			var fit_parts: Array[String] = []
			if not (reading["shared"] as Array).is_empty():
				fit_parts.append("Like the town, they are %s" % join_names(reading["shared"]))
			if not (reading["clashing"] as Array).is_empty():
				fit_parts.append("Where the town is %s, they are %s" % [join_names(reading["town_values"]), join_names(reading["clashing"])])
			if not fit_parts.is_empty():
				lines.insert(at, ". ".join(fit_parts) + ".")
			lines.append_array(get_tools_lines(reading))
			# FL3: brought to the council after living here a while, so turning it away costs more.
			if record.has("arrived"):
				var work: String = str(reading["work"])
				lines.insert(0, "Has lived here %d day%s%s." % [int(reading["days_here"]), "" if int(reading["days_here"]) == 1 else "s", " and works " + FamilyInitiative.describe_type(work) if work != "" else ""])
				lines.append("Turned away, they leave at once, their house stands empty and their work goes to whoever takes it up.")
			else:
				lines.append("Turned away, they leave at once and the house stands empty.")
			return {"title": "%s %s and asks to stay" % [name, "has tried life here" if record.has("arrived") else "has arrived"], "lines": lines, "answers": ["Welcome them", "Turn them away"]}
	return {"title": name, "lines": [], "answers": ANSWERS[str(record["kind"])]}

# The tools line an arrival's card adds under `tools_outlook`: [] when the reading has none.
static func get_tools_lines(reading: Dictionary) -> Array:
	if not reading.has("tools_months"):
		return []
	var line: String = ToolOutlook.describe_for_arrival(reading)
	return [] if line == "" else [line]

static func get_council_lines(city: City) -> Array:
	var lines: Array = ["The season turns, and the families talk over what the town should put first."] + CouncilVoices.get_lines(city)
	if CouncilVoices.get_voices(city).is_empty():
		lines.append("Nobody asks for a change.")
	lines.append("Dues, what the community gives back and its wisdoms are on the Community page.")
	if TownCompact.is_set(city):
		lines.append("Families may draw on %d%% of what the community holds; the rest is kept for families in danger." % int(round(TownRelease.get_release(city) * 100.0)))
	lines.append("Wisdoms held: %d." % city.social.wisdoms.size())
	lines.append_array(TownPolicies.get_council_lines(city))
	lines.append_array(TownCommissions.get_council_lines(city))
	# The iron line's month (C3b; nothing off).
	lines.append_array(IronLine.get_council_lines(city))
	return lines
