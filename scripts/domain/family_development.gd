class_name FamilyDevelopment
extends RefCounted

# Families developing their town on their own: the first piece of a town that grows without the
# player placing every building (docs/TOWN_BUILDING_MODEL.md). Every week, families who need a
# better home act through the same construction pipeline as the player (TownConstruction):
#
# - a family in a hut upgrades it in place to a house, when the stores can spare the materials;
# - a family without a home chooses a site on the land the player set aside for homes (a plot, or
#   residential land; HomeSites) and builds a house there, or a hut when the stores cannot spare
#   a house's materials; with no such land it builds nothing and says why;
# - when the town has no empty home, a family with a grown child ready to marry builds one on a
#   plot for the new family (a marriage needs a home), Leave the Nest families first.
#
# Values decide who acts and where. Hearth-Proud families want a proper house at once; Simple
# Living families are content in a hut and build one; where each family settles is its own
# weighing of work, kin, neighbours, land and safety (HomeSites).

# How often families look at their homes, and how many new projects they start at most each time.
const INTERVAL_DAYS: int = 7
const MAX_PROJECTS_PER_PASS: int = 2
# Months a family lives in a hut before it upgrades it (Hearth-Proud families do not wait).
const HUT_PATIENCE_MONTHS: int = 3
# Families leave this much in the stores for the town's workshops.
const STORE_RESERVE: Dictionary = {"wood": 10}
# How much each tile of a plot's distance from the town's heart weighs against a tile of walk to
# work: Town-Loving families pay to live closer, Open Country families walk farther for space.
const HEART_PULL: float = 1.5

static func advance(city: City) -> Array[ConstructionProject]:
	var started: Array[ConstructionProject] = []
	DayRunner.run_all(get_parts(city, started))
	return started

# A part a family (DayRunner), what they start building added to `started`.
static func get_parts(city: City, started: Array[ConstructionProject]) -> Array:
	city.construction.families_without_plot = 0
	if city.local_map.is_empty():
		return []
	var parts: Array = DayRunner.each(city.households, func(household: Household) -> void: look_at_home(city, household, started))
	parts.append(func() -> void:
		if started.size() + GroundMarks.count_today(city, true) < MAX_PROJECTS_PER_PASS:
			var for_children: ConstructionProject = build_for_new_family(city)
			if for_children != null:
				started.append(for_children))
	return parts

static func look_at_home(city: City, household: Household, started: Array[ConstructionProject]) -> void:
	var construction: TownConstruction = city.construction
	if started.size() + GroundMarks.count_today(city, true) >= MAX_PROJECTS_PER_PASS or construction.get_home_project_for(household.id) != null or GroundMarks.is_waiting(city, household, true):
		return
	var project: ConstructionProject = null
	var hut: Building = get_hut(city, household)
	if hut != null:
		if wants_better_home(household) and can_house(city, household):
			project = construction.request_upgrade(hut.id, ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, choose_material(city, household))
	elif household.housing_status != Household.RESIDENCE_HOUSED:
		project = claim_plot(city, household)
		if project == null and not WhoPlans.is_planned(city) and not GroundQuarrels.is_waiting(city, household) and not GroundMarks.is_waiting(city, household, true):
			construction.families_without_plot += 1
	if project != null:
		started.append(project)

# One home at a time for a family about to form, when no home stands empty for it.
static func build_for_new_family(city: City) -> ConstructionProject:
	if not city.get_empty_house_building_ids().is_empty() or GroundMarks.get_marks(city).any(func(mark: Dictionary) -> bool: return mark["home"] and not mark["itself"]):
		return null
	for project: ConstructionProject in city.construction.projects:
		if project.is_home() and project.requested_by == ConstructionProject.REQUESTED_BY_HOUSEHOLD and project.claimant_household_id < 0:
			return null
	var parents: Array[Household] = []
	for household: Household in city.households:
		if household.can_form_new_family():
			parents.append(household)
	parents.sort_custom(func(a: Household, b: Household) -> bool:
		var a_first: bool = CultureEffects.has_family_formation_priority(a.values)
		var b_first: bool = CultureEffects.has_family_formation_priority(b.values)
		return a_first and not b_first or (a_first == b_first and a.id < b.id))
	for household: Household in parents:
		var project: ConstructionProject = claim_plot(city, household, false)
		if project != null or GroundMarks.is_waiting(city, household, true):
			return project
	return null

static func get_hut(city: City, household: Household) -> Building:
	if household.housing_status != Household.RESIDENCE_HOUSED:
		return null
	var home_id: int = household.residence_building_id
	if home_id < 0 or home_id >= city.buildings.size() or not city.buildings[home_id].is_tier0():
		return null
	return city.buildings[home_id]

# What a house costs that the family and the community can't spare yet: {material: how much}; {} when it can be built.
static func get_house_wants(city: City, household: Household) -> Dictionary:
	var cost: Dictionary = EconomyBalance.get_build_cost(Building.BUILDING_HOUSE)
	var reserve: Dictionary = EssentialsFirst.adjust_reserve(city, STORE_RESERVE, [] as Array[String])
	var committed: Dictionary = city.construction.get_committed_materials()
	var wants: Dictionary = {}
	for material: String in cost:
		var free: int = TownLedger.get_community(city, material) - int(committed.get(material, 0)) - int(reserve.get(material, 0)) + TownLedger.get_share(household, material)
		if int(cost[material]) > free:
			wants[material] = int(cost[material]) - free
	return wants

# Why the families in huts are still in them, in a line; "" when none are. A hut is made into a house where it stands,
# so land set aside for homes does nothing for them.
static func describe_huts(city: City) -> String:
	var huts: int = 0
	var building: int = 0
	var content: int = 0
	var early: int = 0
	var short: Dictionary = {}
	var waiting: int = 0
	for household: Household in city.households:
		if get_hut(city, household) == null:
			continue
		huts += 1
		var wants: Dictionary = get_house_wants(city, household)
		if city.construction.get_home_project_for(household.id) != null:
			building += 1
		elif CultureValues.has_value(household.values, "simple_living"):
			content += 1
		elif not wants_better_home(household):
			early += 1
		elif not wants.is_empty():
			waiting += 1
			for material: String in wants:
				short[material] = mini(int(short.get(material, 1 << 30)), int(wants[material]))
	if huts == 0:
		return ""
	var parts: Array[String] = []
	if building > 0:
		parts.append("%d building now" % building)
	if waiting > 0:
		var goods: Array[String] = []
		for material: String in short:
			goods.append("%d more %s" % [short[material], material.replace("_", " ")])
		parts.append("%d waiting for %s to spare" % [waiting, " and ".join(goods)])
	if early > 0:
		parts.append("%d not ready to yet" % early)
	if content > 0:
		parts.append("%d content as they are" % content)
	return "A family makes its hut into a house where it stands, with no plot needed. %d in huts%s." % [huts, "" if parts.is_empty() else ": " + ", ".join(parts)]

static func wants_better_home(household: Household) -> bool:
	if CultureValues.has_value(household.values, "simple_living"):
		return false
	if CultureValues.has_value(household.values, "hearth_proud"):
		return true
	return household.rough_housing_months >= HUT_PATIENCE_MONTHS

# Chooses a site (HomeSites) and starts a home on it, for the family itself or (for_itself false)
# for whichever family needs it when it stands; null when it can build nowhere. Either way the
# family records why (home_site_note).
static func claim_plot(city: City, household: Household, for_itself: bool = true, may_mark: bool = true) -> ConstructionProject:
	var home_type: String = choose_home_type(city, household)
	# Where the player plans, it goes by the stakes, or asks.
	if WhoPlans.is_planned(city):
		return FoundingStakes.seek_home(city, household, home_type, for_itself)
	var choice: Dictionary = HomeSites.choose(city, household, home_type)
	household.home_site_note = choice["note"]
	household.home_site_day = city.construction.day
	household.home_site_obstacle = choice["obstacle"]
	FamilyInitiative.note(city, household, choice["note"])
	var tile: Vector2i = choice["tile"]
	if tile.x < 0 or for_itself and GroundQuarrels.contest_home(city, household, home_type, tile):
		return null
	if may_mark and GroundMarks.put(city, household, home_type, tile, true, for_itself, FoundingStakes.shorten(city, household, choice)):
		return null
	WhoPlans.note_site(city, false)
	return build_home(city, household, home_type, tile, for_itself)

# A house when the stores can spare its materials, else a hut; a family of simple living wants no more than that.
static func choose_home_type(city: City, household: Household) -> String:
	return Building.BUILDING_HOUSE if not CultureValues.has_value(household.values, "simple_living") and can_house(city, household) else "hut"

# Whether the stores can spare a house: of timber, or, where trees are few, of earth, which needs a third of the wood (LocalMaterials).
static func can_house(city: City, household: Household) -> bool:
	return can_spare_house(city, household, EconomyBalance.MATERIAL_TIMBER) or LocalMaterials.is_short_of_trees(city) and can_spare_house(city, household, EconomyBalance.MATERIAL_EARTH)

static func can_spare_house(city: City, household: Household, material: String) -> bool:
	return city.construction.can_supply(EconomyBalance.get_build_cost(Building.BUILDING_HOUSE, material), EssentialsFirst.adjust_reserve(city, STORE_RESERVE, [] as Array[String]), household)

static func build_home(city: City, household: Household, home_type: String, tile: Vector2i, for_itself: bool) -> ConstructionProject:
	var material: String = choose_material(city, household) if home_type == Building.BUILDING_HOUSE else EconomyBalance.MATERIAL_TIMBER
	return city.construction.request_building(home_type, tile, ConstructionProject.REQUESTED_BY_HOUSEHOLD, household.id, household.id if for_itself else -1, material)

# What the family builds its home of (MaterialChoice), with its reasons noted when it isn't timber.
static func choose_material(city: City, household: Household) -> String:
	var choice: Dictionary = MaterialChoice.choose(city, household, Building.BUILDING_HOUSE)
	var material: String = str(choice["material"])
	# Chosen short of timber, where a house may be of earth: it is not put off for wood it can't have.
	if material == EconomyBalance.MATERIAL_TIMBER and LocalMaterials.is_short_of_trees(city) and not can_spare_house(city, household, material):
		material = EconomyBalance.MATERIAL_EARTH
	if material != EconomyBalance.MATERIAL_TIMBER:
		FamilyInitiative.note(city, household, "Builds its home of %s (%s)" % [material.replace("_", " "), "; ".join(FamilyInitiative.get_reasons(choice["terms"], true))])
	return material

# Whether what last kept a family from building a home still holds: it still has no home, or (when it
# was building for a grown child) a child is still waiting for one and none stands empty. Once it
# no longer holds, the obstacle is history, not the family's present reason.
static func is_home_site_blocked(city: City, household: Household) -> bool:
	if household.home_site_obstacle == "":
		return false
	if household.housing_status != Household.RESIDENCE_HOUSED:
		return true
	return household.can_form_new_family() and city.get_empty_house_building_ids().is_empty()

# Whether a family's recorded note is still a present reason: everything is, but an obstacle to
# building a home that no longer holds.
static func is_note_current(city: City, household: Household, note: String) -> bool:
	return note == "" or note != household.home_site_note or household.home_site_obstacle == "" or is_home_site_blocked(city, household)

# The open plot a family would choose (HomeSites), or null when it would choose none.
static func choose_plot(city: City, household: Household) -> Variant:
	var tile: Vector2i = HomeSites.choose(city, household, Building.BUILDING_HOUSE)["tile"]
	return city.construction.get_open_plot_at(tile) if tile.x >= 0 else null

# How a family's Home and Place values pull it toward the town's heart (positive) or away.
static func get_heart_pull(household: Household) -> float:
	if CultureValues.has_value(household.values, "town_loving"):
		return HEART_PULL
	if CultureValues.has_value(household.values, "open_country"):
		return -HEART_PULL
	return 0.0
