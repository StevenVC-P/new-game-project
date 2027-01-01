extends RefCounted

# The reference town for C3a's "off means unchanged" check (tests/iron_line_validation.gd). It uses
# only what the game had before C3a: a family-led town under the shared compact (so the market day
# runs) on open ground with woods in the north-east, an iron outcrop on rough ground beside them, a road
# from the heart to the map's edge (so traders come in summer and autumn), a toolmaker worked by a
# family of the Forge Bench with iron lying in the store, a family of the Deep Earth with no work yet
# (the smelter's calling), a farm, a woodcutter, and two families free to choose (the parts C3a
# touches: iron tiles, the toolmaker's day, the traders' goods, the market's wants, the trades families
# weigh), played 240 days with no meta and today's sprint defaults. REFERENCE_MD5 is its saved state
# from this file's make(), play() and fingerprint() on the build before C3a (612f730), generated there
# in a detached worktree.
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change) and say why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SprintAddedFields = preload("res://tests/support/sprint_added_fields.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
# And again the same day: shared water, woods and pasture are settled before anyone works, so the screen can't be first to ask.
# Pinned anew 2026-12-27: saves no longer hold the removed wood plans and farming year; play is the same (checked apart).
const REFERENCE_MD5: String = "6ec9a9d90fb6a715eb3034784b35d06d"
const DAYS: int = 240
const IRON_RECT: Rect2i = Rect2i(40, 4, 5, 6)
const WOODS_RECT: Rect2i = Rect2i(46, 2, 14, 14)
const ROAD_ROW: int = 24

static func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 17
	return CultureValues.make_random_profile(rng, {CultureValues.CATEGORY_CALLING: [calling]})

# Open ground, woods in the north-east with an iron outcrop on rough ground west of them, fertile rows
# in the south, and a road along ROAD_ROW from the heart to the east edge.
static func land() -> Array:
	var map: Array = HuntingTest.open_map([WOODS_RECT] as Array[Rect2i])
	for y in range(map.size()):
		for x in range((map[y] as Array).size()):
			var tile: Dictionary = map[y][x]
			tile["resource"] = "none"
			if IRON_RECT.has_point(Vector2i(x, y)):
				tile["type"] = "rough"
				tile["resource"] = "iron"
			elif y >= 30 and y < 36 and x >= 20 and x < 32:
				tile["is_fertile"] = true
			if y == ROAD_ROW and x >= 24:
				tile["has_road"] = true
	return map

static func make() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build knew no kinds of wood and stone.
	city.set_meta(SprintDefaults.get_off_meta(LocalMaterials.SWITCH), true)
	city.local_map = land()
	city.logistics.mark_layout_changed()
	city.influence.enabled = true
	city.resources["food"] = 1500
	city.resources["wood"] = 300
	city.resources["tools"] = 60
	city.resources["iron"] = 40
	TownCompact.set_preset(city, "shared")
	city.households[0].set_values(profile("deep_earth"))
	city.households[1].set_values(profile("forge_bench"))
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(30, 16), city.households[1])
	place(city, Building.BUILDING_FARM, Vector2i(22, 31), city.households[2])
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(40, 12), city.households[3])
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

# The town's saved state less the sprint experiments' added fields (C3a's among them).
static func fingerprint(city: City) -> String:
	city.logistics.ensure_ready()
	return var_to_str(SprintAddedFields.strip(GameState.capture_city(city))).md5_text()
