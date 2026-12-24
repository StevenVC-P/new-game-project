class_name BuildingPlacement
extends RefCounted

const EconomyBalanceScript = preload("res://scripts/domain/economy_balance.gd")
const BuildingTiersScript = preload("res://scripts/domain/building_tiers.gd")

const BUILDING_HOUSE: String = "house"
const BUILDING_FARM: String = "farm"
const BUILDING_WOODCUTTER: String = "woodcutter"
const BUILDING_TOOLMAKER: String = "toolmaker"
const BUILDING_QUARRY: String = "quarry"
const BUILDING_STONECUTTER: String = "stonecutter"
const BUILDING_BRICKWORKS: String = "brickworks"
const BUILDING_LIME_KILN: String = "lime_kiln"
const BUILDING_MORTAR_YARD: String = "mortar_yard"
const BUILDING_MASON_YARD: String = "mason_yard"
const BUILDING_SCULPTOR: String = "sculptor"
const BUILDING_CARVER: String = "carver"
const BUILDING_TILEWORKS: String = "tileworks"
const BUILDING_PAVER_YARD: String = "paver_yard"
const RESOURCE_WOOD: String = "wood"
const RESOURCE_TOOLS: String = "tools"

var city_map_width: int = 64
var city_map_height: int = 44
var woodcutter_tree_radius: int = 5

func _init(local_width: int = 64, local_height: int = 44, tree_radius: int = 5):
	city_map_width = local_width
	city_map_height = local_height
	woodcutter_tree_radius = tree_radius

# check_cost: whether the town must hold the cost now. Construction (TownConstruction) does not
# check it: a planned site waits for its materials.
func validate(city: City, local_map: Array, building_type: String, origin: Vector2i, check_cost: bool = true) -> Dictionary:
	var rule_type: String = BuildingTiersScript.get_base_type(building_type)
	var size: Vector2i = get_building_size(building_type)
	var footprint: Array[Vector2i] = get_footprint_tiles(origin, size)
	var has_fertile_tile: bool = false
	var has_stone_tile: bool = false
	var cost: Dictionary = get_building_cost(building_type)

	if check_cost and not city.can_afford_cost(cost):
		return make_result(false, "Insufficient resources: " + get_cost_text(cost), footprint)

	for tile_pos: Vector2i in footprint:
		if not is_inside_city_map(tile_pos.x, tile_pos.y):
			return make_result(false, "Outside map", footprint)

		var tile: Dictionary = local_map[tile_pos.y][tile_pos.x] as Dictionary
		if tile["type"] == "water":
			return make_result(false, "Blocked terrain", footprint)
		# A quarry stands on stone, rough ground nothing else is built on (TownDeposits); a bloomery or
		# smelting hearth (C3a) on the iron ore, rough ground too.
		if TownDeposits.get_deposit_kind(rule_type) == TownDeposits.STONE and TownDeposits.is_stone(tile):
			has_stone_tile = true
		elif TownDeposits.get_deposit_kind(rule_type) == TownDeposits.MINERAL and TownDeposits.is_deposit(tile, TownDeposits.MINERAL):
			has_stone_tile = true
		elif (rule_type == Building.BUILDING_BLOOMERY or rule_type == Building.BUILDING_MINE) and TownDeposits.is_deposit(tile, TownDeposits.IRON):
			has_stone_tile = true
		elif tile["type"] == "rough":
			return make_result(false, "Blocked terrain", footprint)
		if tile["has_trees"] == true:
			return make_result(false, "Blocked terrain", footprint)
		if tile.get("has_road", false) == true:
			return make_result(false, "Road", footprint)
		if tile["occupied"] == true:
			return make_result(false, "Occupied tiles", footprint)
		if tile["is_fertile"] == true:
			has_fertile_tile = true

	if rule_type == BUILDING_FARM and not has_fertile_tile:
		return make_result(false, "Requires fertile land", footprint)
	if TownDeposits.get_deposit_kind(rule_type) == TownDeposits.STONE and not has_stone_tile:
		return make_result(false, "Requires a stone deposit underfoot", footprint)
	if TownDeposits.get_deposit_kind(rule_type) == TownDeposits.MINERAL and not has_stone_tile:
		return make_result(false, "Requires coal, copper, tin or salt underfoot", footprint)
	# Smelting (C3a) stands on the ore and burns charcoal from woods in reach, as a woodcutter fells.
	if rule_type == Building.BUILDING_BLOOMERY and not has_stone_tile:
		return make_result(false, "Requires iron ore underfoot", footprint)
	if rule_type == Building.BUILDING_BLOOMERY and not has_trees_near_building(local_map, origin, size, woodcutter_tree_radius):
		return make_result(false, "Requires woods nearby for its charcoal", footprint)
	# C3b: a mine stands on the ore as a quarry on stone; a collier burns in the woods as a woodcutter fells.
	if rule_type == Building.BUILDING_MINE and not has_stone_tile:
		return make_result(false, "Requires iron ore underfoot", footprint)
	if rule_type == Building.BUILDING_COLLIER and not has_trees_near_building(local_map, origin, size, woodcutter_tree_radius):
		return make_result(false, "Requires nearby trees", footprint)
	# Bricks and pots (IND1b) are made where the clay is; lime is burnt beside limestone (TownDeposits,
	# sprint S5).
	if TownDeposits.get_deposit_kind(rule_type) == TownDeposits.CLAY and not footprint.any(func(t: Vector2i) -> bool: return TownDeposits.is_deposit(local_map[t.y][t.x], TownDeposits.CLAY)):
		return make_result(false, "Requires clay underfoot (by a river or lake)", footprint)
	if rule_type == BUILDING_LIME_KILN and not TownDeposits.is_near_limestone(local_map, origin, size, EconomyBalanceScript.LIME_KILN_LIMESTONE_REACH):
		return make_result(false, "Requires limestone close by", footprint)
	if rule_type == BUILDING_WOODCUTTER and not has_trees_near_building(local_map, origin, size, woodcutter_tree_radius):
		return make_result(false, "Requires nearby trees", footprint)
	if rule_type == Building.BUILDING_HUNTER and not has_trees_near_building(local_map, origin, size, HUNTER_TREE_RADIUS):
		return make_result(false, "Requires woods close by", footprint)
	if rule_type == Building.BUILDING_FISHER and not has_water_beside(local_map, origin, size):
		return make_result(false, "Requires a bank: water beside it", footprint)

	return make_result(true, "Valid placement", footprint)

func make_result(is_valid: bool, message: String, footprint: Array[Vector2i]) -> Dictionary:
	return {
		"is_valid": is_valid,
		"message": message,
		"footprint": footprint
	}

func get_footprint_tiles(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var footprint: Array[Vector2i] = []

	for y in range(origin.y, origin.y + size.y):
		for x in range(origin.x, origin.x + size.x):
			footprint.append(Vector2i(x, y))

	return footprint

# A hunter's lodge stands at the woods' edge.
const HUNTER_TREE_RADIUS: int = 3

# Water on a side of the footprint: a fisher's hut stands on the bank.
func has_water_beside(local_map: Array, origin: Vector2i, size: Vector2i) -> bool:
	for y in range(origin.y - 1, origin.y + size.y + 1):
		for x in range(origin.x - 1, origin.x + size.x + 1):
			var inside: bool = x >= origin.x and x < origin.x + size.x and y >= origin.y and y < origin.y + size.y
			var corner: bool = (x < origin.x or x >= origin.x + size.x) and (y < origin.y or y >= origin.y + size.y)
			if inside or corner or not is_inside_city_map(x, y):
				continue
			if (local_map[y][x] as Dictionary)["type"] == "water":
				return true
	return false

func has_trees_near_building(local_map: Array, origin: Vector2i, size: Vector2i, radius: int) -> bool:
	var start_x: int = max(0, origin.x - radius)
	var end_x: int = min(city_map_width, origin.x + size.x + radius)
	var start_y: int = max(0, origin.y - radius)
	var end_y: int = min(city_map_height, origin.y + size.y + radius)

	for y in range(start_y, end_y):
		for x in range(start_x, end_x):
			var tile: Dictionary = local_map[y][x] as Dictionary
			if tile["has_trees"] == true:
				return true

	return false

func get_building_size(building_type: String) -> Vector2i:
	building_type = BuildingTiersScript.get_base_type(building_type)
	# Homes stand on a single tile (owner, 2026-10-27), huts too, and so do a fisher's hut, a
	# watch post and a well.
	if building_type == BUILDING_HOUSE or building_type == Building.BUILDING_FISHER or building_type == Building.BUILDING_WATCH_POST or building_type == Building.BUILDING_WELL:
		return Vector2i.ONE
	if building_type == BUILDING_FARM or building_type == Building.BUILDING_HERDER:
		return Vector2i(3, 3)
	if building_type == BUILDING_TOOLMAKER:
		return Vector2i(3, 3)
	if building_type == BUILDING_QUARRY:
		return Vector2i(3, 3)
	if building_type == BUILDING_LIME_KILN:
		return Vector2i(3, 3)
	if building_type == BUILDING_MASON_YARD:
		return Vector2i(3, 3)

	return Vector2i(2, 2)

func get_building_cost(building_type: String) -> Dictionary:
	return EconomyBalanceScript.get_build_cost(building_type)

func get_cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []

	for resource_name: String in cost.keys():
		parts.append(str(cost[resource_name]) + " " + resource_name)

	if parts.is_empty():
		return "free"

	var text: String = parts[0]
	for part_index in range(1, parts.size()):
		text += ", " + parts[part_index]

	return text

func is_inside_city_map(x: int, y: int) -> bool:
	return x >= 0 and x < city_map_width and y >= 0 and y < city_map_height
