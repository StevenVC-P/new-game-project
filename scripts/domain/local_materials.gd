class_name LocalMaterials
extends RefCounted

# What kind of wood and stone a place gives, and what building with each is like (docs/LOCAL_MATERIALS.md; owner, 2027-01-01: "the
# looks shouldn't just come from climate, but from the materials used ... hard woods vs soft woods and something similar with stones").
#
# - Woods: every climate has a hardwood and a softwood, growing in stands of their own (is_hard_at). The store holds what was felled
#   (City.hardwood_share), so which stand is cut or kept decides what the town builds with.
# - Stone: a country's rock follows the plates where the world knows them (OreCountry), else chance over wide country; limestone lies
#   in it where the map says so. The store holds what was last quarried (City.quarried_stone).
# - Earth: walls of it can be raised anywhere with little wood, and take the longest.
#
# Wood and stone stay one good each in the stores and the market: the kind is a property of what is built, not a good to trade.
# Hard kinds are slow to work and last; soft ones are quick and wear. In homes, softwood logs keep the cold out and a hardwood frame
# rides out a quake. Numbers in EconomyBalance (Local materials). Kinds never decide anything when the switch is off.

const SWITCH: String = "local_materials"

# The climates, as people dress for them (TownFolkDress.CLIMES, the same order): [hardwood, softwood, share of the woods that is hard].
const WOODS_OF: Array[Array] = [
	["oak", "pine", 0.7], ["birch", "spruce", 0.25], ["chestnut", "cypress", 0.55], ["elm", "poplar", 0.45], ["acacia", "palm", 0.6], ["teak", "palm", 0.7],
]
const HARDWOODS: Array[String] = ["oak", "birch", "chestnut", "elm", "acacia", "teak"]
const SOFTWOODS: Array[String] = ["pine", "spruce", "cypress", "poplar", "palm"]

const GRANITE: String = "granite"
const BASALT: String = "basalt"
const SLATE: String = "slate"
const SANDSTONE: String = "sandstone"
const LIMESTONE: String = TownDeposits.LIMESTONE
const HARD_STONES: Array[String] = [GRANITE, BASALT, SLATE]
# A country's rock where the plates say nothing: [rock, chance], in rainy country and in dry.
const ROCKS: Array[Array] = [[GRANITE, 0.34], [SANDSTONE, 0.28], [SLATE, 0.2], [LIMESTONE, 0.18]]
const ROCKS_DRY: Array[Array] = [[SANDSTONE, 0.5], [GRANITE, 0.22], [LIMESTONE, 0.18], [BASALT, 0.1]]
# Regional tiles across which the rock is one, and town tiles across a stand of trees.
const ROCK_REACH: int = 48
const STAND: float = 7.0

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH)

static func get_climate(city: City) -> Dictionary:
	return city.site_profile.climate if city.site_profile != null and not city.site_profile.climate.is_empty() else LocalCityMapGenerator.DEFAULT_CLIMATE

# --- Woods --------------------------------------------------------------------------------------------------------

static func get_hardwood(climate: Dictionary) -> String:
	return WOODS_OF[TownFolkDress.get_clime(climate)][0]

static func get_softwood(climate: Dictionary) -> String:
	return WOODS_OF[TownFolkDress.get_clime(climate)][1]

static func is_hardwood(wood: String) -> bool:
	return HARDWOODS.has(wood)

# Whether the trees at a place are the hardwood. `place`: the tile as the town map hashes it (get_place).
static func is_hard_at(place: Vector2i, clime: int) -> bool:
	var at: Vector2 = Vector2(place) / STAND
	var cell: Vector2i = Vector2i(at.floor())
	var part: Vector2 = at - Vector2(cell)
	part = part * part * (Vector2(3.0, 3.0) - 2.0 * part)
	var north: float = lerpf(roll(cell.x, cell.y), roll(cell.x + 1, cell.y), part.x)
	var south: float = lerpf(roll(cell.x, cell.y + 1), roll(cell.x + 1, cell.y + 1), part.x)
	# Averaged rolls crowd round a half; drawn apart again, so the share holds.
	return smoothstep(0.14, 0.86, lerpf(north, south, part.y)) < float(WOODS_OF[clime][2])

static func roll(x: int, y: int) -> float:
	return float(absi(hash([x, y, "stand"])) % 10000) / 10000.0

static func get_place(city: City, tile: Vector2i) -> Vector2i:
	return Vector2i(city.tile) * 64 + tile

static func get_wood_at(city: City, tile: Vector2i) -> String:
	var climate: Dictionary = get_climate(city)
	return get_hardwood(climate) if is_hard_at(get_place(city, tile), TownFolkDress.get_clime(climate)) else get_softwood(climate)

# The part of the store's wood that is hard: what was felled, or the land's own mix before anything was.
static func get_hard_share(city: City) -> float:
	return city.hardwood_share if city.hardwood_share >= 0.0 else float(WOODS_OF[TownFolkDress.get_clime(get_climate(city))][2])

# Wood cut from a tile, on its way to the store (TownWoodland.cut_from).
static func note_felled(city: City, tile: Vector2i, amount: int) -> void:
	if amount <= 0 or not is_on(city):
		return
	var stock: float = maxf(0.0, float(city.resources.get("wood", 0)))
	var hard: float = 1.0 if is_hard_at(get_place(city, tile), TownFolkDress.get_clime(get_climate(city))) else 0.0
	city.hardwood_share = clampf((get_hard_share(city) * stock + hard * amount) / (stock + amount), 0.0, 1.0)

# The wood a building of `needed` wood is framed in. A family with both to hand chooses: the hard for its lasting, the soft for its
# speed, by what it values and how pressed it is. Anybody else takes what there is most of.
static func choose_wood(city: City, needed: int, household: Household = null) -> String:
	var climate: Dictionary = get_climate(city)
	var stock: float = float(city.resources.get("wood", 0))
	var hard_stock: float = stock * get_hard_share(city)
	var has_hard: bool = hard_stock >= needed
	var has_soft: bool = stock - hard_stock >= needed
	var hard: bool = hard_stock >= stock * 0.5
	if has_hard != has_soft:
		hard = has_hard
	elif has_hard and household != null:
		var score: float = EconomyBalance.HARDWOOD_LEANING - MaterialChoice.get_urgency(city, household)
		for value_id: String in ["perfectionist", "keepers_of_craft", "traditionalist"]:
			score += MaterialChoice.VALUE_WEIGHT * HouseholdCharacter.get_strength(household, value_id)
		for value_id: String in ["expedient", "thrifty"]:
			score -= MaterialChoice.VALUE_WEIGHT * HouseholdCharacter.get_strength(household, value_id)
		hard = score + MaterialChoice.NOISE * FamilyInitiative.get_noise(city, household, "wood_%d" % city.construction.next_project_id) > 0.0
	return get_hardwood(climate) if hard else get_softwood(climate)

# Few trees for the homes there are: families there build of earth before they settle for a hut.
static func is_short_of_trees(city: City) -> bool:
	return is_on(city) and city.woodland.has_map() and city.woodland.get_standing_timber() < EconomyBalance.EARTH_TIMBER_A_HOME * maxi(6, city.households.size())

# --- Stone --------------------------------------------------------------------------------------------------------

# The rock the country stands on.
static func get_rock(city: City) -> String:
	return get_rock_of(get_climate(city), Vector2i(city.tile))

# `site`: the regional tile on the planet. The founding survey works it out and the town keeps it in its climate (RegionalTerrain).
static func get_rock_of(climate: Dictionary, site: Vector2i) -> String:
	if climate.has("rock"):
		return climate["rock"]
	# Copper comes up with the fires and tin with old granite (OreCountry), and so does the rock round them.
	var ores: Array = climate.get("ores", [])
	var here: Vector2i = site * LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE
	if OreCountry.is_rich(ores, OreCountry.COPPER, here):
		return BASALT
	if OreCountry.is_rich(ores, OreCountry.TIN, here):
		return GRANITE
	var chance: float = float(absi(hash([floori(float(site.x) / ROCK_REACH), floori(float(site.y) / ROCK_REACH), "rock"])) % 10000) / 10000.0
	for rock: Array in (ROCKS_DRY if str(climate.get("family", "")) == RegionalTerrain.CLIMATE_ARID else ROCKS):
		chance -= float(rock[1])
		if chance < 0.0:
			return rock[0]
	return LIMESTONE

static func get_stone_of(tile: Dictionary, rock: String) -> String:
	return LIMESTONE if str(tile.get("stone_kind", "")) == LIMESTONE else rock

# The stone the store holds.
static func get_stone(city: City) -> String:
	return city.quarried_stone if city.quarried_stone != "" else get_rock(city)

# Stone taken from a tile (TownDeposits).
static func note_quarried(city: City, tile: Dictionary) -> void:
	if is_on(city):
		city.quarried_stone = get_stone_of(tile, get_rock(city))

static func is_hard_stone(stone: String) -> bool:
	return HARD_STONES.has(stone)

# --- Building ----------------------------------------------------------------------------------------------------

static func has_walls(building_type: String) -> bool:
	return building_type != Building.BUILDING_WELL and EconomyBalance.can_be_stone(building_type)

# What a project is built of in particular, and the work that makes of it (TownConstruction). Called once, when it is planned.
# Only what has walls to speak of has a kind: a well is as much digging whatever its frame.
static func settle(city: City, project: ConstructionProject, household: Household = null) -> void:
	if not is_on(city) or not has_walls(project.building_type):
		return
	var wood: int = int(project.materials_needed.get("wood", 0))
	if wood > 0:
		project.wood_kind = choose_wood(city, wood, household)
		# What it will take is as good as gone from its own kind.
		var stock: float = float(city.resources.get("wood", 0))
		if stock > wood:
			var hard_left: float = stock * get_hard_share(city) - (wood if is_hardwood(project.wood_kind) else 0)
			city.hardwood_share = clampf(hard_left / (stock - wood), 0.0, 1.0)
	if project.material in [EconomyBalance.MATERIAL_STONE, EconomyBalance.MATERIAL_DRESSED]:
		project.stone_kind = get_stone(city)
	project.work_required *= get_factor(EconomyBalance.KIND_WORK, project.material, project.wood_kind, project.stone_kind)

# {"hard", "soft"} of a table, by what bears the walls; 1 for what has no kinds.
static func get_factor(table: Dictionary, material: String, wood: String, stone: String) -> float:
	match material:
		EconomyBalance.MATERIAL_TIMBER:
			return 1.0 if wood == "" else float(table["hardwood" if is_hardwood(wood) else "softwood"])
		EconomyBalance.MATERIAL_STONE, EconomyBalance.MATERIAL_DRESSED:
			return 1.0 if stone == "" else float(table["hard_stone" if is_hard_stone(stone) else "soft_stone"])
	return 1.0

# The materials a town can build of.
static func get_materials(city: City) -> Array[String]:
	return EconomyBalance.MATERIALS + ([EconomyBalance.MATERIAL_EARTH] as Array[String]) if is_on(city) else EconomyBalance.MATERIALS

# A building stands as its project was planned: of those kinds, wearing as they wear here (Building.get_maintenance_interval).
static func finish(city: City, project: ConstructionProject, building: Building) -> void:
	building.wood_kind = project.wood_kind
	building.stone_kind = project.stone_kind
	if not is_on(city):
		return
	building.wear_factor = get_factor(EconomyBalance.KIND_UPKEEP, building.material, building.wood_kind, building.stone_kind)
	if building.material == EconomyBalance.MATERIAL_EARTH and float(get_climate(city).get("moisture", 0.6)) > EconomyBalance.EARTH_RAIN_FROM:
		building.wear_factor = EconomyBalance.EARTH_UPKEEP_RAIN

# The firewood a home needs, against a plain timber one.
static func get_warmth(building: Building) -> float:
	if building.is_stone():
		return EconomyBalance.STONE_HOME_FUEL_FACTOR
	if building.material == EconomyBalance.MATERIAL_EARTH:
		return EconomyBalance.EARTH_HOME_FUEL_FACTOR
	return 1.0 if building.wood_kind == "" or is_hardwood(building.wood_kind) else EconomyBalance.LOG_HOME_FUEL_FACTOR

# How readily a quake breaks it, against plain timber (TownShocks).
static func get_shaken(city: City, building: Building) -> float:
	if not is_on(city):
		return 1.0
	if building.material == EconomyBalance.MATERIAL_TIMBER and is_hardwood(building.wood_kind):
		return EconomyBalance.QUAKE_HARDWOOD
	return float(EconomyBalance.QUAKE_BY_MATERIAL.get(building.material, 1.0))

# Whether the last thing that struck the town was a quake: families that saw walls come down think of it.
static func has_been_shaken(city: City) -> bool:
	var shock: Dictionary = TownShocks.get_shock(city)
	return not shock.is_empty() and str(shock.get("kind", "")) == RestlessGround.QUAKE

# --- What the player reads ------------------------------------------------------------------------------------------

# "oak", "rough granite", "dressed limestone", "brick", "earth".
static func describe(material: String, wood: String, stone: String) -> String:
	match material:
		EconomyBalance.MATERIAL_TIMBER:
			return wood if wood != "" else "timber"
		EconomyBalance.MATERIAL_STONE:
			return "rough " + (stone if stone != "" else "stone")
		EconomyBalance.MATERIAL_DRESSED:
			return "dressed " + (stone if stone != "" else "stone")
	return material

# What its kind is good for and what it costs, in a few words; "" for plain timber.
static func describe_nature(material: String, wood: String, stone: String) -> String:
	match material:
		EconomyBalance.MATERIAL_TIMBER:
			return "" if wood == "" else ("hardwood: slow to frame, lasts, and rides out a quake" if is_hardwood(wood) else "softwood: quick to raise, its log walls warm, soon worn")
		EconomyBalance.MATERIAL_EARTH:
			return "little wood, much digging: warm, but a quake brings it down"
		EconomyBalance.MATERIAL_BRICK:
			return "lasting and warm, but a quake cracks it"
	return "" if stone == "" else ("hard stone: slow to raise, longest to last" if is_hard_stone(stone) else "soft stone: easy to cut, sooner worn")

# The woods and rock of a place for someone choosing it: "Oak woods with stands of pine, on granite."
static func describe_land(climate: Dictionary) -> String:
	var woods: Array = WOODS_OF[TownFolkDress.get_clime(climate)]
	var most: int = 0 if float(woods[2]) >= 0.5 else 1
	return "%s grows here, with stands of %s, and the rock is %s." % [str(woods[most]).capitalize(), woods[1 - most], climate.get("rock", "stone of no one kind")]
