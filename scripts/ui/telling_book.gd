class_name TellingBook
extends Control

# The realm's story as a book lying open (docs/REALM.md): a title leaf sealed like the charter, then a chapter to a
# heading, with the picture of what the town remembers of those years. Two pages show at a time. It only lays out what
# RealmTelling.tell says and keeps nothing; GameMenu opens it and has the buttons that turn it, and the wheel, a click on
# either page and Page Up and Page Down turn it too.

signal turned

const MARGIN: Vector2 = Vector2(34.0, 30.0)
const FOOT: float = 22.0
const TEXT_SIZE: int = 16
const TEXT_LINE: float = 21.0
const HEADING_SIZE: int = 21
const HEADING_LINE: float = 34.0
const AFTER_LINE: float = 7.0
const AFTER_PART: float = 18.0
# The years stand in the margin, before what happened in them.
const YEAR_WIDTH: float = 62.0
# A heading goes over the page unless this many lines can follow it.
const KEEP_WITH: int = 3

var parts: Array = []
# What stands on each page: [{"kind" (title, heading, picture, rule, year, text, seal), "y", "x", "text"}].
var pages: Array = []
var opened: int = 0

func setup(told: Array, size_wanted: Vector2) -> void:
	parts = told
	custom_minimum_size = size_wanted
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pages = lay_out(told, get_page_size(size_wanted))

static func get_page_size(whole: Vector2) -> Vector2:
	return Vector2(whole.x * 0.5 - MARGIN.x * 2.0, whole.y - MARGIN.y * 2.0 - FOOT)

# "Year 12. Fever took nine." is ["Year 12", "Fever took nine."]; anything else has no year.
static func split_year(line: String) -> PackedStringArray:
	var ends: int = line.find(". ")
	if line.begins_with("Year ") and ends > 0 and line.substr(5, ends - 5).is_valid_int():
		return [line.left(ends), line.substr(ends + 2)]
	return ["", line]

static func lay_out(told: Array, page: Vector2) -> Array:
	var laid: Array = [[]]
	if told.is_empty():
		return laid
	var title: Dictionary = told[0]
	laid[0].append({"kind": "title", "y": page.y * 0.20, "text": str(title["heading"])})
	var y: float = page.y * 0.20 + 92.0
	for line: String in title["lines"]:
		for row: String in UiKit.wrapped(UiKit.story_font(), line, page.x - 40.0, TEXT_SIZE + 1):
			laid[0].append({"kind": "span", "y": y, "text": row})
			y += TEXT_LINE + 2.0
	laid[0].append({"kind": "seal", "y": page.y * 0.78})
	laid.append([])
	y = 0.0
	for part: Dictionary in told.slice(1):
		var picture: String = str(part.get("scene", ""))
		var tall: float = roundf(page.x * ScenePictures.SHAPE) + 12.0 if picture != "" else 0.0
		if y > 0.0 and y + tall + HEADING_LINE + 8.0 + KEEP_WITH * TEXT_LINE > page.y:
			laid.append([])
			y = 0.0
		if picture != "":
			laid[-1].append({"kind": "picture", "y": y, "text": picture})
			y += tall
		laid[-1].append({"kind": "heading", "y": y, "text": str(part["heading"])})
		y += HEADING_LINE + 8.0
		for line: String in part["lines"]:
			var said: PackedStringArray = split_year(line)
			var x: float = YEAR_WIDTH if said[0] != "" else 0.0
			var first: bool = true
			for row: String in UiKit.wrapped(UiKit.story_font(), said[1], page.x - x, TEXT_SIZE):
				if y + TEXT_LINE > page.y:
					laid.append([])
					y = 0.0
				if first and x > 0.0:
					laid[-1].append({"kind": "year", "y": y, "text": said[0]})
				laid[-1].append({"kind": "text", "x": x, "y": y, "text": row})
				first = false
				y += TEXT_LINE
			y += AFTER_LINE
		y += AFTER_PART
	return laid

func can_turn(by: int) -> bool:
	return opened + by * 2 >= 0 and opened + by * 2 < pages.size()

func turn(by: int) -> void:
	if can_turn(by):
		opened += by * 2
		queue_redraw()
		turned.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				turn(1 if event.position.x > size.x * 0.5 else -1)
			MOUSE_BUTTON_WHEEL_DOWN:
				turn(1)
			MOUSE_BUTTON_WHEEL_UP:
				turn(-1)
			_:
				return
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and is_visible_in_tree() and (event.is_action("ui_page_down") or event.is_action("ui_page_up")):
		turn(1 if event.is_action("ui_page_down") else -1)
		get_viewport().set_input_as_handled()

# All it says, for a test or a reader aloud.
func get_text() -> String:
	var said: PackedStringArray = []
	for page: Array in pages:
		for item: Dictionary in page:
			if not str(item["kind"]) in ["picture", "seal"]:
				said.append(str(item["text"]))
	return " ".join(said)

func _draw() -> void:
	var whole: Rect2 = Rect2(Vector2.ZERO, size)
	UiKit.draw_panel(self, whole)
	var middle: float = roundf(size.x * 0.5)
	# The pages dip into the spine.
	for step: int in range(14):
		var shade: Color = Color(UiKit.INK, 0.11 * pow(1.0 - step / 14.0, 2.0))
		draw_rect(Rect2(middle - 2.0 * (step + 1), 6.0, 2.0, size.y - 12.0), shade)
		draw_rect(Rect2(middle + 2.0 * step, 6.0, 2.0, size.y - 12.0), shade)
	var page: Vector2 = get_page_size(size)
	for side: int in range(2):
		var index: int = opened + side
		if index < pages.size():
			draw_page(pages[index], Vector2(side * middle + MARGIN.x, MARGIN.y), page)
			if index > 0:
				draw_string(UiKit.story_font(), Vector2(side * middle + MARGIN.x, size.y - 16.0), str(index), HORIZONTAL_ALIGNMENT_CENTER, page.x, 13, UiKit.INK_SOFT)

func draw_page(items: Array, at: Vector2, page: Vector2) -> void:
	for item: Dictionary in items:
		var y: float = at.y + float(item["y"])
		match str(item["kind"]):
			"title":
				var font: Font = UiKit.title_font()
				var size_fits: int = UiKit.fit_size(font, str(item["text"]), page.x, 34, 18)
				draw_string(font, Vector2(at.x, y + 30.0), str(item["text"]), HORIZONTAL_ALIGNMENT_CENTER, page.x, size_fits, UiKit.INK)
				draw_flourish(Vector2(at.x + page.x * 0.5, y + 58.0), page.x * 0.36)
			"span":
				draw_string(UiKit.story_font(), Vector2(at.x + 20.0, y + 16.0), str(item["text"]), HORIZONTAL_ALIGNMENT_CENTER, page.x - 40.0, TEXT_SIZE + 1, UiKit.INK_SOFT)
			"seal":
				CharterWindow.draw_seal(self, Vector2(at.x + page.x * 0.5, y), 40.0)
			"picture":
				var art: Texture2D = ScenePictures.get_picture(str(item["text"]))
				var frame: Rect2 = Rect2(at.x, y, page.x, roundf(page.x * ScenePictures.SHAPE))
				if art != null:
					draw_texture_rect(art, frame, false)
					draw_rect(frame, UiKit.BRASS, false, 1.5)
			"heading":
				draw_string(UiKit.title_font(), Vector2(at.x, y + 22.0), str(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, page.x, HEADING_SIZE, UiKit.GREEN)
				UiKit.draw_rule(self, at.x, y + HEADING_LINE - 3.0, page.x)
			"year":
				draw_string(UiKit.title_font(), Vector2(at.x, y + 15.0), str(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, YEAR_WIDTH - 4.0, 13, UiKit.BRASS.darkened(0.25))
			"text":
				draw_string(UiKit.story_font(), Vector2(at.x + float(item["x"]), y + 16.0), str(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, UiKit.INK)

# A rule that swells to a lozenge in its middle.
func draw_flourish(at: Vector2, half: float) -> void:
	draw_line(at - Vector2(half, 0.0), at - Vector2(12.0, 0.0), UiKit.BRASS, 1.5, true)
	draw_line(at + Vector2(12.0, 0.0), at + Vector2(half, 0.0), UiKit.BRASS, 1.5, true)
	draw_colored_polygon([at + Vector2(0.0, -5.0), at + Vector2(8.0, 0.0), at + Vector2(0.0, 5.0), at + Vector2(-8.0, 0.0)], UiKit.BRASS)
