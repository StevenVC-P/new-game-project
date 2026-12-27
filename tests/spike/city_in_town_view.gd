extends SceneTree

# M0's second cheap check (docs/DEFINITION_OF_DONE.md): can the real town view, in the running game, draw a city of
# a million? The drawing is map scale proving test 2's (docs/MAP_SCALE_ARCHITECTURE.md), measured then in a view of
# its own. Here it hangs under TownMapView's own map_root, round a founded town that goes on living at 10x with its
# panel and people drawn. The land is plain noise: land making was measured before and isn't the question.
#
#   .\scripts\dev\godot_run.ps1 tests/spike/city_in_town_view.gd -Windowed -ScriptArgs "--people=1000000 --out=<dir>" -Filter '\[CITY\]'

const SIDE: int = 2048
const SAMPLE_SECONDS: float = 6.0

var people: int = 1000000
var folder: String = "user://city_in_town_view"

func _init() -> void:
	call_deferred("run")
	create_timer(600.0).timeout.connect(func() -> void: quit(1))

func say(line: String) -> void:
	print("[CITY] " + line)

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--people="):
			people = int(argument.trim_prefix("--people="))
		elif argument.begins_with("--out="):
			folder = argument.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Meander Plains").id)
	main.wait_for_neighbourhood_job()
	for _frame in range(10):
		await process_frame
	main.set_pending_founding_tile(main.region_founding_sites[0])
	if not main.found_player_city_at_pending_site():
		push_error("no town could be founded")
		quit(1)
		return
	for _day in range(60):
		main.run_simulation_day()
	main.auto_pause_decisions = false
	main.simulation_clock.is_paused = false
	main.simulation_clock.set_speed_by_index(main.simulation_clock.speed_options.size() - 1)
	var view: TownMapView = main.town_map_view
	await sample("the town alone")

	var started: int = Time.get_ticks_msec()
	var state: SpikeSettlement = make_city(view.climate)
	say("%d people grown in %d ms: %d buildings on %s tiles" % [people, Time.get_ticks_msec() - started, state.building_count(), state.size])
	var lookup: Dictionary = {}
	var baking: SubViewport = SpikeCityView.start_atlas(root, state.kinds, state.climate, lookup)
	for _frame in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var atlas: Texture2D = SpikeCityView.finish_atlas(baking)
	started = Time.get_ticks_msec()
	var city: SpikeCityView = SpikeCityView.new()
	city.atlas_lookup = lookup
	city.open_settlement(state, atlas)
	city.build_walkers(50000)
	# Under the town's own camera and beneath its layers, with the town at the city's heart.
	city.remove_child(city.map_root)
	view.map_root.add_child(city.map_root)
	view.map_root.move_child(city.map_root, 0)
	city.map_root.position = -(Vector2(state.size) * 0.5 - Vector2(view.map_size) * 0.5).floor() * TownMapStyle.TILE
	say("opened in %d ms, %d pictures placed" % [Time.get_ticks_msec() - started, city.instances])
	# The view holds its camera to the town's own map; M4 widens that. Here the camera is set by hand.
	view.set_process(false)
	var middle: Vector2 = view.map_extent() * 0.5
	for look: Array in [["street", 2.5], ["town", 1.0], ["districts", 0.35], ["whole city", 1080.0 / (SIDE * TownMapStyle.TILE)]]:
		var zoom: float = look[1]
		view.map_root.scale = Vector2(zoom, zoom)
		view.map_root.position = (view.screen_rect.get_center() - middle * zoom).round()
		city.ground_material.set_shader_parameter("zoom", zoom)
		await sample("a city of %d, %s (zoom %.2f)" % [people, look[0], zoom])
		root.get_texture().get_image().save_png(folder.path_join("city_%s.png" % str(look[0]).replace(" ", "_")))
	say("video memory %.0f MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))
	main.regional_terrain.wait_for_tasks()
	quit()

func make_city(climate: Dictionary) -> SpikeSettlement:
	var state: SpikeSettlement = SpikeSettlement.new()
	state.size = Vector2i(SIDE, SIDE)
	state.climate = climate
	state.flags.resize(SIDE * SIDE)
	state.resources.resize(SIDE * SIDE)
	state.occupied.resize(SIDE * SIDE)
	var woods: FastNoiseLite = FastNoiseLite.new()
	woods.seed = 7
	woods.frequency = 0.01
	for y in range(SIDE):
		var river: int = int(SIDE * 0.62 + sin(y * 0.004) * 140.0 + sin(y * 0.021) * 22.0)
		for x in range(SIDE):
			var value: int = 0
			if absi(x - river) < 9:
				value = SpikeSettlement.WATER
			else:
				var wooded: float = woods.get_noise_2d(x, y)
				value = SpikeSettlement.FERTILE if wooded < 0.05 else 0
				if wooded > 0.12 and (x * 31 + y * 17) % 3 != 0:
					value |= SpikeSettlement.TREES
			state.flags[y * SIDE + x] = value
	state.grow(people)
	return state

func sample(label: String) -> void:
	for _frame in range(8):
		await process_frame
	var frames: Array[float] = []
	var began: int = Time.get_ticks_usec()
	var last: int = began
	while Time.get_ticks_usec() - began < SAMPLE_SECONDS * 1000000.0:
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	frames.sort()
	say("%s: frame %.1f ms in the middle, %.1f for the worst in 20, %.1f worst; %d draw calls" % [label, frames[frames.size() / 2], frames[int(frames.size() * 0.95)], frames[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
