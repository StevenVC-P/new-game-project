class_name FounderBuilds
extends RefCounted

# The player builds the town (docs/FOUNDER_BUILDS.md; owner, 2026-12-31): workplaces and houses go up where they are placed,
# paid from the community's store, and the town owns them. Nobody is assigned. A family without work, or working by hand,
# takes a place up if it wants that work on the terms offered, and keeps those terms while it works there. One with no place
# to suit it asks for one (FoundingStakes' asks), and in the end makes do on its own ground.
#
# In City.founding, where the planner is WhoPlans.BUILDER: "terms" (offered from now on) and "places" [{"project" (while it is
# built, else -1), "building" (-1 till it stands), "day", "household" and "terms" (who took it up, and on what), "since" (the
# day it began to work there, -1 before)}], "built_day" (when something was last placed) and
# "paid" (the town pays for hands).

const HOME: String = "house"
const ROAD: String = "road"
const FREE: String = "free"
const SHARE: String = "share"
const HEAVY: String = "heavy"
const BUY: String = "buy"
const TERMS: Array[String] = [FREE, SHARE, HEAVY, BUY]
# What the player is offered. The heavy part is out (matched runs, 2026-12-31): it left no more in the store than the usual
# part, and fewer came and trusted the town. Towns and families already on it keep it.
const OFFERED: Array[String] = [FREE, SHARE, BUY]
const TERMS_NAMES: Dictionary = {FREE: "First year free", SHARE: "The town's part", HEAVY: "A heavy part", BUY: "Theirs to buy"}

static func is_on(city: City) -> bool:
	return WhoPlans.is_built(city)

static func get_places(city: City) -> Array:
	return city.founding.get("places", [])

static func get_terms(city: City) -> String:
	return str(city.founding.get("terms", SHARE))

static func set_terms(city: City, terms: String) -> void:
	if TERMS.has(terms):
		city.founding["terms"] = terms

# The town's own place behind a building, {} for one a family built or bought.
static func get_place(city: City, building: Building) -> Dictionary:
	if building == null or building.id < 0:
		return {}
	for place: Dictionary in get_places(city):
		if int(place["building"]) == building.id:
			return place
	return {}

static func get_place_of(city: City, project: ConstructionProject) -> Dictionary:
	for place: Dictionary in get_places(city):
		if int(place["project"]) == project.id:
			return place
	return {}

# --- Building ----------------------------------------------------------------------------------------------------

static func get_cost(city: City, kind: String) -> Dictionary:
	return LineNeeds.add_to_cost(city, kind, EconomyBalance.get_build_cost(kind, city.influence.build_material)) if kind != HOME else EconomyBalance.get_build_cost(kind, city.influence.build_material)

static func check(city: City, kind: String, tile: Vector2i) -> Dictionary:
	if kind == HOME:
		return find_way(city, put_plainly(city, city.construction.validate(HOME, tile), tile, HOME), tile, HOME)
	var needs: Array = LineNeeds.get_options(kind)
	if LineNeeds.is_locked(city, needs):
		return {"is_valid": false, "message": "It takes %s, which the town can't get yet" % LineNeeds.describe(needs)}
	return find_way(city, put_plainly(city, city.construction.placement.validate(city, city.local_map, kind, tile, false), tile, kind), tile, kind)

# Ground no one can carry timber to: a blind player's field stood across the river all year, waiting.
static func find_way(city: City, checked: Dictionary, tile: Vector2i, kind: String) -> Dictionary:
	if checked["is_valid"] == true and city.construction.is_out_of_reach(tile + city.construction.get_size(kind) / 2):
		return {"is_valid": false, "message": "No one can get there from the store"}
	return checked

# What is in the way, by name.
static func put_plainly(city: City, checked: Dictionary, tile: Vector2i, kind: String) -> Dictionary:
	if checked["is_valid"] == true:
		return checked
	match str(checked["message"]):
		"Blocked terrain":
			for each: Vector2i in TownLogistics.footprint(tile, city.construction.get_size(kind)):
				if not city.construction.is_inside(each):
					continue
				var ground: Dictionary = city.local_map[each.y][each.x]
				if ground["type"] == "water":
					return {"is_valid": false, "message": "Not on water"}
				if ground["has_trees"] == true:
					return {"is_valid": false, "message": "There are trees in the way. It goes on open ground%s" % (", at the edge of the woods" if kind in ["woodcutter", "hunter"] else "")}
			return {"is_valid": false, "message": "The ground is too rough here"}
		"Occupied tiles":
			return {"is_valid": false, "message": "Something stands in the way"}
		"Road":
			return {"is_valid": false, "message": "The road runs here"}
	return checked

# What is placed waits for its materials, so more can be ordered than the store holds today.
static func put(city: City, kind: String, tile: Vector2i) -> ConstructionProject:
	if not is_on(city) or check(city, kind, tile)["is_valid"] != true:
		return null
	if kind != HOME:
		for each: Vector2i in TownLogistics.footprint(tile, city.construction.get_size(kind)):
			HomeSites.mark(city, each, each, HomeSites.LAND_NONE)
	var project: ConstructionProject = city.construction.request_building(kind, tile)
	if project == null:
		return null
	city.founding["built_day"] = city.construction.day
	if kind != HOME:
		project.materials_needed = get_cost(city, kind)
		(city.founding.get_or_add("places", []) as Array).append({"project": project.id, "building": -1, "day": city.construction.day, "household": -1, "terms": "", "since": -1})
		WhoPlans.note_site(city, true)
		look(city)
	else:
		city.construction.assign_claimants()
	return project

# The site on a tile that nothing has gone into yet, and can still be called off.
static func get_unbegun(city: City, tile: Vector2i) -> ConstructionProject:
	var project: ConstructionProject = city.construction.get_project_at_tile(tile)
	if project == null or project.requested_by != ConstructionProject.REQUESTED_BY_PLAYER or project.kind != ConstructionProject.KIND_BUILDING or project.work_done > 0.0 or not project.materials_delivered.is_empty():
		return null
	return project

static func call_off(city: City, project: ConstructionProject) -> void:
	get_places(city).erase(get_place_of(city, project))
	city.construction.cancel(project.id)

# TownConstruction.complete: the site is a workplace now, with whoever took it up already in it.
static func on_built(city: City, project: ConstructionProject, building: Building) -> void:
	var place: Dictionary = get_place_of(city, project) if not get_places(city).is_empty() else {}
	if place.is_empty():
		return
	place["project"] = -1
	place["building"] = building.id
	if building.assigned_household_id >= 0 and building.assigned_household_id == int(place["household"]):
		place["since"] = city.construction.day

# --- Taking a place up -------------------------------------------------------------------------------------------

# [{"type", "tile", "size", "building" or "project"}]: every workplace standing empty, and those going up for no one yet.
static func get_open(city: City) -> Array:
	var open: Array = []
	for building: Building in city.buildings:
		if building.is_production_building() and building.assigned_workers <= 0 and FamilyInitiative.get_activity(building.type) != "":
			open.append({"type": building.type, "tile": building.tile, "size": building.size, "building": building})
	for place: Dictionary in get_places(city):
		if int(place["project"]) < 0:
			continue
		var project: ConstructionProject = city.construction.get_project(int(place["project"]))
		if project != null and city.get_household_by_id(project.claimant_household_id) == null:
			open.append({"type": project.building_type, "tile": project.tile, "size": project.size, "project": project})
	return open

# What the terms offered now mean to a family, above 0 a reason to come.
static func get_welcome(household: Household, terms: String) -> float:
	var lean: float = float(EconomyBalance.BUILDER_TERMS_WELCOME[terms])
	for value: String in EconomyBalance.BUILDER_TERMS_LEANS.get(terms, {}):
		lean += float(EconomyBalance.BUILDER_TERMS_LEANS[terms][value]) * HouseholdCharacter.get_strength(household, value)
	return lean

# The open place it would like best: {"open", "occupation", "score"}, {} for none. `only`: one trade. `proper`: no hand work.
static func find_best(city: City, household: Household, only: String = "", proper: bool = false) -> Dictionary:
	var open: Array = get_open(city)
	if open.is_empty():
		return {}
	city.logistics.ensure_ready()
	var home: Vector2 = Vector2(FamilyInitiative.get_anchor(city, household))
	var nearest: Dictionary = {}
	for one: Dictionary in open:
		var base: String = BuildingTiers.get_base_type(one["type"])
		if (only != "" and base != only) or (proper and BuildingTiers.is_tier0(one["type"])) or FamilyInitiative.is_vetoed(city, household, base):
			continue
		one["far"] = home.distance_to(Vector2(TownLogistics.center_tile(one["tile"], one["size"])))
		if not nearest.has(one["type"]) or float(one["far"]) < float(nearest[one["type"]]["far"]):
			nearest[one["type"]] = one
	var best: Dictionary = {}
	for type: String in nearest:
		var one: Dictionary = nearest[type]
		var base: String = BuildingTiers.get_base_type(type)
		# Weighed as one weighs work it has: on that ground, and not counted among the others who do it.
		var there: Building = one["building"] if one.has("building") else Building.new(-1, type, one["tile"], one["size"])
		var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, base, there)
		if not bool(desire["available"]):
			continue
		var score: float = float(desire["score"]) + FamilyInitiative.get_noise(city, household, FamilyInitiative.get_choice_key(base)) - EconomyBalance.BUILDER_FAR * float(one["far"])
		if not BuildingTiers.is_tier0(type):
			score += EconomyBalance.BUILDER_PROPER
		if one.has("project") or not get_place(city, one["building"]).is_empty():
			score += get_welcome(household, get_terms(city))
		if best.is_empty() or score > float(best["score"]):
			best = {"open": one, "occupation": base, "score": score}
	return best

# `holding`: the work it leaves for this one, null when it had none.
static func take(city: City, household: Household, open: Dictionary, holding: Building = null) -> void:
	var place: Dictionary = {}
	if holding != null:
		household.work_change_from = holding.id
	if open.has("project"):
		var project: ConstructionProject = open["project"]
		project.claimant_household_id = household.id
		place = get_place_of(city, project)
	else:
		var building: Building = open["building"]
		place = get_place(city, building)
		building.assign_household(household, Building.ASSIGNMENT_AUTO)
		OccupationReview.on_workplace_added(city, household, building)
		city.update_worker_counts()
	if not place.is_empty():
		place["household"] = household.id
		place["terms"] = get_terms(city)
		place["since"] = city.construction.day if open.has("building") else -1
	for asked: Dictionary in FoundingStakes.get_list(city, "asks").duplicate():
		if int(asked["household"]) == household.id and not asked["home"]:
			FoundingStakes.get_list(city, "asks").erase(asked)
	city.influence.workplaces_opened += 1
	FamilyInitiative.note(city, household, "Took up the %s%s" % [FamilyInitiative.describe_type(open["type"], false), " you built" if not place.is_empty() else " that stood empty"])
	FamilyInitiative.clear_memo(city)

# FamilyInitiative.take_up_work, for a family without work: true when it has taken a place. A place that stands ready is
# worth giving up some of what it would rather do.
static func take_up(city: City, household: Household, wants_most: float) -> bool:
	var best: Dictionary = find_best(city, household)
	if best.is_empty() or float(best["score"]) < wants_most - EconomyBalance.BUILDER_GIVES:
		return false
	take(city, household, best["open"])
	return true

# A family working by hand looks at the proper places standing open: one for its own trade makes three times as much with
# the same hands, so it goes unless something holds it back; for another trade it weighs it as any change of work. Nobody
# leaves what the town can't spare (Bargains.get_needed).
static func consider_moving(city: City, household: Household, holding: Building) -> bool:
	if not is_on(city) or household.work_change_from >= 0 or household.kept_at_work:
		return false
	var best: Dictionary = find_best(city, household, "", true)
	if best.is_empty():
		return false
	var own: String = FamilyInitiative.get_activity(holding.type)
	var good: String = FamilyInitiative.get_activity(best["occupation"])
	var margin: float = -EconomyBalance.BUILDER_SAME_TRADE
	if good != own:
		if (FamilyInitiative.is_last_maker(city, own) and Bargains.get_idle_for(city, holding) != good) or Bargains.get_needed(city, holding, "", good) != "":
			return false
		margin = OccupationReview.CHANGE_MARGIN
	if float(best["score"]) < float(OccupationReview.get_stay_desire(city, household, holding)["score"]) + margin:
		return false
	take(city, household, best["open"], holding)
	return true

# Whoever is without work looks at what stands open, every day and when something new is placed.
static func look(city: City) -> void:
	if not is_on(city):
		return
	var own_memo: bool = not FamilyInitiative.has_memo(city)
	for household: Household in city.households:
		if household.labor_capacity <= 0 or household.assigned_workers > 0 or FamilyInitiative.get_holding(city, household) != null or city.construction.is_promised_to_workplace(household.id):
			continue
		if get_open(city).is_empty():
			break
		if own_memo:
			FamilyInitiative.open_memo(city)
		var asked: Dictionary = FoundingStakes.get_ask(city, household.id, false)
		var wants: float = -INF
		if not asked.is_empty():
			wants = float(FamilyInitiative.get_work_desire(city, household, BuildingTiers.get_base_type(asked["type"]))["score"])
		# One that hasn't asked yet has its week's look to come: it takes only what it would be glad of.
		take_up(city, household, wants if not asked.is_empty() and not is_inf(wants) else EconomyBalance.BUILDER_GIVES)
		if own_memo:
			FamilyInitiative.close_memo(city)

# The player's answer to a family that asks for a place: a proper one goes up on the ground it likes, and is its to work.
static func build_for(city: City, asked: Dictionary) -> bool:
	var household: Household = city.get_household_by_id(int(asked["household"]))
	var kind: String = BuildingTiers.get_base_type(asked["type"])
	FoundingStakes.look_again(city, household, asked)
	if household == null or (asked["tile"] as Vector2i).x < 0 or check(city, kind, asked["tile"])["is_valid"] != true:
		return false
	# Taken out first, or it might settle for another place as this one is put down.
	var asks: Array = FoundingStakes.get_list(city, "asks")
	asks.erase(asked)
	var project: ConstructionProject = put(city, kind, asked["tile"])
	if project == null:
		asks.append(asked)
		return false
	if not city.construction.is_promised_to_workplace(household.id) and household.assigned_workers <= 0:
		take(city, household, {"project": project, "type": kind})
	return true

# What the player has placed that hasn't its materials yet.
static func get_waiting(city: City) -> Array:
	return city.construction.projects.filter(func(project: ConstructionProject) -> bool: return project.requested_by == ConstructionProject.REQUESTED_BY_PLAYER and project.kind == ConstructionProject.KIND_BUILDING and project.get_stage() == ConstructionProject.STAGE_SUPPLYING)

# How much of a good those sites still wait for. Workshops leave it to them (City.get_drawable_output): two toolmakers once
# kept a field waiting ten weeks for four wood.
static func get_ordered(city: City, good: String) -> int:
	if not is_on(city):
		return 0
	var ordered: int = 0
	for project: ConstructionProject in get_waiting(city):
		ordered += int(project.get_remaining_materials().get(good, 0))
	return ordered

# --- Hands -------------------------------------------------------------------------------------------------------

# Once every family has work no one is free to build, and both blind players of 2026-12-31 watched their houses stand unbuilt
# for months. The town can pay those with work for their spare hours, in the town's own food, never what families have laid by.
static func pays(city: City) -> bool:
	return is_on(city) and bool(city.founding.get("paid", false)) and TownLedger.get_community(city, "food") >= EconomyBalance.BUILDER_PAY and city.get_food_days_stored() >= EconomyBalance.BUILDER_PAY_KEEPS

static func set_paid(city: City, paid: bool) -> void:
	city.founding["paid"] = paid

static func is_paid_for(city: City, project: ConstructionProject) -> bool:
	return project.kind == ConstructionProject.KIND_BUILDING and (project.requested_by != ConstructionProject.REQUESTED_BY_HOUSEHOLD or project.is_home()) and pays(city)

# TownConstruction.project_add_spare: its day's pay, but not for its own house.
static func pay(city: City, household: Household, project: ConstructionProject) -> void:
	if project.claimant_household_id == household.id or not is_paid_for(city, project):
		return
	TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + EconomyBalance.BUILDER_PAY)
	city.founding["paid_out"] = int(city.founding.get("paid_out", 0)) + EconomyBalance.BUILDER_PAY

# The houses and ordered places that stand still for want of hands. While someone is free to build, they only wait their turn.
static func get_still(city: City) -> Array:
	return [] if not city.construction.get_free_families().is_empty() else city.construction.projects.filter(func(project: ConstructionProject) -> bool: return project.blocked_reason == TownConstruction.NO_HANDS and project.kind == ConstructionProject.KIND_BUILDING)

# {"title", "text", "buttons"} for the strip: sites standing still, or what the pay costs; {} for neither.
static func describe_hands(city: City) -> Dictionary:
	if bool(city.founding.get("paid", false)):
		var stop: Array = [{"text": "Stop paying", "do": "pay"}]
		if city.construction.projects.is_empty():
			return {}
		if not pays(city):
			return {"title": "No food to pay for hands", "text": "It pays from the town's own food, which stands at %d, and only while everyone together has %d days of it." % [maxi(0, TownLedger.get_community(city, "food")), roundi(EconomyBalance.BUILDER_PAY_KEEPS)], "buttons": stop}
		return {"title": "The town pays for hands", "text": "Families with work give your sites their spare hours, for %d food a day each, until you stop it. %d paid so far; the town has %d food of its own left." % [EconomyBalance.BUILDER_PAY, int(city.founding.get("paid_out", 0)), TownLedger.get_community(city, "food")], "buttons": stop}
	var still: int = get_still(city).size()
	if still == 0:
		return {}
	return {"title": "%s for want of hands" % ("A site stands still" if still == 1 else "%d sites stand still" % still), "text": "Every family has work, so no one is free to build. For %d food a day each from the town's own, those at work will give their spare hours." % EconomyBalance.BUILDER_PAY, "buttons": [{"text": "Pay for hands", "do": "pay"}]}

# Nothing has been placed for so long that families help themselves from the store (consider_improving), as where they plan the town.
static func is_left_alone(city: City) -> bool:
	return is_on(city) and city.construction.day - int(city.founding.get("built_day", city.founding["began"])) >= EconomyBalance.BUILDER_LEFT_DAYS and get_waiting(city).is_empty()

# A family pays for improving its own place out of its own goods: the store is the player's to build from.
static func can_pay_itself(household: Household, cost: Dictionary) -> bool:
	return cost.keys().all(func(good: String) -> bool: return TownLedger.get_share(household, good) >= int(cost[good]))

# --- Houses --------------------------------------------------------------------------------------------------------

# Who a house the town builds is for: of those without one, the family whose own choice it comes nearest to; -1 while none
# would live there. It then waits for a newcomer.
static func find_resident(city: City, project: ConstructionProject) -> int:
	var best: Household = null
	var least: Dictionary = {}
	for household: Household in city.households:
		if household.housing_status == Household.RESIDENCE_HOUSED or city.construction.get_home_project_for(household.id) != null:
			continue
		var favourite: Dictionary = HomeSites.choose(city, household, HOME)
		var terms: Array = HomeSites.get_terms(city, household, project.tile, HomeSites.get_context(city, household), true)
		var found: Dictionary = {"tile": project.tile, "loss": 0.0, "why": ""}
		if (favourite["tile"] as Vector2i).x >= 0 and not terms.is_empty():
			found = {"tile": project.tile, "loss": FamilyInitiative.sum(favourite["terms"]) - FamilyInitiative.sum(terms), "why": FoundingStakes.find_worst(favourite["terms"], terms)}
		if FoundingStakes.suits(household, found) and (best == null or float(found["loss"]) < float(least["loss"])):
			best = household
			least = found
	if best == null:
		return -1
	FoundingStakes.feel(city, best, least, true, project)
	return best.id

# What draws settlers to a town being laid out: a house to live in and a proper place to work, both standing ready.
static func count_ready(city: City) -> int:
	var ready: int = mini(city.get_empty_house_building_ids().size(), count_empty_work(city))
	return mini(ready, EconomyBalance.BUILDER_EMPTY_FREE) if bool(city.founding.get("unkept", false)) else ready

static func count_empty_work(city: City) -> int:
	return get_open(city).filter(func(open: Dictionary) -> bool: return open.has("building") and not BuildingTiers.is_tier0(open["type"])).size()

# --- What stands empty -------------------------------------------------------------------------------------------

# The wood a month it takes to keep the rain out of what stands empty, past one house and one workplace kept ready for
# settlers. Until 2027-01-02 building too much cost only its timber.
static func get_empties_wood(city: City) -> int:
	if not is_on(city) or not WholeWorld.has_part(city, "empties_cost"):
		return 0
	return EconomyBalance.BUILDER_EMPTY_WOOD * (maxi(0, city.get_empty_house_building_ids().size() - EconomyBalance.BUILDER_EMPTY_FREE) + maxi(0, count_empty_work(city) - EconomyBalance.BUILDER_EMPTY_FREE))

# Once a month. Without the wood they stand, but settlers come for no more than the one.
static func keep_empties(city: City) -> void:
	var wood: int = get_empties_wood(city)
	var held: int = TownLedger.get_community(city, "wood")
	if wood > 0 and held > 0:
		city.remove_resource("wood", mini(wood, held), "empty_places")
	if wood > held:
		city.founding["unkept"] = true
	else:
		city.founding.erase("unkept")

# The families a year who set out for them on the terms offered, over those who would come anyway (GoodName.get_a_year).
static func get_draw(city: City) -> float:
	if not is_on(city):
		return 0.0
	return mini(count_ready(city), EconomyBalance.BUILDER_DRAWS_MOST) * EconomyBalance.BUILDER_DRAWS * float(EconomyBalance.BUILDER_TERMS_DRAW[get_terms(city)]) * GoodName.get_factor(city)

static func count_empty_houses(city: City) -> int:
	return city.get_empty_house_building_ids().size() + city.construction.projects.filter(func(project: ConstructionProject) -> bool: return project.is_home() and project.kind == ConstructionProject.KIND_BUILDING and city.get_household_by_id(project.claimant_household_id) == null).size()

# --- What they owe -----------------------------------------------------------------------------------------------

# The community's part of what is made in a building, from the part the compact asks for (TownCompact.deliver_output).
static func get_rate(city: City, building: Building, rate: float) -> float:
	if city.founding.is_empty():
		return rate
	var place: Dictionary = get_place(city, building)
	if place.is_empty():
		return rate
	var terms: String = str(place["terms"]) if int(place["household"]) == building.assigned_household_id else SHARE
	# Only food is free the first year: with no wood or tools coming in, the town couldn't build.
	if terms == FREE and FamilyInitiative.get_activity(building.type) != TownInfluence.ACTIVITY_FOOD:
		terms = SHARE
	return get_rate_on(rate, terms, city.construction.day - int(place["since"]))

static func get_rate_on(rate: float, terms: String, days: int) -> float:
	if terms == FREE and days < EconomyBalance.BUILDER_FREE_DAYS:
		return 0.0
	return maxf(rate, minf(EconomyBalance.BUILDER_MOST, rate + (EconomyBalance.BUILDER_HEAVY_PART if terms == HEAVY else EconomyBalance.BUILDER_PART)))

# Once a month: the heavy part is felt, and those who may buy do when they can.
static func advance_day(city: City) -> void:
	if city.founding.is_empty() or city.construction.day % Calendar.DAYS_PER_MONTH != 0:
		return
	keep_empties(city)
	for place: Dictionary in get_places(city).duplicate():
		if int(place["building"]) < 0:
			if int(place["project"]) >= 0 and city.construction.get_project(int(place["project"])) == null:
				get_places(city).erase(place)
			continue
		var building: Building = city.buildings[int(place["building"])]
		var household: Household = city.get_household_by_id(building.assigned_household_id)
		if household == null or household.id != int(place["household"]) or city.construction.day - int(place["since"]) < Calendar.DAYS_PER_MONTH:
			continue
		if str(place["terms"]) == HEAVY and get_welcome(household, HEAVY) < 0.0:
			city.social.adjust_trust(household, -EconomyBalance.BUILDER_HEAVY_WEARS, "the town's heavy part")
		elif str(place["terms"]) == BUY:
			sell(city, place, building, household)

static func sell(city: City, place: Dictionary, building: Building, household: Household) -> void:
	var price: int = TownTenure.get_price(building)
	if TownTenure.get_spare_food(city, household) < price:
		return
	TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") - price)
	hand_over(city, place, building, household)
	city.founding["bought"] = int(city.founding.get("bought", 0)) + 1
	city.social.adjust_trust(household, EconomyBalance.BUILDER_BOUGHT_TRUST, "a workshop of its own")
	city.social.note(household, "Bought its %s from the town for %d food" % [FamilyInitiative.describe_type(building.type, false), price])

# It is the family's from now on, and owes what any family's own place does.
static func hand_over(city: City, place: Dictionary, building: Building, household: Household) -> void:
	var hold: Dictionary = TownTenure.get_hold(city, building)
	if not hold.is_empty():
		hold["owners"] = [household.id]
	get_places(city).erase(place)

# --- For the player ----------------------------------------------------------------------------------------------

static func describe_cost(city: City, kind: String) -> String:
	var parts: Array[String] = []
	var short: Array[String] = []
	var cost: Dictionary = get_cost(city, kind)
	var committed: Dictionary = city.construction.get_committed_materials()
	for good: String in cost:
		if int(cost[good]) <= 0:
			continue
		var name: String = good.replace("_", " ") if int(cost[good]) != 1 else good.trim_suffix("s").replace("_", " ")
		parts.append("%d %s" % [int(cost[good]), name])
		var free: int = TownLedger.get_community(city, good) - int(committed.get(good, 0))
		if free < int(cost[good]):
			short.append("%d %s" % [maxi(0, free), good.replace("_", " ")])
	if parts.is_empty():
		return "Costs nothing but hands."
	return "Costs %s%s." % [" and ".join(parts), ", and the store has only %s to spare: it will wait" % " and ".join(short) if not short.is_empty() else ""]

static func get_idle(city: City) -> Array:
	return city.households.filter(func(household: Household) -> bool: return household.labor_capacity > 0 and household.assigned_workers <= 0 and not city.construction.is_promised_to_workplace(household.id))

# Who would work a place of this kind on the terms offered now.
static func describe_takers(city: City, kind: String) -> String:
	if kind == HOME:
		var without: int = city.households.filter(func(household: Household) -> bool: return household.housing_status != Household.RESIDENCE_HOUSED and city.construction.get_home_project_for(household.id) == null).size()
		var empty: int = count_empty_houses(city)
		return "%d famil%s still need%s one." % [without, "y" if without == 1 else "ies", "s" if without == 1 else ""] if without > 0 else "Everyone has a home. An empty house lets a newcomer in, and with a workplace standing empty too, it draws them%s." % (", and %d %s for whoever comes" % [empty, "stands or is going up" if empty == 1 else "stand or are going up"] if empty > 0 else "")
	var willing: Array[String] = []
	var against: String = ""
	for household: Household in get_idle(city):
		var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, kind)
		var name: String = city.get_household_label(household.id)
		if bool(desire["available"]) and float(desire["score"]) + EconomyBalance.BUILDER_PROPER + get_welcome(household, get_terms(city)) >= 0.0:
			willing.append(name)
		elif against == "":
			var reasons: Array[String] = FamilyInitiative.get_reasons(desire["terms"], false, 1)
			against = "%s has no work, but wouldn't take it%s." % [name, ": " + reasons[0] if not reasons.is_empty() else ""]
	if not willing.is_empty():
		return "%s would take it." % willing[0] if willing.size() == 1 else "%s and %d more would take it." % [willing[0], willing.size() - 1]
	if against != "":
		return against
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and holding.is_tier0() and BuildingTiers.get_base_type(holding.type) == kind:
			return "%s does this by hand, and may move to it." % city.get_household_label(household.id)
	return "Every family has work. With an empty house beside it, it draws settlers."

# What the player has placed and the store can't supply, "" for nothing.
static func describe_waiting(city: City) -> String:
	for project: ConstructionProject in get_waiting(city):
		var remaining: Dictionary = project.get_remaining_materials()
		for good: String in remaining:
			if int(remaining[good]) > TownLedger.get_community(city, good):
				return "%s waits for %d %s" % [FoundingStakes.name_kind(BuildingTiers.get_base_type(project.building_type)), int(remaining[good]), good.replace("_", " ")]
	return ""

# Too little wood for one house, and nobody bringing any in: everything else waits for that.
static func is_out_of_wood(city: City) -> bool:
	if not is_on(city) or TownLedger.get_community(city, "wood") >= int(get_cost(city, HOME).get("wood", 0)):
		return false
	return not city.buildings.any(func(building: Building) -> bool: return building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_WOOD)

# What the town is short of, for one who has nothing in hand: at most three things, the worst first.
static func describe_wants(city: City) -> String:
	var wants: Array[String] = []
	var kept: String = describe_waiting(city)
	if kept != "":
		wants.append(kept)
	var ratio: float = FamilyInitiative.get_food_ratio(city)
	if ratio < 1.0:
		wants.append("It grows %d of every 100 meals it eats" % roundi(ratio * 100.0))
	if FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_WOOD) == 0:
		wants.append("no one cuts wood")
	if FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS) == 0:
		wants.append("no one makes tools")
	var idle: int = get_idle(city).size()
	if idle > 0:
		wants.append("%d famil%s no work" % [idle, "y has" if idle == 1 else "ies have"])
	var empty: int = get_open(city).filter(func(open: Dictionary) -> bool: return open.has("building")).size()
	if empty > 0:
		wants.append("%d workplace%s empty" % [empty, " stands" if empty == 1 else "s stand"])
	if wants.is_empty():
		wants.append("every family has work. A house and a workplace standing ready draw settlers" if count_ready(city) == 0 else "every family has work, and %d house%s with work draw%s settlers" % [count_ready(city), "" if count_ready(city) == 1 else "s", "s" if count_ready(city) == 1 else ""])
	var said: String = "; ".join(wants.slice(0, 3))
	return said.left(1).to_upper() + said.substr(1) + "."

# For the strip, whose buttons show the needs already: the one thing they can't, or "" (owner, 2027-01-01: "less is more").
static func describe_now(city: City) -> String:
	if is_out_of_wood(city):
		return "Nobody cuts any, and nothing goes up without it. Open a family to see whether it would."
	var kept: String = describe_waiting(city)
	if kept != "":
		return kept.left(1).to_upper() + kept.substr(1) + "."
	var upkeep: int = get_empties_wood(city)
	var costs: String = "" if upkeep <= 0 else " It takes %d wood a month to keep up what stands empty%s." % [upkeep, ", and unpaid, settlers come for one place at most" if bool(city.founding.get("unkept", false)) else ""]
	var empty: int = get_open(city).filter(func(open: Dictionary) -> bool: return open.has("building")).size()
	if empty > 0:
		return "%d workplace%s empty. Point at one to see who would take it.%s" % [empty, " stands" if empty == 1 else "s stand", costs]
	if costs != "":
		return costs.strip_edges()
	if get_idle(city).is_empty() and count_ready(city) == 0:
		return "Every family has work. A house and a workplace standing ready draw settlers."
	return "" if int(city.founding.get("built_day", 0)) > int(city.founding["began"]) else "Pick one below, then click the ground. A family takes it on."

static func describe_store(city: City) -> String:
	var said: String = "In store: %d wood, %d tools." % [TownLedger.get_community(city, "wood"), TownLedger.get_community(city, "tools")]
	if is_left_alone(city):
		said += " You have built nothing for %d days, so families draw on it for places of their own." % (city.construction.day - int(city.founding.get("built_day", city.founding["began"])))
	return said

static func describe_terms(city: City, terms: String) -> String:
	var rate: float = TownCompact.get_rate(city, "food")
	var part: int = roundi(get_rate_on(rate, terms, 0) * 100.0)
	var later: int = roundi(get_rate_on(rate, terms, EconomyBalance.BUILDER_FREE_DAYS) * 100.0)
	match terms:
		FREE:
			return "Who takes a field keeps all its food for a year. After that the town takes %d in 100. Wood and tools owe the town's part from the start. Settlers come soonest for this." % later
		HEAVY:
			return "The town takes %d in 100 of the food made there. Families and settlers are slower to come, and it wears on them." % part
		BUY:
			return "The town takes %d in 100 of the food until the family can pay for the place in food. Then it is theirs." % part
	return "The town takes %d in 100 of the food made there; from a family's own place, %d." % [part, roundi(rate * 100.0)]

# The terms on offer side by side.
static func compare_terms(city: City) -> String:
	var rate: float = TownCompact.get_rate(city, "food")
	var part: int = roundi(get_rate_on(rate, SHARE, 0) * 100.0)
	return "Of 100 food made in what you build, the town takes: first year free, none for a year, then %d (settlers come soonest); the town's part, %d; theirs to buy, %d until they have bought it. From a family's own place it takes %d." % [part, part, part, roundi(rate * 100.0)]

# Of a site or an empty workplace under the pointer: {"title", "text"}.
static func describe_site(city: City, tile: Vector2i, in_hand: bool = false) -> Dictionary:
	var project: ConstructionProject = city.construction.get_project_at_tile(tile)
	if project != null and project.kind == ConstructionProject.KIND_BUILDING and project.requested_by == ConstructionProject.REQUESTED_BY_PLAYER:
		var household: Household = city.get_household_by_id(project.claimant_household_id)
		var who: String = "%s will %s." % [city.get_household_label(household.id), "live here" if project.is_home() else "work it"] if household != null else "It waits for a newcomer." if project.is_home() else "No one has taken it up."
		var status: String = city.construction.get_status_text(project)
		return {"title": BuildingTiers.get_display_name(project.building_type), "text": "%s %s.%s" % [who, status.left(1).to_upper() + status.substr(1), " Click to call it off." if not in_hand and get_unbegun(city, tile) != null else ""]}
	if project != null and project.kind == ConstructionProject.KIND_BUILDING and city.get_household_by_id(project.claimant_household_id) != null:
		return {"title": BuildingTiers.get_display_name(project.building_type), "text": "The %s family builds this for itself, on ground of its own choosing." % city.get_household_label(project.claimant_household_id).get_slice(" ", 1)}
	for open: Dictionary in get_open(city):
		if open.has("building") and Rect2i(open["tile"], open["size"]).has_point(tile):
			return {"title": "%s, standing empty" % BuildingTiers.get_display_name(open["type"]), "text": describe_takers(city, BuildingTiers.get_base_type(open["type"]))}
	return {}

# {"built", "worked", "empty", "bought"}, for Planning.
static func count(city: City) -> Dictionary:
	var counts: Dictionary = {"built": 0, "worked": 0, "empty": 0, "bought": int(city.founding.get("bought", 0))}
	for place: Dictionary in get_places(city):
		counts["built"] += 1
		if int(place["building"]) >= 0:
			counts["worked" if city.buildings[int(place["building"])].assigned_household_id >= 0 else "empty"] += 1
	return counts
