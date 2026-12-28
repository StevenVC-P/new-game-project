extends "res://tests/visual/quarters_capture.gd"

# A great city of a million (thirty quarters of nine thousand families) as the town's own map draws it: how long it takes
# to open, the longest frame meanwhile, and the frames looking at all of it, at a district and at one street
# (DEFINITION_OF_DONE, line 9).
#   .\scripts\dev\godot_run.ps1 tests/benchmarks/great_city_bench.gd -Windowed -Filter CITY

const LOOKS: Dictionary = {"the whole city": 0.0, "a district": 1.0, "a few streets": 2.0, "one street": 4.0}
const FRAMES: int = 150

func run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	world = FixedWorldDefinition.build()
	terrain = RegionalTerrain.new(world)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	view = TownMapView.new()
	layer.add_child(view)
	view.set_screen_rect(MAP_RECT)
	var place: Dictionary = find_showcase_sites()["river"]
	view.quarters_layer.land_source = func(_town: City, offset: Vector2i, land_size: Vector2i) -> Array:
		return LocalCityMapGenerator.new(land_size.x, land_size.y).generate_base_from_terrain(terrain, place["site"] + offset, place["climate"])
	var town: City = make_town(place)
	StandInPlayerScript.new().play(town, {}, 360)
	town.quarters = {}
	TownQuarters.turn_on(town)
	await show_town(town)
	await look("the town alone, whole", 0.0)
	await look("the town alone, one street", 4.0)
	var rows: Array = []
	for index: int in 30:
		rows.append([TownQuarters.SIDES[index % 4], 9000])
	var began: int = Time.get_ticks_msec()
	await settle(town, rows)
	print("[CITY] opened in %.1f s: %d people" % [float(Time.get_ticks_msec() - began) / 1000.0, TownQuarters.get_people(town)])
	for name: String in LOOKS:
		await look(name, LOOKS[name])
	print("[CITY] video memory %.0f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	terrain.wait_for_tasks()
	quit()

# At the middle of the first quarter, or at the whole board with a zoom of 0.
func look(name: String, zoom: float) -> void:
	if zoom <= 0.0:
		view.reset_camera()
	else:
		var plan: QuarterPlan = view.quarters_layer.shown_plan
		view.focus_on((plan.centers[0] if plan != null else Vector2(view.map_size) * 0.5) * TownMapStyle.TILE, zoom)
	for _frame in 20:
		await process_frame
	var viewport: RID = root.get_viewport_rid()
	var whole: Array[float] = []
	var scripts: Array[float] = []
	var drawing: Array[float] = []
	var card: Array[float] = []
	for _frame in FRAMES:
		var from: int = Time.get_ticks_usec()
		await process_frame
		whole.append(float(Time.get_ticks_usec() - from) / 1000.0)
		scripts.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		drawing.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
	for list: Array[float] in [whole, scripts, drawing, card]:
		list.sort()
	print("[CITY] %s: middle frame %.1f ms, worst %.1f; scripts %.1f, drawing %.1f, the graphics card %.1f" % [name, whole[FRAMES / 2], whole.back(), scripts[FRAMES / 2], drawing[FRAMES / 2], card[FRAMES / 2]])
