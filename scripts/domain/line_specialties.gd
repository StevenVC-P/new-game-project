class_name LineSpecialties
extends RefCounted

# What a workshop can become (owner, 2026-12-22: "upgrades become specializations"; ProductLines,
# docs/PRODUCTION_LINES_AS_BUILT.md). The baseline workshop makes a little of everything in its family
# of goods; its next upgrade turns it into one of these, a building of its own name and look. A
# specialised building makes its own goods, some of which nothing else can, faster than a workshop
# (EconomyBalance.LINE_SPECIALTY_BONUS). It gives up the family's other workshop goods, all but
# what it works its own from and what anyone makes by hand. So towns need several, or each other.
#
# Families choose by what the town lacks, what they already make well, their values and how many
# here do the same (choose). The choice is saved in City.product_lines ("works", by building).

const BY_TRADE: Dictionary = {
	"farm": {
		"orchard": {"name": "Orchard", "goods": ["fruit", "cider"], "values": ["soil", "rooted"], "look": {"drawing": "field", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"flax_farm": {"name": "Flax Farm", "goods": ["flax"], "values": ["loom", "industrious"], "look": {"drawing": "field", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"bee_garden": {"name": "Bee Garden", "goods": ["honey"], "values": ["hearth", "devout"], "look": {"drawing": "field", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"market_garden": {"name": "Market Garden", "goods": ["pickles"], "values": ["soil", "thrifty"], "look": {"drawing": "field", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"vineyard": {"name": "Vineyard", "goods": ["wine"], "values": ["festive", "lavish"], "look": {"drawing": "field", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"herder": {
		"dairy": {"name": "Dairy", "goods": ["cheese", "butter"], "values": ["hearth", "steady"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"shearing_barn": {"name": "Shearing Barn", "goods": ["wool", "fine_wool"], "values": ["loom", "perfectionist"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"felt_yard": {"name": "Felt Yard", "goods": ["felt"], "values": ["wanderlust", "communal_labor"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"ox_yard": {"name": "Ox Yard", "goods": ["oxen"], "values": ["soil", "road"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"horse_yard": {"name": "Horse Yard", "goods": ["horses"], "values": ["road", "shield"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"woodcutter": {
		"logging_camp": {"name": "Logging Camp", "goods": ["wood", "logs"], "values": ["forest", "industrious"], "look": {"drawing": "woodshed", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"charcoal_yard": {"name": "Charcoal Yard", "goods": ["charcoal"], "values": ["forge_bench", "solitary"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"tar_works": {"name": "Tar Works", "goods": ["pitch", "resin"], "values": ["water", "forest"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"ash_house": {"name": "Ash House", "goods": ["potash"], "values": ["thrifty", "hearth"], "look": {"drawing": "woodshed", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"fisher": {
		"fish_smokehouse": {"name": "Fish Smokehouse", "goods": ["preserves"], "values": ["water", "steady"], "look": {"drawing": "lodge", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"saltworks": {"name": "Saltworks", "goods": ["salt"], "values": ["water", "coin_minded"], "look": {"drawing": "fisher", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"salting_house": {"name": "Salting House", "goods": ["salted_fish"], "values": ["coin_minded", "industrious"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"fish_oil_house": {"name": "Fish Oil House", "goods": ["lamp_oil"], "values": ["thrifty", "water"], "look": {"drawing": "fisher", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"hunter": {
		"furriers_lodge": {"name": "Furrier's Lodge", "goods": ["fur_coats"], "values": ["forest", "lavish"], "look": {"drawing": "lodge", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"game_smokehouse": {"name": "Game Smokehouse", "goods": ["preserves"], "values": ["forest", "hearth"], "look": {"drawing": "lodge", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"bowyer": {"name": "Bowyer", "goods": ["bows", "arrows", "crossbows"], "values": ["shield", "forest"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"quarry": {
		"block_quarry": {"name": "Block Quarry", "goods": ["stone_blocks"], "values": ["stone", "monument_makers"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"sand_pit": {"name": "Sand Pit", "goods": ["sand"], "values": ["curious", "stone"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"grindstone_yard": {"name": "Grindstone Yard", "goods": ["grindstones"], "values": ["stone", "forge_bench"], "look": {"drawing": "stone_shed", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"mine": {
		"iron_mine": {"name": "Deep Iron Mine", "goods": ["ore"], "values": ["deep_earth", "industrious"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"colliery": {"name": "Colliery", "goods": ["coal"], "values": ["deep_earth", "communal_labor"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"copper_mine": {"name": "Copper Mine", "goods": ["copper"], "values": ["deep_earth", "curious"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"tin_mine": {"name": "Tin Mine", "goods": ["tin"], "values": ["deep_earth", "coin_minded"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_STONE}},
		"salt_mine": {"name": "Salt Mine", "goods": ["salt"], "values": ["deep_earth", "thrifty"], "look": {"drawing": "quarry", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"joiner": {
		"sawmill": {"name": "Sawmill", "goods": ["planks", "beams"], "values": ["forest", "industrious"], "look": {"drawing": "woodshed", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"cooperage": {"name": "Cooperage", "goods": ["casks", "buckets"], "values": ["forge_bench", "steady"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"cabinetmaker": {"name": "Cabinetmaker", "goods": ["furniture", "lacquerware"], "values": ["perfectionist", "hearth_proud"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"cartwright": {"name": "Cart and Plough Yard", "goods": ["carts", "ploughs"], "values": ["road", "soil"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"boatyard": {"name": "Boatyard", "goods": ["boats"], "values": ["water", "daring"], "look": {"drawing": "fisher", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"turners_shop": {"name": "Turner's Shop", "goods": ["treenware"], "values": ["simple_living", "hands_on"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"woodcarver": {"name": "Woodcarver", "goods": ["carved_goods"], "values": ["muse", "devout"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_TIMBER}},
		"shield_maker": {"name": "Shield Maker", "goods": ["shields"], "values": ["shield", "hands_on"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"siege_yard": {"name": "Siege Yard", "goods": ["ballistas", "catapults", "rams"], "values": ["martial", "curious"], "look": {"drawing": "woodshed", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"basketry": {"name": "Basketry", "goods": ["baskets", "mats"], "values": ["hearth", "self_reliant"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"stoneworks": {
		"masons_lodge": {"name": "Mason's Lodge", "goods": ["masonry", "mortar"], "values": ["stone", "monument_makers"], "look": {"drawing": "mason_yard", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"stonecutters_yard": {"name": "Stonecutter's Yard", "goods": ["cut_stone", "millstones"], "values": ["stone", "steady"], "look": {"drawing": "stone_shed", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"paviours_yard": {"name": "Paviour's Yard", "goods": ["paving_stones"], "values": ["road", "town_loving"], "look": {"drawing": "paver_yard", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"sculptors_studio": {"name": "Sculptor's Studio", "goods": ["statues"], "values": ["muse", "proud"], "look": {"drawing": "sculptor", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"potter": {
		"pottery_house": {"name": "Pottery", "goods": ["pottery", "glazed_ware"], "values": ["forge_bench", "hearth"], "look": {"drawing": "brick_clamp", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"brickyard": {"name": "Brickyard", "goods": ["bricks"], "values": ["stone", "town_loving"], "look": {"drawing": "brick_clamp", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"tilery": {"name": "Tilery", "goods": ["tiles"], "values": ["stone", "steady"], "look": {"drawing": "tileworks", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"lime_kiln": {"name": "Lime Kiln", "goods": ["lime"], "values": ["stone", "industrious"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"glasshouse": {"name": "Glasshouse", "goods": ["glass"], "values": ["curious", "lavish"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"fine_ware_kiln": {"name": "Fine Ware Kiln", "goods": ["fine_ware"], "values": ["perfectionist", "muse"], "look": {"drawing": "brick_clamp", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"bloomery": {
		"ironworks": {"name": "Ironworks", "goods": ["iron"], "values": ["forge_bench", "industrious"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"steelworks": {"name": "Steelworks", "goods": ["steel"], "values": ["perfectionist", "forge_bench"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"bronze_foundry": {"name": "Bronze Foundry", "goods": ["bronze"], "values": ["cosmopolitan", "road"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"toolmaker": {
		"toolsmith": {"name": "Toolsmith", "goods": ["tools", "iron_tools", "bronze_tools"], "values": ["forge_bench", "industrious"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"weaponsmith": {"name": "Weaponsmith", "goods": ["weapons", "spears"], "values": ["martial", "forge_bench"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"armourer": {"name": "Armourer", "goods": ["helmets", "mail", "plate_armour"], "values": ["shield", "perfectionist"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"coppersmith": {"name": "Coppersmith", "goods": ["metalware"], "values": ["hearth_proud", "forge_bench"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"nailer": {"name": "Nailer", "goods": ["nails"], "values": ["steady", "expedient"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"cutler": {"name": "Cutler", "goods": ["cutlery"], "values": ["perfectionist", "hearth_proud"], "look": {"drawing": "forge", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
		"jeweller": {"name": "Jeweller", "goods": ["jewellery"], "values": ["lavish", "muse"], "look": {"drawing": "sculptor", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"weaver": {
		"wool_weavers": {"name": "Wool Weavers", "goods": ["clothing", "blankets"], "values": ["loom", "steady"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"linen_house": {"name": "Linen House", "goods": ["linen", "sailcloth"], "values": ["loom", "water"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"ropewalk": {"name": "Ropewalk", "goods": ["rope", "nets"], "values": ["water", "industrious"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_TIMBER}},
		"dyeworks": {"name": "Dyeworks", "goods": ["fine_cloth"], "values": ["muse", "lavish"], "look": {"drawing": "tileworks", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"tailor": {"name": "Tailor", "goods": ["tailored_clothes"], "values": ["perfectionist", "town_loving"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"quilter": {"name": "Quilter", "goods": ["padded_armour"], "values": ["loom", "shield"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_TIMBER}},
		"paper_house": {"name": "Paper and Book House", "goods": ["paper", "books"], "values": ["word", "lettered"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
	},
	"tannery": {
		"tanyard": {"name": "Tanyard", "goods": ["leather"], "values": ["forest", "industrious"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_TIMBER, "wall": BuildingVisuals.WALL_STONE}},
		"cobbler": {"name": "Cobbler", "goods": ["shoes"], "values": ["road", "steady"], "look": {"drawing": "carver", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"saddler": {"name": "Saddler", "goods": ["harness"], "values": ["road", "soil"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"leather_armourer": {"name": "Leather Armourer", "goods": ["leather_armour"], "values": ["shield", "forest"], "look": {"drawing": "fold", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"chandler": {"name": "Chandler", "goods": ["candles"], "values": ["hearth", "devout"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_STONE}},
		"soapworks": {"name": "Soapworks", "goods": ["soap"], "values": ["town_loving", "hearth_proud"], "look": {"drawing": "lime_kiln", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
	},
	"miller": {
		"grain_mill": {"name": "Grain Mill", "goods": ["flour"], "values": ["soil", "industrious"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_SLATE, "wall": BuildingVisuals.WALL_STONE}},
		"bakehouse": {"name": "Bakehouse", "goods": ["bread", "honey_cakes"], "values": ["hearth", "sharing"], "look": {"drawing": "brick_clamp", "roof": BuildingVisuals.ROOF_THATCH, "wall": BuildingVisuals.WALL_TIMBER}},
		"brewhouse": {"name": "Brewhouse", "goods": ["ale"], "values": ["festive", "muse"], "look": {"drawing": "storehouse", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_TIMBER}},
		"oil_press": {"name": "Oil Press", "goods": ["lamp_oil"], "values": ["thrifty", "curious"], "look": {"drawing": "stone_shed", "roof": BuildingVisuals.ROOF_TILE, "wall": BuildingVisuals.WALL_STONE}},
	},
}

static var _reach: Dictionary = {}

static func get_all(base_type: String) -> Dictionary:
	return BY_TRADE.get(EconomyBalance.LINE_STANDS_FOR.get(base_type, base_type), {})

static func get_entry(base_type: String, specialty: String) -> Dictionary:
	return get_all(base_type).get(specialty, {})

# Every good a specialised building may make at its level: its own, and what its own are worked from
# that its trade can make.
static func get_goods(base_type: String, specialty: String) -> Array[String]:
	# Trades that borrow another's lines share its entry, so all are filled before towns live side by side (DayRunner.fill_tables).
	base_type = str(EconomyBalance.LINE_STANDS_FOR.get(base_type, base_type))
	var key: String = base_type + ":" + specialty
	if not _reach.has(key):
		var goods: Array[String] = []
		goods.assign(get_entry(base_type, specialty).get("goods", []))
		var index: int = 0
		while index < goods.size():
			for recipe: Dictionary in ProductLines.get_recipes(base_type):
				if recipe["good"] != goods[index]:
					continue
				for input: String in recipe["inputs"]:
					if not goods.has(input) and ProductLines.get_recipes(base_type).any(func(r: Dictionary) -> bool: return r["good"] == input):
						goods.append(input)
			index += 1
		_reach[key] = goods
	return _reach[key]

# The goods of a specialty the town wants more of and this workplace could make.
static func get_wanted(city: City, building: Building, specialty: String) -> Array[String]:
	var base: String = BuildingTiers.get_base_type(building.type)
	var wanted: Array[String] = []
	for good: String in get_entry(base, specialty)["goods"]:
		if good == ProductLines.get_own_good(base):
			if ProductLines.get_good_fill(city, good) < 1.0:
				wanted.append(good)
			continue
		for recipe: Dictionary in ProductLines.get_recipes(base):
			if recipe["good"] == good and ProductLines.get_fill(city, recipe) < 1.0 and ProductLines.is_in_reach(city, building, recipe) and has_inputs(city, base, recipe):
				wanted.append(good)
				break
	return wanted

# An input is held, made here, or something the building makes for itself.
static func has_inputs(city: City, base: String, recipe: Dictionary) -> bool:
	return (recipe["inputs"] as Dictionary).keys().all(func(good: String) -> bool: return ProductLines.get_stock(city, good) >= int(recipe["inputs"][good]) or ProductLines.is_made_here(city, good) or ProductLines.get_recipes(base).any(func(r: Dictionary) -> bool: return r["good"] == good))

static func count(city: City, specialty: String) -> int:
	return (city.product_lines.get(ProductLines.WORKS, {}) as Dictionary).values().count(specialty) + (city.product_lines.get(ProductLines.PLANNED, {}) as Dictionary).values().count(specialty)

# What a family would make of its workshop: {"specialty", "score", "terms", "goods"}; empty when
# nothing it could become is wanted here.
static func choose(city: City, household: Household, building: Building) -> Dictionary:
	var base: String = BuildingTiers.get_base_type(building.type)
	var best: Dictionary = {}
	for specialty: String in get_all(base):
		var entry: Dictionary = get_entry(base, specialty)
		var wanted: Array[String] = get_wanted(city, building, specialty)
		if wanted.is_empty():
			continue
		var needs: Array = LineNeeds.get_options(base, specialty)
		if LineNeeds.is_locked(city, needs):
			LineNeeds.note_waiting(city, needs)
			continue
		var terms: Array = []
		var lack: float = 0.0
		var craft: float = 0.0
		for good: String in entry["goods"]:
			lack = maxf(lack, 1.0 - ProductLines.get_good_fill(city, good)) if wanted.has(good) else lack
			craft = maxf(craft, ProductLines.get_craft(city, household.id, good))
		FamilyInitiative.add(terms, EconomyBalance.LINE_SPECIALTY_LACK_WEIGHT * lack, "the town lacks " + ProductLines.name_good(wanted[0]))
		# A carpenter called to the trade by the town's order must still turn to the good it is for (TownOrders).
		TownOrders.add_specialty_term(city, entry["goods"], terms)
		if craft > 0.0:
			FamilyInitiative.add(terms, EconomyBalance.LINE_SPECIALTY_CRAFT_WEIGHT * craft, "it already makes them well")
		var values: int = 0
		for value: String in entry["values"]:
			values += HouseholdCharacter.get_strength(household, value)
		if values > 0:
			FamilyInitiative.add(terms, EconomyBalance.LINE_SPECIALTY_VALUE_WEIGHT * float(values), "it suits the family's ways")
		var others: int = count(city, specialty)
		if others > 0:
			FamilyInitiative.add(terms, -EconomyBalance.LINE_SPECIALTY_OTHERS_WEIGHT * float(others), "others here already do it")
		var score: float = FamilyInitiative.sum(terms) + FamilyInitiative.get_noise(city, household, "specialty_" + specialty)
		if best.is_empty() or score > float(best["score"]):
			best = {"specialty": specialty, "score": score, "terms": terms, "goods": wanted}
	return best

static func get_title(base_type: String, specialty: String) -> String:
	return str(get_entry(base_type, specialty).get("name", BuildingTiers.get_display_name(base_type)))

# A workplace's name in its town: its specialty's, else its type's.
static func get_building_name(city: City, building: Building) -> String:
	return get_title(BuildingTiers.get_base_type(building.type), ProductLines.get_specialty(city, building)) if ProductLines.get_specialty(city, building) != "" else BuildingTiers.get_display_name(building.type)

static func get_profile(city: City, building: Building) -> Dictionary:
	var profile: Dictionary = BuildingVisuals.get_profile(building.type)
	var specialty: String = ProductLines.get_specialty(city, building)
	if specialty != "":
		profile.merge(get_entry(BuildingTiers.get_base_type(building.type), specialty)["look"], true)
	return profile
