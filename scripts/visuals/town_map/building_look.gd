class_name BuildingLook
extends RefCounted

# What a building looks like for what it is made of (docs/LOCAL_MATERIALS.md): which wood or stone, how walls of it are put up, and
# what such a house is roofed with where it stands. TownBuildingPainter asks it before it draws (dress); TownInk draws the walls and
# roofs it names. The kinds themselves are LocalMaterials'.
#
# A hardwood is framed and the frame filled in with daub; a softwood's trunks are straight enough to lay whole, as logs; palm gives
# canes and mats. Rubble keeps the colour it came out of the ground with, and dressed stone is the same stone cut and paler.

const FRAME: String = "frame"
const LOGS: String = "logs"
const CANES: String = "canes"
const RUBBLE: String = "rubble"
const ASHLAR: String = "ashlar"
const BRICK: String = "brick"
const EARTH: String = "earth"

# The wood when it is cut and has stood a year or two.
const WOODS: Dictionary = {
	"oak": Color(0.43, 0.30, 0.19), "birch": Color(0.78, 0.72, 0.60), "chestnut": Color(0.50, 0.32, 0.20), "elm": Color(0.52, 0.39, 0.26), "acacia": Color(0.58, 0.33, 0.20), "teak": Color(0.50, 0.28, 0.16),
	"pine": Color(0.76, 0.57, 0.35), "spruce": Color(0.64, 0.49, 0.34), "cypress": Color(0.74, 0.50, 0.33), "poplar": Color(0.76, 0.69, 0.53), "palm": Color(0.72, 0.60, 0.40),
}
const STONES: Dictionary = {
	"granite": Color(0.63, 0.57, 0.56), "basalt": Color(0.34, 0.34, 0.37), "slate": Color(0.43, 0.48, 0.54), "sandstone": Color(0.80, 0.62, 0.41), "limestone": Color(0.87, 0.82, 0.69),
}
# What a stone splits into for a roof.
const SLABS: Dictionary = {
	"granite": Color(0.47, 0.45, 0.46), "basalt": Color(0.31, 0.32, 0.35), "slate": Color(0.38, 0.43, 0.50), "sandstone": Color(0.66, 0.51, 0.34), "limestone": Color(0.70, 0.66, 0.55),
}
# The earth underfoot, by climate (TownFolkDress.CLIMES): brown, dark, ochre, dun, sand and red.
const EARTHS: Array[Color] = [Color(0.80, 0.70, 0.52), Color(0.62, 0.53, 0.42), Color(0.88, 0.70, 0.45), Color(0.72, 0.60, 0.42), Color(0.85, 0.67, 0.46), Color(0.74, 0.44, 0.29)]
const PALM_LEAF: Color = Color(0.67, 0.57, 0.33)
# Grass on a roof, spring to winter.
const TURVES: Array[Color] = [Color(0.49, 0.58, 0.29), Color(0.45, 0.53, 0.27), Color(0.56, 0.50, 0.28), Color(0.52, 0.48, 0.36)]

static func get_build(material: String, wood: String) -> String:
	match material:
		"stone":
			return RUBBLE
		"dressed_stone":
			return ASHLAR
		"brick":
			return BRICK
		"earth":
			return EARTH
	if wood == "palm":
		return CANES
	return LOGS if LocalMaterials.SOFTWOODS.has(wood) else FRAME

static func get_wood(state: Dictionary) -> Color:
	return WOODS.get(str(state.get("wood", "")), TownMapStyle.COLOR_TIMBER)

# The dark of its posts and rails.
static func get_timbers(state: Dictionary) -> Color:
	var wood: String = str(state.get("wood", ""))
	return TownMapStyle.COLOR_TIMBER_DARK if wood == "" else (WOODS[wood] as Color).darkened(0.52 if wood == "birch" else 0.34)

static func get_stone(state: Dictionary, otherwise: Color = RegionMapStyle.COLOR_STONE) -> Color:
	return STONES.get(str(state.get("stone", "")), otherwise)

# Settles how the building is put up ("build"), roofed ("roofing") and how grand it is ("rung"), in `state`, and gives its roof and wall
# colours before weather and idleness: [roof, wall]. A profile of stone walls is of the place's stone where no more is known.
static func dress(state: Dictionary, profile: Dictionary) -> Array[Color]:
	var material: String = str(state.get("material", "timber"))
	var by_profile: bool = material == "timber" and (profile["wall"] as Color).is_equal_approx(BuildingVisuals.WALL_STONE)
	if by_profile:
		material = "stone"
		state["material"] = material
	var build: String = get_build(material, str(state.get("wood", "")))
	var clime: int = int(state.get("clime", TownFolkDress.TEMPERATE))
	state["build"] = build
	var wall: Color = profile["wall"]
	match build:
		FRAME:
			wall = wall.lerp(EARTHS[clime], 0.3 if state.has("clime") else 0.0)
		LOGS, CANES:
			wall = get_wood(state)
		RUBBLE:
			wall = get_stone(state, profile["wall"] if by_profile else TownBuildingPainter.STONE_WALL)
		ASHLAR:
			wall = get_stone(state, TownBuildingPainter.DRESSED_WALL).lightened(0.14 if state.get("stone", "") != "" else 0.0)
		BRICK:
			wall = TownBuildingPainter.BRICK_WALL
		EARTH:
			wall = EARTHS[clime]
	var roofing: String = TownInk.get_roofing(profile["roof"])
	if str(profile["drawing"]) == "house":
		if not state.has("rung"):
			state["rung"] = 2 if roofing in [TownInk.TILE, TownInk.SLATE] else 1 if float(state.get("variant", 0.5)) > 0.3 else 0
		if state.has("clime"):
			roofing = get_house_roofing(build, clime, int(state["rung"]))
	elif clime == TownFolkDress.TROPICAL and roofing == TownInk.THATCH:
		roofing = TownInk.PALM
	# Where no rain falls a roof is poles, brush and beaten earth, and a place to sleep.
	if clime == TownFolkDress.DESERT:
		roofing = TownInk.FLAT
	state["roofing"] = roofing
	var roof: Color = profile["roof"]
	match roofing:
		TownInk.THATCH:
			roof = BuildingVisuals.ROOF_THATCH if state.has("clime") and str(profile["drawing"]) == "house" else roof
		TownInk.SHINGLE:
			# Split wood silvers in the weather.
			roof = roof if str(state.get("wood", "")) == "" else (WOODS[state["wood"]] as Color).lerp(Color(0.50, 0.46, 0.42), 0.38).darkened(0.14)
		TownInk.SLATE:
			roof = SLABS.get(str(state.get("stone", "")), BuildingVisuals.ROOF_SLATE)
		TownInk.TILE:
			roof = BuildingVisuals.ROOF_TILE.lerp(EARTHS[clime], 0.28 if clime == TownFolkDress.WARM else 0.0)
		TownInk.PALM:
			roof = PALM_LEAF
		TownInk.TURF:
			roof = TURVES[clampi(int(state.get("season", 1)), 0, 3)]
		TownInk.FLAT:
			roof = EARTHS[clime].lightened(0.16)
	return [roof, wall]

# What such a house is roofed with: what its walls are of is to hand, and its people's fortunes (rung) buy the better of it.
static func get_house_roofing(build: String, clime: int, rung: int) -> String:
	var straw: String = TownInk.PALM if clime == TownFolkDress.TROPICAL else TownInk.THATCH
	match build:
		BRICK:
			return TownInk.TILE
		RUBBLE, ASHLAR:
			return TownInk.SLATE if rung >= 1 else straw
		EARTH:
			if clime in [TownFolkDress.COLD, TownFolkDress.STEPPE]:
				return TownInk.TURF
			return TownInk.TILE if rung >= 2 and clime != TownFolkDress.TROPICAL or rung >= 1 and clime == TownFolkDress.WARM else straw
		LOGS:
			return TownInk.TURF if clime == TownFolkDress.COLD and rung == 0 else TownInk.SHINGLE
		CANES:
			return straw
	if clime == TownFolkDress.WARM and rung >= 1:
		return TownInk.TILE
	return TownInk.SHINGLE if rung >= 2 else straw

# A house on posts, out of the wet and the snakes: light walls in the tropics.
static func is_raised(state: Dictionary) -> bool:
	return int(state.get("clime", 0)) == TownFolkDress.TROPICAL and str(state.get("build", "")) in [FRAME, LOGS, CANES]
