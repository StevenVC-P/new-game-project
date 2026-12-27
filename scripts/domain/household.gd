class_name Household
extends RefCounted

const CultureEffectsScript = preload("res://scripts/domain/culture_effects.gd")

const WORK_PREF_NEUTRAL: String = "neutral"
const WORK_PREF_AGRARIAN: String = "agrarian"
const WORK_PREF_INDUSTRIAL: String = "industrial"
const RESIDENCE_HOUSED: String = "housed"
const RESIDENCE_TEMPORARY: String = "temporary"
const RESIDENCE_UNSHELTERED: String = "unsheltered"
const LIFECYCLE_NEWLYWED: String = "newlywed"
const LIFECYCLE_YOUNG_FAMILY: String = "young_family"
const LIFECYCLE_ESTABLISHED_FAMILY: String = "established_family"
const LIFECYCLE_MATURE_FAMILY: String = "mature_family"
const LIFECYCLE_OLD_COUPLE: String = "old_couple"
const NEWLYWED_MONTHS_TO_YOUNG_FAMILY: int = 6
const YOUNG_FAMILY_MONTHS_TO_ESTABLISHED: int = 12
const ESTABLISHED_MONTHS_TO_MATURE: int = 24
const MATURE_MONTHS_TO_OLD_COUPLE: int = 36
const CHILD_COHORT_AGING_MONTHS: int = 36
const BIRTH_CHANCE_NEWLYWED: int = 15
const BIRTH_CHANCE_YOUNG_FAMILY: int = 20
const BIRTH_CHANCE_ESTABLISHED_FAMILY: int = 8
const BIRTH_CHANCE_MATURE_FAMILY: int = 2

var id: int = -1
var house_building_id: int = -1
var residence_building_id: int = -1
var housing_status: String = RESIDENCE_TEMPORARY
var preference: String = WORK_PREF_NEUTRAL
var population_capacity: int = 4
var total_population: int = 4
var working_adults: int = 2
var lifecycle_stage: String = LIFECYCLE_ESTABLISHED_FAMILY
var young_children: int = 0
var older_children: int = 0
var adult_children: int = 0
var family_trade: String = "general"
# The trade a founding family came prepared for ("" its own choice; FoundingPreparation), and whether
# the town keeps it at the work it does, fed first in a shortage (KeptAtWork).
var prepared_trade: String = ""
var kept_at_work: bool = false
# The work the town backs this family to take up, answering its petition (TownPetitions), and the
# last day of the backing ("" none).
var backed_activity: String = ""
var backed_until: int = -1
# The parent household whose lineage this family joined (set by the culture's lineage rule).
var parent_household_id: int = -1
# The other parent household in a marriage; -1 for founders and for a spouse from outside the town.
var second_parent_household_id: int = -1
var spouse_from_outside: bool = false
var origin_household_id: int = -1
var generation: int = 0
var succession_pressure: int = 0
var age_in_stage: int = 0
var child_age_months: int = 0
var labor_capacity: int = 2
var worker_capacity: int = 2
var assigned_workers: int = 0
var assigned_building_ids: Array[int] = []
# Category id -> held value ids (docs/CULTURE_AND_VALUES_MODEL.md). Empty for legacy households.
var values: Dictionary = {}
# Months this household has had children ready to form a family; Close-Knit families wait longer.
var family_formation_wait_months: int = 0
# Accumulated hardship (shortage, no shelter, crowding); the family leaves at its threshold (M2).
var hardship_points: int = 0
var suffered_hardship_this_month: bool = false
# Consecutive months in a hut or temporary shelter.
var rough_housing_months: int = 0
# What the family wants next (FamilyAmbitions: "home", "calling", "fence", or ""), and for how many
# months it has waited. Fulfilled ambitions make it content, which fades slowly.
var ambition: String = ""
var ambition_months: int = 0
var contentment: int = 0
var contentment_months: int = 0
# A proud family taking from the community (TownRelease): days this month, days in all, and months
# it stays humbled.
var stores_taken_days_this_month: int = 0
var stores_taken_days: int = 0
var humbled_months: int = 0
var fulfilled_ambitions: int = 0
# How well the home lives (HomeLadder: 0 settlers, 1 established, 2 prosperous); this month's days
# counted and the days it had each need; months in a row it had all of the next rung's needs, or
# lacked one of its own; and what it lacked last month.
var ladder_rung: int = 0
var ladder_days: int = 0
var ladder_met: Dictionary = {}
var ladder_ready_months: int = 0
var ladder_short_months: int = 0
var ladder_wants: Array[String] = []
# The day the town's store last reached the home with each soft good (HomeLadder.keeps).
var ladder_supplied: Dictionary = {}
# The family's latest decision about its own work and why (FamilyInitiative, influence prototype),
# the day it was made, and the first day it decided to improve its work (-1: never).
var initiative_note: String = ""
var initiative_day: int = -1
var improve_decision_day: int = -1
# Why the family chose its home's site, or what kept it from building (HomeSites), and when.
var home_site_note: String = ""
var home_site_day: int = -1
# What kept it from building then ("" when it chose a site); whether that still holds is
# FamilyDevelopment.is_home_site_blocked.
var home_site_obstacle: String = ""
# Its conduct toward each of the town's guiding wisdoms since it last drew a lesson from it
# (wisdom -> [followed, declined]), and when that was (GuidingWisdom.review).
var wisdom_conduct: Dictionary = {}
var wisdom_lesson_day: Dictionary = {}
# Its work as OccupationReview sees it: the workplace and since when, the share of its day spent
# travelling then, months each reason to reconsider has held, when it last reconsidered, the
# workplace it is leaving once its new work is built, and the activities it has changed to.
var work_building_id: int = -1
var work_since: int = -1
var work_start_travel: float = 0.0
var work_strain: Dictionary = {}
var work_review_day: int = -1
var work_change_from: int = -1
var work_history: Array = []
var work_review_note: String = ""
var work_review_note_day: int = -1
# Work the family chose but could find no free land for (a hand-work type), and when: what the town's
# Needs attention tells the player (SidebarOverviewPage). "" when it has not been blocked.
var blocked_work_type: String = ""
var blocked_work_day: int = -1
# Its household economy (HouseholdEconomy): proficiency by trade (0-1) and whether it has been
# given its starting knowledge; the share of its day it gives to secondary work and which, the
# garden ground or woods it has for it, and what it has gathered or mended toward a whole unit;
# its larder of food, the days of its own eating it keeps back, and its days short this month.
var proficiency: Dictionary = {}
var proficiency_seeded: bool = false
var secondary_activity: String = ""
var secondary_share: float = 0.0
var garden_land: float = 0.0
var woods_land: float = 0.0
var gathered_wood: float = 0.0
var mending: float = 0.0
# Spinning and weaving at home toward the next garment (IND1a, meta "ind1_cloth"; HouseholdEconomy).
var spun_cloth: float = 0.0
# Water (URB1a, meta "urb1_water"; TownWater): the share of today's day spent fetching water, and the
# days the family carried less than it needs (past the cap, or with no drinking water in reach).
var water_share: float = 0.0
var water_short_days: int = 0
# A family's own wood plan (WOOD2, meta "wood_reckoning"; FamilyWood), written monthly only with the
# meta on: "" (not reckoned), "have", "make", "buy" or "draw"; the wood it is short to winter's end;
# and the reason it gives.
var wood_plan: String = ""
var wood_gap: int = 0
var wood_plan_reason: String = ""
# Cutting on shares (WOOD4, meta "work_for_wood"; FamilyWood): the camp (building id, -1 none) a family with
# the plan "work" cuts at, and the share of each haul that is its own. Written monthly with the plans.
var wood_work_camp: int = -1
var wood_work_share: float = 0.0
# The cutter who held the camp when the contract was struck: a camp in other hands lapses it.
var wood_work_cutter: int = -1
# The family's own goods in the town's store, good -> amount (TownLedger; sprint S6). Empty while
# everything is pooled.
var stores_share: Dictionary = {}:
	set(value):
		stores_share = value
		TownLedger.mark_changed(self, TownLedger.EVERY_GOOD)
# The tally of changes of the town that counts it (City._share_changes, the same Dictionary), and what its values lead it
# to want in a home (WayOfLife.get_leanings). Not saved.
var _share_changes: Dictionary = {}
var _leanings: Dictionary = {}
# Under a compact (TownCompact): food and fuel eaten or burned from its share but not yet taken as a
# whole unit, and goods it has given the community beyond the compact.
var share_food_owed: float = 0.0
var share_fuel_owed: float = 0.0
# C1b (meta "community_market"): food its workshop owes the community for inputs bought at market price,
# not yet paid as a whole unit (FamilyMarket.pay_for_inputs). Always 0 with the meta off.
var inputs_food_owed: float = 0.0
var given_to_community: int = 0
# Units it has sold on market days (TownMarket).
var market_sales: int = 0
var larder: float = 0.0
var larder_target_days: int = 0
var short_today: bool = false
var short_days_this_month: int = 0
# Winter fuel (TownFuel, sprint S3): whether the family's hearth went short today, and on how many
# days this month.
var cold_today: bool = false
var cold_days_this_month: int = 0
# Where the month's warmth came from, in wood (WinterOptions; count-only, read by the cards): burned from
# the family's own wood and from the community's store.
var warmth_own_month: float = 0.0
var warmth_store_month: float = 0.0
# Fatal hardship (HouseholdMortality, sprint S3b): severe months running of hunger and of cold, the
# family's deaths from them, and the cause of the last.
var severe_hunger_months: int = 0
var severe_cold_months: int = 0
var hardship_deaths: int = 0
var last_death_cause: String = ""
# Fighters wounded in battle (WarWounds): {"days" until healed, "severe", "grown_child"} each. Empty in a
# town that fights no battles, and in older saves.
var wounds: Array = []
# What it knows of fighting, skill -> 0-1 (MilitarySkill): empty where raids aren't fought out.
var military_proficiency: Dictionary = {}
var economy_note: String = ""
var economy_note_day: int = -1
var larder_note: String = ""

# The household's character and social life (docs/HOUSEHOLD_SOCIAL_MODEL.md; HouseholdCharacter,
# TownSocial). Empty until the social model or influence prototype gives the household one.
# Personality: axis id -> -2..2. Value strengths: value id -> 0..3 (catalog values held in
# `values` count as 1 unless set here). Evidence for or against a value from interpreted
# experiences, and the day each value last changed.
var personality: Dictionary = {}
var value_strengths: Dictionary = {}
var value_evidence: Dictionary = {}
var value_changed_day: Dictionary = {}
# Trust in the community's leadership and standing among households, -3..3, with the fractions
# that accumulate toward the next step.
var trust: int = 0
var standing: int = 0
var trust_progress: float = 0.0
var standing_progress: float = 0.0
# Sparse ties to other households (HouseholdMemory): {"with", "disposition", "kind", "reasons",
# "owed", "grievance", "since"}; and bounded memories of significant experiences.
var ties: Array = []
var memories: Array = []
# Recent changes of conviction, explained, newest last.
var value_change_notes: Array = []
# The project this household gives its spare time to this week (-1: its own work only).
var helping_project_id: int = -1
# Shortage hardship moved to (positive) or from (negative) this household by sharing this month.
var shortage_hardship_adjust: int = 0
# Until this day the household's own projects have first claim on the stores (incentive or grant).
var first_claim_until: int = -1
# Weeks this household helped others build, and was helped; times it was publicly recognized.
var help_given: int = 0
var help_received: int = 0
var recognized: int = 0
var grants_received: int = 0
# The days of those within the last year (TownSocial.count_grant): what others hold against it.
var grant_days: Array = []
# The household's latest dealing with others and why (TownSocial), and the day of it.
var social_note: String = ""
var social_note_day: int = -1
# This week it works long days, giving its spare time out of its rest instead of its holding; the
# long weeks so far this month (enough of them are a month's hardship), and why it chose its hours.
var long_days: bool = false
var long_weeks_this_month: int = 0
var hours_note: String = ""
# How hard it works its holding and side work (HouseholdEffort.DEDICATED..LAZY), and why.
var effort_stage: int = 0
var effort_note: String = ""
# Peace kept: amends made, land given up or a claim settled by agreement (civic recognition).
var civic_acts: int = 0
# An honour it saw as deserved and wants to match: its kind (TownSocial.RECOGNITION_*), whose it
# was, and until when it inspires.
var inspired_by: String = ""
var inspired_by_household: int = -1
var inspired_until: int = -1
# The highest of each kind of contribution the town has noticed (TownRegard), so the same
# achievement is recognised once.
var noticed_merit: Dictionary = {}

func _init(household_id: int = -1, building_id: int = -1, work_preference: String = WORK_PREF_NEUTRAL, population: int = 4, residence_status: String = RESIDENCE_TEMPORARY):
	id = household_id
	house_building_id = building_id
	residence_building_id = building_id
	preference = work_preference
	total_population = population
	working_adults = get_compatibility_working_adults_for_population(population)
	housing_status = residence_status
	update_labor_capacity()

func is_available() -> bool:
	return get_available_workers() > 0

func get_available_workers() -> int:
	return max(0, worker_capacity - assigned_workers)

func assign_to_building(building_id: int, workers: int = 1):
	if assigned_building_ids.has(building_id):
		return

	assigned_building_ids.append(building_id)
	assigned_workers += workers

func unassign_from_building(building_id: int, workers: int = 1):
	if not assigned_building_ids.has(building_id):
		return

	assigned_building_ids.erase(building_id)
	assigned_workers = max(0, assigned_workers - workers)

# A family runs one holding (farmstead or workshop): one primary responsibility, worked by the
# whole family (owner decision 2026-10-20). Family size changes output, not the number of jobs.
func update_labor_capacity():
	labor_capacity = 1 if working_adults >= 1 else 0
	worker_capacity = labor_capacity

# Working adults able to work today: all but the wounded.
func get_fit_adults() -> int:
	if wounds.is_empty():
		return working_adults
	return maxi(0, working_adults - wounds.filter(func(wound: Dictionary) -> bool: return not bool(wound["grown_child"])).size())

func is_laid_up() -> bool:
	return not wounds.is_empty() and get_fit_adults() <= 0

func get_compatibility_working_adults_for_population(population: int) -> int:
	if population <= 1:
		return 0
	if population <= 3:
		return 1

	return 2

func can_receive_birth() -> bool:
	if lifecycle_stage == LIFECYCLE_OLD_COUPLE:
		return false
	if housing_status == RESIDENCE_UNSHELTERED:
		return false
	if young_children >= 2:
		return false
	if get_total_child_count() >= 4:
		return false

	return get_birth_base_chance() > 0

func get_birth_base_chance() -> int:
	if lifecycle_stage == LIFECYCLE_NEWLYWED:
		return BIRTH_CHANCE_NEWLYWED
	if lifecycle_stage == LIFECYCLE_YOUNG_FAMILY:
		return BIRTH_CHANCE_YOUNG_FAMILY
	if lifecycle_stage == LIFECYCLE_ESTABLISHED_FAMILY:
		return BIRTH_CHANCE_ESTABLISHED_FAMILY
	if lifecycle_stage == LIFECYCLE_MATURE_FAMILY:
		return BIRTH_CHANCE_MATURE_FAMILY

	return 0

func add_young_child_from_birth():
	young_children += 1
	total_population += 1
	child_age_months = 0
	update_labor_capacity()

func get_total_child_count() -> int:
	return young_children + older_children + adult_children

# Each grown child can marry into a new family, with a partner from another household or from
# outside the town (M3), so every adult child is a potential new family.
func get_potential_new_family_count() -> int:
	return adult_children

func has_succession_pressure() -> bool:
	return get_potential_new_family_count() > 0

func get_succession_status() -> String:
	if has_succession_pressure():
		return "future_family_ready"

	return "none"

func recalculate_succession_pressure():
	succession_pressure = get_potential_new_family_count()

func can_form_new_family() -> bool:
	return adult_children >= 1

func spend_adult_child_for_marriage():
	adult_children = max(0, adult_children - 1)
	total_population = max(0, total_population - 1)
	recalculate_succession_pressure()
	update_labor_capacity()

func is_child_of(household_id: int) -> bool:
	return household_id >= 0 and (parent_household_id == household_id or second_parent_household_id == household_id)

func advance_lifecycle_month():
	age_in_stage += 1
	child_age_months += 1
	var did_stage_transition_age_children: bool = apply_lifecycle_transition_if_ready()
	if not did_stage_transition_age_children and child_age_months >= CHILD_COHORT_AGING_MONTHS:
		age_child_cohorts()
	recalculate_succession_pressure()

func apply_lifecycle_transition_if_ready() -> bool:
	if lifecycle_stage == LIFECYCLE_NEWLYWED and age_in_stage >= NEWLYWED_MONTHS_TO_YOUNG_FAMILY:
		transition_to_young_family()
		return false
	elif lifecycle_stage == LIFECYCLE_YOUNG_FAMILY and age_in_stage >= YOUNG_FAMILY_MONTHS_TO_ESTABLISHED:
		transition_to_established_family()
		return true
	elif lifecycle_stage == LIFECYCLE_ESTABLISHED_FAMILY and age_in_stage >= ESTABLISHED_MONTHS_TO_MATURE:
		transition_to_mature_family()
		return true
	elif lifecycle_stage == LIFECYCLE_MATURE_FAMILY and age_in_stage >= MATURE_MONTHS_TO_OLD_COUPLE:
		transition_to_old_couple()
		return true

	return false

func transition_to_young_family():
	lifecycle_stage = LIFECYCLE_YOUNG_FAMILY
	reset_lifecycle_stage_age()

func transition_to_established_family():
	lifecycle_stage = LIFECYCLE_ESTABLISHED_FAMILY
	older_children += young_children
	young_children = 0
	reset_child_cohort_age()
	reset_lifecycle_stage_age()

func transition_to_mature_family():
	lifecycle_stage = LIFECYCLE_MATURE_FAMILY
	adult_children += older_children
	older_children = young_children
	young_children = 0
	reset_child_cohort_age()
	reset_lifecycle_stage_age()

func transition_to_old_couple():
	lifecycle_stage = LIFECYCLE_OLD_COUPLE
	adult_children += older_children
	older_children = young_children
	young_children = 0
	reset_child_cohort_age()
	reset_lifecycle_stage_age()

func age_child_cohorts():
	adult_children += older_children
	older_children = young_children
	young_children = 0
	reset_child_cohort_age()

func reset_lifecycle_stage_age():
	age_in_stage = 0

func reset_child_cohort_age():
	child_age_months = 0

func get_family_support_power() -> int:
	return max(0, older_children)

func get_older_child_support_bonus() -> int:
	return int(floor(sqrt(float(get_family_support_power()))))

func move_to_house(building_id: int):
	housing_status = RESIDENCE_HOUSED
	house_building_id = building_id
	residence_building_id = building_id

func move_to_temporary_shelter():
	housing_status = RESIDENCE_TEMPORARY
	house_building_id = -1
	residence_building_id = -1

func move_to_unsheltered():
	housing_status = RESIDENCE_UNSHELTERED
	house_building_id = -1
	residence_building_id = -1

# Calling is the source of truth; `preference` is kept as a derived display category for UI
# that groups families as agrarian / industrial / neutral.
func set_values(new_values: Dictionary):
	values = new_values
	if not values.is_empty():
		preference = CultureEffectsScript.get_display_preference(values)

func has_values() -> bool:
	return not values.is_empty()

func get_match_quality(building_type: String) -> String:
	if has_values():
		return CultureEffectsScript.get_calling_match(values, building_type)
	if preference == WORK_PREF_NEUTRAL:
		return "neutral"

	var preferred_worker: String = get_preferred_worker_for_building(building_type)
	if preference == preferred_worker:
		return "good match"

	return "poor match"

func get_preferred_worker_for_building(building_type: String) -> String:
	building_type = BuildingTiers.get_base_type(building_type)
	if building_type == Building.BUILDING_FARM or building_type == Building.BUILDING_FISHER or building_type == Building.BUILDING_HUNTER:
		return WORK_PREF_AGRARIAN
	if building_type == Building.BUILDING_WOODCUTTER or building_type == Building.BUILDING_TOOLMAKER:
		return WORK_PREF_INDUSTRIAL

	return WORK_PREF_NEUTRAL
