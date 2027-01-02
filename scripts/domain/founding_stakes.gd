class_name FoundingStakes
extends RefCounted

# Where the player plans the town (WhoPlans): stakes (docs/BUILD_THE_TOWN.md). A stake marks ground for a home, a kind of
# work or a common work. It costs nothing, can be pulled up, and nobody is assigned to it: a family that means to build
# weighs it against the ground it would have chosen for itself, and takes it, or won't.
# - With no stake to suit it, a family asks where. Its favourite spot shows on the map until the player agrees to it or
#   stakes another. Left unanswered it builds where it wanted; one that holds with governing itself waits less, and that
#   is building without leave (GroundQuarrels).
# - Ground much worse than its own choice is felt and remembered.
# Homes are begun no faster than where families plan: as many a week, whoever chose the ground.
#
# A home's stake is one of the town's plots (TownConstruction). In City.founding: "stakes" [{"id", "type" (hand work),
# "tile", "size", "day"}], "next", "asks" [{"household", "type", "home", "itself", "tile", "why", "day", "refused",
# "lost_to" (who was given the spot it asked for)}],
# "begun" [days homes were begun or asked for], "grounds" [{"household", "tile", "loss", "why", "day", "home"}] and
# "unasked" [{"household", "tile", "size", "type", "day", "home"}], what GroundQuarrels reads.

const ACTION: String = "stake"
const HOME: String = "house"
const FIRST_WORK: Array[String] = ["farm", "woodcutter", "fisher", "hunter", "herder", "toolmaker"]
const NOWHERE: Vector2i = Vector2i(-1, -1)
const KEPT: int = 12

static func get_list(city: City, key: String) -> Array:
	# A town never asked who plans it keeps nothing here: founding must stay empty, or it would count as asked (WhoPlans.is_on).
	return [] if city.founding.is_empty() else city.founding.get_or_add(key, [])

# --- Stakes ------------------------------------------------------------------------------------------------------

# What can be staked now, as proper types: a home, the first trades, and common works once the town can commission them.
static func get_kinds(city: City) -> Array[String]:
	var kinds: Array[String] = [HOME]
	var offered: Array[String] = FamilyInitiative.get_occupations(city)
	for work: String in FIRST_WORK:
		if offered.has(work):
			kinds.append(work)
	# Where the player builds, whatever else a family has asked for.
	if FounderBuilds.is_on(city):
		for asked: Dictionary in get_list(city, "asks"):
			var base: String = BuildingTiers.get_base_type(asked["type"])
			if not asked["home"] and not kinds.has(base):
				kinds.append(base)
	if TownCommissions.is_on(city) and GrowingMenus.is_open(city, GrowingMenus.WORKS):
		kinds.append_array(TownCommissions.get_works(city))
	return kinds

static func is_common(kind: String) -> bool:
	return TownCommissions.WORKS.has(kind)

# What would stand there: homes as homes, work as the hand work it begins as.
static func get_built_type(kind: String) -> String:
	if kind == HOME or is_common(kind):
		return kind
	var hand: String = BuildingTiers.get_hand_work_type(kind)
	return kind if hand == "" else hand

static func check(city: City, kind: String, tile: Vector2i) -> Dictionary:
	if FounderBuilds.is_on(city) and not is_common(kind):
		return FounderBuilds.check(city, kind, tile)
	if kind == HOME:
		return city.construction.validate(TownConstruction.PLOT, tile)
	if is_common(kind):
		if get_waiting_work(city, kind).is_empty() and TownCommissions.count_open(city) >= EconomyBalance.COMMISSIONS_OPEN_MAX:
			return {"is_valid": false, "message": "The town has as many common works under way as it can manage"}
		return city.construction.validate(kind, tile)
	# Work may be staked on land set aside for homes: the stake is the player's later word.
	return city.construction.placement.validate(city, city.local_map, get_built_type(kind), tile, false)

static func put(city: City, kind: String, tile: Vector2i) -> bool:
	if not WhoPlans.is_planned(city) or check(city, kind, tile)["is_valid"] != true:
		return false
	if FounderBuilds.is_on(city) and not is_common(kind):
		return FounderBuilds.put(city, kind, tile) != null
	if kind == HOME:
		if city.construction.designate_plot(tile) < 0:
			return false
	elif is_common(kind):
		var record: Dictionary = get_waiting_work(city, kind)
		if record.is_empty():
			record = TownCommissions.commission(city, kind, TownCommissions.ANYWHERE)
		if record.is_empty():
			return false
		place_work(record, tile, "where you staked it")
		return true
	else:
		var type: String = get_built_type(kind)
		var stake: Dictionary = {"id": int(city.founding.get("next", 0)), "type": type, "tile": tile, "size": city.construction.get_size(type), "day": city.construction.day}
		city.founding["next"] = int(stake["id"]) + 1
		for each: Vector2i in TownLogistics.footprint(tile, stake["size"]):
			HomeSites.mark(city, each, each, HomeSites.LAND_NONE)
		get_list(city, "stakes").append(stake)
		hold(city, stake, true)
	hear_asks(city)
	return true

static func hold(city: City, stake: Dictionary, held: bool) -> void:
	city.construction.set_occupied(TownLogistics.footprint(stake["tile"], stake["size"]), held)
	city.logistics.mark_layout_changed()

# Whether the player has staked anything yet, or a family has built.
static func has_begun(city: City) -> bool:
	return not get_list(city, "stakes").is_empty() or not city.construction.plots.is_empty() or int(city.founding["sites"]["planned"]) + int(city.founding["sites"]["own"]) > 0

# The stake on a tile no one has begun to build on: {"kind", "tile", "size", "id"}, {} where there is none.
static func get_at(city: City, tile: Vector2i) -> Dictionary:
	if not WhoPlans.is_planned(city):
		return {}
	if FounderBuilds.is_on(city):
		var project: ConstructionProject = FounderBuilds.get_unbegun(city, tile)
		if project != null:
			return {"kind": BuildingTiers.get_base_type(project.building_type), "tile": project.tile, "size": project.size, "id": project.id, "project": project}
	var plot: Variant = city.construction.get_plot_at(tile)
	if plot != null and int(plot["project_id"]) < 0:
		return {"kind": HOME, "tile": plot["tile"], "size": plot["size"], "id": int(plot["id"])}
	for stake: Dictionary in get_list(city, "stakes"):
		if Rect2i(stake["tile"], stake["size"]).has_point(tile):
			return {"kind": BuildingTiers.get_base_type(stake["type"]), "tile": stake["tile"], "size": stake["size"], "id": int(stake["id"])}
	return {}

# Ground staked for work, or marked for it by a family, stays out of land marked for homes, or no one could build there.
static func is_staked_for_work(city: City, tile: Vector2i) -> bool:
	if GroundMarks.get_marks(city).any(func(mark: Dictionary) -> bool: return not mark["home"] and Rect2i(mark["tile"], mark["size"]).has_point(tile)):
		return true
	return city.founding.get("stakes", []).any(func(stake: Dictionary) -> bool: return Rect2i(stake["tile"], stake["size"]).has_point(tile))

static func pull_up(city: City, tile: Vector2i) -> bool:
	var found: Dictionary = get_at(city, tile)
	if found.is_empty():
		return false
	if found.has("project"):
		FounderBuilds.call_off(city, found["project"])
		return true
	if found["kind"] == HOME:
		return city.construction.remove_plot(int(found["id"]))
	for stake: Dictionary in get_list(city, "stakes"):
		if int(stake["id"]) == int(found["id"]):
			hold(city, stake, false)
			get_list(city, "stakes").erase(stake)
			return true
	return false

# The families plan from here on: work stakes come up. A plot is still land for a home, and stays.
static func clear(city: City) -> void:
	for stake: Dictionary in get_list(city, "stakes"):
		hold(city, stake, false)
	city.founding["stakes"] = []
	city.founding["asks"] = []
	for record: Dictionary in TownCommissions.get_open(city):
		if record.erase("asked"):
			record["tried_day"] = -1

# --- What a family makes of them ---------------------------------------------------------------------------------

# How much worse ground a family puts up with, by its beliefs, against EconomyBalance's tiles.
static func get_patience(household: Household) -> float:
	return clampf(1.0 + EconomyBalance.STAKE_PATIENCE * WhoPlans.get_view(household), 0.4, 1.6)

static func is_headstrong(household: Household) -> bool:
	return WhoPlans.get_view(household) < 0

static func suits(household: Household, found: Dictionary) -> bool:
	return not found.is_empty() and float(found["loss"]) <= EconomyBalance.STAKE_REFUSED * get_patience(household)

# The home stake it likes best, against its own favourite: {"tile", "loss" (tiles of walk it is worse by), "why"}, {} with none.
static func find_home_stake(city: City, household: Household, home_type: String, favourite: Dictionary = {}) -> Dictionary:
	var open: Array = city.construction.get_open_plots()
	if open.is_empty():
		return {}
	if favourite.is_empty():
		favourite = HomeSites.choose(city, household, home_type)
	if (favourite["tile"] as Vector2i).x >= 0 and city.construction.get_open_plot_at(favourite["tile"]) != null:
		return {"tile": favourite["tile"], "loss": 0.0, "why": ""}
	var context: Dictionary = HomeSites.get_context(city, household)
	var best: Dictionary = {}
	for plot: Dictionary in open:
		var terms: Array = HomeSites.get_terms(city, household, plot["tile"], context, true)
		if terms.is_empty():
			continue
		var loss: float = FamilyInitiative.sum(favourite["terms"]) - FamilyInitiative.sum(terms)
		if best.is_empty() or loss < float(best["loss"]):
			best = {"tile": plot["tile"], "loss": loss, "why": find_worst(favourite["terms"], terms)}
	return best

# What is most against one site beside another, in the family's words.
static func find_worst(liked: Array, offered: Array) -> String:
	var most: float = 0.0
	var why: String = ""
	for term: Dictionary in offered:
		var worse: float = HomeSites.get_factor(liked, term["factor"]) - HomeSites.get_factor(offered, term["factor"])
		if worse > most:
			most = worse
			why = str(term["against"])
	return why

# The same for work, with `favourite` the ground it would have chosen (FamilyInitiative.choose_site).
static func find_work_stake(city: City, household: Household, type: String, favourite: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var liked: Dictionary = {} if favourite.x < 0 else FamilyInitiative.weigh_site(city, household, type, favourite)
	for stake: Dictionary in get_list(city, "stakes"):
		if stake["type"] != type:
			continue
		var offered: Dictionary = FamilyInitiative.weigh_site(city, household, type, stake["tile"])
		var loss: float = 0.0
		var why: String = ""
		var most: float = 0.0
		for part: String in liked:
			# One still in a tent will build its home by its work, not the other way round.
			if part == "home" and household.residence_building_id < 0 and city.construction.get_home_project_for(household.id) == null:
				continue
			var worse: float = float(offered[part]) - float(liked[part])
			loss += worse
			if worse > most:
				most = worse
				why = WORK_AGAINST[part] if part != "heart" else "too far from the middle of town for them" if FamilyInitiative.has(household, "town_loving") else "too near the middle of town for them"
		if best.is_empty() or loss < float(best["loss"]):
			best = {"tile": stake["tile"], "loss": loss, "why": why, "id": int(stake["id"])}
	return best

const WORK_AGAINST: Dictionary = {"home": "far from where they live", "store": "far from the stores", "land": "poor land for the work"}

# A place is marked for this work: a reason to take it up, less than the town's own backing.
static func add_staked_term(city: City, occupation: String, own: Building, terms: Array) -> void:
	if own == null and WhoPlans.is_planned(city) and get_list(city, "stakes").any(func(stake: Dictionary) -> bool: return BuildingTiers.get_base_type(stake["type"]) == occupation):
		FamilyInitiative.add(terms, EconomyBalance.STAKE_PULL, "a place is staked for it")

# --- Building ----------------------------------------------------------------------------------------------------

# A family may be asking about a home and about its work at once, never twice about either.
static func get_ask(city: City, household_id: int, is_home: bool) -> Dictionary:
	for asked: Dictionary in get_list(city, "asks"):
		if int(asked["household"]) == household_id and bool(asked["home"]) == is_home:
			return asked
	return {}

static func is_asking(city: City, household: Household, is_home: bool) -> bool:
	return WhoPlans.is_planned(city) and not get_ask(city, household.id, is_home).is_empty()

# Work families mean to take up and are asking a place for. The town counts it as taken, like work being built: left out,
# every family of a new camp answered the same want at once, and planned towns starved with three woodcutters and one field.
static func get_asked_work(city: City, activity: String) -> Array:
	# Where the families plan, what they have marked a place for (GroundMarks) counts the same.
	var waiting: Array = get_list(city, "asks") if WhoPlans.is_planned(city) else GroundMarks.get_marks(city)
	return waiting.filter(func(asked: Dictionary) -> bool: return not asked["home"] and FamilyInitiative.get_activity(asked["type"]) == activity and city.get_household_by_id(int(asked["household"])) != null)

static func get_reach(city: City, asked: Dictionary) -> float:
	return 1.0 if (asked["tile"] as Vector2i).x < 0 else city.land.get_reach_factor_at(asked["type"], asked["tile"], city.construction.get_size(asked["type"]))

static func count_asked_today(city: City) -> int:
	return get_list(city, "asks").filter(func(ask: Dictionary) -> bool: return not ask["home"] and int(ask["day"]) == city.construction.day).size() if WhoPlans.is_planned(city) else 0

static func is_pace_full(city: City) -> bool:
	return get_list(city, "begun").filter(func(day: int) -> bool: return city.construction.day - day < FamilyDevelopment.INTERVAL_DAYS).size() >= FamilyDevelopment.MAX_PROJECTS_PER_PASS

# FamilyDevelopment.claim_plot, where the player plans. Null while it asks, or waits its turn.
static func seek_home(city: City, household: Household, home_type: String, for_itself: bool, may_ask: bool = true) -> ConstructionProject:
	if is_asking(city, household, true) or is_pace_full(city):
		return null
	var favourite: Dictionary = HomeSites.choose(city, household, home_type)
	if (favourite["tile"] as Vector2i).x >= 0 and GroundQuarrels.take_promise(city, household):
		WhoPlans.note_site(city, false)
		note_begun(city)
		return FamilyDevelopment.build_home(city, household, home_type, favourite["tile"], for_itself)
	var found: Dictionary = find_home_stake(city, household, home_type, favourite)
	if suits(household, found):
		var project: ConstructionProject = build_home(city, household, home_type, for_itself, found)
		if project != null:
			note_begun(city)
		return project
	if may_ask:
		ask(city, household, home_type, true, for_itself, favourite["tile"], shorten(city, household, favourite), found)
		note_begun(city)
	return null

static func note_begun(city: City) -> void:
	var begun: Array = get_list(city, "begun")
	begun.append(city.construction.day)
	while begun.size() > KEPT:
		begun.pop_front()

static func build_home(city: City, household: Household, home_type: String, for_itself: bool, found: Dictionary) -> ConstructionProject:
	var project: ConstructionProject = FamilyDevelopment.build_home(city, household, home_type, found["tile"], for_itself)
	if project != null:
		household.home_site_note = "%s builds its home where you staked it%s" % [city.get_household_label(household.id), ", though it is " + str(found["why"]) if float(found["loss"]) >= EconomyBalance.STAKE_POOR and str(found["why"]) != "" else ""]
		household.home_site_day = city.construction.day
		household.home_site_obstacle = ""
		FamilyInitiative.note(city, household, household.home_site_note)
		feel(city, household, found, true, project)
	return project

# FamilyInitiative.take_up_work, for the work it has settled on. Null while it asks.
static func seek_work(city: City, household: Household, type: String, favourite: Vector2i) -> ConstructionProject:
	if favourite.x >= 0 and GroundQuarrels.take_promise(city, household):
		WhoPlans.note_site(city, false)
		return city.construction.request_building(type, favourite, ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id)
	var found: Dictionary = find_work_stake(city, household, type, favourite)
	if suits(household, found):
		return build_work(city, household, type, found)
	ask(city, household, type, false, true, favourite, describe_site(city, household, type, favourite), found)
	return null

static func build_work(city: City, household: Household, type: String, found: Dictionary) -> ConstructionProject:
	for stake: Dictionary in get_list(city, "stakes"):
		if int(stake["id"]) != int(found["id"]):
			continue
		hold(city, stake, false)
		var project: ConstructionProject = city.construction.request_building(type, stake["tile"], ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id)
		if project == null:
			hold(city, stake, true)
			return null
		get_list(city, "stakes").erase(stake)
		feel(city, household, found, false, project)
		return project
	return null

# It took ground of the player's choosing: worse than its own by much, it says so and remembers.
static func feel(city: City, household: Household, found: Dictionary, is_home: bool, project: ConstructionProject = null) -> void:
	WhoPlans.note_site(city, true)
	if float(found["loss"]) < EconomyBalance.STAKE_POOR * get_patience(household):
		if float(found["loss"]) < 1.0 and not get_list(city, "suited").has(household.id):
			get_list(city, "suited").append(household.id)
		return
	city.social.adjust_trust(household, -EconomyBalance.STAKE_POOR_TRUST, "poor ground")
	HouseholdMemory.remember(city, household, "poor_ground", "We were given ground %s for our %s" % [found["why"] if str(found["why"]) != "" else "we would not have chosen", "home" if is_home else "work"], null, 1.0, [] as Array[String])
	keep(city, "grounds", {"household": household.id, "tile": found["tile"], "loss": float(found["loss"]), "why": str(found["why"]), "day": city.construction.day, "home": is_home}.merged(describe_project(project)))

static func describe_project(project: ConstructionProject) -> Dictionary:
	return {} if project == null else {"project": project.id, "size": project.size, "type": project.building_type}

static func keep(city: City, key: String, record: Dictionary) -> void:
	var list: Array = get_list(city, key)
	list.append(record)
	while list.size() > KEPT:
		list.pop_front()

# --- Asking where ------------------------------------------------------------------------------------------------

# `found`: the best stake, if there was one, which it won't take.
static func ask(city: City, household: Household, type: String, is_home: bool, itself: bool, tile: Vector2i, why: String, found: Dictionary) -> void:
	get_list(city, "asks").append({"household": household.id, "type": type, "home": is_home, "itself": itself, "tile": tile, "why": why, "day": city.construction.day, "refused": str(found.get("why", "")) if not found.is_empty() else "", "had_stake": not found.is_empty()})
	city.founding["asked"] = int(city.founding.get("asked", 0)) + 1

# True once: the first time any family is asking.
static func take_first_ask(city: City) -> bool:
	if city == null or not WhoPlans.is_planned(city) or bool(city.founding.get("slowed", false)) or get_list(city, "asks").is_empty():
		return false
	city.founding["slowed"] = true
	return true

# Work that feeds the town can't wait long for a word, and going ahead with it unasked is held against no one.
static func is_pressing(asked: Dictionary) -> bool:
	return not asked["home"] and not asked.has("work") and FamilyInitiative.get_activity(asked["type"]) == TownInfluence.ACTIVITY_FOOD

static func get_days_left(city: City, asked: Dictionary) -> int:
	if asked.has("work"):
		return int(asked["day"]) + EconomyBalance.STAKE_ASK_DAYS - city.construction.day
	if is_pressing(asked):
		return int(asked["day"]) + (EconomyBalance.BUILDER_ASK_DAYS_FOOD if FounderBuilds.is_on(city) else EconomyBalance.STAKE_ASK_DAYS_FOOD) - city.construction.day
	var household: Household = city.get_household_by_id(int(asked["household"]))
	if FounderBuilds.is_on(city):
		return int(asked["day"]) + (EconomyBalance.BUILDER_ASK_DAYS_HEADSTRONG if household != null and is_headstrong(household) else EconomyBalance.BUILDER_ASK_DAYS) - city.construction.day
	var wait: int = EconomyBalance.STAKE_ASK_DAYS_HEADSTRONG if household != null and is_headstrong(household) and not GroundQuarrels.was_told(city, household) else EconomyBalance.STAKE_ASK_DAYS
	return int(asked["day"]) + maxi(2, wait - GroundQuarrels.get_haste(city)) - city.construction.day

# Whether the family still wants what it asked for.
static func still_wants(city: City, asked: Dictionary) -> bool:
	var household: Household = city.get_household_by_id(int(asked["household"]))
	if household == null:
		return false
	if not asked["home"]:
		return FamilyInitiative.get_holding(city, household) == null and not city.construction.is_promised_to_workplace(household.id)
	if city.construction.get_home_project_for(household.id) != null:
		return false
	return household.housing_status != Household.RESIDENCE_HOUSED if asked["itself"] else city.get_empty_house_building_ids().is_empty() and household.can_form_new_family()

# Each asking family looks at what is staked now.
static func hear_asks(city: City) -> void:
	for asked: Dictionary in get_list(city, "asks").duplicate():
		if not still_wants(city, asked):
			get_list(city, "asks").erase(asked)
			continue
		var household: Household = city.get_household_by_id(int(asked["household"]))
		look_again(city, household, asked)
		var found: Dictionary = {}
		if asked["home"]:
			found = find_home_stake(city, household, asked["type"])
		else:
			found = find_work_stake(city, household, asked["type"], asked["tile"])
		if not suits(household, found):
			asked["had_stake"] = not found.is_empty()
			asked["refused"] = str(found.get("why", ""))
			continue
		var project: ConstructionProject = build_home(city, household, asked["type"], asked["itself"], found) if asked["home"] else build_work(city, household, asked["type"], found)
		if project != null:
			get_list(city, "asks").erase(asked)
			open_work(city, household, asked, project)
			lose_spot(city, asked, project)

# As FamilyInitiative.take_up_work does for a family that didn't have to ask.
static func open_work(city: City, household: Household, asked: Dictionary, project: ConstructionProject) -> void:
	if not asked["home"]:
		city.influence.workplaces_opened += 1
		FamilyInitiative.use_first_claim(city, household, project)

# Its favourite spot is taken, or it had none: it looks for another.
static func look_again(city: City, household: Household, asked: Dictionary) -> void:
	if (asked["tile"] as Vector2i).x >= 0 and city.construction.validate(asked["type"], asked["tile"])["is_valid"] == true:
		return
	if asked["home"]:
		var choice: Dictionary = HomeSites.choose(city, household, asked["type"])
		asked["tile"] = choice["tile"]
		asked["why"] = shorten(city, household, choice)
	else:
		asked["tile"] = FamilyInitiative.choose_site(city, household, asked["type"])
		asked["why"] = describe_site(city, household, asked["type"], asked["tile"])

# HomeSites' note without who says it: "close to its work and near its kin".
static func shorten(city: City, household: Household, choice: Dictionary) -> String:
	return str(choice["note"]).trim_prefix(city.get_household_label(household.id) + " chose ").trim_prefix("a site ") if (choice["tile"] as Vector2i).x >= 0 else ""

# It builds where it wanted: agreed to by the player, or tired of waiting.
static func build_own(city: City, asked: Dictionary, agreed: bool) -> bool:
	var household: Household = city.get_household_by_id(int(asked["household"]))
	var type: String = asked["type"]
	look_again(city, household, asked)
	var tile: Vector2i = asked["tile"]
	get_list(city, "asks").erase(asked)
	if tile.x < 0:
		return false
	var project: ConstructionProject = FamilyDevelopment.build_home(city, household, type, tile, asked["itself"]) if asked["home"] else city.construction.request_building(type, tile, ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id)
	if project == null:
		return false
	WhoPlans.note_site(city, false, agreed)
	open_work(city, household, asked, project)
	lose_spot(city, asked, project)
	FamilyInitiative.note(city, household, "Built where it wanted, %s" % ("with your word" if agreed else "since no one answered"))
	if not agreed and not is_pressing(asked) and is_headstrong(household) and not GroundQuarrels.was_told(city, household):
		keep(city, "unasked", {"household": household.id, "tile": tile, "size": project.size, "type": type, "day": city.construction.day, "home": bool(asked["home"]), "project": project.id, "had_stake": bool(asked["had_stake"])})
	return true

# `asked` has ground now. Others who asked for the same ground won't have it, and it may be that this one lost its own spot
# so: that is remembered as poor ground, with whose word gave it away.
static func lose_spot(city: City, asked: Dictionary, project: ConstructionProject) -> void:
	for other: Dictionary in get_list(city, "asks"):
		if bool(other["home"]) and Rect2i(project.tile, project.size).has_point(other["tile"]) and not other.has("lost_to"):
			other["lost_to"] = int(asked["household"])
	var winner: Household = city.get_household_by_id(int(asked.get("lost_to", -1)))
	var household: Household = city.get_household_by_id(int(asked["household"]))
	if winner == null or HouseholdMemory.is_kin(household, winner) or get_list(city, "grounds").any(func(record: Dictionary) -> bool: return int(record["household"]) == household.id):
		return
	city.social.adjust_trust(household, -EconomyBalance.STAKE_POOR_TRUST, "the spot it asked for given away")
	HouseholdMemory.remember(city, household, "poor_ground", "The spot we asked for was given to %s" % city.get_household_label(winner.id), winner, 1.0, [] as Array[String])
	keep(city, "grounds", {"household": household.id, "tile": project.tile, "loss": EconomyBalance.STAKE_POOR, "why": "", "day": city.construction.day, "home": true, "winner": winner.id}.merged(describe_project(project)))

static func agree(city: City, household_id: int, is_home: bool) -> void:
	var asked: Dictionary = get_ask(city, household_id, is_home)
	if not asked.is_empty() and still_wants(city, asked):
		build_own(city, asked, true)
	else:
		get_list(city, "asks").erase(asked)
	hear_asks(city)

# --- Common works ------------------------------------------------------------------------------------------------

# The town's common works have no family to ask where, so the one that would site it asks for the town (TownCommissions.site),
# as families do for themselves: "asked" {"tile", "why", "siter", "day"} in the commission's record, and its answer "spot".
static func asks_for_work(city: City, record: Dictionary, siter: Household, chosen: Dictionary) -> bool:
	if not WhoPlans.is_planned(city) or record.has("spot"):
		return false
	if not record.has("asked"):
		record["asked"] = {"tile": chosen["tile"], "why": str(chosen["note"]), "siter": siter.id, "day": city.construction.day}
	return true

static func place_work(record: Dictionary, tile: Vector2i, note: String) -> void:
	record["spot"] = tile
	record["spot_note"] = note
	record["tried_day"] = -1
	record.erase("asked")

# The commission of this kind that waits to hear where, {} for none.
static func get_waiting_work(city: City, kind: String) -> Dictionary:
	for record: Dictionary in TownCommissions.get_open(city):
		if str(record["work"]) == kind and str(record["state"]) == TownCommissions.WAITING and not record.has("spot"):
			return record
	return {}

static func agree_work(city: City, id: int) -> void:
	var record: Dictionary = TownCommissions.get_record(city, id)
	if record.has("asked"):
		place_work(record, record["asked"]["tile"], record["asked"]["why"])

# Whoever asks where, first come first heard: families for their own ground, then the town's works, in the same words
# ("work" is the commission's id).
static func get_asking(city: City) -> Array:
	var asking: Array = get_list(city, "asks").duplicate()
	for record: Dictionary in TownCommissions.get_open(city):
		if record.has("asked"):
			var asked: Dictionary = record["asked"]
			asking.append({"work": int(record["id"]), "type": str(record["work"]), "home": false, "itself": false, "tile": asked["tile"], "why": asked["why"], "day": asked["day"], "household": asked["siter"], "refused": ""})
	return asking

static func hear_works(city: City) -> void:
	for record: Dictionary in TownCommissions.get_open(city):
		if not record.has("asked"):
			continue
		if city.construction.validate(str(record["work"]), record["asked"]["tile"])["is_valid"] != true:
			record.erase("asked")
			record["tried_day"] = -1
		elif city.construction.day - int(record["asked"]["day"]) >= EconomyBalance.STAKE_ASK_DAYS:
			agree_work(city, int(record["id"]))

# --- The day -----------------------------------------------------------------------------------------------------

# After families have looked at their homes and work (City.get_day_parts).
static func get_parts(city: City) -> Array:
	if not WhoPlans.is_planned(city):
		return []
	var parts: Array = [hear_works.bind(city), FounderBuilds.look.bind(city), SentFor.advance_day.bind(city), hear_asks.bind(city), func() -> void:
		for asked: Dictionary in get_list(city, "asks").duplicate():
			if get_days_left(city, asked) <= 0:
				build_own(city, asked, false)]
	# A home stake doesn't wait for the week's look: whoever needs a home comes to see it.
	if not city.construction.get_open_plots().is_empty():
		parts.append_array(DayRunner.each(city.households, func(household: Household) -> void:
			if household.housing_status != Household.RESIDENCE_HOUSED and city.construction.get_home_project_for(household.id) == null:
				seek_home(city, household, FamilyDevelopment.choose_home_type(city, household), true, false)))
	return parts

# --- For the player ----------------------------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	match str(option.get("do", "")):
		"agree":
			if option.has("work"):
				agree_work(city, int(option["work"]))
			else:
				agree(city, int(option["household"]), bool(option["home"]))
		"build":
			var asked: Dictionary = get_ask(city, int(option["household"]), false)
			if not asked.is_empty():
				FounderBuilds.build_for(city, asked)
		"pay":
			FounderBuilds.set_paid(city, not bool(city.founding.get("paid", false)))
		"terms":
			FounderBuilds.set_terms(city, str(option["terms"]))
		"agree_all":
			for asked: Dictionary in get_list(city, "asks").duplicate():
				agree(city, int(asked["household"]), asked["home"])
			for record: Dictionary in TownCommissions.get_open(city):
				agree_work(city, int(record["id"]))

# In the words of the marks, not of the hand work each begins as.
const WORDS: Dictionary = {HOME: "a home", "farm": "a field", "woodcutter": "a woodcutter's place", "fisher": "a fishing place", "hunter": "a hunting lodge", "herder": "a fold", "toolmaker": "a toolmaker's place"}

static func name_kind(kind: String) -> String:
	return str(WORDS.get(kind, FamilyInitiative.describe_type(kind)))

static func name_type(asked: Dictionary) -> String:
	if asked.has("work"):
		return "the town's " + BuildingTiers.get_display_name(asked["type"]).to_lower()
	return "a home for our grown child" if asked["home"] and not asked["itself"] else name_kind(HOME if asked["home"] else BuildingTiers.get_base_type(asked["type"]))

static func describe_site(city: City, household: Household, type: String, tile: Vector2i) -> String:
	if tile.x < 0:
		return ""
	var weighed: Dictionary = FamilyInitiative.weigh_site(city, household, type, tile)
	if float(weighed["land"]) < -1.0:
		return "good land for it"
	return "close to where they live" if float(weighed["home"]) <= float(weighed["store"]) else "close to the stores"

# What the ground under the player's hand is worth, before it is staked: who of those without a home would like to live there and
# what the others have against it, or what the land gives the work. `favourites` {household id: HomeSites.choose} is the caller's
# to keep while nothing changes.
static func describe_ground(city: City, kind: String, tile: Vector2i, favourites: Dictionary) -> String:
	if is_common(kind):
		return ""
	if kind != HOME:
		var type: String = get_built_type(kind)
		var size: Vector2i = city.construction.get_size(type)
		var worth: float = FamilyInitiative.get_site_reach(city, type, tile, size) if TownLand.get_reach_kind(type) != "" else city.land.get_fertility_at(tile, size) if kind == Building.BUILDING_FARM else -1.0
		var land: String = "" if worth < 0.0 else "Good land for it" if worth >= GOOD_LAND else "Middling land for it" if worth >= POOR_LAND else "Poor land for it"
		var stores: Array[Vector2i] = city.logistics.get_store_tiles()
		var is_far: bool = not stores.is_empty() and HomeSites.nearest(Vector2(TownLogistics.center_tile(tile, size)), stores) >= EconomyBalance.STAKE_POOR
		if land == "":
			return "Far from the stores." if is_far else "Close to the stores."
		return land + (", but far from the stores." if is_far else ", close to the stores.")
	var glad: Array[String] = []
	var against: Array[String] = []
	var gladdest: Household = null
	var least: float = INF
	for household: Household in city.households:
		if household.housing_status == Household.RESIDENCE_HOUSED or city.construction.get_home_project_for(household.id) != null:
			continue
		if not favourites.has(household.id):
			favourites[household.id] = HomeSites.choose(city, household, FamilyDevelopment.choose_home_type(city, household))
		var favourite: Dictionary = favourites[household.id]
		var terms: Array = HomeSites.get_terms(city, household, tile, HomeSites.get_context(city, household), true)
		if (favourite["tile"] as Vector2i).x < 0 or terms.is_empty():
			continue
		var name: String = city.get_household_label(household.id)
		if FamilyInitiative.sum(favourite["terms"]) - FamilyInitiative.sum(terms) < EconomyBalance.STAKE_POOR * get_patience(household):
			var loss: float = FamilyInitiative.sum(favourite["terms"]) - FamilyInitiative.sum(terms)
			if loss < least:
				least = loss
				gladdest = household
				glad.push_front(name)
			else:
				glad.append(name)
		else:
			against.append("%s: %s" % [name, find_worst(favourite["terms"], terms)])
	var parts: Array[String] = []
	if not glad.is_empty():
		parts.append("%s would live here gladly." % (glad[0] if glad.size() == 1 else "%s and %s" % [glad[0], glad[1]] if glad.size() == 2 else "%s and %d others" % [glad[0], glad.size() - 1]))
		# The first of them is the one it would go to (FounderBuilds.find_resident).
		if FounderBuilds.is_on(city) and NextDoor.describe(city, gladdest, tile) != "":
			parts.append(NextDoor.describe(city, gladdest, tile))
	# What stands against a place matters where no one wants it.
	elif not against.is_empty():
		parts.append(against[0] + ".")
	return " ".join(parts)

const GOOD_LAND: float = 0.9
const POOR_LAND: float = 0.6

# Who means to take a stake, or why no one will.
static func describe(city: City, stake: Dictionary) -> String:
	return describe_home(city, stake) if stake["kind"] == HOME else describe_work(city, stake)

static func describe_home(city: City, stake: Dictionary) -> String:
	var refusing: String = ""
	var needing: int = 0
	for household: Household in city.households:
		if household.housing_status == Household.RESIDENCE_HOUSED or city.construction.get_home_project_for(household.id) != null:
			continue
		needing += 1
		var found: Dictionary = find_home_stake(city, household, FamilyDevelopment.choose_home_type(city, household))
		if found.is_empty() or found["tile"] != stake["tile"]:
			continue
		if suits(household, found):
			return "%s means to build here%s." % [city.get_household_label(household.id), ", though it is " + str(found["why"]) if float(found["loss"]) >= EconomyBalance.STAKE_POOR * get_patience(household) and str(found["why"]) != "" else ""]
		refusing = "%s won't build here: %s." % [city.get_household_label(household.id), found["why"]]
	if refusing != "":
		return refusing
	if needing == 0:
		return "Every family has a home. It waits for the next that needs one."
	return "Others of your stakes will be taken first. %d famil%s still need%s a home." % [needing, "y" if needing == 1 else "ies", "s" if needing == 1 else ""]

static func describe_work(city: City, stake: Dictionary) -> String:
	var others: String = ""
	var type: String = get_built_type(stake["kind"])
	for household: Household in city.households:
		if household.labor_capacity <= 0 or household.assigned_workers > 0 or FamilyInitiative.get_holding(city, household) != null or city.construction.is_promised_to_workplace(household.id):
			continue
		var first: String = FamilyInitiative.get_first_choice(city, household)
		if first != stake["kind"]:
			others = "No one means to take this up. %s would rather have %s." % [city.get_household_label(household.id), name_kind(first)] if first != "" else others
			continue
		var found: Dictionary = find_work_stake(city, household, type, FamilyInitiative.choose_site(city, household, type))
		if not found.is_empty() and found["tile"] == stake["tile"]:
			return "%s means to work here." % city.get_household_label(household.id) if suits(household, found) else "%s won't work here: %s." % [city.get_household_label(household.id), found["why"]]
	return others if others != "" else "Every family has work. It waits for the next that looks for some."
