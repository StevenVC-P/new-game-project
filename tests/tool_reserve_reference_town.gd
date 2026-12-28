extends RefCounted

# The reference town for TOOLR's "off means unchanged" check (tests/tool_reserve_validation.gd). It
# uses only what the game had before TOOLR: a family-led town under the shared compact with every
# sink of tools the reserve could touch (two farms' and a woodcutter's upkeep, a toolmaker, a carver
# using a tool an item, and a building site the player asked for that needs tools), few tools and
# little wood, played 240 days with no meta. REFERENCE_MD5 is its saved state from this file's make(),
# play() and fingerprint() on the sprint base before TOOLR (1d18b8f).
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change) and say why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SprintAddedFields = preload("res://tests/support/sprint_added_fields.gd")

# Re-pinned at 34462da + TOOL0b (one shared strip list, SprintAddedFields): the old pin 0d33334da5a92727aa0da61f577c50f6 passed at 34462da; stripping a superset of fields changes the hash, not the town.
# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
# Pinned anew 2026-12-27: saves no longer hold the removed wood plans and farming year; play is the same (checked apart).
const REFERENCE_MD5: String = "1dfb7b1dd305cf764c8381716b70653c"
const DAYS: int = 240

# with_carver false leaves the carver out: a town where the reserve meets no craft (its "inert" case).
static func make(with_carver: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.influence.enabled = true
	city.resources["food"] = 3000
	city.resources["wood"] = 80
	city.resources["tools"] = 24
	TownCompact.set_preset(city, "shared")
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	place(city, Building.BUILDING_FARM, Vector2i(28, 10), city.households[1])
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.households[2])
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), city.households[3])
	if with_carver:
		place(city, Building.BUILDING_CARVER, Vector2i(16, 16), city.households[4])
	city.construction.request_building(Building.BUILDING_WEAVER, Vector2i(36, 20))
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
