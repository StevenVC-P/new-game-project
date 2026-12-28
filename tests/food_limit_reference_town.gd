extends RefCounted

# The reference town for FOOD2's "off means unchanged" check (tests/food_limit_validation.gd). It
# uses only what the game had before FOOD2: a family-led town under the shared compact, little food
# in store, a field half on land that isn't farmland and a snare line far from any woods (the parts
# FOOD2's four metas touch: arrivals, a holding's land, a field's fertile share), played 240 days with
# no meta. REFERENCE_MD5 is its saved state from this file's make(), play() and fingerprint() on the
# sprint base before FOOD2 (e8c9838).
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change) and say why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SprintAddedFields = preload("res://tests/support/sprint_added_fields.gd")

# Re-pinned at 34462da + TOOL0b (one shared strip list, SprintAddedFields): the old pin 1dc5b0e5ff4f8d958ced4b1bd210fe3d passed at 34462da; stripping a superset of fields changes the hash, not the town.
# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
# And again the same day: shared water, woods and pasture are settled before anyone works, so the screen can't be first to ask.
# Pinned anew 2026-12-27: saves no longer hold the removed wood plans and farming year; play is the same (checked apart).
const REFERENCE_MD5: String = "a146d841268732f53e993b53bb38681c"
const DAYS: int = 240

static func make() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.influence.enabled = true
	city.resources["food"] = 400
	city.resources["wood"] = 300
	city.resources["tools"] = 60
	TownCompact.set_preset(city, "shared")
	# Rows 8 and 9 of the test map are farmland, row 10 isn't: six fertile tiles of nine.
	city.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(28, 8), city.construction.get_size(Building.BUILDING_FARM)), city.households[0])
	city.add_building(Building.new(-1, "snare_line", Vector2i(30, 24), city.construction.get_size("snare_line")), city.households[1])
	return city

static func play(city: City, days: int = DAYS) -> void:
	for day in range(1, days + 1):
		city.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()

static func fingerprint(city: City) -> String:
	return var_to_str(SprintAddedFields.strip(GameState.capture_city(city))).md5_text()
