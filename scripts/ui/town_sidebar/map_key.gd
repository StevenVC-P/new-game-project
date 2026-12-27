class_name SidebarMapKey
extends RefCounted

# What stands under the cursor on the town's map, told at the foot of the panel: whose it is, and what its marks mean.
# The map's flags, dots and bars were a riddle to everyone who first saw them, and a key in a corner explains nothing
# about the one house a player is wondering at.

const LEANINGS: Dictionary = {"agrarian": "a green mark: at heart they are country people", "industrial": "a violet mark: at heart they are makers"}
const NO_LEANING: String = "a grey mark: they lean neither to the land nor to a craft"

static func get_building_at(city: City, tile: Vector2i) -> Building:
	for building: Building in city.buildings:
		if Rect2i(building.tile, building.size).has_point(tile):
			return building
	return null

static func get_site_at(city: City, tile: Vector2i) -> ConstructionProject:
	for project: ConstructionProject in city.construction.projects:
		if project.kind != ConstructionProject.KIND_ROAD and Rect2i(project.tile, project.size).has_point(tile):
			return project
	return null

# The footer's words for what stands on a tile, "" for bare ground.
static func describe(city: City, tile: Vector2i) -> String:
	var building: Building = get_building_at(city, tile)
	if building != null:
		return describe_home(city, building) if building.is_house() else describe_workplace(city, building)
	var site: ConstructionProject = get_site_at(city, tile)
	if site == null:
		return ""
	if site.blocked_reason != "":
		return "Being built. The red dot: it has stopped (%s)." % site.blocked_reason.to_lower()
	return "Being built. On its bar, brown is what has been carried in (%d%%) and gold is work done (%d%%)." % [roundi(site.get_supply_fraction() * 100.0), roundi(site.get_progress() * 100.0)]

static func describe_home(city: City, house: Building) -> String:
	var kind: String = BuildingTiers.get_display_name(house.type).to_lower()
	var names: PackedStringArray = []
	var flag: String = ""
	for household: Household in city.households:
		if household.residence_building_id >= 0 and household.residence_building_id < city.buildings.size() and city.buildings[household.residence_building_id] == house:
			names.append(city.get_household_label(household.id))
			flag = str(LEANINGS.get(household.preference, NO_LEANING)).replace("mark", "flag")
	if names.is_empty():
		return "An empty %s, waiting for a family." % kind
	return "%s's %s (%s)." % [" and ".join(names), kind, flag]

static func describe_workplace(city: City, building: Building) -> String:
	var kind: String = BuildingTiers.get_display_name(building.type).to_lower()
	if not building.is_production_building():
		return "The town's %s." % kind
	var said: String = "A %s with no one at work in it (the red mark)." % kind
	if building.assigned_workers > 0:
		said = "%s's %s (%s)." % [city.get_household_label(building.assigned_household_id), kind, LEANINGS.get(building.assigned_preference, NO_LEANING)]
	if building.needs_maintenance() and not building.receives_maintenance:
		said += " Its bar is grey: no one keeps it up."
	elif building.needs_maintenance() and building.maintenance_level < 100:
		said += " Its bar is how well it is kept up: %d%%." % building.maintenance_level
	return said
