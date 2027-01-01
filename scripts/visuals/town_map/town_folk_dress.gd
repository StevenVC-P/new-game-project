class_name TownFolkDress
extends RefCounted

# What the people of the town map wear (TownFolkPainter draws it; docs/TOWN_MAP.md). Two things decide it, and they are
# laid one over the other:
# - the climate decides the garment underneath, what is on the feet, and what a head needs there;
# - the trade decides what goes over it: an apron, a smock or a jerkin, a hat, and the marks the work leaves.
# The family's own colour stays in the cloth of both. Nothing here is read by the simulation.

# --- Ways of dressing, by climate -------------------------------------------------------------------------------

const TEMPERATE: int = 0  # tunic and trousers, kirtle and apron
const COLD: int = 1       # a long coat edged with fur, mittens, high boots
const WARM: int = 2       # short sleeves, bare shins and sandals, a pale hem
const STEPPE: int = 3     # cool and dry: a long coat wrapped across, a broad sash, tall felt hats
const DESERT: int = 4     # a long sun-bleached robe, a sash in the family's colour, a wound headcloth
const TROPICAL: int = 5   # a wrapped cloth, bare shoulders and feet, a cone of palm leaf
const CLIMES: Array[String] = ["temperate", "cold", "warm", "steppe", "desert", "tropical"]

# Dry country cooler than this is steppe.
const STEPPE_BELOW: float = 0.65

# Which of them a site's climate calls for.
static func get_clime(climate: Dictionary) -> int:
	var warmth: float = float(climate.get("temperature", 0.55))
	match str(climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)):
		RegionalTerrain.CLIMATE_COLD:
			return COLD
		RegionalTerrain.CLIMATE_ARID:
			return STEPPE if warmth < STEPPE_BELOW else DESERT
		RegionalTerrain.CLIMATE_TROPICAL:
			return TROPICAL
	return WARM if warmth > TownNaturePainter.EVERGREEN_FROM else TEMPERATE

# From fair to deep. Each climate has its own run of them, and the runs overlap.
const SKINS: Array[Color] = [
	Color(0.94, 0.79, 0.67), Color(0.91, 0.75, 0.61), Color(0.86, 0.68, 0.53), Color(0.79, 0.59, 0.44),
	Color(0.69, 0.49, 0.35), Color(0.58, 0.39, 0.27), Color(0.47, 0.31, 0.22),
]
const SKINS_FROM: Array[int] = [0, 0, 1, 1, 2, 3]

static func get_skin(clime: int, luck: int) -> Color:
	return SKINS[SKINS_FROM[clime] + luck % 4]

# --- Trades -----------------------------------------------------------------------------------------------------

# Hats.
const NONE: int = 0
const STRAW: int = 1
const BROAD: int = 2      # a wide felt hat
const FELT: int = 3       # a small felt hat
const CAP: int = 4        # knitted, turned up at the edge
const FLAT: int = 5       # a flat, wide craftsman's cap
const PUFF: int = 6       # a baker's full cap
const TIED: int = 7       # a cloth tied round the head
const BAND: int = 8       # a band to keep the sweat out of the eyes
const HOOD: int = 9
const FEATHER: int = 10
const CANDLE: int = 11    # a hard cap with a candle on it
const OILED: int = 12     # a fisher's hat, long at the back
const IRON: int = 13
const VEIL: int = 14      # a beekeeper's
const FUR: int = 15       # a crown of cloth with a fur edge
const POINT: int = 16     # the tall felt of the steppe
const WOUND: int = 17     # a cloth wound round the head
const CONE: int = 18      # palm leaf

# Worn over the clothes.
const APRON: int = 1
const LONG_APRON: int = 2
const JERKIN: int = 3
const SMOCK: int = 4
const SHAWL: int = 5
const MANTLE: int = 6

# What else tells the trade.
const QUIVER: int = 1
const GLOVES: int = 2
const SCARF: int = 3
const SOOT: int = 4
const ROPE: int = 5
const PANNIER: int = 6
const BOOTS: int = 7
const PATCHES: int = 8
const BUTTONS: int = 9
const TAPE: int = 10

const LEATHER: Color = Color(0.42, 0.28, 0.17)
const DARK_LEATHER: Color = Color(0.27, 0.19, 0.14)
const WHITE: Color = Color(0.93, 0.91, 0.84)
const CLAY: Color = Color(0.69, 0.40, 0.27)
const SLATE: Color = Color(0.45, 0.50, 0.55)
const DUST: Color = Color(0.72, 0.69, 0.62)
const PITCH: Color = Color(0.20, 0.19, 0.19)
const MADDER: Color = Color(0.66, 0.24, 0.19)
const INDIGO: Color = Color(0.25, 0.32, 0.50)
const MOSS: Color = Color(0.33, 0.42, 0.24)
const OCHRE: Color = Color(0.80, 0.60, 0.24)
const TAN: Color = Color(0.74, 0.58, 0.38)
const BARE: bool = true

# Every outfit: [name, hat, its colour, what is worn over, its colour, the mark, bare arms]. The first is for whoever has
# no trade. Add new ones at the end, 63 at most (the look's number has six bits for it).
const OUTFITS: Array[Array] = [
	["villager", NONE, WHITE, NONE, WHITE, NONE, false],
	["farmer", STRAW, OCHRE, NONE, WHITE, SCARF, BARE],
	["orchard keeper", STRAW, OCHRE, APRON, MOSS, PANNIER, false],
	["beekeeper", VEIL, OCHRE, SMOCK, WHITE, GLOVES, false],
	["shepherd", BROAD, Color(0.50, 0.47, 0.42), JERKIN, Color(0.88, 0.84, 0.74), NONE, false],
	["dairy hand", PUFF, WHITE, LONG_APRON, Color(0.72, 0.80, 0.86), NONE, BARE],
	["drover", BROAD, LEATHER, JERKIN, LEATHER, ROPE, false],
	["woodcutter", CAP, MADDER, JERKIN, Color(0.50, 0.36, 0.22), NONE, false],
	["collier", BROAD, PITCH, SMOCK, Color(0.28, 0.26, 0.25), SOOT, false],
	["fisher", OILED, OCHRE, SMOCK, Color(0.82, 0.66, 0.34), BOOTS, false],
	["salter", TIED, WHITE, LONG_APRON, SLATE, BOOTS, false],
	["hunter", FEATHER, MOSS, MANTLE, Color(0.47, 0.34, 0.22), QUIVER, false],
	["furrier", FUR, LEATHER, MANTLE, Color(0.62, 0.48, 0.33), NONE, false],
	["bowyer", CAP, MOSS, JERKIN, MOSS, QUIVER, false],
	["quarrier", TIED, DUST, JERKIN, DUST, NONE, BARE],
	["miner", CANDLE, DARK_LEATHER, JERKIN, DARK_LEATHER, SOOT, false],
	["mason", FLAT, WHITE, APRON, Color(0.80, 0.78, 0.72), NONE, false],
	["sculptor", FLAT, Color(0.45, 0.25, 0.36), SMOCK, Color(0.84, 0.81, 0.74), NONE, false],
	["lime burner", HOOD, WHITE, SMOCK, WHITE, GLOVES, false],
	["potter", TIED, CLAY, APRON, CLAY, NONE, BARE],
	["brickmaker", BAND, MADDER, LONG_APRON, Color(0.58, 0.30, 0.22), NONE, BARE],
	["glassblower", BAND, INDIGO, LONG_APRON, Color(0.38, 0.52, 0.60), GLOVES, false],
	["smelter", HOOD, LEATHER, LONG_APRON, DARK_LEATHER, GLOVES, false],
	["smith", BAND, MADDER, LONG_APRON, LEATHER, SOOT, BARE],
	["armourer", IRON, Color(0.62, 0.65, 0.68), JERKIN, DARK_LEATHER, GLOVES, false],
	["jeweller", FLAT, INDIGO, JERKIN, INDIGO, BUTTONS, false],
	["joiner", FLAT, TAN, APRON, TAN, NONE, false],
	["weaver", CAP, INDIGO, SHAWL, Color(0.78, 0.66, 0.42), NONE, false],
	["dyer", TIED, INDIGO, LONG_APRON, WHITE, PATCHES, BARE],
	["tailor", FLAT, MADDER, JERKIN, Color(0.55, 0.50, 0.44), TAPE, false],
	["paper maker", FLAT, PITCH, SMOCK, Color(0.33, 0.31, 0.38), TAPE, false],
	["tanner", TIED, Color(0.52, 0.30, 0.16), LONG_APRON, Color(0.52, 0.30, 0.16), GLOVES, false],
	["cobbler", CAP, OCHRE, APRON, LEATHER, NONE, false],
	["chandler", PUFF, Color(0.90, 0.82, 0.58), APRON, Color(0.90, 0.82, 0.58), NONE, false],
	["miller", CAP, WHITE, SMOCK, WHITE, NONE, false],
	["baker", PUFF, WHITE, APRON, WHITE, NONE, BARE],
	["brewer", CAP, MOSS, LONG_APRON, Color(0.60, 0.54, 0.30), NONE, BARE],
]

# Who wears which: by the workplace's specialty, or else its base type.
const WORN_BY: Dictionary = {
	"farm": "farmer", "flax_farm": "farmer", "market_garden": "farmer", "orchard": "orchard keeper", "vineyard": "orchard keeper",
	"bee_garden": "beekeeper",
	"herder": "shepherd", "shearing_barn": "shepherd", "felt_yard": "shepherd", "dairy": "dairy hand", "ox_yard": "drover", "horse_yard": "drover",
	"woodcutter": "woodcutter", "logging_camp": "woodcutter", "charcoal_yard": "collier", "tar_works": "collier", "ash_house": "collier", "collier": "collier",
	"fisher": "fisher", "fish_smokehouse": "salter", "saltworks": "salter", "salting_house": "salter", "fish_oil_house": "salter", "game_smokehouse": "salter",
	"hunter": "hunter", "furriers_lodge": "furrier", "bowyer": "bowyer",
	"quarry": "quarrier", "block_quarry": "quarrier", "sand_pit": "quarrier", "grindstone_yard": "quarrier",
	"mine": "miner", "coal_mine": "miner", "iron_mine": "miner", "colliery": "miner", "copper_mine": "miner", "tin_mine": "miner", "salt_mine": "miner",
	"stoneworks": "mason", "stonecutter": "mason", "mason_yard": "mason", "paver_yard": "mason", "masons_lodge": "mason", "stonecutters_yard": "mason", "paviours_yard": "mason",
	"sculptor": "sculptor", "sculptors_studio": "sculptor", "carver": "sculptor", "woodcarver": "sculptor",
	"lime_kiln": "lime burner", "limeworks": "lime burner", "mortar_yard": "lime burner",
	"potter": "potter", "pottery_house": "potter", "fine_ware_kiln": "potter",
	"brickworks": "brickmaker", "tileworks": "brickmaker", "brickyard": "brickmaker", "tilery": "brickmaker", "glasshouse": "glassblower",
	"bloomery": "smelter", "ironworks": "smelter", "steelworks": "smelter", "bronze_foundry": "smelter",
	"toolmaker": "smith", "toolsmith": "smith", "nailer": "smith", "cutler": "smith", "coppersmith": "smith",
	"weaponsmith": "armourer", "armourer": "armourer", "leather_armourer": "armourer", "shield_maker": "armourer", "siege_yard": "armourer",
	"jeweller": "jeweller",
	"joiner": "joiner", "sawmill": "joiner", "cooperage": "joiner", "cabinetmaker": "joiner", "cartwright": "joiner", "boatyard": "joiner", "turners_shop": "joiner", "basketry": "joiner",
	"weaver": "weaver", "wool_weavers": "weaver", "linen_house": "weaver", "ropewalk": "weaver", "dyeworks": "dyer", "tailor": "tailor", "quilter": "tailor", "paper_house": "paper maker",
	"tannery": "tanner", "tanyard": "tanner", "cobbler": "cobbler", "saddler": "cobbler", "chandler": "chandler", "soapworks": "chandler",
	"miller": "miller", "grain_mill": "miller", "oil_press": "miller", "bakehouse": "baker", "brewhouse": "brewer",
}

static var numbers: Dictionary = {}

# The outfit's number in OUTFITS, by its name; 0, the villager's, when there is none.
static func get_outfit(called: String) -> int:
	if numbers.is_empty():
		for number: int in OUTFITS.size():
			numbers[OUTFITS[number][0]] = number
	return int(numbers.get(called, 0))

# What the family at this workplace wears.
static func get_trade(city: City, building: Building) -> int:
	var specialty: String = str(LineSpecialties.get_profile(city, building).get("specialty", ""))
	return get_outfit(str(WORN_BY.get(specialty, WORN_BY.get(BuildingTiers.get_base_type(building.type), ""))))

# --- Hats, where the two meet -----------------------------------------------------------------------------------

const SOFT: Array[int] = [CAP, FLAT, TIED, BAND, FELT]
const WOOLS: Array[Color] = [Color(0.56, 0.24, 0.20), Color(0.30, 0.36, 0.48), Color(0.45, 0.42, 0.30), Color(0.52, 0.40, 0.28)]
const PALM: Color = Color(0.80, 0.70, 0.42)

# The trade's hat as it is worn in that climate, or without a trade the hat of the place: [kind, colour].
static func get_hat(trade: int, clime: int, luck: int, winter: bool, in_skirt: bool) -> Array:
	var kind: int = OUTFITS[trade][1]
	var color: Color = OUTFITS[trade][2]
	if kind == HOOD:
		return [HOOD, color]
	if kind == NONE:
		color = WOOLS[(luck / 4) % 4]
		match clime:
			TEMPERATE:
				kind = NONE if in_skirt else [STRAW, NONE, FELT][luck % 3]
				if kind == STRAW:
					color = OCHRE
			COLD:
				kind = [FUR, NONE, CAP][luck % 3] if not in_skirt or luck % 3 == 0 else NONE
			WARM:
				kind = STRAW if luck % 3 != 1 and (not in_skirt or luck % 2 == 0) else NONE
				color = PALM
			STEPPE:
				kind = [POINT, FUR, POINT][luck % 3] if not in_skirt or luck % 3 == 1 else NONE
			DESERT:
				kind = WOUND if not in_skirt else NONE
			TROPICAL:
				kind = [CONE, NONE, BAND][luck % 3] if not in_skirt or luck % 3 == 0 else NONE
				color = PALM if kind == CONE else color
	match clime:
		TEMPERATE:
			if winter and (kind == STRAW or kind == BAND):
				kind = NONE
		COLD:
			if (winter and not kind in [CANDLE, IRON, NONE]) or kind in [CAP, FLAT, TIED, BROAD, FELT]:
				kind = FUR
		STEPPE:
			if kind in [CAP, FLAT, BROAD, FELT]:
				kind = POINT
			if kind == POINT:
				# Felt, hardly dyed.
				color = color.lerp(Color(0.72, 0.66, 0.56), 0.55)
		DESERT:
			if kind in SOFT or kind in [BROAD, OILED, PUFF, FUR]:
				kind = WOUND
		TROPICAL:
			if kind in [STRAW, BROAD, OILED]:
				kind = CONE
				color = color.lerp(PALM, 0.5)
			elif kind in [CAP, FLAT, FELT]:
				kind = TIED
			elif kind == FUR:
				kind = BAND
	return [kind, color]
