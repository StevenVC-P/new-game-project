class_name SidebarPainter
extends RefCounted

# Lays out the town sidebar's content (docs/TOWN_UI.md) into drawing primitives once, so a frame
# only draws them. Pages say what to show as blocks; this decides how it looks.
#
# Blocks are Dictionaries with a "kind":
#   heading   {text, note?}                             a section title, a short note on the right
#   status    {label, value, tone, detail?}              a labelled state with its tone's glyph
#   card      {title, tone?, tag?, lines?, muted?, buttons?, columns?, action?, selected?}
#   row       {label, value?, tone?, key?, action?, selected?}  one line: a catalog entry
#   text      {text, muted?, tone?}
#   buttons   {items: [{text, action, active?, toggle?, enabled?}], columns?}
#   expander  {id, title, blocks}                        its blocks show while its id is expanded
#   chart     {title, values, days, decimals}             one measure over the town's days; the pointer reads it
#   concerns  {items: [{id, icon, title, when, line, tone, more, buttons}]}  a short list, each opening on a click
#   stores    {items: [{icon, label, amount, change, lasts}]}  what is held, what goes in a day, how long it lasts
#   purpose   {text, yours, theirs}                     what a page is for, what the player decides here, what the families do
#   search    {text, typing, hint}                      a box to type a name in
#   family    {face, title, tag, work, line, tone, action}  one family in the list, three lines tall
#   pager     {back, at, previous?, next?}              back to a list, and the one before and after in it
#   portrait  {face, title, lines, spoken?}             whose page this is
#   facts     {items: [{icon, label, value, detail?, action?, hint?}]}  aligned rows; one with an action is a way to the map
#   shares    {items: [{label, part, value, trend?}]}   a table of bars: each a part (0-1) of the whole, and in words
#   gap       {size}
# A card may also have "shares" (as the block), a "face" (FamilyFaces) beside its words, "progress" ({done, of, text}) and "checks"
# ([{text, done, answer?}]: what is had, and what would answer what isn't); a button may be
# "primary": the one the card is for.
#
# A tone is never shown by colour alone: each has its own glyph shape, and the words say it too.

# A page of this many headings folds its parts away.
const FOLD_FROM: int = 6
const TONE_GOOD: String = "good"
const TONE_CAUTION: String = "caution"
const TONE_ALERT: String = "alert"
const TONE_INFO: String = "info"
const TONE_NEUTRAL: String = "neutral"

const BODY_SIZE: int = 14
const SMALL_SIZE: int = 12
const HEADING_SIZE: int = 13
const TITLE_SIZE: int = 16
const FACE: Vector2 = Vector2(58.0, 72.0)
const FACE_LARGE: Vector2 = Vector2(92.0, 114.0)
const FACE_SMALL: Vector2 = Vector2(42.0, 52.0)
const NAME_SIZE: int = 22
const FACT_LABEL_WIDTH: float = 78.0
# Whose letters a line is in: the body's, a title's, or somebody speaking.
const PLAIN: String = ""
const TITLED: String = "title"
const SPOKEN: String = "story"
const BODY_LINE: float = 18.0
const SMALL_LINE: float = 15.0
const BUTTON_HEIGHT: float = 26.0
const BUTTON_GAP: float = 5.0
const STEP_WIDTH: float = 30.0
const BUTTON_LINE: float = 16.0
const CARD_PADDING: float = 10.0
const CARD_ACCENT: float = 3.0
const BLOCK_GAP: float = 8.0
const STATUS_LABEL_WIDTH: float = 92.0
const INDENT: float = 18.0
const CHART_HEIGHT: float = 54.0
const COLOR_CHART: Color = Color(0.170, 0.330, 0.470)

const COLOR_CARD: Color = Color(0.980, 0.958, 0.900)
const COLOR_CARD_SELECTED: Color = Color(0.915, 0.900, 0.780)
const COLOR_CARD_BORDER: Color = Color(0.800, 0.730, 0.590)
const COLOR_HEADING: Color = Color(0.065, 0.240, 0.160)
const COLOR_HEADING_RULE: Color = Color(0.755, 0.680, 0.530)
const COLOR_TITLE: Color = Color(0.110, 0.095, 0.070)
const COLOR_TEXT: Color = Color(0.190, 0.160, 0.115)
const COLOR_MUTED: Color = Color(0.390, 0.325, 0.235)
const COLOR_BUTTON: Color = Color(0.957, 0.925, 0.843)
const COLOR_BUTTON_HOVER: Color = Color(0.900, 0.850, 0.720)
const COLOR_BUTTON_ACTIVE: Color = Color(0.800, 0.850, 0.700)
const COLOR_BUTTON_BORDER: Color = Color(0.640, 0.560, 0.400)
const COLOR_HOVER: Color = Color(0.30, 0.22, 0.05, 0.08)

const TONE_COLORS: Dictionary = {
	TONE_GOOD: Color(0.180, 0.450, 0.200),
	TONE_CAUTION: Color(0.690, 0.440, 0.040),
	TONE_ALERT: Color(0.700, 0.180, 0.120),
	TONE_INFO: Color(0.170, 0.360, 0.520),
	TONE_NEUTRAL: Color(0.420, 0.370, 0.280),
}

var font: Font = ThemeDB.fallback_font

static func tone_color(tone: String) -> Color:
	return TONE_COLORS.get(tone, TONE_COLORS[TONE_NEUTRAL])

# --- Layout ---------------------------------------------------------------------------------------

# Primitives for `blocks` laid out from y down in a column x..x+width: {"prims": Array, "height"}.
# Primitives: rect {rect, color}, frame {rect, color}, text {pos, text, size, color, width},
# glyph {center, tone}, chevron {center, open, color}, arrow {center, up, color}, and hit {rect, action, style, ...} for
# what a click answers (buttons draw themselves; rows and cards only light up on hover).
func layout(blocks: Array, x: float, y: float, width: float, expanded: Dictionary) -> Dictionary:
	var prims: Array = []
	var top: float = y
	for block: Dictionary in blocks:
		y = layout_block(prims, block, x, y, width, expanded)
	return {"prims": prims, "height": y - top}

func layout_block(prims: Array, block: Dictionary, x: float, y: float, width: float, expanded: Dictionary) -> float:
	match str(block.get("kind", "")):
		"heading":
			return layout_heading(prims, block, x, y, width)
		"status":
			return layout_status(prims, block, x, y, width)
		"card":
			return layout_card(prims, block, x, y, width, expanded)
		"row":
			return layout_row(prims, block, x, y, width)
		"text":
			var size: int = SMALL_SIZE if block.get("muted", false) else BODY_SIZE
			var color: Color = COLOR_MUTED if block.get("muted", false) else (tone_color(block["tone"]) if block.has("tone") else COLOR_TEXT)
			return add_wrapped(prims, str(block["text"]), x, y, width, size, color) + BLOCK_GAP * 0.5
		"buttons":
			return layout_buttons(prims, block["items"], int(block.get("columns", 1)), x, y, width) + BLOCK_GAP
		"expander":
			return layout_expander(prims, block, x, y, width, expanded)
		"section":
			return layout_section(prims, block, x, y, width, expanded)
		"chart":
			return layout_chart(prims, block, x, y, width)
		"picture":
			prims.append({"p": "picture", "rect": Rect2(x, y, width, roundf(width * ScenePictures.SHAPE)), "name": str(block["name"])})
			return y + roundf(width * ScenePictures.SHAPE) + BLOCK_GAP
		"concerns":
			return layout_concerns(prims, block["items"], x, y, width, expanded)
		"stores":
			return layout_stores(prims, block["items"], x, y, width)
		"purpose":
			return layout_purpose(prims, block, x, y, width)
		"search":
			return layout_search(prims, block, x, y, width)
		"family":
			return layout_family(prims, block, x, y, width)
		"pager":
			return layout_pager(prims, block, x, y, width)
		"portrait":
			return layout_portrait(prims, block, x, y, width)
		"facts":
			return layout_facts(prims, block["items"], x, y, width)
		"regard":
			return layout_regard(prims, block, x, y, width)
		"chips":
			return layout_chips(prims, block["items"], x, y, width)
		"bonds":
			return layout_bonds(prims, block["items"], x, y, width)
		"shares":
			return layout_shares(prims, block["items"], x, y, width) + BLOCK_GAP * 0.5
		"gap":
			return y + float(block.get("size", BLOCK_GAP))
	return y

# What a page is for, then who decides what on it: the game's one rule, said again wherever it matters.
func layout_purpose(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	y = add_wrapped(prims, str(block["text"]), x, y + 2.0, width, BODY_SIZE + 1, COLOR_TITLE, SPOKEN) + 4.0
	for side: Array in [["You", "yours"], ["Families", "theirs"]]:
		if str(block.get(side[1], "")) == "":
			continue
		prims.append({"p": "text", "pos": Vector2(x, y + 14.0), "text": side[0], "size": BODY_SIZE - 1, "font": TITLED, "color": COLOR_HEADING, "width": 62.0})
		y = add_wrapped(prims, str(block[side[1]]), x + 64.0, y, width - 64.0, BODY_SIZE - 1, COLOR_TEXT) + 2.0
	prims.append({"p": "rect", "rect": Rect2(x, y + 3.0, width, 1.0), "color": COLOR_HEADING_RULE})
	return y + 6.0

func layout_search(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var typing: bool = block.get("typing", false)
	var typed: String = str(block["text"])
	var rect: Rect2 = Rect2(x, y, width, BUTTON_HEIGHT)
	prims.append({"p": "rect", "rect": rect, "color": Color.WHITE if typing else COLOR_CARD})
	prims.append({"p": "frame", "rect": rect, "color": UiKit.GREEN if typing else COLOR_BUTTON_BORDER})
	prims.append({"p": "hit", "rect": rect, "action": {"action": "roster", "do": "type"}, "style": "row"})
	var shown: String = typed + ("|" if typing else "") if typed != "" or typing else str(block["hint"])
	prims.append({"p": "text", "pos": Vector2(x + 8.0, y + 18.0), "text": shown, "size": BODY_SIZE - 1, "color": COLOR_TEXT if typed != "" or typing else COLOR_MUTED, "width": width - 16.0})
	return y + BUTTON_HEIGHT + BUTTON_GAP

# One family in the list, always as tall as the next, so they can be read down.
func layout_family(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var tone: String = str(block.get("tone", TONE_NEUTRAL))
	var rect: Rect2 = Rect2(x, y, width, FACE_SMALL.y + 10.0)
	prims.append({"p": "rect", "rect": rect, "color": COLOR_CARD})
	prims.append({"p": "frame", "rect": rect, "color": COLOR_CARD_BORDER})
	if tone in [TONE_ALERT, TONE_CAUTION]:
		prims.append({"p": "rect", "rect": Rect2(x, y, CARD_ACCENT, rect.size.y), "color": tone_color(tone)})
	prims.append({"p": "hit", "rect": rect, "action": block["action"], "style": "row"})
	prims.append({"p": "face", "rect": Rect2(Vector2(x + 7.0, y + 5.0), FACE_SMALL), "face": str(block["face"])})
	var text_x: float = x + FACE_SMALL.x + 16.0
	var room: float = rect.end.x - text_x - 20.0
	var tag: String = str(block.get("tag", ""))
	var tag_width: float = text_width(tag, SMALL_SIZE)
	prims.append({"p": "text", "pos": Vector2(text_x, y + 19.0), "text": shorten(str(block["title"]), room - tag_width - 8.0, TITLE_SIZE, TITLED), "size": TITLE_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": room})
	prims.append({"p": "text", "pos": Vector2(text_x + room - tag_width, y + 18.0), "text": tag, "size": SMALL_SIZE, "color": COLOR_MUTED, "width": tag_width + 2.0})
	prims.append({"p": "text", "pos": Vector2(text_x, y + 36.0), "text": shorten(str(block["work"]), room, BODY_SIZE - 1), "size": BODY_SIZE - 1, "color": COLOR_TEXT, "width": room + 2.0})
	prims.append({"p": "glyph", "center": Vector2(text_x + 5.0, y + 48.0), "tone": tone})
	prims.append({"p": "text", "pos": Vector2(text_x + 15.0, y + 53.0), "text": shorten(str(block["line"]), room - 15.0, BODY_SIZE - 1), "size": BODY_SIZE - 1, "color": tone_color(tone) if tone in [TONE_ALERT, TONE_CAUTION] else COLOR_MUTED, "width": room - 13.0})
	prims.append({"p": "chevron", "center": Vector2(rect.end.x - 11.0, rect.get_center().y), "open": false, "color": COLOR_MUTED})
	return rect.end.y + 4.0

func layout_pager(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var step: float = 30.0
	var at_width: float = text_width(str(block["at"]), BODY_SIZE - 1) + 14.0
	var sides: Array = [[Rect2(x, y, 116.0, BUTTON_HEIGHT), "All families", block["back"]],
		[Rect2(x + width - step * 2.0 - at_width, y, step, BUTTON_HEIGHT), "<", block.get("previous", {})],
		[Rect2(x + width - step, y, step, BUTTON_HEIGHT), ">", block.get("next", {})]]
	for side: Array in sides:
		var action: Dictionary = side[2]
		prims.append({"p": "hit", "rect": side[0], "action": action, "style": "button", "text": side[1], "label": PackedStringArray([side[1]]), "detail": PackedStringArray(), "active": false, "toggle": false, "enabled": not action.is_empty()})
	prims.append({"p": "text", "pos": Vector2(x + width - step - at_width, y + 18.0), "text": str(block["at"]), "size": BODY_SIZE - 1, "color": COLOR_MUTED, "width": at_width, "align": HORIZONTAL_ALIGNMENT_CENTER})
	return y + BUTTON_HEIGHT + BLOCK_GAP

func layout_portrait(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	prims.append({"p": "face", "rect": Rect2(Vector2(x, y), FACE_LARGE), "face": str(block["face"])})
	var text_x: float = x + FACE_LARGE.x + 14.0
	var room: float = width - FACE_LARGE.x - 14.0
	var ty: float = y + 2.0
	for line: String in wrap_text(str(block["title"]), room, NAME_SIZE, TITLED):
		prims.append({"p": "text", "pos": Vector2(text_x, ty + 21.0), "text": line, "size": NAME_SIZE, "font": TITLED, "color": COLOR_HEADING, "width": room})
		ty += 26.0
	ty += 3.0
	for line: String in block["lines"]:
		ty = add_wrapped(prims, line, text_x, ty, room, BODY_SIZE, COLOR_TEXT)
	if str(block.get("spoken", "")) != "":
		ty = add_wrapped(prims, str(block["spoken"]), text_x, ty + 1.0, room, BODY_SIZE + 1, COLOR_MUTED, SPOKEN)
	return maxf(ty, y + FACE_LARGE.y) + BLOCK_GAP

func layout_facts(prims: Array, items: Array, x: float, y: float, width: float) -> float:
	for item: Dictionary in items:
		var linked: bool = not (item.get("action", {}) as Dictionary).is_empty()
		var top: float = y
		var place: int = prims.size()
		var value_x: float = x + 38.0 + FACT_LABEL_WIDTH
		var hint: String = str(item.get("hint", "")) if linked else ""
		var hint_width: float = text_width(hint, SMALL_SIZE) + 16.0 if hint != "" else 0.0
		prims.append({"p": "icon", "rect": Rect2(x, y + 2.0, 28.0, 28.0), "name": str(item["icon"]), "color": COLOR_TITLE})
		prims.append({"p": "text", "pos": Vector2(x + 38.0, y + 20.0), "text": str(item["label"]), "size": BODY_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": FACT_LABEL_WIDTH - 4.0})
		y = add_wrapped(prims, str(item["value"]), value_x, y + 6.0, x + width - value_x - hint_width, BODY_SIZE, COLOR_TEXT)
		if str(item.get("detail", "")) != "":
			y = add_wrapped(prims, str(item["detail"]), value_x, y - 1.0, x + width - value_x, SMALL_SIZE, COLOR_MUTED)
		y = maxf(y + 5.0, top + 33.0)
		if linked:
			prims.insert(place, {"p": "hit", "rect": Rect2(x - 4.0, top, width + 8.0, y - top), "action": item["action"], "style": "row"})
			prims.append({"p": "text", "pos": Vector2(x + width - hint_width, top + 20.0), "text": hint, "size": SMALL_SIZE, "color": COLOR_HEADING, "width": hint_width})
			prims.append({"p": "chevron", "center": Vector2(x + width - 6.0, top + 16.0), "open": false, "color": COLOR_HEADING})
		prims.append({"p": "rect", "rect": Rect2(x, y, width, 1.0), "color": COLOR_CARD_BORDER})
		y += 1.0
	return y + BLOCK_GAP

# How far a family trusts the player: a bar filled from its middle, toward distrust or toward trust, and what moved it.
func layout_regard(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var level: float = float(block["level"])
	var ink: Color = tone_color(TONE_GOOD) if level > 0.05 else tone_color(TONE_ALERT) if level < -0.05 else COLOR_MUTED
	prims.append({"p": "text", "pos": Vector2(x, y + 15.0), "text": str(block["word"]), "size": TITLE_SIZE, "font": TITLED, "color": ink, "width": width})
	var bar: Rect2 = Rect2(x, y + 23.0, width, 9.0)
	var middle: float = bar.get_center().x
	var reach: float = level / 3.0 * bar.size.x * 0.5
	prims.append({"p": "rect", "rect": bar, "color": COLOR_CARD})
	prims.append({"p": "rect", "rect": Rect2(minf(middle, middle + reach), bar.position.y, absf(reach), bar.size.y), "color": ink})
	prims.append({"p": "frame", "rect": bar, "color": COLOR_CARD_BORDER})
	prims.append({"p": "rect", "rect": Rect2(middle - 1.0, bar.position.y - 2.0, 2.0, bar.size.y + 4.0), "color": COLOR_TITLE})
	y = bar.end.y + 5.0
	for item: Dictionary in block["items"]:
		prims.append({"p": "arrow", "center": Vector2(x + 6.0, y + 9.0), "up": bool(item["good"]), "color": tone_color(TONE_GOOD if item["good"] else TONE_ALERT)})
		y = add_wrapped(prims, str(item["text"]), x + INDENT, y, width - INDENT, BODY_SIZE - 1, COLOR_TEXT)
	return y + BLOCK_GAP

# Words in small frames, as many to a row as fit; the strongest are darker.
func layout_chips(prims: Array, items: Array, x: float, y: float, width: float) -> float:
	if items.is_empty():
		return y
	var at: float = x
	for item: Dictionary in items:
		var wide: float = text_width(str(item["text"]), SMALL_SIZE) + 14.0
		if at + wide > x + width and at > x:
			at = x
			y += 24.0
		var rect: Rect2 = Rect2(at, y, wide, 20.0)
		prims.append({"p": "rect", "rect": rect, "color": COLOR_CARD_SELECTED if item.get("strong", false) else COLOR_CARD})
		prims.append({"p": "frame", "rect": rect, "color": COLOR_BUTTON_BORDER if item.get("strong", false) else COLOR_CARD_BORDER})
		prims.append({"p": "text", "pos": Vector2(at + 7.0, y + 14.0), "text": str(item["text"]), "size": SMALL_SIZE, "color": COLOR_TITLE, "width": wide})
		at += wide + 5.0
	return y + 20.0 + BLOCK_GAP

# The families it is close to or at odds with, a face each in the colour of the feeling; a click opens that family.
const BONDS_ACROSS: int = 4
func layout_bonds(prims: Array, items: Array, x: float, y: float, width: float) -> float:
	var each: float = (width - BUTTON_GAP * (BONDS_ACROSS - 1)) / BONDS_ACROSS
	var tall: float = FACE_SMALL.y + 42.0
	for i: int in range(items.size()):
		var item: Dictionary = items[i]
		var ink: Color = tone_color(TONE_GOOD if item["good"] else TONE_ALERT)
		var rect: Rect2 = Rect2(x + i * (each + BUTTON_GAP), y, each, tall)
		prims.append({"p": "rect", "rect": rect, "color": COLOR_CARD})
		prims.append({"p": "rect", "rect": Rect2(rect.position.x, rect.end.y - 3.0, each, 3.0), "color": ink})
		prims.append({"p": "frame", "rect": rect, "color": COLOR_CARD_BORDER})
		prims.append({"p": "hit", "rect": rect, "action": item["action"], "style": "row"})
		prims.append({"p": "face", "rect": Rect2(Vector2(rect.get_center().x - FACE_SMALL.x * 0.5, y + 4.0), FACE_SMALL), "face": str(item["face"])})
		prims.append({"p": "text", "pos": Vector2(rect.position.x + 2.0, y + FACE_SMALL.y + 18.0), "text": shorten(str(item["name"]), each - 4.0, SMALL_SIZE), "size": SMALL_SIZE, "color": COLOR_TITLE, "width": each - 4.0, "align": HORIZONTAL_ALIGNMENT_CENTER})
		prims.append({"p": "text", "pos": Vector2(rect.position.x + 2.0, y + FACE_SMALL.y + 32.0), "text": str(item["word"]), "size": SMALL_SIZE, "color": ink, "width": each - 4.0, "align": HORIZONTAL_ALIGNMENT_CENTER})
	return y + tall + BLOCK_GAP

# Text cut to its room, with a mark that it was.
func shorten(text: String, room: float, size: int, letters: String = PLAIN) -> String:
	if text_width(text, size, letters) <= room:
		return text
	while text.length() > 1 and text_width(text + "…", size, letters) > room:
		text = text.left(text.length() - 1)
	return text.strip_edges(false, true) + "…"

func layout_heading(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	y += 8.0
	var note: String = str(block.get("note", ""))
	var note_width: float = text_width(note, SMALL_SIZE) if note != "" else 0.0
	if note != "" and text_width(str(block["text"]).to_upper(), HEADING_SIZE, TITLED) + note_width + 12.0 > width:
		# Too long to stand beside its heading: under it.
		y = layout_heading(prims, {"text": block["text"]}, x, y - 8.0, width)
		return layout_block(prims, {"kind": "text", "text": note, "muted": true}, x, y, width, {})
	prims.append({"p": "text", "pos": Vector2(x, y + 12.0), "text": str(block["text"]).to_upper(), "size": HEADING_SIZE, "font": TITLED, "color": COLOR_HEADING, "width": width - note_width - 8.0})
	if note != "":
		prims.append({"p": "text", "pos": Vector2(x + width - note_width, y + 12.0), "text": note, "size": SMALL_SIZE, "color": COLOR_MUTED, "width": note_width + 2.0})
	prims.append({"p": "rect", "rect": Rect2(x, y + 18.0, width, 1.0), "color": COLOR_HEADING_RULE})
	return y + 26.0

# One measure as a line from the first day to today: its name and today's figure over it, the most it has been beside it.
func layout_chart(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var values: Array = block["values"]
	var format: String = "%." + str(int(block.get("decimals", 0))) + "f"
	var today: String = format % float(values[-1])
	var today_width: float = text_width(today, BODY_SIZE)
	prims.append({"p": "text", "pos": Vector2(x, y + 13.0), "text": str(block["title"]), "size": SMALL_SIZE, "color": COLOR_MUTED, "width": width - today_width - 8.0})
	prims.append({"p": "text", "pos": Vector2(x + width - today_width, y + 13.0), "text": today, "size": BODY_SIZE, "color": COLOR_TEXT, "width": today_width + 2.0})
	prims.append({"p": "chart", "rect": Rect2(x, y + 20.0, width, CHART_HEIGHT), "values": values, "days": block["days"], "format": format})
	return y + 20.0 + CHART_HEIGHT + SMALL_LINE + BLOCK_GAP

func layout_status(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var tone: String = str(block.get("tone", TONE_NEUTRAL))
	prims.append({"p": "glyph", "center": Vector2(x + 6.0, y + 12.0), "tone": tone})
	prims.append({"p": "text", "pos": Vector2(x + INDENT, y + 14.0), "text": str(block["label"]), "size": BODY_SIZE, "color": COLOR_MUTED, "width": STATUS_LABEL_WIDTH - 4.0})
	var value_x: float = x + INDENT + STATUS_LABEL_WIDTH
	var value_color: Color = tone_color(tone) if tone == TONE_ALERT or tone == TONE_CAUTION else COLOR_TEXT
	y = add_wrapped(prims, str(block["value"]), value_x, y, width - INDENT - STATUS_LABEL_WIDTH, BODY_SIZE, value_color)
	var detail: String = str(block.get("detail", ""))
	if detail != "":
		y = add_wrapped(prims, detail, value_x, y - 2.0, width - INDENT - STATUS_LABEL_WIDTH, SMALL_SIZE, COLOR_MUTED)
	return y + 3.0

func layout_card(prims: Array, block: Dictionary, x: float, y: float, width: float, expanded: Dictionary = {}) -> float:
	var tone: String = str(block.get("tone", ""))
	var content: Array = []
	var inner_x: float = x + CARD_PADDING + (CARD_ACCENT if tone != "" else 0.0)
	var inner_width: float = width - (inner_x - x) - CARD_PADDING
	var cy: float = y + CARD_PADDING - 2.0
	var face: String = str(block.get("face", ""))
	if face != "":
		content.append({"p": "face", "rect": Rect2(Vector2(inner_x, y + CARD_PADDING), FACE), "face": face})
		inner_x += FACE.x + 10.0
		inner_width -= FACE.x + 10.0
	var tag: String = str(block.get("tag", ""))
	var tag_width: float = text_width(tag, SMALL_SIZE) if tag != "" else 0.0
	var title_x: float = inner_x
	if tone != "":
		content.append({"p": "glyph", "center": Vector2(inner_x + 6.0, cy + 11.0), "tone": tone})
		title_x += INDENT
	for line: String in wrap_text(str(block.get("title", "")), inner_width - (title_x - inner_x) - tag_width - 8.0, TITLE_SIZE, TITLED):
		content.append({"p": "text", "pos": Vector2(title_x, cy + 15.0), "text": line, "size": TITLE_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": inner_width - (title_x - inner_x)})
		cy += BODY_LINE + 1.0
	if tag != "":
		content.append({"p": "text", "pos": Vector2(inner_x + inner_width - tag_width, y + CARD_PADDING + 12.0), "text": tag, "size": SMALL_SIZE, "color": tone_color(tone) if tone != "" else COLOR_MUTED, "width": tag_width + 2.0})
	if block.has("shares"):
		cy = layout_shares(content, block["shares"], inner_x, cy + 2.0, inner_width) + 2.0
	# Words stand beside a face while it lasts, and have the whole card under it.
	var beside: float = FACE.x + 10.0 if face != "" else 0.0
	for line: String in block.get("lines", []):
		if beside > 0.0 and cy >= y + CARD_PADDING + FACE.y:
			inner_x -= beside
			inner_width += beside
			beside = 0.0
		if line.begins_with("\""):
			cy = add_wrapped(content, line, inner_x, cy + 1.0, inner_width, BODY_SIZE + 1, COLOR_TEXT, SPOKEN) + 3.0
		else:
			cy = add_wrapped(content, line, inner_x, cy, inner_width, BODY_SIZE - 1, COLOR_TEXT)
	if not (block.get("progress", {}) as Dictionary).is_empty():
		cy = layout_progress(content, block["progress"], inner_x, cy + 3.0, inner_width)
	for check: Dictionary in block.get("checks", []):
		content.append({"p": "glyph", "center": Vector2(inner_x + 6.0, cy + 10.0), "tone": TONE_GOOD if check["done"] else TONE_CAUTION})
		cy = add_wrapped(content, str(check["text"]), inner_x + INDENT, cy, inner_width - INDENT, BODY_SIZE - 1, COLOR_TEXT)
		if str(check.get("answer", "")) != "":
			cy = add_wrapped(content, str(check["answer"]), inner_x + INDENT, cy - 1.0, inner_width - INDENT, SMALL_SIZE, COLOR_MUTED) + 2.0
	for line: String in block.get("muted", []):
		if beside > 0.0 and cy >= y + CARD_PADDING + FACE.y:
			inner_x -= beside
			inner_width += beside
			beside = 0.0
		cy = add_wrapped(content, line, inner_x, cy, inner_width, SMALL_SIZE, COLOR_MUTED)
	if face != "":
		cy = maxf(cy, y + CARD_PADDING + FACE.y + 4.0)
		inner_x -= beside
		inner_width += beside
	# What a card keeps back until asked (SidebarDecisions).
	if block.has("more"):
		var more: Dictionary = block["more"]
		var open: bool = expanded.get(str(more["id"]), false)
		content.append({"p": "hit", "rect": Rect2(inner_x - 4.0, cy + 1.0, inner_width + 8.0, 21.0), "action": {"action": "toggle_expand", "id": str(more["id"])}, "style": "row"})
		content.append({"p": "chevron", "center": Vector2(inner_x + 5.0, cy + 11.0), "open": open, "color": COLOR_MUTED})
		content.append({"p": "text", "pos": Vector2(inner_x + INDENT, cy + 15.0), "text": str(more["title"]), "size": SMALL_SIZE, "color": COLOR_MUTED, "width": inner_width - INDENT})
		cy += 23.0
		if open:
			for line: String in more["lines"]:
				cy = add_wrapped(content, line, inner_x + 10.0, cy, inner_width - 10.0, BODY_SIZE - 1, COLOR_TEXT) + 3.0
	if block.has("steppers"):
		cy = layout_steppers(content, block["steppers"], inner_x, cy + 4.0, inner_width)
	var buttons: Array = block.get("buttons", [])
	if not buttons.is_empty():
		cy = layout_buttons(content, buttons, int(block.get("columns", 1)), inner_x, cy + 4.0, inner_width)
	var rect: Rect2 = Rect2(x, y, width, cy - y + CARD_PADDING - 2.0)
	prims.append({"p": "rect", "rect": rect, "color": COLOR_CARD_SELECTED if block.get("selected", false) else COLOR_CARD})
	prims.append({"p": "frame", "rect": rect, "color": tone_color(tone).darkened(0.35) if block.get("selected", false) and tone != "" else COLOR_CARD_BORDER})
	if tone != "":
		prims.append({"p": "rect", "rect": Rect2(x, y, CARD_ACCENT, rect.size.y), "color": tone_color(tone).darkened(0.15)})
	# The card's own click goes in before its buttons, which are found first (hits are tested last to first).
	if block.has("action"):
		prims.append({"p": "hit", "rect": rect, "action": block["action"], "style": "row"})
	prims.append_array(content)
	return rect.end.y + BLOCK_GAP

# Rows of bars to read down: what it is, how much of the whole, and the same in words. One that is moving says so by an
# arrow and in its words.
func layout_shares(prims: Array, items: Array, x: float, y: float, width: float) -> float:
	var label_width: float = 0.0
	var value_width: float = 0.0
	for item: Dictionary in items:
		label_width = maxf(label_width, text_width(str(item["label"]), BODY_SIZE - 1))
		value_width = maxf(value_width, text_width(str(item["value"]), SMALL_SIZE) + (14.0 if item.has("trend") else 0.0))
	label_width = minf(label_width, width * 0.46)
	value_width = minf(value_width, width * 0.36)
	var bar_x: float = x + label_width + 8.0
	var bar_width: float = maxf(20.0, width - label_width - value_width - 16.0)
	for item: Dictionary in items:
		prims.append({"p": "text", "pos": Vector2(x, y + 14.0), "text": shorten(str(item["label"]), label_width + 1.0, BODY_SIZE - 1), "size": BODY_SIZE - 1, "color": COLOR_TEXT, "width": label_width + 2.0})
		var bar: Rect2 = Rect2(bar_x, y + 5.0, bar_width, 8.0)
		prims.append({"p": "rect", "rect": bar, "color": COLOR_BUTTON_HOVER})
		prims.append({"p": "rect", "rect": Rect2(bar.position, Vector2(bar_width * clampf(float(item["part"]), 0.0, 1.0), bar.size.y)), "color": COLOR_CHART})
		var value_x: float = bar_x + bar_width + 8.0
		var trend: int = int(item.get("trend", 0))
		if trend != 0:
			prims.append({"p": "arrow", "center": Vector2(value_x + 4.0, y + 9.0), "up": trend > 0, "color": tone_color(TONE_GOOD if trend > 0 else TONE_CAUTION)})
		if item.has("trend"):
			value_x += 14.0
		prims.append({"p": "text", "pos": Vector2(value_x, y + 13.0), "text": str(item["value"]), "size": SMALL_SIZE, "color": COLOR_TEXT, "width": x + width - value_x + 2.0})
		y += BODY_LINE + 1.0
	return y + 2.0

# How far along something is: a bar and its words.
func layout_progress(prims: Array, progress: Dictionary, x: float, y: float, width: float) -> float:
	var bar: Rect2 = Rect2(x, y + 2.0, width, 9.0)
	prims.append({"p": "rect", "rect": bar, "color": COLOR_BUTTON_HOVER})
	prims.append({"p": "rect", "rect": Rect2(bar.position, Vector2(width * clampf(float(progress["done"]) / maxf(1.0, float(progress["of"])), 0.0, 1.0), bar.size.y)), "color": TONE_COLORS[TONE_GOOD]})
	# A tick for each family still to come, while they can be told apart.
	if int(progress["of"]) <= 20:
		for step: int in range(1, int(progress["of"])):
			prims.append({"p": "rect", "rect": Rect2(x + width * step / float(progress["of"]), bar.position.y, 1.0, bar.size.y), "color": COLOR_CARD})
	prims.append({"p": "frame", "rect": bar, "color": COLOR_BUTTON_BORDER})
	return add_wrapped(prims, str(progress["text"]), x, y + 13.0, width, SMALL_SIZE, COLOR_MUTED)

func layout_concerns(prims: Array, items: Array, x: float, y: float, width: float, expanded: Dictionary) -> float:
	var top: float = y
	var sheet: int = prims.size()
	for item: Dictionary in items:
		var open: bool = expanded.get(str(item["id"]), false)
		var row: Rect2 = Rect2(x, y, width, 46.0)
		prims.append({"p": "hit", "rect": row, "action": {"action": "toggle_expand", "id": str(item["id"])}, "style": "row"})
		prims.append({"p": "rect", "rect": Rect2(x, y, CARD_ACCENT, row.size.y), "color": tone_color(item["tone"])})
		prims.append({"p": "icon", "rect": Rect2(x + 10.0, y + 6.0, 34.0, 34.0), "name": str(item["icon"]), "color": COLOR_TITLE})
		var when_width: float = text_width(str(item["when"]), SMALL_SIZE)
		prims.append({"p": "text", "pos": Vector2(x + 54.0, y + 20.0), "text": str(item["title"]), "size": TITLE_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": width - 54.0 - when_width - 30.0})
		prims.append({"p": "text", "pos": Vector2(x + width - when_width - 24.0, y + 19.0), "text": str(item["when"]), "size": SMALL_SIZE, "color": tone_color(item["tone"]), "width": when_width + 2.0})
		prims.append({"p": "chevron", "center": Vector2(x + width - 12.0, y + 15.0), "open": open, "color": COLOR_MUTED})
		# A gauge says it at a glance; its words open with the rest.
		if item.has("part"):
			var bar: Rect2 = Rect2(x + 54.0, y + 29.0, width - 78.0, 8.0)
			prims.append({"p": "rect", "rect": bar, "color": COLOR_BUTTON_HOVER})
			prims.append({"p": "rect", "rect": Rect2(bar.position, Vector2(bar.size.x * clampf(float(item["part"]), 0.0, 1.0), bar.size.y)), "color": tone_color(TONE_GOOD if float(item["part"]) >= 1.0 else item["tone"])})
			prims.append({"p": "frame", "rect": bar, "color": COLOR_BUTTON_BORDER})
		else:
			prims.append({"p": "text", "pos": Vector2(x + 54.0, y + 38.0), "text": str(item["line"]), "size": BODY_SIZE - 1, "color": COLOR_TEXT, "width": width - 62.0})
		y += row.size.y
		if open:
			if item.has("part"):
				y = add_wrapped(prims, str(item["line"]) + ".", x + 14.0, y, width - 26.0, BODY_SIZE - 1, COLOR_TEXT) + 3.0
			for line: String in item["more"]:
				y = add_wrapped(prims, line, x + 14.0, y, width - 26.0, BODY_SIZE - 1, COLOR_TEXT) + 3.0
			if not (item["buttons"] as Array).is_empty():
				y = layout_buttons(prims, item["buttons"], mini(2, (item["buttons"] as Array).size()), x + 14.0, y + 3.0, width - 26.0)
			y += 6.0
		prims.append({"p": "rect", "rect": Rect2(x, y, width, 1.0), "color": COLOR_CARD_BORDER})
		y += 1.0
	prims.insert(sheet, {"p": "rect", "rect": Rect2(x, top, width, y - top), "color": COLOR_CARD})
	prims.append({"p": "frame", "rect": Rect2(x, top, width, y - top), "color": COLOR_CARD_BORDER})
	return y + BLOCK_GAP

func layout_stores(prims: Array, items: Array, x: float, y: float, width: float) -> float:
	for item: Dictionary in items:
		prims.append({"p": "icon", "rect": Rect2(x, y + 1.0, 28.0, 28.0), "name": str(item["icon"]), "color": COLOR_TITLE})
		prims.append({"p": "text", "pos": Vector2(x + 38.0, y + 20.0), "text": str(item["label"]), "size": BODY_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": 60.0})
		prims.append({"p": "text", "pos": Vector2(x + 90.0, y + 20.0), "text": str(item["amount"]), "size": TITLE_SIZE, "font": TITLED, "color": COLOR_TITLE, "width": 60.0, "align": HORIZONTAL_ALIGNMENT_RIGHT})
		prims.append({"p": "text", "pos": Vector2(x + 162.0, y + 20.0), "text": str(item["change"]), "size": BODY_SIZE - 1, "color": COLOR_MUTED, "width": width - 242.0})
		prims.append({"p": "text", "pos": Vector2(x + width - 80.0, y + 20.0), "text": str(item["lasts"]), "size": BODY_SIZE - 1, "color": COLOR_TEXT, "width": 80.0, "align": HORIZONTAL_ALIGNMENT_RIGHT})
		y += 31.0
		prims.append({"p": "rect", "rect": Rect2(x, y, width, 1.0), "color": COLOR_CARD_BORDER})
		y += 1.0
	return y + BLOCK_GAP

func layout_row(prims: Array, block: Dictionary, x: float, y: float, width: float) -> float:
	var rect: Rect2 = Rect2(x - 4.0, y, width + 8.0, 24.0)
	if block.get("selected", false):
		prims.append({"p": "rect", "rect": rect, "color": COLOR_BUTTON_ACTIVE})
		prims.append({"p": "frame", "rect": rect, "color": COLOR_BUTTON_BORDER})
	if block.has("action"):
		prims.append({"p": "hit", "rect": rect, "action": block["action"], "style": "row"})
	var right: float = x + width
	var key: String = str(block.get("key", ""))
	if key != "":
		var key_rect: Rect2 = Rect2(right - 20.0, y + 4.0, 20.0, 16.0)
		prims.append({"p": "frame", "rect": key_rect, "color": COLOR_BUTTON_BORDER})
		prims.append({"p": "text", "pos": Vector2(key_rect.position.x, y + 17.0), "text": key, "size": SMALL_SIZE, "color": COLOR_MUTED, "width": 20.0, "align": HORIZONTAL_ALIGNMENT_CENTER})
		right -= 26.0
	var value: String = str(block.get("value", ""))
	if value != "":
		value = shorten(value, width * 0.5, SMALL_SIZE)
		var value_width: float = minf(text_width(value, SMALL_SIZE), width * 0.5)
		prims.append({"p": "text", "pos": Vector2(right - value_width, y + 17.0), "text": value, "size": SMALL_SIZE, "color": COLOR_MUTED, "width": value_width + 1.0})
		right -= value_width + 8.0
	var label_x: float = x
	if block.has("tone"):
		prims.append({"p": "glyph", "center": Vector2(x + 6.0, y + 12.0), "tone": block["tone"]})
		label_x += INDENT
	prims.append({"p": "text", "pos": Vector2(label_x, y + 17.0), "text": str(block["label"]), "size": BODY_SIZE - 1, "color": COLOR_TITLE if block.get("selected", false) else COLOR_TEXT, "width": right - label_x})
	return y + 26.0

func layout_buttons(prims: Array, items: Array, columns: int, x: float, y: float, width: float) -> float:
	columns = maxi(1, columns)
	var button_width: float = (width - BUTTON_GAP * (columns - 1)) / columns
	# A label too long for its button wraps, and the row is as tall as its tallest; "detail" is what follows from it.
	for row: int in range(0, items.size(), columns):
		var wrapped: Array = []
		var height: float = BUTTON_HEIGHT
		for item: Dictionary in items.slice(row, row + columns):
			var room: float = button_width - 14.0 - (18.0 if item.get("toggle", false) else 0.0)
			var label: PackedStringArray = wrap_text(str(item["text"]), room, BODY_SIZE - 1)
			var detail: PackedStringArray = wrap_text(str(item["detail"]), room, SMALL_SIZE) if str(item.get("detail", "")) != "" else PackedStringArray()
			wrapped.append([label, detail])
			height = maxf(height, BUTTON_HEIGHT + (label.size() - 1) * BUTTON_LINE + detail.size() * SMALL_LINE + (2.0 if not detail.is_empty() else 0.0))
		for column: int in range(wrapped.size()):
			var item: Dictionary = items[row + column]
			var rect: Rect2 = Rect2(x + column * (button_width + BUTTON_GAP), y, button_width, height)
			prims.append({"p": "hit", "rect": rect, "action": item.get("action", {}), "style": "button", "text": str(item["text"]), "label": wrapped[column][0], "detail": wrapped[column][1], "active": item.get("active", false), "primary": item.get("primary", false), "toggle": item.get("toggle", false), "enabled": item.get("enabled", true)})
		y += height + BUTTON_GAP
	return y - BUTTON_GAP + 2.0 if not items.is_empty() else y

# A figure to a row, with its own - and + beside it: {"label", "value", "less", "more"} (actions); "choice" for one of
# several things, gone through with < and >.
func layout_steppers(prims: Array, steppers: Array, x: float, y: float, width: float) -> float:
	# As wide as the longest value needs, so the buttons stand in line and stay where they are.
	var value_width: float = 48.0
	for stepper: Dictionary in steppers:
		value_width = clampf(text_width(str(stepper["value"]), BODY_SIZE - 1) + 12.0, value_width, width * 0.45)
	for stepper: Dictionary in steppers:
		var plus: Rect2 = Rect2(x + width - STEP_WIDTH, y, STEP_WIDTH, BUTTON_HEIGHT)
		var minus: Rect2 = Rect2(plus.position.x - value_width - STEP_WIDTH, y, STEP_WIDTH, BUTTON_HEIGHT)
		prims.append({"p": "text", "pos": Vector2(x, y + 17.0), "text": str(stepper["label"]), "size": BODY_SIZE - 1, "color": COLOR_TEXT, "width": minus.position.x - x - 6.0})
		prims.append({"p": "text", "pos": Vector2(minus.end.x, y + 17.0), "text": str(stepper["value"]), "size": BODY_SIZE - 1, "color": COLOR_TITLE, "width": value_width, "align": HORIZONTAL_ALIGNMENT_CENTER})
		for side: Array in [[minus, "-", stepper["less"]], [plus, "+", stepper["more"]]] if not stepper.get("choice", false) else [[minus, "<", stepper["less"]], [plus, ">", stepper["more"]]]:
			prims.append({"p": "hit", "rect": side[0], "action": side[2], "style": "button", "text": side[1], "label": PackedStringArray([side[1]]), "detail": PackedStringArray(), "active": false, "toggle": false, "enabled": true})
		y += BUTTON_HEIGHT + BUTTON_GAP
	return y

# A part of a long page under its heading, folded away until it is wanted (fold).
func layout_section(prims: Array, block: Dictionary, x: float, y: float, width: float, expanded: Dictionary) -> float:
	var open: bool = expanded.get(str(block["id"]), false)
	prims.append({"p": "hit", "rect": Rect2(x - 4.0, y + 4.0, width + 8.0, 26.0), "action": {"action": "toggle_expand", "id": str(block["id"])}, "style": "row"})
	prims.append({"p": "chevron", "center": Vector2(x + 5.0, y + 16.0), "open": open, "color": tone_color(block["tone"]) if block.has("tone") else COLOR_HEADING})
	var under: float = layout_heading(prims, {"text": block["title"], "note": str(block.get("note", ""))}, x + INDENT, y, width - INDENT)
	if not open:
		return under
	for child: Dictionary in block["blocks"]:
		under = layout_block(prims, child, x, under, width, expanded)
	return under

# A page with many headings, each part after the first folded under its own: one with something to answer or worry over
# says so by its colour. A short page is left as it is.
static func fold(blocks: Array, page: String) -> Array:
	if blocks.filter(func(block: Dictionary) -> bool: return str(block.get("kind", "")) == "heading").size() < FOLD_FROM:
		return blocks
	var folded: Array = []
	var seen: int = 0
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "heading":
			seen += 1
			if seen > 1:
				folded.append({"kind": "section", "id": "%s_%s" % [page, block["text"]], "title": block["text"], "note": block.get("note", ""), "blocks": []})
				continue
		if seen < 2:
			folded.append(block)
			continue
		(folded[-1]["blocks"] as Array).append(block)
		if str(block.get("tone", "")) in [TONE_ALERT, TONE_CAUTION] and str(folded[-1].get("tone", "")) != TONE_ALERT:
			folded[-1]["tone"] = block["tone"]
	return folded

func layout_expander(prims: Array, block: Dictionary, x: float, y: float, width: float, expanded: Dictionary) -> float:
	var id: String = str(block["id"])
	var open: bool = expanded.get(id, false)
	var rect: Rect2 = Rect2(x - 4.0, y, width + 8.0, 24.0)
	prims.append({"p": "hit", "rect": rect, "action": {"action": "toggle_expand", "id": id}, "style": "row"})
	prims.append({"p": "chevron", "center": Vector2(x + 5.0, y + 12.0), "open": open, "color": COLOR_HEADING})
	prims.append({"p": "text", "pos": Vector2(x + INDENT, y + 16.0), "text": str(block["title"]), "size": BODY_SIZE - 1, "color": COLOR_HEADING, "width": width - INDENT})
	y += 26.0
	if not open:
		return y + 2.0
	var top: float = y
	for child: Dictionary in block["blocks"]:
		y = layout_block(prims, child, x + 10.0, y, width - 10.0, expanded)
	prims.append({"p": "rect", "rect": Rect2(x + 2.0, top, 1.0, maxf(0.0, y - top - 4.0)), "color": COLOR_HEADING_RULE})
	return y + 4.0

# Wrapped text from y; returns the y below it.
func add_wrapped(prims: Array, text: String, x: float, y: float, width: float, size: int, color: Color, letters: String = PLAIN) -> float:
	var line_height: float = BODY_LINE if size >= BODY_SIZE - 1 else SMALL_LINE
	for line: String in wrap_text(text, width, size, letters):
		prims.append({"p": "text", "pos": Vector2(x, y + line_height - 4.0), "text": line, "size": size, "font": letters, "color": color, "width": width})
		y += line_height
	return y

func wrap_text(text: String, width: float, size: int, letters: String = PLAIN) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for paragraph: String in text.split("\n"):
		var line: String = ""
		for word: String in paragraph.split(" ", false):
			var candidate: String = word if line == "" else line + " " + word
			if line != "" and text_width(candidate, size, letters) > width:
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	return lines

func get_letters(letters: String) -> Font:
	return UiKit.title_font() if letters == TITLED else UiKit.story_font() if letters == SPOKEN else font

func text_width(text: String, size: int, letters: String = PLAIN) -> float:
	return get_letters(letters).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x

# --- Drawing --------------------------------------------------------------------------------------

# Draws what lies in [visible_top, visible_bottom] after moving everything up by `scroll`.
func draw(canvas: CanvasItem, prims: Array, scroll: float, visible_top: float, visible_bottom: float, hover: Vector2) -> void:
	var offset: Vector2 = Vector2(0.0, -scroll)
	for prim: Dictionary in prims:
		match str(prim["p"]):
			"rect":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				if rect.end.y >= visible_top and rect.position.y <= visible_bottom:
					canvas.draw_rect(rect, prim["color"])
			"frame":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				if rect.end.y >= visible_top and rect.position.y <= visible_bottom:
					canvas.draw_rect(rect, prim["color"], false, 1.0)
			"text":
				var pos: Vector2 = prim["pos"] + offset
				if pos.y >= visible_top and pos.y - 16.0 <= visible_bottom:
					canvas.draw_string(get_letters(str(prim.get("font", PLAIN))), pos, prim["text"], prim.get("align", HORIZONTAL_ALIGNMENT_LEFT), prim["width"], prim["size"], prim["color"])
			"glyph":
				var center: Vector2 = prim["center"] + offset
				if center.y >= visible_top - 8.0 and center.y <= visible_bottom + 8.0:
					draw_glyph(canvas, str(prim["tone"]), center)
			"chevron":
				var center: Vector2 = prim["center"] + offset
				if center.y >= visible_top - 8.0 and center.y <= visible_bottom + 8.0:
					draw_chevron(canvas, center, prim["open"], prim["color"])
			"arrow":
				var at: Vector2 = prim["center"] + offset
				if at.y >= visible_top - 8.0 and at.y <= visible_bottom + 8.0:
					var turn: float = -1.0 if prim["up"] else 1.0
					canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.5, -3.0 * turn), at + Vector2(4.5, -3.0 * turn), at + Vector2(0.0, 4.0 * turn)]), prim["color"])
			"picture":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				var picture: Texture2D = ScenePictures.get_picture(prim["name"])
				if picture != null and rect.end.y >= visible_top and rect.position.y <= visible_bottom:
					canvas.draw_texture_rect(picture, rect, false)
			"face", "icon":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				if rect.end.y >= visible_top and rect.position.y <= visible_bottom:
					if prim["p"] == "face":
						UiKit.draw_face(canvas, prim["face"], rect)
					else:
						UiKit.draw_icon(canvas, prim["name"], rect, prim["color"])
			"chart":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				if rect.end.y + SMALL_LINE >= visible_top and rect.position.y <= visible_bottom:
					draw_chart(canvas, rect, prim, rect.grow_individual(0.0, 18.0, 0.0, SMALL_LINE).has_point(hover) and hover.y >= visible_top and hover.y <= visible_bottom, hover.x)
			"hit":
				var rect: Rect2 = Rect2(prim["rect"].position + offset, prim["rect"].size)
				if rect.end.y < visible_top or rect.position.y > visible_bottom:
					continue
				var hovered: bool = rect.has_point(hover) and hover.y >= visible_top and hover.y <= visible_bottom
				if str(prim["style"]) == "button":
					draw_button(canvas, rect, prim, hovered)
				elif hovered:
					canvas.draw_rect(rect, COLOR_HOVER)

func draw_chart(canvas: CanvasItem, rect: Rect2, prim: Dictionary, hovered: bool, at: float) -> void:
	var values: Array = prim["values"]
	var days: Array = prim["days"]
	var low: float = minf(0.0, float(values.min()))
	var high: float = maxf(float(values.max()), low + 1.0)
	var first: float = float(days[0])
	var span: float = maxf(1.0, float(days[-1]) - first)
	var place: Callable = func(index: int) -> Vector2:
		return Vector2(rect.position.x + rect.size.x * (float(days[index]) - first) / span, rect.end.y - rect.size.y * (float(values[index]) - low) / (high - low))
	# Nothing, and the most it has been.
	var floor_y: float = rect.end.y - rect.size.y * (0.0 - low) / (high - low)
	canvas.draw_line(Vector2(rect.position.x, floor_y), Vector2(rect.end.x, floor_y), COLOR_CARD_BORDER, 1.0)
	canvas.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color(COLOR_CARD_BORDER, 0.5), 1.0)
	var points: PackedVector2Array = []
	for index: int in range(values.size()):
		points.append(place.call(index))
	canvas.draw_polyline(points, COLOR_CHART, 2.0, true)
	var foot: float = rect.end.y + SMALL_LINE - 2.0
	if not hovered:
		canvas.draw_circle(points[-1], 3.5, COLOR_CHART)
		canvas.draw_string(font, Vector2(rect.position.x, foot), "Year %d" % year_of(days[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, COLOR_MUTED)
		canvas.draw_string(font, Vector2(rect.position.x, foot), "most %s" % (str(prim["format"]) % float(values.max())), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, SMALL_SIZE, COLOR_MUTED)
		canvas.draw_string(font, Vector2(rect.position.x, foot), "now", HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x, SMALL_SIZE, COLOR_MUTED)
		return
	var nearest: int = 0
	for index: int in range(points.size()):
		if absf(points[index].x - at) < absf(points[nearest].x - at):
			nearest = index
	canvas.draw_line(Vector2(points[nearest].x, rect.position.y), Vector2(points[nearest].x, rect.end.y), COLOR_MUTED, 1.0)
	canvas.draw_circle(points[nearest], 4.0, COLOR_TITLE)
	var said: String = "Year %d, %s: %s" % [year_of(days[nearest]), ["spring", "summer", "autumn", "winter"][clampi(posmod(int(days[nearest]) - 1, Calendar.DAYS_PER_YEAR) * 4 / Calendar.DAYS_PER_YEAR, 0, 3)], str(prim["format"]) % float(values[nearest])]
	canvas.draw_string(font, Vector2(rect.position.x, foot), said, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, SMALL_SIZE, COLOR_TITLE)

static func year_of(day: Variant) -> int:
	return maxi(0, int(day) - 1) / Calendar.DAYS_PER_YEAR + 1

func draw_button(canvas: CanvasItem, rect: Rect2, prim: Dictionary, hovered: bool) -> void:
	var enabled: bool = prim.get("enabled", true)
	var active: bool = prim.get("active", false)
	var primary: bool = prim.get("primary", false) and enabled
	var background: Color = UiKit.GREEN if primary else COLOR_BUTTON_ACTIVE if active else COLOR_BUTTON
	if hovered and enabled:
		background = background.lightened(0.10) if primary else COLOR_BUTTON_HOVER if not active else background.darkened(0.05)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			background = background.darkened(0.15)
	canvas.draw_rect(rect, background)
	canvas.draw_rect(rect, UiKit.BRASS if primary or (hovered and enabled) else COLOR_BUTTON_BORDER if enabled else COLOR_CARD_BORDER, false, 1.0)
	var text_x: float = rect.position.x + 8.0
	if prim.get("toggle", false):
		# A box that is ticked while the toggle is on: the state reads without colour.
		var box: Rect2 = Rect2(rect.position + Vector2(8.0, (rect.size.y - 12.0) * 0.5), Vector2(12.0, 12.0))
		canvas.draw_rect(box, COLOR_TEXT if enabled else COLOR_MUTED, false, 1.0)
		if active:
			canvas.draw_rect(box.grow(-3.0), TONE_COLORS[TONE_GOOD])
		text_x += 18.0
	var color: Color = UiKit.CREAM if primary else COLOR_TEXT if enabled else Color(COLOR_MUTED, 0.7)
	var label: PackedStringArray = prim.get("label", PackedStringArray([prim["text"]]))
	var detail: PackedStringArray = prim.get("detail", PackedStringArray())
	var tall: float = label.size() * BUTTON_LINE + detail.size() * SMALL_LINE
	var text_y: float = rect.position.y + (rect.size.y - tall) * 0.5 + 13.0
	for line: String in label:
		canvas.draw_string(font, Vector2(text_x, text_y), line, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - text_x - 6.0, BODY_SIZE - 1, color)
		text_y += BUTTON_LINE
	for line: String in detail:
		canvas.draw_string(font, Vector2(text_x, text_y - 1.0), line, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - text_x - 6.0, SMALL_SIZE, COLOR_MUTED if not primary else UiKit.CREAM_SOFT)
		text_y += SMALL_LINE

# Each tone has its own shape: a dot for good, a triangle for caution, a diamond for alert, a ring
# for information, a dash for neutral.
static func draw_glyph(canvas: CanvasItem, tone: String, center: Vector2) -> void:
	var color: Color = tone_color(tone)
	match tone:
		TONE_GOOD:
			canvas.draw_circle(center, 4.5, color)
		TONE_CAUTION:
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -5.5), center + Vector2(5.5, 4.5), center + Vector2(-5.5, 4.5)]), color)
		TONE_ALERT:
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -6.0), center + Vector2(6.0, 0.0), center + Vector2(0.0, 6.0), center + Vector2(-6.0, 0.0)]), color)
		TONE_INFO:
			canvas.draw_arc(center, 4.5, 0.0, TAU, 16, color, 1.6)
		_:
			canvas.draw_line(center + Vector2(-4.0, 0.0), center + Vector2(4.0, 0.0), color, 2.0)

static func draw_chevron(canvas: CanvasItem, center: Vector2, open: bool, color: Color) -> void:
	if open:
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-4.5, -2.5), center + Vector2(4.5, -2.5), center + Vector2(0.0, 3.5)]), color)
	else:
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-2.5, -4.5), center + Vector2(3.5, 0.0), center + Vector2(-2.5, 4.5)]), color)

# The action of the last hit under `point` (in layout coordinates), or {}.
# The words on the button under a point, "" where there is none.
static func get_pressed_text(prims: Array, point: Vector2) -> String:
	for index in range(prims.size() - 1, -1, -1):
		if str(prims[index]["p"]) == "hit" and (prims[index]["rect"] as Rect2).has_point(point):
			return str(prims[index].get("text", "")) if prims[index].get("enabled", true) else ""
	return ""

static func hit_test(prims: Array, point: Vector2) -> Dictionary:
	for index in range(prims.size() - 1, -1, -1):
		var prim: Dictionary = prims[index]
		if str(prim["p"]) != "hit" or not (prim["rect"] as Rect2).has_point(point):
			continue
		if not prim.get("enabled", true):
			return {"action": ""}
		return prim["action"]
	return {}
