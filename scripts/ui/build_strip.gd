class_name BuildStrip
extends RefCounted

# The strip under the town map where the player plans the town (docs/BUILD_THE_TOWN.md): what can be staked, and over it
# one line at a time: what the tool in hand would do where the pointer is, who means to take the stake under it, or the
# family that asks where to build. Signs before words (owner, 2027-01-01: "less is more"): a button's bar is how far that need
# is met, its number how many more would meet it, and one alone is outlined; the reasons wait for the pointer. main.gd draws it and hands on its clicks; the rules are FoundingStakes'.

const WIDTH: float = 900.0
const HEIGHT: float = 120.0
const BUTTON_HEIGHT: float = 42.0
# Lines of words under the title, as many as fit over the buttons.
const ROWS: int = 3
const ROWS_LISTENING: int = 2
# Where the families plan there is nothing to stake, only what they say.
const HEIGHT_LISTENING: float = 58.0
const PAD: float = 10.0
const CHIP: float = 20.0
const COLOR_MET: Color = Color(0.36, 0.52, 0.27)
const GAP: float = 6.0
const ICONS: Dictionary = {"house": "house", "farm": "wheat", "woodcutter": "logs", "fisher": "fish", "hunter": "deer", "herder": "sheep", "toolmaker": "hammer", "storehouse": "sack", "well": "well", "meeting_hall": "meeting", "watch_post": "bell", "road": "field", MarkedLand.TOOL: "axe"}
const NAMES: Dictionary = {"house": "Home", "farm": "Field", "woodcutter": "Wood", "fisher": "Fish", "hunter": "Hunt", "herder": "Herd", "toolmaker": "Tools", "storehouse": "Store", "well": "Well", "meeting_hall": "Hall", "watch_post": "Watch", "road": "Road", MarkedLand.TOOL: "Land"}
const GOOD_ICONS: Dictionary = {"wood": "logs", "tools": "hammer", "stone": "stone", "stone_blocks": "stone", "clay": "clay", "bricks": "clay", "iron": "iron", "food": "wheat"}
# A kind's button: as wide as this where there is room, and without its picture where there is much less.
const BUTTON: float = 104.0
const BUTTON_WITH_ICON: float = 78.0
# Room is kept for this many kinds from the first, and each keeps the place it was first shown in: a button that moved when a
# new one came was clicked for its neighbour (blind play, 2027-01-02).
const PLACES: int = 10
# Where the player builds (FounderBuilds): the button that says on what terms, and lays the others beside it.
const TERMS_BUTTON: float = 188.0

# What the player holds, a kind of FoundingStakes.get_kinds; "" for nothing.
var kind: String = ""
# The family the house in hand is for (FamilyFavours.put_house), from its own page; -1 for whoever would have it.
var meant_for: int = -1
# Whether the town looked at last is one the player builds.
var is_building: bool = false
var rect: Rect2 = Rect2()
var options: Array[Dictionary] = []
# What a family said to the stake just put for it, shown for a moment: {"title", "text", "until"}. With "calls_off" (the town and
# the site), a second click there calls the site off: a blind player lost a house to one click.
var note: Dictionary = {}
const NOTE_MSEC: int = 4000
# The words for a stake pointed at, worked out once while nothing changes.
var told: Dictionary = {}
var grounds: Dictionary = {}
# What the town lacks and what each kind costs (BuildAdvice), worked out once while nothing changes: {"key", "needs", "told", "most", "free"}.
var advice: Dictionary = {}
# What was last said, and in which town: repeated while a day is being lived, when nothing on screen may look into the town.
var last_said: Dictionary = {}
var way_told: Dictionary = {}
var last_city: int = 0
# The road tool was asked for: main.gd takes it up.
var wants_road: bool = false
# The kinds shown so far in the town looked at, in their places.
var places: Array[String] = []
var places_of: int = 0
# The families who would come to an empty house were asked for: main.gd opens their page.
var wants_families: bool = false
# Who would take what is in hand, worked out once a day.
var takers: Dictionary = {}
var wants: Dictionary = {}
var is_over_terms: bool = false
var is_choosing_terms: bool = false
# Marking ground (MarkedLand): choosing what for, and the first corner clicked.
var is_choosing_land: bool = false
var land_from: Vector2i = FoundingStakes.NOWHERE
var land_told: Dictionary = {}
# What the marks say, worked out once while nothing changes.
var marks_said: Dictionary = {}

func is_shown(city: City) -> bool:
	return city != null and city.is_player_city() and WhoPlans.is_planned(city) and not TownSteward.is_kept(city)

# Where the families plan (GroundMarks): one has marked its spot, and says why.
func is_listening(city: City) -> bool:
	return city != null and city.is_player_city() and not TownSteward.is_kept(city) and not GroundMarks.get_spoken(city).is_empty()

func get_height(city: City) -> float:
	return HEIGHT_LISTENING if not is_shown(city) else HEIGHT

# A house for one family, taken up from its page.
func hold_house_for(city: City, household: Household) -> void:
	if FamilyFavours.can_house(city, household):
		kind = FounderBuilds.HOME
		meant_for = household.id
		is_choosing_terms = false
		note = {}

func get_meant_for(city: City) -> Household:
	return city.get_household_by_id(meant_for) if kind == FounderBuilds.HOME and meant_for >= 0 else null

func put_down() -> void:
	kind = ""
	meant_for = -1
	is_choosing_terms = false
	is_choosing_land = false
	land_from = FoundingStakes.NOWHERE

func is_marking_land() -> bool:
	return MarkedLand.KINDS.has(kind)

# The block being marked, from its first corner to the pointer; empty before the first.
func get_block(city: City, tile: Vector2i) -> Rect2i:
	if not is_marking_land() or tile.x < 0 or city == null or not is_shown(city):
		return Rect2i()
	return city.woodland.block_rect(land_from if land_from.x >= 0 else tile, tile)

func has_point(point: Vector2) -> bool:
	return rect.has_point(point)

# What the map lights while a kind is held (TownLenses): where the ground is good for it.
const LENSES: Dictionary = {"farm": TownLenses.SOIL, "woodcutter": TownLenses.WOODS, "hunter": TownLenses.WOODS, "fisher": TownLenses.WATER, "herder": TownLenses.PASTURE, "well": TownLenses.WATER, TownFarmland.TILL: TownLenses.SOIL}

func get_lens() -> String:
	return str(LENSES.get(kind, ""))

# The type the map shows under the pointer while something is held.
func get_preview_type() -> String:
	if is_building:
		return kind
	return "" if kind == "" else TownConstruction.PLOT if kind == FoundingStakes.HOME else FoundingStakes.get_built_type(kind)

# Where what is in hand would stand: a building the player places is held by its middle.
func get_corner(city: City, tile: Vector2i) -> Vector2i:
	return tile if tile.x < 0 or kind == "" or is_marking_land() or not FounderBuilds.is_on(city) else tile - (city.construction.get_size(kind) - Vector2i.ONE) / 2

# A click on the strip. True when it was the strip's.
func click(city: City, point: Vector2) -> bool:
	if not rect.has_point(point):
		return false
	for option: Dictionary in options:
		if (option["rect"] as Rect2).has_point(point):
			if str(option.get("kind", "")) == FounderBuilds.ROAD:
				kind = ""
				wants_road = true
			elif str(option.get("kind", "")) == MarkedLand.TOOL:
				var opens: bool = not is_choosing_land and not is_marking_land()
				put_down()
				is_choosing_land = opens
				note = {}
			elif option.has("kind"):
				is_choosing_land = false
				land_from = FoundingStakes.NOWHERE
				note = {}
				# Picked again it stays in hand where the player builds: blind players clicked twice, and then built nothing.
				kind = "" if kind == option["kind"] and not is_building else str(option["kind"])
				meant_for = -1
				is_choosing_terms = false
			elif str(option["do"]).begins_with("mark_"):
				GroundMarks.act(city, option)
				marks_said = {}
			elif option["do"] == "who_comes":
				wants_families = true
			elif option["do"] == "choose_terms":
				is_choosing_terms = not is_choosing_terms
				note = {}
			else:
				FoundingStakes.act(city, option)
				is_choosing_terms = false
				takers = {}
			break
	return true

# A click on the map. True when it staked or pulled something up.
func click_map(city: City, pointed: Vector2i) -> bool:
	if is_marking_land():
		return click_land(city, pointed)
	var tile: Vector2i = get_corner(city, pointed)
	# With a building in hand a second click on what was just placed would call it off.
	if FounderBuilds.is_on(city) and kind == "":
		var site: ConstructionProject = FounderBuilds.get_unbegun(city, pointed)
		var asked_of: Array = [city.get_instance_id(), site.id] if site != null else []
		if site != null and (note.get("calls_off", []) != asked_of or Time.get_ticks_msec() > int(note.get("until", 0))):
			note = {"title": "Call off %s?" % FoundingStakes.name_kind(BuildingTiers.get_base_type(site.building_type)), "text": "Click it again to call it off. Nothing has been used on it yet.", "calls_off": asked_of, "until": Time.get_ticks_msec() + NOTE_MSEC}
			return true
	if not (FounderBuilds.is_on(city) and kind != "") and FoundingStakes.pull_up(city, pointed):
		note = {}
		return true
	if kind == "":
		return false
	var resident: Household = get_meant_for(city)
	if resident != null and FounderBuilds.check(city, kind, tile)["is_valid"] == true:
		var name: String = city.get_household_label(resident.id)
		if FamilyFavours.put_house(city, resident, tile) != null:
			put_down()
			note = {"title": "A house for %s" % name, "text": "It goes up as soon as there are hands and timber. Nobody else will be given it.", "until": Time.get_ticks_msec() + NOTE_MSEC}
		else:
			note = {"title": "%s won't live there" % name, "text": str(FamilyFavours.describe_ground(city, resident, tile, {})["text"]), "bad": true, "until": Time.get_ticks_msec() + NOTE_MSEC}
		return true
	var asked: Dictionary = get_ask(city)
	if not FoundingStakes.put(city, kind, tile):
		if not FounderBuilds.is_on(city) or pointed.x < 0:
			return false
		note = {"title": "Can't build %s here" % FoundingStakes.name_kind(kind), "text": str(FoundingStakes.check(city, kind, tile)["message"]) + ".", "bad": true, "until": Time.get_ticks_msec() + NOTE_MSEC}
		return true
	takers = {}
	if FounderBuilds.is_on(city) and not FoundingStakes.is_common(kind):
		var placed: Dictionary = FounderBuilds.describe_site(city, tile, true)
		if not placed.is_empty():
			note = {"title": placed["title"], "text": placed["text"], "until": Time.get_ticks_msec() + NOTE_MSEC}
		return true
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

# Two corners make a block. It stays in hand afterwards: a wood is seldom one square.
func click_land(city: City, pointed: Vector2i) -> bool:
	if pointed.x < 0:
		return false
	if land_from.x < 0:
		land_from = pointed
		note = {}
		return true
	var from: Vector2i = land_from
	land_from = FoundingStakes.NOWHERE
	var said: Dictionary = MarkedLand.mark(city, kind, from, pointed)
	land_told = {}
	var title: String = "Nothing to mark" if int(said["tiles"]) == 0 else "Marks taken off" if said["lifts"] else {TownWoodland.CLEAR: "To be cleared", TownWoodland.PROTECT: "Kept standing", TownFarmland.TILL: "To be tilled"}[kind]
	note = {"title": title, "text": MarkedLand.describe(city, kind, from, pointed, said), "bad": int(said["tiles"]) == 0, "until": Time.get_ticks_msec() + NOTE_MSEC}
	return true

# What the block drawn so far would do, and who would be glad or mind, before the second corner is clicked.
func speak_land(city: City, tile: Vector2i) -> Dictionary:
	var title: String = MarkedLand.NAMES[kind]
	if land_from.x < 0 or tile.x < 0:
		return {"title": title, "text": "%s %s" % ["Click one corner." if land_from.x < 0 else "Click the far corner.", MarkedLand.DOES[kind]]}
	var key: Array = [city.get_instance_id(), city.construction.day, kind, land_from, tile, city.woodland.protected.size(), city.woodland.marked.size(), city.farmland.marked.size()]
	if land_told.get("key", []) != key:
		var said: Dictionary = MarkedLand.judge(city, kind, land_from, tile)
		land_told = {"key": key, "text": MarkedLand.describe(city, kind, land_from, tile, said), "bad": int(said["tiles"]) == 0, "minds": not (said["minds"] as Array).is_empty()}
	return {"title": title, "text": land_told["text"], "bad": land_told["bad"]}

func draw(canvas: CanvasItem, area: Rect2, city: City, tile: Vector2i, mouse: Vector2, is_at_rest: bool = true) -> void:
	options.clear()
	rect = Rect2()
	is_building = is_shown(city) and FounderBuilds.is_on(city)
	if not is_shown(city):
		kind = ""
		draw_listening(canvas, area, city, mouse, is_at_rest)
		return
	var kinds: Array[String] = place_kinds(city)
	var tall: float = get_height(city)
	var count: int = maxi(PLACES, kinds.size())
	var wide: float = minf(maxf(WIDTH, count * (BUTTON + GAP) + PAD * 2.0), area.size.x - 24.0)
	rect = Rect2(roundf(area.position.x + (area.size.x - wide) * 0.5), area.end.y - tall - 10.0, wide, tall)
	UiKit.draw_panel(canvas, rect)
	is_over_terms = is_building and Rect2(rect.end.x - PAD - TERMS_BUTTON, rect.end.y - BUTTON_HEIGHT - 10.0, TERMS_BUTTON, BUTTON_HEIGHT).has_point(mouse)
	if is_at_rest or last_said.is_empty() or last_city != city.get_instance_id():
		last_said = speak(city, tile if is_at_rest else FoundingStakes.NOWHERE)
		last_city = city.get_instance_id()
		if is_at_rest:
			keep_advice(city)
	var said: Dictionary = last_said
	draw_said(canvas, said, mouse)
	var room: float = wide - PAD * 2.0 - (TERMS_BUTTON + GAP if is_building else 0.0)
	var each: float = minf(128.0, (room - GAP * (count - 1)) / count)
	if is_building:
		var terms: Rect2 = Rect2(rect.end.x - PAD - TERMS_BUTTON, rect.end.y - BUTTON_HEIGHT - 10.0, TERMS_BUTTON, BUTTON_HEIGHT)
		options.append({"rect": terms, "do": "choose_terms"})
		UiKit.draw_button(canvas, terms, "Terms: " + str(FounderBuilds.TERMS_NAMES[FounderBuilds.get_terms(city)]).to_lower(), UiKit.CHOICE, {"icon": "scroll", "chosen": is_choosing_terms, "size": 13, "tight": true, "mouse": mouse})
	for i: int in range(kinds.size()):
		var box: Rect2 = Rect2(rect.position.x + PAD + i * (each + GAP), rect.end.y - BUTTON_HEIGHT - 10.0, each, BUTTON_HEIGHT)
		options.append({"rect": box, "kind": kinds[i]})
		var need: Dictionary = advice.get("needs", {}).get(kinds[i], {})
		var is_lacking: bool = str(need.get("state", "")) == BuildAdvice.LACKING
		UiKit.draw_button(canvas, box, str(NAMES.get(kinds[i], BuildingTiers.get_display_name(kinds[i]))), UiKit.CHOICE, {"icon": ICONS.get(kinds[i], "") if each >= BUTTON_WITH_ICON else "", "chosen": kind == kinds[i] or (kinds[i] == MarkedLand.TOOL and (is_choosing_land or is_marking_land())), "size": 14, "tight": true, "mouse": mouse, "bar": {"part": need["part"], "color": VisualStyle.COLOR_WARNING if is_lacking else COLOR_MET} if float(need.get("part", BuildAdvice.NO_PART)) >= 0.0 else {}})
		# Only what the town lacks most stands out: a new town lacks nearly everything, and six buttons marked say nothing.
		if kinds[i] == str(advice.get("most", {}).get("kind", "")) and kind != kinds[i]:
			canvas.draw_rect(box.grow(-1.0), VisualStyle.COLOR_WARNING, false, 2.0)
		# What feeds the town is one need: its number stands on one button.
		if is_lacking and (not BuildAdvice.FOOD_KINDS.has(kinds[i]) or kinds[i] == BuildAdvice.get_food_kind(kinds)):
			draw_count(canvas, box, int(need["count"]))
	for option: Dictionary in options:
		if option["rect"].has_point(mouse) and option.has("kind") and not option.has("text") and (is_at_rest or advice.get("told", {}).has(option["kind"])):
			UiKit.draw_note(canvas, "Mark out land" if option["kind"] == MarkedLand.TOOL else UiKit.capital(FoundingStakes.name_kind(option["kind"])), tell_kind(city, option["kind"]), mouse, Rect2(area.position, Vector2(area.size.x, rect.position.y - area.position.y)))

# What can be taken up, each in the place it was first shown; what can't be any more leaves, and what is new comes last.
func place_kinds(city: City) -> Array[String]:
	var kinds: Array[String] = FoundingStakes.get_kinds(city)
	if is_building:
		# Ahead of what a family may ask for later, which comes and goes.
		kinds.insert(1, FounderBuilds.ROAD)
		# Once something stands: a first morning has enough to choose from.
		if MarkedLand.is_on(city) and FoundingStakes.has_begun(city):
			kinds.insert(2, MarkedLand.TOOL)
	if places_of != city.get_instance_id():
		places_of = city.get_instance_id()
		places.clear()
	places.assign(places.filter(func(each: String) -> bool: return kinds.has(each)))
	places.append_array(kinds.filter(func(each: String) -> bool: return not places.has(each)))
	return places

# How many more are wanted, on the corner of a button.
func draw_count(canvas: CanvasItem, box: Rect2, count: int) -> void:
	var middle: Vector2 = Vector2(box.end.x - 7.0, box.position.y + 2.0)
	var text: String = str(count) if count <= BuildAdvice.MOST or advice["needs"][FoundingStakes.HOME]["count"] == count else "%d+" % BuildAdvice.MOST
	canvas.draw_circle(middle, 10.0, VisualStyle.COLOR_WARNING)
	canvas.draw_string(UiKit.title_font(), middle + Vector2(-10.0, 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 13, UiKit.CREAM)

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
	draw_said(canvas, marks_said["said"], mouse, ROWS_LISTENING)

func keep_advice(city: City) -> void:
	var key: Array = [city.get_instance_id(), city.construction.day, FoundingStakes.get_list(city, "stakes").size(), FoundingStakes.get_list(city, "asks").size(), city.construction.plots.size(), city.construction.get_open_plots().size(), city.construction.projects.size(), city.households.size(), TownCommissions.count_open(city)]
	if advice.get("key", []) == key:
		return
	advice = {"key": key, "needs": {}, "told": {}, "most": BuildAdvice.find_most_needed(city), "free": BuildAdvice.count_free(city)}
	for each: String in FoundingStakes.get_kinds(city):
		advice["needs"][each] = BuildAdvice.read(city, each)

func tell_kind(city: City, which: String) -> String:
	if which == MarkedLand.TOOL:
		return "Woods to clear, woods nobody may fell, and ground to till."
	if not advice["told"].has(which):
		advice["told"][which] = BuildAdvice.tell(city, which)
	return advice["told"][which]

# What the kind in hand takes beside what the store has, and for work, how many families have none: [{"icon", "text", "short"}].
func get_chips(city: City) -> Array:
	var chips: Array = []
	if kind != FoundingStakes.HOME and not FoundingStakes.is_common(kind):
		chips.append({"icon": "family", "text": "%d free" % advice["free"], "short": int(advice["free"]) == 0})
	var goods: Array = BuildAdvice.read_cost(city, kind)["goods"]
	for one: Dictionary in goods:
		chips.append({"icon": GOOD_ICONS.get(one["good"], "sack"), "text": "%d of %d" % [one["takes"], one["free"]], "short": int(one["free"]) < int(one["takes"])})
	if goods.is_empty():
		chips.append({"icon": "", "text": "Costs nothing", "short": false})
	return chips

# {"title", "text", "chips" (get_chips), "household", "buttons" [{"text", "do", ...}]}
func speak(city: City, tile: Vector2i) -> Dictionary:
	if Time.get_ticks_msec() < int(note.get("until", 0)):
		return note
	keep_advice(city)
	if is_building:
		return speak_building(city, tile)
	var stake: Dictionary = FoundingStakes.get_at(city, tile) if tile.x >= 0 else {}
	if not stake.is_empty():
		return {"title": "Staked for %s" % FoundingStakes.name_kind(stake["kind"]), "text": tell(city, stake) + " Click to pull it up."}
	if kind != "" and tile.x >= 0:
		var checked: Dictionary = FoundingStakes.check(city, kind, tile)
		var asked: Dictionary = get_ask(city)
		var whose: String = " %s is waiting for this." % city.get_household_label(int(asked["household"])) if not asked.is_empty() and get_ask_kind(asked) == kind else ""
		var ground: String = tell_ground(city, tile) if checked["is_valid"] == true else ""
		return {"title": UiKit.capital(FoundingStakes.name_kind(kind)), "text": ((ground if ground != "" else "Click to stake it here.") + whose) if checked["is_valid"] == true else str(checked["message"]) + ".", "bad": checked["is_valid"] != true, "chips": get_chips(city)}
	var ask: Dictionary = get_ask(city)
	if not ask.is_empty():
		return speak_for(city, ask)
	if kind != "":
		return {"title": UiKit.capital(FoundingStakes.name_kind(kind)), "text": "Point at the ground. Esc puts it down.", "chips": get_chips(city)}
	# A path pointed at says who wore it.
	var way: Dictionary = tell_way(city, tile) if tile.x >= 0 else {}
	if not way.is_empty():
		return way
	return {"title": advice["most"]["title"], "text": "" if FoundingStakes.has_begun(city) else "Pick one below, then click the ground. A family comes and builds there."}

func tell_way(city: City, tile: Vector2i) -> Dictionary:
	var key: Array = [city.get_instance_id(), city.construction.day, city.logistics.routes_version, tile]
	if way_told.get("key", []) != key:
		way_told = {"key": key, "said": WhoWalks.tell(city, tile)}
	return way_told["said"]

# The ways to light on the map: of whoever walks most on the path pointed at, with nothing in hand.
func get_walked(city: City, tile: Vector2i, is_at_rest: bool) -> Array:
	if city == null or not city.is_player_city() or kind != "" or tile.x < 0:
		return []
	if not is_at_rest:
		return way_told["said"].get("routes", []) if way_told.get("key", [0])[-1] is Vector2i and way_told["key"][-1] == tile else []
	return tell_way(city, tile).get("routes", []) if FoundingStakes.get_at(city, tile).is_empty() else []

# Where the player builds: the terms under the pointer, the site under it, what is in hand and who would take it, who asks,
# and with none of these what the town is short of.
func speak_building(city: City, tile: Vector2i) -> Dictionary:
	if is_marking_land():
		return speak_land(city, tile)
	if is_choosing_land:
		return {"title": "Mark out land for what?", "text": "Families have their own views on the woods.", "buttons": MarkedLand.KINDS.map(func(each: String) -> Dictionary: return {"text": MarkedLand.NAMES[each], "kind": each, "chosen": false})}
	if is_choosing_terms:
		return {"title": "On what terms?", "text": FounderBuilds.compare_terms(city), "buttons": FounderBuilds.OFFERED.map(func(each: String) -> Dictionary: return {"text": FounderBuilds.TERMS_NAMES[each], "do": "terms", "terms": each, "chosen": each == FounderBuilds.get_terms(city)})}
	if is_over_terms:
		var terms: String = FounderBuilds.get_terms(city)
		return {"title": "On what terms: %s" % FounderBuilds.TERMS_NAMES[terms].to_lower(), "text": FounderBuilds.describe_terms(city, terms) + " Families already at work keep the terms they came on. Click for the others."}
	if tile.x >= 0 and kind == "":
		var there: Array = [city.get_instance_id(), city.construction.day, tile, city.construction.projects.size(), FounderBuilds.get_terms(city)]
		if told.get("site", []) != there:
			told = {"site": there, "said": FounderBuilds.describe_site(city, tile)}
		if not (told["said"] as Dictionary).is_empty():
			return told["said"]
	var ask: Dictionary = get_ask(city)
	if kind != "":
		var title: String = "Build %s" % FoundingStakes.name_kind(kind)
		if FoundingStakes.is_common(kind):
			title = "Place %s" % FoundingStakes.name_kind(kind)
		var corner: Vector2i = get_corner(city, tile)
		var checked: Dictionary = FoundingStakes.check(city, kind, corner) if tile.x >= 0 else {}
		if not checked.is_empty() and checked["is_valid"] != true:
			return {"title": title, "text": str(checked["message"]) + ".", "bad": true}
		var resident: Household = get_meant_for(city)
		if resident != null:
			var told_for: Dictionary = tell_ground_for(city, resident, corner) if tile.x >= 0 else {"text": "Point at the ground, and they say what they think of it. Esc puts it down.", "bad": false}
			return {"title": "A house for %s" % city.get_household_label(resident.id), "text": told_for["text"], "bad": told_for["bad"], "chips": get_chips(city), "household": resident.id}
		if FoundingStakes.is_common(kind):
			return {"title": title, "text": "Click the ground. The town builds it from the common store.", "chips": get_chips(city)}
		var key: Array = [city.get_instance_id(), city.construction.day, kind, FounderBuilds.get_terms(city), city.construction.projects.size()]
		if takers.get("key", []) != key:
			takers = {"key": key, "text": FounderBuilds.describe_takers(city, kind)}
		return {"title": title, "text": takers["text"] + " " + (tell_ground(city, corner) if tile.x >= 0 else "Point at the ground. Esc puts it down."), "chips": get_chips(city)}
	if not ask.is_empty():
		return speak_for_place(city, ask) if not ask["home"] and not ask.has("work") else speak_for(city, ask)
	var who: Array = [{"text": "Who would come?", "do": "who_comes", "chosen": false}] if not SentFor.get_offers(city).is_empty() else []
	var hands: Dictionary = FounderBuilds.describe_hands(city)
	if not hands.is_empty():
		return hands.merged({"buttons": hands.get("buttons", []) + who}, true)
	var now: Array = [city.get_instance_id(), city.construction.day, city.construction.projects.size(), TownLedger.get_community(city, "wood"), TownLedger.get_community(city, "tools")]
	if wants.get("key", []) != now:
		wants = {"key": now, "text": FounderBuilds.describe_now(city)}
	return {"title": advice["most"]["title"], "text": wants["text"], "buttons": who}

func speak_for_place(city: City, ask: Dictionary) -> Dictionary:
	var base: String = BuildingTiers.get_base_type(ask["type"])
	var days: int = maxi(1, FoundingStakes.get_days_left(city, ask))
	var text: String = "%s Or they make do by hand, on ground of their own, in %d day%s." % [FounderBuilds.describe_cost(city, base), days, "" if days == 1 else "s"]
	var buttons: Array = [{"text": "Build it", "do": "build", "household": int(ask["household"])}, {"text": "Elsewhere…", "kind": base}, {"text": "Let them make do", "do": "agree", "household": int(ask["household"]), "home": false}]
	if (ask["tile"] as Vector2i).x < 0:
		buttons = [buttons[1]]
		text = "They have found no ground for it. " + FounderBuilds.describe_cost(city, base)
	return {"title": "%s: will you build us %s?" % [city.get_household_label(int(ask["household"])), FoundingStakes.name_kind(base)], "text": text, "household": int(ask["household"]), "buttons": buttons}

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

# The same for one family, in its own words (FamilyFavours.describe_ground).
func tell_ground_for(city: City, household: Household, tile: Vector2i) -> Dictionary:
	var key: Array = [city.get_instance_id(), city.construction.day, household.id, city.construction.projects.size()]
	if grounds.get("key", []) != key:
		grounds = {"key": key, "favourite": HomeSites.choose(city, household, FounderBuilds.HOME), "said": {}}
	if not grounds["said"].has(tile):
		grounds["said"][tile] = FamilyFavours.describe_ground(city, household, tile, grounds["favourite"])
	return grounds["said"][tile]

func tell(city: City, stake: Dictionary) -> String:
	var key: Array = [city.get_instance_id(), city.construction.day, stake["kind"], stake["tile"], FoundingStakes.get_list(city, "stakes").size(), city.construction.plots.size(), city.construction.projects.size()]
	if told.get("key", []) != key:
		told = {"key": key, "text": FoundingStakes.describe(city, stake)}
	return told["text"]

func draw_said(canvas: CanvasItem, said: Dictionary, mouse: Vector2, most_rows: int = ROWS) -> void:
	var x: float = rect.position.x + PAD + 2.0
	var end: float = rect.end.x - PAD
	var buttons: Array = said.get("buttons", [])
	for i: int in range(buttons.size() - 1, -1, -1):
		var wide: float = UiKit.width_of(UiKit.title_font(), str(buttons[i]["text"]), 14) + 24.0
		var box: Rect2 = Rect2(end - wide, rect.position.y + 11.0, wide, 32.0)
		var option: Dictionary = (buttons[i] as Dictionary).duplicate()
		option["rect"] = box
		options.append(option)
		UiKit.draw_button(canvas, box, str(buttons[i]["text"]), UiKit.PRIMARY if i == 0 and not buttons[i].has("chosen") else UiKit.CHOICE, {"size": 14, "centred": true, "chosen": bool(buttons[i].get("chosen", false)), "mouse": mouse})
		end -= wide + GAP
	var chips: Array = said.get("chips", [])
	for i: int in range(chips.size() - 1, -1, -1):
		var ink_here: Color = VisualStyle.COLOR_WARNING if chips[i]["short"] else UiKit.INK
		end -= UiKit.width_of(UiKit.title_font(), str(chips[i]["text"]), 15)
		canvas.draw_string(UiKit.title_font(), Vector2(end, rect.position.y + 23.0), str(chips[i]["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, ink_here)
		if str(chips[i]["icon"]) != "":
			end -= CHIP + 5.0
			UiKit.draw_icon(canvas, str(chips[i]["icon"]), Rect2(end, rect.position.y + 8.0, CHIP, CHIP), ink_here)
		end -= 16.0
	var room: float = end - x - 8.0
	var title: String = str(said["title"])
	canvas.draw_string(UiKit.title_font(), Vector2(x, rect.position.y + 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fit_size(UiKit.title_font(), title, room, 16), UiKit.INK)
	var ink: Color = VisualStyle.COLOR_WARNING if said.get("bad", false) else UiKit.INK
	var rows: PackedStringArray = UiKit.wrapped(UiKit.body_font(), str(said["text"]), room, 13)
	if rows.size() > most_rows:
		rows[most_rows - 1] = rows[most_rows - 1].rstrip(".,;: ") + "…"
	for i: int in range(mini(most_rows, rows.size())):
		canvas.draw_string(UiKit.body_font(), Vector2(x, rect.position.y + 37.0 + i * 14.0), rows[i], HORIZONTAL_ALIGNMENT_LEFT, room, 13, ink)
