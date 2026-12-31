class_name GroundMarks
extends RefCounted

# Where the families plan the town (WhoPlans), one marks its spot some days before it builds and says why, so the player can
# lend a hand, ask it elsewhere, or let it be (docs/BARGAINS.md). State in City.founding["marks"]: {"household", "type",
# "home", "itself", "tile", "size", "why", "day", "helped", "moved"}. The ground is held while the mark stands.

const PART: String = "ground_marks"
const NEARER: String = "nearer"
const BY_WORK: String = "by_work"

static func is_on(city: City) -> bool:
	return WhoPlans.is_on(city) and not WhoPlans.is_planned(city) and city.settlement.stage < SettlementStage.TOWN and WholeWorld.has_part(city, PART)

static func get_marks(city: City) -> Array:
	return city.founding.get("marks", [])

static func get_mark(city: City, household_id: int, is_home: bool) -> Dictionary:
	for mark: Dictionary in get_marks(city):
		if int(mark["household"]) == household_id and bool(mark["home"]) == is_home:
			return mark
	return {}

static func is_waiting(city: City, household: Household, is_home: bool) -> bool:
	return not get_mark(city, household.id, is_home).is_empty()

# Marks made today count as homes or work begun, so a town is built at the pace it was.
static func count_today(city: City, is_home: bool) -> int:
	return get_marks(city).filter(func(mark: Dictionary) -> bool: return bool(mark["home"]) == is_home and int(mark["day"]) == city.construction.day).size()

static func get_days_left(city: City, mark: Dictionary) -> int:
	return maxi(1, int(mark["day"]) + EconomyBalance.MARK_DAYS - city.construction.day)

# FamilyDevelopment.claim_plot and FamilyInitiative.take_up_work: true when the family marks the spot and waits.
static func put(city: City, household: Household, type: String, tile: Vector2i, is_home: bool, itself: bool, why: String) -> bool:
	if not is_on(city) or city.construction.day < EconomyBalance.MARKS_FROM or get_marks(city).size() >= EconomyBalance.MARKS_AT_ONCE:
		return false
	# A field or a net can't wait: days lost there are a harvest lost.
	if not is_home and FamilyInitiative.get_activity(type) == TownInfluence.ACTIVITY_FOOD:
		return false
	# A plot is held as it is, and building on it needs it unheld.
	if city.construction.get_open_plot_at(tile) != null:
		return false
	var mark: Dictionary = {"household": household.id, "type": type, "home": is_home, "itself": itself, "tile": tile, "size": city.construction.get_size(type), "why": why, "day": city.construction.day, "helped": false, "moved": ""}
	(city.founding.get_or_add("marks", []) as Array).append(mark)
	hold(city, mark, true)
	return true

static func hold(city: City, mark: Dictionary, held: bool) -> void:
	city.construction.set_occupied(TownLogistics.footprint(mark["tile"], mark["size"]), held)
	city.logistics.mark_layout_changed()

static func still_wants(city: City, mark: Dictionary) -> bool:
	return FoundingStakes.still_wants(city, mark)

# Once a day (City.get_day_parts), whoever plans now: a mark made before a hand-over is built on or let go.
static func advance_day(city: City) -> void:
	for mark: Dictionary in get_marks(city).duplicate():
		if not is_on(city) or not still_wants(city, mark):
			let_go(city, mark)
		elif city.construction.day - int(mark["day"]) >= EconomyBalance.MARK_DAYS:
			build(city, mark)

static func let_go(city: City, mark: Dictionary) -> void:
	hold(city, mark, false)
	get_marks(city).erase(mark)

static func build(city: City, mark: Dictionary) -> ConstructionProject:
	let_go(city, mark)
	var household: Household = city.get_household_by_id(int(mark["household"]))
	var project: ConstructionProject = null
	if mark["home"]:
		project = FamilyDevelopment.build_home(city, household, mark["type"], mark["tile"], mark["itself"])
	else:
		project = city.construction.request_building(mark["type"], mark["tile"], ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id)
	if project == null:
		return null
	WhoPlans.note_site(city, str(mark["moved"]) != "")
	FoundingStakes.open_work(city, household, mark, project)
	if mark["helped"]:
		project.work_required *= EconomyBalance.MARK_HELP_WORK
	return project

# True once: the first mark in a town.
static func take_first(city: City) -> bool:
	if city == null or not is_on(city) or bool(city.founding.get("slowed", false)) or get_marks(city).is_empty():
		return false
	city.founding["slowed"] = true
	return true

# --- What the player can do ---------------------------------------------------------------------------------------

static func can_help(city: City, mark: Dictionary) -> bool:
	return not mark["helped"] and TownLedger.get_community(city, "food") >= EconomyBalance.MARK_HELP_FOOD

static func help(city: City, mark: Dictionary) -> void:
	if not can_help(city, mark):
		return
	var household: Household = city.get_household_by_id(int(mark["household"]))
	city.remove_resource("food", EconomyBalance.MARK_HELP_FOOD, "eaten at a raising")
	mark["helped"] = true
	mark["left"] = true
	city.social.adjust_trust(household, EconomyBalance.MARK_TRUST, "neighbours sent to help it build")
	HouseholdMemory.remember(city, household, "helped", "The town turned out to raise our %s" % ("home" if mark["home"] else "work"), null, 1.0, [] as Array[String])

# Where it would go if asked `where`, and what it wants for it: {"where", "tile", "price", "why"}, the price -1 when it won't.
# {} when there is nowhere that much nearer. Homes only: work goes where its land is.
static func get_move(city: City, mark: Dictionary) -> Dictionary:
	if not mark["home"] or str(mark["moved"]) != "":
		return {}
	var household: Household = city.get_household_by_id(int(mark["household"]))
	var context: Dictionary = HomeSites.get_context(city, household)
	var homes: Array = context["homes"]
	var here: Vector2 = Vector2(mark["tile"])
	var heart: Vector2 = Vector2.ZERO
	for home: Vector2i in homes:
		heart += Vector2(home) / homes.size()
	var work: Vector2 = Vector2(context["work_tile"])
	# Toward whichever it is farther from: a home by its work is asked in, one among the others is asked out.
	var where: String = NEARER if homes.size() >= 2 and (not context["working"] or here.distance_to(heart) >= here.distance_to(work)) else BY_WORK
	if where == BY_WORK and not context["working"]:
		return {}
	var to: Vector2 = heart if where == NEARER else work
	var tiles: Array = HomeSites.get_candidates(city, mark["type"]).filter(func(tile: Vector2i) -> bool: return Vector2(tile).distance_to(to) <= here.distance_to(to) - EconomyBalance.MARK_MOVE_TILES and city.construction.get_open_plot_at(tile) == null)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(to) < Vector2(b).distance_squared_to(to) or (Vector2(a).distance_squared_to(to) == Vector2(b).distance_squared_to(to) and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	for tile: Vector2i in tiles:
		if city.construction.validate(mark["type"], tile)["is_valid"] != true:
			continue
		var there: Array = HomeSites.get_terms(city, household, tile, context, true)
		if there.is_empty():
			continue
		var now: Array = HomeSites.get_terms(city, household, mark["tile"], context, true)
		var loss: float = FamilyInitiative.sum(now) - FamilyInitiative.sum(there)
		var patience: float = FoundingStakes.get_patience(household)
		var price: int = 0 if loss <= EconomyBalance.MARK_MOVE_FREE * patience else EconomyBalance.MARK_MOVE_FOOD if loss <= EconomyBalance.MARK_MOVE_PAID * patience else -1
		return {"where": where, "tile": tile, "price": price, "why": get_loss(now, there)}
	return {}

# What it would miss most: "farther from its kin".
static func get_loss(now: Array, there: Array) -> String:
	var worst: float = 0.0
	var why: String = "it likes its own spot"
	for term: Dictionary in there:
		var lost: float = HomeSites.get_factor(now, term["factor"]) - HomeSites.get_factor(there, term["factor"])
		if lost > worst:
			worst = lost
			why = "it would be " + str(term["against"])
	return why

static func can_move(city: City, move: Dictionary) -> bool:
	return not move.is_empty() and int(move["price"]) >= 0 and TownLedger.get_community(city, "food") >= int(move["price"])

static func ask_to_move(city: City, mark: Dictionary) -> bool:
	var move: Dictionary = get_move(city, mark)
	if not can_move(city, move):
		return false
	var household: Household = city.get_household_by_id(int(mark["household"]))
	if int(move["price"]) > 0:
		TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + int(move["price"]))
	hold(city, mark, false)
	mark["tile"] = move["tile"]
	mark["moved"] = move["where"]
	mark["why"] = "where you asked"
	mark["left"] = true
	hold(city, mark, true)
	household.home_site_note = "%s builds %s, because you asked" % [city.get_household_label(household.id), "nearer the others" if move["where"] == NEARER else "out by its work"]
	household.home_site_day = city.construction.day
	FamilyInitiative.note(city, household, household.home_site_note)
	return true

static func act(city: City, option: Dictionary) -> void:
	var mark: Dictionary = get_mark(city, int(option["household"]), bool(option["home"]))
	if mark.is_empty() or not is_on(city) or not still_wants(city, mark):
		return
	match str(option["do"]):
		"mark_help":
			help(city, mark)
		"mark_move":
			ask_to_move(city, mark)
		"mark_leave":
			mark["left"] = true

# The mark the strip speaks for: the first the player hasn't let be.
static func get_spoken(city: City) -> Dictionary:
	if not is_on(city):
		return {}
	for mark: Dictionary in get_marks(city):
		if not mark.get("left", false) and city.get_household_by_id(int(mark["household"])) != null:
			return mark
	return {}

# {"title", "text", "household", "buttons"}, for the strip under the map.
static func speak(city: City, mark: Dictionary) -> Dictionary:
	var household: Household = city.get_household_by_id(int(mark["household"]))
	var days: int = get_days_left(city, mark)
	var move: Dictionary = get_move(city, mark)
	var which: Dictionary = {"household": household.id, "home": bool(mark["home"])}
	var buttons: Array = [which.merged({"text": "Let them be", "do": "mark_leave"})]
	var text: String = "They like it here: %s. " % str(mark["why"]).replace("its ", "their ") if str(mark["why"]) != "" else ""
	text += "They start in %d day%s." % [days, "" if days == 1 else "s"]
	if can_help(city, mark):
		buttons.append(which.merged({"text": "Lend a hand: %d food" % EconomyBalance.MARK_HELP_FOOD, "do": "mark_help"}))
	if not move.is_empty():
		var there: String = "nearer the others" if move["where"] == NEARER else "out by their work"
		if can_move(city, move):
			buttons.append(which.merged({"text": "Ask them %s%s" % [there, ": %d food" % int(move["price"]) if int(move["price"]) > 0 else ""], "do": "mark_move"}))
		elif int(move["price"]) < 0:
			text += " They won't go %s: %s." % [there, str(move["why"]).replace("it would", "they would").replace("it likes its", "they like their").replace("its ", "their ")]
		else:
			text += " For %d food they would go %s, but the store hasn't it." % [int(move["price"]), there]
	return {"title": "%s: %s here" % [city.get_household_label(household.id), FoundingStakes.name_type(mark)], "text": text, "household": household.id, "buttons": buttons}
