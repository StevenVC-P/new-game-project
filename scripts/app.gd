extends Node

# The application around a game: the start menu, starting or loading a game (scenes/main.tscn),
# the in-game menu, saving, and autosaving each season and when the window closes.
# Tests and tools create main.gd directly and never see any of this.

const MainScene: PackedScene = preload("res://scenes/main.tscn")

var store: SaveStore = SaveStore.new()
var game: Node = null
var menu: GameMenu
var sound: TownSound
var settings: GameSettings

func _ready() -> void:
	# Closing the window autosaves first; _notification quits afterwards.
	get_tree().auto_accept_quit = false
	# Smooth edges on all that is drawn in the flat: about 0.15 ms a frame on the owner's card.
	get_tree().root.msaa_2d = Viewport.MSAA_4X
	var layer: CanvasLayer = CanvasLayer.new()
	# Above every canvas layer the game uses.
	layer.layer = 100
	add_child(layer)
	menu = GameMenu.new()
	menu.setup(store)
	layer.add_child(menu)
	menu.continue_requested.connect(load_game)
	menu.load_requested.connect(load_game)
	menu.new_world_requested.connect(func() -> void: start_game({}))
	menu.replay_requested.connect(replay_start)
	menu.evening_requested.connect(func() -> void:
		resume()
		game.open_evening())
	menu.save_requested.connect(save_game)
	menu.resume_requested.connect(resume)
	menu.quit_to_start_requested.connect(quit_to_start)
	menu.quit_requested.connect(quit)
	menu.auto_pause_chosen.connect(choose_auto_pause)
	menu.town_renamed.connect(rename_town)
	settings = GameSettings.new()
	add_child(settings)
	menu.settings = settings
	sound = TownSound.new()
	add_child(sound)
	for setting: String in TownSound.VOLUMES:
		menu.volumes[setting] = float(GameSettings.load_value(setting, TownSound.VOLUMES[setting]))
		TownSound.set_volume(setting, menu.volumes[setting])
	menu.pressed.connect(sound.play.bind("click"))
	menu.volume_changed.connect(change_volume)
	# A game run from the editor is stopped without closing as a matter of course.
	if not OS.is_debug_build():
		menu.crash_record = CrashRecord.begin()
	menu.show_start()
	if SelfCheck.is_asked():
		var check: SelfCheck = SelfCheck.new()
		check.app = self
		add_child(check)

# However the game is closed: a save still being written on its thread when the engine shuts down ends in a crash.
func _exit_tree() -> void:
	store.wait()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()

func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	# Escape the game did not use for itself opens the menu; in the menu it goes back a page.
	if menu.visible:
		menu.go_back()
	elif game != null:
		open_menu()
	get_viewport().set_input_as_handled()

# --- Games ---------------------------------------------------------------------------------------

# An empty state starts a new world; a replay (GameState.get_replay) a new game at that start.
func start_game(state: Dictionary, replay: Dictionary = {}) -> void:
	close_game()
	menu.show_busy("Loading..." if not state.is_empty() else "Building the same world..." if not replay.is_empty() else "Building a new world...")
	# Let the busy page draw: building the world holds the main thread for a few seconds.
	for _frame in range(2):
		await get_tree().process_frame
	game = MainScene.instantiate()
	# Settings outlive a game and aren't part of a save.
	game.auto_pause_decisions = bool(GameSettings.load_value("auto_pause_decisions", true))
	if not state.is_empty():
		game.use_authored_world = bool(state["authored_world"])
		game.world_seed = int(state["world_seed"])
		game.pending_save_state = state
	elif not replay.is_empty():
		game.use_authored_world = bool(replay["authored_world"])
		game.world_seed = int(replay["world_seed"])
		game.pending_replay = replay
	game.teaches = not bool(GameSettings.load_value("evening_seen", false))
	game.evening_over.connect(GameSettings.save_value.bind("evening_seen", true))
	game.menu_requested.connect(open_menu)
	game.telling_requested.connect(open_telling)
	game.autosave_due.connect(autosave_later)
	game.load_failed.connect(on_load_failed)
	game.action_taken.connect(sound.note_action)
	add_child(game)
	# Last, so it hears a key first and can turn it into the one the game knows.
	move_child(settings, -1)
	sound.game = game
	menu.hide_menu()

func load_game(path: String) -> void:
	var state: Dictionary = store.read_state(path)
	if state.is_empty():
		menu.show_message("That save could not be read.", menu.show_pause if game != null else menu.show_start)
		return
	await start_game(state)

# "Play this start again": in a game, its own town's start (autosaved first, as leaving does);
# from the start menu, the latest save's.
func replay_start() -> void:
	var state: Dictionary = {}
	if game != null:
		autosave()
		game.finish_day()
		state = GameState.capture(game)
	elif not store.latest().is_empty():
		state = store.read_state(store.latest()["path"])
	var replay: Dictionary = GameState.get_replay(state)
	if replay.is_empty():
		menu.show_message("There is no founded town to start again from.", menu.show_pause if game != null else menu.show_start)
		return
	await start_game({}, replay)

func on_load_failed(message: String) -> void:
	close_game()
	menu.show_message(message, menu.show_start)

func close_game() -> void:
	if game == null:
		return
	sound.game = null
	remove_child(game)
	game.queue_free()
	game = null

# --- Menu ----------------------------------------------------------------------------------------

func open_menu() -> void:
	if game == null:
		return
	# A disabled game neither simulates nor takes input, so time stands still under the menu.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	menu.suggested_save_name = suggested_save_name()
	refresh_town_rules()
	menu.telling = RealmTelling.tell(game.get_player_towns())
	menu.show_pause()

func open_telling() -> void:
	open_menu()
	menu.show_telling(resume)

func refresh_town_rules() -> void:
	var town: City = game.get_town_in_hand()
	menu.town_rules = {} if town == null else {"name": town.name, "auto_pause": game.auto_pause_decisions}
	menu.has_evening = game.current_view == game.VIEW_CITY and FirstEvening.is_ready(town)

func rename_town(new_name: String) -> void:
	var town: City = game.get_town_in_hand() if game != null else null
	if town == null or new_name.strip_edges() == "":
		return
	town.name = new_name.strip_edges()
	game.notify_region_map_changed()
	refresh_town_rules()
	menu.show_town_rules()

func choose_auto_pause(on: bool) -> void:
	if game == null:
		return
	game.auto_pause_decisions = on
	GameSettings.save_value("auto_pause_decisions", on)
	refresh_town_rules()
	menu.show_town_rules()

func change_volume(setting: String, value: float) -> void:
	TownSound.set_volume(setting, value)
	GameSettings.save_value(setting, value)

func resume() -> void:
	if game == null:
		return
	menu.hide_menu()
	game.process_mode = Node.PROCESS_MODE_INHERIT

func save_game(slot_name: String) -> void:
	var error: Error = write_save(slot_name)
	if error == OK:
		menu.show_message("Saved \"%s\"." % slot_name, resume)
	else:
		menu.show_message("The game could not be saved (%s)." % error_string(error), menu.show_pause)

func quit_to_start() -> void:
	autosave()
	close_game()
	menu.show_start()

func quit() -> void:
	autosave()
	store.wait()
	CrashRecord.end()
	get_tree().quit()

# --- Saving --------------------------------------------------------------------------------------

func write_save(slot_name: String) -> Error:
	game.close_visit()
	game.finish_day()
	return store.write(slot_name, GameState.describe(game, slot_name), GameState.capture(game))

# Only a game that has gone beyond the atlas has anything worth resuming.
func autosave() -> void:
	if game == null or not game.has_shown_region_map:
		return
	var error: Error = write_save(SaveStore.AUTOSAVE_SLOT)
	if error != OK:
		push_warning("Autosave failed: " + error_string(error))

# The season's, while the game plays on.
func autosave_later() -> void:
	if game != null and game.has_shown_region_map:
		store.write_later(SaveStore.AUTOSAVE_SLOT, GameState.describe(game, SaveStore.AUTOSAVE_SLOT), GameState.capture(game))

func suggested_save_name() -> String:
	var place: String = String(GameState.describe(game, "")["place"]).trim_prefix("Exploring ")
	return "%s, %s" % [place, game.world_calendar.get_formatted_date()]
