class_name TownSidebar
extends Control

# The town view's right-hand panel (docs/TOWN_UI.md): pages under tabs (Overview, Families,
# Planning, Community), scrolling when they run long, with a footer that answers what the cursor
# or the tool in hand is doing. main.gd owns the game state: it hands this panel a context each
# frame, forwards mouse events, and carries out the actions a click returns. The panel keeps only
# its own view state (page, scroll, open sections, the family in focus).
#
# A page builds blocks from the town (scripts/ui/town_sidebar/*_page.gd); SidebarPainter lays
# them out. Pages are rebuilt when the day changes, after a click, and at least twice a second,
# not every frame. A later stage's pages (districts, institutions) join TABS.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

const TAB_OVERVIEW: String = "overview"
const TAB_FAMILIES: String = "families"
const TAB_PLANNING: String = "planning"
const TAB_COMMUNITY: String = "community"
# Shown only for a town of a nation (NationCoin).
const TAB_TRADE: String = "trade"
const TRADE_ENTRY: Dictionary = {"id": TAB_TRADE, "title": "Trade", "page": preload("res://scripts/ui/town_sidebar/trade_cards.gd")}
const TABS: Array[Dictionary] = [
	{"id": TAB_OVERVIEW, "title": "Overview", "page": preload("res://scripts/ui/town_sidebar/overview_page.gd")},
	{"id": TAB_FAMILIES, "title": "Families", "page": preload("res://scripts/ui/town_sidebar/families_page.gd")},
	{"id": TAB_PLANNING, "title": "Planning", "page": preload("res://scripts/ui/town_sidebar/planning_page.gd")},
	{"id": TAB_COMMUNITY, "title": "Community", "page": preload("res://scripts/ui/town_sidebar/community_page.gd")},
]

const HEADER_HEIGHT: float = 58.0
const TAB_ICONS: Dictionary = {TAB_OVERVIEW: "house", TAB_FAMILIES: "family", TAB_PLANNING: "compass", TAB_COMMUNITY: "meeting", TAB_TRADE: "scales"}
const PADDING: float = 14.0
const SCROLLBAR_WIDTH: float = 6.0
const SCROLL_STEP: float = 54.0
const REBUILD_MSEC: int = 5000

const COLOR_SCROLL_TRACK: Color = Color(0.30, 0.22, 0.05, 0.08)
const COLOR_SCROLL_THUMB: Color = Color(0.690, 0.530, 0.230, 0.85)

var painter: SidebarPainter = SidebarPainter.new()
var tab: String = TAB_OVERVIEW
var scroll_by_tab: Dictionary = {}
var expanded: Dictionary = {}
# {expander: the folded part of the page it is in} (SidebarPainter.fold).
var part_of: Dictionary = {}
var focused_household_id: int = -1
# How the player has the families listed (SidebarFamiliesPage): kept while they read one, and while they are on another page.
var roster: Dictionary = SidebarFamiliesPage.DEFAULT_ROSTER.duplicate()
# The keys go into the search box, not to the game.
var typing: bool = false
var context: Dictionary = {}
var footer_blocks: Array = []

var prims: Array = []
var content_height: float = 0.0
var footer_prims: Array = []
var footer_height: float = 0.0
var attention_count: int = 0
const BADGE_WIDTH: float = 18.0
# Every expander id on the current page, for expand_all.
var expander_ids: Array[String] = []

var dirty: bool = true
# The player did something (main._input), which may have changed the town; the page is made up again behind this one.
var is_stale: bool = false
var built_day: int = -1
var built_msec: int = 0
var built_width: float = -1.0
var last_map_household_id: int = -1
var hover: Vector2 = Vector2(-1.0, -1.0)
var dragging_thumb: bool = false
var drag_offset: float = 0.0

func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Below main.gd's own drawing, so its tooltips and popups stay on top of the panel.
	z_index = -1

# --- What main.gd calls ---------------------------------------------------------------------------

# Each frame in the town view: the town and the player's selection and tool ({"city",
# "map_household_id", "tool", "placing"}), and the footer's blocks.
func update(new_context: Dictionary, new_footer: Array) -> void:
	var city: City = new_context.get("city")
	if city != context.get("city") or new_context.get("tool") != context.get("tool") or new_context.get("placing") != context.get("placing"):
		dirty = true
	context = new_context
	# The map's selection leads: selecting a house on the map focuses its family here.
	var map_household: int = int(new_context.get("map_household_id", -1))
	if map_household != last_map_household_id:
		if map_household >= 0:
			focus_household(map_household)
		elif focused_household_id == last_map_household_id:
			focused_household_id = -1
		last_map_household_id = map_household
		dirty = true
	if city != null and focused_household_id >= 0 and city.get_household_by_id(focused_household_id) == null:
		focused_household_id = -1
	if said != "" and city != null and absi(city.construction.day - said_day) > SAID_DAYS:
		said = ""
	footer_blocks = ([{"kind": "text", "text": said, "tone": SP.TONE_GOOD}] if said != "" and city == said_city else []) + new_footer
	if city != null:
		# What the player did shows at once. What only the passing days changed is made up a little a frame.
		if dirty or size.x != built_width:
			rebuild()
		elif making.is_idle() and (city.construction.day != built_day or is_stale or Time.get_ticks_msec() - built_msec > REBUILD_MSEC):
			making.add(get_parts())
		elif not making.is_idle():
			making.run(Time.get_ticks_usec() + MAKING_USEC)
	layout_footer()
	queue_redraw()

# The pages this town shows: trade is one of them once there is anyone to trade with by road.
func get_tabs() -> Array[Dictionary]:
	var city: City = context.get("city")
	if city == null:
		return TABS
	var tabs: Array[Dictionary] = TABS.duplicate()
	if NationCoin.is_on(city) or not SisterTowns.get_towns(city).is_empty() or WagonTrain.is_on(city):
		tabs.append(TRADE_ENTRY)
	# A new player's town opens them as it grows.
	return tabs.filter(func(entry: Dictionary) -> bool: return GrowingMenus.is_tab_open(city, entry["id"]))

func show_tab(id: String) -> void:
	if context.get("city") != null:
		GrowingMenus.go_to(context["city"], id)
		GrowingMenus.note_page(context["city"], id)
		FirstYearGuide.note_page(context["city"], id)
	if get_tab_index(id) < 0 or id == tab:
		return
	tab = id
	typing = false
	# A page opens at its top, but for the families: the player comes back to the one they were reading, or their place in the list.
	if tab != TAB_FAMILIES:
		scroll_by_tab[tab] = 0.0
	dirty = true
	dragging_thumb = false

# Next or previous tab (Tab and Shift+Tab).
func cycle_tab(step: int) -> void:
	show_tab(get_tabs()[posmod(get_tab_index(tab) + step, get_tabs().size())]["id"])

func focus_household(household_id: int) -> void:
	if household_id != focused_household_id:
		scroll_by_tab[HOUSEHOLD_SCROLL] = 0.0
	focused_household_id = household_id
	typing = false
	dirty = true

# Back to the list (Esc), whether or not the family has a house to be selected by on the map.
func close_household() -> void:
	focused_household_id = -1
	typing = false
	dirty = true

# A key while the player types a family's name: true when the box took it.
func handle_key(event: InputEventKey) -> bool:
	if not typing or not visible or tab != TAB_FAMILIES or focused_household_id >= 0:
		return false
	if not event.pressed:
		return true
	match event.keycode:
		KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB:
			typing = false
		KEY_BACKSPACE:
			roster["search"] = str(roster["search"]).left(-1)
		_:
			if event.unicode >= 32 and str(roster["search"]).length() < LONGEST_SEARCH:
				roster["search"] = str(roster["search"]) + char(event.unicode)
	scroll_by_tab[TAB_FAMILIES] = 0.0
	dirty = true
	return true

const LONGEST_SEARCH: int = 24
# One family's page keeps its own place, apart from the list's.
const HOUSEHOLD_SCROLL: String = "families_household"

func get_scroll_key() -> String:
	return HOUSEHOLD_SCROLL if tab == TAB_FAMILIES and focused_household_id >= 0 else tab

# What the last press did (SidebarAnswerNote), at the foot of the panel until the next press or some days pass.
const SAID_DAYS: int = 10
var said: String = ""
var said_day: int = 0
var said_city: City = null
var pressed_text: String = ""

func say(text: String) -> void:
	said = text
	said_city = context.get("city")
	said_day = said_city.construction.day if said_city != null else 0

func expand_all(open: bool) -> void:
	rebuild()
	for id: String in expander_ids:
		expanded[id] = open
	dirty = true

func scroll_to(y: float) -> void:
	scroll_by_tab[get_scroll_key()] = y
	clamp_scroll()

# Opens the folded part of the page an expander is in, and goes to it.
func reveal(id: String) -> void:
	rebuild()
	if part_of.has(id):
		expanded[part_of[id]["id"]] = true
		rebuild()
		scroll_to_heading(str(part_of[id]["title"]))
	dirty = true

func scroll_to_heading(heading: String) -> void:
	if context.get("city") != null and not GrowingMenus.is_open(context["city"], str(GrowingMenus.HEADINGS.get(heading, ""))):
		GrowingMenus.go_to(context["city"], tab, heading)
		rebuild()
	# It may be folded away.
	if expander_ids.has("%s_%s" % [tab, heading]) and not expanded.get("%s_%s" % [tab, heading], false):
		expanded["%s_%s" % [tab, heading]] = true
		rebuild()
	for prim: Dictionary in prims:
		if str(prim["p"]) == "text" and str(prim["text"]) == heading.to_upper():
			scroll_to((prim["pos"] as Vector2).y - HEADER_HEIGHT - 26.0)
			return

func get_scroll() -> float:
	return float(scroll_by_tab.get(get_scroll_key(), 0.0))

# A mouse button over the panel (position in main.gd's coordinates): {} when the panel does not
# take it; {"action": ""} when the panel handled it itself; otherwise the action for main.gd.
func handle_mouse_button(event: InputEventMouseButton, at: Vector2) -> Dictionary:
	var point: Vector2 = at - position
	if not event.pressed:
		if dragging_thumb and event.button_index == MOUSE_BUTTON_LEFT:
			dragging_thumb = false
			return {"action": ""}
		return {}
	if not visible or not Rect2(Vector2.ZERO, size).has_point(point):
		return {}
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			scroll_to(get_scroll() + SCROLL_STEP * (event.factor if event.factor > 0.0 else 1.0) * (-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0))
			queue_redraw()
			return {"action": ""}
		MOUSE_BUTTON_LEFT:
			return click(point)
	return {}

func handle_mouse_motion(at: Vector2) -> void:
	var point: Vector2 = at - position
	if dragging_thumb:
		var track: Rect2 = get_scroll_track()
		var thumb: Rect2 = get_scroll_thumb()
		var movable: float = maxf(1.0, track.size.y - thumb.size.y)
		scroll_to((point.y - drag_offset - track.position.y) / movable * get_max_scroll())
	if point != hover:
		hover = point
		queue_redraw()

# The action of the button or row under the mouse on the page ({} when none), disabled ones too:
# main.gd lights a commission's area on the map while its button is pointed at.
func get_hovered_action() -> Dictionary:
	if not Rect2(Vector2.ZERO, size).has_point(hover) or hover.y < get_view_top() or hover.y > get_view_bottom():
		return {}
	var point: Vector2 = hover + Vector2(0.0, get_scroll())
	for index in range(prims.size() - 1, -1, -1):
		var prim: Dictionary = prims[index]
		if str(prim["p"]) == "hit" and (prim["rect"] as Rect2).has_point(point):
			return prim["action"]
	return {}

# --- Building the page ----------------------------------------------------------------------------

# The page being made up anew behind the one shown (DayRunner), and how long a frame gives it.
var making: DayRunner = DayRunner.new()
const MAKING_USEC: int = 4000

func rebuild() -> void:
	making.waiting.clear()
	DayRunner.run_all(get_parts())

func get_parts() -> Array:
	var city: City = context.get("city")
	if city == null:
		return []
	if get_tab_index(tab) < 0:
		tab = TAB_OVERVIEW
	var page_context: Dictionary = context.duplicate()
	page_context["focused_household_id"] = focused_household_id
	page_context["roster"] = roster
	page_context["typing"] = typing
	# Worked out once: the Overview shows it, and every tab counts it.
	var attention: Array[Dictionary] = []
	page_context["attention"] = attention
	var blocks: Array = []
	is_stale = false
	return [SidebarOverviewPage.get_attention_parts.bind(city, attention), get_page_parts.bind(page_context, blocks), set_page.bind(city, page_context, blocks)]

func get_page_parts(page_context: Dictionary, blocks: Array) -> Array:
	var page: Script = get_tabs()[get_tab_index(tab)]["page"]
	if page == SidebarOverviewPage:
		return SidebarOverviewPage.get_parts(page_context, blocks)
	blocks.append_array(page.call("build", page_context))
	return []

# A card can come or go under a cursor that is about to press; a press this soon after belongs to what was there before.
const SHIFTED_MSEC: int = 350
var shifted_at: int = -SHIFTED_MSEC

func set_page(city: City, page_context: Dictionary, blocks: Array) -> void:
	var under_cursor: Dictionary = get_hovered_action()
	lay_page(city, page_context, blocks)
	if str(get_hovered_action()) != str(under_cursor):
		shifted_at = Time.get_ticks_msec()

func lay_page(city: City, page_context: Dictionary, blocks: Array) -> void:
	var focused: Household = city.get_household_by_id(focused_household_id) if focused_household_id >= 0 else null
	if focused != null and tab != TAB_FAMILIES:
		blocks.push_front(get_focus_strip(city, focused))
	blocks = GrowingMenus.keep_open(city, blocks)
	if tab == TAB_COMMUNITY:
		blocks = SP.fold(blocks, tab)
	expander_ids.clear()
	part_of.clear()
	collect_expanders(blocks)
	var laid: Dictionary = painter.layout(blocks, PADDING, HEADER_HEIGHT + 6.0, get_content_width(), expanded)
	prims = laid["prims"]
	content_height = float(laid["height"]) + 24.0
	attention_count = SidebarDecisions.count(SidebarOverviewPage.get_shown(city, page_context["attention"]))
	dirty = false
	built_day = city.construction.day
	built_msec = Time.get_ticks_msec()
	built_width = size.x
	clamp_scroll()

# The family in focus, while another page is shown: one line, and the way back to its card.
func get_focus_strip(city: City, household: Household) -> Dictionary:
	return {"kind": "card", "title": city.get_household_label(household.id), "tag": "selected", "lines": [SidebarFamiliesPage.sentence(SidebarFamiliesPage.describe_now(city, household))], "columns": 2, "buttons": [
		{"text": "Family details", "action": {"action": "show_tab", "tab": TAB_FAMILIES}},
		{"text": "Deselect", "action": {"action": "focus_household", "household": household.id}},
	]}

func collect_expanders(blocks: Array, part: Dictionary = {}) -> void:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) in ["expander", "section"]:
			expander_ids.append(str(block["id"]))
			if not part.is_empty():
				part_of[str(block["id"])] = part
			collect_expanders(block["blocks"], block if block["kind"] == "section" else part)

func layout_footer() -> void:
	footer_prims = []
	footer_height = 0.0
	if footer_blocks.is_empty():
		return
	var measured: Dictionary = painter.layout(footer_blocks, PADDING, 0.0, size.x - PADDING * 2.0, {})
	footer_height = float(measured["height"]) + 14.0
	footer_prims = painter.layout(footer_blocks, PADDING, size.y - footer_height + 8.0, size.x - PADDING * 2.0, {})["prims"]

func get_content_width() -> float:
	return size.x - PADDING * 2.0 - SCROLLBAR_WIDTH

func get_view_top() -> float:
	return HEADER_HEIGHT

func get_view_bottom() -> float:
	return size.y - footer_height

func get_max_scroll() -> float:
	return maxf(0.0, content_height + HEADER_HEIGHT - get_view_bottom())

func clamp_scroll() -> void:
	scroll_by_tab[get_scroll_key()] = clampf(get_scroll(), 0.0, get_max_scroll())

func get_tab_index(id: String) -> int:
	for index in range(get_tabs().size()):
		if get_tabs()[index]["id"] == id:
			return index
	return -1

func get_tab_rect(index: int) -> Rect2:
	# The Overview's tab is wider by the room its count takes.
	var badge: float = BADGE_WIDTH if get_tabs()[0]["id"] == TAB_OVERVIEW else 0.0
	var width: float = (size.x - badge) / get_tabs().size()
	return Rect2(index * width + (badge if index > 0 else 0.0), 0.0, width + (badge if index == 0 else 0.0), HEADER_HEIGHT)

func get_scroll_track() -> Rect2:
	return Rect2(size.x - SCROLLBAR_WIDTH - 4.0, get_view_top() + 4.0, SCROLLBAR_WIDTH, get_view_bottom() - get_view_top() - 8.0)

func get_scroll_thumb() -> Rect2:
	var track: Rect2 = get_scroll_track()
	var visible_share: float = clampf((get_view_bottom() - get_view_top()) / maxf(1.0, content_height), 0.1, 1.0)
	var height: float = track.size.y * visible_share
	var share: float = get_scroll() / get_max_scroll() if get_max_scroll() > 0.0 else 0.0
	return Rect2(track.position.x, track.position.y + (track.size.y - height) * share, SCROLLBAR_WIDTH, height)

# --- Clicks ---------------------------------------------------------------------------------------

func click(point: Vector2) -> Dictionary:
	if point.y < HEADER_HEIGHT:
		for index in range(get_tabs().size()):
			if get_tab_rect(index).has_point(point):
				show_tab(get_tabs()[index]["id"])
		return {"action": ""}
	if get_max_scroll() > 0.0 and point.x >= get_scroll_track().position.x - 4.0 and point.y < get_view_bottom():
		var thumb: Rect2 = get_scroll_thumb()
		dragging_thumb = true
		drag_offset = point.y - thumb.position.y if thumb.has_point(point) else thumb.size.y * 0.5
		handle_mouse_motion(point + position)
		return {"action": ""}
	var action: Dictionary = {}
	if point == hover and point.y < get_view_bottom() and Time.get_ticks_msec() - shifted_at < SHIFTED_MSEC:
		return {"action": ""}
	pressed_text = SP.get_pressed_text(footer_prims, point) if point.y >= get_view_bottom() else SP.get_pressed_text(prims, point + Vector2(0.0, get_scroll()))
	if point.y >= get_view_bottom():
		action = SP.hit_test(footer_prims, point)
	else:
		action = SP.hit_test(prims, point + Vector2(0.0, get_scroll()))
	return apply_own_action(action)

# The panel's own actions (pages, open sections, the family in focus) happen here; the rest go to
# main.gd, and the page is rebuilt to show what they changed.
func apply_own_action(action: Dictionary) -> Dictionary:
	var name: String = str(action.get("action", ""))
	dirty = true
	typing = name == "roster" and str(action["do"]) == "type"
	match name:
		"":
			return {"action": ""}
		"show_tab":
			show_tab(str(action["tab"]))
			if str(action.get("to", "")) != "":
				rebuild()
				scroll_to_heading(str(action["to"]))
			return {"action": ""}
		"toggle_expand":
			var id: String = str(action["id"])
			expanded[id] = not expanded.get(id, false)
			return {"action": ""}
		"roster":
			match str(action["do"]):
				"filter":
					roster["filter"] = str(action["to"])
				"sort":
					roster["sort"] = str(action["to"])
				"clear":
					roster = SidebarFamiliesPage.DEFAULT_ROSTER.duplicate()
			if str(action["do"]) != "type":
				scroll_by_tab[TAB_FAMILIES] = 0.0
			return {"action": ""}
		"focus_household":
			var household_id: int = int(action["household"])
			if focused_household_id == household_id:
				close_household()
				return {"action": "select_household", "household": -1}
			focus_household(household_id)
			return {"action": "select_household", "household": household_id, "focus_camera": false}
	return action

# --- Drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	UiKit.draw_paper(self, Rect2(Vector2.ZERO, size))
	if context.get("city") == null:
		return
	painter.draw(self, prims, get_scroll(), get_view_top(), get_view_bottom(), hover)
	if get_max_scroll() > 0.0:
		draw_rect(get_scroll_track(), COLOR_SCROLL_TRACK)
		draw_rect(get_scroll_thumb(), COLOR_SCROLL_THUMB.lightened(0.2) if dragging_thumb else COLOR_SCROLL_THUMB)
	draw_header()
	if not footer_prims.is_empty():
		var top: float = size.y - footer_height
		draw_rect(Rect2(0.0, top, size.x, footer_height), UiKit.PAPER_DEEP)
		draw_rect(Rect2(0.0, top, size.x, 1.0), UiKit.BRASS)
		painter.draw(self, footer_prims, 0.0, top, size.y, hover)
	draw_rect(Rect2(0.0, 0.0, 2.0, size.y), UiKit.BRASS)

func draw_header() -> void:
	draw_rect(Rect2(0.0, 0.0, size.x, HEADER_HEIGHT), UiKit.GREEN_DEEP)
	draw_rect(Rect2(0.0, HEADER_HEIGHT - 1.0, size.x, 1.0), UiKit.BRASS)
	var font: Font = UiKit.title_font()
	# The largest size at which every title fits its tab with a little room.
	var font_size: int = 14
	while font_size > 10:
		var widest: float = 0.0
		for entry: Dictionary in get_tabs():
			widest = maxf(widest, UiKit.width_of(font, entry["title"], font_size))
		if widest + 8.0 <= get_tab_rect(1).size.x:
			break
		font_size -= 1
	for index in range(get_tabs().size()):
		var rect: Rect2 = get_tab_rect(index)
		var id: String = get_tabs()[index]["id"]
		var active: bool = id == tab
		if active:
			# The open page's tab is of one sheet with it.
			var sheet: Rect2 = Rect2(rect.position.x + 2.0, 4.0, rect.size.x - 4.0, HEADER_HEIGHT - 4.0)
			UiKit.draw_paper(self, sheet)
			draw_rect(Rect2(sheet.position, Vector2(sheet.size.x, 3.0)), UiKit.BRASS)
		elif rect.has_point(hover):
			draw_rect(rect, Color(1.0, 1.0, 1.0, 0.07))
		var ink: Color = UiKit.INK if active else UiKit.CREAM if rect.has_point(hover) else UiKit.CREAM_SOFT
		var middle: float = rect.get_center().x
		UiKit.draw_icon(self, str(TAB_ICONS.get(id, "")), Rect2(middle - 15.0, 8.0, 30.0, 30.0), ink)
		draw_string(font, Vector2(rect.position.x, 51.0), get_tabs()[index]["title"], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, ink)
		# Where the first year's guide would send the player next, or something has opened: a small pointer, not an outline, which reads as open.
		if not active and context.get("city") != null and (FirstYearGuide.get_tab(context["city"]) == id or GrowingMenus.is_new_tab(context["city"], id)):
			var tip: Vector2 = Vector2(middle, HEADER_HEIGHT - 6.0)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5.0, 6.0), tip + Vector2(5.0, 6.0)]), UiKit.BRASS_LIGHT)
		if id == TAB_OVERVIEW and attention_count > 0:
			# The count of things needing attention: the number reads without the colour.
			var center: Vector2 = Vector2(middle + 24.0, 16.0)
			draw_circle(center, 9.0, UiKit.BRASS_LIGHT)
			draw_string(painter.font, center + Vector2(-9.0, 4.5), str(attention_count), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 12, UiKit.INK)

# --- Footer content -------------------------------------------------------------------------------

# The tool in hand: what it is, what it costs, and whether the hovered ground takes it.
static func make_tool_footer(tool_name: String, cost_text: String, message: String, tone: String) -> Array:
	return [
		{"kind": "status", "label": "Placing", "value": tool_name + (" · " + cost_text if cost_text != "" else ""), "tone": SP.TONE_INFO},
		{"kind": "status", "label": "Here", "value": message, "tone": tone},
		{"kind": "buttons", "columns": 2, "items": [{"text": "Stop (Esc)", "action": {"action": "stop_placing"}}, {"text": "Catalog (B)", "action": {"action": "open_build_menu"}}]},
	]

# The ground under the cursor, in words, from the town map's tile.
static func describe_ground(city: City, tile: Vector2i) -> String:
	if city == null or city.local_map.is_empty() or tile.y < 0 or tile.y >= city.local_map.size() or tile.x < 0 or tile.x >= (city.local_map[tile.y] as Array).size():
		return ""
	var data: Dictionary = city.local_map[tile.y][tile.x]
	var parts: Array[String] = []
	match str(data.get("type", "")):
		"water":
			parts.append("water" + (" (" + str(data["water_kind"]) + ")" if str(data.get("water_kind", "")) != "" else ""))
		"rough":
			parts.append("rough ground" + (", " + str(data["resource"]) if str(data.get("resource", "none")) != "none" else ""))
		_:
			if data.get("has_trees", false):
				parts.append("woods")
			parts.append("fertile land" if data.get("is_fertile", false) else "open land")
			if TownDeposits.MINERALS.has(str(data.get("resource", "none"))) or str(data.get("resource", "none")) in [TownDeposits.SAND, TownDeposits.IRON]:
				parts.append(str(data["resource"]) + " underfoot")
	if data.get("is_hill", false):
		parts.append("hillside")
	if data.get("has_road", false):
		parts.append("road")
	elif city.logistics != null and city.logistics.has_map():
		var level: int = WhoWalks.get_level(city, tile)
		if level != TownLogistics.PATH_NONE and not data.get("occupied", false):
			# Where the player plans, the strip under the map says who walks it.
			var who: String = "" if WhoPlans.is_planned(city) else WhoWalks.describe(city, tile)
			parts.append(("worn path" if level == TownLogistics.PATH_WORN else "trail") + (", walked by " + who.trim_suffix(".") if who != "" else ""))
	if TownMonuments.describe_at(city, tile) != "":
		parts.append(TownMonuments.describe_at(city, tile))
	if city.woodland.marked.has(tile):
		parts.append("marked for clearing")
	if city.woodland.protected.has(tile):
		parts.append("woods kept")
	if city.farmland.marked.has(tile):
		parts.append("marked for tilling")
	if city.influence.enabled and city.influence.is_work_ground(tile):
		parts.append("work ground")
	match int(data.get(HomeSites.RESIDENTIAL_KEY, HomeSites.LAND_NONE)):
		HomeSites.LAND_PERMITTED:
			parts.append("set aside for homes")
		HomeSites.LAND_PREFERRED:
			parts.append("set aside for homes (preferred)")
	return ", ".join(parts)
