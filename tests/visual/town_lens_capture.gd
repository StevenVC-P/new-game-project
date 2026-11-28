extends SceneTree

# Screenshots of the town map's lenses in the real game (docs/TOWN_MAP.md, Lenses): a town founded
# through main.gd and grown a year by the stand-in player, then the plain map and each of the five
# lenses at 1600x900, pressed in turn with the lens key. Needs a window (no --headless):
#
#   & (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/town_lens_capture.gd -- <output_dir>

const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")

var output_dir: String = "user://town_lens_capture"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.on_world_region_entry_requested(region.id)
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var site: Vector2i = main.region_founding_sites[0]
	for tile: Vector2i in main.region_founding_sites:
		if Vector2(tile).distance_to(middle) < Vector2(site).distance_to(middle):
			site = tile
	main.set_pending_founding_tile(site)
	main.found_player_city_at_pending_site()
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	StandInPlayerScript.new().play(town, {}, 360)
	main.get_viewport().warp_mouse(Vector2(4.0, 4.0))
	await shot("plain")
	var lens: String = ""
	for _press in range(TownLenses.ORDER.size()):
		lens = TownLenses.next_lens(lens)
		main.town_lens = lens
		await shot("lens_" + lens)
		print("[LENS] ", lens, ": ", TownLenses.get_summary(town, lens))
	main.regional_terrain.wait_for_tasks()
	quit()

func shot(shot_name: String) -> void:
	main.queue_redraw()
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = output_dir.path_join(shot_name + ".png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("[CAPTURE] ", path)
