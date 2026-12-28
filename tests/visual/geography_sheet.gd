extends SceneTree

# The bare land of many generated worlds on one sheet, to judge at a glance how they differ and whether they look like
# places: height, cover, drainage. Works headless (it paints pixels, it doesn't render the atlas).
#   .\scripts\dev\godot_run.ps1 tests/visual/geography_sheet.gd -ScriptArgs "<file.png> seeds=1-20 columns=5 height=768"

func _init() -> void:
	var out: String = "user://geography_sheet.png"
	var seeds: Array[int] = []
	var columns: int = 5
	var height: int = AtlasWorldGenerator.TERRAIN_SIZE.y
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="):
			for part: String in arg.trim_prefix("seeds=").split(","):
				var ends: PackedStringArray = part.split("-")
				for one: int in range(int(ends[0]), int(ends[-1]) + 1):
					seeds.append(one)
		elif arg.begins_with("columns="):
			columns = int(arg.trim_prefix("columns="))
		elif arg.begins_with("height="):
			height = int(arg.trim_prefix("height="))
		else:
			out = arg
	var size: Vector2i = Vector2i(1024, height)
	var shown: Vector2i = size / 2 if seeds.size() > 1 else size
	var rows: int = ceili(float(seeds.size()) / columns)
	columns = mini(columns, seeds.size())
	var sheet: Image = Image.create((shown.x + 8) * columns, (shown.y + 8) * rows, false, Image.FORMAT_RGB8)
	for index: int in range(seeds.size()):
		var random: RandomNumberGenerator = RandomNumberGenerator.new()
		random.seed = seeds[index]
		var land: WorldGeography = WorldGeography.new()
		var started: int = Time.get_ticks_msec()
		land.build(random, size, AtlasWorldGenerator.LATITUDES)
		var took: int = Time.get_ticks_msec() - started
		var image: Image = paint(land, size)
		image.resize(shown.x, shown.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, shown), Vector2i(index % columns, index / columns) * (shown + Vector2i(8, 8)))
		print("[LAND] seed %d in %d ms: %s" % [seeds[index], took, describe(land)])
		print("[LAND] ms ", land.timings)
	sheet.save_png(out)
	quit()

func describe(land: WorldGeography) -> String:
	var dry: int = 0
	var sums: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var many: Array[int] = [0, 0, 0, 0]
	for i: int in range(land.elevation.size()):
		if land.elevation[i] <= 0.0:
			continue
		dry += 1
		sums[0] += land.elevation[i]
		sums[1] += land.moisture[i]
		sums[2] += land.forest[i]
		sums[3] += land.relief[i]
		many[0] += 1 if land.relief[i] > 0.42 else 0
		many[1] += 1 if land.forest[i] > 0.46 else 0
		many[2] += 1 if land.moisture[i] < 0.25 else 0
	return "land %.2f elev %.3f moist %.3f forest %.3f relief %.3f | peaks %.3f woods %.3f arid %.3f | lakes %d, plates %d, gathered %.2f, broken %.2f" % [
		float(dry) / land.elevation.size(), sums[0] / dry, sums[1] / dry, sums[2] / dry, sums[3] / dry,
		float(many[0]) / dry, float(many[1]) / dry, float(many[2]) / dry, land.lakes.size(), land.plates.size(), land.character["gathered"], land.character["broken"]]

func paint(land: WorldGeography, size: Vector2i) -> Image:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(size.x * size.y * 3)
	for y: int in range(size.y):
		var latitude: float = land.latitude_of_row(y, size.y)
		for x: int in range(size.x):
			var i: int = y * size.x + x
			var e: float = land.elevation[i]
			var color: Color
			if e <= 0.0:
				color = Color(0.45, 0.62, 0.72).lerp(Color(0.09, 0.13, 0.27), clampf(-e * 1.7, 0.0, 1.0))
			else:
				var warmth: float = WorldFieldBuilder.temperature(latitude, e)
				color = Color(0.86, 0.76, 0.54).lerp(Color(0.72, 0.72, 0.44), smoothstep(0.16, 0.40, land.moisture[i])).lerp(Color(0.52, 0.64, 0.36), smoothstep(0.42, 0.72, land.moisture[i]))
				color = Color(0.70, 0.71, 0.66).lerp(color, smoothstep(0.2, 0.36, warmth))
				color = color.lerp(Color(0.20, 0.36, 0.20), smoothstep(0.38, 0.6, land.forest[i]) * 0.85)
				color = color.lerp(Color(0.40, 0.33, 0.27), smoothstep(0.15, 0.7, land.relief[i]) * 0.9)
				var east: float = land.elevation[y * size.x + posmod(x + 1, size.x)]
				color = color.lightened(clampf((east - e) * 6.0, 0.0, 0.3)) if east > e else color.darkened(clampf((e - east) * 6.0, 0.0, 0.4))
				var cell: int = mini(y / 2, land.ph - 1) * land.pw + x / 2
				if land.flow[cell] > 22.0:
					color = Color(0.16, 0.34, 0.58)
			bytes[i * 3] = int(color.r * 255.0)
			bytes[i * 3 + 1] = int(color.g * 255.0)
			bytes[i * 3 + 2] = int(color.b * 255.0)
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, bytes)
