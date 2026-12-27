extends "res://tests/realm_telling_validation.gd"

# A screenshot of the realm's story in the menu. Needs a window:
#   .\scripts\dev\godot_run.ps1 tests/visual/telling_capture.gd -Windowed -ScriptArgs "<output_dir>"

func run() -> void:
	var output_dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://telling_capture"
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	var menu: GameMenu = GameMenu.new()
	menu.setup(SaveStore.new("user://telling_test"))
	root.add_child(menu)
	menu.in_game = true
	menu.telling = RealmTelling.tell([make_town()] as Array[City])
	for page: Array in [["telling", menu.show_telling.bind(menu.show_pause)], ["pause", menu.show_pause]]:
		(page[1] as Callable).call()
		for _frame in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s.png" % page[0]))
	quit()
