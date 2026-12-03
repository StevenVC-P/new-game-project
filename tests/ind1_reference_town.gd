extends RefCounted

# The reference town for IND1a's "off means unchanged" check (tests/ind1_cloth_validation.gd). It
# uses only what the game had before IND1a, so the same script, run on the pre-IND1a build
# (42a3548; regenerated on 464f273 after FL2 changed when petitions open), gave REFERENCE_MD5: a family-led town under the shared compact, with wool in store, a
# grazing pen at work and a family of the Loom (the parts IND1a touches), played 240 days with no
# meta. Its saved state, less the fields IND1a added, must match field for field.
#
# A deliberate change to the default game changes this town too. Then regenerate the reference on
# the build before that change (or accept the change): run this file's play() and
# fingerprint() there and put the printed md5 in REFERENCE_MD5, saying why in the commit.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

const REFERENCE_MD5: String = "dd9a7e83573cc452e31271d7150e0284"
const DAYS: int = 240
# Saved fields IND1a added (City, Household): not in the reference build's saves.
# And POL1a's (FL3 and standing policies; with them left out the town is unchanged, checked on its build).
# And IND1b's pottery (meta "ind1_pottery": with it off it stays empty and the town is unchanged).
const ADDED_CITY_FIELDS: Array[String] = ["soft_need_carry", "soft_need_window", "soft_need_share", "cloth_made", "own_clothing_worn", "newcomers_waiting", "policies", "policy_unlocked", "policy_log", "founders_values", "policies_enabled", "pottery"]
# And URB1a's water fields (meta "urb1_water": with it off they stay 0 and the town is unchanged).
const ADDED_HOUSEHOLD_FIELDS: Array[String] = ["spun_cloth", "water_share", "water_short_days"]

static func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	return CultureValues.make_random_profile(rng, {CultureValues.CATEGORY_CALLING: [calling]})

static func make() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.influence.enabled = true
	city.resources["food"] = 3000
	city.resources["wood"] = 300
	city.resources["tools"] = 60
	city.resources["wool"] = 40
	TownCompact.set_preset(city, "shared")
	city.households[0].set_values(profile("soil"))
	city.households[1].set_values(profile("loom"))
	var pen: Building = Building.new(-1, "grazing_pen", Vector2i(30, 20), city.construction.get_size("grazing_pen"))
	city.add_building(pen, city.households[0])
	return city

static func play(city: City, days: int = DAYS) -> void:
	for day in range(1, days + 1):
		city.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()

# The town's saved state less IND1a's added fields.
static func strip(data: Dictionary) -> Dictionary:
	var stripped: Dictionary = data.duplicate(true)
	for key: String in ADDED_CITY_FIELDS:
		(stripped["fields"] as Dictionary).erase(key)
	for household: Dictionary in stripped["households"]:
		for key: String in ADDED_HOUSEHOLD_FIELDS:
			household.erase(key)
	return stripped

static func fingerprint(city: City) -> String:
	return var_to_str(strip(GameState.capture_city(city))).md5_text()
