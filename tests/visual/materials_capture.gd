extends SceneTree

# What buildings look like for what they are made of (BuildingLook), and the woods and rock that gives (LocalMaterials), for review by
# eye: every wood, stone, brick and earth as a cabin, a longer house and a fine one; each climate's own; and its trees.
#   scripts/dev/godot_run.ps1 tests/visual/materials_capture.gd -Windowed -ScriptArgs "<output_dir>"

const GROUNDS: Array[Color] = [Color(0.45, 0.58, 0.32), Color(0.55, 0.60, 0.42), Color(0.60, 0.62, 0.33), Color(0.64, 0.60, 0.38), Color(0.82, 0.70, 0.47), Color(0.30, 0.50, 0.26)]
const SHOPS: Array[String] = ["toolmaker", "joiner", "storehouse", "meeting_hall", "weaver", "fisher"]

class Sheet extends Node2D:
	var kind: String = ""

	func _draw() -> void:
		match kind:
			"materials":
				draw_rect(Rect2(0, 0, 400, 300), GROUNDS[0])
				var rows: Array = []
				for wood: String in ["oak", "birch", "teak", "pine", "spruce", "poplar"]:
					rows.append([wood, {"material": "timber", "wood": wood}])
				for stone: String in LocalMaterials.HARD_STONES + ([LocalMaterials.SANDSTONE, LocalMaterials.LIMESTONE] as Array[String]):
					rows.append(["rough " + stone, {"material": "stone", "wood": "oak", "stone": stone}])
				for stone: String in LocalMaterials.HARD_STONES + ([LocalMaterials.SANDSTONE, LocalMaterials.LIMESTONE] as Array[String]):
					rows.append(["dressed " + stone, {"material": "dressed_stone", "wood": "oak", "stone": stone}])
				rows.append(["brick", {"material": "brick", "wood": "oak"}])
				rows.append(["earth", {"material": "earth", "wood": "oak"}])
				for index: int in rows.size():
					for rung: int in 3:
						house(Vector2(4.0 + index / 6 * 70.0 + rung * 22.0, 7.0 + index % 6 * 22.5), rows[index][1].merged({"clime": 0, "rung": rung}), 0.3 + 0.4 * (rung % 2))
					label(rows[index][0], Vector2(5.0 + index / 6 * 70.0, 5.0 + index % 6 * 22.5))
			"climates":
				for clime: int in TownFolkDress.CLIMES.size():
					var y: float = clime * 23.0
					draw_rect(Rect2(0, y, 400, 23.5), GROUNDS[clime])
					var woods: Array = LocalMaterials.WOODS_OF[clime]
					label("%s: %s, %s, earth, stone" % [TownFolkDress.CLIMES[clime], woods[0], woods[1]], Vector2(3.0, y + 3.2))
					for index: int in 8:
						var made: Dictionary = [{"material": "timber", "wood": woods[0]}, {"material": "timber", "wood": woods[1]}, {"material": "earth", "wood": woods[1]}, {"material": "stone", "wood": woods[0], "stone": ["granite", "slate", "limestone", "sandstone", "sandstone", "basalt"][clime]}][index / 2]
						house(Vector2(4.0 + index * 21.0, y + 6.0), made.merged({"clime": clime, "rung": [0, 1, 1, 2, 0, 1, 1, 2][index]}), 0.25 if index % 3 == 0 else 0.62)
					for shop: int in 2:
						building(SHOPS[(clime * 2 + shop) % SHOPS.size()], Vector2(174.0 + shop * 24.0, y + 5.0), 17.0, {"material": "timber", "wood": woods[shop], "stone": "granite", "clime": clime})
			"trees":
				for clime: int in TownFolkDress.CLIMES.size():
					var y: float = clime * 23.0
					draw_rect(Rect2(0, y, 400, 23.5), GROUNDS[clime])
					var woods: Array = LocalMaterials.WOODS_OF[clime]
					label("%s: %s and %s" % [TownFolkDress.CLIMES[clime], woods[0], woods[1]], Vector2(3.0, y + 3.2))
					var family: String = [RegionalTerrain.CLIMATE_TEMPERATE, RegionalTerrain.CLIMATE_COLD, RegionalTerrain.CLIMATE_TEMPERATE, RegionalTerrain.CLIMATE_ARID, RegionalTerrain.CLIMATE_ARID, RegionalTerrain.CLIMATE_TROPICAL][clime]
					var style: Dictionary = RegionMapStyle.tree_style_for([0.55, 0.3, 0.72, 0.5, 0.8, 0.85][clime], family)
					var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
					for index: int in 24:
						var wood: String = woods[index / 6 % 2]
						var season: int = TownNaturePainter.season_of(1 if index < 12 else (2 if index < 18 or clime > 1 else 3), {"temperature": [0.55, 0.3, 0.72, 0.5, 0.8, 0.85][clime], "family": family})
						TownNaturePainter.add_tree(batch, wood, TownNaturePainter.style_of(wood, style), Vector2(9.0 + index * 9.0, y + 18.5 + index % 3), lerpf(style["radius"].x, style["radius"].y, 0.5) * TownMapStyle.TREE_SCALE * 0.9, 0.07 + 0.04 * index, season)
					batch.flush(self)

	func house(at: Vector2, state: Dictionary, variant: float) -> void:
		building("house", at, 17.0, state.merged({"variant": variant, "lit": true}))

	func building(type: String, at: Vector2, side: float, state: Dictionary) -> void:
		TownBuildingPainter.draw(self, Rect2(at, Vector2.ONE * side), BuildingVisuals.get_profile(type), state.merged({"variant": 0.4, "lod": 2, "season": 1}))

	func label(text: String, at: Vector2) -> void:
		draw_set_transform(at, 0.0, Vector2.ONE * 0.15)
		draw_string(ThemeDB.fallback_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.10, 0.08, 0.05))
		draw_set_transform(Vector2.ZERO)

func _init() -> void:
	call_deferred("run")
	create_timer(120.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://materials"
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1700, 1100))
	root.msaa_2d = Viewport.MSAA_4X
	for kind: String in ["materials", "climates", "trees"]:
		var sheet: Sheet = Sheet.new()
		sheet.kind = kind
		sheet.scale = Vector2.ONE * 7.0
		root.add_child(sheet)
		for _frame: int in 20:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [folder, kind])
		sheet.queue_free()
	quit()
