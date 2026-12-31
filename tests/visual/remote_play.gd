extends SceneTree

# The game in a window, played from outside with nothing but pictures, a mouse and a keyboard: how someone (or an
# agent) who has never seen it is watched finding their way (docs/DEFINITION_OF_DONE.md, line 2). Run it without
# --headless, then send it lines with scripts/dev/play.py:
#   <godot> --audio-driver Dummy --position -8000,100 --path . --script res://tests/visual/remote_play.gd -- --folder=C:/path/to/session [--size=1600x900] [--shown]
# It plays out of sight and silently (owner, 2026-12-31): the window stands off the screen and never takes the keyboard, and
# the two engine options keep it so while it starts. It can't be headless, which draws no pictures. --shown puts it on screen.
# It reads <folder>/ask.txt ("<number> <command>"), does it, lets the game run for a moment, and writes
# <folder>/<number>.png. Between commands no game time passes. Commands (positions in the picture's own pixels):
#   click X Y [right|double]   move X Y   drag X1 Y1 X2 Y2   wheel X Y up|down [notches]
#   key NAME [seconds held]    type TEXT  wait SECONDS (game time runs)   quit
# <folder>/judge.log keeps what the player isn't shown, for whoever judges the session. Its saves and settings are its own.

const AppScript = preload("res://scripts/app.gd")
# Real seconds the game runs after a command, so that its answer can be seen.
const SETTLES: float = 0.5
# A wait runs no longer than this at once.
const WAIT_MOST: float = 120.0

var folder: String = ""
var app: Node = null
var done: int = 0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var size: Vector2i = Vector2i(1600, 900)
	var shown: bool = OS.get_cmdline_user_args().has("--shown")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--folder="):
			folder = argument.trim_prefix("--folder=")
		elif argument.begins_with("--size="):
			var sides: PackedStringArray = argument.trim_prefix("--size=").split("x")
			size = Vector2i(int(sides[0]), int(sides[1]))
	if folder == "":
		push_error("remote_play needs --folder=")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	if not shown:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_position(Vector2i(-8000, 100))
		AudioServer.set_bus_mute(0, true)
	GameSettings.path = folder.path_join("settings.cfg")
	app = AppScript.new()
	app.store = SaveStore.new(folder.path_join("saves"))
	root.add_child(app)
	await run_for(1.0)
	await shoot(0)
	while true:
		var asked: PackedStringArray = read_ask()
		if asked.is_empty():
			await process_frame
			OS.delay_msec(20)
			continue
		done = int(asked[0])
		var command: String = asked[1].strip_edges()
		if command == "quit":
			judge("quit")
			quit()
			return
		var wrong: String = await act(command)
		await shoot(done, wrong)

# The next command, once it is whole: a line that ends, with a number past the last one done.
func read_ask() -> PackedStringArray:
	var path: String = folder.path_join("ask.txt")
	if not FileAccess.file_exists(path):
		return PackedStringArray()
	var text: String = FileAccess.get_file_as_string(path)
	if not text.ends_with("\n"):
		return PackedStringArray()
	var parts: PackedStringArray = text.strip_edges().split(" ", true, 1)
	return parts if parts.size() == 2 and int(parts[0]) > done else PackedStringArray()

# "" when it was understood.
func act(command: String) -> String:
	var words: PackedStringArray = command.split(" ", false)
	Engine.time_scale = 1.0
	match words[0]:
		"click":
			if words.size() < 3:
				return "click X Y [right|double]"
			var at: Vector2 = Vector2(float(words[1]), float(words[2]))
			var how: String = words[3] if words.size() > 3 else ""
			await point(at)
			await press(at, MOUSE_BUTTON_RIGHT if how == "right" else MOUSE_BUTTON_LEFT)
			if how == "double":
				await press(at, MOUSE_BUTTON_LEFT, true)
		"move":
			if words.size() < 3:
				return "move X Y"
			await point(Vector2(float(words[1]), float(words[2])))
			# Long enough for a tooltip to show.
			await run_for(0.8)
		"drag":
			if words.size() < 5:
				return "drag X1 Y1 X2 Y2"
			var from: Vector2 = Vector2(float(words[1]), float(words[2]))
			var to: Vector2 = Vector2(float(words[3]), float(words[4]))
			await point(from)
			send_button(from, MOUSE_BUTTON_LEFT, true)
			for step: int in range(1, 13):
				send_motion(from.lerp(to, step / 12.0), (to - from) / 12.0, MOUSE_BUTTON_MASK_LEFT)
				await process_frame
			send_button(to, MOUSE_BUTTON_LEFT, false)
		"wheel":
			if words.size() < 4:
				return "wheel X Y up|down [notches]"
			var over: Vector2 = Vector2(float(words[1]), float(words[2]))
			await point(over)
			for _notch: int in clampi(int(words[4]) if words.size() > 4 else 1, 1, 30):
				await press(over, MOUSE_BUTTON_WHEEL_UP if words[3] == "up" else MOUSE_BUTTON_WHEEL_DOWN)
		"key":
			if words.size() < 2 or OS.find_keycode_from_string(words[1]) == KEY_NONE:
				return "key NAME, as in: key Space, key Escape, key W 1.5"
			send_key(OS.find_keycode_from_string(words[1]), true)
			await run_for(clampf(float(words[2]) if words.size() > 2 else 0.05, 0.05, 10.0))
			send_key(OS.find_keycode_from_string(words[1]), false)
		"type":
			for letter: String in command.trim_prefix("type").strip_edges():
				send_key(OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE, true, letter.unicode_at(0))
				await process_frame
				send_key(OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE, false)
		"wait":
			await run_for(clampf(float(words[1]) if words.size() > 1 else 1.0, 0.1, WAIT_MOST))
		_:
			return "no such command: %s" % words[0]
	return ""

func point(at: Vector2) -> void:
	send_motion(at, Vector2.ZERO, 0)
	await process_frame
	await process_frame

func press(at: Vector2, button: MouseButton, double: bool = false) -> void:
	send_button(at, button, true, double)
	await process_frame
	send_button(at, button, false)
	await process_frame

func send_motion(at: Vector2, relative: Vector2, mask: int) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = relative
	event.button_mask = mask
	Input.parse_input_event(event)

func send_button(at: Vector2, button: MouseButton, down: bool, double: bool = false) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = down
	event.double_click = double
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
	Input.parse_input_event(event)

func send_key(code: Key, down: bool, unicode: int = 0) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = down
	Input.parse_input_event(event)

func run_for(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame

# What the game shows, once its answer has settled; then its time stands still until the next command.
func shoot(number: int, wrong: String = "") -> void:
	await run_for(SETTLES)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(folder.path_join("%04d.part.png" % number))
	Engine.time_scale = 0.0
	judge(wrong)
	# Renamed when whole, so that a picture half written is never read.
	DirAccess.rename_absolute(folder.path_join("%04d.part.png" % number), folder.path_join("%04d.png" % number))
	if wrong != "":
		var note: FileAccess = FileAccess.open(folder.path_join("%04d.txt" % number), FileAccess.WRITE)
		note.store_string(wrong)

func judge(note: String) -> void:
	var line: Dictionary = {"number": done, "note": note}
	var game: Node = app.game if app != null and "game" in app else null
	if game != null and is_instance_valid(game):
		line["towns"] = game.cities.map(func(city: City) -> Dictionary: return {"name": city.name, "day": city.construction.day, "families": city.households.size(), "people": city.get_total_population(), "food": int(city.resources["food"]), "hungry": CommonCall.count_hungry(city)})
	var path: String = folder.path_join("judge.log")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(line))
