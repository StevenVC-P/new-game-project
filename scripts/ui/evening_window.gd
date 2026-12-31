class_name EveningWindow
extends RefCounted

# The evening before (FirstEvening holds what is said): four short scenes over the town, played by the families who will
# live there. It opens by itself before a player's first town and from the menu whenever they like, can be left at any
# moment, and never touches the town. Like the charter's sheet it only draws and says what was clicked; main.gd gives the
# click back to act().

const WIDTH: float = 1160.0
const TALL: float = 624.0
const HEAD: float = 54.0
const FOOT: float = 58.0
const PADDING: float = 26.0
const GAP: float = 10.0
const FACE_ROW: Vector2 = Vector2(150.0, 222.0)

var open_state: bool = false
var scene: int = 0
# What the player has tried, by scene: the job in hand, who was sent and to what, what was put first, and how the wood
# was come by.
var work: String = Building.BUILDING_FARM
var sent: Dictionary = {}
var last_sent: int = -1
var priority: String = ""
var how: String = ""
var tried: Dictionary = {}
var rect: Rect2 = Rect2()
var action_options: Array[Dictionary] = []
var pointer: Vector2 = Vector2.INF

func open() -> void:
	open_state = true
	scene = 0
	work = Building.BUILDING_FARM
	sent = {}
	last_sent = -1
	priority = ""
	how = ""
	tried = {}

func close() -> void:
	open_state = false
	action_options.clear()

func is_open() -> bool:
	return open_state

func get_scene() -> String:
	return FirstEvening.SCENES[scene]

func get_action_at(at: Vector2) -> Dictionary:
	for option: Dictionary in action_options:
		if (option["rect"] as Rect2).has_point(at):
			return option
	return {}

func act(option: Dictionary) -> void:
	match str(option.get("do", "")):
		"next":
			if scene == FirstEvening.SCENES.size() - 1:
				close()
			else:
				scene += 1
		"back":
			scene = maxi(0, scene - 1)
		"close":
			close()
		"work":
			work = str(option["work"])
		"send":
			last_sent = int(option["household"])
			sent[last_sent] = work
		"priority":
			priority = str(option["priority"])
		"how":
			how = str(option["how"])
			tried[how] = true

# True when the key was meant for the evening. It takes them all: the clock must not start behind it.
func handle_key(event: InputEventKey) -> bool:
	if not open_state:
		return false
	if event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				close()
			KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT:
				act({"do": "next"})
			KEY_LEFT:
				act({"do": "back"})
	return true

# --- Drawing ------------------------------------------------------------------------------------------

func draw(canvas: CanvasItem, area: Rect2, city: City, mouse: Vector2) -> void:
	action_options.clear()
	if not open_state or not FirstEvening.is_ready(city):
		return
	pointer = mouse
	canvas.draw_rect(area, Color(0.03, 0.05, 0.08, 0.62))
	var size: Vector2 = Vector2(minf(WIDTH, area.size.x - 24.0), minf(TALL, area.size.y - 12.0))
	rect = Rect2((area.position + (area.size - size) * 0.5).floor(), size)
	UiKit.draw_panel(canvas, rect)
	var band: Rect2 = Rect2(rect.position + Vector2(3.0, 3.0), Vector2(rect.size.x - 6.0, HEAD - 6.0))
	UiKit.draw_band(canvas, band)
	UiKit.draw_icon(canvas, "candle", Rect2(band.position + Vector2(16.0, 4.0), Vector2(40.0, 40.0)), UiKit.BRASS_LIGHT)
	canvas.draw_string(UiKit.title_font(), Vector2(band.position.x + 68.0, band.position.y + 33.0), "The evening before", HORIZONTAL_ALIGNMENT_LEFT, 520.0, 24, UiKit.CREAM)
	for index: int in range(FirstEvening.SCENES.size()):
		var at: Vector2 = Vector2(band.end.x - 24.0 - (FirstEvening.SCENES.size() - 1 - index) * 24.0, band.get_center().y)
		if index <= scene:
			canvas.draw_circle(at, 6.0, UiKit.BRASS_LIGHT)
		else:
			canvas.draw_arc(at, 5.5, 0.0, TAU, 24, UiKit.CREAM_SOFT, 1.5, true)
	var x: float = rect.position.x + PADDING
	var width: float = rect.size.x - PADDING * 2.0
	var y: float = rect.position.y + HEAD + 8.0
	var bottom: float = rect.end.y - FOOT
	var name: String = get_scene()
	var picture: float = 190.0
	UiKit.draw_vignette(canvas, "hamlet" if name == "yours" else "camp", Rect2(rect.end.x - PADDING - picture, y, picture, 88.0), Color(UiKit.INK, 0.75))
	y = UiKit.write(canvas, UiKit.title_font(), FirstEvening.TITLES[name], x, y, width - picture - 20.0, 25, UiKit.INK, 34.0)
	UiKit.write(canvas, UiKit.story_font(), FirstEvening.get_intro(city, name), x, y, width - picture - 20.0, 17, UiKit.INK, 23.0)
	y = rect.position.y + HEAD + 8.0 + 34.0 + 23.0 * 3.0 + 4.0
	var body: Rect2 = Rect2(x, y, width, bottom - y - 4.0)
	match name:
		"send": draw_sending(canvas, city, body)
		"lead": draw_leading(canvas, city, body)
		"winter": draw_winter(canvas, city, body)
		_: draw_yours(canvas, city, body)
	UiKit.draw_rule(canvas, x, bottom, width)
	var foot: float = bottom + 9.0
	var last: bool = scene == FirstEvening.SCENES.size() - 1
	if not last:
		button(canvas, "Skip to the morning  (Esc)", Rect2(x, foot, 250.0, 38.0), {"do": "close"}, UiKit.QUIET)
	if scene > 0:
		button(canvas, "Back", Rect2(rect.end.x - PADDING - 260.0 - 120.0, foot, 110.0, 38.0), {"do": "back"}, UiKit.CHOICE, {"centred": true})
	button(canvas, "Let the morning come" if last else "Go on", Rect2(rect.end.x - PADDING - 260.0, foot, 260.0, 38.0), {"do": "next"}, UiKit.PRIMARY if has_tried() else UiKit.CHOICE, {"size": 17, "centred": true})

# The way on is lit once the scene has been played with; it is never shut.
func has_tried() -> bool:
	match get_scene():
		"send": return last_sent >= 0
		"lead": return priority != ""
		"winter": return how != ""
	return true

func draw_sending(canvas: CanvasItem, city: City, body: Rect2) -> void:
	var y: float = draw_choices(canvas, body, FirstEvening.WORKS, work, "work")
	var last: Household = city.get_household_by_id(last_sent) if last_sent >= 0 else null
	y = draw_faces(canvas, city, body, y, func(household: Household) -> Dictionary:
		if not sent.has(household.id):
			return {"label": "Send", "text": "", "tone": FirstEvening.PLAIN}
		return FirstEvening.answer_sending(household, str(sent[household.id])).merged({"text": ""}, true), true)
	var said: Dictionary = FirstEvening.answer_sending(last, str(sent[last_sent])) if last != null else {}
	draw_answer(canvas, Rect2(body.position.x, y, body.size.x, body.end.y - y), "\"%s\"" % said["text"] if last != null else "", (FirstEvening.AFTER_SENDING_BUILT if WhoPlans.is_built(city) else FirstEvening.AFTER_SENDING_PLANNED if WhoPlans.is_planned(city) else FirstEvening.AFTER_SENDING) if last != null else "Six founding families. Click one to send them." if city.households.size() == FirstEvening.MOST_FACES else "Click a family to send them.", last, city)

func draw_leading(canvas: CanvasItem, city: City, body: Rect2) -> void:
	var y: float = draw_choices(canvas, body, FirstEvening.LEADS, priority, "priority")
	y = draw_faces(canvas, city, body, y, func(household: Household) -> Dictionary: return FirstEvening.get_view(city, household, priority) if priority != "" else {"label": "", "text": "", "tone": FirstEvening.PLAIN})
	draw_answer(canvas, Rect2(body.position.x, y, body.size.x, body.end.y - y), "", FirstEvening.describe_views(city, priority) if priority != "" else "What should come first? Nothing is settled tonight.")

func draw_winter(canvas: CanvasItem, city: City, body: Rect2) -> void:
	var y: float = draw_choices(canvas, body, FirstEvening.HOWS, how, "how")
	y = draw_faces(canvas, city, body, y, func(household: Household) -> Dictionary: return FirstEvening.get_outcome(city, household, how) if how != "" else {"label": "%d logs" % FirstEvening.HEAP, "text": "", "tone": FirstEvening.PLAIN})
	draw_answer(canvas, Rect2(body.position.x, y, body.size.x, body.end.y - y), "", (FirstEvening.describe_outcome(city, how) + (" " + FirstEvening.ALL_TRIED if tried.size() == FirstEvening.HOWS.size() else "")) if how != "" else "It is only a supposition. Try all three.")

func draw_yours(canvas: CanvasItem, city: City, body: Rect2) -> void:
	var side: float = 300.0
	var list: float = body.size.x - side - 24.0
	var row: float = minf(80.0, (body.size.y + GAP) / FirstEvening.get_yours(city).size())
	var y: float = body.position.y
	for line: Dictionary in FirstEvening.get_yours(city):
		var card: Rect2 = Rect2(body.position.x, y, list, row - 7.0)
		canvas.draw_rect(card, UiKit.PAPER_LIGHT)
		canvas.draw_rect(card, UiKit.RULE, false, 1.0)
		var icon: float = minf(card.size.y - 10.0, 46.0)
		UiKit.draw_icon(canvas, line["icon"], Rect2(card.position + Vector2(10.0, (card.size.y - icon) * 0.5), Vector2(icon, icon)), UiKit.GREEN)
		var x: float = card.position.x + icon + 24.0
		var room: float = card.end.x - x - 12.0
		var top: float = card.get_center().y - 27.0
		canvas.draw_string(UiKit.title_font(), Vector2(x, top + 17.0), line["title"], HORIZONTAL_ALIGNMENT_LEFT, room - 110.0, 16, UiKit.INK)
		canvas.draw_string(UiKit.title_font(), Vector2(card.end.x - 122.0, top + 17.0), line["page"], HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 14, UiKit.BRASS.darkened(0.25))
		UiKit.write(canvas, UiKit.body_font(), line["text"], x, top + 24.0, room, 14, UiKit.INK_SOFT, 18.0)
		y += row
	var sheet: Rect2 = Rect2(body.end.x - side, body.position.y, side, y - body.position.y - 7.0)
	UiKit.draw_paper(canvas, sheet, UiKit.PAPER_DEEP)
	canvas.draw_rect(sheet, UiKit.BRASS, false, 1.5)
	var at: float = UiKit.write(canvas, UiKit.title_font(), "What they do without you", sheet.position.x + 18.0, sheet.position.y + 12.0, side - 36.0, 18, UiKit.INK, 26.0) + 6.0
	for thing: String in FirstEvening.THEIRS:
		canvas.draw_circle(Vector2(sheet.position.x + 24.0, at + 13.0), 3.0, UiKit.BRASS)
		at = UiKit.write(canvas, UiKit.story_font(), UiKit.capital(thing) + ".", sheet.position.x + 38.0, at, side - 56.0, 17, UiKit.INK, 23.0) + 9.0
	UiKit.write(canvas, UiKit.body_font(), "Your pages open one at a time, as the town grows into them. You will find this evening again in the menu.", sheet.position.x + 18.0, sheet.end.y - 64.0, side - 36.0, 13, UiKit.INK_SOFT, 17.0)

# A row of things to try; returns the y under it.
func draw_choices(canvas: CanvasItem, body: Rect2, choices: Dictionary, chosen: String, what: String) -> float:
	var wide: float = minf(250.0, (body.size.x - GAP * (choices.size() - 1)) / choices.size())
	var x: float = body.position.x
	for id: String in choices:
		button(canvas, choices[id]["text"], Rect2(x, body.position.y, wide, 40.0), {"do": what, what: id}, UiKit.CHOICE, {"icon": choices[id]["icon"], "chosen": id == chosen})
		x += wide + GAP
	return body.position.y + 40.0 + GAP

# The founders side by side, each with what `tell` says of them; returns the y under them. `clicks`: each can be sent.
func draw_faces(canvas: CanvasItem, city: City, body: Rect2, y: float, tell: Callable, clicks: bool = false) -> float:
	var faces: Array[Household] = FirstEvening.get_faces(city)
	var tall: float = clampf(body.end.y - y - 96.0, FACE_ROW.x, FACE_ROW.y)
	var wide: float = minf(210.0, (body.size.x - GAP * (faces.size() - 1)) / faces.size())
	var x: float = body.position.x
	for household: Household in faces:
		var card: Rect2 = Rect2(x, y, wide, tall)
		var hovered: bool = clicks and card.has_point(pointer)
		var latest: bool = clicks and household.id == last_sent
		var shown: Dictionary = tell.call(household)
		canvas.draw_rect(card, UiKit.PAPER_DEEP if hovered else UiKit.PAPER_LIGHT)
		canvas.draw_rect(card, UiKit.GREEN if latest else UiKit.BRASS if hovered else UiKit.RULE, false, 2.0 if latest else 1.0)
		var face: float = tall - 88.0
		UiKit.draw_face(canvas, FamilyFaces.get_town_face(city, household), Rect2(card.get_center().x - face * 0.4, y + 6.0, face * 0.8, face))
		var name: String = FamilyNames.get_full(city, household)
		var at: float = y + face + 8.0
		canvas.draw_string(UiKit.title_font(), Vector2(x + 6.0, at + 14.0), name, HORIZONTAL_ALIGNMENT_CENTER, wide - 12.0, UiKit.fit_size(UiKit.title_font(), name, wide - 12.0, 14), UiKit.INK)
		at += 19.0
		var ink: Color = {FirstEvening.GOOD: VisualStyle.COLOR_POSITIVE, FirstEvening.POOR: VisualStyle.COLOR_WARNING}.get(shown["tone"], UiKit.INK_SOFT)
		canvas.draw_string(UiKit.title_font(), Vector2(x + 6.0, at + 13.0), shown["label"], HORIZONTAL_ALIGNMENT_CENTER, wide - 12.0, UiKit.fit_size(UiKit.title_font(), shown["label"], wide - 12.0, 15), ink)
		UiKit.write(canvas, UiKit.body_font(), shown["text"], x + 6.0, at + 18.0, wide - 12.0, 13, UiKit.INK_SOFT, 15.0, HORIZONTAL_ALIGNMENT_CENTER)
		if clicks:
			action_options.append({"action": "evening", "do": "send", "household": household.id, "rect": card, "text": name})
		x += wide + GAP
	return y + tall + GAP

# What came of it: somebody's own words, if any, and what it means for the player.
func draw_answer(canvas: CanvasItem, sheet: Rect2, said: String, meaning: String, speaker: Household = null, city: City = null) -> void:
	canvas.draw_rect(sheet, UiKit.GREEN_SOFT if has_tried() else UiKit.PAPER_DEEP)
	canvas.draw_rect(Rect2(sheet.position, Vector2(4.0, sheet.size.y)), UiKit.GREEN)
	var x: float = sheet.position.x + 18.0
	var width: float = sheet.size.x - 34.0
	var y: float = sheet.position.y + 6.0
	if said != "":
		var words: String = "%s: %s" % [FamilyNames.get_head(city, speaker), said]
		canvas.draw_string(UiKit.story_font(), Vector2(x, y + 19.0), words, HORIZONTAL_ALIGNMENT_LEFT, width, UiKit.fit_size(UiKit.story_font(), words, width, 18, 13), UiKit.INK)
		y += 28.0
	UiKit.write(canvas, UiKit.body_font(), meaning, x, y, width, 16 if said == "" else 15, UiKit.INK, 21.0)

func button(canvas: CanvasItem, label: String, button_rect: Rect2, action: Dictionary, kind: String, options: Dictionary = {}) -> void:
	action_options.push_front(action.merged({"action": "evening", "rect": button_rect, "text": label}))
	UiKit.draw_button(canvas, button_rect, label, kind, options.merged({"mouse": pointer}))
