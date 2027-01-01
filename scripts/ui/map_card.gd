class_name MapCard
extends RefCounted

# What the card beside a building on the town map says and offers in a town its families lead (docs/TOWN_UI.md): whose it
# is, what goes on there and what holds it back, in words, and only what is the community's to decide: a better building,
# a fence, its upkeep. Who works where is the families' own choice (AGENTS.md, Design North Star), so nothing here sends
# or removes anyone. CityBuildingOverlay draws it and carries out what is pressed; other towns keep its older card.

const WORN: int = 50

# {"title", "lines": [text], "options": [{"text", "action", "ready", ...}]}
static func get_card(city: City, building: Building) -> Dictionary:
	var family: Household = city.get_household_for_building_id(building.id) if building.is_house() else city.get_household_by_id(building.assigned_household_id)
	var kind: String = "house" if building.type == Building.BUILDING_HOUSE else LineSpecialties.get_building_name(city, building).to_lower()
	var card: Dictionary = {"title": UiKit.capital(kind), "lines": [], "options": []}
	if family != null:
		card["title"] = "%s's %s" % [city.get_household_label(family.id), kind]
	if building.is_store():
		card["lines"] = ["Keeps the town's goods. The nearer a workplace is, the less of its day goes on carrying."]
	elif building.is_house():
		card["lines"] = get_house_lines(city, family)
		if building.wood_kind != "":
			var nature: String = LocalMaterials.describe_nature(building.material, building.wood_kind, building.stone_kind)
			card["lines"].append("Built of %s%s." % [LocalMaterials.describe(building.material, building.wood_kind, building.stone_kind), "" if nature == "" else " (%s)" % nature])
	else:
		card["lines"] = get_work_lines(city, building, family)
		if not building.is_tier0():
			card["options"].append({"text": "Stop its upkeep from the common store" if building.receives_maintenance else "Keep it in repair again", "action": "toggle_maintenance", "ready": not building.receives_maintenance})
	add_upgrade(city, building, card)
	add_fence(city, building, card)
	return card

static func get_house_lines(city: City, family: Household) -> Array:
	if family == null:
		return ["Nobody lives here."]
	var lines: Array = [SidebarFamiliesPage.count_people(family) + ". " + UiKit.capital(SidebarFamiliesPage.describe_now(city, family)).trim_suffix(".") + "."]
	var pressing: Dictionary = SidebarFamiliesPage.get_pressing(city, family)
	if str(pressing.get("text", "")) != "":
		lines.append(str(pressing["text"]).trim_suffix(".") + ".")
	lines.append("More on the Families page.")
	return lines

static func get_work_lines(city: City, building: Building, family: Household) -> Array:
	var lines: Array = []
	if family == null and building.assigned_workers <= 0:
		lines.append("Nobody works here. A family takes it up when it has a reason to.")
	elif family != null:
		var making: String = SidebarFamiliesPage.describe_making(building)
		if making != "":
			lines.append(UiKit.capital(making) + ".")
		match family.get_match_quality(building.type):
			CultureEffects.MATCH_GOOD: lines.append("The work suits them.")
			CultureEffects.MATCH_POOR: lines.append("It isn't the work they are called to, and they bring in less.")
	if not building.is_tier0():
		lines.append(("Worn, and making less" if building.maintenance_level < WORN else "In good repair") + (", kept up with the common store's tools." if building.receives_maintenance else ". Its upkeep is stopped, so it wears down."))
	for line: String in ProductionRequirementHelper.get_requirement_lines(city, building) + ConstructionDisplayHelper.get_travel_lines(city, building):
		var said: String = put_plainly(line)
		if said != "":
			lines.append(said)
	return lines

# The older card's figures in words; "" for what the card has said already or no one needs.
static func put_plainly(line: String) -> String:
	for start: String in ["Assigned labor", "Maintenance:", "Inputs: satisfied", "Fit:", "  haul", "Family support", "Workplace stability", "Housing instability"]:
		if line.begins_with(start):
			return ""
	if line.begins_with("Inputs: missing "):
		return "It has run out of %s to work with." % GoodsNeedBucketHelper.get_good_display_name(line.trim_prefix("Inputs: missing ")).to_lower()
	if line.begins_with("Food shortage"):
		return "Food is short, and hungry people work slowly."
	if line.begins_with("Travel: no route"):
		return "There is no way from here to a store or a home."
	if line.begins_with("Travel: -"):
		var share: String = line.trim_prefix("Travel: -").get_slice("%", 0)
		return "" if share == "0" else "Walking and carrying take %s%% of the day." % share
	return "" if line.contains("of the way on paths or roads") else line.strip_edges()

static func describe_cost(cost: Dictionary) -> String:
	var needed: Dictionary = {}
	for good: String in cost:
		if int(cost[good]) > 0:
			needed[good.replace("_", " ")] = cost[good]
	return FoundingDialog.describe_goods(needed) if not needed.is_empty() else "costs nothing"

static func add_upgrade(city: City, building: Building, card: Dictionary) -> void:
	var better: String = BuildingTiers.get_upgrade_type(building.type)
	if better == "":
		return
	var project: ConstructionProject = city.construction.get_upgrade_project(building.id)
	if project != null:
		card["lines"].append("Being improved: " + city.construction.get_status_text(project))
		card["options"].append({"text": "Call off the improvement", "action": "cancel_project", "project_id": project.id, "ready": false})
		return
	var cost: Dictionary = city.get_upgrade_cost(building.id)
	card["options"].append({"text": "Make it a proper %s (%s)" % [BuildingTiers.get_display_name(better).to_lower() if better != Building.BUILDING_HOUSE else "house", describe_cost(cost)], "action": "upgrade", "ready": city.construction.can_supply(cost)})

static func add_fence(city: City, building: Building, card: Dictionary) -> void:
	if building.fenced:
		card["lines"].append("Fenced: nobody else walks through.")
		return
	if building.is_store() or BuildingTiers.get_base_type(building.type) == Building.BUILDING_QUARRY:
		return
	var project: ConstructionProject = city.construction.get_fence_project(building.id)
	if project != null:
		card["lines"].append("Being fenced: " + city.construction.get_status_text(project))
		card["options"].append({"text": "Call off the fence", "action": "cancel_project", "project_id": project.id, "ready": false})
		return
	var cost: Dictionary = EconomyBalance.get_fence_cost(building.size)
	card["options"].append({"text": "Fence the %s (%s)" % ["field" if TownLogistics.is_field(building) else "yard", describe_cost(cost)], "action": "fence", "ready": city.construction.can_supply(cost)})
