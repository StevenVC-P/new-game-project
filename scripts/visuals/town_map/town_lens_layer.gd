class_name TownLensLayer
extends TownMapLayer

# A map lens (sprint GEO1a; docs/TOWN_MAP.md, Lenses): the land dimmed under a light wash, and the
# tiles the chosen lens names (TownLenses.get_tiles) tinted by kind, the value setting how strong;
# with a legend and the lens's summary in a panel at the map area's lower left. Above the
# buildings, so fields show their soil, and below the overlay, so selection and walkers stay on top.
#
# The lens reads the town only when it is recorded: when the lens changes, once a day, or when the
# land or layout changes, never every frame. With no lens it draws nothing, so the map is as before.

const COLOR_WASH: Color = Color(0.06, 0.06, 0.05, 0.38)
const COLOR_PANEL: Color = Color(0.957, 0.925, 0.843, 0.97)
const PANEL_MARGIN_PX: float = 16.0
const PANEL_PADDING_PX: float = 10.0
const TITLE_SIZE: int = 15
const TEXT_SIZE: int = 13
const SWATCH_PX: float = 12.0

# Each kind's tint at its weakest (value 0) and strongest (value 1).
const TINTS: Dictionary = {
	"fertile": [Color(0.86, 0.84, 0.50, 0.55), Color(0.30, 0.62, 0.20, 0.75)],
	"field": [Color(0.80, 0.66, 0.40, 0.65), Color(0.38, 0.26, 0.12, 0.80)],
	"tired": [Color(0.95, 0.30, 0.20, 0.80), Color(0.95, 0.58, 0.30, 0.75)],
	"river": [Color(0.30, 0.62, 0.98, 0.80), Color(0.30, 0.62, 0.98, 0.80)],
	"lake": [Color(0.22, 0.46, 0.86, 0.80), Color(0.22, 0.46, 0.86, 0.80)],
	"sea": [Color(0.14, 0.28, 0.66, 0.80), Color(0.14, 0.28, 0.66, 0.80)],
	"fished": [Color(0.32, 0.92, 0.84, 0.85), Color(0.32, 0.92, 0.84, 0.85)],
	"dry": [Color(0.95, 0.62, 0.28, 0.0), Color(0.95, 0.52, 0.22, 0.30)],
	"well": [Color(0.40, 0.88, 1.0, 0.95), Color(0.95, 0.22, 0.22, 0.95)],
	"woods": [Color(0.78, 0.88, 0.52, 0.45), Color(0.10, 0.42, 0.14, 0.80)],
	"kept": [Color(0.35, 0.80, 0.95, 0.75), Color(0.35, 0.80, 0.95, 0.75)],
	"clearing": [Color(0.95, 0.56, 0.22, 0.80), Color(0.95, 0.56, 0.22, 0.80)],
	"felling": [Color(1.0, 0.20, 0.30, 0.95), Color(1.0, 0.20, 0.30, 0.95)],
	"stone": [Color(0.70, 0.72, 0.78, 0.25), Color(0.80, 0.82, 0.90, 0.72)],
	"limestone": [Color(0.96, 0.94, 0.78, 0.25), Color(0.98, 0.96, 0.82, 0.75)],
	"clay": [Color(0.82, 0.46, 0.30, 0.25), Color(0.86, 0.42, 0.24, 0.75)],
	"iron": [Color(0.55, 0.22, 0.16, 0.25), Color(0.58, 0.18, 0.12, 0.80)],
	"copper": [Color(0.95, 0.50, 0.18, 0.25), Color(0.98, 0.48, 0.14, 0.80)],
	"tin": [Color(0.62, 0.56, 0.86, 0.25), Color(0.62, 0.54, 0.92, 0.80)],
	"coal": [Color(0.10, 0.10, 0.12, 0.30), Color(0.08, 0.08, 0.10, 0.85)],
	"salt": [Color(1.0, 0.86, 0.92, 0.25), Color(1.0, 0.84, 0.92, 0.85)],
	"sand": [Color(0.95, 0.80, 0.38, 0.25), Color(0.96, 0.80, 0.34, 0.80)],
	"pasture": [Color(0.78, 0.88, 0.42, 0.22), Color(0.78, 0.88, 0.42, 0.50)],
	"grazed": [Color(0.98, 0.82, 0.30, 0.50), Color(0.98, 0.78, 0.22, 0.85)],
	# A commission's area (TownCommissions): the area faintly, its clear sites strongly.
	"area": [Color(0.95, 0.85, 0.45, 0.22), Color(0.95, 0.85, 0.45, 0.22)],
	"site": [Color(0.98, 0.78, 0.25, 0.70), Color(0.98, 0.78, 0.25, 0.70)],
}

var lens: String = ""
var tiles: Dictionary = {}
var summary: String = ""
# The kinds on the map now: the legend names only those (all of them when there are none).
var present_kinds: Dictionary = {}
# What the lens was last read with; a change records it again.
var read_key: int = 0
var legend: TownFeatureLayer.Canvas = null

# A new town map: read the lens again.
func rebuild() -> void:
	read_key = 0
	queue_redraw()

# The lens to show ("" for none). The view calls this every frame; reading happens only on a change.
func refresh() -> void:
	var city: City = view.city
	if view.lens == "" or city == null:
		if lens != "" or not tiles.is_empty():
			lens = ""
			tiles = {}
			present_kinds = {}
			summary = ""
			read_key = 0
			queue_redraw()
			if legend != null:
				legend.queue_redraw()
		return
	var key: int = hash([view.lens, city.construction.day, city.logistics.layout_version, city.woodland.land_version, city.farmland.land_version, city.woodland.marked.size(), city.woodland.protected.size()])
	if key == read_key and lens == view.lens:
		return
	read_key = key
	lens = view.lens
	tiles = TownLenses.get_tiles(city, lens)
	summary = TownLenses.get_summary(city, lens)
	present_kinds = {}
	for data: Dictionary in tiles.values():
		present_kinds[data["kind"]] = true
	queue_redraw()
	if legend != null:
		legend.queue_redraw()

static func get_tint(kind: String, value: float) -> Color:
	var pair: Array = TINTS.get(kind, [Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.4)])
	return (pair[0] as Color).lerp(pair[1] as Color, clampf(value, 0.0, 1.0))

func _draw() -> void:
	if lens == "" or view == null or view.map_size == Vector2i.ZERO:
		return
	draw_rect(Rect2(Vector2.ZERO, map_extent()), COLOR_WASH)
	for tile: Vector2i in tiles.keys():
		var data: Dictionary = tiles[tile]
		draw_rect(TownMapStyle.tile_rect(tile), get_tint(str(data["kind"]), float(data["value"])))

# The panel at the map area's lower left: the lens, its summary (split at its clauses when it is
# wider than the map area), and a swatch for each kind, both ends for those with a scale.
func paint_legend(canvas: CanvasItem) -> void:
	if lens == "" or view == null:
		return
	var font: Font = ThemeDB.fallback_font
	var area: Rect2 = view.screen_rect
	var max_width: float = maxf(160.0, area.size.x - PANEL_MARGIN_PX * 2.0 - PANEL_PADDING_PX * 2.0)
	var title: String = "%s lens" % TownLenses.get_lens_name(lens)
	var hint: String = "%s next lens, Esc closes" % SidebarPlanningPage.LENS_KEY
	var lines: Array[String] = []
	for part: String in summary.split("; "):
		if lines.is_empty() or font.get_string_size(lines[-1] + "; " + part, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x > max_width:
			lines.append(part)
		else:
			lines[-1] = lines[-1] + "; " + part
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x + 24.0 + font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
	for line: String in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x)
	var swatches: Array = []
	var row_width: float = 0.0
	var items: Array = TownLenses.get_legend(lens).filter(func(item: Array) -> bool: return present_kinds.has(item[0]))
	if items.is_empty():
		items = TownLenses.get_legend(lens)
	for item: Array in items:
		var kind: String = str(item[0])
		var scaled: bool = get_tint(kind, 0.0) != get_tint(kind, 1.0)
		var swatch_width: float = SWATCH_PX * (2.0 if scaled else 1.0) + 6.0 + font.get_string_size(str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + 14.0
		swatches.append([kind, str(item[1]), scaled, swatch_width])
		row_width += swatch_width
	width = minf(maxf(width, row_width), max_width)
	var line_height: float = TEXT_SIZE + 5.0
	var height: float = PANEL_PADDING_PX * 2.0 + TITLE_SIZE + 6.0 + lines.size() * line_height + 4.0 + SWATCH_PX + 4.0
	var rows: int = 1
	var x: float = 0.0
	for swatch: Array in swatches:
		if x > 0.0 and x + float(swatch[3]) > width:
			rows += 1
			x = 0.0
		x += float(swatch[3])
	height += (rows - 1) * (SWATCH_PX + 8.0)
	var panel: Rect2 = Rect2(Vector2(area.position.x + PANEL_MARGIN_PX, area.end.y - view.legend_lift - PANEL_MARGIN_PX - height), Vector2(width + PANEL_PADDING_PX * 2.0, height))
	canvas.draw_rect(panel, COLOR_PANEL)
	canvas.draw_rect(panel, VisualStyle.COLOR_UI_PANEL_BORDER, false, 1.0)
	var pen: Vector2 = panel.position + Vector2(PANEL_PADDING_PX, PANEL_PADDING_PX + TITLE_SIZE)
	canvas.draw_string(font, pen, title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, VisualStyle.COLOR_UI_TITLE)
	canvas.draw_string(font, Vector2(panel.end.x - PANEL_PADDING_PX - font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x, pen.y), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, VisualStyle.COLOR_UI_TEXT_MUTED)
	pen.y += 6.0
	for line: String in lines:
		pen.y += line_height
		canvas.draw_string(font, pen, line, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE, VisualStyle.COLOR_UI_TEXT)
	pen.y += 8.0
	x = 0.0
	for swatch: Array in swatches:
		if x > 0.0 and x + float(swatch[3]) > width:
			x = 0.0
			pen.y += SWATCH_PX + 8.0
		var at: Vector2 = Vector2(pen.x + x, pen.y)
		var kind: String = str(swatch[0])
		if bool(swatch[2]):
			canvas.draw_rect(Rect2(at, Vector2.ONE * SWATCH_PX), opaque(get_tint(kind, 0.0)))
			canvas.draw_rect(Rect2(at + Vector2(SWATCH_PX, 0.0), Vector2.ONE * SWATCH_PX), opaque(get_tint(kind, 1.0)))
		else:
			canvas.draw_rect(Rect2(at, Vector2.ONE * SWATCH_PX), opaque(get_tint(kind, 1.0)))
		var swatch_end: float = SWATCH_PX * (2.0 if bool(swatch[2]) else 1.0)
		canvas.draw_string(font, at + Vector2(swatch_end + 6.0, SWATCH_PX - 1.0), str(swatch[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, VisualStyle.COLOR_UI_TEXT_SOFT)
		x += float(swatch[3])

# Swatches show a tint as it reads on the land: the faintest ends of a scale are still visible.
static func opaque(color: Color) -> Color:
	return Color(color.r, color.g, color.b, maxf(color.a, 0.35) * 0.5 + 0.5)
