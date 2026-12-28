extends RefCounted

# The reference town for FUEL1's "off means unchanged" check (tests/winter_wood_validation.gd). TOOLR's
# reference town starts on winter's last day, so its hearths barely burn; this one plays an autumn and a
# winter. It uses only what the game had before FUEL1: a family-led town under the shared compact with
# the release partly closed, large families, little wood, a woodcutter keeping its share, a toolmaker and a carver drawing
# on the community's wood and tools, two farms, played from autumn's first day for 180 days with no meta.
# REFERENCE_MD5 is its saved state from this file's make(), play() and fingerprint() on the sprint base
# before FUEL1 (6e54f99).
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change) and say why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SprintAddedFields = preload("res://tests/support/sprint_added_fields.gd")

# Re-pinned at 34462da + TOOL0b (one shared strip list, SprintAddedFields): the old pin a07d7eae2057fcdfd6c065289829842c passed at 34462da; stripping a superset of fields changes the hash, not the town.
# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
# Pinned anew 2026-12-27: saves no longer hold the removed wood plans and farming year; play is the same (checked apart).
const REFERENCE_MD5: String = "fd28c66ba605c0dcae36feb83adb71a7"
const DAYS: int = 180
# The day before autumn's first (the town's first tick is day 181 of the year).
const START_DAY: int = 180

static func make() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.construction.day = START_DAY
	city.influence.enabled = true
	city.resources["food"] = 12000
	# Large families: the hearths' winter need (about 650 wood) outruns the woodcutter's share.
	for household: Household in city.households:
		household.total_population = 12
	city.resources["wood"] = 40
	city.resources["tools"] = 24
	TownCompact.set_preset(city, "shared")
	city.release = 0.6
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	place(city, Building.BUILDING_FARM, Vector2i(28, 10), city.households[1])
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.households[2])
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), city.households[3])
	place(city, Building.BUILDING_CARVER, Vector2i(16, 16), city.households[4])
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

static func fingerprint(city: City) -> String:
	return var_to_str(SprintAddedFields.strip(GameState.capture_city(city))).md5_text()
