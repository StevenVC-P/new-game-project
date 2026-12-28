extends SceneTree

# Saves made by earlier versions (tests/old_saves), one kept from each milestone: each must still load, play on for two
# months, save and load again as it stands, and from there play on exactly as the game that was never closed. A file here is never replaced: a change that can't read one has to learn to.
#   --from=<file.save>  does the same with a save from elsewhere, such as a late realm

const SAVES: String = "res://tests/old_saves"
const DAYS: int = 65
const MiddleYearsTest = preload("res://tests/middle_years_save_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func run() -> void:
	var store: SaveStore = SaveStore.new()
	var names: Array = Array(DirAccess.get_files_at(SAVES)).filter(func(name: String) -> bool: return name.ends_with(".save"))
	_check(not names.is_empty(), "there are old saves to load")
	names = names.map(func(name: String) -> String: return SAVES.path_join(name))
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--from="):
			names = [argument.trim_prefix("--from=")]
	for path: String in names:
		var name: String = path.get_file()
		var state: Dictionary = store.read_state(path)
		_check(not state.is_empty(), "%s can be read" % name)
		if state.is_empty():
			continue
		var main: Node = await open(state)
		var people: int = count(main)
		var generation: int = WorldMaker.generation_of(state)
		_check(main.world_generation == generation and main.world_map_data.generation == generation, "%s: it opens on its own kind of planet (%d)" % [name, generation])
		_check(int(GameState.capture(main)["world_generation"]) == generation, "%s: and is saved as on that one" % name)
		_check(people > 0 and people == count_saved(state), "%s: everyone is there (%d)" % [name, people])
		for _day in range(DAYS):
			main.run_simulation_day()
		_check(count(main) > 0, "%s: it plays on" % name)
		var on: Dictionary = bytes_to_var(var_to_bytes(GameState.capture(main)))
		for _day in range(DAYS):
			main.run_simulation_day()
		var never_closed: Array = GameState.capture(main)["cities"]
		close(main)
		var again: Node = await open(on)
		_check(var_to_bytes(GameState.capture(again)["cities"]) == var_to_bytes(on["cities"]), "%s: and saves again" % name)
		for _day in range(DAYS):
			again.run_simulation_day()
		var reopened: Array = GameState.capture(again)["cities"]
		_check(var_to_bytes(reopened) == var_to_bytes(never_closed), "%s: and plays on as if it had never been closed: %s" % [name, MiddleYearsTest.find_difference(never_closed, reopened, "cities")])
		close(again)
		print("%s: %d people in %d towns" % [name, people, (state["cities"] as Array).size()])
	if failure_count > 0:
		push_error("Old saves validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Old saves validation passed.")
	quit()

func open(state: Dictionary) -> Node:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = bool(state["authored_world"])
	main.world_seed = int(state["world_seed"])
	main.pending_save_state = state
	root.add_child(main)
	for _frame in range(5):
		await process_frame
	return main

func close(main: Node) -> void:
	if main.regional_terrain != null:
		main.regional_terrain.wait_for_tasks()
	root.remove_child(main)
	main.free()

func count(main: Node) -> int:
	return main.cities.reduce(func(sum: int, city: City) -> int: return sum + city.households.size(), 0)

func count_saved(state: Dictionary) -> int:
	return (state["cities"] as Array).reduce(func(sum: int, city: Dictionary) -> int: return sum + (city["households"] as Array).size(), 0)
