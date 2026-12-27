class_name FoundingDialog
extends RefCounted

# The founding, in one window over the regional map (owner, 2026-11-10: after picking a site, the
# choices come as a popup, then the player goes to the site). The owner, 2026-11-19: it is only a
# choice to begin the settlement, or to choose the families carefully first (the founders' trades,
# FoundingPreparation; a fuller menu later). The compact is no longer chosen here: the town starts
# at EconomyBalance.DEFAULT_COMPACT_PRESET and the player changes it in town. The trades stay on
# main.gd (pending_founding_trades), so closing the window keeps them for the same site. A click
# returns the region action main.gd applies.

const WIDTH: float = 940.0
const COLUMN_GAP: float = 28.0
const PADDING: float = 18.0
const LINE: float = 18.0
# Kept free under the trades for FoundingPreparation.get_counsel.
const COUNSEL_LINES: float = 3.0
const BUTTON_HEIGHT: float = 22.0
const FAMILY_COLUMN: float = 236.0
const CHIP_WIDTH: float = 60.0
const CHIP_GAP: float = 4.0
const FONT_SIZE: int = 14
const LOAD_HEIGHT: float = 8.0 + LINE * 2.0 + BUTTON_HEIGHT + 4.0
# Space above the "What this land means" heading.
const MEANING_GAP: float = 8.0
const PICTURE_GAP: float = 6.0
# Short names for the trade chips; FoundingPreparation.TRADE_NAMES has the long ones.
const CHIP_NAMES: Dictionary = {"": "Own", "farm": "Farm", "woodcutter": "Wood", "toolmaker": "Tools", "fisher": "Fish", "hunter": "Hunt", "herder": "Herd"}

var open_state: bool = false
# Whether the founders' trades are shown ("Choose families carefully").
var trades_shown: bool = false
# What the wagons carry (FoundingLoad); a town founded without this window carries nothing more.
var wagon_load: String = FoundingLoad.NONE
# The companies the world offers and the one chosen (FoundingCompany); {} is founders drawn at random, as a town
# founded without this window has.
var companies: Array[Dictionary] = []
var company: Dictionary = {}
var rect: Rect2 = Rect2()
var action_options: Array[Dictionary] = []

func open() -> void:
	open_state = true
	if wagon_load == FoundingLoad.NONE:
		wagon_load = FoundingLoad.DEFAULT

func show_trades() -> void:
	trades_shown = true

func close() -> void:
	open_state = false
	trades_shown = false
	rect = Rect2()
	action_options.clear()

func is_open() -> bool:
	return open_state

# The action under a click, {} if none; a click inside the window that hits nothing is still its own.
func get_action_at(mouse_pos: Vector2) -> Dictionary:
	for option_data: Dictionary in action_options:
		if (option_data["rect"] as Rect2).has_point(mouse_pos):
			return option_data
	return {}

# Draws the window centred in `area`; `site_lines` are the site's character and survey, and
# `meaning` what the land will mean for the founders and how it differs from the last site looked at
# (SiteSurvey.get_meaning_entries, {"text", "rank"}; sprint GEO1b). Long lines wrap.
func draw(canvas: CanvasItem, area: Rect2, site_lines: Array[String], founders: Array[Household], trades: Dictionary, meaning: Array[Dictionary] = [], settlers: Array[String] = []) -> void:
	action_options.clear()
	if not open_state:
		return
	if not settlers.is_empty():
		draw_settlers(canvas, area, site_lines, meaning, settlers)
		return
	# Trades already chosen for this site (the window closed and reopened) stay in view.
	if trades.values().any(func(t) -> bool: return str(t) != FoundingPreparation.OWN_CHOICE):
		trades_shown = true
	var font: Font = ThemeDB.fallback_font
	var size: Vector2 = Vector2(minf(WIDTH, area.size.x - 16.0), 0.0)
	var width: float = size.x - PADDING * 2.0
	# Who they are on the left, where they are going on the right; under both, what they bring.
	var half: float = (width - COLUMN_GAP) * 0.5 if not companies.is_empty() else width
	var founder_count: int = founders.size() if trades_shown else 0
	var story: Array[String] = wrap_lines(font, [FoundingCompany.describe_story(company)] as Array[String], half) if not companies.is_empty() else [] as Array[String]
	var ways: Array[String] = wrap_lines(font, FoundingCompany.describe_ways(company), half) if not companies.is_empty() else [] as Array[String]
	var left: float = LINE * (story.size() + ways.size() + 1) + (BUTTON_HEIGHT + 4.0) * companies.size() + 12.0 if not companies.is_empty() else 0.0
	var facts: Array[String] = wrap_lines(font, [", ".join(site_lines.slice(1)) + "."] as Array[String], half)
	var below: float = get_height(0, founder_count)
	var meaning_rows: Array[String] = fit_meaning(font, meaning, half, area.size.y - 16.0 - below - LINE * (facts.size() + 1))
	var right: float = LINE * (meaning_rows.size() + facts.size() + 1) + MEANING_GAP
	# The people's picture only where the window has room for it: the words come first.
	var picture: Texture2D = ScenePictures.get_picture(ScenePictures.name_company(str(company.get("kind", "")))) if not companies.is_empty() else null
	var picture_height: float = roundf(half * ScenePictures.SHAPE) + PICTURE_GAP
	if picture != null and below + left + picture_height <= area.size.y - 16.0:
		left += picture_height
	else:
		picture = null
	size.y = below + maxf(left, right)
	rect = Rect2(area.position + (area.size - size) * 0.5, size)
	rect.position.y = maxf(rect.position.y, area.position.y + 8.0)
	var x: float = rect.position.x + PADDING

	canvas.draw_rect(Rect2(area.position, area.size), Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_rect(rect, VisualStyle.COLOR_UI_POPUP_BACKGROUND)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 38.0)), VisualStyle.COLOR_UI_POPUP_HEADER)
	canvas.draw_rect(rect, VisualStyle.COLOR_SELECTION_OUTLINE, false, VisualStyle.PANEL_BORDER_WIDTH)
	var y: float = rect.position.y + 25.0
	canvas.draw_string(font, Vector2(x, y), "%d families, looking for a home" % founders.size(), HORIZONTAL_ALIGNMENT_LEFT, width, 17, VisualStyle.COLOR_UI_SECTION_HEADER)
	y += 30.0
	if not companies.is_empty():
		draw_companies(canvas, font, story, ways, x, y, half, picture)
	var land_x: float = x + width - half
	var land_y: float = text(canvas, font, "The land: %s" % site_lines[0].to_lower(), land_x, y, half, VisualStyle.COLOR_UI_SECTION_HEADER)
	for line: String in meaning_rows:
		land_y = text(canvas, font, line, land_x, land_y, half, VisualStyle.COLOR_UI_TEXT_NORMAL)
	land_y += MEANING_GAP
	for line: String in facts:
		land_y = text(canvas, font, line, land_x, land_y, half, VisualStyle.COLOR_MUTED)
	y += maxf(left, right) + 8.0

	var percent: int = roundi(float(EconomyBalance.COMPACT_PRESETS[EconomyBalance.DEFAULT_COMPACT_PRESET]) * 100.0)
	y = text(canvas, font, "Of all they make, %d parts in 100 go to the common store. You can change that, and what it gives back, once the town stands." % percent, x, y, width, VisualStyle.COLOR_MUTED)
	if trades_shown:
		y = draw_trades(canvas, font, founders, trades, x, y + 8.0, width)

	y = draw_load(canvas, font, x, y + 8.0, width)
	y += 12.0
	var third: float = (width - 16.0) / 3.0
	button(canvas, font, "Begin the settlement", Rect2(x, y, third, BUTTON_HEIGHT + 4.0), {"action": "found_player_city"}, VisualStyle.COLOR_UI_BUTTON_CONFIRM)
	if not trades_shown:
		button(canvas, font, "Choose families carefully", Rect2(x + third + 8.0, y, third, BUTTON_HEIGHT + 4.0), {"action": "choose_families_carefully"}, VisualStyle.COLOR_UI_BUTTON_DISABLED)
	button(canvas, font, "Back to the map (Esc)", Rect2(x + (third + 8.0) * 2.0, y, third, BUTTON_HEIGHT + 4.0), {"action": "close_founding_dialog"}, VisualStyle.COLOR_UI_BUTTON_DISABLED)

# Families of one of the player's towns founding another (DaughterTown): who they are and what they bring is settled
# already, so the window only says it and asks for the site.
func draw_settlers(canvas: CanvasItem, area: Rect2, site_lines: Array[String], meaning: Array[Dictionary], settlers: Array[String]) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: Vector2 = Vector2(minf(WIDTH, area.size.x - 16.0), 0.0)
	var width: float = size.x - PADDING * 2.0
	var site_rows: Array[String] = wrap_lines(font, ([site_lines[0] + ". " + ", ".join(site_lines.slice(1)) + "."] as Array[String]), width)
	var settler_rows: Array[String] = wrap_lines(font, settlers, width)
	var fixed: float = 55.0 + (site_rows.size() + settler_rows.size() + 1) * LINE + MEANING_GAP + 12.0 + BUTTON_HEIGHT + 4.0 + PADDING
	var meaning_rows: Array[String] = fit_meaning(font, meaning, width, area.size.y - 16.0 - fixed)
	size.y = fixed + (MEANING_GAP + LINE * (meaning_rows.size() + 1) if not meaning_rows.is_empty() else 0.0)
	rect = Rect2(area.position + (area.size - size) * 0.5, size)
	rect.position.y = maxf(rect.position.y, area.position.y + 8.0)
	var x: float = rect.position.x + PADDING
	canvas.draw_rect(Rect2(area.position, area.size), Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_rect(rect, VisualStyle.COLOR_UI_POPUP_BACKGROUND)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 38.0)), VisualStyle.COLOR_UI_POPUP_HEADER)
	canvas.draw_rect(rect, VisualStyle.COLOR_SELECTION_OUTLINE, false, VisualStyle.PANEL_BORDER_WIDTH)
	var y: float = rect.position.y + 25.0
	canvas.draw_string(font, Vector2(x, y), "Found another town here", HORIZONTAL_ALIGNMENT_LEFT, width, 17, VisualStyle.COLOR_UI_SECTION_HEADER)
	y += 30.0
	for line: String in site_rows:
		y = text(canvas, font, line, x, y, width, VisualStyle.COLOR_UI_TEXT_SOFT)
	if not meaning_rows.is_empty():
		y = text(canvas, font, "What this land means", x, y + MEANING_GAP, width, VisualStyle.COLOR_UI_SECTION_HEADER)
		for line: String in meaning_rows:
			y = text(canvas, font, line, x, y, width, VisualStyle.COLOR_UI_TEXT_NORMAL)
	y = text(canvas, font, "Who goes", x, y + MEANING_GAP, width, VisualStyle.COLOR_UI_SECTION_HEADER)
	for line: String in settler_rows:
		y = text(canvas, font, line, x, y, width, VisualStyle.COLOR_UI_TEXT_NORMAL)
	y += 12.0
	var third: float = (width - 16.0) / 3.0
	button(canvas, font, "Send them", Rect2(x, y, third, BUTTON_HEIGHT + 4.0), {"action": "found_player_city"}, VisualStyle.COLOR_UI_BUTTON_CONFIRM)
	button(canvas, font, "Keep them home", Rect2(x + third + 8.0, y, third, BUTTON_HEIGHT + 4.0), {"action": "keep_settlers_home"}, VisualStyle.COLOR_UI_BUTTON_DISABLED)
	button(canvas, font, "Back to the map (Esc)", Rect2(x + (third + 8.0) * 2.0, y, third, BUTTON_HEIGHT + 4.0), {"action": "close_founding_dialog"}, VisualStyle.COLOR_UI_BUTTON_DISABLED)

# Who the player leads: one company of three, its story and its ways.
func draw_companies(canvas: CanvasItem, font: Font, story: Array[String], ways: Array[String], x: float, y: float, width: float, picture: Texture2D = null) -> void:
	y = text(canvas, font, "Who you lead", x, y, width, VisualStyle.COLOR_UI_SECTION_HEADER)
	for i in range(companies.size()):
		var chip: Rect2 = Rect2(x, y, width, BUTTON_HEIGHT)
		var chosen: bool = companies[i] == company
		button(canvas, font, FoundingCompany.get_company_name(companies[i]), chip, {"action": "choose_company", "company": i}, VisualStyle.COLOR_UI_BUTTON_ACTIVE if chosen else VisualStyle.COLOR_UI_BUTTON_DISABLED)
		if chosen:
			canvas.draw_rect(chip, VisualStyle.COLOR_SELECTION_OUTLINE, false, 2.0)
		y += BUTTON_HEIGHT + 4.0
	y += 4.0
	if picture != null:
		canvas.draw_texture_rect(picture, Rect2(x, y, width, roundf(width * ScenePictures.SHAPE)), false)
		y += roundf(width * ScenePictures.SHAPE) + PICTURE_GAP
	for row: String in story:
		y = text(canvas, font, row, x, y, width, VisualStyle.COLOR_UI_TEXT_NORMAL)
	y += 4.0
	for row: String in ways:
		y = text(canvas, font, row, x, y, width, VisualStyle.COLOR_MUTED)

# What the wagons carry: one load of four, and what the chosen one buys.
func draw_load(canvas: CanvasItem, font: Font, x: float, y: float, width: float) -> float:
	y = text(canvas, font, "What the wagons carry", x, y, width, VisualStyle.COLOR_UI_SECTION_HEADER)
	var wide: float = (width - 8.0 * (FoundingLoad.ORDER.size() - 1)) / FoundingLoad.ORDER.size()
	for i in range(FoundingLoad.ORDER.size()):
		var load_id: String = FoundingLoad.ORDER[i]
		var chip: Rect2 = Rect2(x + i * (wide + 8.0), y, wide, BUTTON_HEIGHT)
		button(canvas, font, str(FoundingLoad.NAMES[load_id]), chip, {"action": "choose_wagon_load", "load": load_id}, VisualStyle.COLOR_UI_BUTTON_ACTIVE if load_id == wagon_load else VisualStyle.COLOR_UI_BUTTON_DISABLED)
		if load_id == wagon_load:
			canvas.draw_rect(chip, VisualStyle.COLOR_SELECTION_OUTLINE, false, 2.0)
	return text(canvas, font, FoundingLoad.describe(wagon_load), x, y + BUTTON_HEIGHT + 4.0, width, VisualStyle.COLOR_MUTED)

# The founders' trades: a prepared family starts skilled and holds to its trade.
func draw_trades(canvas: CanvasItem, font: Font, founders: Array[Household], trades: Dictionary, x: float, y: float, width: float) -> float:
	y = text(canvas, font, "The founders' trades: a prepared family starts skilled and holds to its trade", x, y, width, VisualStyle.COLOR_UI_SECTION_HEADER)
	y = text(canvas, font, "Life stage (people): callings. A trade a family is called to holds firmest; \"Own\" lets it choose.", x, y, width, VisualStyle.COLOR_MUTED)
	var choices: Array[String] = [FoundingPreparation.OWN_CHOICE]
	choices.append_array(FoundingPreparation.TRADES)
	for founder: Household in founders:
		var chosen: String = str(trades.get(founder.id, FoundingPreparation.OWN_CHOICE))
		canvas.draw_string(font, Vector2(x, y + 15.0), FoundingPreparation.describe_family(founder), HORIZONTAL_ALIGNMENT_LEFT, FAMILY_COLUMN - 8.0, FONT_SIZE, VisualStyle.COLOR_UI_TEXT_NORMAL)
		var chip_x: float = x + FAMILY_COLUMN
		for trade: String in choices:
			var color: Color = VisualStyle.COLOR_UI_BUTTON_ACTIVE if trade == chosen else VisualStyle.COLOR_UI_BUTTON_DISABLED
			var chip: Rect2 = Rect2(chip_x, y, CHIP_WIDTH, BUTTON_HEIGHT)
			button(canvas, font, str(CHIP_NAMES[trade]), chip, {"action": "choose_founding_trade", "household": founder.id, "trade": trade}, color)
			if trade == chosen:
				canvas.draw_rect(chip, VisualStyle.COLOR_SELECTION_OUTLINE, false, 2.0)
			chip_x += CHIP_WIDTH + CHIP_GAP
		y += BUTTON_HEIGHT + 4.0
	# Its room is kept whether or not there is anything to say, so the window doesn't jump under the pointer.
	text(canvas, font, FoundingPreparation.get_counsel(trades, founders.size()), x, y, width, VisualStyle.COLOR_WARNING)
	return y + LINE * COUNSEL_LINES

# `founder_count` 0 when the trades are hidden; line counts after wrapping.
func get_height(site_line_count: int, founder_count: int, meaning_line_count: int = 0) -> float:
	var trades: float = 8.0 + LINE * (2.0 + COUNSEL_LINES) + founder_count * (BUTTON_HEIGHT + 4.0) if founder_count > 0 else 0.0
	var meaning: float = MEANING_GAP + LINE * (meaning_line_count + 1) if meaning_line_count > 0 else 0.0
	return 55.0 + site_line_count * LINE + meaning + 8.0 + LINE + trades + LOAD_HEIGHT + 12.0 + BUTTON_HEIGHT + 4.0 + PADDING

# The meaning's rows that fit in `room` pixels (its heading included): in a short window the lowest
# ranked lines give way first (the comparison, then wild food; SiteSurvey.RANK_*), the later of two
# alike first, so fuel and food stay longest. Reading order is kept.
static func fit_meaning(font: Font, meaning: Array[Dictionary], width: float, room: float) -> Array[String]:
	var kept: Array[Dictionary] = meaning.duplicate()
	while not kept.is_empty():
		var rows: Array[String] = []
		for entry: Dictionary in kept:
			rows.append_array(wrap_lines(font, [str(entry["text"])] as Array[String], width))
		if MEANING_GAP + LINE * (rows.size() + 1) <= room:
			return rows
		var lowest: int = kept.size() - 1
		for i in range(kept.size() - 1, -1, -1):
			if int(kept[i]["rank"]) < int(kept[lowest]["rank"]):
				lowest = i
		kept.remove_at(lowest)
	return [] as Array[String]

# Lines broken at spaces to fit `width` at the window's font size; continuation rows are indented
# and measured with their indent.
static func wrap_lines(font: Font, lines: Array[String], width: float) -> Array[String]:
	var rows: Array[String] = []
	for line: String in lines:
		var row: String = ""
		for word: String in line.split(" ", false):
			var longer: String = word if row == "" else row + " " + word
			if row != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > width:
				rows.append(row)
				row = "    " + word
			else:
				row = longer
		rows.append(row)
	return rows

func text(canvas: CanvasItem, font: Font, line: String, x: float, y: float, width: float, color: Color) -> float:
	canvas.draw_string(font, Vector2(x, y + 13.0), line, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE, color)
	return y + LINE

func button(canvas: CanvasItem, font: Font, label: String, button_rect: Rect2, option_data: Dictionary, color: Color) -> float:
	var stored: Dictionary = option_data.duplicate()
	stored["rect"] = button_rect
	action_options.append(stored)
	canvas.draw_rect(button_rect, color)
	canvas.draw_rect(button_rect, VisualStyle.COLOR_UI_OPTION_BORDER, false, VisualStyle.OPTION_BORDER_WIDTH)
	canvas.draw_string(font, Vector2(button_rect.position.x + 6.0, button_rect.position.y + button_rect.size.y * 0.5 + 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, button_rect.size.x - 12.0, FONT_SIZE, VisualStyle.COLOR_UI_TEXT)
	return button_rect.end.y + 4.0
