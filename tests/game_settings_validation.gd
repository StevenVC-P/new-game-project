extends SceneTree

# The player's settings (GameSettings): how large everything is drawn, colours for colour-blind players, keys that move and
# change places, what a damaged settings file does, and the menu's pages.

const PATH: String = "user://test_settings.cfg"

var failure_count: int = 0

func _init() -> void:
	GameSettings.path = PATH
	call_deferred("run_all")

func run_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	test_size()
	test_colours()
	test_keys()
	test_a_damaged_file()
	await test_pressing()
	await test_the_pages()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	if failure_count > 0:
		push_error("Game settings validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Game settings validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func test_size() -> void:
	_check(is_equal_approx(GameSettings.get_scale_for(Vector2(1920, 1080), GameSettings.AUTOMATIC), 1.1), "a full-HD screen is drawn a little larger: %.2f" % GameSettings.get_scale_for(Vector2(1920, 1080), 0.0))
	_check(GameSettings.get_scale_for(Vector2(3840, 2160), GameSettings.AUTOMATIC) >= 2.0, "4K at twice the size or more")
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1366, 768), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3840, 2160)]:
		for size: float in GameSettings.SIZES:
			var room: Vector2 = screen / GameSettings.get_scale_for(screen, size)
			_check(room.x >= GameSettings.LEAST_ROOM.x - 0.5 and room.y >= GameSettings.LEAST_ROOM.y - 0.5, "%s at %s leaves room: %s" % [screen, GameSettings.name_size(size), room])

func see(kind: String, colour: Color, helped: bool) -> Vector3:
	var light: Color = colour.srgb_to_linear()
	var seen: Vector3 = Vector3(light.r, light.g, light.b)
	var basis: Basis = GameSettings.make_basis(GameSettings.SEEN[kind])
	if helped:
		seen = (seen + GameSettings.make_basis(GameSettings.SHIFT[kind]) * (seen - (basis * seen).clamp(Vector3.ZERO, Vector3.ONE))).clamp(Vector3.ZERO, Vector3.ONE)
	seen = (basis * seen).clamp(Vector3.ZERO, Vector3.ONE)
	# Oklab, where equal distances look equally different.
	var l: float = pow(0.4122214708 * seen.x + 0.5363325363 * seen.y + 0.0514459929 * seen.z, 1.0 / 3.0)
	var m: float = pow(0.2119034982 * seen.x + 0.6806995451 * seen.y + 0.1073969566 * seen.z, 1.0 / 3.0)
	var s: float = pow(0.0883024619 * seen.x + 0.2817188376 * seen.y + 0.6299787005 * seen.z, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s)

func test_colours() -> void:
	var basis: Basis = GameSettings.make_basis([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0])
	_check(basis * Vector3(1, 0, 0) == Vector3(1, 4, 7), "rows are rows")
	# The pair each kind of eye finds hardest is further apart with help than without.
	for hard: Array in [["protan", "good", "caution"], ["deutan", "good", "caution"], ["tritan", "good", "info"]]:
		var one: Color = SidebarPainter.tone_color(hard[1])
		var two: Color = SidebarPainter.tone_color(hard[2])
		_check(see(hard[0], one, true).distance_to(see(hard[0], two, true)) > see(hard[0], one, false).distance_to(see(hard[0], two, false)), "%s: %s and %s are told apart more easily" % hard)

func test_keys() -> void:
	_check(GameSettings.translate({}, KEY_L) == KEY_L, "a key not moved is itself")
	var moved: Dictionary = GameSettings.move_key({}, "families", KEY_F)
	_check(GameSettings.translate(moved, KEY_F) == KEY_L and GameSettings.translate(moved, KEY_L) == 0, "a moved key is heard as the old one, and the old one no more")
	moved = GameSettings.move_key(moved, "lens", KEY_F)
	_check(GameSettings.get_key(moved, "lens") == KEY_F and GameSettings.get_key(moved, "families") == KEY_Z and GameSettings.translate(moved, KEY_Z) == KEY_L, "two that meet change places")
	_check(GameSettings.move_key(moved, "pause", KEY_ESCAPE) == moved, "Escape stays the menu's")
	_check(GameSettings.move_key(moved, "families", KEY_L).size() == 1, "a key moved home is forgotten: %s" % str(GameSettings.move_key(moved, "families", KEY_L)))

func test_a_damaged_file() -> void:
	_check(GameSettings.clean_keys({"pause": "x", "fly": KEY_F, 3: 4, "lens": KEY_ESCAPE, "page": -2}).is_empty(), "nonsense is left out")
	_check(GameSettings.clean_keys({"pause": KEY_P, "lens": KEY_P}).is_empty(), "and two actions on one key put everything back")

func press(key: int, unicode: int = 0) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key as Key
	event.physical_keycode = key as Key
	event.unicode = unicode
	event.pressed = true
	return event

class Listener extends Node:
	var heard: Array[int] = []
	func _input(event: InputEvent) -> void:
		if event is InputEventKey:
			heard.append((event as InputEventKey).keycode)

func test_pressing() -> void:
	var listener: Listener = Listener.new()
	root.add_child(listener)
	var settings: GameSettings = GameSettings.new()
	root.add_child(settings)
	await process_frame
	settings.set_key("pause", KEY_P)
	root.push_input(press(KEY_P))
	root.push_input(press(KEY_SPACE))
	root.push_input(press(KEY_L))
	_check(listener.heard == ([KEY_SPACE, KEY_L] as Array[int]), "the game hears its own keys: %s" % str(listener.heard))
	settings.waiting_for = "lens"
	root.push_input(press(KEY_X))
	_check(GameSettings.get_key(settings.keys, "lens") == KEY_X and listener.heard.size() == 2, "a key being chosen isn't played")
	var field: LineEdit = LineEdit.new()
	root.add_child(field)
	field.grab_focus()
	root.push_input(press(KEY_P, 112))
	_check(field.text == "p", "and typing a name is only typing: \"%s\"" % field.text)
	field.free()
	settings.free()
	settings = GameSettings.new()
	root.add_child(settings)
	_check(GameSettings.get_key(settings.keys, "pause") == KEY_P, "they are kept for the next game")
	settings.reset_keys()
	settings.free()
	listener.free()

func test_the_pages() -> void:
	var settings: GameSettings = GameSettings.new()
	root.add_child(settings)
	var menu: GameMenu = GameMenu.new()
	menu.setup(SaveStore.new("user://test_settings_saves"))
	menu.settings = settings
	root.add_child(menu)
	menu.show_start()
	press_button(menu, "Settings")
	press_button(menu, "Colours")
	press_button(menu, "For weak green")
	_check(settings.colours == "deutan" and settings.filter.visible, "a colour choice takes hold at once")
	press_button(menu, "As drawn")
	press_button(menu, "Back")
	press_button(menu, "Size")
	press_button(menu, "115%")
	_check(is_equal_approx(settings.size, 1.15), "and a size")
	press_button(menu, "Automatic")
	press_button(menu, "Back")
	press_button(menu, "Keys")
	press_button(menu, "Z")
	_check(settings.waiting_for == "lens", "a key's button waits for a new one")
	root.push_input(press(KEY_X))
	await process_frame
	_check(find_button(menu, "X") != null and settings.waiting_for == "", "and shows it")
	press_button(menu, "Put them all back")
	_check(settings.keys.is_empty(), "all can be put back")
	menu.go_back()
	_check(find_button(menu, "Sound") != null, "Escape goes back a page")
	menu.free()
	settings.free()

func find_button(menu: GameMenu, text: String) -> Button:
	for node: Node in menu.content.find_children("*", "Button", true, false):
		if not node.is_queued_for_deletion() and (node as Button).text.trim_prefix("[x] ").begins_with(text):
			return node
	return null

func press_button(menu: GameMenu, text: String) -> void:
	var button: Button = find_button(menu, text)
	_check(button != null, "there is a button \"%s\"" % text)
	if button != null:
		button.pressed.emit()
