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
# (the day it changed hands, -1), "way", "sites": {"planned", "own"}, "shape" (HEART or WORK: how the first homes lay when
# the camp had become a village), "village" (the day it was asked again who plans, -1 once settled)} and what FoundingStakes
# and GroundQuarrels keep there.

const ACTION: String = "who_plans"
const PLAYER: String = "player"
# The player builds it, and owns the workplaces (FounderBuilds). What planning by stakes rules for homes and common works holds here.
const BUILDER: String = "builder"
const FAMILIES: String = "families"
# What a founding offers. PLAYER, stakes alone, is what it offered until 2026-12-31, and older saves go on with it.
const ORDER: Array[String] = [BUILDER, FAMILIES]
const HEART: String = "heart"
const WORK: String = "work"

# Told alike, the trouble included. Nothing here may say which is better.
const CARDS: Dictionary = {
	PLAYER: {"title": "You plan it", "icon": "hammer",
		"does": "You mark where homes and work go. Families build on your marks, or say why they won't.",
		"raises": "They grow used to a plan, and to someone answering for it.",
		"trouble": "Who got the poor ground, and who builds without leave."},
	BUILDER: {"title": "You build it", "icon": "hammer",
		"does": "You place workshops and houses, paid from the store. Families choose which to take on, on your terms.",
		"raises": "They grow used to a plan, and to someone answering for it.",
		"trouble": "Workshops no one wants, and what you take of what they make."},
	FAMILIES: {"title": "The families plan it", "icon": "family",
		"does": "Families mark their own ground and say why. You lend a hand, ask them elsewhere, or let them be.",
		"raises": "They grow used to a family's ground being its own business.",
		"trouble": "Two families on one spot, and no one who gives ground for a well."},
}

static func begin(city: City, planner: String) -> void:
	city.founding = {"planner": planner, "began": city.construction.day, "handed": -1,
		"way": EconomyBalance.PLAN_WAY_FROM * (-1.0 if planner == FAMILIES else 1.0), "sites": {"planned": 0, "own": 0}}

# A town just founded, asked who plans it. One its player plans or builds keeps no land set aside for homes (HomeSites.is_open_ground).
static func found(city: City, planner: String) -> void:
	begin(city, planner)
	if planner != FAMILIES:
		var size: Vector2i = city.logistics.map_size()
		if size != Vector2i.ZERO:
			HomeSites.mark(city, Vector2i.ZERO, size - Vector2i.ONE, HomeSites.LAND_NONE)

static func is_on(city: City) -> bool:
	return not city.founding.is_empty()

# At Market Town, single homes and workplaces are no longer anyone's to place one by one.
static func is_planned(city: City) -> bool:
	return is_on(city) and str(city.founding["planner"]) != FAMILIES and city.settlement.stage < SettlementStage.TOWN

static func is_built(city: City) -> bool:
	return is_planned(city) and str(city.founding["planner"]) == BUILDER

static func get_way(city: City) -> float:
	return float(city.founding.get("way", 0.0))

static func move(city: City, by: float) -> void:
	city.founding["way"] = clampf(get_way(city) + by, -1.0, 1.0)

# A home or workplace was begun: on ground the player staked, or on ground a family chose. A family that asked and was
# answered moves nothing: it had its ground, and it had asked.
static func note_site(city: City, planned: bool, agreed: bool = false) -> void:
	if not is_on(city) or city.settlement.stage >= SettlementStage.TOWN:
		return
	var sites: Dictionary = city.founding["sites"]
	sites["planned" if planned else "own"] = int(sites["planned" if planned else "own"]) + 1
	if not agreed:
		move(city, EconomyBalance.PLAN_WAY_SITE * (1.0 if planned else -1.0))

# A family is going: what it asked, marked, owed or was promised goes with it. The next to come can be given its number.
static func forget(city: City, household: Household) -> void:
	Bargains.forget(city, household)
	if not is_on(city):
		return
	for mark: Dictionary in GroundMarks.get_marks(city).duplicate():
		if int(mark["household"]) == household.id:
			GroundMarks.let_go(city, mark)
	var quarrel: Dictionary = GroundQuarrels.get_open(city)
	if not quarrel.is_empty() and [int(quarrel["a"]), int(quarrel["b"])].has(household.id):
		GroundQuarrels.drop(city)
	for key: String in ["promised", "told", "suited"]:
		if city.founding.has(key):
			(city.founding[key] as Array).erase(household.id)
	for key: String in ["asks", "grounds", "unasked"]:
		if city.founding.has(key):
			city.founding[key] = (city.founding[key] as Array).filter(func(record: Dictionary) -> bool: return int(record["household"]) != household.id)
	(city.founding.get("owed", {}) as Dictionary).erase(household.id)
	for place: Dictionary in FounderBuilds.get_places(city):
		if int(place["household"]) == household.id:
			place.merge({"household": -1, "terms": "", "since": -1}, true)

# --- Handing it over ---------------------------------------------------------------------------------------------

static func can_hand_over(city: City) -> bool:
	return is_on(city) and int(city.founding["handed"]) < 0 and city.settlement.stage < SettlementStage.TOWN

# How far a family holds that a town should be planned (above 0) or that each should see to its own.
static func get_view(household: Household) -> int:
	return HouseholdCharacter.get_strength(household, "deferential") + HouseholdCharacter.get_strength(household, "lawful") - HouseholdCharacter.get_strength(household, "self_governing") - HouseholdCharacter.get_strength(household, "free_spirited")

static func hand_over(city: City) -> bool:
	if not can_hand_over(city):
		return false
	var to: String = BUILDER if str(city.founding["planner"]) == FAMILIES else FAMILIES
	var toward: float = 1.0 if to == BUILDER else -1.0
	if to == FAMILIES:
		FoundingStakes.clear(city)
	city.founding["planner"] = to
	# Families that plan for themselves build on land set aside for it, as where they planned from the first.
	if to == FAMILIES and city.construction.has_map() and HomeSites.count_land(city) == 0:
		HomeSites.set_aside_starting_land(city)
	city.founding["handed"] = city.construction.day
	if to == BUILDER:
		city.founding["built_day"] = city.construction.day
	move(city, EconomyBalance.PLAN_HANDOVER * toward)
	for household: Household in city.households:
		var view: int = signi(get_view(household)) * int(toward)
		if view != 0:
			city.social.adjust_trust(household, EconomyBalance.PLAN_HANDOVER_TRUST * view, "who plans the town")
	city.settlement.record("planner_%d" % city.construction.day, "The planning of the town passed to its families" if to == FAMILIES else "The families gave the planning of the town into one hand")
	city.founding["village"] = -1
	return true

static func act(city: City, option: Dictionary) -> void:
	match str(option.get("do", "")):
		"hand_over":
			hand_over(city)
		"go_on":
			city.founding["village"] = -1

# --- The village: what the founding left ---------------------------------------------------------------------------

# The camp has become a village (SettlementStage): how its first homes lie is read, once, and it is asked again who plans.
static func on_village(city: City) -> void:
	if not is_on(city) or city.founding.has("shape"):
		return
	city.founding["shape"] = read_shape(city)
	city.settlement.record("founding_shape", "It had grown up as %s" % SHAPES[city.founding["shape"]]["name"])
	if can_hand_over(city):
		city.founding["village"] = city.construction.day
		city.decisions_opened += 1

# Homes that lie nearer each other than their families' work make a heart.
static func read_shape(city: City) -> String:
	var to_work: float = 0.0
	var to_homes: float = 0.0
	var homes: Array[Vector2i] = []
	for building: Building in city.buildings:
		if building.is_house():
			homes.append(building.tile)
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var home: Vector2i = city.logistics.get_home_tile(household)
		if holding == null or home.x < 0 or homes.size() < 3:
			continue
		var others: Array = homes.map(func(tile: Vector2i) -> float: return Vector2(tile).distance_to(Vector2(home)))
		others.sort()
		to_work += Vector2(home).distance_to(Vector2(TownLogistics.center_tile(holding.tile, holding.size)))
		to_homes += (float(others[1]) + float(others[2])) * 0.5
	return HEART if to_homes <= to_work else WORK

# Unanswered for a month, whoever planned goes on (City.get_day_parts).
static func advance_day(city: City) -> void:
	if is_on(city) and int(city.founding.get("village", -1)) >= 0 and city.construction.day - int(city.founding["village"]) >= EconomyBalance.PLAN_VILLAGE_DAYS:
		city.founding["village"] = -1

const SHAPES: Dictionary = {HEART: {"name": "homes round a heart"}, WORK: {"name": "each home by its own work"}}

static func get_shape(city: City) -> String:
	return str(city.founding.get("shape", ""))

# --- What it teaches ---------------------------------------------------------------------------------------------

# For LivedBy: {} where the town was never asked, or stands between the two.
static func get_institution(city: City) -> Dictionary:
	var way: float = get_way(city)
	if not is_on(city) or is_zero_approx(way):
		return {}
	return {"name": "a town planned by one hand" if way > 0.0 else "each family choosing its own ground",
		"felt": EconomyBalance.PLAN_FELT[PLAYER if way > 0.0 else FAMILIES], "weight": EconomyBalance.PLAN_LIVED * (0.5 + 0.5 * absf(way))}

# The founding's shape teaches too, long after the founders.
static func get_shape_institution(city: City) -> Dictionary:
	var shape: String = get_shape(city)
	if shape == "":
		return {}
	return {"name": SHAPES[shape]["name"], "felt": EconomyBalance.PLAN_SHAPE_FELT[shape], "weight": 1.0}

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

# Asked once more, when the camp has become a village (Overview's Needs attention).
static func get_cards(city: City) -> Array:
	if not is_on(city) or int(city.founding.get("village", -1)) < 0 or not can_hand_over(city):
		return []
	var yours: bool = str(city.founding["planner"]) != FAMILIES
	var left: int = int(city.founding["village"]) + EconomyBalance.PLAN_VILLAGE_DAYS - city.construction.day
	return [{"title": "A village now: who plans it?", "lines": ["%s until now. More will come than can be asked one by one." % ("You built it" if str(city.founding["planner"]) == BUILDER else "You marked the ground" if yours else "Each family chose its own ground")],
		"buttons": [
			{"text": "I do, as before" if yours else "Each family, as before", "detail": "Nothing changes.", "action": {"action": ACTION, "do": "go_on"}},
			{"text": "Hand it to the families" if yours else "I will, from now on", "detail": describe_handover(city), "action": {"action": ACTION, "do": "hand_over"}}],
		"muted": ["No answer in %d day%s: as before." % [left, "" if left == 1 else "s"]]}]

static func describe_handover(city: City) -> String:
	var toward: int = 1 if str(city.founding["planner"]) == FAMILIES else -1
	var glad: int = city.households.filter(func(h: Household) -> bool: return get_view(h) * toward > 0).size()
	var sorry: int = city.households.filter(func(h: Household) -> bool: return get_view(h) * toward < 0).size()
	return "Can be done once. %d famil%s would trust you more for it, %d less." % [glad, "y" if glad == 1 else "ies", sorry]

# The card on Planning: who plans, what has come of it, and the one time it can be handed over.
static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var planner: String = str(city.founding["planner"])
	var sites: Dictionary = city.founding["sites"]
	var lines: Array = ["%d built where you staked, %d where a family asked to or chose. The town's way is %s." % [int(sites["planned"]), int(sites["own"]), describe_way(city)]]
	if not FounderBuilds.get_places(city).is_empty() or planner == BUILDER:
		var count: Dictionary = FounderBuilds.count(city)
		lines.append("The town owns %d workplaces: %d worked, %d standing empty. Families have bought %d. What is taken up now is on these terms: %s. %s" % [count["built"], count["worked"], count["empty"], count["bought"], FounderBuilds.TERMS_NAMES[FounderBuilds.get_terms(city)].to_lower(), FounderBuilds.describe_terms(city, FounderBuilds.get_terms(city))])
	if get_shape(city) != "":
		lines.append("It grew up as %s, and couples still look for ground that way." % SHAPES[get_shape(city)]["name"])
	var buttons: Array = []
	if can_hand_over(city):
		buttons.append({"text": "Hand the planning to the families" if planner != FAMILIES else "Take the planning into your hands", "detail": describe_handover(city), "action": {"action": ACTION, "do": "hand_over"}})
	return [{"kind": "card", "title": "You build this town" if planner == BUILDER else "You plan this town" if planner == PLAYER else "The families plan this town", "lines": lines, "buttons": buttons, "columns": 1}]
