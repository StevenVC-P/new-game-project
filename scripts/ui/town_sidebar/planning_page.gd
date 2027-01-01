class_name SidebarPlanningPage
extends RefCounted

# What the player plans for the community (docs/TOWN_UI.md): land marked for a purpose
# (Designate), shared works paid from the common stores, and a pointer to the appeals that shape
# families' own choices (Encourage, under Community). While families lead, placing any other
# building directly is an optional, folded-away Commission; under the classic rules the whole
# catalog shows. Every entry selects an existing tool; nothing here adds a way to build. With
# commissioned commons on (C2, TownCommissions) the commons are commissioned instead and only roads
# remain to place.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

# The town view's shortcut for each tool. It mirrors main.gd's handle_building_selection_key_event;
# tests/town_sidebar_validation.gd presses each key and checks the tool it selects.
const TOOL_KEYS: Dictionary = {
	"plot": "P", "clear_woods": "C", "protect_woods": "V", "till_land": "F",
	"road": "G", "work_ground": "K", "residential": "N",
}
# The key that cycles the map's lenses (TownLenses), mirroring main.gd's KEY_Z; not a tool, so
# tests/town_lenses_validation.gd presses it rather than the shortcut test above.
const LENS_KEY: String = "Z"
const DESIGNATIONS: Array[String] = [TownConstruction.PLOT, TownInfluence.WORK_GROUND, TownWoodland.CLEAR, TownWoodland.PROTECT, TownFarmland.TILL]
# Communal infrastructure: what families leading their own work still look to the community for.
const SHARED_WORKS: Array[String] = [TownConstruction.ROAD, Building.BUILDING_STOREHOUSE, Building.BUILDING_WATCH_POST]
const PROJECTS_SHOWN: int = 6
# Where other pages send the player for land.
const OPEN_LAND: String = "Open land"
# Marks a town can go years without.
const SELDOM: Array[String] = [TownConstruction.PLOT, TownInfluence.WORK_GROUND, TownWoodland.PROTECT]
# Catalog categories under the names this page gives them.
const CATEGORY_NAMES: Dictionary = {"Town Planning": "Roads and stores", "Hand Work (Tier 0)": "Hand work"}

static func build(context: Dictionary) -> Array:
	var city: City = context["city"]
	var tool: String = str(context.get("tool", ""))
	var placing: bool = bool(context.get("placing", false))
	var blocks: Array = []
	if city.influence.enabled:
		blocks.append(SidebarPurpose.get_block(city, "planning"))
	else:
		blocks.append({"kind": "text", "text": "Classic rules: you plan every building, and families build them.", "muted": true})
	blocks.append_array(WhoPlans.get_blocks(city))
	# The land first: it is what families wait for, and the one thing here nobody else can do.
	blocks.append({"kind": "heading", "text": OPEN_LAND, "note": "yours to decide"})
	if city.influence.enabled:
		blocks.append(get_residential_card(city, tool if placing else ""))
	var seldom: Array = []
	for designation: String in DESIGNATIONS:
		if designation == TownInfluence.WORK_GROUND and not city.influence.enabled:
			continue
		var in_hand: bool = placing and tool == designation
		var is_folded: bool = city.influence.enabled and SELDOM.has(designation) and not in_hand
		(seldom if is_folded else blocks).append(get_designation_card(city, designation, in_hand))
	# What a camp has no use for yet waits (GrowingMenus); a mark in the player's hand never does.
	var has_works: bool = GrowingMenus.is_open(city, GrowingMenus.WORKS)
	if not seldom.is_empty() and has_works:
		blocks.append({"kind": "expander", "id": "planning_more_land", "title": "More ways to mark land (%d)" % seldom.size(), "blocks": seldom})
	if has_works:
		blocks.append_array(CommonWoods.get_blocks(city))
	if TownCommissions.is_on(city):
		blocks.append_array(get_commission_blocks(city))
	if city.influence.enabled:
		blocks.append({"kind": "expander", "id": "planning_material", "title": "Common works are built of: %s" % str(MATERIAL_NAMES.get(city.influence.build_material, "timber")).to_lower(), "blocks": [get_material_card(city)]})
	else:
		blocks.append(get_material_card(city))

	if TownCommissions.retires_placement(city):
		# Commissioned commons (C2b): the storehouse, watch post, well and hall are commissioned above,
		# never placed, and the optional expander that placed a family's building is gone (the owner's
		# rule). Roads stay the player's to lay.
		blocks.append({"kind": "heading", "text": "Shared works", "note": "paid from the stores"})
		blocks.append({"kind": "text", "text": "Roads serve everyone, and you lay them. The town's other common works are commissioned above: families site and build them.", "muted": true})
		blocks.append_array(get_catalog_rows(city, tool, placing, func(id: String) -> bool: return id == TownConstruction.ROAD, false))
	elif city.influence.enabled:
		# Families lead: land and what the community holds in common come first; placing a family's
		# building directly stays possible, folded away as an optional commission.
		blocks.append({"kind": "heading", "text": "Shared works", "note": "paid from the stores"})
		blocks.append({"kind": "text", "text": "Roads, stores and the watch serve everyone. Families do the building, carrying materials from the stores.", "muted": true})
		blocks.append_array(get_catalog_rows(city, tool, placing, func(id: String) -> bool: return SHARED_WORKS.has(id), false))
		blocks.append_array(get_well_blocks(city, tool, placing))
		blocks.append_array(get_meeting_hall_blocks(city, tool, placing))
		blocks.append({"kind": "text", "text": "A storehouse shortens the carrying of workplaces near it, and keeps up to %d food dry: food under its roof spoils at %d%% of the open rate (%d%% of the store is covered now)." % [roundi(EconomyBalance.STOREHOUSE_FOOD_KEPT), roundi(EconomyBalance.STOREHOUSE_SPOIL_FACTOR * 100.0), roundi((1.0 - TownFood.get_kept_factor(city)) / (1.0 - EconomyBalance.STOREHOUSE_SPOIL_FACTOR) * 100.0)], "muted": true})
		var private: Array = [{"kind": "text", "text": "Families build their own homes and choose their own work. Commissioning places a building for them, paid from the stores, for when one is wanted just there.", "muted": true}]
		private.append_array(get_catalog_rows(city, tool, placing, func(id: String) -> bool: return not SHARED_WORKS.has(id), true))
		blocks.append({"kind": "gap", "size": 4.0})
		blocks.append({"kind": "expander", "id": "planning_commission", "title": "Commission a building (optional)", "blocks": private})
	else:
		blocks.append({"kind": "heading", "text": "Commission", "note": "paid from the stores"})
		blocks.append({"kind": "text", "text": "Families do the building, carrying materials from the stores.", "muted": true})
		blocks.append_array(get_catalog_rows(city, tool, placing, func(_id: String) -> bool: return true, true))
		blocks.append_array(get_well_blocks(city, tool, placing))
	blocks.append({"kind": "text", "text": "A dot: the stores can supply it now. A triangle: it waits for materials.", "muted": true})

	blocks.append({"kind": "heading", "text": "Underway", "note": "%d" % city.construction.projects.size() if not city.construction.projects.is_empty() else ""})
	blocks.append_array(get_project_blocks(city))

	var keys: Array = []
	for line: String in ["B lists the land tools; families build the rest", "P home plot, G road, C clear woods, F till land" + (", K work ground, N residential land" if city.influence.enabled else ""), "Click the map to place; roads and areas take two clicks", "Esc or right click stops placing and clears a selection", "M calls the militia, L shows families, Tab changes page", LENS_KEY + " shows the land's lenses in turn: soil, water, woods, stone & clay, pasture (Esc for the plain map)","Space pauses"]:
		keys.append({"kind": "text", "text": line, "muted": true})
	blocks.append({"kind": "gap", "size": 6.0})
	blocks.append({"kind": "expander", "id": "planning_keys", "title": "Keyboard shortcuts", "blocks": keys})
	return blocks

# Commissioned commons (C2a; docs/COMMISSIONING_BRIEF.md): the player names the work and an area,
# never a tile. Each area's button shows its clear sites today and, pointed at, lights the area on the
# map (main.gd reads the hovered button's "lens"); commissions waiting to be sited are listed under it,
# and ones being built are in Underway.
const COMMISSION_PURPOSE: Dictionary = {
	Building.BUILDING_STOREHOUSE: "Keeps food dry under its roof, and shortens the carrying of the workplaces near it.",
	Building.BUILDING_WELL: "Drinking water for the homes around it: their daily walk for water shortens. A family sites it where the most walking is saved; a hill takes twice the digging.",
	Building.BUILDING_WATCH_POST: "A family keeps watch from it, guarding the stores against bands on the road. A family sites it out toward the edge, in sight of the homes.",
	Building.BUILDING_MEETING_HALL: "Where the village keeps its by-laws; without one they pause. A family sites it central to the homes.",
}

# The same in the few words a folded line has room for.
const COMMISSION_SHORT: Dictionary = {
	Building.BUILDING_STOREHOUSE: "keeps food from spoiling",
	Building.BUILDING_WELL: "a shorter walk for water",
	Building.BUILDING_WATCH_POST: "a guard on the road",
	Building.BUILDING_MEETING_HALL: "where by-laws are kept",
}

static func get_commission_blocks(city: City) -> Array:
	var blocks: Array = []
	blocks.append({"kind": "heading", "text": "Commission a common work", "note": "you say where" if WhoPlans.is_planned(city) else "families site it"})
	blocks.append({"kind": "text", "text": "Say what the town should have and %s, and families with time to spare build it from the common store." % ("where" if WhoPlans.is_planned(city) else "roughly where. A family picks the exact spot"), "muted": true})
	var open: int = TownCommissions.count_open(city)
	var full: bool = open >= EconomyBalance.COMMISSIONS_OPEN_MAX
	for work: String in TownCommissions.get_works(city):
		var material: String = city.construction.resolve_material(work, ConstructionProject.REQUESTED_BY_PLAYER, "")
		var cost: Dictionary = EconomyBalance.get_build_cost(work, material)
		var work_days: float = EconomyBalance.get_build_work_days(work, material)
		var buttons: Array = []
		var opens: bool = false
		# Where the player plans the town, it goes where the player stakes it.
		if WhoPlans.is_planned(city):
			buttons.append({"text": "Stake its place", "enabled": not full, "action": {"action": FoundingStakes.ACTION, "work": work}})
		for area: String in TownCommissions.AREAS if buttons.is_empty() else [] as Array[String]:
			var count: int = TownCommissions.get_known_sites(city, work, area).size()
			# No clear ground there: the player can commission it and open the land (C2c).
			var to_fell: int = TownLandOpening.count_offer(city, work, area) if count == 0 else 0
			opens = opens or to_fell > 0
			buttons.append({"text": "%s (%s)" % [TownCommissions.AREA_BUTTONS[area], "fell %d" % to_fell if to_fell > 0 else TownPetitions.plural(count, "site", "sites")], "enabled": (count > 0 or to_fell > 0) and not full, "action": {"action": "commission", "work": work, "area": area, "open": to_fell > 0, "lens": TownCommissions.get_lens(work, area)}})
		var muted: Array = ["The stores can supply it now." if city.construction.can_supply(cost) else "The stores are short: it will wait for its materials."]
		if opens:
			muted.append("\"Fell\" opens the land: that many wooded tiles are cleared first, by the woodcutters.")
		if full:
			muted.append("%d commissions are open; another can be made once one is sited and built." % open)
		if not WhoPlans.is_planned(city):
			muted.append("A site is a place clear enough to build on today. Point at a place to see it on the map.")
		var card: Dictionary = {"kind": "card", "title": BuildingTiers.get_display_name(work), "tag": "commission", "lines": [
			str(COMMISSION_PURPOSE.get(work, "")).replace("A family sites it", "It belongs") if WhoPlans.is_planned(city) else str(COMMISSION_PURPOSE.get(work, "")),
			"Costs %s; a full crew of free families raises it in about %d days. Nothing is taken until builders carry it." % [TownCommissions.describe_cost(cost, work_days), ceili(work_days / float(EconomyBalance.MAX_CREW))]], "muted": muted, "buttons": buttons, "columns": 2}
		blocks.append({"kind": "expander", "id": "planning_work_" + work, "title": "%s: %s" % [card["title"], COMMISSION_SHORT.get(work, "a common work")], "blocks": [card]})
	for record: Dictionary in TownCommissions.get_open(city):
		if str(record["state"]) != TownCommissions.WAITING:
			continue
		var card: Dictionary = TownCommissions.get_card(city, record)
		blocks.append({"kind": "card", "title": card["title"], "tag": "waiting", "tone": SP.TONE_CAUTION if str(record["obstacle"]) != "" else SP.TONE_INFO, "lines": card["lines"], "buttons": ([TownLandOpening.get_button(city, record)] if TownLandOpening.can_open(city, record) else []) + [{"text": "Withdraw it", "action": {"action": "withdraw_commission", "id": int(record["id"])}}]})
	return blocks

# What the buildings the player plans are built of (sprint S4; owner D6: the player chooses for
# communal construction, families for their own). Fields and hand work are timber whatever is chosen.
const MATERIAL_NAMES: Dictionary = {"timber": "Timber", "stone": "Stone", "dressed_stone": "Dressed stone", "brick": "Brick", "earth": "Earth"}

static func get_material_card(city: City) -> Dictionary:
	var chosen: String = city.influence.build_material
	var house: Array[String] = []
	for material: String in LocalMaterials.get_materials(city):
		house.append("%s %s" % [MATERIAL_NAMES[material], cost_text(EconomyBalance.get_build_cost(Building.BUILDING_HOUSE, material))])
	var lines: Array = ["What the buildings you plan are built of. Stone takes longer to raise but needs fewer tools to keep up, and a stone home less firewood. Families choose for their own homes and work."]
	var muted: Array = ["A house: " + "; ".join(house), "In store: %d stone blocks, %d masonry, %d bricks" % [int(city.resources.get("stone_blocks", 0)), int(city.resources.get("masonry", 0)), int(city.resources.get("bricks", 0))]]
	if LocalMaterials.is_on(city):
		lines.append("Earth takes the least wood and the most work, and a quake brings it down.")
		muted.append("About %d%% of the wood in store is hardwood (%s), the rest %s; the stone is %s. Hard kinds are slow to raise and last, soft ones quick and sooner worn." % [roundi(LocalMaterials.get_hard_share(city) * 100.0), LocalMaterials.get_hardwood(LocalMaterials.get_climate(city)), LocalMaterials.get_softwood(LocalMaterials.get_climate(city)), LocalMaterials.get_stone(city)])
	var buttons: Array = []
	for material: String in LocalMaterials.get_materials(city):
		buttons.append({"text": MATERIAL_NAMES[material], "toggle": true, "active": chosen == material, "action": {"action": "set_build_material", "material": material}})
	return {"kind": "card", "title": "Building material", "lines": lines, "muted": muted, "buttons": buttons, "columns": 2}

# Land set aside for homes (HomeSites): families choose their own sites on it, by what they value;
# preferred land is the community's hope, which receptive families heed more. No workplace may be
# opened on either.
static func get_residential_card(city: City, tool: String) -> Dictionary:
	var land: int = HomeSites.count_land(city)
	var preferred: int = HomeSites.count_land(city, HomeSites.LAND_PREFERRED)
	var muted: Array = []
	if land == 0 and HomeSites.is_open_ground(city):
		muted.append("None marked, and none is needed: such a family looks over any open ground near the stores.")
	elif land == 0:
		muted.append("None set aside: families cannot build homes except on plots.")
	else:
		muted.append("%d tiles set aside%s; room for %d more homes" % [land, " (%d preferred)" % preferred if preferred > 0 else "", HomeSites.count_room(city)])
	var waiting: int = city.construction.families_without_plot
	if waiting > 0:
		muted.append("%d famil%s found nowhere to build last month" % [waiting, "y" if waiting == 1 else "ies"])
	var buttons: Array = []
	for id: String in [HomeSites.TOOL_LAND, HomeSites.TOOL_PREFERRED, HomeSites.TOOL_CLEAR]:
		buttons.append({"text": ["Mark", "Prefer", "Clear"][buttons.size()], "toggle": true, "active": tool == id, "action": {"action": "select_tool", "tool": id}})
	return {"kind": "card", "title": "Land for homes", "tag": "key N", "lines": ["Families build only where you allow it. Each picks its own spot, by what it values." if not WhoPlans.is_planned(city) else "Where a family with no stake to suit it looks for a spot to ask you for."], "muted": muted, "more": {"id": "planning_homes_how", "title": "How to mark it", "lines": ["Press Mark, then click two corners on the map. The same block again unmarks it.", "Prefer: where you would rather they built. Some families heed it, and none has to.", "Clear takes land back. Roads and storehouses may stand among the homes; workshops may not."]}, "buttons": buttons, "columns": 3, "selected": HomeSites.TOOL_LEVELS.has(tool)}

# The catalog's buildings that `include` accepts (designations aside), with cost, readiness and
# shortcut; under their category names when `headed`.
static func get_catalog_rows(city: City, tool: String, placing: bool, include: Callable, headed: bool) -> Array:
	var blocks: Array = []
	var current_category: String = ""
	for entry: Dictionary in BuildMenuHelper.get_building_catalog():
		var id: String = str(entry["id"])
		if DESIGNATIONS.has(id) or not include.call(id):
			continue
		var category: String = str(CATEGORY_NAMES.get(entry["category"], entry["category"]))
		if headed and category != current_category:
			current_category = category
			blocks.append({"kind": "gap", "size": 4.0})
			blocks.append({"kind": "text", "text": category, "muted": true})
		blocks.append(get_tool_row(city, id, str(entry["display_name"]), tool, placing))
	return blocks

# With standing policies on (POL1b, TownPolicies): the meeting hall, the commons the village's by-laws
# need, which only the player places. Without policies there are no by-laws to keep, so it isn't offered.
static func get_meeting_hall_blocks(city: City, tool: String, placing: bool) -> Array:
	if not TownPolicies.is_on(city) and not TownHalls.is_on(city):
		return []
	var standing: bool = TownPolicies.has_meeting_hall(city)
	return [
		get_tool_row(city, Building.BUILDING_MEETING_HALL, BuildingTiers.get_display_name(Building.BUILDING_MEETING_HALL), tool, placing),
		{"kind": "text", "text": "The meeting hall is where the village keeps its by-laws (Community page, Policies): from Village, rules with several conditions, an answer when they don't hold, a newcomer quota, backing work and callings. Without one they pause. %s%s" % ["The town has one." if standing else "The town has none yet.", " A hall can also be given over to a purpose: a school, a shrine, a bathhouse, a guildhall, an alehouse or a drill hall." if TownHalls.is_on(city) else ""], "muted": true},
	]

# One building's row: its cost under the player's material, whether the stores can supply it, its key.
static func get_tool_row(city: City, id: String, display_name: String, tool: String, placing: bool) -> Dictionary:
	var cost: Dictionary = EconomyBalance.get_build_cost(id, city.construction.resolve_material(id, ConstructionProject.REQUESTED_BY_PLAYER, ""))
	var ready: bool = city.construction.can_supply(cost)
	var row: Dictionary = {"kind": "row", "label": display_name, "value": cost_text(cost), "tone": SP.TONE_GOOD if ready else SP.TONE_CAUTION, "action": {"action": "select_tool", "tool": id}, "selected": placing and tool == id}
	if TOOL_KEYS.has(id):
		row["key"] = TOOL_KEYS[id]
	return row

# Under urb1_water (URB1a, TownWater): the well, a common work only the player places.
static func get_well_blocks(city: City, tool: String, placing: bool) -> Array:
	if not TownWater.is_on(city):
		return []
	return [
		get_tool_row(city, Building.BUILDING_WELL, BuildingTiers.get_display_name(Building.BUILDING_WELL), tool, placing),
		{"kind": "text", "text": "A well is drinking water for the homes around it: each family walks to its nearest water every day, and the walk comes out of its working day. One well serves %d people before they queue; a hill takes twice the digging." % EconomyBalance.WELL_PEOPLE, "muted": true},
	]

static func get_designation_card(city: City, designation: String, selected: bool) -> Dictionary:
	var title: String = ""
	var lines: Array = []
	var muted: Array = []
	match designation:
		TownConstruction.PLOT:
			title = "Home plots"
			lines.append("An exact site for one family home, for when a home should go just there. Families still choose among the sites open to them." if city.influence.enabled else "Land set aside for a family home. Families build their own houses there.")
			var waiting: int = city.construction.families_without_plot
			var free: int = city.construction.plots.filter(func(plot: Dictionary) -> bool: return int(plot["project_id"]) < 0).size()
			muted.append("%d plot%s free; %s" % [free, "" if free == 1 else "s", "no family without a home needs one now, so they wait for newcomers and grown children" if waiting == 0 and free > 0 else "%d famil%s waiting for one" % [waiting, "y" if waiting == 1 else "ies"]])
			var huts: String = FamilyDevelopment.describe_huts(city)
			if huts != "":
				muted.append(huts)
		TownInfluence.WORK_GROUND:
			title = "Work ground"
			lines.append("Where families may open workplaces of their own. Two corners; again to unmark.")
			var marked: int = city.influence.count_work_ground()
			muted.append("%d tiles marked" % marked if marked > 0 else "None marked: families open workplaces anywhere the land allows")
		TownWoodland.CLEAR:
			title = "Clear woods"
			lines.append("Woods for the woodcutters to fell. Two corners.")
			# Marked woods are a binding task: felled first, as labor and time allow; when they cannot be,
			# the obstacle is said.
			var obstacle: String = city.woodland.get_clearing_obstacle()
			muted.append("%d tiles marked%s" % [city.woodland.marked.size(), "" if obstacle == "" else "; " + obstacle])
		TownWoodland.PROTECT:
			title = "Keep woods"
			lines.append("Woods no one may fell: hunting grounds, the town's firewood, its shelter. Woodcutters go farther for timber and bring in less. Two corners; again to lift.")
			muted.append("%d tiles kept" % city.woodland.protected.size() if not city.woodland.protected.is_empty() else "None kept")
		TownFarmland.TILL:
			title = "Till land"
			lines.append("The families who work a field already break this ground a little each day. Once broken it is farmland, and a new field can be opened on it. Two corners.")
			var tillers: int = city.farmland.get_farms().size()
			if city.farmland.marked.is_empty():
				muted.append("None marked" if city.farmland.tilled_count == 0 else "None marked; %s broken so far" % TownPetitions.plural(city.farmland.tilled_count, "tile", "tiles"))
			elif tillers == 0:
				muted.append("%d tiles marked; no one works a field yet, so no one is breaking them" % city.farmland.marked.size())
			else:
				muted.append("%d tiles marked; %s breaking them, %d broken so far" % [city.farmland.marked.size(), TownPetitions.plural(tillers, "field's family is", "fields' families are"), city.farmland.tilled_count])
	return {"kind": "card", "title": title, "tag": "key " + str(TOOL_KEYS.get(designation, "")), "lines": lines, "muted": muted, "action": {"action": "select_tool", "tool": designation}, "selected": selected}

static func get_project_blocks(city: City) -> Array:
	var blocks: Array = []
	var construction: TownConstruction = city.construction
	if construction.projects.is_empty():
		blocks.append({"kind": "text", "text": "Nothing is being built.", "muted": true})
		return blocks
	var cards: Array = []
	for project: ConstructionProject in construction.projects:
		# A commissioned common work shows its commission's one card: who sited it, where, why, the cost.
		var record: Dictionary = TownCommissions.get_record_for(city, project)
		if not record.is_empty():
			var card: Dictionary = TownCommissions.get_card(city, record)
			cards.append({"kind": "card", "title": card["title"], "tag": "commissioned", "lines": card["lines"], "muted": ["Paid from %s" % ConstructionDisplayHelper.get_funder_text(project)]})
			continue
		cards.append({"kind": "card", "title": ConstructionDisplayHelper.get_project_title(city, project), "lines": [construction.get_status_text(project)], "muted": ["Asked by %s; paid from %s" % [ConstructionDisplayHelper.get_requester_text(city, project), ConstructionDisplayHelper.get_funder_text(project)]]})
	blocks.append_array(cards.slice(0, PROJECTS_SHOWN))
	if cards.size() > PROJECTS_SHOWN:
		blocks.append({"kind": "expander", "id": "planning_more_projects", "title": "%d more" % (cards.size() - PROJECTS_SHOWN), "blocks": cards.slice(PROJECTS_SHOWN)})
	return blocks

static func cost_text(cost: Dictionary) -> String:
	if cost.is_empty():
		return "free"
	var parts: Array[String] = []
	for material: String in cost.keys():
		if int(cost[material]) > 0:
			parts.append("%d %s" % [int(cost[material]), material.replace("_", " ")])
	return ", ".join(parts) if not parts.is_empty() else "free"
