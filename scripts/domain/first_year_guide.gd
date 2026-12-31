class_name FirstYearGuide
extends RefCounted

# The first year, told by the families (docs/TOWN_UI.md, The guided first year). A new player's first town has one of its
# founders at their elbow: one thing at a time, when it matters, in the family's own voice and with the town's own
# figures, and gone once it is done. It never pauses the game, never changes the town by itself, and can be sent away for good.
#
# Its first word is the one decision a first morning has (owner, 2026-12-30: "overwhelmed with what I'm supposed to be
# doing"): food first, or homes first. Of what a player can do that day it is what changes a town most; asking for food,
# which the guide nearly opened with, changed one town in six (docs/FIRST_YEAR.md, The first morning's choice). A step about
# a page waits until that page has opened (GrowingMenus).
#
# City.guide: {"done": {step: day}, "seen": {place: day}, "told": {step: day first shown}, "off": bool}; empty where no guide was asked for.

const SPRING: int = 0
const SUMMER: int = 1
const AUTUMN: int = 2
const WINTER: int = 3

# In order. "tab": where the step sends the player, and what doing it means; "ask": closed by its own button.
const STEPS: Array[Dictionary] = [
	{"id": "arrive", "ask": "Let each family decide"},
	{"id": "stake", "ask": "I'll see to it"},
	{"id": "time", "tab": ""},
	{"id": "families", "tab": "families", "ask": "Meet the families"},
	{"id": "planning", "tab": "planning", "to": "Open land", "ask": "See what can be opened"},
	{"id": "food", "ask": "I'll keep an eye on it"},
	{"id": "charter", "tab": ""},
	{"id": "council", "tab": "community", "ask": "Open the Community page"},
	{"id": "market", "tab": "trade", "ask": "See what sells"},
	{"id": "wood", "ask": "Understood"},
	{"id": "winter", "ask": "We'll see it through"},
	{"id": "year", "ask": "I'll manage from here"},
]
const DAYS_TO_TRUST_THE_CLOCK: int = 3
# A word left standing this long has been read, or never will be; it stood all year over what was urgent.
const DAYS_TO_READ: int = 20
const WAITS: Array[String] = ["charter", "time"]

static func is_on(city: City) -> bool:
	return not city.guide.is_empty() and not bool(city.guide.get("off", false))

static func turn_on(city: City) -> void:
	city.guide = {"done": {}, "seen": {}, "off": false}

static func is_done(city: City, id: String) -> bool:
	return (city.guide["done"] as Dictionary).has(id)

# A step's time has come.
static func is_due(city: City, id: String) -> bool:
	var day: int = city.construction.day
	match id:
		"charter":
			return TownCharter.is_on(city) and not TownCharter.is_sworn(city) and GrowingMenus.is_open(city, GrowingMenus.CHARTER)
		"food":
			return day >= 20
		"stake":
			return WhoPlans.is_planned(city)
		"planning":
			return not WhoPlans.is_planned(city) and day >= 12 and GrowingMenus.is_open(city, GrowingMenus.LAND)
		"council":
			return TownPetitions.is_council_open(city) or (GrowingMenus.is_on(city) and GrowingMenus.is_open(city, GrowingMenus.LEADING))
		"market":
			return day >= 60 and not city.market_last.is_empty() and GrowingMenus.is_open(city, GrowingMenus.TRADE)
		"wood":
			return TownFuel.is_on(city) and city.get_season_index() == AUTUMN
		"winter":
			return city.get_season_index() == WINTER
		"year":
			return day > Calendar.DAYS_PER_YEAR
	return true

# A step whose moment passed unread is let go: no one needs telling about winter in spring.
static func is_past(city: City, id: String) -> bool:
	var day: int = city.construction.day
	if not WAITS.has(id) and day - int((city.guide.get("told", {}) as Dictionary).get(id, day)) > DAYS_TO_READ:
		return true
	match id:
		"arrive":
			# Whatever page it was said on.
			return day > Calendar.DAYS_PER_YEAR or city.influence.priority != CommunityPriority.NONE
		"families", "food", "planning", "market":
			return day > Calendar.DAYS_PER_YEAR
		"stake":
			return day > Calendar.DAYS_PER_MONTH or not WhoPlans.is_planned(city) or FoundingStakes.has_begun(city)
		"charter":
			return not TownCharter.is_on(city) or TownCharter.is_sworn(city)
		"time":
			return day > Calendar.DAYS_PER_MONTH
		"council":
			return day > Calendar.DAYS_PER_YEAR / 2 and not TownPetitions.is_council_open(city)
		"wood":
			return city.get_season_index() == WINTER or day > Calendar.DAYS_PER_YEAR
		"winter":
			return day > Calendar.DAYS_PER_YEAR
	return false

# What the player is being shown now ({} when nothing).
static func get_step(city: City) -> Dictionary:
	if not is_on(city) or city.households.is_empty():
		return {}
	for step: Dictionary in STEPS:
		var id: String = step["id"]
		if not is_done(city, id) and not is_past(city, id) and is_due(city, id):
			return step
	return {}

# The page the present step points at, for the panel to light its tab.
static func get_tab(city: City) -> String:
	return str(get_step(city).get("tab", ""))

static func finish(city: City, id: String) -> void:
	city.guide["done"][id] = city.construction.day
	if id == STEPS[-1]["id"]:
		city.guide["off"] = true

# Each day: the clock has been let run.
static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var showing: String = str(get_step(city).get("id", ""))
	if showing != "":
		var told: Dictionary = city.guide.get_or_add("told", {})
		if not told.has(showing):
			told[showing] = city.construction.day
	if not city.guide.has("clock") and showing == "time":
		city.guide["clock"] = city.construction.day
	elif city.guide.has("clock") and not is_done(city, "time") and city.construction.day - int(city.guide["clock"]) >= DAYS_TO_TRUST_THE_CLOCK:
		finish(city, "time")

# The player opened a page: a step that asked for it is done.
static func note_page(city: City, tab: String) -> void:
	if not is_on(city):
		return
	city.guide["seen"][tab] = city.construction.day
	var step: Dictionary = get_step(city)
	if tab != "" and str(step.get("tab", "")) == tab:
		finish(city, step["id"])

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"next":
			finish(city, str(option["step"]))
		"leave":
			city.guide["off"] = true

# --- What the player reads --------------------------------------------------------------------------

# Who speaks: a family whose own work the matter is, or the first of the founders.
static func get_voice(city: City, types: Array = []) -> String:
	return city.get_household_label(find_voice(city, types).id)

static func find_voice(city: City, types: Array = []) -> Household:
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and types.has(building.type) and city.get_household_by_id(building.assigned_household_id) != null:
			return city.get_household_by_id(building.assigned_household_id)
	return city.households[0]

# Whose word a step is, for the face beside it.
const VOICES: Dictionary = {"food": [Building.BUILDING_FARM, Building.BUILDING_FISHER], "wood": [Building.BUILDING_WOODCUTTER]}

static func get_speaker(city: City, id: String) -> Household:
	return find_voice(city, VOICES.get(id, []))

static func get_card(city: City) -> Dictionary:
	var step: Dictionary = get_step(city)
	if step.is_empty():
		return {}
	var id: String = step["id"]
	var told: Dictionary = tell(city, id)
	var buttons: Array = []
	if step.has("ask"):
		buttons.append({"text": step["ask"], "action": {"action": "show_tab", "tab": step["tab"], "to": step.get("to", "")} if step.has("tab") else {"action": "guide", "do": "next", "step": id}})
	if id == "arrive":
		buttons = [
			{"text": "Food first", "detail": "More of us take up fields and fishing. Fewer hungry weeks; roofs take longer.", "action": {"action": "set_priority", "priority": CommunityPriority.FOOD}},
			{"text": "Homes first", "detail": "We build with every spare hour. A hamlet in half the time; food runs closer.", "action": {"action": "set_priority", "priority": CommunityPriority.HOUSING}},
		] + buttons
	if id == "charter":
		buttons.append({"text": "Read the charter", "action": {"action": "open_charter"}})
	if not buttons.is_empty() and id != "arrive":
		buttons[0]["primary"] = true
	if id == "arrive":
		buttons.append({"text": "How is this played?", "action": {"action": "open_evening"}})
	buttons.append({"text": "I know my way, thank you", "action": {"action": "guide", "do": "leave"}})
	return {"kind": "card", "household": get_speaker(city, id).id, "title": told["title"], "tag": "the first year", "lines": told["lines"], "buttons": buttons}

static func tell(city: City, id: String) -> Dictionary:
	var food: int = int(floor(city.get_food_days_stored()))
	match id:
		"arrive":
			return {"title": "%s would like a word" % get_voice(city), "lines": [
				("\"We are %d families. We choose our own work; the houses and the workplaces are yours to build, from the store we share.\"" if WhoPlans.is_built(city) else "\"We are %d families. We choose our own work and build our own homes; what we lack is someone to speak for all of us.\"") % city.households.size(),
				"\"There is food for %d days, and we sleep in tents. We can't put both first. Which is it?\"" % food]}
		"stake" when WhoPlans.is_built(city):
			return {"title": "Then what will you build?", "lines": [
				"\"Fields and houses first: they are under the map. Pick one and click the ground. One of us will take it on.\"",
				"\"When all of us are placed, a house and a field standing ready bring settlers. Build nothing, and we will ask you.\""]}
		"stake":
			return {"title": "Then where do we build?", "lines": [
				"\"Mark the ground for our homes and our work: the marks are under the map. We build on them when we are ready, if the ground suits us.\"",
				"\"Mark nothing, and each of us will come and ask you.\""]}
		"charter":
			return {"title": "Now, what are we here for?", "lines": [
				"\"We have written down what each of us would have you promise, who is for it and who is not. Choose two or three before summer.\""]}
		"time":
			return {"title": "Then let the days run", "lines": [
				"\"Space starts and stops the days. 1x, 3x, 10x and 30x, at the top, are how fast they go.\"",
				"\"They stop by themselves when one of us needs an answer. Nothing else is wanted of you yet.\"" if not WhoPlans.is_planned(city) else "\"Whoever has no place to work or no home asks you under the map. The days go on meanwhile.\"" if WhoPlans.is_built(city) else "\"Whoever is ready to build and has no mark to suit them asks you under the map. The days go on meanwhile.\""]}
		"families":
			return {"title": "Come and meet us", "lines": [
				"\"No two of us believe the same things, and what we believe decides what we work at, what we share and whether we stay.\"",
				"\"Click a home on the map, or any of our names.\""]}
		"food":
			return {"title": "%s has been counting" % get_voice(city, VOICES["food"]), "lines": [
				"\"There is food for %d days. The sheaf at the top of the screen keeps that count.\"" % food,
				"\"Some of it is ours and some is the town's. When the town's runs low you can ask us, buy from us or take it. We will remember which.\""]}
		"planning":
			return {"title": "Where may we work?", "lines": [
				"\"We build what is our own. You say which land is opened, and what we build together: a storehouse, a well, a road.\""]}
		"council":
			return {"title": "The council is sitting" if TownPetitions.is_council_open(city) else "Are we still on the right course?", "lines": [
				"\"We are a %s now. What came first for a few tents needn't come first any more. See who agrees, and ask for what we lack.\"" % SettlementStage.NAMES[city.settlement.stage].to_lower() if not TownPetitions.is_council_open(city) else "\"Each season we meet and set the town's course: what we would like more of, and what we ask of each other. It holds until the next.\""]}
		"market":
			return {"title": "Market day has a voice too", "lines": [
				"\"Nobody sets our prices. What few have and many want grows dear, and then somebody takes up the work.\"",
				"\"If you want more of a thing made here, that is one way to get it.\""]}
		"wood":
			var need: int = int(ceil(TownFuel.get_need_over(city, Calendar.DAYS_PER_YEAR - city.get_day_of_year() + 1)))
			var held: int = int(city.resources.get("wood", 0))
			return {"title": "%s looks at the sky" % get_voice(city, VOICES["wood"]), "lines": [
				"\"From now to spring we will burn about %d wood. Between us and the common store we have %d%s.\"" % [need, held, "" if held >= need else ", so somebody had better start cutting"],
				"\"A cold family works badly, and then it leaves.\""]}
		"winter":
			return {"title": "Now we live on what we put by", "lines": [
				"\"Little grows until spring. There is food for %d days, and %d days of winter left.\"" % [food, Calendar.DAYS_PER_YEAR - city.get_day_of_year()],
				"\"If some of us go hungry while others have plenty, everyone will look at you.\""]}
	return {"title": "That was a year", "lines": [
		"\"%d of us families are still here. You will find what the year came to on this page, and the years after it.\"" % city.households.size(),
		"\"We'll come to you when we need you. You know where we live.\""]}
