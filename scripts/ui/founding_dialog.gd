class_name FoundingDialog
extends RefCounted

# The choices a founding needs, in one window over the regional map (owner, 2026-11-10: after
# picking a site, the required choices come as a popup, and once they are made the player goes to
# the site). It opens when the player picks a site and holds the founding compact and the
# founders' trades (FoundingPreparation); its button founds the town and opens it. The choices
# themselves stay on main.gd (pending_founding_compact, pending_founding_trades), so closing the
# window keeps them for the same site. A click returns the region action main.gd applies.

const WIDTH: float = 720.0
const PADDING: float = 18.0
const LINE: float = 18.0
const BUTTON_HEIGHT: float = 22.0
const FAMILY_COLUMN: float = 236.0
const CHIP_WIDTH: float = 60.0
const CHIP_GAP: float = 4.0
const FONT_SIZE: int = 14
# Short names for the trade chips; FoundingPreparation.TRADE_NAMES has the long ones.
const CHIP_NAMES: Dictionary = {"": "Own", "farm": "Farm", "woodcutter": "Wood", "toolmaker": "Tools", "fisher": "Fish", "hunter": "Hunt", "herder": "Herd"}

var open_state: bool = false
var rect: Rect2 = Rect2()
var action_options: Array[Dictionary] = []

func open() -> void:
	open_state = true

func close() -> void:
	open_state = false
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

# Draws the window centred in `area`; `site_lines` are the site's character and survey.
func draw(canvas: CanvasItem, area: Rect2, site_lines: Array[String], founders: Array[Household], trades: Dictionary, compact: String) -> void:
	action_options.clear()
	if not open_state:
		return
	var font: Font = ThemeDB.fallback_font
	var height: float = get_height(site_lines.size(), founders.size())
	var size: Vector2 = Vector2(minf(WIDTH, area.size.x - 16.0), height)
	rect = Rect2(area.position + (area.size - size) * 0.5, size)
	rect.position.y = maxf(rect.position.y, area.position.y + 8.0)
	var x: float = rect.position.x + PADDING
	var width: float = rect.size.x - PADDING * 2.0

	canvas.draw_rect(Rect2(area.position, area.size), Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_rect(rect, VisualStyle.COLOR_UI_POPUP_BACKGROUND)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 38.0)), VisualStyle.COLOR_UI_POPUP_HEADER)
	canvas.draw_rect(rect, VisualStyle.COLOR_SELECTION_OUTLINE, false, VisualStyle.PANEL_BORDER_WIDTH)
	var y: float = rect.position.y + 25.0
	canvas.draw_string(font, Vector2(x, y), "Prepare the founding", HORIZONTAL_ALIGNMENT_LEFT, width, 17, VisualStyle.COLOR_UI_SECTION_HEADER)
	y += 30.0
	for line: String in site_lines:
		y = text(canvas, font, line, x, y, width, VisualStyle.COLOR_UI_TEXT_SOFT)

	y += 8.0
	y = text(canvas, font, "1. The founding compact: how much of what families make goes to the community", x, y, width, VisualStyle.COLOR_UI_SECTION_HEADER)
	for preset: String in EconomyBalance.COMPACT_PRESETS.keys():
		var percent: int = roundi(float(EconomyBalance.COMPACT_PRESETS[preset]) * 100.0)
		var label: String = "%s: %d%% to the community%s" % [TownCompact.PRESET_NAMES[preset], percent, "  (chosen)" if preset == compact else ""]
		var compact_rect: Rect2 = Rect2(x, y, width, BUTTON_HEIGHT)
		y = button(canvas, font, label, compact_rect, {"action": "choose_founding_compact", "preset": preset}, VisualStyle.COLOR_UI_BUTTON_ACTIVE if preset == compact else VisualStyle.COLOR_UI_BUTTON_DISABLED)
		if preset == compact:
			canvas.draw_rect(compact_rect, VisualStyle.COLOR_SELECTION_OUTLINE, false, 2.0)

	y += 8.0
	y = text(canvas, font, "2. The founders' trades: a prepared family starts skilled and holds to its trade", x, y, width, VisualStyle.COLOR_UI_SECTION_HEADER)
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

	y += 12.0
	var half: float = (width - 8.0) * 0.5
	if compact != "":
		button(canvas, font, "Found the town and go to the site", Rect2(x, y, half, BUTTON_HEIGHT + 4.0), {"action": "found_player_city"}, VisualStyle.COLOR_UI_BUTTON_CONFIRM)
	else:
		canvas.draw_rect(Rect2(x, y, half, BUTTON_HEIGHT + 4.0), VisualStyle.COLOR_UI_BUTTON_DISABLED)
		canvas.draw_string(font, Vector2(x + 8.0, y + 18.0), "Choose the compact first", HORIZONTAL_ALIGNMENT_LEFT, half - 16.0, FONT_SIZE, VisualStyle.COLOR_MUTED)
	button(canvas, font, "Back to the map (Esc)", Rect2(x + half + 8.0, y, half, BUTTON_HEIGHT + 4.0), {"action": "close_founding_dialog"}, VisualStyle.COLOR_UI_BUTTON_DISABLED)

func get_height(site_line_count: int, founder_count: int) -> float:
	var compacts: int = EconomyBalance.COMPACT_PRESETS.size()
	return 55.0 + site_line_count * LINE + 8.0 + LINE + compacts * (BUTTON_HEIGHT + 4.0) + 8.0 + LINE * 2.0 + founder_count * (BUTTON_HEIGHT + 4.0) + 12.0 + BUTTON_HEIGHT + 4.0 + PADDING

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
