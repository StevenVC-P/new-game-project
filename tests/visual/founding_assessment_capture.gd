extends SceneTree

# The founding window with the site's assessment (sprint GEO1b): enter a region, look at one site,
# then another, and capture the window for the second, which compares with the first, with the
# trades hidden and shown. Needs a real window:
#   .\scripts\dev\godot_run.ps1 tests/visual/founding_assessment_capture.gd -Windowed -ScriptArgs "<output_dir>"

const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const REGION_NAME: String = "Meander Plains"

var output_dir: String = "user://founding_assessment_capture"

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var main: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	await settle(main)
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name(REGION_NAME)
	var settlement: WorldMapData.Settlement = main.world_map_data.get_settlements_in_region(region.id)[0]
	main.world_map_view.focus_on(settlement.position, WorldMapStyle.MAX_ZOOM)
	await settle(main)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_UP
	event.pressed = true
	event.position = main.world_map_view.map_screen_rect().get_center()
	event.global_position = event.position
	root.push_input(event)
	await settle(main)
	main.region_map_view.focus_on_global_tile(main.region_map_view.camera_global_tile(), main.REGION_ENTRY_ZOOM)
	await settle(main)
	var sites: Array[Vector2i] = two_sites(main)
	if sites.size() < 2:
		push_error("no two founding sites in view")
		quit(1)
		return
	main.set_pending_founding_tile(sites[0])
	main.set_pending_founding_tile(sites[1])
	print("[CAPTURE] sites ", sites, "\n", "\n".join(main.pending_site_meaning.map(func(entry: Dictionary) -> String: return str(entry["text"]))))
	main.apply_region_action({"action": "open_founding_dialog"})
	main.queue_redraw()
	await settle(main)
	await shot("geo1b_founding_window")
	main.apply_region_action({"action": "choose_families_carefully"})
	main.queue_redraw()
	await settle(main)
	await shot("geo1b_founding_window_trades")
	main.regional_terrain.wait_for_tasks()
	quit()

# Two valid sites near the middle, far enough apart to differ.
func two_sites(main: Node2D) -> Array[Vector2i]:
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var near: Array[Vector2i] = []
	for tile: Vector2i in main.region_founding_sites:
		if Vector2(tile).distance_to(middle) <= 30.0:
			near.append(tile)
	var found: Array[Vector2i] = []
	if near.is_empty():
		return found
	found.append(near[0])
	for tile: Vector2i in near:
		if Vector2(tile).distance_to(Vector2(near[0])) >= 12.0:
			found.append(tile)
			break
	return found

func settle(main: Node2D) -> void:
	for _frame in range(6):
		await process_frame
	var deadline: int = Time.get_ticks_msec() + 20000
	while main.current_view == main.VIEW_REGION and main.region_map_view.streamer != null and not main.region_map_view.streamer.is_ready() and Time.get_ticks_msec() < deadline:
		await process_frame
	for _frame in range(3):
		await process_frame

func shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = output_dir.path_join(shot_name + ".png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("[CAPTURE] ", path)
