class_name BuildStrip
extends RefCounted

# The strip under the town map where the player plans the town (docs/BUILD_THE_TOWN.md): what can be staked, and over it
# one line at a time: what the tool in hand would do where the pointer is, who means to take the stake under it, or the
# family that asks where to build. main.gd draws it and hands on its clicks; the rules are FoundingStakes'.

const WIDTH: float = 900.0
const HEIGHT: float = 122.0
const HEAD: float = 66.0
const BUTTON_HEIGHT: float = 42.0
# Lines of words under the title, as many as fit over the buttons.
const ROWS: int = 3
# Where the families plan there is nothing to stake, only what they say.
const HEIGHT_LISTENING: float = 58.0
const PAD: float = 10.0
const GAP: float = 6.0
const ICONS: Dictionary = {"house": "house", "farm": "wheat", "woodcutter": "logs", "fisher": "fish", "hunter": "deer", "herder": "sheep", "toolmaker": "hammer", "storehouse": "sack", "well": "well", "meeting_hall": "meeting", "watch_post": "bell"}
const NAMES: Dictionary = {"house": "Home", "farm": "Field", "woodcutter": "Wood", "fisher": "Fish", "hunter": "Hunt", "herder": "Herd", "toolmaker": "Tools", "storehouse": "Store", "well": "Well", "meeting_hall": "Hall", "watch_post": "Watch"}
# A kind's button: as wide as this where there is room, and without its picture where there is much less.
const BUTTON: float = 104.0
const BUTTON_WITH_ICON: float = 78.0

# What the player holds, a kind of FoundingStakes.get_kinds; "" for nothing.
var kind: String = ""
var rect: Rect2 = Rect2()
var options: Array[Dictionary] = []
# What a family said to the stake just put for it, shown for a moment: {"title", "text", "until"}.
var note: Dictionary = {}
const NOTE_MSEC: int = 4000
# The words for a stake pointed at, worked out once while nothing changes.
var told: Dictionary = {}
var grounds: Dictionary = {}
# What the town lacks and what each kind costs (BuildAdvice), worked out once while nothing changes: {"key", "notes", "told", "most"}.
var advice: Dictionary = {}
# What was last said, and in which town: repeated while a day is being lived, when nothing on screen may look into the town.
var last_said: Dictionary = {}
var way_told: Dictionary = {}
var last_city: int = 0
# What the marks say, worked out once while nothing changes.
var marks_said: Dictionary = {}

func is_shown(city: City) -> bool:
	return city != null and city.is_player_city() and WhoPlans.is_planned(city) and not TownSteward.is_kept(city)

# Where the families plan (GroundMarks): one has marked its spot, and says why.
func is_listening(city: City) -> bool:
	return city != null and city.is_player_city() and not TownSteward.is_kept(city) and not GroundMarks.get_spoken(city).is_empty()

func get_height(city: City) -> float:
	return HEIGHT if is_shown(city) else HEIGHT_LISTENING

func put_down() -> void:
	kind = ""

func has_point(point: Vector2) -> bool:
	return rect.has_point(point)

# What the map lights while a kind is held (TownLenses): where the ground is good for it.
const LENSES: Dictionary = {"farm": TownLenses.SOIL, "woodcutter": TownLenses.WOODS, "hunter": TownLenses.WOODS, "fisher": TownLenses.WATER, "herder": TownLenses.PASTURE, "well": TownLenses.WATER}

func get_lens() -> String:
	return str(LENSES.get(kind, ""))

# The type the map shows under the pointer while something is held.
func get_preview_type() -> String:
	return "" if kind == "" else TownConstruction.PLOT if kind == FoundingStakes.HOME else FoundingStakes.get_built_type(kind)

# A click on the strip. True when it was the strip's.
func click(city: City, point: Vector2) -> bool:
	if not rect.has_point(point):
		return false
	for option: Dictionary in options:
		if (option["rect"] as Rect2).has_point(point):
			if option.has("kind"):
				kind = "" if kind == option["kind"] else str(option["kind"])
			elif str(option["do"]).begins_with("mark_"):
				GroundMarks.act(city, option)
				marks_said = {}
			else:
				FoundingStakes.act(city, option)
			break
	return true

# A click on the map. True when it staked or pulled something up.
func click_map(city: City, tile: Vector2i) -> bool:
	if FoundingStakes.pull_up(city, tile):
		note = {}
		return true
	if kind == "":
		return false
	var asked: Dictionary = get_ask(city)
	if not FoundingStakes.put(city, kind, tile):
		return false
	# The one it was put for says at once whether it will do, and the mark leaves the player's hand.
	if FoundingStakes.is_common(kind):
		kind = ""
	elif not asked.is_empty() and get_ask_kind(asked) == kind:
		var label: String = city.get_household_label(int(asked["household"]))
		var takes: bool = FoundingStakes.get_ask(city, int(asked["household"]), asked["home"]).is_empty()
		note = {"title": "%s takes it" % label if takes else "%s won't build there" % label, "text": "They begin as soon as they can." if takes else "It is %s. The stake stands for whoever will have it." % (str(asked["refused"]) if str(asked["refused"]) != "" else "no good to them"), "until": Time.get_ticks_msec() + NOTE_MSEC}
		if takes:
			kind = ""
	return true

func draw(canvas: CanvasItem, area: Rect2, city: City, tile: Vector2i, mouse: Vector2, is_at_rest: bool = true) -> void:
	options.clear()
	rect = Rect2()
	if not is_shown(city):
		kind = ""
		draw_listening(canvas, area, city, mouse, is_at_rest)
		return
	var kinds: Array[String] = FoundingStakes.get_kinds(city)
	var wide: float = minf(maxf(WIDTH, kinds.size() * (BUTTON + GAP) + PAD * 2.0), area.size.x - 24.0)
	rect = Rect2(roundf(area.position.x + (area.size.x - wide) * 0.5), area.end.y - HEIGHT - 10.0, wide, HEIGHT)
	UiKit.draw_panel(canvas, rect)
	if is_at_rest or last_said.is_empty() or last_city != city.get_instance_id():
		last_said = speak(city, tile if is_at_rest else FoundingStakes.NOWHERE)
		last_city = city.get_instance_id()
		if is_at_rest:
			keep_advice(city)
	var said: Dictionary = last_said
	draw_said(canvas, said, mouse)
	var each: float = minf(128.0, (wide - PAD * 2.0 - GAP * (kinds.size() - 1)) / kinds.size())
	for i: int in range(kinds.size()):
		var box: Rect2 = Rect2(rect.position.x + PAD + i * (each + GAP), rect.position.y + HEAD + 4.0, each, BUTTON_HEIGHT)
		options.append({"rect": box, "kind": kinds[i]})
		var note_here: Dictionary = advice.get("notes", {}).get(kinds[i], {})
		UiKit.draw_button(canvas, box, str(NAMES.get(kinds[i], BuildingTiers.get_display_name(kinds[i]))), UiKit.CHOICE, {"icon": ICONS.get(kinds[i], "") if each >= BUTTON_WITH_ICON else "", "chosen": kind == kinds[i], "size": 14, "tight": true, "mouse": mouse, "note": str(note_here.get("note", ""))})
		# Only what the town lacks most stands out: a new town lacks nearly everything, and six buttons marked say nothing.
		if kinds[i] == str(advice.get("most", {}).get("kind", "")) and kind != kinds[i]:
			canvas.draw_rect(box.grow(-1.0), VisualStyle.COLOR_WARNING, false, 2.0)

func draw_listening(canvas: CanvasItem, area: Rect2, city: City, mouse: Vector2, is_at_rest: bool) -> void:
	if is_at_rest and not is_listening(city):
		marks_said = {}
		return
	if is_at_rest:
		var mark: Dictionary = GroundMarks.get_spoken(city)
		var key: Array = [city.get_instance_id(), city.construction.day, mark["household"], mark["home"], mark["tile"], mark["helped"], TownLedger.get_community(city, "food")]
		if marks_said.get("key", []) != key:
			marks_said = {"key": key, "said": GroundMarks.speak(city, mark)}
	if marks_said.is_empty() or marks_said["key"][0] != city.get_instance_id():
		return
	var wide: float = minf(WIDTH, area.size.x - 24.0)
	rect = Rect2(roundf(area.position.x + (area.size.x - wide) * 0.5), area.end.y - HEIGHT_LISTENING - 10.0, wide, HEIGHT_LISTENING)
	UiKit.draw_panel(canvas, rect)
	draw_said(canvas, marks_said["said"], mouse)

func keep_advice(city: City) -> void:
	var key: Array = [city.get_instance_id(), city.construction.day, FoundingStakes.get_list(city, "stakes").size(), FoundingStakes.get_list(city, "asks").size(), city.construction.plots.size(), city.construction.get_open_plots().size(), city.construction.projects.size(), city.households.size(), TownCommissions.count_open(city)]
	if advice.get("key", []) == key:
		return
	advice = {"key": key, "notes": {}, "told": {}, "most": BuildAdvice.find_most_needed(city)}
	for each: String in FoundingStakes.get_kinds(city):
		advice["notes"][each] = BuildAdvice.read(city, each)

func tell_kind(city: City) -> String:
	if not advice["told"].has(kind):
		advice["told"][kind] = BuildAdvice.tell(city, kind)
	return advice["told"][kind]

# {"title", "text", "face" (a household), "buttons" [{"text", "do", ...}]}
func speak(city: City, tile: Vector2i) -> Dictionary:
	if Time.get_ticks_msec() < int(note.get("until", 0)):
		return note
	keep_advice(city)
	var stake: Dictionary = FoundingStakes.get_at(city, tile) if tile.x >= 0 else {}
	if not stake.is_empty():
		return {"title": "Staked for %s" % FoundingStakes.name_kind(stake["kind"]), "text": tell(city, stake) + " Click to pull it up."}
	if kind != "" and tile.x >= 0:
		var checked: Dictionary = FoundingStakes.check(city, kind, tile)
		var asked: Dictionary = get_ask(city)
		var whose: String = " %s is waiting for this." % city.get_household_label(int(asked["household"])) if not asked.is_empty() and get_ask_kind(asked) == kind else ""
		var ground: String = tell_ground(city, tile) if checked["is_valid"] == true else ""
		return {"title": "Stake a place for %s" % FoundingStakes.name_kind(kind), "text": ((ground if ground != "" else "Click to stake it here.") + whose + " " + tell_kind(city)) if checked["is_valid"] == true else str(checked["message"]) + ".", "bad": checked["is_valid"] != true}
	var ask: Dictionary = get_ask(city)
	if not ask.is_empty():
		return speak_for(city, ask)
	if kind != "":
		return {"title": "Stake a place for %s" % FoundingStakes.name_kind(kind), "text": tell_kind(city) + " Point at the ground; Esc puts it down."}
	# A path pointed at says who wore it.
	var way: Dictionary = tell_way(city, tile) if tile.x >= 0 else {}
	if not way.is_empty():
		return way
	if not FoundingStakes.has_begun(city):
		return {"title": "You plan this town. %s" % advice["most"]["title"], "text": "Pick what to stake, then click the ground. A stake costs nothing: a family that wants the place builds there. %s" % advice["most"]["text"]}
	return advice["most"]

func tell_way(city: City, tile: Vector2i) -> Dictionary:
	var key: Array = [city.get_instance_id(), city.construction.day, city.logistics.routes_version, tile]
	if way_told.get("key", []) != key:
		way_told = {"key": key, "said": WhoWalks.tell(city, tile)}
	return way_told["said"]

# The first to ask speaks first.
static func get_ask(city: City) -> Dictionary:
	var asks: Array = FoundingStakes.get_asking(city)
	return asks[0] if not asks.is_empty() else {}

static func get_ask_kind(ask: Dictionary) -> String:
	return str(ask["type"]) if ask.has("work") else FoundingStakes.HOME if ask["home"] else BuildingTiers.get_base_type(ask["type"])

func speak_for(city: City, ask: Dictionary) -> Dictionary:
	var label: String = city.get_household_label(int(ask["household"]))
	var days: int = maxi(1, FoundingStakes.get_days_left(city, ask))
	var waiting: int = FoundingStakes.get_asking(city).size()
	var text: String = ""
	if str(ask["refused"]) != "":
		text = "Your stake is %s. " % ask["refused"]
	if (ask["tile"] as Vector2i).x < 0:
		return {"title": "%s: where can we build %s?" % [label, FoundingStakes.name_type(ask)], "text": text + "They have found nowhere themselves. Stake a place for them.", "household": int(ask["household"]), "buttons": []}
	# One reason is enough here; the family's page has the rest.
	var why: String = str(ask["why"]).get_slice(" and ", 0).get_slice(", ", 0)
	text += "They like the lit spot%s. In %d day%s they build there." % [": " + why if why != "" else "", days, "" if days == 1 else "s"]
	var yes: Dictionary = {"text": "Here is fine", "do": "agree", "household": int(ask["household"]), "home": bool(ask["home"])}
	if ask.has("work"):
		yes["work"] = ask["work"]
	var buttons: Array = [yes, {"text": "Elsewhere…", "kind": get_ask_kind(ask)}]
	if waiting > 1:
		buttons.append({"text": "Fine for all %d" % waiting, "do": "agree_all"})
	return {"title": "%s: where shall we build %s?" % [label, FoundingStakes.name_type(ask)], "text": text, "household": int(ask["household"]), "buttons": buttons}

# What the ground under the pointer is worth to those who would live or work there (FoundingStakes.describe_ground). Each family's
# favourite spot is looked for once, and kept while the town stands as it does.
func tell_ground(city: City, tile: Vector2i) -> String:
	var key: Array = [city.get_instance_id(), city.construction.day, FoundingStakes.get_list(city, "stakes").size(), city.construction.plots.size(), city.construction.projects.size()]
	if grounds.get("key", []) != key:
		grounds = {"key": key, "favourites": {}, "said": {}}
	var at: Array = [kind, tile]
	if not grounds["said"].has(at):
		grounds["said"][at] = FoundingStakes.describe_ground(city, kind, tile, grounds["favourites"])
	return grounds["said"][at]

func tell(city: City, stake: Dictionary) -> String:
	var key: Array = [city.get_instance_id(), city.construction.day, stake["kind"], stake["tile"], FoundingStakes.get_list(city, "stakes").size(), city.construction.plots.size(), city.construction.projects.size()]
	if told.get("key", []) != key:
		told = {"key": key, "text": FoundingStakes.describe(city, stake)}
	return told["text"]

func draw_said(canvas: CanvasItem, said: Dictionary, mouse: Vector2) -> void:
	var x: float = rect.position.x + PAD + 2.0
	var end: float = rect.end.x - PAD
	var buttons: Array = said.get("buttons", [])
	for i: int in range(buttons.size() - 1, -1, -1):
		var wide: float = UiKit.width_of(UiKit.title_font(), str(buttons[i]["text"]), 14) + 24.0
		var box: Rect2 = Rect2(end - wide, rect.position.y + 11.0, wide, 32.0)
		var option: Dictionary = (buttons[i] as Dictionary).duplicate()
		option["rect"] = box
		options.append(option)
		UiKit.draw_button(canvas, box, str(buttons[i]["text"]), UiKit.PRIMARY if i == 0 else UiKit.CHOICE, {"size": 14, "centred": true, "mouse": mouse})
		end -= wide + GAP
	var room: float = end - x - 8.0
	var title: String = str(said["title"])
	canvas.draw_string(UiKit.title_font(), Vector2(x, rect.position.y + 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fit_size(UiKit.title_font(), title, room, 16), UiKit.INK)
	var ink: Color = VisualStyle.COLOR_WARNING if said.get("bad", false) else UiKit.INK
	var rows: PackedStringArray = UiKit.wrapped(UiKit.body_font(), str(said["text"]), room, 13)
	for i: int in range(mini(ROWS, rows.size())):
		canvas.draw_string(UiKit.body_font(), Vector2(x, rect.position.y + 37.0 + i * 14.0), rows[i], HORIZONTAL_ALIGNMENT_LEFT, room, 13, ink)
