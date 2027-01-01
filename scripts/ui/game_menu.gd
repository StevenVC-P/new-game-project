class_name GameMenu
extends Control

# The start menu and the in-game menu: continue, new world, save, load, quit. It only shows
# pages and reports choices; scripts/app.gd acts on them. Built from Godot controls (unlike the
# hand-drawn game panels) because it needs a text field, a scrolling list, and keyboard focus.

signal continue_requested(path: String)
signal new_world_requested
# A new game at a founded town's start: same world, site, founding day and founding families.
signal replay_requested
# How this game differs from others of its kind, played again (EveningWindow).
signal evening_requested
signal load_requested(path: String)
signal save_requested(slot_name: String)
signal resume_requested
signal quit_to_start_requested
signal quit_requested
signal auto_pause_chosen(on: bool)
signal town_renamed(new_name: String)
# A button was pressed (for its sound), and a volume moved (TownSound.VOLUMES).
signal pressed
signal volume_changed(setting: String, value: float)

const PANEL_WIDTH: float = 900.0
# The first page has short words on it, and a picture behind it to see.
const START_WIDTH: float = 440.0
const LIST_HEIGHT: float = 260.0
const BACKDROP_IN_GAME: Color = Color(0.0, 0.0, 0.0, 0.55)
const TELLING_SIZE: Vector2 = Vector2(760.0, 620.0)
const BOOK_SIZE: Vector2 = Vector2(980.0, 640.0)

var store: SaveStore
# Offered as the name of a new save.
var suggested_save_name: String = ""
# Whether a town is on the screen to play the evening before over.
var has_evening: bool = false
# The town in hand, for the Your town page: {"name", "auto_pause"}; empty before founding.
var town_rules: Dictionary = {}
# RealmTelling.tell, as the menu was opened.
var telling: Array[Dictionary] = []
# Whether a game is running behind the menu: Back and Escape return to the pause page then.
var in_game: bool = false
# The player's volumes, by setting (TownSound.VOLUMES).
var volumes: Dictionary = {}
# The player's other settings (App), null where a tool shows the menu alone.
var settings: GameSettings = null
# What was written about a session that never closed (CrashRecord), "" when the last one did.
var crash_record: String = ""
var backdrop: ColorRect
# Behind every page while no game is open.
var painting: TitlePainting
var panel: PanelContainer
var content: VBoxContainer
# Escape goes back to this page (null: resume the game).
var back_action: Callable = Callable()

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = make_theme()
	backdrop = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	painting = TitlePainting.new()
	add_child(painting)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 22)
	panel.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)

func setup(save_store: SaveStore) -> void:
	store = save_store

# --- Pages -------------------------------------------------------------------------------------

func show_start() -> void:
	in_game = false
	open_page(VisualStyle.COLOR_UI_BACKGROUND, Callable())
	panel.custom_minimum_size.x = START_WIDTH
	add_title(ProjectSettings.get_setting("application/config/name", "New Game"))
	var latest: Dictionary = store.latest()
	var continue_button: Button = add_button("Continue", func() -> void: continue_requested.emit(latest["path"]))
	if latest.is_empty():
		continue_button.disabled = true
	else:
		add_note(describe(latest))
	var new_button: Button = add_button("New world", new_world_requested.emit)
	var place: String = str(latest.get("place", ""))
	add_button("Play the last town's start again", replay_requested.emit).disabled = place == "" or place.begins_with("Exploring")
	var load_button: Button = add_button("Load game", show_load)
	load_button.disabled = latest.is_empty()
	add_button("Settings", show_settings.bind(show_start))
	add_button("Quit", quit_requested.emit)
	if crash_record != "":
		add_note("Last time the game stopped without closing. Your games are kept up to their last save. What it was doing is written down in a file on this computer; nothing has been sent anywhere.")
		add_button("Show the file", func() -> void: OS.shell_show_in_file_manager(ProjectSettings.globalize_path(crash_record)))
	(new_button if latest.is_empty() else continue_button).grab_focus()

func show_pause() -> void:
	in_game = true
	open_page(BACKDROP_IN_GAME, resume_requested.emit)
	add_title("Paused")
	add_button("Resume", resume_requested.emit).grab_focus()
	add_button("Save game", show_save)
	add_button("Load game", show_load).disabled = store.list().is_empty()
	add_button("Your town", show_town_rules).disabled = town_rules.is_empty()
	add_button("Your story so far", show_telling.bind(show_pause)).disabled = telling.is_empty()
	var how_played: Button = add_button("How this game is played", evening_requested.emit)
	how_played.disabled = not has_evening
	how_played.tooltip_text = "" if has_evening else "Open one of your towns first: its families show you."
	add_button("Settings", show_settings.bind(show_pause))
	add_button("Play this start again", replay_requested.emit).disabled = town_rules.is_empty()
	add_button("Quit to start menu", quit_to_start_requested.emit)
	add_button("Quit game", quit_requested.emit)
	add_note("Leaving or quitting saves to the autosave first. Playing a start again founds on the same world, site and day with the same families.")

# The realm's story (RealmTelling.tell), a book to leaf through (TellingBook); `back` is where it was opened from.
func show_telling(back: Callable) -> void:
	if telling.is_empty():
		show_parts([{"heading": "Your story so far", "lines": ["There is nothing to tell yet."]}], back)
		return
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	var room: Vector2 = get_viewport_rect().size
	var book: TellingBook = TellingBook.new()
	book.setup(telling, Vector2(minf(BOOK_SIZE.x, room.x - 80.0), clampf(room.y - 130.0, 320.0, BOOK_SIZE.y)))
	content.add_child(book)
	var row: HBoxContainer = add_row()
	var earlier: Button = add_button("Turn back", book.turn.bind(-1), row)
	add_button("Close the book", back, row)
	var later: Button = add_button("Turn the page", book.turn.bind(1), row)
	var follow: Callable = func() -> void:
		earlier.disabled = not book.can_turn(-1)
		later.disabled = not book.can_turn(1)
	book.turned.connect(follow)
	follow.call()
	(row.get_child(1) as Button if later.disabled else later).grab_focus()

func show_credits(back: Callable) -> void:
	show_parts(Credits.tell(), back)

# A long piece in parts, [{heading, lines}], the first its title.
func show_parts(parts: Array, back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title(str(parts[0]["heading"]))
	add_note(" ".join(parts[0]["lines"]))
	if parts.size() == 1:
		add_button("Back", back).grab_focus()
		return
	var page: RichTextLabel = RichTextLabel.new()
	page.custom_minimum_size = Vector2(TELLING_SIZE.x, minf(TELLING_SIZE.y, get_viewport_rect().size.y - 260.0))
	page.focus_mode = Control.FOCUS_ALL
	page.add_theme_constant_override("line_separation", 4)
	for part: Dictionary in parts.slice(1):
		page.push_color(VisualStyle.COLOR_UI_TITLE)
		page.push_font_size(19)
		page.add_text(str(part["heading"]) + "\n")
		page.pop()
		page.pop()
		for line: String in part["lines"]:
			page.add_text(line + "\n")
		page.push_font_size(8)
		page.add_text("\n")
		page.pop()
	content.add_child(page)
	add_button("Back", back).grab_focus()

# Everything about how the game is shown, heard and worked; kept across games (GameSettings).
func show_settings(back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Settings")
	var again: Callable = show_settings.bind(back)
	add_button("Sound", show_sound.bind(again)).grab_focus()
	if settings != null:
		add_button("Size of text and panels: %s" % GameSettings.name_size(settings.size), show_sizes.bind(again))
		add_button("Colours: %s" % str(GameSettings.COLOUR_NAMES[settings.colours]).to_lower(), show_colours.bind(again))
		add_button("Keys", show_keys.bind(again))
		add_button("Window: %s" % ("the whole screen" if settings.full_screen else "a window"), func() -> void:
			settings.set_full_screen(not settings.full_screen)
			again.call())
	add_button("Credits and licences", show_credits.bind(again))
	add_button("Back", back)

func show_sizes(back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Size of text and panels")
	add_note("Automatic draws everything larger on a taller screen. A size that would leave no room for the town's panel is drawn as large as fits.")
	add_choices(GameSettings.SIZES.map(func(size: float) -> Array: return [GameSettings.name_size(size), is_equal_approx(size, settings.size), func() -> void:
		settings.set_size(size)
		show_sizes(back)]))
	add_button("Back", back).grab_focus()

func show_colours(back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Colours")
	add_note("For eyes that see red, green or blue weakly, colours that would look alike are moved apart, on the map and the panels. Good, careful and bad news also have shapes of their own.")
	add_choices(GameSettings.COLOUR_NAMES.keys().map(func(kind: String) -> Array: return [GameSettings.COLOUR_NAMES[kind], kind == settings.colours, func() -> void:
		settings.set_colours(kind)
		show_colours(back)]))
	var row: HBoxContainer = add_row()
	for tone: String in [SidebarPainter.TONE_GOOD, SidebarPainter.TONE_CAUTION, SidebarPainter.TONE_ALERT, SidebarPainter.TONE_INFO]:
		var patch: ColorRect = ColorRect.new()
		patch.color = SidebarPainter.tone_color(tone)
		patch.custom_minimum_size = Vector2(90.0, 28.0)
		row.add_child(patch)
	add_button("Back", back).grab_focus()

func show_keys(back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, func() -> void:
		settings.waiting_for = ""
		back.call())
	add_title("Keys")
	add_note("Choose one, then press its new key. If another uses that key, the two change places. The arrow keys move the map, and Escape opens and closes this menu.")
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)
	for action: String in GameSettings.KEYS:
		var label: Label = Label.new()
		label.text = GameSettings.KEYS[action][0]
		grid.add_child(label)
		add_button("Press a key..." if settings.waiting_for == action else settings.name_key(action), func() -> void:
			settings.waiting_for = action
			show_keys(back), grid)
	if not settings.key_caught.is_connected(on_key_caught):
		settings.key_caught.connect(on_key_caught)
	keys_back = back
	add_button("Put them all back", func() -> void:
		settings.reset_keys()
		show_keys(back)).disabled = settings.keys.is_empty()
	add_button("Back", back_action).grab_focus()

# Where the keys page was opened from, to show it again once a key is caught.
var keys_back: Callable = Callable()

func on_key_caught(_action: String) -> void:
	show_keys(keys_back)

# One button a choice, the one in force marked: [[text, chosen, what it does]], three to a row.
func add_choices(choices: Array) -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3 if choices.size() > 4 else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for choice: Array in choices:
		var button: Button = add_button(("[x] " if choice[1] else "") + str(choice[0]), choice[2], grid)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# How loud each part of the game is; heard as it is moved, and kept across games.
func show_sound(back: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Sound")
	for row: Array in [["volume_all", "Everything"], ["volume_music", "Music"], ["volume_country", "Wind, birds and the town at work"], ["volume_events", "Bells and other signals"]]:
		var label: Label = Label.new()
		label.text = row[1]
		content.add_child(label)
		var slider: HSlider = HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(0.0, 28.0)
		slider.value = float(volumes.get(row[0], TownSound.VOLUMES[row[0]]))
		slider.value_changed.connect(func(value: float) -> void:
			volumes[row[0]] = value
			volume_changed.emit(row[0], value))
		content.add_child(slider)
	add_button("Back", back).grab_focus()

# The town's name, and how the game treats its decisions.
func show_town_rules() -> void:
	open_page(BACKDROP_IN_GAME, show_pause)
	add_title(String(town_rules["name"]))
	var name_field: LineEdit = LineEdit.new()
	name_field.text = String(town_rules["name"])
	name_field.max_length = 24
	content.add_child(name_field)
	var rename: Button = add_button("Rename the town", func() -> void: town_renamed.emit(name_field.text))
	rename.disabled = true
	name_field.text_changed.connect(func(text: String) -> void: rename.disabled = text.strip_edges() == "" or text.strip_edges() == String(town_rules["name"]))
	name_field.text_submitted.connect(func(text: String) -> void: town_renamed.emit(text))
	var pausing: bool = bool(town_rules.get("auto_pause", true))
	add_button(("[x] " if pausing else "[  ] ") + "Pause when a family brings a petition or the council sits", func() -> void: auto_pause_chosen.emit(not pausing))
	add_note("Unanswered petitions lapse after a month. The family goes on as it would have.")
	add_button("Back", show_pause).grab_focus()

func show_save() -> void:
	open_page(BACKDROP_IN_GAME, show_pause)
	add_title("Save game")
	var name_field: LineEdit = LineEdit.new()
	name_field.placeholder_text = "Name of the save"
	name_field.text = suggested_save_name
	name_field.max_length = 48
	content.add_child(name_field)
	var saves: ItemList = add_save_list(false)
	add_note("Pick a save to overwrite it, or type a new name.")
	var row: HBoxContainer = add_row()
	var save_button: Button = add_button("Save", func() -> void: save_requested.emit(name_field.text.strip_edges()), row)
	add_button("Back", show_pause, row)
	var refresh: Callable = func(text: String) -> void:
		save_button.disabled = text.strip_edges() == ""
		save_button.text = "Overwrite" if FileAccess.file_exists(store.slot_path(text)) else "Save"
	var submit: Callable = func(_text: String) -> void:
		if not save_button.disabled:
			save_button.pressed.emit()
	var pick: Callable = func(index: int) -> void:
		name_field.text = saves.get_item_metadata(index)["name"]
		refresh.call(name_field.text)
	name_field.text_changed.connect(refresh)
	name_field.text_submitted.connect(submit)
	saves.item_selected.connect(pick)
	refresh.call(name_field.text)
	name_field.grab_focus()
	name_field.select_all()

func show_load() -> void:
	var back: Callable = show_pause if in_game else show_start
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Load game")
	var saves: ItemList = add_save_list(true)
	if in_game:
		add_note("Progress since the last save will be lost.")
	var row: HBoxContainer = add_row()
	var load_button: Button = add_button("Load", func() -> void: load_requested.emit(selected_path(saves)), row)
	var delete_button: Button = add_button("Delete", func() -> void: confirm_delete(saves.get_item_metadata(saves.get_selected_items()[0])), row)
	add_button("Back", back, row)
	var refresh: Callable = func() -> void:
		load_button.disabled = not saves.is_anything_selected()
		delete_button.disabled = not saves.is_anything_selected()
	saves.item_selected.connect(func(_index: int) -> void: refresh.call())
	saves.item_activated.connect(func(index: int) -> void: load_requested.emit(saves.get_item_metadata(index)["path"]))
	if saves.item_count > 0:
		saves.select(0)
		saves.grab_focus()
	refresh.call()

func confirm_delete(header: Dictionary) -> void:
	var back: Callable = show_load
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, back)
	add_title("Delete save?")
	add_note(describe(header))
	var row: HBoxContainer = add_row()
	var delete: Callable = func() -> void:
		store.delete(header["path"])
		show_load()
	add_button("Delete", delete, row).add_theme_stylebox_override("normal", button_box(VisualStyle.COLOR_UI_BUTTON_DANGER))
	add_button("Keep it", back, row).grab_focus()

func show_message(text: String, then: Callable) -> void:
	open_page(BACKDROP_IN_GAME if in_game else VisualStyle.COLOR_UI_BACKGROUND, then)
	add_note(text)
	add_button("OK", then).grab_focus()

func show_busy(text: String) -> void:
	open_page(VisualStyle.COLOR_UI_BACKGROUND, Callable())
	add_title(text)

func hide_menu() -> void:
	visible = false

# Escape: back one page, or out of the menu.
func go_back() -> void:
	if back_action.is_valid():
		back_action.call()

# --- Building blocks ---------------------------------------------------------------------------

func open_page(backdrop_color: Color, back: Callable) -> void:
	visible = true
	backdrop.color = backdrop_color
	painting.visible = not in_game
	panel.custom_minimum_size.x = PANEL_WIDTH
	back_action = back
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()

func add_title(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_font_override("font", UiKit.title_font())
	label.add_theme_color_override("font_color", VisualStyle.COLOR_UI_TITLE)
	content.add_child(label)

func add_note(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", VisualStyle.COLOR_UI_TEXT_MUTED)
	content.add_child(label)

func add_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	return row

func add_button(text: String, action: Callable, parent: Container = null) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150.0 if parent != null else 0.0, 36.0)
	button.pressed.connect(pressed.emit)
	button.pressed.connect(action)
	(parent if parent != null else content).add_child(button)
	return button

# Saved games, newest first; each item's metadata is its header. The autosave is offered for
# loading but not as a name to save under.
func add_save_list(include_autosave: bool) -> ItemList:
	var list: ItemList = ItemList.new()
	list.custom_minimum_size = Vector2(0.0, LIST_HEIGHT)
	for header: Dictionary in store.list():
		if not include_autosave and header["name"] == SaveStore.AUTOSAVE_SLOT:
			continue
		var index: int = list.add_item(describe(header))
		list.set_item_metadata(index, header)
	content.add_child(list)
	return list

func selected_path(list: ItemList) -> String:
	return list.get_item_metadata(list.get_selected_items()[0])["path"]

static func describe(header: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray([String(header["name"]), String(header["place"]), String(header["date"])])
	if int(header.get("population", 0)) > 0:
		var towns: int = int(header.get("towns", 1))
		parts.append(("" if towns < 2 else "%d towns, " % towns) + TakenTown.format_people(int(header["population"])) + " people")
	var bias_seconds: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var saved: String = Time.get_datetime_string_from_unix_time(int(header["saved_unix"]) + bias_seconds, true)
	parts.append("saved " + saved.replace("T", " ").left(16))
	return "  |  ".join(parts)

# --- Look ----------------------------------------------------------------------------------------

static func make_theme() -> Theme:
	var menu_theme: Theme = Theme.new()
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = VisualStyle.COLOR_UI_POPUP_BACKGROUND
	panel.border_color = VisualStyle.COLOR_UI_OVERLAY_BORDER
	panel.set_border_width_all(2)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	panel.shadow_size = 10
	menu_theme.set_stylebox("panel", "PanelContainer", panel)
	menu_theme.set_stylebox("normal", "Button", button_box(VisualStyle.COLOR_UI_BUTTON_BACKGROUND))
	menu_theme.set_stylebox("hover", "Button", button_box(VisualStyle.COLOR_UI_BUTTON_ACTIVE))
	menu_theme.set_stylebox("pressed", "Button", button_box(VisualStyle.COLOR_UI_BUTTON_CONFIRM))
	menu_theme.set_stylebox("focus", "Button", focus_box())
	menu_theme.set_stylebox("disabled", "Button", button_box(VisualStyle.COLOR_UI_BUTTON_DISABLED))
	menu_theme.set_font("font", "Button", UiKit.title_font())
	menu_theme.set_color("font_color", "Button", VisualStyle.COLOR_UI_TEXT)
	menu_theme.set_color("font_focus_color", "Button", VisualStyle.COLOR_UI_TEXT)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		menu_theme.set_color(state, "Button", UiKit.CREAM)
	menu_theme.set_color("font_selected_color", "ItemList", UiKit.CREAM)
	menu_theme.set_color("font_hovered_color", "ItemList", VisualStyle.COLOR_UI_TITLE)
	menu_theme.set_color("font_placeholder_color", "LineEdit", VisualStyle.COLOR_UI_TEXT_MUTED)
	menu_theme.set_color("caret_color", "LineEdit", VisualStyle.COLOR_UI_TEXT)
	menu_theme.set_color("default_color", "RichTextLabel", VisualStyle.COLOR_UI_TEXT)
	menu_theme.set_color("font_disabled_color", "Button", VisualStyle.COLOR_UI_TEXT_MUTED * Color(1, 1, 1, 0.6))
	menu_theme.set_color("font_color", "Label", VisualStyle.COLOR_UI_TEXT)
	menu_theme.set_stylebox("panel", "ItemList", button_box(VisualStyle.COLOR_UI_PANEL_BACKGROUND))
	menu_theme.set_stylebox("selected", "ItemList", button_box(VisualStyle.COLOR_UI_BUTTON_ACTIVE))
	menu_theme.set_stylebox("selected_focus", "ItemList", button_box(VisualStyle.COLOR_UI_BUTTON_ACTIVE))
	menu_theme.set_color("font_color", "ItemList", VisualStyle.COLOR_UI_TEXT_NORMAL)
	menu_theme.set_stylebox("normal", "LineEdit", button_box(VisualStyle.COLOR_UI_PANEL_BACKGROUND))
	menu_theme.set_stylebox("focus", "LineEdit", focus_box())
	menu_theme.set_color("font_color", "LineEdit", VisualStyle.COLOR_UI_TEXT)
	return menu_theme

static func button_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = VisualStyle.COLOR_UI_OPTION_BORDER
	box.set_border_width_all(1)
	box.set_content_margin_all(8)
	return box

static func focus_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = VisualStyle.COLOR_UI_OVERLAY_BORDER
	box.set_border_width_all(2)
	return box
