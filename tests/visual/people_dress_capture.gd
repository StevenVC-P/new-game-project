extends SceneTree

# What people wear (TownFolkDress), for review by eye: every trade from the front, the side and behind with its tool and its
# load; families without a trade in each climate; and a few trades across all the climates.
#   scripts/dev/godot_run.ps1 tests/visual/people_dress_capture.gd -Windowed -ScriptArgs "<output_dir>"

const COLORS: Array[Color] = [Color(0.40, 0.55, 0.32), Color(0.62, 0.38, 0.26), Color(0.42, 0.44, 0.62), Color(0.58, 0.48, 0.28)]
const GROUNDS: Array[Color] = [Color(0.45, 0.58, 0.32), Color(0.86, 0.89, 0.91), Color(0.60, 0.62, 0.33), Color(0.64, 0.60, 0.38), Color(0.82, 0.70, 0.47), Color(0.30, 0.50, 0.26)]
const P: GDScript = preload("res://scripts/visuals/town_map/town_folk_painter.gd")
# The tool and the load shown with each outfit on the sheet.
const WITH: Dictionary = {
	"farmer": [P.HOE, P.SACK], "orchard keeper": [P.BASKET, P.SACK], "shepherd": [P.CROOK, P.SACK], "drover": [P.CROOK, P.SACK], "dairy hand": [P.PAILS, P.PAILS],
	"woodcutter": [P.AXE, P.FIREWOOD], "collier": [P.AXE, P.CART_SACKS], "fisher": [P.ROD, P.FISH], "salter": [P.NOTHING, P.FISH], "hunter": [P.BOW, P.GAME], "furrier": [P.BOW, P.GAME], "bowyer": [P.BOW, P.GAME],
	"quarrier": [P.PICK, P.CART_STONE], "miner": [P.PICK, P.CART_STONE], "mason": [P.HAMMER, P.CART_STONE], "sculptor": [P.HAMMER, P.SACK], "lime burner": [P.HOE, P.CART_SACKS],
	"potter": [P.NOTHING, P.JAR], "brickmaker": [P.HOE, P.CART_STONE], "glassblower": [P.NOTHING, P.JAR], "smelter": [P.TONGS, P.CART_STONE], "smith": [P.HAMMER, P.SACK], "armourer": [P.HAMMER, P.SACK], "jeweller": [P.HAMMER, P.SACK],
	"joiner": [P.SAW, P.CART_LOGS], "weaver": [P.NOTHING, P.CLOTH], "dyer": [P.NOTHING, P.CLOTH], "tailor": [P.NOTHING, P.CLOTH], "paper maker": [P.NOTHING, P.CLOTH], "tanner": [P.NOTHING, P.HIDE], "cobbler": [P.NOTHING, P.HIDE],
	"chandler": [P.NOTHING, P.SACK], "miller": [P.NOTHING, P.CART_SACKS], "baker": [P.NOTHING, P.LOAVES], "brewer": [P.NOTHING, P.PAILS],
}

class Sheet extends Node2D:
	var kind: String = "trades"

	func _draw() -> void:
		match kind:
			"trades":
				draw_rect(Rect2(0, 0, 400, 300), GROUNDS[0])
				for trade: int in TownFolkDress.OUTFITS.size():
					var at: Vector2 = Vector2(9.0 + trade % 4 * 52.5, 11.0 + trade / 4 * 13.6)
					var called: String = TownFolkDress.OUTFITS[trade][0]
					var gear: Array = WITH.get(called, [P.NOTHING, P.BASKET])
					var tunic: Color = COLORS[trade % 4]
					put(P.get_look(P.MAN, P.SOUTH, 0, gear[0], 3, false, false, true, trade), tunic, at)
					put(P.get_look(P.WOMAN, P.SOUTH, 0, P.NOTHING, 5, false, false, true, trade), tunic, at + Vector2(8.5, 0))
					put(P.get_look(P.MAN, P.EAST, 1, gear[0], 4, false, false, true, trade), tunic, at + Vector2(16.5, 0))
					put(P.get_look(P.MAN, P.NORTH, 0, P.NOTHING, 4, false, false, true, trade), tunic, at + Vector2(25, 0))
					put(P.get_look(P.MAN, P.WEST, 1, gear[1], 4, false, false, true, trade), tunic, at + Vector2(34.0, 0))
					label(called, at + Vector2(-4.0, 3.2))
			"climates":
				for clime: int in TownFolkDress.CLIMES.size():
					draw_rect(Rect2(0, clime * 21.5, 400, 22.0), GROUNDS[clime])
					label(TownFolkDress.CLIMES[clime], Vector2(2.0, clime * 21.5 + 3.5))
					for index: int in 20:
						var who: int = [P.MAN, P.WOMAN, P.MAN, P.WOMAN, P.CHILD, P.MAN, P.WOMAN, P.OLD_MAN, P.OLD_WOMAN, P.CHILD][index % 10]
						put(P.get_look(who, [P.SOUTH, P.SOUTH, P.EAST, P.NORTH, P.SOUTH, P.WEST][index % 6], index % 4, P.NOTHING, index * 7 + 2, false, false, true, 0, clime), COLORS[index / 2 % 4], Vector2(7.0 + index * 10.3, clime * 21.5 + 15.0))
			"both":
				var shown: Array = ["villager", "farmer", "shepherd", "woodcutter", "fisher", "hunter", "miner", "smith", "potter", "weaver", "miller", "baker"]
				for clime: int in TownFolkDress.CLIMES.size():
					draw_rect(Rect2(0, clime * 21.5, 400, 22.0), GROUNDS[clime])
					label(TownFolkDress.CLIMES[clime], Vector2(2.0, clime * 21.5 + 3.5))
					for index: int in shown.size():
						var trade: int = TownFolkDress.get_outfit(shown[index])
						var at: Vector2 = Vector2(8.0 + index * 17.3, clime * 21.5 + 15.5)
						put(P.get_look(P.MAN, P.SOUTH, 0, WITH.get(shown[index], [0])[0], 5, false, false, true, trade, clime), COLORS[index % 4], at)
						put(P.get_look(P.WOMAN, P.SOUTH, 0, P.NOTHING, 2, false, false, true, trade, clime), COLORS[index % 4], at + Vector2(7.0, 0.0))
						if clime == 0:
							label(shown[index], at + Vector2(-3.0, 5.0))
			"winter":
				for clime: int in 2:
					draw_rect(Rect2(0, clime * 66.0, 400, 66.0), GROUNDS[1].darkened(0.06 * clime))
					label(TownFolkDress.CLIMES[clime] + ", winter", Vector2(2.0, clime * 66.0 + 3.5))
					for trade: int in TownFolkDress.OUTFITS.size():
						put(P.get_look([P.MAN, P.WOMAN][trade % 2], [P.SOUTH, P.EAST][trade / 2 % 2], 0, WITH.get(TownFolkDress.OUTFITS[trade][0], [0])[0], trade * 5, true, false, true, trade, clime), COLORS[trade % 4], Vector2(8.0 + trade % 18 * 11.5, clime * 66.0 + 18.0 + trade / 18 * 20.0))

	func put(look: int, tunic: Color, at: Vector2) -> void:
		draw_set_transform(at)
		draw_mesh(TownFolkPainter.get_mesh(look, tunic), null)
		draw_set_transform(Vector2.ZERO)

	func label(text: String, at: Vector2) -> void:
		draw_set_transform(at, 0.0, Vector2.ONE * 0.13)
		draw_string(ThemeDB.fallback_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.10, 0.08, 0.05))
		draw_set_transform(Vector2.ZERO)

func _init() -> void:
	call_deferred("run")
	create_timer(120.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://dress"
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1700, 1100))
	root.msaa_2d = Viewport.MSAA_4X
	for kind: String in ["trades", "climates", "both", "winter"]:
		var sheet: Sheet = Sheet.new()
		sheet.kind = kind
		sheet.scale = Vector2.ONE * 7.4
		root.add_child(sheet)
		for _frame: int in 20:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [folder, kind])
		sheet.queue_free()
	quit()
