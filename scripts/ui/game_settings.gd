class_name GameSettings
extends Node

# The player's settings beside sound (TownSound): how large everything is drawn, the window, colours for colour-blind
# players, and keys. App adds it last, so it hears a key before the game does. Kept in user://settings.cfg.
#
# A key the player has moved is turned into the one the game listens for, so the game itself knows only its own keys. Two
# actions never share one: moving an action to a key another has gives that other the key it left.

const AUTOMATIC: float = 0.0
const SIZES: Array[float] = [AUTOMATIC, 0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0, 2.5]
# The size "automatic" draws at 1, and the least room the pages need at any size.
const PLAIN_HEIGHT: float = 1000.0
const LEAST_ROOM: Vector2 = Vector2(1120.0, 620.0)

const PLAIN: String = ""
const COLOUR_NAMES: Dictionary = {PLAIN: "As drawn", "protan": "For weak red", "deutan": "For weak green", "tritan": "For weak blue"}
# What is seen of red, green and blue light, by row; and where what is lost is moved to.
const SEEN: Dictionary = {
	"protan": [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
	"deutan": [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881],
	"tritan": [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900],
}
const SHIFT: Dictionary = {
	"protan": [0.0, 0.0, 0.0, 0.7, 1.0, 0.0, 0.7, 0.0, 1.0], "deutan": [0.0, 0.0, 0.0, 0.7, 1.0, 0.0, 0.7, 0.0, 1.0],
	"tritan": [1.0, 0.0, 0.7, 0.0, 1.0, 0.7, 0.0, 0.0, 0.0],
}

# {action: [what the player reads, the key the game listens for]}
const KEYS: Dictionary = {
	"pause": ["Pause and go on", KEY_SPACE], "speed_1": ["Ordinary speed", KEY_1], "speed_2": ["Three times as fast", KEY_2],
	"speed_3": ["Ten times as fast", KEY_3], "speed_4": ["Thirty times as fast", KEY_4], "page": ["The town panel's next page", KEY_TAB],
	"families": ["The families", KEY_L], "lens": ["What the map shows", KEY_Z], "militia": ["Call out the militia", KEY_M],
}
# Keys that always mean the same.
const FIXED: Array[int] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

# Where they are kept; tests use a file of their own.
static var path: String = "user://settings.cfg"

signal key_caught(action: String)

var size: float = AUTOMATIC
var full_screen: bool = true
var colours: String = PLAIN
# {action: key}, only those the player has moved.
var keys: Dictionary = {}
# The action waiting for its new key, "" when none is.
var waiting_for: String = ""
var filter: ColorRect = null

static func load_value(key: String, default_value: Variant) -> Variant:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return default_value
	return config.get_value("game", key, default_value)

static func save_value(key: String, value: Variant) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(path)
	config.set_value("game", key, value)
	config.save(path)

func _ready() -> void:
	size = float(load_value("size", AUTOMATIC))
	full_screen = bool(load_value("full_screen", true))
	colours = str(load_value("colours", PLAIN))
	var kept: Variant = load_value("keys", {})
	keys = clean_keys(kept if kept is Dictionary else {})
	var layer: CanvasLayer = CanvasLayer.new()
	# Over the menu too (App).
	layer.layer = 110
	add_child(layer)
	filter = ColorRect.new()
	filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.material = ShaderMaterial.new()
	(filter.material as ShaderMaterial).shader = preload("res://shaders/colour_help.gdshader")
	layer.add_child(filter)
	get_window().size_changed.connect(apply_size)
	apply_size()
	apply_colours()
	if not full_screen:
		apply_window()

# --- Size and window -------------------------------------------------------------------------------------------------

# How large to draw in a window so big: what was asked, but never so large that the pages have no room.
static func get_scale_for(window: Vector2, asked: float) -> float:
	var wanted: float = asked if asked > 0.0 else maxf(1.0, snappedf(window.y / PLAIN_HEIGHT, 0.05))
	return maxf(0.5, minf(wanted, minf(window.x / LEAST_ROOM.x, window.y / LEAST_ROOM.y)))

func apply_size() -> void:
	var window: Window = get_window()
	var scale: float = get_scale_for(Vector2(window.size), size)
	if not is_equal_approx(window.content_scale_factor, scale):
		window.content_scale_factor = scale

func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_window().mode = Window.MODE_FULLSCREEN if full_screen else Window.MODE_MAXIMIZED

func set_size(value: float) -> void:
	size = value
	save_value("size", value)
	apply_size()

func set_full_screen(on: bool) -> void:
	full_screen = on
	save_value("full_screen", on)
	apply_window()

static func name_size(value: float) -> String:
	return "Automatic" if value <= 0.0 else "%d%%" % roundi(value * 100.0)

# --- Colours ---------------------------------------------------------------------------------------------------------

static func make_basis(rows: Array) -> Basis:
	return Basis(Vector3(rows[0], rows[3], rows[6]), Vector3(rows[1], rows[4], rows[7]), Vector3(rows[2], rows[5], rows[8]))

func apply_colours() -> void:
	filter.visible = SEEN.has(colours)
	if filter.visible:
		(filter.material as ShaderMaterial).set_shader_parameter("seen", make_basis(SEEN[colours]))
		(filter.material as ShaderMaterial).set_shader_parameter("shift", make_basis(SHIFT[colours]))

func set_colours(value: String) -> void:
	colours = value if COLOUR_NAMES.has(value) else PLAIN
	save_value("colours", colours)
	apply_colours()

# --- Keys ------------------------------------------------------------------------------------------------------------

# What a settings file may hold, whatever is in it: known actions, whole keys, none twice and none of the fixed ones.
static func clean_keys(kept: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	for action: Variant in kept:
		if KEYS.has(action) and kept[action] is int and int(kept[action]) > 0 and not FIXED.has(kept[action]) and int(kept[action]) != int(KEYS[action][1]):
			found[action] = int(kept[action])
	var used: Dictionary = {}
	for action: String in KEYS:
		var key: int = int(found.get(action, KEYS[action][1]))
		if used.has(key):
			return {}
		used[key] = true
	return found

static func get_key(moved: Dictionary, action: String) -> int:
	return int(moved.get(action, KEYS[action][1]))

# The keys with an action moved to another; whichever action had that one takes the one left.
static func move_key(moved: Dictionary, action: String, key: int) -> Dictionary:
	if FIXED.has(key) or key <= 0:
		return moved
	var after: Dictionary = moved.duplicate()
	for other: String in KEYS:
		if other != action and get_key(moved, other) == key:
			after[other] = get_key(moved, action)
	after[action] = key
	return clean_keys(after)

# The key the game should hear for the one pressed: an action's own, or none (0) for one whose action has moved away.
static func translate(moved: Dictionary, pressed: int) -> int:
	for action: String in moved:
		if int(moved[action]) == pressed:
			return int(KEYS[action][1])
	for action: String in moved:
		if int(KEYS[action][1]) == pressed:
			return 0
	return pressed

func set_key(action: String, key: int) -> void:
	keys = move_key(keys, action, key)
	save_value("keys", keys)

func reset_keys() -> void:
	keys = {}
	save_value("keys", keys)

func name_key(action: String) -> String:
	return OS.get_keycode_string(get_key(keys, action))

func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null:
		return
	# What is typed into a field is only ever letters.
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	var pressed: int = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if waiting_for != "":
		if key.pressed and not key.echo:
			var action: String = waiting_for
			waiting_for = ""
			if pressed != KEY_ESCAPE:
				set_key(action, pressed)
			key_caught.emit(action)
		get_viewport().set_input_as_handled()
		return
	if keys.is_empty():
		return
	var heard: int = translate(keys, pressed)
	if heard == pressed:
		return
	if heard == 0:
		get_viewport().set_input_as_handled()
		return
	key.keycode = heard as Key
	key.physical_keycode = heard as Key
	key.unicode = heard if heard < 128 else 0
