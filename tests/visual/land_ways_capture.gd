extends SceneTree

# Pictures of how a town shows what it lives by (LandWays, TownSignPainter): every sign, a fishing town's hall and homes, and
# places left alone and lost, each beside open country.
#   scripts/dev/godot_run.ps1 tests/visual/land_ways_capture.gd -Windowed -ScriptArgs "<output_dir>"

class Sheet extends Node2D:
	# A block with two corners out of it, as woods have.
	func get_tiles(at: Vector2i) -> Array:
		var tiles: Array = []
		for y: int in range(-2, 3):
			for x: int in range(-2, 3):
				if not (x < 0 and y > 0) and not (x == 2 and y == -2):
					tiles.append(at + Vector2i(x, y))
		return tiles

	# Nothing but grass, so that every place has its way in.
	func open_country() -> City:
		var city: City = City.new()
		city.local_map = []
		for y: int in 30:
			var row: Array = []
			for x: int in 40:
				row.append({"type": "ground"})
			city.local_map.append(row)
		return city

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var tile: float = TownMapStyle.TILE
		var signs: Array = LandWays.SIGN_NAMES.keys()
		for index: int in signs.size():
			TownSignPainter.board(self, signs[index], Vector2(14.0 + index * 20.0, 12.0), 7.5, 0.5)
		var state: Dictionary = {"variant": 0.3, "lod": 2, "weathered": 0.0, "idle": false, "season": 1, "lit": false}
		for index: int in 4:
			var town: Array = [["fish"], ["elk", "tree"], ["sheaf", "ram"], ["pick", "hammer"]][index]
			TownBuildingPainter.draw(self, Rect2(Vector2(8.0 + index * 66.0, 32.0), Vector2.ONE * tile * 2.0), BuildingVisuals.get_profile("meeting_hall"), state.merged({"signs": town}))
			TownBuildingPainter.draw(self, Rect2(Vector2(38.0 + index * 66.0, 32.0), Vector2.ONE * tile * 2.0), BuildingVisuals.get_profile("storehouse"), state.merged({"signs": town}))
			for rung: int in 3:
				TownBuildingPainter.draw(self, Rect2(Vector2(8.0 + index * 66.0 + rung * 17.0, 64.0), Vector2.ONE * tile), BuildingVisuals.get_profile("house"), state.merged({"sign": town[0], "rung": rung, "variant": 0.2 + rung * 0.3}))
		var places: Array = [["grove", "holy", -1], ["grove", "keep", -1], ["shore", "holy", -1], ["grove", "holy", 50]]
		for index: int in places.size():
			var at: Vector2i = Vector2i(3 + index * 6, 10)
			if places[index][0] == "shore":
				draw_rect(Rect2(Vector2(at - Vector2i(2, 2)) * tile, Vector2.ONE * tile * 5.0), Color(0.25, 0.45, 0.6))
			TownSignPainter.place(self, {"kind": places[index][0], "why": places[index][1], "at": at, "tiles": get_tiles(at), "lost": places[index][2]}, ["fish"], open_country(), 2)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://land_ways"
	DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1640, 1000)
	var sheet: Sheet = Sheet.new()
	sheet.scale = Vector2.ONE * 5.6
	root.add_child(sheet)
	for _frame: int in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	print("saved ", root.get_texture().get_image().save_png(folder + "/land_ways.png"))
	quit()
