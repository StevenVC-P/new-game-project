extends SceneTree

# Playing a start again (main.gd start_replay, GameState.get_replay, the menus' "Play ... start
# again"): a new game from a founded town's save opens on the same world, neighbourhood, day and
# site with the same founding families, paused at the founding window; founded the same way, the
# town plays exactly as the first one did; and the start menu offers the latest save's start.

const MainScript = preload("res://scripts/main.gd")
const AppScript = preload("res://scripts/app.gd")
var TEST_DIRECTORY: String = "user://replay_start_validation_%d" % OS.get_process_id()
const WORLD_SEED: int = 4
const DAYS_BEFORE_FOUNDING: int = 37
const DAYS_AFTER_FOUNDING: int = 45

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	root.size = Vector2i(1600, 900)
	clear_directory(TEST_DIRECTORY)
	var state: Dictionary = await test_replay_founds_the_same_town()
	await test_start_menu_offers_the_latest_start(state)
	clear_directory(TEST_DIRECTORY)

	if failure_count > 0:
		push_error("Replay start validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Replay start validation passed.")
	quit()

func test_replay_founds_the_same_town() -> Dictionary:
	var original: Node2D = await make_main({"world_seed": WORLD_SEED}, 20261116)
	await enter_frontier(original)
	for _day in range(DAYS_BEFORE_FOUNDING):
		original.run_simulation_day()
	var site: Vector2i = middle_site(original)
	original.set_pending_founding_tile(site)
	_check(original.found_player_city_at_pending_site(), "the first game should found its town")
	for _day in range(DAYS_AFTER_FOUNDING):
		original.run_simulation_day()
	var state: Dictionary = GameState.capture(original)
	var replay: Dictionary = GameState.get_replay(state)
	_check(not replay.is_empty() and replay["tile"] == site and int(replay["founding_days"]) == DAYS_BEFORE_FOUNDING, "the save gives the town's start: %s" % str(replay))
	var unfounded: Node2D = await make_main({"world_seed": WORLD_SEED}, 1)
	await enter_frontier(unfounded)
	_check(GameState.get_replay(GameState.capture(unfounded)).is_empty(), "a game with no town has no start to replay")
	await free_main(unfounded)

	# Another draw of the game's random numbers, so only the replay can give the same founders.
	var replayed: Node2D = await make_main({"world_seed": WORLD_SEED, "pending_replay": replay}, 99)
	_check(replayed.world_calendar.total_days_elapsed == DAYS_BEFORE_FOUNDING, "the replay starts on the founding day")
	_check(replayed.neighbourhood_origin == original.neighbourhood_origin, "the neighbourhood is where it was")
	_check(replayed.pending_founding_tile == site and replayed.founding_dialog.is_open(), "the replay waits at the founding window for the same site")
	# Chosen again like the trades: the first town was founded without the window, so with no load.
	replayed.founding_dialog.wagon_load = FoundingLoad.NONE
	replayed.choose_company({})
	_check(replayed.simulation_clock.is_paused, "with time stopped")
	var founders: Array = replayed.pending_founders.map(func(h: Household) -> Dictionary: return SaveCodec.capture(h))
	replayed.set_pending_founding_tile(other_site(replayed, site))
	replayed.set_pending_founding_tile(site)
	_check(replayed.pending_founders.map(func(h: Household) -> Dictionary: return SaveCodec.capture(h)) == founders, "going back to the site gives the same founders")
	# The camera at rest by the neighbourhood's corner would move it in an ordinary game.
	replayed.region_map_view.focus_on_global_tile(Vector2(replayed.local_to_global_tile(Vector2i.ONE)), MainScript.REGION_ENTRY_ZOOM)
	await create_timer(MainScript.NEIGHBOURHOOD_FOLLOW_REST_MSEC / 1000.0 + 0.3).timeout
	await settle()
	replayed.follow_camera_with_neighbourhood()
	_check(replayed.neighbourhood_origin == original.neighbourhood_origin and not replayed.is_neighbourhood_pending(), "looking around before founding leaves the neighbourhood in place")
	var elsewhere: Node2D = await make_main({"world_seed": WORLD_SEED, "pending_replay": replay}, 99)
	elsewhere.place_neighbourhood(elsewhere.local_to_global_tile(MainScript.NEIGHBOURHOOD_SIZE * 2))
	_check(elsewhere.pending_replay.is_empty(), "moving the neighbourhood elsewhere leaves the replay")
	await free_main(elsewhere)

	_check(replayed.found_player_city_at_pending_site(), "the replay should found its town")
	for _day in range(DAYS_AFTER_FOUNDING):
		replayed.run_simulation_day()
	var town: Dictionary = GameState.capture_city(original.cities[original.get_player_city_index()])
	var again: Dictionary = GameState.capture_city(replayed.cities[replayed.get_player_city_index()])
	_check(again == town, "founded the same way, the town plays as the first did: " + first_difference(town, again))
	_check(replayed.world_calendar.get_formatted_date() == original.world_calendar.get_formatted_date(), "on the same dates")
	await free_main(original)
	await free_main(replayed)
	return state

func test_start_menu_offers_the_latest_start(state: Dictionary) -> void:
	var app: Node = AppScript.new()
	app.store = SaveStore.new(TEST_DIRECTORY.path_join("app"))
	root.add_child(app)
	await settle()
	_check(find_button(app.menu, "Play the last town's start again").disabled, "with no save there is no start to play again")
	var header: Dictionary = {"format": GameState.FORMAT, "name": "First run", "saved_unix": 1, "world_seed": WORLD_SEED, "authored_world": false, "date": "", "place": "Player Town", "population": 18}
	_check(app.store.write("First run", header, state) == OK, "the first run should save")
	app.menu.show_start()
	_check(not find_button(app.menu, "Play the last town's start again").disabled, "the start menu offers the latest save's start")
	await app.replay_start()
	await settle()
	var replay: Dictionary = GameState.get_replay(state)
	_check(app.game != null and app.game.world_map_data.world_seed == WORLD_SEED and app.game.pending_founding_tile == replay["tile"], "and plays it again")
	app.open_menu()
	_check(find_button(app.menu, "Play this start again").disabled, "before founding, the game has no start of its own to play again")
	app.close_game()
	app.queue_free()
	await settle()

# --- Helpers -------------------------------------------------------------------------------------

func make_main(settings: Dictionary, random_seed: int) -> Node2D:
	var main: Node2D = MainScript.new()
	for key: String in settings:
		main.set(key, settings[key])
	root.add_child(main)
	main.rng.seed = random_seed
	await settle()
	return main

func free_main(main: Node2D) -> void:
	main.queue_free()
	await settle()

func enter_frontier(main: Node2D) -> void:
	for region: WorldMapData.Region in main.world_map_data.regions:
		if region.owner_kingdom_id == -1 and not main.world_map_data.get_settlements_in_region(region.id).is_empty():
			main.world_map_view.request_region_entry(region.id)
			break
	main.wait_for_neighbourhood_job()
	await settle()

func middle_site(main: Node2D) -> Vector2i:
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var site: Vector2i = main.region_founding_sites[0]
	for tile: Vector2i in main.region_founding_sites:
		if Vector2(tile).distance_to(middle) < Vector2(site).distance_to(middle):
			site = tile
	return site

func other_site(main: Node2D, site: Vector2i) -> Vector2i:
	for tile: Vector2i in main.region_founding_sites:
		if tile != site:
			return tile
	return site

func find_button(node: Node, text: String) -> Button:
	for child: Node in node.find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child
	push_error("no button " + text)
	return Button.new()

func first_difference(a: Variant, b: Variant, path: String = "") -> String:
	if typeof(a) != typeof(b):
		return path + " (type)"
	if a is Dictionary:
		for key: Variant in a:
			if not (b as Dictionary).has(key):
				return "%s.%s (missing)" % [path, key]
			var inner: String = first_difference(a[key], b[key], "%s.%s" % [path, key])
			if inner != "":
				return inner
		return ""
	if a is Array:
		if (a as Array).size() != (b as Array).size():
			return path + " (size)"
		for i in range((a as Array).size()):
			var inner: String = first_difference(a[i], b[i], "%s[%d]" % [path, i])
			if inner != "":
				return inner
		return ""
	return "" if a == b else "%s: %s vs %s" % [path, str(a), str(b)]

func clear_directory(path: String) -> void:
	for directory: String in [path.path_join("app"), path]:
		if not DirAccess.dir_exists_absolute(directory):
			continue
		for file_name: String in DirAccess.get_files_at(directory):
			DirAccess.remove_absolute(directory.path_join(file_name))
		DirAccess.remove_absolute(directory)

func settle() -> void:
	for _frame in range(3):
		await process_frame

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
