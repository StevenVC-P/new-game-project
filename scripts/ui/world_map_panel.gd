class_name WorldMapPanel
extends Node2D

# Screen-space HUD for the world map: top bar with layer toggles, an inspector for the
# selected region or settlement, a hover tooltip, and a small legend. It only reads
# state from the WorldMapView and asks the view to act; it never changes world data.

const TOP_BAR_HEIGHT: float = 42.0
const INSPECTOR_WIDTH: float = 324.0
const INSPECTOR_MARGIN: float = 14.0
const COUNTRIES_WIDTH: float = 404.0
const PADDING: float = 20.0
const LEGEND_SIZE: Vector2 = Vector2(214.0, 176.0)
const ROSE: float = 96.0

var view: WorldMapView = null
var buttons: Array[Dictionary] = []
var blocking_rects: Array[Rect2] = []
var show_legend: bool = true
# Where a new player might begin (FirstCountry), worked out once a world; shown until a region is chosen.
var countries: Array[Dictionary] = []
var countries_of: WorldMapData = null
# Whether the pass being laid out draws, or only measures the sheet it needs.
var inking: bool = true

func _draw() -> void:
	if view == null or view.data == null:
		return
	buttons.clear()
	blocking_rects.clear()
	draw_top_bar()
	draw_inspector()
	draw_first_countries()
	if show_legend:
		draw_legend()
	draw_rose()
	draw_tooltip()

# Returns true when the press landed on the HUD, so the map ignores it.
func handle_mouse_button(event: InputEventMouseButton) -> bool:
	if not is_over_hud(event.position):
		return false
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for button: Dictionary in buttons:
			if (button["rect"] as Rect2).has_point(event.position) and bool(button["enabled"]):
				view.apply_hud_action(button["action"])
				return true
	return event.pressed

func is_over_hud(screen_position: Vector2) -> bool:
	for rect: Rect2 in blocking_rects:
		if rect.has_point(screen_position):
			return true
	return false

# --- Top bar ---------------------------------------------------------------

func draw_top_bar() -> void:
	var width: float = get_viewport_rect().size.x
	var bar: Rect2 = Rect2(Vector2.ZERO, Vector2(width, TOP_BAR_HEIGHT))
	blocking_rects.append(bar)
	UiKit.draw_band(self, bar)
	var x: float = 12.0
	if view.home_region_id >= 0:
		var back: String = "Back to " + view.data.get_region(view.home_region_id).name
		var back_width: float = UiKit.width_of(UiKit.body_font(), back, 13) + 24.0
		draw_button(back, Rect2(x, 8.0, back_width, 25.0), "return", UiKit.BAR)
		x += back_width + 14.0
	UiKit.draw_icon(self, "compass", Rect2(x, 5.0, 32.0, 32.0), UiKit.BRASS_LIGHT)
	x += 40.0
	draw_string(UiKit.title_font(), Vector2(x, 28.0), "World Atlas", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21, UiKit.CREAM)
	x += UiKit.width_of(UiKit.title_font(), "World Atlas", 21) + 22.0

	var right: float = width - 12.0 - 64.0
	draw_button("Menu", Rect2(right, 8.0, 64.0, 25.0), "open_menu", UiKit.BAR)
	right -= 14.0
	var toggles: Array = [["Borders", "toggle_borders", view.show_borders, "B"], ["Roads", "toggle_roads", view.show_roads, "R"],
		["Towns", "toggle_settlements", view.show_settlements, "T"], ["Labels", "toggle_labels", view.show_labels, "L"],
		["Legend", "toggle_legend", show_legend, ""]]
	for index: int in range(toggles.size() - 1, -1, -1):
		right -= draw_toggle(toggles[index], right)
	var help: String = "Drag to move, wheel to zoom, click a country to read about it"
	if x + UiKit.width_of(UiKit.body_font(), help, 13) + 20.0 < right:
		draw_string(UiKit.body_font(), Vector2(x, 26.0), help, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiKit.CREAM_SOFT)

# A name and a switch, ending at `right`; returns the width it took. The key that does the same is in brackets.
func draw_toggle(toggle: Array, right: float) -> float:
	var words: String = str(toggle[0]) + (" (%s)" % toggle[3] if str(toggle[3]) != "" else "")
	var width: float = UiKit.width_of(UiKit.body_font(), words, 13) + 52.0
	var rect: Rect2 = Rect2(right - width, 6.0, width, 29.0)
	buttons.append({"rect": rect, "action": toggle[1], "enabled": true})
	var on: bool = toggle[2]
	var hovered: bool = rect.has_point(get_local_mouse_position())
	draw_string(UiKit.body_font(), Vector2(rect.position.x + 4.0, 26.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiKit.CREAM if on or hovered else UiKit.CREAM_SOFT)
	var pill: Rect2 = Rect2(rect.end.x - 38.0, 14.0, 28.0, 14.0)
	var ground: Color = UiKit.BRASS if on else UiKit.GREEN_DEEP
	for end: float in [pill.position.x + 7.0, pill.end.x - 7.0]:
		draw_circle(Vector2(end, pill.get_center().y), 8.0, UiKit.BRASS_LIGHT if hovered else UiKit.BRASS)
	draw_rect(Rect2(pill.position.x + 7.0, pill.position.y - 1.0, 14.0, 16.0), UiKit.BRASS_LIGHT if hovered else UiKit.BRASS)
	for end: float in [pill.position.x + 7.0, pill.end.x - 7.0]:
		draw_circle(Vector2(end, pill.get_center().y), 7.0, ground)
	draw_rect(Rect2(pill.position.x + 7.0, pill.position.y, 14.0, 14.0), ground)
	draw_circle(Vector2(pill.end.x - 7.0 if on else pill.position.x + 7.0, pill.get_center().y), 5.0, UiKit.CREAM if on else UiKit.CREAM_SOFT)
	return width

func draw_button(text: String, rect: Rect2, action: String, kind: String, options: Dictionary = {}) -> void:
	if not inking:
		return
	buttons.append({"rect": rect, "action": action, "enabled": options.get("enabled", true)})
	UiKit.draw_button(self, rect, text, kind, options.merged({"mouse": get_local_mouse_position()}))

# --- Sheets ----------------------------------------------------------------

# Words from y down, or only the room they need; returns the y under them.
func put(font: Font, text: String, x: float, y: float, width: float, size: int, color: Color, row: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	if not inking:
		return y + UiKit.height_of(font, text, width, size, row)
	return UiKit.write(self, font, text, x, y, width, size, color, row, align)

func rule(x: float, y: float, width: float) -> float:
	if inking:
		UiKit.draw_rule(self, x, y, width)
	return y + 1.0

# A sheet as tall as what `lay` puts on it, which is run once to measure and once to draw.
func draw_sheet(at: Vector2, width: float, lay: Callable) -> void:
	inking = false
	var foot: float = float(lay.call(at.x + PADDING, at.y + PADDING * 0.8, width - PADDING * 2.0))
	inking = true
	var frame: Rect2 = Rect2(at, Vector2(width, foot + PADDING * 0.8 - at.y))
	blocking_rects.append(frame)
	UiKit.draw_panel(self, frame)
	lay.call(at.x + PADDING, at.y + PADDING * 0.8, width - PADDING * 2.0)

# --- Where to begin --------------------------------------------------------

func draw_first_countries() -> void:
	if view.home_region_id >= 0 or view.selected_region_id >= 0:
		return
	if countries_of != view.data:
		countries_of = view.data
		countries = FirstCountry.suggest(view.data)
	draw_sheet(Vector2(INSPECTOR_MARGIN, TOP_BAR_HEIGHT + INSPECTOR_MARGIN), COUNTRIES_WIDTH, lay_first_countries)

func lay_first_countries(x: float, y: float, width: float) -> float:
	y = put(UiKit.title_font(), "Where will your families settle?", x, y, width, 21, UiKit.INK, 29.0)
	y = put(UiKit.body_font(), "A few families have left their old homes and look to you to lead them. Choose the country they will settle in, then the ground for their town. Click any land on the map, or begin with one of these.", x, y, width, 13, UiKit.INK, 18.0) + 8.0
	for country: Dictionary in countries:
		draw_button(str(country["title"]), Rect2(x, y, width, 42.0), "country_%d" % int(country["region"]), UiKit.CHOICE, {"note": view.data.get_region(int(country["region"])).name, "arrow": true})
		y = put(UiKit.body_font(), str(country["why"]), x, y + 46.0, width, 12, UiKit.INK_SOFT, 16.0) + 9.0
	return y - 6.0

# --- Inspector -------------------------------------------------------------

func draw_inspector() -> void:
	if view.data.get_region(view.selected_region_id) != null:
		draw_sheet(Vector2(get_viewport_rect().size.x - INSPECTOR_WIDTH - INSPECTOR_MARGIN, TOP_BAR_HEIGHT + INSPECTOR_MARGIN), INSPECTOR_WIDTH, lay_inspector)

func lay_inspector(x: float, y: float, width: float) -> float:
	var region: WorldMapData.Region = view.data.get_region(view.selected_region_id)
	var settlement: WorldMapData.Settlement = view.data.get_settlement(view.selected_settlement_id)
	var residents: Array[WorldMapData.Settlement] = view.data.get_settlements_in_region(region.id)
	var center: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	# Short windows go without the picture.
	if get_viewport_rect().size.y >= 760.0:
		if inking:
			UiKit.draw_vignette(self, get_picture(region, residents.size()), Rect2(x, y, width, 78.0), Color(UiKit.INK, 0.85))
		y += 82.0
	y = put(UiKit.title_font(), settlement.name if settlement != null else region.name, x, y, width, 23, UiKit.INK, 29.0, center)
	y = put_allegiance(settlement.kingdom_id if settlement != null else region.owner_kingdom_id, describe_allegiance(settlement.kingdom_id, settlement.is_capital) if settlement != null else describe_control(region), x, y, width)
	if settlement != null:
		y = put(UiKit.body_font(), "%s of about %s people" % [describe_settlement(settlement), format_population(settlement.population)], x, y, width, 13, UiKit.INK, 18.0, center)
		for told: String in WorldTowns.get_map_lines(view.data, settlement):
			y = put(UiKit.body_font(), told, x, y, width, 13, UiKit.INK_SOFT, 17.0)
		y = rule(x, y + 6.0, width) + 6.0
		y = put(UiKit.title_font(), region.name, x, y, width, 16, UiKit.INK, 22.0, center)
	for told: String in WorldCrowns.get_lines(view.data, view.data.get_meta(WorldTowns.SHOWN, {}), region.owner_kingdom_id):
		y = put(UiKit.body_font(), told, x, y, width, 13, UiKit.INK_SOFT, 17.0)
	y = rule(x, y + 6.0, width) + 5.0
	y = put_fact("Climate", region.climate, x, y, width)
	y = put_fact("Land", region.landscape + describe_water(region), x, y, width)
	y = rule(x, y + 5.0, width) + 6.0
	y = put(UiKit.title_font(), "SETTLEMENTS", x, y, width, 12, UiKit.INK_SOFT, 20.0, center)
	if residents.is_empty():
		y = put(UiKit.body_font(), "None. Open frontier.", x, y, width, 13, UiKit.INK_SOFT, 18.0, center)
	for resident: WorldMapData.Settlement in residents.slice(0, 6):
		if inking:
			draw_string(UiKit.body_font(), Vector2(x, y + 14.0), "Capital" if resident.is_capital else view.data.get_tier_name(resident.tier), HORIZONTAL_ALIGNMENT_RIGHT, width, 13, UiKit.INK_SOFT)
		y = put(UiKit.title_font(), resident.name, x, y, width - 100.0, 14, UiKit.INK, 20.0)
	if residents.size() > 6:
		y = put(UiKit.body_font(), "and %d more" % (residents.size() - 6), x, y, width, 12, UiKit.INK_SOFT, 17.0)
	var entry: Dictionary = view.get_region_entry_status(region)
	y += 9.0
	draw_button(str(entry["button"]), Rect2(x, y, width, 42.0), "enter_region", UiKit.PRIMARY, {"enabled": bool(entry["allowed"]), "arrow": true, "size": 17})
	return put(UiKit.body_font(), str(entry["reason"]), x, y + 48.0, width, 12, UiKit.INK_SOFT, 16.0)

# The crown's shield before whose land it is, both in the middle.
func put_allegiance(kingdom_id: int, words: String, x: float, y: float, width: float) -> float:
	var kingdom: WorldMapData.Kingdom = view.data.get_kingdom(kingdom_id)
	var font: Font = UiKit.story_font()
	if kingdom == null or UiKit.width_of(font, words, 15) > width - 30.0:
		return put(font, words, x, y, width, 15, UiKit.INK_SOFT, 20.0, HORIZONTAL_ALIGNMENT_CENTER)
	if inking:
		var left: float = x + (width - UiKit.width_of(font, words, 15) - 24.0) * 0.5
		UiKit.draw_shield(self, Vector2(left + 8.0, y + 9.0), 8.0, "", kingdom.color, UiKit.CREAM)
		draw_string(font, Vector2(left + 24.0, y + 16.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, UiKit.INK_SOFT)
	return y + 21.0

func put_fact(label: String, value: String, x: float, y: float, width: float) -> float:
	put(UiKit.title_font(), label, x, y, 78.0, 13, UiKit.INK_SOFT, 18.0)
	return put(UiKit.body_font(), value, x + 82.0, y, width - 82.0, 13, UiKit.INK, 18.0) + 1.0

# A picture of the kind of country it is, not of a place in it.
static func get_picture(region: WorldMapData.Region, towns: int) -> String:
	if region.landscape.to_lower().contains("forest") or region.landscape.to_lower().contains("wood"):
		return "woods"
	return "hamlet" if towns > 0 else "vale"

func describe_settlement(settlement: WorldMapData.Settlement) -> String:
	var text: String = view.data.get_tier_name(settlement.tier)
	if settlement.is_port:
		text += ", port"
	return text

func describe_allegiance(kingdom_id: int, is_capital: bool) -> String:
	var kingdom: WorldMapData.Kingdom = view.data.get_kingdom(kingdom_id)
	if kingdom == null:
		return "Independent"
	if is_capital:
		return "Capital of " + kingdom.name
	return "Kingdom of " + kingdom.name

func describe_control(region: WorldMapData.Region) -> String:
	var kingdom: WorldMapData.Kingdom = view.data.get_kingdom(region.owner_kingdom_id)
	if kingdom != null:
		return "Held by the Kingdom of " + kingdom.name
	if region.is_contested():
		var names: PackedStringArray = PackedStringArray()
		for claimant_id: int in region.claimant_kingdom_ids:
			names.append(view.data.get_kingdom(claimant_id).name)
		return "Contested frontier, claimed by " + " and ".join(names)
	return "Unclaimed frontier"

func describe_water(region: WorldMapData.Region) -> String:
	if region.has_river and region.has_coast:
		return ", river and coast"
	if region.has_river:
		return ", river"
	if region.has_coast:
		return ", coast"
	return ""

static func format_population(population: int) -> String:
	if population >= 1000:
		return "%s,%03d" % [population / 1000, population % 1000]
	return str(population)

# --- Legend, compass and tooltip -------------------------------------------

func draw_legend() -> void:
	var frame: Rect2 = Rect2(Vector2(INSPECTOR_MARGIN, get_viewport_rect().size.y - LEGEND_SIZE.y - INSPECTOR_MARGIN), LEGEND_SIZE)
	# A low window has room for the choice of country or the legend, not both.
	for other: Rect2 in blocking_rects:
		if other.intersects(frame):
			return
	blocking_rects.append(frame)
	UiKit.draw_panel(self, frame)
	var x: float = frame.position.x + 16.0
	var y: float = frame.position.y + 26.0
	draw_string(UiKit.title_font(), Vector2(x, y), "Legend", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, UiKit.INK)
	y += 21.0
	draw_line(Vector2(x, y - 4.0), Vector2(x + 28.0, y - 4.0), WorldMapStyle.COLOR_ROAD_MAJOR_CASING, 4.4)
	draw_line(Vector2(x, y - 4.0), Vector2(x + 28.0, y - 4.0), WorldMapStyle.COLOR_ROAD_MAJOR, 2.6)
	name_mark("Major route", x, y)
	y += 19.0
	draw_line(Vector2(x, y - 4.0), Vector2(x + 28.0, y - 4.0), WorldMapStyle.COLOR_ROAD_REGIONAL, 1.8)
	name_mark("Regional road", x, y)
	y += 19.0
	draw_dashed_line(Vector2(x, y - 4.0), Vector2(x + 28.0, y - 4.0), WorldMapStyle.COLOR_ROAD_LOCAL, 1.6, 4.0)
	name_mark("Local road", x, y)
	y += 19.0
	for step: int in range(5):
		draw_line(Vector2(x + step * 6.0, y), Vector2(x + 4.0 + step * 6.0, y - 10.0), Color(0.48, 0.17, 0.12, 0.8), 1.2, true)
	name_mark("Claimed, held by none", x, y)
	y += 19.0
	draw_line(Vector2(x + 8.0, y - 14.0), Vector2(x + 8.0, y + 1.0), UiKit.INK, 1.2)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 8.0, y - 13.0), Vector2(x + 22.0, y - 10.0), Vector2(x + 8.0, y - 6.0)]), Color(0.60, 0.16, 0.12))
	name_mark("A crown's capital", x, y)
	y += 20.0
	UiKit.draw_shield(self, Vector2(x + 13.0, y - 5.0), 7.0, "", Color(0.18, 0.34, 0.52), UiKit.CREAM)
	name_mark("A crown, in its colour", x, y)
	y += 19.0
	if view.data.world_seed >= 0:
		# The seed replays this planet: --world-seed=N on the command line.
		draw_string(UiKit.story_font(), Vector2(x, y), "World seed %d" % view.data.world_seed, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiKit.INK_SOFT)

func name_mark(words: String, x: float, y: float) -> void:
	draw_string(UiKit.body_font(), Vector2(x + 40.0, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, UiKit.INK)

# The rose in the corner, where nothing else stands.
func draw_rose() -> void:
	var size: Vector2 = get_viewport_rect().size
	var place: Rect2 = Rect2(size - Vector2(ROSE + 30.0, ROSE + 26.0), Vector2(ROSE, ROSE))
	for other: Rect2 in blocking_rects:
		if other.intersects(place.grow(14.0)):
			return
	UiKit.draw_icon(self, "compass", Rect2(place.position + Vector2(2.0, 2.0), place.size), Color(0.0, 0.0, 0.0, 0.45))
	UiKit.draw_icon(self, "compass", place, UiKit.BRASS_LIGHT)

func draw_tooltip() -> void:
	var mouse: Vector2 = get_local_mouse_position()
	if view.is_dragging or is_over_hud(mouse):
		return
	var settlement: WorldMapData.Settlement = view.data.get_settlement(view.hovered_settlement_id)
	var region: WorldMapData.Region = view.data.get_region(view.hovered_region_id)
	var area: Rect2 = Rect2(Vector2(0.0, TOP_BAR_HEIGHT), get_viewport_rect().size - Vector2(0.0, TOP_BAR_HEIGHT))
	if settlement != null:
		UiKit.draw_note(self, settlement.name, describe_allegiance(settlement.kingdom_id, settlement.is_capital), mouse, area)
	elif region != null:
		UiKit.draw_note(self, region.name, describe_control(region), mouse, area)
