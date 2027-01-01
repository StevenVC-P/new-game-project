class_name Building
extends RefCounted

const EconomyBalanceScript = preload("res://scripts/domain/economy_balance.gd")
const BuildingTiersScript = preload("res://scripts/domain/building_tiers.gd")

const BUILDING_HOUSE: String = "house"
const BUILDING_FARM: String = "farm"
const BUILDING_WOODCUTTER: String = "woodcutter"
const BUILDING_TOOLMAKER: String = "toolmaker"
const BUILDING_QUARRY: String = "quarry"
const BUILDING_FISHER: String = "fisher"
const BUILDING_HUNTER: String = "hunter"
const BUILDING_WATCH_POST: String = "watch_post"
const BUILDING_HERDER: String = "herder"
const BUILDING_STONECUTTER: String = "stonecutter"
const BUILDING_BRICKWORKS: String = "brickworks"
const BUILDING_LIME_KILN: String = "lime_kiln"
const BUILDING_MORTAR_YARD: String = "mortar_yard"
const BUILDING_MASON_YARD: String = "mason_yard"
const BUILDING_SCULPTOR: String = "sculptor"
const BUILDING_CARVER: String = "carver"
const BUILDING_TILEWORKS: String = "tileworks"
const BUILDING_PAVER_YARD: String = "paver_yard"
# IND1a (meta "ind1_cloth"; Industries).
const BUILDING_WEAVER: String = "weaver"
# IND1b (meta "ind1_pottery"; Industries).
const BUILDING_POTTER: String = "potter"
# C3a (meta "c3_iron"; IronLine): the bloomery, and the smelting hearth it starts as.
const BUILDING_BLOOMERY: String = "bloomery"
const BUILDING_SMELTING_HEARTH: String = "smelting_hearth"
# C3b (meta "c3_iron_line"; IronLine): the mine and its ore pit, the collier's hearth and its clamp.
const BUILDING_MINE: String = "mine"
const BUILDING_ORE_PIT: String = "ore_pit"
const BUILDING_COLLIER: String = "collier"
const BUILDING_CHARCOAL_CLAMP: String = "charcoal_clamp"
const BUILDING_STOREHOUSE: String = "storehouse"
# URB1a (meta "urb1_water"; TownWater): a common well, a source of drinking water nobody works.
const BUILDING_WELL: String = "well"
# POL1b (TownPolicies): the meeting hall, the commons where the village's by-laws are kept. Nobody
# works it; it holds no goods and has no effect on families of its own.
const BUILDING_MEETING_HALL: String = "meeting_hall"
const WORK_PREF_NEUTRAL: String = "neutral"
const ASSIGNMENT_NONE: String = "none"
const ASSIGNMENT_AUTO: String = "auto"
const ASSIGNMENT_PLAYER: String = "player"

var id: int = -1
var type: String = BUILDING_HOUSE
var tile: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i(2, 2)
var required_workers: int = 1
var assigned_workers: int = 0
var assigned_preference: String = WORK_PREF_NEUTRAL
var assigned_household_id: int = -1
var assignment_source: String = ASSIGNMENT_NONE
var auto_assignment_blocked: bool = false
var preferred_successor_household_id: int = -1
var succession_source_household_id: int = -1
# Months a workplace has waited for a successor after its family passed on or left; -1 when
# it is not a succession vacancy (for example a player hold, which is never auto-filled).
var succession_vacancy_months: int = -1
var maintenance_timer: int = 0
# Days a new or newly upgraded workplace runs before it needs tools (EconomyBalance).
var upkeep_grace_days: int = EconomyBalanceScript.MAINTENANCE_GRACE_DAYS
var maintenance_level: int = 100
var receives_maintenance: bool = true
# Fractional output carried between days when values modify output; starts at 0.5 so it rounds.
var output_carry: float = 0.5
# A fence round a field keeps everyone but its own family out (TownLogistics).
var fenced: bool = false
# A herder's fold's flock, in head; -1 until the fold is first worked (TownLand, sprint S14).
var flock: float = -1.0
# A proper workplace short of tools keeps its building and works by hand, at tier 0's pace, instead
# of standing idle (influence prototype; City.set_hand_method_fallback). Off: today's rules.
var works_by_hand_without_tools: bool = false
# For work that lives off the land (TownLand): the best share of a full yield its water, woods or
# pasture has given while worked, so a failing livelihood can be told apart from a poor site.
var peak_land_yield: float = 0.0
# What it is built of (EconomyBalance, Building materials; sprint S4): timber, stone or dressed stone.
# Older saves' buildings are timber.
var material: String = EconomyBalanceScript.MATERIAL_TIMBER
# The very wood it is framed in and the stone of its walls (LocalMaterials); empty for what was built before.
var wood_kind: String = ""
var stone_kind: String = ""
# How long it goes between repairs for its kind and its weather (LocalMaterials.finish).
var wear_factor: float = 1.0
# Who paid for its materials, {good: {payer id: amount}} (TownLedger; sprint S6). Empty for
# everything built before: that was paid from the common store.
var funded: Dictionary = {}
# The working family's fraction of a unit of output not yet credited (TownCompact.deliver_output).
var share_carry: float = 0.0

func _init(building_id: int = -1, building_type: String = BUILDING_HOUSE, tile_pos: Vector2i = Vector2i.ZERO, footprint_size: Vector2i = Vector2i(2, 2)):
	id = building_id
	type = building_type
	tile = tile_pos
	size = footprint_size
	if is_house() or is_store() or is_well() or is_meeting_hall():
		required_workers = 0

func is_house() -> bool:
	return BuildingTiersScript.get_base_type(type) == BUILDING_HOUSE

# A store holds the town's goods; nobody works it and it needs no upkeep yet.
func is_store() -> bool:
	return type == BUILDING_STOREHOUSE

# A well is drinking water for the families around it (TownWater): nobody works it.
func is_well() -> bool:
	return type == BUILDING_WELL

func is_meeting_hall() -> bool:
	return type == BUILDING_MEETING_HALL

# A common work nobody works or waits for (a well, the meeting hall): no family claims its site.
static func is_unclaimed_type(building_type: String) -> bool:
	return building_type == BUILDING_WELL or building_type == BUILDING_MEETING_HALL

# By type, looked up: it is asked of every building many times a day. Filled once (sort_types, from DayRunner.fill_tables) and
# only read after, since towns live their days side by side.
static var _is_workplace: Dictionary = {}

static func sort_types() -> void:
	var one: Building = Building.new()
	for kind: String in BuildingTiersScript.DISPLAY_NAMES.keys() + EconomyBalance.PRODUCTION.keys():
		one.type = kind
		_is_workplace[kind] = one.is_worked()

func is_production_building() -> bool:
	var known: Variant = _is_workplace.get(type)
	return is_worked() if known == null else known

func is_worked() -> bool:
	return not is_house() and not is_store() and not is_well() and not is_meeting_hall()

func is_tier0() -> bool:
	return BuildingTiersScript.is_tier0(type)

func needs_maintenance() -> bool:
	return is_production_building() and not is_tier0()

func contains_tile(tile_pos: Vector2i) -> bool:
	return tile_pos.x >= tile.x and tile_pos.x < tile.x + size.x and tile_pos.y >= tile.y and tile_pos.y < tile.y + size.y

func has_worker() -> bool:
	return assigned_workers > 0

func can_produce() -> bool:
	return is_production_building() and assigned_workers > 0 and (maintenance_level > 0 or is_working_by_hand())

# Short of tools, and working by hand rather than standing idle (works_by_hand_without_tools).
func is_working_by_hand() -> bool:
	return works_by_hand_without_tools and needs_maintenance() and maintenance_level < 50

func assign_household(household: Household, source: String = ASSIGNMENT_PLAYER):
	assigned_workers = required_workers
	assigned_preference = household.preference
	assigned_household_id = household.id
	assignment_source = source
	auto_assignment_blocked = false
	clear_work_succession_preference()

func assign_neutral_worker():
	assigned_workers = required_workers
	assigned_preference = WORK_PREF_NEUTRAL
	assigned_household_id = -1
	assignment_source = ASSIGNMENT_PLAYER
	auto_assignment_blocked = false
	clear_work_succession_preference()

func unassign_worker(block_auto_assignment: bool = true):
	assigned_workers = 0
	assigned_preference = WORK_PREF_NEUTRAL
	assigned_household_id = -1
	assignment_source = ASSIGNMENT_NONE
	auto_assignment_blocked = block_auto_assignment
	succession_vacancy_months = -1

func clear_work_succession_preference():
	preferred_successor_household_id = -1
	succession_source_household_id = -1
	succession_vacancy_months = -1

func toggle_maintenance():
	if not is_production_building():
		return

	receives_maintenance = not receives_maintenance

func get_maintenance_interval() -> int:
	var interval: int = EconomyBalanceScript.get_maintenance_interval(type)
	# Stone lasts longer between repairs.
	if EconomyBalanceScript.is_stone_material(material):
		interval = int(round(float(interval) * EconomyBalanceScript.STONE_UPKEEP_FACTOR))
	return interval if wear_factor == 1.0 else maxi(1, int(round(float(interval) * wear_factor)))

func is_stone() -> bool:
	return EconomyBalanceScript.is_stone_material(material)

func get_maintenance_tool_cost() -> int:
	return EconomyBalanceScript.MAINTENANCE_TOOL_COST
