extends SceneTree

# POL1f slice S0: TownSocial.get_ways (fit, belonging, band) over CultureValues.get_fit
# (docs/sprint/briefs/POL1f_cohesion_friction.md, 2a). Exclusive groups, strength 0, values that
# migrated to personality, the small-town rule, the band edges, and that reading changes nothing a
# save holds.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_fit_and_clash()
	test_strength_zero_and_migrated_values()
	test_small_town_rule()
	test_bands_and_belonging()
	test_reading_changes_nothing()
	if failure_count > 0:
		push_error("POL1f fit validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("POL1f fit validation passed.")
	quit()

# Six households (five others each). The first five hold `town`; the last, `guest`, is read.
func town_of(town: Dictionary, guest: Dictionary) -> City:
	var city: City = ConstructionTest.make_city()
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		household.value_strengths = {}
		household.set_values((guest if index == city.households.size() - 1 else town).duplicate(true))
	return city

func profile(ethic: String, wealth: String, faith: String = "") -> Dictionary:
	var result: Dictionary = {CultureValues.CATEGORY_WORK_ETHIC: [ethic], CultureValues.CATEGORY_WEALTH: [wealth]}
	if faith != "":
		result[CultureValues.CATEGORY_FAITH] = [faith]
	return result

func test_fit_and_clash() -> void:
	var city: City = town_of(profile("perfectionist", "thrifty", "devout"), profile("perfectionist", "lavish", "worldly"))
	var ways: Dictionary = TownSocial.get_ways(city, city.households.back())
	_check(ways["shared"] == ["perfectionist"], "shares the town's perfectionism: %s" % str(ways["shared"]))
	# Exclusive groups: lavish opposes thrifty, worldly opposes devout.
	_check((ways["clashing"] as Array).has("lavish") and (ways["clashing"] as Array).has("worldly") and (ways["clashing"] as Array).size() == 2, "lavish and worldly clash: %s" % str(ways["clashing"]))
	_check(absf(float(ways["fit"]) - 1.0 / 3.0) < 0.0001, "fit is shared over held: %s" % str(ways["fit"]))
	# Belonging: (1/3 - 0.25) / 0.15 = 0.556, less 0.05 per clash = 0.456; of the town's ways.
	_check(absf(float(ways["belonging"]) - (((1.0 / 3.0 - SocialDecisions.FIT_PIVOT) / SocialDecisions.FIT_SPAN) - 2.0 * SocialDecisions.CLASH_STEP)) < 0.0001, "belonging follows the formula: %s" % str(ways["belonging"]))
	_check(ways["band"] == TownSocial.WAYS_OF_TOWN, "of the town's ways at the director's pivot: %s" % str(ways["band"]))
	# A three-way exclusive group.
	var lineage: City = town_of({CultureValues.CATEGORY_KIN: ["fathers_line"]}, {CultureValues.CATEGORY_KIN: ["mothers_line"]})
	var lineage_ways: Dictionary = TownSocial.get_ways(lineage, lineage.households.back())
	_check(lineage_ways["clashing"] == ["mothers_line"], "a lineage rule clashes with another of its three-way group: %s" % str(lineage_ways["clashing"]))

func test_strength_zero_and_migrated_values() -> void:
	var guest: Dictionary = profile("perfectionist", "lavish", "devout")
	var city: City = town_of(profile("perfectionist", "thrifty", "devout"), guest)
	var household: Household = city.households.back()
	var before: Dictionary = TownSocial.get_ways(city, household)
	_check((before["clashing"] as Array).has("lavish"), "lavish clashes while held")
	# A value at strength 0 is not held, so it neither counts nor clashes.
	household.value_strengths = {"lavish": 0}
	TownSocial.clear_ways_cache(city)
	var after: Dictionary = TownSocial.get_ways(city, household)
	_check(not (after["clashing"] as Array).has("lavish") and not (after["shared"] as Array).has("lavish"), "strength 0 is not held: %s" % str(after))
	_check(float(after["fit"]) > float(before["fit"]), "dropping the clashing value raises fit: %s -> %s" % [before["fit"], after["fit"]])
	# Migrated values (now temperament: daring/cautious, industrious/leisurely) are not read, so a
	# family's daring never shares with or clashes against a town's caution.
	var migrated: City = town_of({CultureValues.CATEGORY_WORK_ETHIC: ["industrious"], CultureValues.CATEGORY_WEALTH: ["thrifty"]}, {CultureValues.CATEGORY_WORK_ETHIC: ["leisurely"], CultureValues.CATEGORY_WEALTH: ["thrifty"]})
	var migrated_ways: Dictionary = TownSocial.get_ways(migrated, migrated.households.back())
	_check(not (migrated_ways["clashing"] as Array).has("leisurely") and not (migrated_ways["shared"] as Array).has("leisurely"), "a migrated value is left out: %s" % str(migrated_ways))
	_check(migrated_ways["shared"] == ["thrifty"] and absf(float(migrated_ways["fit"]) - 1.0) < 0.0001, "only thrifty is read, so fit is 1: %s" % str(migrated_ways["fit"]))

func test_small_town_rule() -> void:
	var city: City = town_of(profile("perfectionist", "thrifty"), profile("expedient", "lavish"))
	var stranger: Household = city.households.back()
	_check(TownSocial.get_ways(city, stranger)["band"] == TownSocial.WAYS_STRANGER, "with five others, a family at odds is a stranger: %s" % str(TownSocial.get_ways(city, stranger)))
	# Four others: no town's ways yet; belonging 0 whatever the fit.
	city.households.remove_at(0)
	TownSocial.clear_ways_cache(city)
	var small: Dictionary = TownSocial.get_ways(city, stranger)
	_check(float(small["belonging"]) == 0.0 and small["band"] == TownSocial.WAYS_BETWEEN, "below five others belonging is 0: %s" % str(small))
	_check(not (small["clashing"] as Array).is_empty(), "the fit itself is still read (clashes listed) for the card: %s" % str(small["clashing"]))

func test_bands_and_belonging() -> void:
	# A native of the town's ways: everything shared.
	var city: City = town_of(profile("perfectionist", "thrifty", "devout"), profile("perfectionist", "thrifty", "devout"))
	var native: Dictionary = TownSocial.get_ways(city, city.households.back())
	_check(float(native["fit"]) == 1.0 and float(native["belonging"]) == 1.0 and native["band"] == TownSocial.WAYS_OF_TOWN, "of the town's ways: %s" % str(native))
	# A stranger: nothing shared.
	var odd: City = town_of(profile("perfectionist", "thrifty", "devout"), profile("expedient", "lavish", "worldly"))
	var stranger: Dictionary = TownSocial.get_ways(odd, odd.households.back())
	_check(float(stranger["fit"]) == 0.0 and float(stranger["belonging"]) == -1.0 and stranger["band"] == TownSocial.WAYS_STRANGER, "a stranger here (clamped to -1): %s" % str(stranger))

func test_reading_changes_nothing() -> void:
	var city: City = town_of(profile("perfectionist", "thrifty", "devout"), profile("expedient", "lavish", "worldly"))
	var before: String = JSON.stringify(GameState.capture_city(city))
	for household: Household in city.households:
		TownSocial.get_ways(city, household)
	_check(JSON.stringify(GameState.capture_city(city)) == before, "reading every family's ways leaves the saved town identical")
	var again: Dictionary = TownSocial.get_ways(city, city.households.back())
	_check(again == TownSocial.get_ways(city, city.households.back()), "the reading is repeatable")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAILED: " + message)
