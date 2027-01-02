extends SceneTree

# The game in a window, played from outside with nothing but pictures, a mouse and a keyboard: how someone (or an
# agent) who has never seen it is watched finding their way (docs/DEFINITION_OF_DONE.md, line 2). Run it without
# --headless, then send it lines with scripts/dev/play.py:
#   <godot> --path . --script res://tests/visual/remote_play.gd -- --folder=C:/path/to/session [--size=1600x900]
# It reads <folder>/ask.txt ("<number> <command>"), does it, lets the game run for a moment, and writes
# <folder>/<number>.png. Between commands no game time passes. Commands (positions in the picture's own pixels):
#   click X Y [right|double]   move X Y   drag X1 Y1 X2 Y2   wheel X Y up|down [notches]
#   key NAME [seconds held]    type TEXT  wait SECONDS (game time runs)   quit
#   answer WHAT @ WHERE IT WAS READ   answer unknown
# Now and then, at no set time, the player is asked about something the game should have told them (screen_quiz.gd,
# docs/SCREEN_QUESTIONS.md). The game's clock stands while they look for it, and they have only so many commands to look.
#   --ask-every=10   commands between questions, on average; 0 asks nothing    --quiz-seed=N   the same questions again
# <folder>-judge keeps what the player isn't shown, for whoever judges the session: judge.log, questions.jsonl and the
# save each answer was marked against. Read it with scripts/dev/screen_report.py. The session's saves and settings are its own.

const AppScript = preload("res://scripts/app.gd")
const ScreenQuiz = preload("res://tests/visual/screen_quiz.gd")
# Real seconds the game runs after a command, so that its answer can be seen.
const SETTLES: float = 0.5
# A wait runs no longer than this at once.
const WAIT_MOST: float = 120.0
# Commands to look with before the player must answer.
const LOOKS_MOST: int = 8

var folder: String = ""
var window_size: Vector2i = Vector2i(1600, 900)
# The command being carried out, for the judge.
var doing: String = ""
var app: Node = null
var done: int = 0
# What the player isn't shown, beside their folder rather than in it.
var judge_folder: String = ""
var ask_every: int = 10
var quiz_rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Commands until the next question.
var asks_in: int = 0
# How often each has been asked.
var asked: Dictionary = {}
# The one waiting for its answer, or {}.
var question: Dictionary = {}

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--folder="):
			folder = argument.trim_prefix("--folder=")
		elif argument.begins_with("--size="):
			var sides: PackedStringArray = argument.trim_prefix("--size=").split("x")
			window_size = Vector2i(int(sides[0]), int(sides[1]))
		elif argument.begins_with("--ask-every="):
			ask_every = int(argument.trim_prefix("--ask-every="))
		elif argument.begins_with("--quiz-seed="):
			quiz_rng.seed = int(argument.trim_prefix("--quiz-seed="))
	if folder == "":
		push_error("remote_play needs --folder=")
		quit(1)
		return
	folder = folder.trim_suffix("/")
	judge_folder = folder + "-judge"
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(judge_folder)
	draw_gap()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(window_size)
	GameSettings.path = folder.path_join("settings.cfg")
	app = AppScript.new()
	app.store = SaveStore.new(folder.path_join("saves"))
	root.add_child(app)
	await run_for(1.0)
	await shoot(0)
	while true:
		var sent: PackedStringArray = read_ask()
		if sent.is_empty():
			await process_frame
			OS.delay_msec(20)
			continue
		done = int(sent[0])
		var command: String = sent[1].strip_edges()
		doing = command
		await keep_size()
		if command == "quit":
			if not question.is_empty():
				close_question("", "", "left open")
			judge("quit")
			quit()
			return
		var wrong: String = await take(command)
		await shoot(done, wrong)

# A command, as play or as part of looking for an answer.
func take(command: String) -> String:
	if command.get_slice(" ", 0) == "answer":
		return answer(command.trim_prefix("answer").strip_edges())
	if not question.is_empty():
		if command.get_slice(" ", 0) == "wait":
			return "the clock stands until you have answered"
		if int(question["used"]) >= LOOKS_MOST:
			return "no looks are left: answer now, or say: answer unknown"
		var fault: String = await act(command)
		question["used"] = int(question["used"]) + (1 if fault == "" else 0)
		hold_clock()
		return fault
	var wrong: String = await act(command)
	asks_in -= 1
	if ask_every > 0 and asks_in <= 0 and can_ask():
		ask()
	return wrong

# --- Questions ----------------------------------------------------------------------------------------

func draw_gap() -> void:
	asks_in = quiz_rng.randi_range(maxi(1, ask_every / 2), maxi(1, ask_every * 3 / 2))

# Only with their own town before them, and nothing laid over it.
func can_ask() -> bool:
	var game: Node = app.game
	if game == null or not is_instance_valid(game) or not game.is_node_ready() or game.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if game.current_view != game.VIEW_CITY or game.selected_city_index < 0 or game.selected_city_index >= game.cities.size():
		return false
	return game.cities[game.selected_city_index].is_player_city() and not game.is_evening_open() and not game.is_charter_open() and game.town_visit == null

func ask() -> void:
	var was_paused: bool = app.game.simulation_clock.is_paused
	hold_clock()
	var name: String = "q%02d" % (asked.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0) + 1)
	var town: int = app.game.selected_city_index
	var saved: Dictionary = save_and_read(name, town)
	question = ScreenQuiz.choose(saved, asked, quiz_rng)
	draw_gap()
	if question.is_empty():
		app.game.simulation_clock.is_paused = was_paused
		return
	asked[question["id"]] = int(asked.get(question["id"], 0)) + 1
	question.merge({"name": name, "town": town, "truth": ScreenQuiz.get_truth(question["id"], saved, question["family"]), "used": 0, "picture": done, "was_paused": was_paused, "day": saved["city"].construction.day})

# No day passes while the player looks, and none is left half lived.
func hold_clock() -> void:
	if app.game == null or not is_instance_valid(app.game):
		return
	app.game.simulation_clock.is_paused = true
	app.game.finish_day()

# The game saved as it stands, and the town as that save holds it: what answers are marked against.
func save_and_read(name: String, town: int) -> Dictionary:
	var store: SaveStore = SaveStore.new(judge_folder.path_join("saves"))
	store.write(name, GameState.describe(app.game, name), GameState.capture(app.game))
	return ScreenQuiz.read_save(store.read_state(store.slot_path(name)), town)

func answer(said: String) -> String:
	if question.is_empty():
		return "nobody has asked you anything"
	var what: String = said.get_slice("@", 0).strip_edges()
	var where: String = said.get_slice("@", 1).strip_edges() if said.contains("@") else ""
	var fault: String = ScreenQuiz.find_fault(question["form"], what)
	if fault != "":
		return fault
	if where == "" and ScreenQuiz.tidy(what) != ScreenQuiz.UNKNOWN:
		return "say where you read it too, as in: answer 12 @ the top bar"
	var marked: String = ScreenQuiz.mark(question["form"], what, question["truth"])
	if marked == ScreenQuiz.WRONG and app.game != null and is_instance_valid(app.game) and int(question["town"]) < app.game.cities.size():
		# They may have changed it themselves while looking: what is true by now will do as well.
		question["truth_then"] = ScreenQuiz.get_truth(question["id"], save_and_read(question["name"] + "-answered", question["town"]), question["family"])
		marked = ScreenQuiz.mark(question["form"], what, question["truth_then"])
	close_question(what, where, marked)
	return ""

func close_question(said: String, where: String, marked: String) -> void:
	var line: Dictionary = question.duplicate()
	line.merge({"said": said, "where": where, "mark": marked, "answered_picture": done, "session": folder})
	append_line("questions.jsonl", line)
	if app.game != null and is_instance_valid(app.game):
		app.game.simulation_clock.is_paused = question["was_paused"]
	question = {}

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

# Windows changed the size of a window off screen in the middle of a session (2027-01-01), which changes the page a player
# is learning to read.
func keep_size() -> void:
	if DisplayServer.window_get_size() != window_size:
		DisplayServer.window_set_size(window_size)
		await run_for(SETTLES)

# What the game shows, once its answer has settled; then its time stands still until the next command.
func shoot(number: int, wrong: String = "") -> void:
	await run_for(SETTLES)
	await keep_size()
	# Drawn by order, not waited for: Godot draws no frame of its own for a minimised window, and two sessions hung for
	# good when the owner cleared the desktop (2027-01-01). Twice, since what the first lays out the second shows.
	for _time: int in 2:
		await process_frame
		RenderingServer.force_draw(false)
	root.get_viewport().get_texture().get_image().save_png(folder.path_join("%04d.part.png" % number))
	Engine.time_scale = 0.0
	judge(wrong)
	if not question.is_empty():
		write_note("%04d.question.txt" % number, "%s\nThe clock stands. You may look with up to %d more commands, then: answer WHAT @ WHERE YOU READ IT (%s), or: answer unknown" % [question["ask"], LOOKS_MOST - int(question["used"]), question["form"]])
	# Before the picture, which says that all is ready.
	if wrong != "":
		write_note("%04d.txt" % number, wrong)
	# Renamed when whole, so that a picture half written is never read.
	DirAccess.rename_absolute(folder.path_join("%04d.part.png" % number), folder.path_join("%04d.png" % number))

func write_note(name: String, text: String) -> void:
	var note: FileAccess = FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	note.store_string(text)
	note.close()

func judge(note: String) -> void:
	var line: Dictionary = {"number": done, "command": doing, "note": note}
	var game: Node = app.game if app != null and "game" in app else null
	if game != null and is_instance_valid(game):
		line["towns"] = game.cities.map(func(city: City) -> Dictionary: return {"name": city.name, "day": city.construction.day, "families": city.households.size(), "people": city.get_total_population(), "food": int(city.resources["food"]), "hungry": CommonCall.count_hungry(city)})
	append_line("judge.log", line)

func append_line(name: String, line: Dictionary) -> void:
	var path: String = judge_folder.path_join(name)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(line))
