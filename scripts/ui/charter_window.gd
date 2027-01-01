class_name CharterWindow
extends RefCounted

# The founding charter, given a sheet of its own (owner's playtest, 2026-12-28: it was a list of tick boxes in the side
# panel). The families' spokespeople put their promises to the leader; the leader takes two or three, reads them over
# together, and seals them. Opened again in the year, the same sheet says how each promise stands.
#
# TownCharter holds the rules: what is offered, who holds to it, how it is judged, what follows. This only shows them,
# and a click returns the action main.gd carries out. The window keeps only whether it is open.

const WIDTH: float = 1220.0
const HEAD: float = 62.0
const FOOT: float = 64.0
const PADDING: float = 28.0
const REVIEW: float = 390.0
const SEAL_RED: Color = Color(0.560, 0.130, 0.095)

var open_state: bool = false
var rect: Rect2 = Rect2()
var action_options: Array[Dictionary] = []
var pointer: Vector2 = Vector2.INF

func open() -> void:
	open_state = true

func close() -> void:
	open_state = false
	action_options.clear()

func is_open() -> bool:
	return open_state

func get_action_at(at: Vector2) -> Dictionary:
	for option: Dictionary in action_options:
		if (option["rect"] as Rect2).has_point(at):
			return option
	return {}

# Who speaks for an aim: whoever holds to it most; the first of them on a tie. Null where nobody does.
static func get_voice(city: City, id: String) -> Household:
	var voice: Household = null
	for household: Household in city.households:
		if TownCharter.get_feeling(household, id) > (TownCharter.get_feeling(voice, id) if voice != null else 0.0):
			voice = household
	return voice

# A spokesperson each: whoever holds to it most among those who have not spoken yet, while there are any.
static func get_voices(city: City, ids: Array) -> Dictionary:
	var voices: Dictionary = {}
	var spoken: Dictionary = {}
	for id: String in ids:
		var best: Household = null
		for household: Household in city.households:
			var feeling: float = TownCharter.get_feeling(household, id)
			if feeling > 0.0 and not spoken.has(household.id) and (best == null or feeling > TownCharter.get_feeling(best, id)):
				best = household
		voices[id] = best if best != null else get_voice(city, id)
		if voices[id] != null:
			spoken[(voices[id] as Household).id] = true
	return voices

static func get_names(city: City, id: String, against: bool, most: int = 3, short: bool = false) -> String:
	var names: Array[String] = []
	for household: Household in city.households:
		var feeling: float = TownCharter.get_feeling(household, id)
		if (feeling < 0.0) if against else (feeling > 0.0):
			names.append("the %ss" % FamilyNames.get_lineage(city, household) if short else FamilyNames.get_full(city, household))
	var shown: String = ", ".join(names.slice(0, most))
	return shown if names.size() <= most else "%s and %d more" % [shown, names.size() - most]

func draw(canvas: CanvasItem, area: Rect2, city: City, mouse: Vector2) -> void:
	action_options.clear()
	if not open_state or city == null or not TownCharter.is_on(city):
		return
	pointer = mouse
	canvas.draw_rect(area, Color(0.0, 0.0, 0.0, 0.45))
	var sworn: bool = TownCharter.is_sworn(city)
	var ids: Array = TownCharter.get_aims(city).map(func(aim: Dictionary) -> String: return str(aim["id"])) if sworn else TownCharter.get_offers(city)
	var width: float = minf(WIDTH, area.size.x - 32.0)
	var card: float = clampf((area.size.y - 12.0 - HEAD - FOOT - 62.0) / maxi(1, ids.size()), 74.0, 108.0 if not sworn else 128.0)
	var tall: float = maxf(HEAD + 62.0 + ids.size() * card + FOOT, minf(area.size.y - 12.0, 690.0))
	rect = Rect2(area.position + ((area.size - Vector2(width, tall)) * 0.5).floor(), Vector2(width, tall))
	rect.position.y = maxf(rect.position.y, area.position.y + 6.0)
	UiKit.draw_panel(canvas, rect)
	var band: Rect2 = Rect2(rect.position + Vector2(3.0, 3.0), Vector2(rect.size.x - 6.0, HEAD - 6.0))
	UiKit.draw_band(canvas, band)
	UiKit.draw_icon(canvas, "scroll", Rect2(band.position + Vector2(20.0, 3.0), Vector2(50.0, 50.0)), UiKit.BRASS_LIGHT)
	canvas.draw_string(UiKit.title_font(), Vector2(band.position.x + 88.0, band.position.y + 38.0), "The charter of %s" % city.name, HORIZONTAL_ALIGNMENT_LEFT, 640.0, 28, UiKit.CREAM)
	var by: String = "Sworn. Each year's end the families judge it." if sworn else "Choose two or three before summer, %s" % SidebarFirstYear.in_days(EconomyBalance.CHARTER_WAIT_DAYS - city.construction.day)
	canvas.draw_string(UiKit.title_font(), Vector2(band.end.x - 480.0, band.position.y + 35.0), by, HORIZONTAL_ALIGNMENT_RIGHT, 456.0, 16, UiKit.BRASS_LIGHT)
	var x: float = rect.position.x + PADDING
	var y: float = rect.position.y + HEAD + 12.0
	var list: float = width - PADDING * 2.0 - REVIEW - 26.0
	var intro: String = "\"This is what we swore to. Hold us to it, and yourself.\"" if sworn else "\"We left our homes to make this one. Say what it is for, and we will hold you to it.\""
	UiKit.write(canvas, UiKit.story_font(), intro, x, y + 4.0, list, 18, UiKit.INK, 24.0)
	y += 46.0
	var voices: Dictionary = get_voices(city, ids)
	for id: String in ids:
		draw_promise(canvas, city, id, voices[id], Rect2(x, y, list, card - 7.0), sworn)
		y += card
	draw_review(canvas, city, ids, Rect2(x + list + 26.0, rect.position.y + HEAD + 12.0, REVIEW, rect.end.y - 18.0 - rect.position.y - HEAD - 12.0), sworn)
	button(canvas, "Back to the town  (Esc)" if not sworn else "Close  (Esc)", Rect2(x, rect.end.y - FOOT + 12.0, 220.0, 40.0), {"action": "close_charter"}, UiKit.QUIET)

# One promise: who asks for it, the vow, how it is judged, who holds to it and who would rather not.
func draw_promise(canvas: CanvasItem, city: City, id: String, voice: Household, card: Rect2, sworn: bool) -> void:
	var chosen: bool = not TownCharter.get_aim(city, id).is_empty()
	var full: bool = TownCharter.get_aims(city).size() >= EconomyBalance.CHARTER_MOST_AT_FIRST
	var aim: Dictionary = TownCharter.AIMS[id]
	var open: bool = not sworn and (chosen or not full)
	var hovered: bool = open and card.has_point(pointer)
	canvas.draw_rect(card, UiKit.GREEN_SOFT if chosen and not sworn else UiKit.PAPER_LIGHT if not hovered else UiKit.PAPER_DEEP)
	canvas.draw_rect(card, UiKit.GREEN if chosen and not sworn else UiKit.BRASS if hovered else UiKit.RULE, false, 2.0 if chosen and not sworn else 1.0)
	if not sworn:
		action_options.append({"action": "charter" if open else "", "do": "choose", "aim": id, "rect": card})
	var tall: float = card.size.y - 12.0
	if voice != null:
		UiKit.draw_face(canvas, FamilyFaces.get_town_face(city, voice), Rect2(card.position + Vector2(6.0, 6.0), Vector2(tall * 0.8, tall)))
	var x: float = card.position.x + tall * 0.8 + 20.0
	var right: float = card.end.x - (56.0 if not sworn else 126.0)
	var room: float = right - x
	var words: String = "\"%s\"" % aim["words"]
	canvas.draw_string(UiKit.story_font(), Vector2(x, card.position.y + 24.0), words, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fit_size(UiKit.story_font(), words, room, 20, 13), UiKit.INK if open or sworn or chosen else UiKit.INK_SOFT)
	var own: bool = id == str(TownCharter.OF_COMPANY.get(str(city.founding_company.get("kind", "")), ""))
	var asks: String = "%s speaks for it%s" % [FamilyNames.get_full(city, voice), ". It is why they left home." if own else "."] if voice != null else "Nobody speaks for it."
	var y: float = card.position.y + 30.0
	y = UiKit.write(canvas, UiKit.body_font(), "At the year's end: %s" % aim["means"], x, y, room, 13, UiKit.INK, 17.0)
	if sworn:
		var line: Dictionary = TownCharter.get_aim(city, id)
		var now: Dictionary = TownCharter.read(city, id)
		y = UiKit.write(canvas, UiKit.body_font(), "So far this year: %s." % now["now"], x, y, room, 13, UiKit.INK, 17.0)
		var state: String = TownCharter.get_state(city, id)
		var soon: bool = state == TownCharter.WAITING
		canvas.draw_string(UiKit.title_font(), Vector2(right + 6.0, card.position.y + 24.0), state.capitalize() if not soon else "In spring", HORIZONTAL_ALIGNMENT_LEFT, 116.0, 16, VisualStyle.COLOR_POSITIVE if bool(now["kept"]) else UiKit.INK_SOFT if soon else VisualStyle.COLOR_WARNING)
		var past: String = "kept %d running" % int(line["kept"]) if int(line["kept"]) > 0 else "broken %d running" % int(line["broken"]) if int(line["broken"]) > 0 else "first year"
		canvas.draw_string(UiKit.body_font(), Vector2(right + 6.0, card.position.y + 42.0), past, HORIZONTAL_ALIGNMENT_LEFT, 116.0, 13, UiKit.INK_SOFT)
	# A mark for each family: full for it, hollow for those who don't mind, crossed against.
	var mark_x: float = x + 5.0
	var fors: int = 0
	var against: int = 0
	for household: Household in city.households.slice(0, 12):
		var feeling: float = TownCharter.get_feeling(household, id)
		var at: Vector2 = Vector2(mark_x, y + 9.0)
		if feeling > 0.0:
			canvas.draw_circle(at, 5.0, UiKit.GREEN)
			fors += 1
		elif feeling < 0.0:
			canvas.draw_line(at - Vector2(4.0, 4.0), at + Vector2(4.0, 4.0), VisualStyle.COLOR_WARNING, 2.0, true)
			canvas.draw_line(at + Vector2(-4.0, 4.0), at + Vector2(4.0, -4.0), VisualStyle.COLOR_WARNING, 2.0, true)
			against += 1
		else:
			canvas.draw_arc(at, 4.5, 0.0, TAU, 20, UiKit.INK_SOFT, 1.0, true)
		mark_x += 15.0
	var who: String = TownCharter.describe_support(city, id) + "." + (" Against: %s." % get_names(city, id, true, 2) if against > 0 else "")
	# Two lines at most: the full names, else the houses' names, else how many.
	var beside: float = right - mark_x - 4.0
	for shorter: String in ([" Against: %s." % get_names(city, id, true, 2, true), ""] if against > 0 else []):
		if UiKit.height_of(UiKit.body_font(), who, beside, 13, 16.0) <= 32.0:
			break
		who = TownCharter.describe_support(city, id) + "." + shorter
	y = UiKit.write(canvas, UiKit.body_font(), who, mark_x + 4.0, y, beside, 13, UiKit.INK_SOFT, 16.0)
	if y + 18.0 <= card.end.y:
		canvas.draw_string(UiKit.body_font(), Vector2(x, y + 13.0), asks, HORIZONTAL_ALIGNMENT_LEFT, room, 13, UiKit.INK_SOFT)
	if not sworn:
		var box: Rect2 = Rect2(card.end.x - 42.0, card.get_center().y - 14.0, 28.0, 28.0)
		canvas.draw_rect(box, UiKit.GREEN if chosen else UiKit.PAPER)
		canvas.draw_rect(box, UiKit.BRASS if open else UiKit.RULE, false, 2.0)
		if chosen:
			canvas.draw_polyline(PackedVector2Array([box.position + Vector2(6.0, 14.0), box.position + Vector2(12.0, 20.0), box.position + Vector2(22.0, 8.0)]), UiKit.BRASS_LIGHT, 3.0, true)

# The sheet itself: what has been chosen so far, read over together, and the seal.
func draw_review(canvas: CanvasItem, city: City, _ids: Array, sheet: Rect2, sworn: bool) -> void:
	UiKit.draw_paper(canvas, sheet, UiKit.PAPER_DEEP)
	canvas.draw_rect(sheet, UiKit.BRASS, false, 1.5)
	canvas.draw_rect(sheet.grow(-5.0), Color(UiKit.BRASS, 0.5), false, 1.0)
	var x: float = sheet.position.x + 24.0
	var width: float = sheet.size.x - 48.0
	var y: float = sheet.position.y + 12.0
	UiKit.draw_vignette(canvas, "camp" if not sworn else "hamlet", Rect2(x, y, width, 92.0), Color(UiKit.INK, 0.8))
	y += 98.0
	y = UiKit.write(canvas, UiKit.title_font(), "We, the founders, swear", x, y, width, 20, UiKit.INK, 28.0, HORIZONTAL_ALIGNMENT_CENTER) + 4.0
	var aims: Array = TownCharter.get_aims(city)
	for aim: Dictionary in aims:
		var id: String = str(aim["id"])
		y = UiKit.write(canvas, UiKit.story_font(), str(TownCharter.AIMS[id]["words"]), x, y, width, 17, UiKit.INK, 22.0, HORIZONTAL_ALIGNMENT_CENTER) + 6.0
	for _blank: int in range(EconomyBalance.CHARTER_LEAST - aims.size()):
		UiKit.draw_rule(canvas, x + 40.0, y + 18.0, width - 80.0)
		y += 28.0
	y += 4.0
	UiKit.draw_rule(canvas, x, y, width)
	y += 8.0
	var body: Font = UiKit.body_font()
	if sworn:
		var day: int = int(city.charter["sworn"])
		y = UiKit.write(canvas, body, "Sworn in year %d, on day %d." % [day / Calendar.DAYS_PER_YEAR + 1, day % Calendar.DAYS_PER_YEAR + 1], x, y, width, 13, UiKit.INK_SOFT, 17.0) + 6.0
	else:
		var uneasy: Array[String] = []
		for household: Household in city.households:
			if aims.any(func(aim: Dictionary) -> bool: return TownCharter.get_feeling(household, str(aim["id"])) < 0.0):
				uneasy.append(FamilyNames.get_full(city, household))
		if not aims.is_empty():
			y = UiKit.write(canvas, body, "Uneasy with it: %s." % ", ".join(uneasy) if not uneasy.is_empty() else "No family is against any of it.", x, y, width, 13, VisualStyle.COLOR_WARNING if not uneasy.is_empty() else VisualStyle.COLOR_POSITIVE, 17.0) + 6.0
	for part: Array in [
		["Kept", "Families trust you more, those who hold to it most. Kept %d years running, people elsewhere hear of it and come." % EconomyBalance.CHARTER_KNOWN_YEARS],
		["Broken", "They trust you less, and more is lost than keeping it would have won."],
		["Left unsaid", "By summer they swear on their own to what they hold dearest."] if not sworn else ["Broken %d years running" % EconomyBalance.CHARTER_DEAD_YEARS, "You may strike it out, or swear to it again and be held to it harder."],
	]:
		if y + 18.0 + UiKit.height_of(body, part[1], width, 13, 17.0) > sheet.end.y - (118.0 if sworn else 74.0):
			break
		y = UiKit.write(canvas, UiKit.title_font(), part[0], x, y, width, 14, UiKit.INK, 18.0)
		y = UiKit.write(canvas, body, part[1], x, y, width, 13, UiKit.INK_SOFT, 17.0) + 4.0
	if sworn:
		draw_seal(canvas, Vector2(sheet.get_center().x, sheet.end.y - 62.0), 42.0)
		return
	var ready: bool = aims.size() >= EconomyBalance.CHARTER_LEAST
	button(canvas, "Seal the charter" if ready else "Choose %d more" % (EconomyBalance.CHARTER_LEAST - aims.size()), Rect2(x, sheet.end.y - 62.0, width, 44.0), {"action": "charter", "do": "swear"}, UiKit.PRIMARY, {"enabled": ready, "size": 18})

# Red wax with the town's house pressed into it.
static func draw_seal(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	var edge: PackedVector2Array = []
	for step: int in range(48):
		var angle: float = TAU * step / 48.0
		edge.append(at + Vector2.from_angle(angle) * radius * (1.0 + 0.045 * sin(angle * 5.0) + 0.03 * sin(angle * 11.0 + 1.0)))
	canvas.draw_colored_polygon(edge, SEAL_RED)
	canvas.draw_arc(at, radius * 0.78, 0.0, TAU, 48, SEAL_RED.darkened(0.35), 2.0, true)
	canvas.draw_arc(at + Vector2(-1.0, -1.0), radius * 0.80, PI * 0.9, PI * 1.6, 24, SEAL_RED.lightened(0.35), 1.5, true)
	UiKit.draw_icon(canvas, "house", Rect2(at - Vector2(radius, radius) * 0.55, Vector2(radius, radius) * 1.1), SEAL_RED.darkened(0.55))

func button(canvas: CanvasItem, label: String, button_rect: Rect2, action: Dictionary, kind: String, options: Dictionary = {}) -> void:
	if options.get("enabled", true):
		action_options.push_front(action.merged({"rect": button_rect, "text": label}))
	UiKit.draw_button(canvas, button_rect, label, kind, options.merged({"mouse": pointer}))
