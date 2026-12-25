extends Node

# The application around a game: the start menu, starting or loading a game (scenes/main.tscn),
# the in-game menu, saving, and autosaving each season and when the window closes.
# Tests and tools create main.gd directly and never see any of this.

const MainScene: PackedScene = preload("res://scenes/main.tscn")

var store: SaveStore = SaveStore.new()
var game: Node = null
var menu: GameMenu

func _ready() -> void:
	# Closing the window autosaves first; _notification quits afterwards.
	get_tree().auto_accept_quit = false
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
	menu.save_requested.connect(save_game)
	menu.resume_requested.connect(resume)
	menu.quit_to_start_requested.connect(quit_to_start)
	menu.quit_requested.connect(quit)
	menu.families_lead_chosen.connect(choose_families_lead)
	menu.town_view_chosen.connect(choose_town_view)
	menu.auto_pause_chosen.connect(choose_auto_pause)
	menu.iron_line_chosen.connect(choose_iron_line)
	menu.iron_line_split_chosen.connect(choose_iron_line_split)
	menu.product_lines_chosen.connect(choose_product_lines)
	menu.whole_world_chosen.connect(choose_whole_world)
	menu.town_battles_chosen.connect(choose_town_battles)
	menu.show_start()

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
	game.auto_pause_decisions = bool(load_setting("auto_pause_decisions", true))
	if not state.is_empty():
		game.use_authored_world = bool(state["authored_world"])
		game.world_seed = int(state["world_seed"])
		game.pending_save_state = state
	elif not replay.is_empty():
		game.use_authored_world = bool(replay["authored_world"])
		game.world_seed = int(replay["world_seed"])
		game.pending_replay = replay
	game.menu_requested.connect(open_menu)
	game.autosave_due.connect(autosave)
	game.load_failed.connect(on_load_failed)
	add_child(game)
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
	menu.show_pause()

func refresh_town_rules() -> void:
	var town: City = game.get_player_city()
	menu.town_rules = {} if town == null else {"name": town.name, "families_lead": town.influence.enabled, "town_view": town.influence.town_view, "auto_pause": game.auto_pause_decisions, "iron_line": IronLine.is_on(town), "iron_line_split": IronLine.is_split(town), "product_lines": ProductLines.is_on(town), "town_battles": TownBattle.is_on(town), "whole_world": WholeWorld.is_on(town)}

func choose_families_lead(on: bool) -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	game.set_families_lead(town, on)
	refresh_town_rules()
	menu.show_town_rules()

# The iron line's trial (C3a): the town's saved stage, so a save keeps it.
func choose_iron_line() -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	IronLine.turn_on(town)
	refresh_town_rules()
	menu.show_town_rules()

# C3b's trial: the line splits (the saved stage 2, which carries C3a's with it).
func choose_iron_line_split() -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	IronLine.turn_on_split(town)
	refresh_town_rules()
	menu.show_town_rules()

# The product lines' trial: every line at once, kept in the save (ProductLines).
func choose_product_lines() -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	ProductLines.turn_on(town)
	refresh_town_rules()
	menu.show_town_rules()

# Every trial at once (WholeWorld).
func choose_whole_world() -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	WholeWorld.turn_on(town)
	refresh_town_rules()
	menu.show_town_rules()

# The battles' trial (TownBattle): the town's saved switch, either way.
func choose_town_battles(on: bool) -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	town.defense.battles = on
	refresh_town_rules()
	menu.show_town_rules()

func choose_auto_pause(on: bool) -> void:
	if game == null:
		return
	game.auto_pause_decisions = on
	save_setting("auto_pause_decisions", on)
	refresh_town_rules()
	menu.show_town_rules()

# The player's settings (user://settings.cfg), kept across games.
const SETTINGS_PATH: String = "user://settings.cfg"

static func load_setting(key: String, default_value: Variant) -> Variant:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_value
	return config.get_value("game", key, default_value)

static func save_setting(key: String, value: Variant) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("game", key, value)
	config.save(SETTINGS_PATH)

func choose_town_view(view: String) -> void:
	var town: City = game.get_player_city() if game != null else null
	if town == null:
		return
	town.influence.town_view = view
	refresh_town_rules()
	menu.show_town_rules()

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
	get_tree().quit()

# --- Saving --------------------------------------------------------------------------------------

func write_save(slot_name: String) -> Error:
	return store.write(slot_name, GameState.describe(game, slot_name), GameState.capture(game))

# Only a game that has gone beyond the atlas has anything worth resuming.
func autosave() -> void:
	if game == null or not game.has_shown_region_map:
		return
	var error: Error = write_save(SaveStore.AUTOSAVE_SLOT)
	if error != OK:
		push_warning("Autosave failed: " + error_string(error))

func suggested_save_name() -> String:
	var place: String = String(GameState.describe(game, "")["place"]).trim_prefix("Exploring ")
	return "%s, %s" % [place, game.world_calendar.get_formatted_date()]
