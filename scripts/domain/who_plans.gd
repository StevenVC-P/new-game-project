class_name WhoPlans
extends RefCounted

# Who plans the town, the player or its families (docs/BUILD_THE_TOWN.md; owner, 2026-12-30). Asked once, in the founding
# window, and never chosen for the player. Where the player plans, families build on what is staked (FoundingStakes); where
# the families do, they choose their ground as they always did. Each way has its own quarrels (GroundQuarrels).
#
# What it leaves behind is one number, the town's way, from independent (-1) to planned (1). The founding sets it half way to
# one end; whose word each site was built on, and how each quarrel over ground was settled, move it. It teaches as a law
# does (LivedBy).
#
# City.founding, empty in a town that was never asked (older saves, tests, scripted players): {"planner", "began", "handed"
# (the day it changed hands, -1), "way", "sites": {"planned", "own"}} and what FoundingStakes and GroundQuarrels keep there.

const ACTION: String = "who_plans"
const PLAYER: String = "player"
const FAMILIES: String = "families"
const ORDER: Array[String] = [PLAYER, FAMILIES]

# Told alike, the trouble included. Nothing here may say which is better.
const CARDS: Dictionary = {
	PLAYER: {"title": "You plan it", "icon": "hammer",
		"does": "You mark where homes and work go. Families build on your marks, or say why they won't.",
		"raises": "They grow used to a plan, and to someone answering for it.",
		"trouble": "Who got the poor ground, and who builds without leave."},
	FAMILIES: {"title": "The families plan it", "icon": "family",
		"does": "Families choose their own ground. You open land and settle what comes of it.",
		"raises": "They grow used to a family's ground being its own business.",
		"trouble": "Two families on one spot, and no one who gives ground for a well."},
}

static func begin(city: City, planner: String) -> void:
	city.founding = {"planner": planner, "began": city.construction.day, "handed": -1,
		"way": EconomyBalance.PLAN_WAY_FROM * (1.0 if planner == PLAYER else -1.0), "sites": {"planned": 0, "own": 0}}

static func is_on(city: City) -> bool:
	return not city.founding.is_empty()

# At Market Town, single homes and workplaces are no longer anyone's to place one by one.
static func is_planned(city: City) -> bool:
	return is_on(city) and str(city.founding["planner"]) == PLAYER and city.settlement.stage < SettlementStage.TOWN

static func get_way(city: City) -> float:
	return float(city.founding.get("way", 0.0))

static func move(city: City, by: float) -> void:
	city.founding["way"] = clampf(get_way(city) + by, -1.0, 1.0)

# A home or workplace was begun: on ground the player staked, or on ground a family chose.
static func note_site(city: City, planned: bool) -> void:
	if not is_on(city) or city.settlement.stage >= SettlementStage.TOWN:
		return
	var sites: Dictionary = city.founding["sites"]
	sites["planned" if planned else "own"] = int(sites["planned" if planned else "own"]) + 1
	move(city, EconomyBalance.PLAN_WAY_SITE * (1.0 if planned else -1.0))

# --- Handing it over ---------------------------------------------------------------------------------------------

static func can_hand_over(city: City) -> bool:
	return is_on(city) and int(city.founding["handed"]) < 0 and city.settlement.stage < SettlementStage.TOWN

# How far a family holds that a town should be planned (above 0) or that each should see to its own.
static func get_view(household: Household) -> int:
	return HouseholdCharacter.get_strength(household, "deferential") + HouseholdCharacter.get_strength(household, "lawful") - HouseholdCharacter.get_strength(household, "self_governing") - HouseholdCharacter.get_strength(household, "free_spirited")

static func hand_over(city: City) -> bool:
	if not can_hand_over(city):
		return false
	var to: String = FAMILIES if str(city.founding["planner"]) == PLAYER else PLAYER
	var toward: float = 1.0 if to == PLAYER else -1.0
	if to == FAMILIES:
		FoundingStakes.clear(city)
	city.founding["planner"] = to
	city.founding["handed"] = city.construction.day
	move(city, EconomyBalance.PLAN_HANDOVER * toward)
	for household: Household in city.households:
		var view: int = signi(get_view(household)) * int(toward)
		if view != 0:
			city.social.adjust_trust(household, EconomyBalance.PLAN_HANDOVER_TRUST * view, "who plans the town")
	city.settlement.record("planner_%d" % city.construction.day, "The planning of the town passed to its families" if to == FAMILIES else "The families gave the planning of the town into one hand")
	return true

static func act(city: City, option: Dictionary) -> void:
	if str(option.get("do", "")) == "hand_over":
		hand_over(city)

# --- What it teaches ---------------------------------------------------------------------------------------------

# For LivedBy: {} where the town was never asked, or stands between the two.
static func get_institution(city: City) -> Dictionary:
	var way: float = get_way(city)
	if not is_on(city) or is_zero_approx(way):
		return {}
	return {"name": "a town planned by one hand" if way > 0.0 else "each family choosing its own ground",
		"felt": EconomyBalance.PLAN_FELT[PLAYER if way > 0.0 else FAMILIES], "weight": EconomyBalance.PLAN_LIVED * absf(way)}

# --- The clock ---------------------------------------------------------------------------------------------------

# Seconds a day takes at 1x while the player looks at this town. No rule may read it.
static func get_day_seconds(city: City) -> float:
	if city == null or not is_planned(city):
		return SimulationClock.DEFAULT_DAY_SECONDS_AT_1X
	if city.settlement.stage == SettlementStage.CAMP:
		return EconomyBalance.PLAN_DAY_SECONDS_CAMP
	return EconomyBalance.PLAN_DAY_SECONDS_FIRST_YEAR if city.construction.day <= Calendar.DAYS_PER_YEAR else SimulationClock.DEFAULT_DAY_SECONDS_AT_1X

# --- For the player ----------------------------------------------------------------------------------------------

static func describe_way(city: City) -> String:
	var way: float = get_way(city)
	if absf(way) < 0.2:
		return "between the two"
	return "%s %s" % ["firmly" if absf(way) >= 0.7 else "leaning", "planned" if way > 0.0 else "independent"]

# The card on Planning: who plans, what has come of it, and the one time it can be handed over.
static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var planner: String = str(city.founding["planner"])
	var sites: Dictionary = city.founding["sites"]
	var lines: Array = ["%d built where you staked, %d where a family chose. The town's way is %s." % [int(sites["planned"]), int(sites["own"]), describe_way(city)]]
	var buttons: Array = []
	if can_hand_over(city):
		var toward: int = -1 if planner == PLAYER else 1
		var glad: int = city.households.filter(func(h: Household) -> bool: return get_view(h) * toward > 0).size()
		var sorry: int = city.households.filter(func(h: Household) -> bool: return get_view(h) * toward < 0).size()
		buttons.append({"text": "Hand the planning to the families" if planner == PLAYER else "Take the planning into your hands", "detail": "Can be done once. %d famil%s would trust you more for it, %d less." % [glad, "y" if glad == 1 else "ies", sorry], "action": {"action": ACTION, "do": "hand_over"}})
	return [{"kind": "card", "title": "You plan this town" if planner == PLAYER else "The families plan this town", "lines": lines, "buttons": buttons, "columns": 1}]
