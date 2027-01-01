class_name ConstructionDisplayHelper

# Plain-language text for building sites, plots, and travel, for the sidebar and the town map's
# cards. Reads TownConstruction and TownLogistics; changes nothing.

const SIDEBAR_PROJECT_LINES: int = 3

static func get_requester_text(city: City, project: ConstructionProject) -> String:
	match project.requested_by:
		ConstructionProject.REQUESTED_BY_HOUSEHOLD:
			return city.get_household_label(project.requester_household_id) + " (their own)"
		ConstructionProject.REQUESTED_BY_TOWN:
			# A commissioned common work (TownCommissions, C2): who commissioned it, and who sited it.
			var record: Dictionary = TownCommissions.get_record_for(city, project)
			if not record.is_empty():
				return "%s (sited by %s)" % [TownCommissions.get_requester_text(city, record), city.get_household_label(project.requester_household_id)]
			return "the town"
	return "you"

static func get_funder_text(project: ConstructionProject) -> String:
	if project.funded_by == ConstructionProject.FUNDED_BY_TOWN_STORES:
		return "the town's stores"
	return project.funded_by

static func get_project_title(city: City, project: ConstructionProject) -> String:
	var title: String = TownConstruction.get_display_name(project)
	if project.claimant_household_id >= 0 and project.kind == ConstructionProject.KIND_BUILDING:
		title += " for " + city.get_household_label(project.claimant_household_id)
	return title

static func get_sidebar_summary(city: City) -> String:
	var construction: TownConstruction = city.construction
	if construction.projects.is_empty():
		return "nothing planned"
	return "%d site%s, %d building today" % [construction.projects.size(), "" if construction.projects.size() == 1 else "s", construction.builders_today.size()]

static func get_sidebar_lines(city: City) -> Array[String]:
	var lines: Array[String] = []
	var construction: TownConstruction = city.construction
	for index in range(mini(SIDEBAR_PROJECT_LINES, construction.projects.size())):
		var project: ConstructionProject = construction.projects[index]
		lines.append(TownConstruction.get_display_name(project) + ": " + construction.get_status_text(project))
	if construction.projects.size() > SIDEBAR_PROJECT_LINES:
		lines.append("+%d more planned" % (construction.projects.size() - SIDEBAR_PROJECT_LINES))
	if construction.families_without_plot > 0:
		lines.append("%d famil%s want a home plot (P)" % [construction.families_without_plot, "y" if construction.families_without_plot == 1 else "ies"])
	var marked: int = city.woodland.marked.size()
	if marked > 0:
		lines.append("Woods to clear: %d tile%s%s" % [marked, "" if marked == 1 else "s", "" if city.woodland.get_clearing_obstacle() == "" else " (%s)" % city.woodland.get_clearing_obstacle()])
	lines.append_array(city.land.get_notices())
	lines.append_array(FamilyAmbitions.get_notices(city))
	lines.append_array(city.trade.get_notices())
	lines.append_array(city.defense.get_notices())
	var tilling: int = city.farmland.marked.size()
	if tilling > 0:
		lines.append("Land to till: %d tile%s%s" % [tilling, "" if tilling == 1 else "s", "" if not city.farmland.get_farms().is_empty() else " (needs a working field)"])
	return lines

static func get_project_lines(city: City, project: ConstructionProject) -> Array[String]:
	var construction: TownConstruction = city.construction
	var lines: Array[String] = []
	lines.append("Status: " + construction.get_status_text(project))
	if not project.materials_needed.is_empty():
		var parts: Array[String] = []
		for material: String in project.materials_needed.keys():
			parts.append("%d/%d %s" % [int(project.materials_delivered.get(material, 0)), int(project.materials_needed[material]), material])
		lines.append("On site: " + ", ".join(parts))
	lines.append("Work: %.1f of %.1f family-days" % [project.work_done, project.work_required])
	var crew: Array[String] = []
	for household_id: int in project.crew_household_ids:
		var label: String = city.get_household_label(household_id)
		if construction.spare_time_today.has(household_id):
			label += " (spare)"
		crew.append(label)
	lines.append("Builders: " + (", ".join(crew) if not crew.is_empty() else "none today"))
	var per_unit: float = city.logistics.get_site_haul_days_per_unit(project.get_site_tile())
	if not project.materials_needed.is_empty() and city.logistics.has_map() and not is_inf(per_unit):
		lines.append("Carrying: %.2f family-days a load" % (per_unit * EconomyBalance.CARRY_LOAD))
	lines.append("Asked by: " + get_requester_text(city, project))
	if project.site_note != "":
		lines.append("Sited: " + project.site_note)
	lines.append("Paid from: " + get_funder_text(project))
	return lines

static func get_plot_lines(city: City, plot: Dictionary) -> Array[String]:
	var lines: Array[String] = ["Land set aside for a family home."]
	var project: ConstructionProject = city.construction.get_project(int(plot["project_id"]))
	if project == null:
		lines.append("Open: a family without a home will claim it.")
	else:
		lines.append("Claimed by " + city.get_household_label(project.claimant_household_id))
	return lines

# What travel costs a workplace's family, for its card: one or two lines.
static func get_travel_lines(city: City, building: Building) -> Array[String]:
	var lines: Array[String] = []
	if not city.logistics.has_map() or not building.is_production_building():
		return lines
	var travel: Dictionary = city.logistics.get_travel(building)
	if not travel["reachable"]:
		lines.append("Travel: no route to a store or home (-%d%%)" % int(round(float(travel["share"]) * 100.0)))
		return lines
	lines.append("Travel: -%d%% output" % int(round(float(travel["share"]) * 100.0)))
	var detail: String = "haul %d to store -%d%%" % [int(round(float(travel["haul_effort"]))), int(round(float(travel["haul_share"]) * 100.0))]
	if building.assigned_household_id >= 0:
		detail += ", walk %d -%d%%" % [int(round(float(travel["commute_effort"]))), int(round(float(travel["commute_share"]) * 100.0))]
	lines.append("  " + detail)
	var trodden: float = city.logistics.get_trodden_share(building)
	if trodden > 0.0:
		lines.append("  %d%% of the way on paths or roads" % int(round(trodden * 100.0)))
	var base: String = BuildingTiers.get_base_type(building.type)
	if building.is_stone() or building.wood_kind != "":
		lines.append("Built of %s: upkeep every %d days" % [LocalMaterials.describe(building.material, building.wood_kind, building.stone_kind), building.get_maintenance_interval()])
	if base == Building.BUILDING_FISHER:
		lines.append("Catch: %d%% of a full one (water in reach)" % int(round(city.land.get_reach_factor(building) * 100.0)))
	elif base == Building.BUILDING_HUNTER:
		lines.append("Game: %d%% of what a lodge deep in the woods brings home" % int(round(city.land.get_reach_factor(building) * 100.0)))
	elif base == Building.BUILDING_HERDER:
		lines.append("Grazing: %d%% of a full flock (open land in reach)" % int(round(city.land.get_reach_factor(building) * 100.0)))
	elif base == Building.BUILDING_WOODCUTTER:
		var target: Vector2i = city.woodland.get_cutting_target(building)
		if target.x < 0:
			lines.append("Timber: no trees left it may fell")
		else:
			lines.append("Timber: %d%% of a full cut (trees %d tiles off)" % [int(round(city.woodland.get_felling_factor(building) * 100.0)), int(round(Vector2(target - TownLogistics.center_tile(building.tile, building.size)).length()))])
	elif TownDeposits.draws_on_deposit(building):
		var kind: String = TownDeposits.get_deposit_kind(building.type)
		var factor: float = TownDeposits.get_factor(city, building)
		if factor <= 0.0:
			lines.append("%s: worked out (none left underfoot)" % kind.capitalize())
		else:
			lines.append("%s: %d%% of a full yield (%s %s underfoot, %d left)" % [kind.capitalize(), int(round(factor * 100.0)), TownDeposits.describe_quality(factor), kind, TownDeposits.get_left_under(city, building)])
	if city.land.is_wolf_exposed(building):
		lines.append("Wolves in winter: -%d%% (fence the yard)" % int(round((1.0 - EconomyBalance.WOLF_WINTER_YIELD) * 100.0)))
	if city.land.is_waterlogged(building):
		lines.append("High water: waterlogged this spring")
	var trips: float = float(city.logistics.trampled_trips.get(building.id, 0.0))
	if TownLogistics.is_field(building) and not building.fenced and trips > 0.0:
		lines.append("Trampled: -%d%% harvest (%.1f trips a day through it)" % [int(round(city.logistics.get_field_trample_loss(building) * 100.0)), trips])
	return lines
