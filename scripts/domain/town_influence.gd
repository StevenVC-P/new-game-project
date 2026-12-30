class_name TownInfluence
extends RefCounted

# What the community asks of its families, and the rule for drawing on its common stores: the
# player's levers in the family influence prototype (docs/FAMILY_INFLUENCE_PROTOTYPE.md). Families
# decide their own work (FamilyInitiative); the player encourages activities, sets the stores rule,
# and may mark the ground where families may open workplaces. The player can still plan any
# building directly: influence is added beside the direct tools, not in place of them.
#
# Off by default (`enabled` false): the town then plays exactly as before, with the player planning
# every workplace. The prototype is a development configuration, not a game mode.

const ACTIVITY_FOOD: String = "food"
const ACTIVITY_WOOD: String = "wood"
const ACTIVITY_TOOLS: String = "tools"
# Improving hand work into a proper holding, whatever its trade.
const ACTIVITY_IMPROVE: String = "improve"
const ACTIVITIES: Array[String] = [ACTIVITY_FOOD, ACTIVITY_WOOD, ACTIVITY_TOOLS, ACTIVITY_IMPROVE]

# Families' own projects may draw on the stores above the protected reserves.
const RULE_OPEN: String = "open"
# Only projects for what the community encourages may draw on the stores; the rest wait.
const RULE_PRIORITIES: String = "priorities"

# Marked on a town map tile (`local_map`) where families may open workplaces. Kept on the map so
# saves carry it with the town. Also the name of the player's marking tool (K).
const WORK_GROUND_KEY: String = "work_ground"
const WORK_GROUND: String = WORK_GROUND_KEY

const VIEW_DIRECT: String = "direct"
const VIEW_GATHERING: String = "gathering"
# The view a newly founded town plays under (main.gd; "--town-view=gathering" to compare). Direct, from
# the matched comparison in docs/PLAYER_AUTHORITY_INVESTIGATION.md (G1): under the gathering's view,
# unattended towns did worse and good play gained a third as much, the fall-back case set out before
# the runs. The gathering's view stays a choice for the harness.
const PLAYED_VIEW: String = VIEW_DIRECT

var _city_ref: WeakRef = null
var city: City:
	get:
		return _city_ref.get_ref() as City
# Families take up and improve their own work (FamilyInitiative).
var enabled: bool = false
# The community's one primary priority (CommunityPriority); it sets `encouraged`, the asks it makes
# of families' own work. The stores rule is separate: the player chooses whether to enforce it.
var priority: String = ""
var encouraged: Array[String] = []
var store_rule: String = RULE_OPEN
# What the player builds what they plan of (sprint S4; owner D6: the player chooses the material of
# communal construction, families of their own). Timber unless the player chooses otherwise.
var build_material: String = EconomyBalance.MATERIAL_TIMBER
# The town's backing of its priority, worked out once a week (CommunityPriority.get_town_backing).
var backing: float = 0.5
var backing_week: int = -1
var backing_priority: String = ""
# Decisions the priority tipped, by "priority:decision", and each family's view when it was set.
var swayed: Dictionary = {}
var responses: Array = []
# Tiles marked as work ground; with none marked, families open workplaces anywhere the land allows.
var work_ground_tiles: int = 0
# For balance tools and the sidebar: what families did on their own.
var workplaces_opened: int = 0
var improvements_started: int = 0
# Weekly decisions where a family wanted an improvement but the stores rule or reserves held it back.
var held_back_by_stores: int = 0
# Experiment (influence check, growth bottleneck): this many families without a holding stay free
# to build while any site is planned, instead of taking up work. 0: families take up work at once.
var reserved_builders: int = 0
# Families reconsidering their work (OccupationReview); off only for comparison.
var reconsider_work: bool = true
var work_reviews: int = 0
var work_changes: int = 0
var work_deferred: int = 0
var work_triggers: Dictionary = {}
var work_stay_reasons: Dictionary = {}
var work_change_reasons: Dictionary = {}
var workplaces_left_proper: int = 0
var workplaces_left_empty: int = 0
# Every review this session, for checks (not saved).
var _work_review_log: Array = []
# Household self-sufficiency and proficiency (HouseholdEconomy); off only for comparison. The day it
# started in this town, and for balance tools: share-days of work, what secondary work made, what
# holdings gave up for it, larders eaten, families' short days, gifts of food.
var self_sufficiency: bool = true
var economy_started_day: int = -1
var primary_share_days: float = 0.0
var secondary_share_days: Dictionary = {}
var secondary_output: Dictionary = {}
var lost_primary_output: Dictionary = {}
var wood_to_own_projects: int = 0
var mended_upkeep: int = 0
var larder_eaten_own: float = 0.0
var larder_eaten_short: float = 0.0
var household_short_days: int = 0
var food_gifts: int = 0
var food_gift_units: float = 0.0
# Focused appeals standing (FocusedAppeal), the community's asks: good -> {"day", "producers",
# "wanted", "by", "weight", "until", "reason"}; and for balance tools, how many were made, answered,
# and decisions they tipped.
var appeals: Dictionary = {}
# How families learn what the town needs (docs/PLAYER_AUTHORITY_INVESTIGATION.md):
# VIEW_DIRECT, each family reads the whole town's state itself (the rules before 2026-11-08);
# VIEW_GATHERING, the town's needs reach a family only as the community's asks, which the gathering
# raises at its monthly meeting (FocusedAppeal.gather) and the player posts, sizes and withdraws.
var town_view: String = VIEW_DIRECT
# The day of the gathering's last meeting, and the asks the player told it to leave: good -> day.
var gathering_day: int = -1
var asks_set_aside: Dictionary = {}
var asks_raised: int = 0
# How near hunger the gathering judged the town at its last meeting (FocusedAppeal.get_food_danger):
# under its view, what families weigh as the town's hunger until it meets again.
var gathering_food_danger: float = 0.0
var appeals_made: int = 0
var appeals_answered: int = 0
var appeals_tipped: int = 0
# Today's share of each family's day given to secondary work. Worked out each morning, and saved: the month's turn, before
# that, still reads yesterday's, and a loaded town without it thought it had more hands than it had.
var secondary_today: Dictionary = {}
# The share of today each family gives a second craft (SecondCraft), its ease included.
var craft_today: Dictionary = {}

func _init(owner: City) -> void:
	_city_ref = weakref(owner)

func is_encouraged(activity: String) -> bool:
	return encouraged.has(activity)

func set_encouraged(activity: String, on: bool) -> void:
	if on and not encouraged.has(activity):
		encouraged.append(activity)
	elif not on:
		encouraged.erase(activity)

func toggle_encouraged(activity: String) -> void:
	set_encouraged(activity, not is_encouraged(activity))

# Sets the community's priority and the asks it makes; each family's view of it is recorded.
# Setting the priority already set still replaces asks of other kinds: a town saved under the four
# separate work asks keeps them until a priority (or none) is chosen.
func set_priority(new_priority: String) -> void:
	var asks: Array = CommunityPriority.ACTIVITIES.get(new_priority, [])
	if new_priority == priority and encouraged.size() == asks.size() and asks.all(is_encouraged):
		return
	var changed: bool = new_priority != priority
	priority = new_priority
	encouraged.assign(asks)
	if changed:
		CommunityPriority.record_responses(city)

# Asks standing from before the community priority (a town saved under the four work asks) that
# the current priority does not make.
func get_earlier_asks() -> Array[String]:
	var asks: Array = CommunityPriority.ACTIVITIES.get(priority, [])
	var earlier: Array[String] = []
	for activity: String in encouraged:
		if not asks.has(activity):
			earlier.append(activity)
	return earlier

# What the stores always keep back from families' own projects: wood for the town's homes and
# workshops, and tools for the upkeep of every proper workplace for a while, so families investing
# on their own never cause the tool cliff the town has fought.
func get_protected_reserve(with_release: bool = true) -> Dictionary:
	var proper_workplaces: int = 0
	for building: Building in city.buildings:
		if building.needs_maintenance():
			proper_workplaces += 1
	var reserve: Dictionary = {
		"wood": EconomyBalance.INFLUENCE_WOOD_RESERVE,
		"tools": maxi(EconomyBalance.INFLUENCE_TOOL_RESERVE_MIN, proper_workplaces * EconomyBalance.INFLUENCE_TOOL_RESERVE_PER_WORKPLACE),
	}
	if not with_release:
		return reserve
	# What the player's release holds back is kept from families' projects too (TownRelease).
	for good: String in TownCompact.CATEGORY_OF.keys():
		var held_back: int = TownRelease.get_held_back(city, good)
		if held_back > int(reserve.get(good, 0)):
			reserve[good] = held_back
	return reserve

# Why the stores will not fund a family's project, or "" when they will. Under the priorities rule
# a project is funded when any of the activities it serves is encouraged: an improvement serves
# better work and its own trade.
# A household with first claim (an incentive it earned, or a grant; TownSocial) passes the rule,
# never the reserve.
func get_funding_block(cost: Dictionary, activities: Array[String], household: Household = null) -> String:
	if cost.is_empty():
		return ""
	if store_rule == RULE_PRIORITIES and not activities.any(is_encouraged):
		# First claim given by the Speaker of the Gathering stays within the Elder's rule (TownRegard).
		if household == null or household.first_claim_until < city.construction.day or TownRegard.is_on(city):
			return "the stores go to the community's priorities first"
	if not city.construction.can_supply(cost, EssentialsFirst.adjust_reserve(city, get_protected_reserve(), activities), household):
		return "the stores hold too little beyond what is kept back"
	return ""

# Whether it is the leaders who keep a project from the stores, by a rule or by what they hold back, and not only that
# the stores are bare. In a town that lives by its market a bare common store is what families agreed to when they kept
# most of what they make, and nobody is blamed for it.
func is_kept_back_by_leaders(cost: Dictionary, activities: Array[String], household: Household) -> bool:
	if not city.live_market or store_rule == RULE_PRIORITIES and not activities.any(is_encouraged):
		return true
	return city.construction.can_supply(cost, EssentialsFirst.adjust_reserve(city, get_protected_reserve(false), activities), household)

# --- Work ground --------------------------------------------------------------------------------

# Marks (or, when every tile in the block is marked already, unmarks) open land in a block.
func mark_work_ground(from: Vector2i, to: Vector2i) -> int:
	var tiles: Array[Vector2i] = []
	var all_marked: bool = true
	for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
		for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			var tile: Vector2i = Vector2i(x, y)
			if not city.construction.is_inside(tile):
				continue
			tiles.append(tile)
			all_marked = all_marked and is_work_ground(tile)
	for tile: Vector2i in tiles:
		var data: Dictionary = city.local_map[tile.y][tile.x]
		if all_marked:
			data.erase(WORK_GROUND_KEY)
		else:
			data[WORK_GROUND_KEY] = true
	work_ground_tiles = count_work_ground()
	_work_ground_cache = []
	return tiles.size()

# Every marked tile, for the town view (cached; rebuilt after marking or loading).
var _work_ground_cache: Array = []
func get_work_ground() -> Array:
	if work_ground_tiles > 0 and _work_ground_cache.is_empty():
		for y in range(city.local_map.size()):
			for x in range((city.local_map[y] as Array).size()):
				if is_work_ground(Vector2i(x, y)):
					_work_ground_cache.append(Vector2i(x, y))
	return _work_ground_cache if work_ground_tiles > 0 else []

func is_work_ground(tile: Vector2i) -> bool:
	return (city.local_map[tile.y][tile.x] as Dictionary).get(WORK_GROUND_KEY, false) == true

func count_work_ground() -> int:
	var count: int = 0
	for row: Array in city.local_map:
		for data: Dictionary in row:
			count += 1 if data.get(WORK_GROUND_KEY, false) == true else 0
	return count

# Whether families may open a workplace with this footprint: anywhere while no ground is marked.
func allows_site(origin: Vector2i, size: Vector2i) -> bool:
	if work_ground_tiles <= 0:
		return true
	for tile: Vector2i in TownLogistics.footprint(origin, size):
		if not city.construction.is_inside(tile) or not is_work_ground(tile):
			return false
	return true

# --- What the player sees -----------------------------------------------------------------------

static func get_activity_name(activity: String) -> String:
	match activity:
		ACTIVITY_FOOD:
			return "food"
		ACTIVITY_WOOD:
			return "wood"
		ACTIVITY_TOOLS:
			return "tools"
		ACTIVITY_IMPROVE:
			return "better work"
	return activity

func get_sidebar_lines() -> Array[String]:
	var lines: Array[String] = []
	var asked: Array[String] = []
	for activity: String in ACTIVITIES:
		if is_encouraged(activity):
			asked.append(get_activity_name(activity))
	lines.append("Asking for: " + (", ".join(asked) if not asked.is_empty() else "nothing"))
	lines.append("Stores: " + ("priorities first" if store_rule == RULE_PRIORITIES else "open above the reserve"))
	lines.append("Families opened %d, improved %d" % [workplaces_opened, improvements_started])
	return lines
