class_name WorldMapPanel
extends Node2D

# Screen-space HUD for the world map: the top bar with its switches, a sheet docked at the left, a hover note, and a small
# legend. The sheet shows the places suggested to a new player, numbered as on the map, or whatever region or town is
# chosen; it folds away to leave the map alone. The panel only reads state from the WorldMapView and asks the view to
# act; it never changes world data.

const TOP_BAR_HEIGHT: float = 42.0
const SIDEBAR_WIDTH: float = 372.0
# The tab that folds the sheet away and brings it back.
const TAB: Vector2 = Vector2(20.0, 72.0)
const MARGIN: float = 14.0
const PADDING: float = 20.0
const LEGEND_SIZE: Vector2 = Vector2(214.0, 195.0)

var view: WorldMapView = null
var buttons: Array[Dictionary] = []
var blocking_rects: Array[Rect2] = []
var show_legend: bool = false
# Where a new player might begin (FirstCountry), worked out once a world; shown until a region is chosen.
var countries: Array[Dictionary] = []
var countries_of: WorldMapData = null
# Whether the pass being laid out draws, or only measures the sheet it needs.
var inking: bool = true
var sidebar_open: bool = true
# Where each suggested place's entry is on the sheet: [[rect, region]].
var entries: Array[Array] = []
# What RegionFacts says of the region last shown.
var described: Dictionary = {}
var described_region: int = -1
# How much of the sheet's trimmings a low window leaves out: 0 none, 1 the picture, 2 also the list of towns.
var trimmed: int = 0

func _draw() -> void:
	if view == null or view.data == null:
		return
	buttons.clear()
	blocking_rects.clear()
	draw_top_bar()
	draw_sidebar()
	if show_legend:
		draw_legend()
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
	return view.plate != null and view.plate.is_over(screen_position)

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
	var help: String = "Drag to move, wheel to zoom, click any land to read about it"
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

# --- The sheet at the left ------------------------------------------------------

func has_sidebar() -> bool:
	return view.data.get_region(view.selected_region_id) != null or (view.home_region_id < 0 and not get_places().is_empty())

func get_sidebar_width() -> float:
	return SIDEBAR_WIDTH if sidebar_open and has_sidebar() else 0.0

func draw_sidebar() -> void:
	entries.clear()
	if not has_sidebar():
		return
	var width: float = get_sidebar_width()
	var tall: float = get_viewport_rect().size.y - TOP_BAR_HEIGHT
	var tab: Rect2 = Rect2(width, TOP_BAR_HEIGHT + 24.0, TAB.x, TAB.y)
	if width > 0.0:
		var frame: Rect2 = Rect2(0.0, TOP_BAR_HEIGHT, width, tall)
		blocking_rects.append(frame)
		for step: int in range(4):
			draw_rect(Rect2(width, TOP_BAR_HEIGHT, 2.0 + step * 2.0, tall), Color(0.0, 0.0, 0.0, 0.10))
		UiKit.draw_paper(self, frame)
		draw_rect(Rect2(width - 2.0, TOP_BAR_HEIGHT, 2.0, tall), UiKit.BRASS)
		draw_rect(Rect2(width - 6.0, TOP_BAR_HEIGHT, 1.0, tall), Color(UiKit.BRASS, 0.55))
		var lay: Callable = lay_region if view.data.get_region(view.selected_region_id) != null else lay_places
		inking = false
		trimmed = 0
		while trimmed < 2 and float(lay.call(PADDING, TOP_BAR_HEIGHT + 14.0, width - PADDING * 2.0)) > get_viewport_rect().size.y - 6.0:
			trimmed += 1
		inking = true
		lay.call(PADDING, TOP_BAR_HEIGHT + 14.0, width - PADDING * 2.0)
	blocking_rects.append(tab)
	buttons.append({"rect": tab, "action": "toggle_sidebar", "enabled": true})
	UiKit.draw_paper(self, tab, UiKit.PAPER_LIGHT if tab.has_point(get_local_mouse_position()) else UiKit.PAPER)
	draw_rect(tab, UiKit.BRASS, false, 1.5)
	var middle: Vector2 = tab.get_center()
	var way: float = -1.0 if width > 0.0 else 1.0
	draw_polyline(PackedVector2Array([middle + Vector2(-3.0 * way, -8.0), middle + Vector2(3.0 * way, 0.0), middle + Vector2(-3.0 * way, 8.0)]), UiKit.INK, 2.0, true)

# --- Where to begin --------------------------------------------------------

func get_places() -> Array[Dictionary]:
	if countries_of != view.data:
		countries_of = view.data
		countries = FirstCountry.suggest(view.data)
	return countries

# The suggested place whose entry on the sheet is here, or -1.
func get_place_at(at: Vector2) -> int:
	for entry: Array in entries:
		if (entry[0] as Rect2).has_point(at):
			return entry[1]
	return -1

func lay_places(x: float, y: float, width: float) -> float:
	y = put(UiKit.title_font(), "Where will your families settle?", x, y, width, 21, UiKit.INK, 29.0)
	y = put(UiKit.body_font(), "A few families have left their old homes and look to you to lead them. Choose the country they will settle in, then the ground for their town. Click any land on the map, or begin with one of these.", x, y, width, 13, UiKit.INK, 18.0) + 8.0
	for index: int in range(get_places().size()):
		y = lay_place(index, x, y, width) + (9.0 if trimmed == 0 else 5.0)
	return y

func lay_place(index: int, x: float, y: float, width: float) -> float:
	var place: Dictionary = get_places()[index]
	var region: WorldMapData.Region = view.data.get_region(int(place["region"]))
	var room: float = width - 58.0
	var foot: float = y + 47.0
	if trimmed < 2:
		foot += UiKit.height_of(UiKit.body_font(), str(place["why"]), room, 12, 15.0) + 4.0
	if not inking:
		return foot
	var rect: Rect2 = Rect2(x, y, width, foot - y)
	var lit: bool = view.marker_layer.hovered_region_id == region.id
	draw_rect(rect, UiKit.PAPER_LIGHT if not lit else Color(0.995, 0.965, 0.860))
	draw_rect(rect, UiKit.BRASS if lit else UiKit.RULE.darkened(0.1), false, 2.0 if lit else 1.0)
	WorldMarkerLayer.draw_seal(self, Vector2(x + 24.0, y + 25.0), 13.0, index + 1, lit)
	put(UiKit.title_font(), str(place["title"]), x + 48.0, y + 5.0, room, 15, UiKit.INK, 20.0)
	put(UiKit.story_font(), region.name, x + 48.0, y + 24.0, room, 13, UiKit.INK_SOFT, 18.0)
	if trimmed < 2:
		put(UiKit.body_font(), str(place["why"]), x + 48.0, y + 44.0, room, 12, UiKit.INK_SOFT, 15.0)
	entries.append([rect, region.id])
	buttons.append({"rect": rect, "action": "country_%d" % region.id, "enabled": true})
	return foot

# --- A region, or a town in it -------------------------------------------------------------

func lay_region(x: float, y: float, width: float) -> float:
	var region: WorldMapData.Region = view.data.get_region(view.selected_region_id)
	var settlement: WorldMapData.Settlement = view.data.get_settlement(view.selected_settlement_id)
	var residents: Array[WorldMapData.Settlement] = view.data.get_settlements_in_region(region.id)
	var center: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	if view.home_region_id < 0:
		draw_button("All suggested places", Rect2(x, y - 4.0, 170.0, 20.0), "all_places", UiKit.QUIET, {"size": 13})
		y += 24.0
	if trimmed == 0:
		if inking:
			UiKit.draw_vignette(self, get_picture(region, residents.size()), Rect2(x, y, width, 78.0), Color(UiKit.INK, 0.85))
		y += 82.0
	y = put(UiKit.title_font(), settlement.name if settlement != null else region.name, x, y, width, 23, UiKit.INK, 29.0, center)
	y = put_allegiance(settlement.kingdom_id if settlement != null else region.owner_kingdom_id, describe_allegiance(settlement.kingdom_id, settlement.is_capital) if settlement != null else describe_control(region), x, y, width)
	if settlement != null:
		y = put(UiKit.body_font(), "%s of about %s people" % [describe_settlement(settlement), format_population(settlement.population)], x, y, width, 13, UiKit.INK, 18.0, center)
		for told: String in WorldTowns.get_map_lines(view.data, settlement):
			y = put(UiKit.body_font(), told, x, y, width, 13, UiKit.INK_SOFT, 17.0)
		if view.other_regions_locked and settlement.population > 0 and ((view.data.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {}) as Dictionary).has(settlement.id):
			draw_button("Look round " + settlement.name, Rect2(x, y + 5.0, width, 30.0), "visit_town", UiKit.CHOICE, {"size": 14})
			y += 37.0
		y = rule(x, y + 6.0, width) + 6.0
		y = put(UiKit.title_font(), region.name, x, y, width, 16, UiKit.INK, 22.0, center)
	for told: String in WorldCrowns.get_lines(view.data, view.data.get_meta(WorldTowns.SHOWN, {}), region.owner_kingdom_id) + WorldAges.get_lines(view.data.get_meta(WorldTowns.SHOWN, {}), region.owner_kingdom_id):
		y = put(UiKit.body_font(), told, x, y, width, 13, UiKit.INK_SOFT, 17.0)
	if inking or described_region != region.id:
		described = RegionFacts.describe(view.data, region)
		described_region = region.id
	y = rule(x, y + 6.0, width) + 6.0
	for told: String in described["good"]:
		y = put_reason(true, told, x, y, width)
	for told: String in described["bad"]:
		y = put_reason(false, told, x, y, width)
	y = rule(x, y + 4.0, width) + 5.0
	for condition: Array in described["conditions"]:
		y = put_fact(condition[0], condition[1], x, y, width)
	y = rule(x, y + 5.0, width) + 6.0
	if trimmed < 2:
		y = put(UiKit.title_font(), "SETTLEMENTS", x, y, width, 12, UiKit.INK_SOFT, 20.0, center)
		if residents.is_empty():
			y = put(UiKit.body_font(), "None. Open frontier.", x, y, width, 13, UiKit.INK_SOFT, 18.0, center)
		for resident: WorldMapData.Settlement in residents.slice(0, 5):
			if inking:
				draw_string(UiKit.body_font(), Vector2(x, y + 14.0), "Capital" if resident.is_capital else view.data.get_tier_name(resident.tier), HORIZONTAL_ALIGNMENT_RIGHT, width, 13, UiKit.INK_SOFT)
			y = put(UiKit.title_font(), resident.name, x, y, width - 100.0, 14, UiKit.INK, 20.0)
		if residents.size() > 5:
			y = put(UiKit.body_font(), "and %d more" % (residents.size() - 5), x, y, width, 12, UiKit.INK_SOFT, 17.0)
	var entry: Dictionary = view.get_region_entry_status(region)
	y += 8.0
	draw_button(str(entry["button"]), Rect2(x, y, width, 42.0), "enter_region", UiKit.PRIMARY, {"enabled": bool(entry["allowed"]), "arrow": true, "size": 17})
	return put(UiKit.body_font(), str(entry["reason"]), x, y + 48.0, width, 12, UiKit.INK_SOFT, 16.0)

# One thing that speaks for a place, or against it.
func put_reason(good: bool, words: String, x: float, y: float, width: float) -> float:
	if inking:
		var middle: Vector2 = Vector2(x + 7.0, y + 9.5)
		var tone: Color = Color(0.20, 0.42, 0.20) if good else Color(0.62, 0.20, 0.12)
		draw_circle(middle, 6.5, tone, true, -1.0, true)
		draw_line(middle - Vector2(3.4, 0.0), middle + Vector2(3.4, 0.0), UiKit.CREAM, 1.7, true)
		if good:
			draw_line(middle - Vector2(0.0, 3.4), middle + Vector2(0.0, 3.4), UiKit.CREAM, 1.7, true)
	return put(UiKit.body_font(), words, x + 22.0, y, width - 22.0, 13, UiKit.INK, 18.0) + 1.0

# The crown's shield before whose land it is, both in the middle.
func put_allegiance(kingdom_id: int, words: String, x: float, y: float, width: float) -> float:
	var kingdom: WorldMapData.Kingdom = view.data.get_kingdom(kingdom_id)
	var font: Font = UiKit.story_font()
	if kingdom == null or UiKit.width_of(font, words, 15) > width - 30.0:
		return put(font, words, x, y, width, 15, UiKit.INK_SOFT, 20.0, HORIZONTAL_ALIGNMENT_CENTER)
	if inking:
		var left: float = x + (width - UiKit.width_of(font, words, 15) - 24.0) * 0.5
		Heraldry.draw(self, Heraldry.get_arms(view.data.world_seed, kingdom), Vector2(left + 8.0, y + 9.0), 9.0)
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

static func format_population(population: int) -> String:
	if population >= 1000:
		return "%s,%03d" % [population / 1000, population % 1000]
	return str(population)

# --- Legend and tooltip -------------------------------------------

func draw_legend() -> void:
	var frame: Rect2 = Rect2(get_viewport_rect().size - LEGEND_SIZE - Vector2(MARGIN, MARGIN), LEGEND_SIZE)
	# A narrow window has room for the sheet or the legend, not both.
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
	for step: int in range(4):
		draw_colored_polygon(PackedVector2Array([Vector2(x + step * 7.0, y), Vector2(x + 4.0 + step * 7.0, y - 11.0), Vector2(x + 11.0 + step * 7.0, y - 11.0), Vector2(x + 7.0 + step * 7.0, y)]), Color(0.75, 0.45, 0.36) if step % 2 == 0 else Color(0.45, 0.58, 0.62))
	name_mark("Claimed, held by none", x, y)
	y += 19.0
	draw_line(Vector2(x + 8.0, y - 14.0), Vector2(x + 8.0, y + 1.0), UiKit.INK, 1.2)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 8.0, y - 13.0), Vector2(x + 22.0, y - 10.0), Vector2(x + 8.0, y - 6.0)]), Color(0.60, 0.16, 0.12))
	name_mark("A crown's capital", x, y)
	y += 20.0
	if not view.data.kingdoms.is_empty():
		Heraldry.draw(self, Heraldry.get_arms(view.data.world_seed, view.data.kingdoms[0]), Vector2(x + 13.0, y - 5.0), 7.0)
	name_mark("A crown's arms", x, y)
	y += 19.0
	WorldRealmLayer.draw_cold_forge(self, Vector2(x + 13.0, y - 5.0), 6.5)
	name_mark("A trade yours undid", x, y)
	y += 19.0
	if view.data.world_seed >= 0:
		# The seed replays this planet: --world-seed=N on the command line.
		draw_string(UiKit.story_font(), Vector2(x, y), "World seed %d" % view.data.world_seed, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiKit.INK_SOFT)

func name_mark(words: String, x: float, y: float) -> void:
	draw_string(UiKit.body_font(), Vector2(x + 40.0, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, UiKit.INK)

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
