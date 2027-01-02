extends SceneTree

# A saved game as its player last saw it, for looking at what a playtest was about: the whole town, its heart and its
# ways close to, and what the strip says with each kind in hand. Reads the copy it is given and never writes it.
#   scripts/dev/godot_run.ps1 tests/visual/playtest_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"
# With "fresh" for the save it founds a town of its own, planned by the player, and shows its first day.

var main: Node2D
var folder: String = "user://playtest"

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = ""
	var is_fresh: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		elif argument == "fresh":
			is_fresh = true
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var state: Dictionary = {} if is_fresh else SaveStore.new().read_state(path)
	if state.is_empty() and not is_fresh:
		print("PLAYTEST: no save at %s" % path)
		quit(1)
		return
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(state.get("authored_world", is_fresh))
	if not is_fresh:
		main.world_seed = int(state.get("world_seed", 0))
		main.pending_save_state = state
	root.add_child(main)
	await wait(60)
	if is_fresh:
		await found_town()
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	await wait(30)
	var view: TownMapView = find_view(main)
	view.reset_camera()
	await shot("whole")
	view.look_at_homes()
	await shot("homes")
	var homes: Vector2 = view.camera_center
	view.focus_on(homes, 3.4)
	await shot("near")
	if WhoPlans.is_planned(main.get_player_city()):
		view.focus_on(homes, 2.2)
		for kind: String in ["house", "farm", "woodcutter"]:
			main.build_strip.kind = kind
			await shot("hand_%s" % kind)
	quit()

func found_town() -> void:
	main.world_map_view.request_region_entry(main.world_map_data.find_region_by_name("Meander Plains").id)
	main.wait_for_neighbourhood_job()
	await wait(60)
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	main.apply_region_action({"action": "open_founding_dialog"})
	main.apply_region_action({"action": "found_player_city", "planner": WhoPlans.PLAYER})
	await wait(60)

func find_view(node: Node) -> TownMapView:
	if node is TownMapView:
		return node
	for child: Node in node.get_children():
		var found: TownMapView = find_view(child)
		if found != null:
			return found
	return null

func shot(label: String) -> void:
	await wait(40)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
