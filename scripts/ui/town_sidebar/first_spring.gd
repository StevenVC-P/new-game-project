class_name SidebarFirstYear
extends RefCounted

# What a first year turns on, together in one short list from the first morning (owner's playtest, 2026-12-28): the
# promises, food, homes and winter, each with how it stands, by when it matters, and what the player can do about it
# behind a click. The guide (FirstYearGuide) still raises one thing at a time; this is where they can all be found.
#
# What is so now and what is only a reckoning are told apart: a store is counted, the months ahead are provisional.
# Reads the town and changes nothing.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")
const WINTER_FIRST_DAY: int = Calendar.DAYS_PER_YEAR * 3 / 4 + 1
const FIRST_WORD_OF_WINTER: int = Calendar.DAYS_PER_YEAR / 4

static func is_shown(city: City) -> bool:
	return WholeWorld.is_on(city) and TownCharter.is_on(city) and city.construction.day <= Calendar.DAYS_PER_YEAR and not city.households.is_empty()

static func get_blocks(city: City) -> Array:
	if not is_shown(city):
		return []
	var items: Array = [get_promises(city), get_food(city), get_homes(city), get_winter(city)]
	var later: PackedStringArray = []
	if GrowingMenus.is_on(city):
		# On the first morning food and homes are enough to think of; the rest is named, and joins the list in its time.
		if not GrowingMenus.is_open(city, GrowingMenus.CHARTER) and not TownCharter.is_sworn(city):
			items[0] = {}
			later.append("promises to choose before summer")
		if city.construction.day < FIRST_WORD_OF_WINTER and items[3]["tone"] != SP.TONE_ALERT:
			later.append("winter %s" % items[3]["when"])
			items[3] = {}
	items = items.filter(func(item: Dictionary) -> bool: return not item.is_empty())
	# The nearest first; what is already wrong before what is only coming.
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	var blocks: Array = [{"kind": "heading", "text": "The first year"}, {"kind": "concerns", "items": items}]
	if not later.is_empty():
		blocks.append({"kind": "text", "text": "Later: %s." % ", and ".join(later), "muted": true})
	return blocks

static func in_days(days: int) -> String:
	return "today" if days <= 0 else "tomorrow" if days == 1 else "in %d days" % days

static func count_days(days: int) -> String:
	return "1 day" if days == 1 else "%d days" % days

static func get_promises(city: City) -> Dictionary:
	var open: Dictionary = {"text": "Open the charter", "primary": not TownCharter.is_sworn(city), "action": {"action": "open_charter"}}
	if TownCharter.is_sworn(city):
		var kept: int = TownCharter.get_aims(city).filter(func(aim: Dictionary) -> bool: return bool(TownCharter.read(city, str(aim["id"]))["kept"])).size()
		var sworn: int = TownCharter.get_aims(city).size()
		return {"id": "first_promises", "icon": "scroll", "title": "Promises", "when": "judged at the year's end", "line": "%d sworn, %s so far" % [sworn, "all kept" if kept == sworn else "%d kept" % kept], "tone": SP.TONE_GOOD if kept == sworn else SP.TONE_CAUTION, "rank": 400, "more": [TownCharter.describe_standing(city)], "buttons": [open]}
	var left: int = EconomyBalance.CHARTER_WAIT_DAYS - city.construction.day
	return {"id": "first_promises", "icon": "scroll", "title": "Promises", "when": "before summer, %s" % in_days(left), "line": "Choose two or three to live by", "tone": SP.TONE_CAUTION, "rank": 10,
		"more": ["Choose two or three promises. Each year's end the families ask whether you lived by them.", "Say nothing by summer and they swear to what they hold dearest."], "buttons": [open]}

static func count_growers(city: City) -> int:
	return city.buildings.filter(func(building: Building) -> bool: return building.assigned_household_id >= 0 and BuildingTiers.get_base_type(building.type) in ["farm", "fisher", "hunter"]).size()

static func get_food(city: City) -> Dictionary:
	var stored: int = floori(city.get_food_days_stored())
	var short: bool = city.resources["food_shortage"] == true
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	var growers: int = count_growers(city)
	var line: String = "Families are going hungry" if short else "%s raising food yet" % "Nobody is" if growers == 0 else "%s raising food" % ("1 family is" if growers == 1 else "%d families are" % growers)
	var more: Array = ["Now: %d food in the town, %d eaten a day." % [int(city.resources["food"]), int(city.resources["food_consumption_rate"])]]
	if not is_inf(coverage):
		more.append("Provisional: the store and the work under way cover %d%% of what the next %d months will need. It changes as families take up work." % [floori(coverage * 100.0), FamilyInitiative.SURVIVAL_HORIZON_DAYS / Calendar.DAYS_PER_MONTH])
	more.append("The families choose their own work. You can ask for more food, and say which land may be farmed.")
	var buttons: Array = []
	if city.influence.priority != CommunityPriority.FOOD:
		buttons.append({"text": "Put food first", "action": {"action": "set_priority", "priority": CommunityPriority.FOOD}})
	else:
		more.append("The town puts food first.")
	if FocusedAppeal.is_active(city, "food"):
		more.append("You have asked for more food.")
	elif FocusedAppeal.get_askable(city).has("food"):
		buttons.append({"text": "Ask families for food", "action": {"action": "make_appeal", "good": "food"}})
	buttons.append({"text": "Open land", "action": {"action": "show_tab", "tab": "planning", "to": "Open land"}})
	return {"id": "first_food", "icon": "wheat", "title": "Food", "when": "none left" if stored <= 0 else "lasts %s" % count_days(stored), "line": line, "tone": SP.TONE_ALERT if short or stored < 15 else SP.TONE_CAUTION if stored < 60 or growers == 0 else SP.TONE_GOOD, "rank": 0 if short else stored, "more": more, "buttons": buttons, "columns": 2}

static func count_unhoused(city: City) -> int:
	return city.households.filter(func(household: Household) -> bool: return household.housing_status != Household.RESIDENCE_HOUSED).size()

static func get_homes(city: City) -> Dictionary:
	var out: int = count_unhoused(city)
	var empty: int = city.get_empty_house_building_ids().size()
	if out == 0:
		return {}
	return {"id": "first_homes", "icon": "house", "title": "Homes", "when": "before winter", "line": "%d of %d families housed" % [city.households.size() - out, city.households.size()], "tone": SP.TONE_CAUTION, "rank": 200,
		"more": ["%s no house of %s own, and %s empty." % ["%d families have" % out if out != 1 else "1 family has", "their" if out != 1 else "its", "no house stands" if empty == 0 else "1 house stands" if empty == 1 else "%d houses stand" % empty], "Families build their own homes on the land set aside for them, once they have timber. You choose that land.", "When the last family is housed, this camp becomes a hamlet."],
		"buttons": ([{"text": "Put homes first", "action": {"action": "set_priority", "priority": CommunityPriority.HOUSING}}] if city.influence.priority != CommunityPriority.HOUSING else []) + [{"text": "Land for homes", "action": {"action": "show_tab", "tab": "planning", "to": "Open land"}}], "columns": 2}

static func get_winter(city: City) -> Dictionary:
	var left: int = WINTER_FIRST_DAY - city.get_day_of_year()
	var ahead: Dictionary = SidebarOverviewPage.get_wood_ahead(city)
	var here: bool = city.get_season_index() == 3
	var part: float = float(ahead["part"])
	var more: Array = []
	if float(ahead["need"]) > 0.0:
		more.append("Now: %d wood, the families' own among it." % roundi(float(ahead["held"])))
		more.append("Provisional: hearths, tools and building will take about %d by winter's end, and %s." % [roundi(float(ahead["need"])), "nobody is cutting yet" if float(ahead["coming"]) <= 0.0 else "about %d is coming from those at work" % roundi(float(ahead["coming"]))])
	more.append("Little grows in winter, so its food is what was put by in autumn.")
	var line: String = "Mild: hearths need little" if is_inf(part) else "Wood on hand and coming: %d%% of the need" % mini(999, floori(part * 100.0))
	var buttons: Array = []
	if not is_inf(part) and part < 1.25 and not FocusedAppeal.is_active(city, "wood") and FocusedAppeal.get_askable(city).has("wood"):
		buttons.append({"text": "Ask families for wood", "action": {"action": "make_appeal", "good": "wood"}})
	return {"id": "first_winter", "icon": "snow", "title": "Winter", "when": "it is here" if here else in_days(left), "line": line, "tone": SP.TONE_GOOD if part >= 1.25 else SP.TONE_CAUTION if part >= 0.5 or left > 90 else SP.TONE_ALERT, "rank": 5 if here else left, "more": more, "buttons": buttons}

# The stores in rows: how much there is, what goes in a day, and how long it lasts.
static func get_stores(city: City) -> Dictionary:
	var trends: Dictionary = city.get_resource_trends()
	var items: Array = []
	for good: Array in [["food", "wheat", "Food"], ["wood", "logs", "Wood"], ["tools", "hammer", "Tools"]]:
		var held: int = int(city.resources.get(good[0], 0))
		var trend: float = float(trends.get(good[0], 0.0))
		var change: String = "steady" if absf(trend) < 0.05 else ("%+.1f a day" % trend).replace("-", "−")
		var lasts: String = "%s left" % count_days(floori(held / -trend)) if trend < -0.05 and held > 0 else "none" if held == 0 else ""
		if good[0] == "food":
			change = "%d eaten a day" % int(city.resources["food_consumption_rate"])
			lasts = "%s left" % count_days(floori(city.get_food_days_stored())) if held > 0 else "none"
		items.append({"icon": good[1], "label": good[2], "amount": TakenTown.format_people(held), "change": change, "lasts": lasts})
	return {"kind": "stores", "items": items}
