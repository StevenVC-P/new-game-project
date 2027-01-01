extends "res://tests/visual/people_capture.gd"

# The designs for the town's people side by side (TownFolkDesigns): each on its own sheet, on the same street of a saved town
# at two distances, and a few moments of them walking there.
#   scripts/dev/godot_run.ps1 tests/visual/people_designs_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

const MOMENTS: int = 24

class Line extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 400, 200), Color(0.47, 0.58, 0.35))
		var greens: Array[Color] = [Color(0.40, 0.55, 0.32), Color(0.62, 0.38, 0.26), Color(0.42, 0.44, 0.62)]
		# The family, then people at their work, then the same in winter and from the other sides.
		var cast: Array = [
			[0, 0, 1, 0, 3, false, false], [1, 0, 3, 0, 9, false, false], [2, 0, 1, 0, 5, false, false], [2, 2, 1, 0, 8, false, false], [3, 0, 0, 0, 6, false, false], [4, 2, 1, 0, 10, false, false],
			[0, 2, 1, TownFolkPainter.HOE, 3, false, true], [1, 2, 3, TownFolkPainter.PAILS, 14, false, false], [0, 3, 1, TownFolkPainter.AXE, 22, false, false], [0, 2, 3, TownFolkPainter.SACK, 30, false, false], [1, 0, 1, TownFolkPainter.BASKET, 17, false, false], [0, 2, 1, TownFolkPainter.CART_LOGS, 15, false, false],
			[0, 1, 1, 0, 3, false, false], [1, 1, 3, 0, 9, false, false], [0, 2, 1, 0, 21, true, false], [1, 0, 1, 0, 9, true, false], [0, 2, 3, TownFolkPainter.PICK, 7, false, true], [1, 3, 1, TownFolkPainter.FIREWOOD, 12, false, false]]
		for index: int in cast.size():
			var one: Array = cast[index]
			var look: int = TownFolkPainter.get_look(one[0], one[1], one[2], one[3], one[4], one[5], one[6], true)
			var figure: Array = TownFolkPainter.get_figure(look, greens[index % 3])
			var at: Vector2 = Vector2(7.0 + index % 6 * 10.5 + (4.0 if index == 11 else 0.0), 9.0 + index / 6 * 9.5)
			var points: PackedVector2Array = Transform2D(0.0, at) * (figure[0] as PackedVector2Array)
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), TownFolkPainter.get_corners(points.size()), points, figure[1])

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var state: Dictionary = SaveStore.new().read_state(path)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(state.get("authored_world", false))
	main.world_seed = int(state.get("world_seed", 0))
	main.pending_save_state = state
	root.add_child(main)
	await wait(60)
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	main.city_walker_time = 3.4
	await wait(30)
	var view: TownMapView = main.town_map_view
	view.look_at_homes()
	# Smooth edges or not, and what they cost the card.
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var busy: Array = await find_crowd(view)
	print("DESIGNS %d people in one picture at %s, moment %.1f" % busy)
	TownFolkPainter.design = 6
	TownFolkPainter.meshes.clear()
	for smooth: Viewport.MSAA in [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]:
		root.msaa_2d = smooth
		view.focus_on(busy[1], 4.0)
		main.city_walker_time = busy[2]
		await shot("smooth_%d" % smooth)
		for zoom: float in [1.5, 6.0]:
			view.focus_on(busy[1], zoom)
			await wait(60)
			var gpu: float = 0.0
			for _frame: int in 120:
				await process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			print("DESIGNS smoothing %d, zoom %.1f: gpu %.2f ms" % [smooth, zoom, gpu / 120.0])
	for design: int in 7:
		TownFolkPainter.design = design
		TownFolkPainter.meshes.clear()
		for zoom: float in [2.4, 6.0]:
			view.focus_on(busy[1], zoom)
			main.city_walker_time = busy[2]
			await shot("town_%d_%.1f" % [design, zoom])
		for moment: int in MOMENTS:
			main.city_walker_time = busy[2] + moment * 0.11
			view.overlay_layer.sheets[TownOverlayLayer.WALKERS].stride = moment * 0.11
			await wait(3)
			root.get_texture().get_image().save_png("%s/walk_%d_%02d.png" % [folder, design, moment])
	root.msaa_2d = Viewport.MSAA_4X
	main.visible = false
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var above: CanvasLayer = CanvasLayer.new()
	above.layer = 100
	root.add_child(above)
	var line: Line = Line.new()
	line.scale = Vector2(17.0, 17.0)
	above.add_child(line)
	for design: int in 7:
		TownFolkPainter.design = design
		line.queue_redraw()
		await shot("sheet_%d" % design)
	quit()

# The moment and place with the most people in one picture: [how many, where, when].
func find_crowd(view: TownMapView) -> Array:
	var best: Array = [0, Vector2.ZERO, 0.0]
	view.reset_camera()
	for moment: int in 40:
		main.city_walker_time = moment * 0.35
		await wait(3)
		var people: Array = view.overlay_layer.sheets[TownOverlayLayer.WALKERS].shown_figures
		for one: Array in people:
			var window: Rect2 = Rect2((one[1] as Vector2) - Vector2(60.0, 32.0), Vector2(120.0, 64.0))
			var near: Array = people.filter(func(other: Array) -> bool: return window.has_point(other[1]))
			if near.size() > int(best[0]):
				best = [near.size(), window.get_center(), main.city_walker_time]
	return best
