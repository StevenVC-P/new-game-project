extends SceneTree

# Map lenses (TownLenses, TownLensLayer; docs/TOWN_MAP.md, Lenses): on a small town each lens names
# the tiles the town's state holds, with their values (a fertile tile and a tired field; water by
# kind, fishers' water and the distance to water; standing timber, kept woods, woods marked for
# clearing and where a woodcutter fells; deposits with what is left; a fold's pasture), and its
# summary says the same numbers; reading a lens changes nothing in the town; the view reads a lens
# only when it changes or the day does, and with no lens draws nothing; in the real game the lens
# key cycles the five lenses and back, Esc returns to the plain map, and Planning lists the key.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const MainScript = preload("res://scripts/main.gd")
const FOUNDING_SEED: int = 20261101

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_cycle_and_no_map()
	test_soil()
	test_water()
	test_woods()
	test_deposits()
	test_pasture()
	test_reading_changes_nothing()
	await test_view_reads_when_needed()
	await test_key_in_the_game()
	if failure_count > 0:
		push_error("Town lenses validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town lenses validation passed.")
	quit()

# A building on the test map, its footprint taken as a finished project's would be.
func place(city: City, type: String, tile: Vector2i, size: Vector2i) -> Building:
	for y in range(tile.y, tile.y + size.y):
		for x in range(tile.x, tile.x + size.x):
			city.local_map[y][x]["occupied"] = true
	city.add_building(Building.new(-1, type, tile, size))
	return city.buildings[-1]

func kind_at(tiles: Dictionary, tile: Vector2i) -> String:
	return str(tiles[tile]["kind"]) if tiles.has(tile) else ""

func value_at(tiles: Dictionary, tile: Vector2i) -> float:
	return float(tiles[tile]["value"]) if tiles.has(tile) else -1.0

func test_cycle_and_no_map() -> void:
	var seen: Array[String] = []
	var lens: String = ""
	for _press in range(6):
		lens = TownLenses.next_lens(lens)
		seen.append(lens)
	_check(seen == ["soil", "water", "woods", "deposits", "pasture", ""], "the lens key cycles the five lenses and back to the plain map, got %s" % str(seen))
	var bare: City = ConstructionTest.make_city(false)
	for each: String in TownLenses.ORDER:
		_check(TownLenses.get_tiles(bare, each).is_empty() and TownLenses.get_summary(bare, each) == "", "a town without a map shows nothing under the %s lens" % each)
		_check(not TownLenses.get_legend(each).is_empty() and TownLenses.get_lens_name(each) != "", "the %s lens has a name and a legend" % each)

# Farmland y < 10, x < 56 on the test map.
func test_soil() -> void:
	var city: City = ConstructionTest.make_city()
	var tired: Building = place(city, "farm", Vector2i(20, 2), Vector2i(3, 3))
	place(city, "farm", Vector2i(30, 2), Vector2i(3, 3))
	for y in range(2, 5):
		for x in range(20, 23):
			city.local_map[y][x]["fertility"] = 0.5
	city.local_map[5][41]["fertility"] = 0.8
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.SOIL)
	_check(kind_at(tiles, Vector2i(40, 5)) == "fertile" and is_equal_approx(value_at(tiles, Vector2i(40, 5)), 1.0), "open farmland shows as fertile at full soil")
	_check(kind_at(tiles, Vector2i(41, 5)) == "fertile" and is_equal_approx(value_at(tiles, Vector2i(41, 5)), 0.8), "farmland resting at 80%% shows its soil, got %.2f" % value_at(tiles, Vector2i(41, 5)))
	_check(kind_at(tiles, Vector2i(21, 3)) == "tired" and is_equal_approx(value_at(tiles, Vector2i(21, 3)), 0.5), "a field cropped to half its soil shows as tired")
	_check(kind_at(tiles, Vector2i(31, 3)) == "field" and is_equal_approx(value_at(tiles, Vector2i(31, 3)), 1.0), "a field on new land shows its full soil")
	_check(not tiles.has(Vector2i(20, 20)), "land that is not farmland is not tinted")
	_check(is_equal_approx(city.land.get_fertility_at(tired.tile, tired.size), 0.5), "the tired field's soil is what the lens shows")
	var summary: String = TownLenses.get_summary(city, TownLenses.SOIL)
	_check(summary == "Soil: 542 fertile tiles open; fields average 75%, 1 tired (below 60%)", "the soil summary counts open farmland and the fields' soil: " + summary)
	_check(TownLenses.get_summary(ConstructionTest.make_city(), TownLenses.SOIL) == "Soil: 560 fertile tiles open; no fields yet", "a town without fields says so")

# The lake lies at x < 12, y >= 32, around an island at x 4-6, y 36-38.
func test_water() -> void:
	var city: City = ConstructionTest.make_city()
	place(city, "fisher", Vector2i(12, 30), Vector2i(2, 2))
	place(city, "house", Vector2i(40, 30), Vector2i(2, 2))
	place(city, "house", Vector2i(13, 34), Vector2i(2, 2))
	city.land.fish_stock = 0.82
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.WATER)
	_check(kind_at(tiles, Vector2i(0, 43)) == "lake", "lake water shows as lake")
	_check(kind_at(tiles, Vector2i(10, 33)) == "fished", "water in the fisher's reach shows as fished")
	_check(kind_at(tiles, Vector2i(12, 36)) == "dry" and is_equal_approx(value_at(tiles, Vector2i(12, 36)), 1.0 / TownLenses.WATER_GRADIENT_TILES), "the bank is a tile from water")
	_check(is_equal_approx(value_at(tiles, Vector2i(20, 36)), 9.0 / TownLenses.WATER_GRADIENT_TILES), "open land nine tiles east of the lake is nine tiles from water, got %.2f" % (value_at(tiles, Vector2i(20, 36)) * TownLenses.WATER_GRADIENT_TILES))
	_check(is_equal_approx(value_at(tiles, Vector2i(5, 37)), 2.0 / TownLenses.WATER_GRADIENT_TILES), "the island's middle is two tiles from water")
	_check(not tiles.has(Vector2i(40, 30)) and not tiles.has(Vector2i(60, 20)), "built and wooded land is not tinted")
	var summary: String = TownLenses.get_summary(city, TownLenses.WATER)
	_check(summary == "Water: lake; fish 82% of what it holds; 1 of 2 homes more than 10 tiles from water", "the water summary: " + summary)
	var dry: City = ConstructionTest.make_city()
	for row: Array in dry.local_map:
		for tile: Dictionary in row:
			tile["type"] = "ground"
	_check(TownLenses.get_summary(dry, TownLenses.WATER) == "Water: none on this land", "a town with no water says so")
	_check(TownLenses.get_tiles(dry, TownLenses.WATER).is_empty(), "and tints nothing")

# Woods at x >= 56.
func test_woods() -> void:
	var city: City = ConstructionTest.make_city()
	city.woodland.protect_block(Vector2i(60, 10), Vector2i(61, 11))
	city.woodland.mark_block(Vector2i(56, 20), Vector2i(57, 21))
	city.local_map[5][58]["timber"] = 27
	place(city, "woodcutter", Vector2i(50, 30), Vector2i(2, 2))
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.WOODS)
	_check(kind_at(tiles, Vector2i(60, 10)) == "kept", "kept woods show as kept")
	_check(kind_at(tiles, Vector2i(57, 20)) == "clearing", "woods marked for clearing show as marked")
	_check(kind_at(tiles, Vector2i(56, 21)) == "felling", "the woodcutter fells the nearest marked woods first")
	_check(kind_at(tiles, Vector2i(58, 5)) == "woods" and is_equal_approx(value_at(tiles, Vector2i(58, 5)), 0.2), "a tile with a fifth of its timber shows at a fifth")
	_check(not tiles.has(Vector2i(40, 20)), "open land is not tinted")
	var summary: String = TownLenses.get_summary(city, TownLenses.WOODS)
	var standing: int = 352 * EconomyBalance.TIMBER_PER_TILE - (EconomyBalance.TIMBER_PER_TILE - 27)
	var kept: int = 4 * EconomyBalance.TIMBER_PER_TILE
	_check(summary == "Woods: %s timber may be felled, %s kept; felling 11 tiles out (full wood within %d)" % [TownLenses.thousands(standing - kept), TownLenses.thousands(kept), int(EconomyBalance.WOODCUTTER_FULL_DISTANCE)], "the woods summary: " + summary)
	# With nothing marked, the nearest trees it may fell, which are not the kept ones.
	city.woodland.marked.clear()
	# The woods' edge facing it kept: the nearest it may fell is behind them, at (58, 30).
	city.woodland.protect_block(Vector2i(56, 24), Vector2i(57, 36))
	tiles = TownLenses.get_tiles(city, TownLenses.WOODS)
	var felling: Array = tiles.keys().filter(func(tile: Vector2i) -> bool: return kind_at(tiles, tile) == "felling")
	_check(felling == [Vector2i(58, 30)], "with nothing marked it fells the nearest trees not kept, got %s" % str(felling))

func test_deposits() -> void:
	var city: City = ConstructionTest.make_city()
	city.local_map[20][30]["resource"] = "stone"
	city.local_map[20][30]["deposit_left"] = 300
	city.local_map[20][31]["resource"] = "stone"
	city.local_map[20][31]["stone_kind"] = TownDeposits.LIMESTONE
	city.local_map[20][32]["resource"] = "clay"
	city.local_map[20][32]["deposit_left"] = 100
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.DEPOSITS)
	_check(kind_at(tiles, Vector2i(30, 20)) == "stone" and is_equal_approx(value_at(tiles, Vector2i(30, 20)), 300.0 / EconomyBalance.STONE_DEPOSIT_UNITS_PER_TILE), "stone half cut shows at half")
	_check(kind_at(tiles, Vector2i(31, 20)) == "limestone" and is_equal_approx(value_at(tiles, Vector2i(31, 20)), 1.0), "untouched limestone shows full")
	_check(kind_at(tiles, Vector2i(32, 20)) == "clay" and is_equal_approx(value_at(tiles, Vector2i(32, 20)), 100.0 / EconomyBalance.CLAY_DEPOSIT_UNITS_PER_TILE), "clay shows what is left of it")
	_check(tiles.size() == 3, "only deposits are tinted, got %d tiles" % tiles.size())
	var summary: String = TownLenses.get_summary(city, TownLenses.DEPOSITS)
	_check(summary == "Stone & clay: stone 300 left in 1 tile; limestone %d left in 1 tile; clay 100 left in 1 tile" % EconomyBalance.STONE_DEPOSIT_UNITS_PER_TILE, "the deposit summary: " + summary)
	city.local_map[20][30]["deposit_left"] = 0
	_check(not TownLenses.get_tiles(city, TownLenses.DEPOSITS).has(Vector2i(30, 20)), "a worked-out tile is no deposit")
	_check(TownLenses.get_summary(ConstructionTest.make_city(), TownLenses.DEPOSITS) == "Stone & clay: no deposits on this land", "a town without deposits says so")

func test_pasture() -> void:
	var city: City = ConstructionTest.make_city()
	var bare: String = TownLenses.get_summary(city, TownLenses.PASTURE)
	_check(bare.begins_with("Pasture: no folds; "), "a town without a fold counts its open pasture: " + bare)
	var fold: Building = place(city, "herder", Vector2i(30, 25), Vector2i(2, 2))
	fold.flock = 20.0
	city.local_map[25][40]["is_hill"] = true
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.PASTURE)
	_check(kind_at(tiles, Vector2i(28, 23)) == "grazed" and is_equal_approx(value_at(tiles, Vector2i(28, 23)), 0.5), "open land in the fold's reach is grazed")
	_check(kind_at(tiles, Vector2i(10, 25)) == "pasture", "open land beyond it is pasture")
	_check(is_equal_approx(value_at(tiles, Vector2i(40, 25)), 1.0), "hill pasture counts double")
	_check(not tiles.has(Vector2i(30, 25)) and not tiles.has(Vector2i(60, 25)), "the fold and the woods are not pasture")
	# The fold's 8x8 reach holds 60 open tiles (its own 4 taken) of the 90 that carry a full flock.
	var carried: float = EconomyBalance.FLOCK_FULL * 60.0 / float(EconomyBalance.HERDER_FULL_PASTURE_TILES)
	_check(is_equal_approx(TownLenses.get_flock_capacity(city, fold), carried) and is_equal_approx(city.land.get_flock_capacity(fold), carried), "the lens reckons the pasture as the fold does")
	var summary: String = TownLenses.get_summary(city, TownLenses.PASTURE)
	_check(summary == "Pasture: 1 fold; flocks 20 of the %d head their pasture carries (%d%%)" % [roundi(carried), roundi(20.0 / carried * 100.0)], "the pasture summary: " + summary)

# A played town, every lens read: the town map, its stocks and its marks are as they were.
func test_reading_changes_nothing() -> void:
	var city: City = ConstructionTest.make_city()
	place(city, "woodcutter", Vector2i(50, 30), Vector2i(2, 2))
	place(city, "herder", Vector2i(30, 25), Vector2i(2, 2))
	place(city, "fisher", Vector2i(12, 30), Vector2i(2, 2))
	ConstructionTest.run_days(city, 20)
	var before: String = var_to_str([city.local_map, city.land.fish_stock, city.woodland.marked, city.woodland.protected, city.buildings.map(func(b: Building) -> float: return b.flock)])
	var cut_targets: Dictionary = city.woodland._cut_targets.duplicate()
	for each: String in TownLenses.ORDER:
		TownLenses.get_tiles(city, each)
		TownLenses.get_summary(city, each)
	var after: String = var_to_str([city.local_map, city.land.fish_stock, city.woodland.marked, city.woodland.protected, city.buildings.map(func(b: Building) -> float: return b.flock)])
	_check(before == after, "reading every lens leaves the town as it was")
	_check(city.woodland._cut_targets == cut_targets, "and fills none of the woodland's searches")

func test_view_reads_when_needed() -> void:
	var city: City = ConstructionTest.make_city()
	place(city, "farm", Vector2i(20, 2), Vector2i(3, 3))
	var view: TownMapView = TownMapView.new()
	root.add_child(view)
	view.set_city(city)
	await process_frame
	_check(view.lens_layer.tiles.is_empty() and view.lens_layer.lens == "", "with no lens the lens layer holds nothing")
	view.set_lens(TownLenses.SOIL)
	_check(view.lens_layer.lens == TownLenses.SOIL and view.lens_layer.tiles.size() == TownLenses.get_tiles(city, TownLenses.SOIL).size(), "choosing a lens reads it")
	_check(view.lens_layer.summary == TownLenses.get_summary(city, TownLenses.SOIL), "and its summary")
	var key: int = view.lens_layer.read_key
	view.lens_layer.tiles[Vector2i(0, 0)] = {"kind": "marker", "value": 1.0}
	await process_frame
	await process_frame
	_check(view.lens_layer.read_key == key and kind_at(view.lens_layer.tiles, Vector2i(0, 0)) == "marker", "frames on the same day do not read the town again")
	city.construction.day += 1
	# The map redraws a day's changes a piece a frame, and reads the lens once that is done.
	for _frame in range(40):
		await process_frame
		if view.lens_layer.read_key != key:
			break
	_check(view.lens_layer.read_key != key and kind_at(view.lens_layer.tiles, Vector2i(0, 0)) == "fertile", "a new day reads it again")
	view.set_lens(TownLenses.WATER)
	_check(view.lens_layer.lens == TownLenses.WATER and view.lens_layer.summary.begins_with("Water: lake"), "another lens reads that lens")
	view.set_lens("")
	_check(view.lens_layer.tiles.is_empty() and view.lens_layer.summary == "", "the plain map again holds nothing")
	view.queue_free()
	await process_frame

# The real game: the key cycles the lenses on the town map and back, Esc closes the lens, and the
# Planning page lists the key.
func test_key_in_the_game() -> void:
	root.size = Vector2i(1600, 900)
	var main: Node2D = MainScript.new()
	main.use_authored_world = true
	root.add_child(main)
	main.rng.seed = FOUNDING_SEED
	await _settle()
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.world_map_view.request_region_entry(region.id)
	main.wait_for_neighbourhood_job()
	await _settle()
	main.set_pending_founding_tile(main.region_founding_sites[0])
	_check(main.found_player_city_at_pending_site(), "founding should open the town")
	main.simulation_clock.is_paused = true
	await _settle()
	var city: City = main.cities[main.selected_city_index]
	var keycode: int = KEY_A + SidebarPlanningPage.LENS_KEY.unicode_at(0) - "A".unicode_at(0)
	_check(keycode == KEY_Z, "the Planning page's lens key is the one main.gd binds")
	_check(main.town_lens == "" and main.town_map_view.lens == "", "the town opens on the plain map")
	for expected: String in ["soil", "water", "woods", "deposits", "pasture", ""]:
		_key(keycode)
		await _settle()
		_check(main.town_lens == expected and main.town_map_view.lens == expected, "the lens key should show %s, got %s" % [expected if expected != "" else "the plain map", main.town_map_view.lens])
		_check(not main.is_placing_building, "the lens key picks up no tool")
		if expected == "soil":
			_check(not main.town_map_view.lens_layer.tiles.is_empty(), "the founded town's farmland shows under the soil lens")
			_check(main.town_map_view.lens_layer.summary == TownLenses.get_summary(city, TownLenses.SOIL), "with its summary")
	_key(keycode)
	_key(keycode)
	await _settle()
	_check(main.town_map_view.lens == TownLenses.WATER, "two presses show the water lens")
	_key(KEY_ESCAPE)
	await _settle()
	_check(main.town_lens == "" and main.town_map_view.lens == "" and main.town_map_view.lens_layer.tiles.is_empty(), "Esc returns to the plain map")
	var listed: bool = false
	for block: Dictionary in SidebarPlanningPage.build({"city": city}):
		if str(block.get("id", "")) == "planning_keys":
			for line: Dictionary in block["blocks"]:
				listed = listed or str(line.get("text", "")).begins_with(SidebarPlanningPage.LENS_KEY + " shows the land's lenses")
	_check(listed, "the Planning page's shortcuts list the lens key")
	main.regional_terrain.wait_for_tasks()
	main.queue_free()
	await _settle()

func _key(keycode: int) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	root.push_input(event)
	var release: InputEventKey = event.duplicate()
	release.pressed = false
	root.push_input(release)

func _settle() -> void:
	for _frame in range(3):
		await process_frame

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
