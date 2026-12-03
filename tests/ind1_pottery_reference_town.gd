extends RefCounted

# The reference town for IND1b's "off means unchanged" check (tests/ind1_pottery_validation.gd). It
# uses only what the game had before IND1b: a family-led town under the shared compact on open ground
# with a lake whose banks are clay, a brickworks on the clay worked by a family of the Deep Earth, a
# carver worked by a family of the Hearth (the callings the potter draws), a fisher's hut and a farm
# (food that spoils), a woodcutter, and a storehouse roof (the parts IND1b touches: the clay, the
# household goods, spoilage under roofs, the trades and their learning), played 240 days with no meta.
# REFERENCE_MD5 is its saved state from this file's make(), play() and fingerprint() on the sprint
# base before IND1b (6e54f99), generated there in a detached worktree.
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change) and say why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

const REFERENCE_MD5: String = "29b6fe3c15bf5cfd507448ed13746607"
const DAYS: int = 240
# Saved City fields IND1b added: not in the reference build's saves.
const ADDED_CITY_FIELDS: Array[String] = ["pottery"]

static func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 13
	return CultureValues.make_random_profile(rng, {CultureValues.CATEGORY_CALLING: [calling]})

# Open ground with woods in the east, a lake in the west with clay on its banks, and fertile rows.
static func land() -> Array:
	var map: Array = HuntingTest.open_map([Rect2i(46, 2, 14, 14)] as Array[Rect2i])
	for y in range(map.size()):
		for x in range((map[y] as Array).size()):
			var tile: Dictionary = map[y][x]
			tile["resource"] = "none"
			if x >= 4 and x < 10 and y >= 10 and y < 16:
				tile["type"] = "water"
				tile["water_kind"] = "lake"
			elif y >= 30 and y < 36 and x >= 20 and x < 32:
				tile["is_fertile"] = true
	LocalCityMapGenerator.new(64, 44).add_clay(map, Vector2(100, 200))
	return map

static func make() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.local_map = land()
	city.logistics.mark_layout_changed()
	city.influence.enabled = true
	city.resources["food"] = 1500
	city.resources["wood"] = 200
	city.resources["tools"] = 60
	TownCompact.set_preset(city, "shared")
	city.households[0].set_values(profile("deep_earth"))
	city.households[1].set_values(profile("hearth"))
	place(city, Building.BUILDING_BRICKWORKS, Vector2i(10, 10), city.households[0])
	place(city, Building.BUILDING_CARVER, Vector2i(30, 20), city.households[1])
	place(city, Building.BUILDING_FISHER, Vector2i(10, 14), city.households[2])
	place(city, Building.BUILDING_FARM, Vector2i(22, 31), city.households[3])
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(42, 6), city.households[4])
	place(city, Building.BUILDING_STOREHOUSE, Vector2i(26, 22), null)
	return city

static func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

static func play(city: City, days: int = DAYS) -> void:
	for day in range(1, days + 1):
		city.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()

# The town's saved state less IND1b's added fields.
static func strip(data: Dictionary) -> Dictionary:
	var stripped: Dictionary = data.duplicate(true)
	for key: String in ADDED_CITY_FIELDS:
		(stripped["fields"] as Dictionary).erase(key)
	return stripped

static func fingerprint(city: City) -> String:
	return var_to_str(strip(GameState.capture_city(city))).md5_text()
