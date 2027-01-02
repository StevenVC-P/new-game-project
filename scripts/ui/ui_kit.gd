class_name UiKit
extends RefCounted

# The one look of every panel (owner's playtest, 2026-12-28): a historical atlas and a town clerk's ledger. Warm
# parchment, dark forest green, aged brass and engraved ink. Panels, buttons, icons, portraits and notes are drawn
# here and nowhere else; the colours are VisualStyle's, so a screen that only uses those already matches.
#
# Buttons have three weights. PRIMARY is the one thing a window is for, dark green edged in brass; CHOICE is one of
# several, paper, and green once chosen; QUIET is the way back or out, underlined words. Each shows when the
# pointer is on it, when it is pressed and when it can't be.

const PRIMARY: String = "primary"
const CHOICE: String = "choice"
const QUIET: String = "quiet"
# On the dark bars.
const BAR: String = "bar"

const PAPER: Color = Color(0.957, 0.925, 0.843)
const PAPER_DEEP: Color = Color(0.925, 0.880, 0.772)
const PAPER_LIGHT: Color = Color(0.980, 0.958, 0.900)
const INK: Color = Color(0.150, 0.125, 0.090)
const INK_SOFT: Color = Color(0.390, 0.325, 0.235)
const GREEN: Color = Color(0.065, 0.190, 0.135)
const GREEN_DEEP: Color = Color(0.040, 0.115, 0.085)
const GREEN_SOFT: Color = Color(0.800, 0.840, 0.700)
const BRASS: Color = Color(0.690, 0.530, 0.230)
const BRASS_LIGHT: Color = Color(0.930, 0.750, 0.350)
const CREAM: Color = Color(0.965, 0.930, 0.830)
const CREAM_SOFT: Color = Color(0.780, 0.770, 0.660)
const RULE: Color = Color(0.755, 0.680, 0.530)

const ART: String = "res://assets/ui/"
const BODY: int = 14

static var _art: Dictionary = {}
static var _grain: Texture2D = null

# --- Letters --------------------------------------------------------------------------------------------------

static func body_font() -> Font:
	return ThemeDB.fallback_font

# Names, titles and headings.
static func title_font() -> Font:
	return WorldMapStyle.serif_bold_font()

# What people say, and stories.
static func story_font() -> Font:
	return WorldMapStyle.serif_italic_font()

# Ink on paper, cream on green: whichever reads on `ground`.
static func text_on(ground: Color) -> Color:
	return CREAM if ground.get_luminance() < 0.42 else INK

static func width_of(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x

static func wrapped(font: Font, text: String, width: float, size: int) -> PackedStringArray:
	var rows: PackedStringArray = []
	for paragraph: String in text.split("\n"):
		var row: String = ""
		for word: String in paragraph.split(" ", false):
			var longer: String = word if row == "" else row + " " + word
			if row != "" and width_of(font, longer, size) > width:
				rows.append(row)
				row = word
			else:
				row = longer
		rows.append(row)
	return rows

static func height_of(font: Font, text: String, width: float, size: int, line: float) -> float:
	return wrapped(font, text, width, size).size() * line if text != "" else 0.0

# Wrapped words from y down; returns the y under them.
static func write(canvas: CanvasItem, font: Font, text: String, x: float, y: float, width: float, size: int, color: Color, line: float = 18.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	if text == "":
		return y
	for row: String in wrapped(font, text, width, size):
		canvas.draw_string(font, Vector2(x, y + line - 4.0), row, align, width, size, color)
		y += line
	return y

# The largest size up to `size` at which a line fits.
static func fit_size(font: Font, text: String, width: float, size: int, least: int = 11) -> int:
	while size > least and width_of(font, text, size) > width:
		size -= 1
	return size

# --- Paper and frames -----------------------------------------------------------------------------------------

# Faint fibres and specks, the same everywhere: made once from a fixed seed, never from the game's own chances.
static func grain() -> Texture2D:
	if _grain == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		var image: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 7
		for y: int in range(256):
			for x: int in range(256):
				# Blended with itself shifted, so its edges meet.
				var fx: float = x / 256.0
				var fy: float = y / 256.0
				var cloud: float = lerpf(lerpf(noise.get_noise_2d(x, y), noise.get_noise_2d(x - 256, y), fx), lerpf(noise.get_noise_2d(x, y - 256), noise.get_noise_2d(x - 256, y - 256), fx), fy)
				image.set_pixel(x, y, Color(0.42, 0.29, 0.12, clampf(0.045 + cloud * 0.10 + rng.randf() * 0.030, 0.0, 0.16)))
		_grain = ImageTexture.create_from_image(image)
	return _grain

static func draw_paper(canvas: CanvasItem, rect: Rect2, color: Color = PAPER) -> void:
	canvas.draw_rect(rect, color)
	canvas.draw_texture_rect(grain(), rect, true)

# A sheet of paper edged in brass, with a fine ruled line inside it.
static func draw_panel(canvas: CanvasItem, rect: Rect2, shadow: bool = true) -> void:
	if shadow:
		for step: int in range(4):
			canvas.draw_rect(rect.grow(1.0 + step * 2.0), Color(0.0, 0.0, 0.0, 0.10))
	draw_paper(canvas, rect)
	canvas.draw_rect(rect, GREEN_DEEP, false, 1.0)
	canvas.draw_rect(rect.grow(-1.5), BRASS, false, 2.0)
	canvas.draw_rect(rect.grow(-5.0), Color(BRASS, 0.55), false, 1.0)

# A dark green band with a brass foot: the top bars and the heads of windows.
static func draw_band(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, GREEN_DEEP)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.55)), Color(GREEN, 0.75))
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 2.0, rect.size.x, 2.0), BRASS)

static func draw_rule(canvas: CanvasItem, x: float, y: float, width: float) -> void:
	canvas.draw_rect(Rect2(x, y, width, 1.0), RULE)

# A shield with a number or a letter on it: places on the map and their entries in a list, and the arms of a crown.
static func draw_shield(canvas: CanvasItem, middle: Vector2, half: float, mark: String, ground: Color, ink: Color, edge: Color = BRASS) -> void:
	var points: PackedVector2Array = [Vector2(-0.86, -1.0), Vector2(0.86, -1.0), Vector2(0.86, 0.10), Vector2(0.62, 0.62), Vector2(0.0, 1.15), Vector2(-0.62, 0.62), Vector2(-0.86, 0.10)]
	for index: int in range(points.size()):
		points[index] = middle + points[index] * half
	canvas.draw_colored_polygon(points, ground)
	points.append(points[0])
	canvas.draw_polyline(points, edge, maxf(1.0, half * 0.14), true)
	if mark != "":
		var size: int = roundi(half * 1.25)
		canvas.draw_string(title_font(), middle + Vector2(-half, size * 0.34), mark, HORIZONTAL_ALIGNMENT_CENTER, half * 2.0, size, ink)

# The first letter raised and the rest left as it is.
static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

# A note by the pointer, kept inside `area`.
static func draw_note(canvas: CanvasItem, title: String, body: String, at: Vector2, area: Rect2, tone: Color = BRASS) -> Rect2:
	var width: float = 250.0
	var rows: float = height_of(body_font(), body, width - 24.0, 13, 17.0)
	var rect: Rect2 = Rect2(at + Vector2(18.0, 16.0), Vector2(width, 34.0 + rows + 8.0))
	if rect.end.x > area.end.x - 6.0:
		rect.position.x = at.x - 14.0 - width
	rect.position.x = maxf(rect.position.x, area.position.x + 6.0)
	rect.position.y = clampf(rect.position.y, area.position.y + 6.0, maxf(area.position.y + 6.0, area.end.y - rect.size.y - 6.0))
	draw_paper(canvas, rect, PAPER_LIGHT)
	canvas.draw_rect(rect, BRASS, false, 1.0)
	canvas.draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), tone)
	write(canvas, title_font(), title, rect.position.x + 14.0, rect.position.y + 6.0, width - 24.0, 15, INK, 22.0)
	write(canvas, body_font(), body, rect.position.x + 14.0, rect.position.y + 30.0, width - 24.0, 13, INK_SOFT, 17.0)
	return rect

# --- Buttons --------------------------------------------------------------------------------------------------

# {"icon", "chosen", "enabled", "note" (a second, smaller line), "mark" (small, at the right), "tight" (a small button),
# "bar" ({"part", "color"}, a gauge under the name), "centred", "size", "mouse", "arrow"}: all may be left out.
static func draw_button(canvas: CanvasItem, rect: Rect2, text: String, kind: String = CHOICE, options: Dictionary = {}) -> void:
	var enabled: bool = options.get("enabled", true)
	var chosen: bool = options.get("chosen", false)
	var hovered: bool = enabled and options.has("mouse") and rect.has_point(options["mouse"])
	var pressed: bool = hovered and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var ground: Color = GREEN if kind == PRIMARY or (chosen and kind != BAR) else Color(0.13, 0.27, 0.20) if kind == BAR else PAPER_LIGHT
	if kind == BAR and chosen:
		ground = BRASS_LIGHT
	if not enabled:
		ground = PAPER_DEEP
	elif hovered:
		ground = ground.lightened(0.10) if ground.get_luminance() < 0.42 else ground.darkened(0.06)
	if pressed:
		ground = ground.darkened(0.18)
	var ink: Color = text_on(ground) if enabled else Color(INK_SOFT, 0.65)
	var font: Font = title_font() if kind in [PRIMARY, CHOICE] else body_font()
	var size: int = int(options.get("size", 15 if kind != BAR else 13))
	if kind == QUIET:
		var wide: float = minf(width_of(title_font(), text, size), rect.size.x)
		var color: Color = GREEN.lightened(0.18) if hovered else GREEN
		var line_y: float = rect.position.y + rect.size.y * 0.5 + size * 0.36
		canvas.draw_string(title_font(), Vector2(rect.position.x, line_y), text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, size, color)
		canvas.draw_rect(Rect2(rect.position.x, line_y + 4.0, wide, 1.0), Color(color, 0.9 if hovered else 0.45))
		return
	canvas.draw_rect(rect, ground)
	if kind == PRIMARY or chosen:
		canvas.draw_rect(rect, BRASS if not hovered else BRASS_LIGHT, false, 2.0)
	else:
		canvas.draw_rect(rect, Color(BRASS, 0.55) if kind == BAR else RULE.darkened(0.15) if not hovered else BRASS, false, 1.0)
	var tight: bool = options.get("tight", false)
	var x: float = rect.position.x + (6.0 if tight else 10.0)
	var icon: String = str(options.get("icon", ""))
	if icon != "":
		var side: float = minf(rect.size.y - 8.0, 40.0)
		draw_icon(canvas, icon, Rect2(x, rect.position.y + (rect.size.y - side) * 0.5, side, side), ink)
		x += side + (4.0 if tight else 8.0)
	var room: float = rect.end.x - x - (5.0 if tight else 8.0)
	var mark: String = str(options.get("mark", ""))
	if mark != "":
		var wide: float = width_of(body_font(), mark, 11)
		canvas.draw_string(body_font(), Vector2(rect.end.x - wide - 5.0, rect.get_center().y + 4.0), mark, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, BRASS_LIGHT if chosen else Color(0.18, 0.45, 0.20) if mark.begins_with("+") else INK_SOFT)
		room -= wide + 3.0
	if options.get("arrow", false):
		var tip: Vector2 = Vector2(rect.end.x - 14.0, rect.get_center().y)
		canvas.draw_line(tip - Vector2(16.0, 0.0), tip, ink, 1.6, true)
		canvas.draw_polyline(PackedVector2Array([tip - Vector2(6.0, 5.0), tip, tip - Vector2(6.0, -5.0)]), ink, 1.6, true)
		room -= 22.0
	size = fit_size(font, text, room, size)
	var note: String = str(options.get("note", ""))
	var middle: float = rect.get_center().y + size * 0.36
	var bar: Dictionary = options.get("bar", {})
	if not bar.is_empty():
		canvas.draw_string(font, Vector2(x, middle - 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, room, size, ink)
		draw_bar(canvas, Rect2(x, rect.get_center().y + 7.0, room, 7.0), float(bar["part"]), bar["color"])
		return
	if note != "":
		canvas.draw_string(font, Vector2(x, middle - 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, room, size, ink)
		canvas.draw_string(body_font(), Vector2(x, middle + 9.0), note, HORIZONTAL_ALIGNMENT_LEFT, room, fit_size(body_font(), note, room, 12, 10), Color(ink, 0.8))
		return
	canvas.draw_string(font, Vector2(x, middle), text, HORIZONTAL_ALIGNMENT_LEFT if icon != "" or kind == CHOICE and not options.get("centred", false) else HORIZONTAL_ALIGNMENT_CENTER, room, size, ink)

# How far something is met, 0 to 1. What is met in part never looks empty or full.
static func draw_bar(canvas: CanvasItem, rect: Rect2, part: float, color: Color) -> void:
	canvas.draw_rect(rect, PAPER_DEEP)
	var wide: float = rect.size.x * clampf(part, 0.0, 1.0)
	if part > 0.0 and part < 1.0:
		wide = clampf(wide, 3.0, rect.size.x - 3.0)
	canvas.draw_rect(Rect2(rect.position, Vector2(wide, rect.size.y)), color)
	canvas.draw_rect(rect, INK_SOFT, false, 1.0)

# A labelled row in a table of facts: an icon, what it is, and what it comes to, lined up with the rows around it.
static func draw_fact(canvas: CanvasItem, icon: String, label: String, value: String, x: float, y: float, width: float, label_width: float = 128.0, tone: Color = INK) -> float:
	var room: float = width - 42.0 - label_width
	var rows: PackedStringArray = wrapped(body_font(), value, room, BODY)
	var tall: float = maxf(33.0, rows.size() * 17.0 + 12.0)
	draw_icon(canvas, icon, Rect2(x, y + 1.0, 31.0, 31.0), INK)
	canvas.draw_string(title_font(), Vector2(x + 42.0, y + 21.0), label, HORIZONTAL_ALIGNMENT_LEFT, label_width - 6.0, BODY, INK)
	for index: int in range(rows.size()):
		canvas.draw_string(body_font(), Vector2(x + 42.0 + label_width, y + 21.0 + index * 17.0), rows[index], HORIZONTAL_ALIGNMENT_LEFT, room, BODY, tone)
	draw_rule(canvas, x, y + tall, width)
	return y + tall + 1.0

# --- Engravings -----------------------------------------------------------------------------------------------

# Ink on nothing, so it takes any colour. Made with the PC's own picture model: assets/ui/RECIPES.md.
static func get_art(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load(ART + name + ".png") as Texture2D if ResourceLoader.exists(ART + name + ".png") else null
	return _art[name]

static func draw_icon(canvas: CanvasItem, name: String, rect: Rect2, color: Color = INK) -> void:
	var art: Texture2D = get_art("icon_" + name)
	if art != null:
		canvas.draw_texture_rect(art, rect, false, color)

static func draw_vignette(canvas: CanvasItem, name: String, rect: Rect2, color: Color = INK) -> void:
	var art: Texture2D = get_art("vign_" + name)
	if art == null:
		return
	var shape: Vector2 = art.get_size()
	var wide: float = minf(rect.size.x, rect.size.y * shape.x / shape.y)
	var size: Vector2 = Vector2(wide, wide * shape.y / shape.x)
	canvas.draw_texture_rect(art, Rect2(rect.position + (rect.size - size) * 0.5, size), false, color)

# --- Faces ----------------------------------------------------------------------------------------------------

# Whose face it is: FamilyFaces.
static func draw_face(canvas: CanvasItem, face: String, rect: Rect2, framed: bool = true) -> void:
	if framed:
		canvas.draw_rect(rect, PAPER_LIGHT)
	var art: Texture2D = get_art("face_" + face.trim_suffix(FamilyFaces.MIRRORED))
	if art != null:
		# A rectangle of negative width draws the picture turned round.
		canvas.draw_texture_rect(art, Rect2(rect.position, Vector2(-rect.size.x, rect.size.y)) if face.ends_with(FamilyFaces.MIRRORED) else rect, false, INK)
	if framed:
		canvas.draw_rect(rect, BRASS, false, 1.0)
