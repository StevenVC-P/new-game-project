extends SceneTree

# The founding site's assessment (SiteSurvey.get_assessment, get_meaning_lines, get_comparison_lines;
# sprint GEO1b): what the land will mean for the founders, from the town map, the climate and the
# economy's numbers, and how it differs from the last site looked at. Two constructed sites, a cold
# wooded one and a warm open fertile one by water, are checked against figures worked by hand; the
# comparison gives the right signs both ways; the survey changes no map and no state; a generated
# site reads consistently; and the founding window's state compares with the last site, never with
# the same site surveyed again.

const MainScript = preload("res://scripts/main.gd")
const CityScript = preload("res://scripts/domain/city.gd")

const WIDTH: int = 64
const HEIGHT: int = 44
const PEOPLE: int = 24

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_coldness_is_the_fuel_rule()
	test_a_cold_wooded_site()
	test_a_warm_open_site()
	test_the_comparison_signs()
	test_the_survey_reads_only()
	test_a_generated_site()
	test_the_window_keeps_the_last_site()
	test_long_lines_wrap_inside_the_window()
	if failure_count > 0:
		push_error("Site assessment validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Site assessment validation passed.")
	quit()

# --- Maps ----------------------------------------------------------------------------------------

func blank_map() -> Array:
	var map: Array = []
	for y in range(HEIGHT):
		var row: Array = []
		for x in range(WIDTH):
			row.append({"type": "ground", "has_trees": false, "is_fertile": false, "occupied": false, "water_kind": "", "resource": "none", "has_road": false, "is_hill": false})
		map.append(row)
	return map

func fill(map: Array, from: Vector2i, to: Vector2i, values: Dictionary) -> void:
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			(map[y][x] as Dictionary).merge(values, true)

# Cold and wooded: 40 wooded tiles near the heart (x 28-37, y 12-15, all within 11 tiles of the
# map's middle at 32, 22), 100 far off in a corner, 108 tiles of farmland near the heart (x 26-37,
# y 24-32), no water, stone or clay.
func cold_wooded_map() -> Array:
	var map: Array = blank_map()
	fill(map, Vector2i(28, 12), Vector2i(37, 15), {"has_trees": true})
	fill(map, Vector2i(0, 0), Vector2i(9, 9), {"has_trees": true})
	fill(map, Vector2i(26, 24), Vector2i(37, 32), {"is_fertile": true})
	return map

# Warm and open: 192 tiles of farmland near the heart (x 24-39, y 16-27), 24 water tiles by it
# (x 40-41, y 16-27), clay on 4 tiles, limestone on one tile in a corner, no trees.
func warm_open_map() -> Array:
	var map: Array = blank_map()
	fill(map, Vector2i(24, 16), Vector2i(39, 27), {"is_fertile": true})
	fill(map, Vector2i(40, 16), Vector2i(41, 27), {"type": "water", "water_kind": "river"})
	fill(map, Vector2i(43, 18), Vector2i(43, 21), {"resource": TownDeposits.CLAY})
	fill(map, Vector2i(5, 5), Vector2i(5, 5), {"type": "rough", "resource": TownDeposits.STONE, "stone_kind": TownDeposits.LIMESTONE})
	return map

func climate(temperature: float) -> Dictionary:
	return {"temperature": temperature, "moisture": 0.6, "family": "temperate", "tree_temperature": temperature}

func cold() -> Dictionary:
	return SiteSurvey.get_assessment(cold_wooded_map(), null, climate(0.35), PEOPLE)

func warm() -> Dictionary:
	return SiteSurvey.get_assessment(warm_open_map(), null, climate(0.8), PEOPLE)

# --- Tests ---------------------------------------------------------------------------------------

# The survey's coldness is the one the town's hearths burn by (TownFuel.get_coldness).
func test_the_coldness_is_the_fuel_rule() -> void:
	for temperature: float in [0.1, 0.35, 0.55, 0.8]:
		var city: City = CityScript.new("Fuel Town", Vector2.ZERO, City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES)
		city.site_profile = SettlementSiteProfile.new()
		city.site_profile.climate = climate(temperature)
		for season in range(4):
			_check(is_equal_approx(SiteSurvey.get_coldness(temperature, season), TownFuel.get_coldness(city, season)), "coldness at %.2f, season %d, is TownFuel's" % [temperature, season])

func test_a_cold_wooded_site() -> void:
	var a: Dictionary = cold()
	# By hand, at temperature 0.35: spring and autumn 0.35 warm, (0.5 - 0.35) / 0.5 = 0.3 cold; summer
	# 0.55, none; winter 0.10, 0.8 cold. 24 people x 0.25 wood x (0.3 + 0.3 + 0.8) x 90 days = 756.
	_check(is_equal_approx(float(a["fuel_per_year"]), 756.0), "the founders' hearths burn 756 wood a year (got %.2f)" % float(a["fuel_per_year"]))
	_check(str(a["cold_seasons"]) == str(["spring", "autumn", "winter"]), "spring, autumn and winter need heating")
	# 40 tiles x 135 timber = 5,400, over 756 a year: about 7 years.
	_check(int(a["timber_near"]) == 40 * EconomyBalance.TIMBER_PER_TILE, "only the woods near the heart count (got %d)" % int(a["timber_near"]))
	_check(is_equal_approx(float(a["fuel_years"]), 5400.0 / 756.0), "the near woods hold about 7 years of fuel")
	# 108 farmland tiles = 12 fields of 9; 24 people eat 12 food a day, 3 fields of 4.
	_check(int(a["farmland_near"]) == 108 and int(a["fields_room"]) == 12, "farmland for 12 fields")
	_check(int(a["farms_needed"]) == 3, "the founders need 3 fields")
	_check(int(a["fishers"]) == 0 and int(a["hunters"]) == 1, "no fishing water; game for one hunter (40 wooded tiles)")
	# Fuel margin 7.1 / 10 below 1; food 2 x (12 x 4 + 3.5) = 103 people, over 2 x 24: 2.1.
	_check(is_equal_approx(float(a["people_fed_near"]), 103.0), "the land near the heart feeds about 103")
	_check(str(a["hardship"]) == "fuel", "the likely first hardship is firewood")
	var text: String = "\n".join(SiteSurvey.get_meaning_lines(a))
	print(text)
	_check(text.contains("Long winters, autumn to spring: the founders' hearths burn about 756 wood a year; the woods near the heart hold about 7 years of it."), "the fuel line gives the numbers")
	_check(text.contains("farmland near the heart for about 12 fields; the founders need 3 (a field feeds about two families)"), "the food line gives the numbers")
	_check(text.contains("Game near the heart for 1 hunter"), "game near the heart is named")
	_check(text.contains("No stone or clay: homes of timber"), "what the land lacks is named")
	_check(text.contains("wool for clothing"), "pasture invites wool")
	_check(text.contains("Likely first hardship: firewood"), "the hardship line names firewood")
	_check(not text.contains("quarries") and not text.contains("bricks from"), "nothing claims stone or clay the map lacks")

func test_a_warm_open_site() -> void:
	var b: Dictionary = warm()
	_check((b["cold_seasons"] as Array).is_empty() and float(b["fuel_per_year"]) == 0.0 and float(b["fuel_years"]) < 0.0, "a warm site burns no hearth wood")
	_check(int(b["farmland_near"]) == 192 and int(b["fields_room"]) == 21, "farmland for 21 fields")
	_check(int(b["water_near"]) == 24 and int(b["fishers"]) == 2, "water for two fishers (24 tiles, 12 a fisher)")
	_check(int(b["stone_tiles"]) == 1 and int(b["limestone_tiles"]) == 1 and int(b["clay_tiles"]) == 4, "stone, limestone and clay counted")
	_check(str(b["hardship"]) == "", "no early hardship stands out")
	var text: String = "\n".join(SiteSurvey.get_meaning_lines(b))
	print(text)
	_check(text.contains("Mild winters: hearths need no firewood, and no woods stand near the heart."), "the fuel line says no hearth wood")
	_check(text.contains("Fishing water by the heart for 2 fishers, each feeding about two families"), "fishing water: a fisher feeds two families")
	_check(text.contains("quarries and stone homes") and text.contains("lime from the limestone") and text.contains("bricks from the clay"), "stone, lime and clay invite their work")
	_check(not text.contains("No stone") and not text.contains("No clay"), "nothing it holds is called lacking")
	_check(text.contains("No early hardship stands out"), "the hardship line says none stands out")
	# A bare map: no food land near the heart, so hunger comes before anything else.
	var bare: Dictionary = SiteSurvey.get_assessment(blank_map(), null, climate(0.8), PEOPLE)
	_check(str(bare["hardship"]) == "food", "a site with nothing to eat near the heart warns of hunger")
	_check("\n".join(SiteSurvey.get_meaning_lines(bare)).contains("Likely first hardship: hunger"), "the hunger line is shown")
	_check("\n".join(SiteSurvey.get_meaning_lines(bare)).contains("No fishing water or hunting woods on this land."), "a bare map has no wild food")
	# Water only at the map's corner: there is fishing water, but not by the heart.
	var far_water: Array = blank_map()
	fill(far_water, Vector2i(58, 0), Vector2i(63, 5), {"type": "water", "water_kind": "lake"})
	var far: Dictionary = SiteSurvey.get_assessment(far_water, null, climate(0.8), PEOPLE)
	_check(int(far["water_near"]) == 0 and int(far["water_tiles"]) == 36, "corner water is on the land but not near the heart")
	_check("\n".join(SiteSurvey.get_meaning_lines(far)).contains("Fishing water only farther than 12 tiles from the heart."), "far water is named as farther out")

func test_the_comparison_signs() -> void:
	var a: Dictionary = cold()
	var b: Dictionary = warm()
	_check(SiteSurvey.get_comparison_lines(b, {}).is_empty(), "no comparison without a last site")
	var b_vs_a: String = "\n".join(SiteSurvey.get_comparison_lines(b, a))
	var a_vs_b: String = "\n".join(SiteSurvey.get_comparison_lines(a, b))
	print(b_vs_a)
	print(a_vs_b)
	_check(b_vs_a.begins_with("Against the last site:"), "the comparison names the last site")
	_check(b_vs_a.contains("milder winters") and a_vs_b.contains("longer winters"), "winters compare both ways")
	_check(b_vs_a.contains("more farmland (+84 tiles)") and a_vs_b.contains("less farmland (-84 tiles)"), "farmland compares both ways")
	_check(b_vs_a.contains("fewer woods (-5,400 timber)") and a_vs_b.contains("more woods (+5,400 timber)"), "woods compare in timber where one site burns none")
	_check(b_vs_a.contains("more fishing water (+2 fishers)") and a_vs_b.contains("less fishing water (-2 fishers)"), "fishing water compares both ways")
	_check(b_vs_a.contains("stone here") and b_vs_a.contains("clay here") and a_vs_b.contains("no stone") and a_vs_b.contains("no clay"), "stone and clay compare both ways")
	# Two cold sites compare their woods in years of fuel.
	var thinner: Array = cold_wooded_map()
	fill(thinner, Vector2i(28, 14), Vector2i(37, 15), {"has_trees": false})
	var c: Dictionary = SiteSurvey.get_assessment(thinner, null, climate(0.35), PEOPLE)
	_check("\n".join(SiteSurvey.get_comparison_lines(c, a)).contains("fewer woods (-4 years of fuel)"), "half the near woods is about 4 fewer years of fuel")
	_check(str(SiteSurvey.get_comparison_lines(a, cold())) == str(["Against the last site: much the same land."]), "the same land compares as much the same")
	# Each site draws its own founders: the same land with more founders is still the same land.
	var more_founders: Dictionary = SiteSurvey.get_assessment(cold_wooded_map(), null, climate(0.35), 36)
	_check(str(SiteSurvey.get_comparison_lines(a, more_founders)) == str(["Against the last site: much the same land."]), "a different head count doesn't read as different woods")

func test_the_survey_reads_only() -> void:
	var map: Array = warm_open_map()
	var before: Array = map.duplicate(true)
	var profile: SettlementSiteProfile = SettlementSiteProfile.new()
	profile.climate = climate(0.35)
	var profile_climate: Dictionary = profile.climate.duplicate(true)
	var first: Dictionary = SiteSurvey.get_assessment(map, profile)
	SiteSurvey.get_meaning_lines(first)
	SiteSurvey.get_comparison_lines(first, cold())
	SiteSurvey.get_lines(map, profile)
	_check(map == before, "the assessment changes no tile of the map")
	_check(profile.climate == profile_climate, "the assessment changes nothing in the profile")
	_check(SiteSurvey.get_assessment(map, profile) == first, "the same site gives the same assessment")
	_check(float(first["fuel_per_year"]) > 0.0, "an empty climate reads the profile's")
	_check(int(first["people"]) == EconomyBalance.FOUNDING_FAMILIES * City.STARTING_HOUSEHOLD_POPULATION, "no head count reads a founding town's usual")

func test_a_generated_site() -> void:
	var terrain: RegionalTerrain = RegionalTerrain.new(FixedWorldDefinition.build())
	var settlement: WorldMapData.Settlement = terrain.world.settlements[0]
	var site: Vector2i = terrain.settlement_tile(settlement)
	var site_climate: Dictionary = terrain.climate_at(site)
	var map: Array = LocalCityMapGenerator.new(MainScript.CITY_MAP_WIDTH, MainScript.CITY_MAP_HEIGHT).generate_from_terrain(terrain, site, site_climate)
	var before: Array = map.duplicate(true)
	var a: Dictionary = SiteSurvey.get_assessment(map, null, site_climate, PEOPLE)
	var lines: Array[String] = SiteSurvey.get_meaning_lines(a)
	print("[GEO1b] generated site %s, temperature %.2f:" % [site, float(site_climate.get("temperature", 0.0))])
	print("\n".join(lines))
	_check(map == before, "assessing a generated town map changes nothing")
	_check(int(a["fields_room"]) * int(a["field_tiles"]) <= int(a["farmland_near"]), "fields fit the farmland")
	_check(int(a["timber_near"]) == int(a["woods_near"]) * EconomyBalance.TIMBER_PER_TILE, "a new map's woods are mature")
	_check(lines.size() >= 4 and (lines[-1].begins_with("Likely first hardship") or lines[-1].begins_with("No early hardship")), "the last line is the hardship")
	terrain.wait_for_tasks()

func test_the_window_keeps_the_last_site() -> void:
	var main = MainScript.new()
	main.tiles = make_region_tiles()
	main.cities = [] as Array[City]
	_check(main.set_pending_founding_tile(Vector2i(35, 35)), "a first site is picked")
	_check(not main.pending_site_meaning.is_empty() and not "\n".join(main.pending_site_meaning).contains("Against the last site"), "the first site has meaning but nothing to compare")
	_check(main.set_pending_founding_tile(Vector2i(20, 20)), "a second site is picked")
	_check("\n".join(main.pending_site_meaning).contains("Against the last site"), "the second site compares with the first")
	main.clear_pending_founding_tile()
	_check(main.pending_site_meaning.is_empty() and not main.last_surveyed_site.is_empty(), "clearing the site keeps the last site's numbers")
	_check(main.set_pending_founding_tile(Vector2i(20, 20)), "the second site is picked again")
	_check(main.site_compared_with["site"] == main.local_to_global_tile(Vector2i(35, 35)), "a site surveyed again is compared with the one before, not itself")
	main.free()

func test_long_lines_wrap_inside_the_window() -> void:
	var font: Font = ThemeDB.fallback_font
	var lines: Array[String] = SiteSurvey.get_meaning_lines(cold())
	lines.append_array(SiteSurvey.get_comparison_lines(warm(), cold()))
	var width: float = FoundingDialog.WIDTH - FoundingDialog.PADDING * 2.0
	var rows: Array[String] = FoundingDialog.wrap_lines(font, lines, width)
	_check(rows.size() >= lines.size(), "wrapping never drops a line")
	for row: String in rows:
		_check(font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, FoundingDialog.FONT_SIZE).x <= width, "a wrapped row fits the window: " + row)
	var dialog: FoundingDialog = FoundingDialog.new()
	_check(dialog.get_height(7, 0, rows.size()) == dialog.get_height(7, 0) + FoundingDialog.MEANING_GAP + FoundingDialog.LINE * (rows.size() + 1), "the window grows by the meaning's rows and heading")

func make_region_tiles() -> Array:
	var generated: Array = []
	for y in range(MainScript.MAP_HEIGHT):
		var row: Array = []
		for x in range(MainScript.MAP_WIDTH):
			row.append({"type": "grass", "has_forest": false, "is_fertile": x < 40, "resource": "none", "has_road": false, "has_ford": false})
		generated.append(row)
	return generated

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
