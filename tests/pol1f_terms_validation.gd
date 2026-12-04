extends SceneTree

# POL1f slice S1: the cohesion and friction terms (docs/sprint/briefs/POL1f_cohesion_friction.md,
# section 2b) behind the city meta pol1f_cohesion. A town of four natives and two strangers: each
# term's sign, size and reason; the culture scaling; the small-town rule; off adds nothing; and a
# save and load mid-run with the meta on decides the same days.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_adds_nothing()
	test_help_terms()
	test_share_raise_amends_terms()
	test_heed_term()
	test_culture_scaling()
	test_small_town_rule()
	test_convictions_only_and_migrated_values()
	test_read_meta_changes_nothing()
	test_ways_cache()
	test_save_load_determinism()
	if failure_count > 0:
		push_error("POL1f terms validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("POL1f terms validation passed.")
	quit()

# Households 0-3 hold the town's ways (fathers' line, devout); 4 and 5 are strangers whose lineage
# rule is each of the other two of the three-way group, so they clash with the town and each other.
func town(meta_on: bool, community_a: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.social.set_enabled(true)
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		for axis: String in HouseholdCharacter.AXES:
			household.personality[axis] = 0
		household.value_strengths = {}
		household.ties.clear()
		household.memories.clear()
		var profile: Dictionary = {CultureValues.CATEGORY_KIN: ["fathers_line"], CultureValues.CATEGORY_FAITH: ["devout"]}
		if index == 4:
			profile = {CultureValues.CATEGORY_KIN: ["mothers_line"], CultureValues.CATEGORY_FAITH: ["worldly"]}
			if not community_a.is_empty():
				profile[CultureValues.CATEGORY_COMMUNITY] = [community_a[0]]
		elif index == 5:
			profile = {CultureValues.CATEGORY_KIN: ["strongest_line"], CultureValues.CATEGORY_FAITH: ["festive"]}
		household.set_values(profile)
		# Convictions: strength 2 on every value the family holds.
		for value_id: String in HouseholdCharacter.get_held_values(household):
			household.value_strengths[value_id] = 2
		if index == 4 and not community_a.is_empty():
			household.value_strengths[str(community_a[0])] = 1
	if meta_on:
		city.set_meta("pol1f_cohesion", true)
	TownSocial.clear_ways_cache(city)
	return city

func project_for(city: City, household: Household, origin: Vector2i) -> ConstructionProject:
	return city.construction.request_building("house", origin, ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id)

func reason_of(desire: Dictionary, fragment: String) -> Dictionary:
	for term: Dictionary in desire["terms"]:
		if str(term["reason"]).contains(fragment):
			return term
	return {}

func ways_terms(desire: Dictionary) -> Array:
	var found: Array = []
	for term: Dictionary in desire["terms"]:
		var reason: String = str(term["reason"])
		if reason.contains("same ways") or reason.contains("unlike its own") or reason.contains("ways clash") or reason.contains("town is its own"):
			found.append(term)
	return found

func test_off_adds_nothing() -> void:
	var city: City = town(false)
	var owner: Household = city.households[1]
	var project: ConstructionProject = project_for(city, owner, Vector2i(30, 20))
	var off: Dictionary = SocialDecisions.get_help_desire(city, city.households[0], project, owner)
	_check(ways_terms(off).is_empty(), "meta off: no ways term in help: %s" % str(off["terms"]))
	var on_city: City = town(true)
	var on_project: ConstructionProject = project_for(on_city, on_city.households[1], Vector2i(30, 20))
	var on: Dictionary = SocialDecisions.get_help_desire(on_city, on_city.households[0], on_project, on_city.households[1])
	var extra: float = 0.0
	for term: Dictionary in ways_terms(on):
		extra += float(term["weight"])
	_check(absf(float(on["score"]) - float(off["score"]) - extra) < 0.0001, "meta on differs from off by exactly the ways terms: %.3f vs %.3f + %.3f" % [float(on["score"]), float(off["score"]), extra])
	for decision: Dictionary in [SocialDecisions.get_share_desire(city, city.households[4], city.households[5]), SocialDecisions.get_raise_desire(city, city.households[4], city.households[5], 0.2), SocialDecisions.get_amends_desire(city, city.households[4], city.households[5])]:
		_check(ways_terms(decision).is_empty(), "meta off: no ways term: %s" % str(decision["terms"]))
	_check(float(FamilyInitiative.get_receptiveness(city.households[0], city)["factor"]) == float(FamilyInitiative.get_receptiveness(city.households[4], city)["factor"]), "meta off: heed does not read ways")

func test_help_terms() -> void:
	var city: City = town(true)
	var native: Household = city.households[0]
	var other_native: Household = city.households[1]
	var stranger_a: Household = city.households[4]
	var stranger_b: Household = city.households[5]
	_check(float(TownSocial.get_ways(city, native)["belonging"]) == 1.0 and float(TownSocial.get_ways(city, stranger_a)["belonging"]) == -1.0, "setup: natives of the town's ways, strangers apart")
	var between_natives: Dictionary = SocialDecisions.get_help_desire(city, native, project_for(city, other_native, Vector2i(30, 20)), other_native)
	var shared: Dictionary = reason_of(between_natives, "they hold to the same ways")
	_check(not shared.is_empty() and absf(float(shared["weight"]) - SocialDecisions.HELP_WAYS_WEIGHT) < 0.0001, "natives help natives: +0.5, they hold to the same ways: %s" % str(between_natives["terms"]))
	_check(reason_of(between_natives, "ways clash").is_empty(), "no clash between natives")
	var strangers: Dictionary = SocialDecisions.get_help_desire(city, stranger_a, project_for(city, stranger_b, Vector2i(34, 20)), stranger_b)
	var strange: Dictionary = reason_of(strangers, "unlike its own")
	_check(not strange.is_empty() and absf(float(strange["weight"]) + SocialDecisions.HELP_WAYS_WEIGHT) < 0.0001, "strangers help strangers less: -0.5, their ways are unlike its own: %s" % str(strangers["terms"]))
	var clash: Dictionary = reason_of(strangers, "ways clash")
	_check(not clash.is_empty() and float(clash["weight"]) < 0.0 and absf(float(clash["weight"]) + SocialDecisions.HELP_CLASH_STEP) < 0.0001, "one clashing conviction pair costs 0.1 and is named: %s" % str(clash))
	_check(str(clash.get("reason", "")).contains("Mother") or str(clash.get("reason", "")).contains("Strongest"), "the clash names the values: %s" % str(clash))
	# A native toward a stranger: unlike ways (likeness 0 is below the pivot), and two clashing convictions (cap 0.2).
	var across: Dictionary = SocialDecisions.get_help_desire(city, native, project_for(city, stranger_a, Vector2i(38, 20)), stranger_a)
	_check(absf(float(reason_of(across, "unlike its own").get("weight", 0.0)) + SocialDecisions.HELP_WAYS_WEIGHT) < 0.0001, "their ways are unlike the native's own: -0.5: %s" % str(across["terms"]))
	_check(absf(float(reason_of(across, "ways clash").get("weight", 0.0)) + SocialDecisions.HELP_CLASH_CAP) < 0.0001, "two clashing convictions (Fathers/Mothers, Devout/Worldly) reach the cap -0.2: %s" % str(across["terms"]))
	# A communal project: the town is its own, or not.
	var communal_project: ConstructionProject = city.construction.request_building("farm", Vector2i(28, 4))
	var own: Dictionary = SocialDecisions.get_help_desire(city, native, communal_project, null)
	var theirs: Dictionary = SocialDecisions.get_help_desire(city, stranger_a, communal_project, null)
	_check(absf(float(reason_of(own, "feels the town is its own").get("weight", 0.0)) - 0.25) < 0.0001, "a native feels the town is its own: +0.25: %s" % str(own["terms"]))
	_check(absf(float(reason_of(theirs, "does not feel the town is its own").get("weight", 0.0)) + 0.25) < 0.0001, "a stranger does not: -0.25: %s" % str(theirs["terms"]))

func test_share_raise_amends_terms() -> void:
	var city: City = town(true)
	var native: Household = city.households[0]
	var other_native: Household = city.households[1]
	var a: Household = city.households[4]
	var b: Household = city.households[5]
	var share_native: Dictionary = SocialDecisions.get_share_desire(city, native, other_native)
	_check(absf(float(reason_of(share_native, "they hold to the same ways").get("weight", 0.0)) - SocialDecisions.SHARE_WAYS_WEIGHT) < 0.0001, "natives share with natives: +0.25: %s" % str(share_native["terms"]))
	var share_strange: Dictionary = SocialDecisions.get_share_desire(city, a, b)
	_check(absf(float(reason_of(share_strange, "unlike its own").get("weight", 0.0)) + SocialDecisions.SHARE_WAYS_WEIGHT) < 0.0001, "strangers share less with strangers: -0.25: %s" % str(share_strange["terms"]))
	_check(absf(float(reason_of(share_strange, "ways clash").get("weight", 0.0)) + SocialDecisions.SHARE_CLASH_STEP) < 0.0001, "one clash: -0.05: %s" % str(share_strange["terms"]))
	_check(float(reason_of(share_strange, "they may have to leave").get("weight", 0.0)) == 2.0, "the shortage still dominates")
	var raise_strange: Dictionary = SocialDecisions.get_raise_desire(city, a, b, 0.2)
	_check(absf(float(reason_of(raise_strange, "unlike its own").get("weight", 0.0)) - 0.5) < 0.0001, "strangers press harder: +0.5, they are strangers here: %s" % str(raise_strange["terms"]))
	_check(absf(float(reason_of(raise_strange, "ways clash").get("weight", 0.0)) - SocialDecisions.RAISE_CLASH_STEP) < 0.0001, "a clash adds +0.1: %s" % str(raise_strange["terms"]))
	var raise_native: Dictionary = SocialDecisions.get_raise_desire(city, native, other_native, 0.2)
	_check(absf(float(reason_of(raise_native, "hold to the same ways").get("weight", 0.0)) + 0.5) < 0.0001, "natives press less: -0.5: %s" % str(raise_native["terms"]))
	var amends_native: Dictionary = SocialDecisions.get_amends_desire(city, native, other_native)
	_check(absf(float(reason_of(amends_native, "hold to the same ways").get("weight", 0.0)) - 0.5) < 0.0001, "natives make amends: +0.5: %s" % str(amends_native["terms"]))
	var amends_strange: Dictionary = SocialDecisions.get_amends_desire(city, a, b)
	_check(absf(float(reason_of(amends_strange, "unlike its own").get("weight", 0.0)) + 0.5) < 0.0001, "strangers amend less: -0.5: %s" % str(amends_strange["terms"]))
	_check(reason_of(amends_strange, "ways clash").is_empty(), "amends has no clash term")

func test_heed_term() -> void:
	var on: City = town(true)
	var off: City = town(false)
	var native_on: Dictionary = FamilyInitiative.get_receptiveness(on.households[0], on)
	var native_off: Dictionary = FamilyInitiative.get_receptiveness(off.households[0], off)
	var stranger_on: Dictionary = FamilyInitiative.get_receptiveness(on.households[4], on)
	var stranger_off: Dictionary = FamilyInitiative.get_receptiveness(off.households[4], off)
	_check(absf(float(native_on["factor"]) - float(native_off["factor"]) - SocialDecisions.HEED_WEIGHT) < 0.0001, "a native heeds 0.20 more: %s vs %s" % [native_on, native_off])
	_check(absf(float(stranger_on["factor"]) - float(stranger_off["factor"]) + SocialDecisions.HEED_WEIGHT) < 0.0001, "a stranger heeds 0.20 less: %s vs %s" % [stranger_on, stranger_off])
	_check(str(native_on["note"]).contains("and it shares the town's ways"), "the note says so: %s" % str(native_on["note"]))
	_check(str(stranger_on["note"]).contains("its ways are strange to the town"), "and for strangers: %s" % str(stranger_on["note"]))
	_check(str(native_off["note"]) == str(stranger_off["note"]), "off, the notes are the same")

func test_culture_scaling() -> void:
	var weights: Dictionary = {}
	for variant: Array in [[], ["clannish"], ["welcoming"]]:
		var city: City = town(true, variant)
		var desire: Dictionary = SocialDecisions.get_help_desire(city, city.households[4], project_for(city, city.households[5], Vector2i(34, 20)), city.households[5])
		var scaled: Dictionary = reason_of(desire, "unlike its own")
		var clash: Dictionary = reason_of(desire, "ways clash")
		weights[variant] = [float(scaled.get("weight", 0.0)), float(clash.get("weight", 0.0))]
	# The ways term is -0.5 and the clash -0.1 unscaled; a clannish stranger (strength 1) is x1.25, a welcoming one x0.5.
	_check(absf(weights[[]][0] + 0.5) < 0.0001 and absf(weights[[]][1] + 0.1) < 0.0001, "plain: %s" % str(weights[[]]))
	_check(absf(weights[["clannish"]][0] + 0.5 * 1.25) < 0.0001 and absf(weights[["clannish"]][1] + 0.1 * 1.25) < 0.0001, "clannish is harder on strangers: %s" % str(weights[["clannish"]]))
	_check(absf(weights[["welcoming"]][0] + 0.5 * 0.5) < 0.0001 and absf(weights[["welcoming"]][1] + 0.1 * 0.5) < 0.0001, "welcoming halves it: %s" % str(weights[["welcoming"]]))
	# Cap at x1.75, and only the harsh side scales: a kindness is not.
	var city: City = town(true, ["clannish"])
	city.households[4].value_strengths["clannish"] = 9
	_check(absf(SocialDecisions.get_harsh_scale(city.households[4]) - SocialDecisions.HARSH_CAP) < 0.0001, "scale caps at 1.75")
	var kind: Dictionary = SocialDecisions.get_amends_desire(city, city.households[0], city.households[1])
	_check(absf(float(reason_of(kind, "hold to the same ways").get("weight", 0.0)) - 0.5) < 0.0001, "a kind term is not scaled")

func test_small_town_rule() -> void:
	var city: City = town(true)
	var a: Household = city.households[4]
	var b: Household = city.households[5]
	city.households.remove_at(0)
	var help: Dictionary = SocialDecisions.get_help_desire(city, a, project_for(city, b, Vector2i(34, 20)), b)
	_check(ways_terms(help).is_empty(), "with fewer than five others there is no ways term: %s" % str(help["terms"]))
	var plain: City = town(false)
	plain.households.remove_at(0)
	_check(float(FamilyInitiative.get_receptiveness(plain.households[3], plain)["factor"]) == float(FamilyInitiative.get_receptiveness(city.households[3], city)["factor"]), "small town heed matches meta off")

# Daring against Cautious is temperament (migrated to personality), not a clash of convictions; weak
# preferences (strength 1) don't clash either, strong opposed values do.
func test_convictions_only_and_migrated_values() -> void:
	var city: City = town(true)
	var x: Household = city.households[0]
	var y: Household = city.households[1]
	x.set_values({CultureValues.CATEGORY_CHANGE_RISK: ["daring"], CultureValues.CATEGORY_FAITH: ["devout"]})
	y.set_values({CultureValues.CATEGORY_CHANGE_RISK: ["cautious"], CultureValues.CATEGORY_FAITH: ["worldly"]})
	x.value_strengths = {"daring": 3, "devout": 1}
	y.value_strengths = {"cautious": 3, "worldly": 3}
	TownSocial.clear_ways_cache(city)
	_check(SocialDecisions.get_pair_clashes(city, x, y).is_empty(), "Daring against Cautious is not a clash, and a weak Devout (1) does not clash: %s" % str(SocialDecisions.get_pair_clashes(city, x, y)))
	x.value_strengths["devout"] = 2
	TownSocial.clear_ways_cache(city)
	_check(SocialDecisions.get_pair_clashes(city, x, y) == [["devout", "worldly"]], "Devout (2) against Worldly (3) is: %s" % str(SocialDecisions.get_pair_clashes(city, x, y)))

# pol1f_read lets the fit be read and leaves play alone: no term applies.
func test_read_meta_changes_nothing() -> void:
	var city: City = town(false)
	city.set_meta("pol1f_read", true)
	var owner: Household = city.households[1]
	var desire: Dictionary = SocialDecisions.get_help_desire(city, city.households[0], project_for(city, owner, Vector2i(30, 20)), owner)
	_check(ways_terms(desire).is_empty(), "pol1f_read adds no term: %s" % str(desire["terms"]))
	_check(float(FamilyInitiative.get_receptiveness(city.households[4], city)["factor"]) == float(FamilyInitiative.get_receptiveness(city.households[0], city)["factor"]), "and no heed change")
	_check(float(TownSocial.get_ways(city, city.households[0])["belonging"]) == 1.0 and float(TownSocial.get_ways(city, city.households[4])["belonging"]) == -1.0, "but the ways read")

# The cache gives what a fresh reading gives, and is never saved.
func test_ways_cache() -> void:
	var city: City = town(true)
	var first: Dictionary = TownSocial.get_ways(city, city.households[4])
	TownSocial.clear_ways_cache(city)
	_check(first == TownSocial.get_ways(city, city.households[4]), "cached equals fresh")
	var before: String = JSON.stringify(GameState.capture_city(city))
	_check(not before.contains("_ways_cache") and not before.contains("_held_cache"), "the cache is not saved")
	# A change of day, household count or value changes drops it.
	var held_before: Dictionary = SocialDecisions.get_held(city, city.households[0])
	city.households[0].value_strengths["devout"] = 0
	city.social.value_changes += 1
	_check(not SocialDecisions.get_held(city, city.households[0]).has("devout") and held_before.has("devout"), "a value change refreshes the reading")

# A town where the ways terms fire: strangers and natives with projects and a promoted help norm. The
# meta on must play differently from off (so the check can fail), and a game saved mid-run and loaded
# lives the next days as the original.
func busy_town(meta_on: bool) -> City:
	var city: City = town(meta_on)
	city.social.set_promoted(TownSocial.NORM_HELP, true)
	# Sociable, diligent families put helping near its threshold, so the ways terms can tip it.
	for household: Household in city.households:
		household.personality[HouseholdCharacter.SOCIABILITY] = 1
		household.personality[HouseholdCharacter.DILIGENCE] = 1
	# Each family works a holding, as helpers do.
	for index in range(city.households.size()):
		city.add_building(Building.new(-1, "farm", Vector2i(28 + 6 * index, 4), city.construction.get_size("farm")), city.households[index])
	var origins: Array = [Vector2i(30, 20), Vector2i(34, 20), Vector2i(38, 20), Vector2i(42, 20), Vector2i(46, 20)]
	for index in range(1, city.households.size()):
		project_for(city, city.households[index], origins[index - 1])
	return city

func test_save_load_determinism() -> void:
	var on: City = busy_town(true)
	var off: City = busy_town(false)
	ConstructionTest.run_days(on, 40)
	ConstructionTest.run_days(off, 40)
	_check(on.households.size() - 1 >= SocialDecisions.WAYS_MIN_OTHERS, "setup: more than five others")
	_check(JSON.stringify(GameState.capture_city(on)) != JSON.stringify(GameState.capture_city(off)), "the terms change play: meta on differs from off after 40 days")
	var snapshot: Dictionary = GameState.capture_city(on)
	var loaded: City = GameState.restore_city(snapshot)
	loaded.set_meta("pol1f_cohesion", true)
	ConstructionTest.run_days(on, 40)
	ConstructionTest.run_days(loaded, 40)
	_check(comparable(on) == comparable(loaded), "a town loaded mid-run lives the next days as the original")
	# The off run loads the same way, so the trackers left out of comparable() are not POL1f's.
	var off_loaded: City = GameState.restore_city(GameState.capture_city(off))
	ConstructionTest.run_days(off, 40)
	ConstructionTest.run_days(off_loaded, 40)
	_check(comparable(off) == comparable(off_loaded), "and so does the meta-off town")

# The saved town without five social trackers that a promoted norm leaves different after a load
# whatever the meta (the original has not yet recorded the wisdom a loaded game records on its first
# day): found with the meta off, so not POL1f's.
func comparable(city: City) -> String:
	var data: Dictionary = GameState.capture_city(city)
	for key: String in ["wisdoms", "wisdom_days", "wisdom_record", "policy_change_days", "policy_signature"]:
		(data["social"] as Dictionary).erase(key)
	return JSON.stringify(data)

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAILED: " + message)
