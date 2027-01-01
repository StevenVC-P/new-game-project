extends "res://tests/visual/town_map_capture.gd"

# Screenshots of a town with quarters beside it, from its first to a great city's thirty (QuarterPlan, TownQuartersLayer).
# Needs a real window: scripts/dev/godot_run.ps1 tests/visual/quarters_capture.gd -Windowed -ScriptArgs "<output_dir>"

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	output_dir = args[0] if args.size() > 0 else "user://quarters_capture"
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	world = FixedWorldDefinition.build()
	terrain = RegionalTerrain.new(world)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	view = TownMapView.new()
	layer.add_child(view)
	view.set_screen_rect(MAP_RECT)
	var sites: Dictionary = find_showcase_sites()
	var layer_of: TownQuartersLayer = view.quarters_layer
	for label: String in ["river", "woods", "cold"]:
		if not sites.has(label):
			continue
		var site: Vector2i = sites[label]["site"]
		layer_of.land_source = func(_town: City, offset: Vector2i, land_size: Vector2i) -> Array:
			return LocalCityMapGenerator.new(land_size.x, land_size.y).generate_base_from_terrain(terrain, site + offset, sites[label]["climate"])
		var town: City = make_town(sites[label])
		StandInPlayerScript.new().play(town, {}, 360)
		town.quarters = {}
		TownQuarters.turn_on(town)
		await show_town(town)
		await settle(town, [["e", 0]])
		await shot("%s_marked_out" % label)
		await settle(town, [["e", 90]])
		await shot("%s_one" % label)
		view.focus_on(layer_of.shown_plan.centers[0] * TownMapStyle.TILE, 2.6)
		await shot("%s_one_near" % label)
		if label == "river":
			# The same people dressed for each climate (TownFolkDress).
			var own: Dictionary = view.climate
			var clime: int = 0
			for climate: Array in [["temperate", 0.55], ["cold", 0.22], ["temperate", 0.72], ["arid", 0.45], ["arid", 0.8], ["tropical", 0.88]]:
				view.climate = {"family": climate[0], "temperature": climate[1], "tree_temperature": climate[1], "moisture": 0.5}
				view.focus_on(layer_of.shown_plan.centers[0] * TownMapStyle.TILE, 5.0)
				# The layer takes turns with the others, so it may be some frames before it looks.
				for _frame: int in 30:
					await process_frame
				await shot("people_%s" % TownFolkDress.CLIMES[clime])
				clime += 1
			view.climate = own
		view.focus_on(Vector2(view.map_size.x, view.map_size.y * 0.5) * TownMapStyle.TILE, 2.0)
		await shot("%s_edge" % label)
		view.reset_camera()
		await settle(town, [["e", 700], ["n", 400], ["s", 250], ["n", 60]])
		await shot("%s_four" % label)
		await burn(town, label)
		await raise_works(town, label)
		if label == "river":
			var many: Array = []
			for index: int in 30:
				many.append([TownQuarters.SIDES[index % 4], 9000])
			await settle(town, many)
			await shot("great_city")
			view.focus_on(Vector2(view.map_size.x * 0.5, 0.0) * TownMapStyle.TILE, 1.0)
			await shot("great_city_mid")
			await measure("great city")
	terrain.wait_for_tasks()
	quit()

# A quarter with a fire still smoking, then the same ground half a year on.
func burn(town: City, label: String) -> void:
	var quarter: Dictionary = town.quarters["list"][0]
	quarter["burnt"] = {"day": town.construction.day, "homes": 90, "share": 0.13}
	view.quarters_layer.finish_now()
	await shot("%s_fire" % label)
	view.focus_on(view.quarters_layer.shown_plan.centers[0] * TownMapStyle.TILE, 1.8)
	await shot("%s_fire_near" % label)
	quarter["burnt"]["day"] = town.construction.day - 150
	view.quarters_layer.finish_now()
	await shot("%s_fire_later" % label)
	quarter.erase("burnt")
	view.reset_camera()

# The great works on a town of eight quarters: finished, then half built, then a quarter with fever.
func raise_works(town: City, label: String) -> void:
	await settle(town, [["e", 900], ["n", 700], ["s", 500], ["w", 600], ["n", 400], ["s", 400], ["e", 300], ["n", 200]])
	GreatWorks.turn_on(town)
	town.works["list"] = []
	var river: String = "e"
	for side: String in TownQuarters.SIDES:
		if bool(TownQuarters.get_ground(town, side)["river"]):
			river = side
	var used: Array[int] = []
	for id: String in ["walls", "bridge", "quay", "shrine", "granary", "college", "conduit"]:
		for quarter: Dictionary in TownQuarters.get_list(town):
			if used.has(int(quarter["id"])) or id in ["bridge", "quay"] and quarter["side"] != river and not used.is_empty() and TownQuarters.get_list(town).any(func(one: Dictionary) -> bool: return one["side"] == river and not used.has(int(one["id"]))):
				continue
			var work: Dictionary = {"id": id, "quarter": int(quarter["id"]), "side": quarter["side"], "begun": 0, "done": 1, "given": {}, "master": -1, "name": id, "lean": 0}
			if id == "walls":
				work["round"] = [1, 2, 3, 4]
			else:
				used.append(int(quarter["id"]))
			town.works["list"].append(work)
			break
	view.quarters_layer.finish_now()
	view.reset_camera()
	await shot("%s_works" % label)
	for site: Dictionary in view.quarters_layer.shown_plan.works:
		view.focus_on(site["at"] * TownMapStyle.TILE, 3.4)
		await shot("%s_work_%s" % [label, site["id"]])
	if not view.quarters_layer.shown_plan.gates.is_empty():
		view.focus_on(view.quarters_layer.shown_plan.gates[0] * TownMapStyle.TILE, 2.4)
		await shot("%s_work_gate" % label)
	for work: Dictionary in town.works["list"]:
		work["done"] = -1
		for good: String in GreatWorks.WORKS[work["id"]]["cost"]:
			work["given"][good] = float(GreatWorks.WORKS[work["id"]]["cost"][good]) * 0.55
	town.quarters["list"][0]["fever"] = 3
	view.quarters_layer.finish_now()
	view.focus_on(view.quarters_layer.shown_plan.centers[1] * TownMapStyle.TILE, 1.5)
	await shot("%s_works_half" % label)
	for site: Dictionary in view.quarters_layer.shown_plan.works:
		view.focus_on(site["at"] * TownMapStyle.TILE, 3.4)
		await shot("%s_half_%s" % [label, site["id"]])
	town.quarters["list"][0]["fever"] = 0
	town.works["list"] = []

# Quarters of so many families each, as they would come to live there, and the frames it takes to draw them.
func settle(town: City, rows: Array) -> void:
	var trades: Array[String] = ["fields", "fields", "fields", "woods", "tools", "cloth", "stone", "herds", "crafts"]
	town.quarters["list"] = []
	for row: Array in rows:
		var quarter: Dictionary = TownQuarters.add(town, row[0])
		quarter["homes"] = row[1]
		for index: int in trades.size():
			var cohort: Dictionary = TownQuarters.get_cohort(quarter, trades[index])
			var families: int = int(row[1]) / trades.size() + (int(row[1]) % trades.size() if index == 0 else 0)
			cohort["stages"][1] = [cohort["stages"][1][0] + families, families, families, 0]
			cohort["rung"] = float(cohort["rung"]) + families * (0.4 if int(row[1]) < 200 else 1.2)
	view.quarters_layer.checked_day = -1
	var worst: int = 0
	var frames: int = 0
	while frames < 3 or view.quarters_layer.shown_signature != view.quarters_layer.wanted_signature:
		var started: int = Time.get_ticks_usec()
		view.quarters_layer.advance()
		worst = maxi(worst, Time.get_ticks_usec() - started)
		frames += 1
		await process_frame
	print("[CAPTURE] %d quarters: %d frames, worst %.1f ms, %d pictures, board %s" % [rows.size(), frames, worst / 1000.0, view.quarters_layer.shown_plan.sprite_count, str(view.quarters_layer.shown_plan.size)])
