class_name SidebarOverviewPage
extends RefCounted

# The sidebar's default page (docs/TOWN_UI.md): the town's condition at a glance, what needs the
# player now, and what the community is doing. Every line reads the simulation; nothing here
# changes it. Exact figures sit in collapsed sections for whoever wants them.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

# How many recent decisions and events the activity section shows, and how far back it looks.
const RECENT_DAYS: int = 30
const RECENT_DECISIONS: int = 3
const ACTIVITY_PROJECTS: int = 3

static func build(context: Dictionary) -> Array:
	var blocks: Array = []
	DayRunner.run_all(get_parts(context, blocks))
	return blocks

# The page in parts, added to `blocks` (see get_attention_parts).
static func get_parts(context: Dictionary, blocks: Array) -> Array:
	var city: City = context["city"]
	return [add_the_year.bind(city, blocks), add_attention.bind(context, blocks), add_the_town.bind(city, blocks), add_homes_and_effort.bind(city, blocks), add_activity.bind(city, blocks), add_records.bind(city, blocks)]

static func add_the_year(city: City, blocks: Array) -> void:
	var scene: Dictionary = ScenePictures.get_stage_block(city.settlement, city.construction.day)
	if not scene.is_empty():
		blocks.append(scene)
	# What families answered to being asked comes first: the player has just pressed for it.
	var answers: Dictionary = Bargains.get_table_card(city)
	if not answers.is_empty():
		blocks.append(answers.merged({"tone": SP.TONE_CAUTION}))
	blocks.append(get_stage_card(city))
	var guide: Dictionary = FirstYearGuide.get_card(city)
	if not guide.is_empty():
		blocks.append(with_face(city, guide.merged({"tone": SP.TONE_GOOD})))
	else:
		# One voice at a time: what has just opened waits until the founder has said their piece.
		var opened: Dictionary = GrowingMenus.get_card(city)
		if not opened.is_empty():
			blocks.append(opened.merged({"tone": SP.TONE_GOOD}))
	blocks.append_array(SidebarFirstYear.get_blocks(city))
	var echoes: Dictionary = ChoiceEchoes.get_card(city)
	if not echoes.is_empty():
		blocks.append(SidebarDecisions.shape(echoes, "More"))
	var tale: Dictionary = YearTale.get_card(city)
	if not tale.is_empty():
		if not (tale["called"] as Dictionary).is_empty():
			blocks.append({"kind": "picture", "name": YearNames.get_scene(tale["called"])})
		blocks.append(SidebarDecisions.shape({"kind": "card", "title": tale["title"], "tag": "the year", "lines": tale["lines"], "buttons": tale["buttons"]}, "The rest of the year"))

static func add_attention(context: Dictionary, blocks: Array) -> void:
	var city: City = context["city"]
	# What the player can act on comes first; how the town stands, after it.
	var attention: Array[Dictionary] = context["attention"] if context.has("attention") else get_attention(city, context)
	attention = get_shown(city, attention)
	var listed: bool = SidebarFirstYear.is_shown(city)
	if listed:
		# The first year's own list has these already, with more said of each.
		attention = attention.filter(func(card: Dictionary) -> bool: return not (str(card["title"]) == TownCharter.ASK_TITLE or (str(card["title"]) == HOMES_TITLE and city.construction.families_without_plot == 0)))
	blocks.append({"kind": "heading", "text": "Needs attention", "note": "%d" % SidebarDecisions.count(attention) if SidebarDecisions.count(attention) > 0 else ""})
	if SidebarDecisions.count(attention) == 0:
		blocks.append({"kind": "text", "text": "Nothing else needs you right now." if listed else "Nothing needs you right now.", "tone": SP.TONE_GOOD})
	blocks.append_array(SidebarDecisions.get_blocks(attention))
	# What asks for nothing is told apart (docs/DECISION_CARDS.md, fix 3), with what standing rules did lately (TownPolicies;
	# a misfire offers its rule) and how the commissioned commons stand (TownCommissions).
	var told: Array = []
	for notice: Dictionary in TownPolicies.get_notices(city):
		var block: Dictionary = {"kind": "card", "title": str(notice["text"]), "tag": "rule"}
		if bool(notice["misfire"]):
			block["tone"] = SP.TONE_CAUTION
			block["buttons"] = [{"text": "Open this rule", "action": {"action": "show_policies", "kind": str(notice["kind"])}}]
		told.append(block)
	for notice: Dictionary in TownCommissions.get_notices(city):
		told.append({"kind": "card", "title": str(notice["title"]), "tag": "commission", "tone": SP.TONE_CAUTION if bool(notice["waiting"]) else SP.TONE_GOOD, "lines": notice["lines"], "buttons": notice["buttons"]})
	blocks.append_array(SidebarDecisions.get_news(attention, told))

const HOMES_TITLE: String = "Permanent housing needed"

# The matters as the page shows and counts them: those whose time has come, each ask in the player's own terms, and the
# plain asks joined into one.
static func get_shown(city: City, attention: Array[Dictionary]) -> Array[Dictionary]:
	var timely: Array[Dictionary] = []
	timely.assign(keep_timely(city, attention).map(func(card: Dictionary) -> Dictionary: return card.duplicate()))
	if TownCommissions.retires_placement(city):
		ask_instead_of_placing(city, timely)
	return SidebarDecisions.join_asks(timely)

# What a new player's town leaves out of Needs attention while its panel is still opening (GrowingMenus): ideas for a quiet
# day, wagons to send before there is a page to plan them on, promises before their time, and in the first weeks the food
# that the first year's list has already. Hunger, danger and families' own asks always show.
static func keep_timely(city: City, attention: Array[Dictionary]) -> Array[Dictionary]:
	if not GrowingMenus.is_on(city):
		return attention
	return attention.filter(func(card: Dictionary) -> bool:
		if str(card["title"]) == TownCharter.ASK_TITLE:
			return GrowingMenus.is_open(city, GrowingMenus.CHARTER)
		if card.get("part", "") == GrowingMenus.TRADE:
			return GrowingMenus.is_open(city, GrowingMenus.TRADE) or city.resources["food_shortage"] == true
		if card.get("part", "") == "food_ahead":
			return city.construction.day >= GrowingMenus.DAYS_FOOD_IS_LISTED
		return int(card["priority"]) >= SidebarDecisions.PRESSING or GrowingMenus.is_open(city, GrowingMenus.LIFE))

# The face of whichever family a card is from.
static func with_face(city: City, card: Dictionary) -> Dictionary:
	var household: Household = city.get_household_by_id(int(card.get("household", -1)))
	return card.merged({"face": FamilyFaces.get_town_face(city, household)}) if household != null else card

static func add_the_town(city: City, blocks: Array) -> void:
	blocks.append({"kind": "heading", "text": "Settlement"})
	blocks.append(SidebarFirstYear.get_stores(city))
	if GrowingMenus.is_open(city, GrowingMenus.FIGURES):
		var rows: Array = get_summary(city)
		# While the panel is still opening, only what is going badly: the rest is under Stores and figures.
		if not GrowingMenus.is_open(city, GrowingMenus.LIFE):
			rows = rows.filter(func(row: Dictionary) -> bool: return str(row.get("tone", "")) in [SP.TONE_ALERT, SP.TONE_CAUTION])
		# What the first year's list above already shows.
		if SidebarFirstYear.is_shown(city):
			rows = rows.filter(func(row: Dictionary) -> bool: return not str(row.get("label", "")) in ["Food", "Food ahead", "Wood ahead", "Shelter", "Homes"])
		blocks.append_array(rows)

static func add_homes_and_effort(city: City, blocks: Array) -> void:
	if not GrowingMenus.is_open(city, GrowingMenus.FIGURES):
		return
	if HomeLadder.is_on(city):
		blocks.append_array(get_homes(city))
	if HouseholdEffort.is_on(city) and GrowingMenus.is_open(city, GrowingMenus.LIFE) and not city.households.is_empty():
		blocks.append(get_effort_card(city))

static func add_activity(city: City, blocks: Array) -> void:
	blocks.append({"kind": "heading", "text": "Current activity"})
	blocks.append_array(get_activity(city))

static func add_records(city: City, blocks: Array) -> void:
	blocks.append({"kind": "gap", "size": 6.0})
	blocks.append_array(GrowingMenus.get_blocks(city))
	blocks.append({"kind": "expander", "id": "overview_figures", "title": "Stores and figures", "blocks": get_figures(city)})
	var chronicle: Array[String] = city.settlement.get_chronicle_lines()
	if not chronicle.is_empty():
		var lines: Array = []
		for line: String in chronicle:
			lines.append({"kind": "text", "text": line, "muted": true})
		blocks.append({"kind": "expander", "id": "overview_chronicle", "title": "Chronicle (%d)" % chronicle.size(), "blocks": lines})
	var charts: Array = TownRecord.get_blocks(city)
	if not charts.is_empty():
		blocks.append({"kind": "expander", "id": "overview_charts", "title": "How the town has fared", "blocks": charts})
	var years: Array = YearTale.get_past(city)
	if not years.is_empty():
		blocks.append({"kind": "expander", "id": "overview_years", "title": "Years past (%d)" % years.size(), "blocks": years})
	if TownCommissions.retires_placement(city):
		ask_instead_of_placing(city, blocks)

# Where the player places no building (C2c), a card's "Plan a farm" becomes asking the families for that
# work (FocusedAppeal): the same answer by the lever that is the player's. A button whose good is already
# asked for on the card, or that no family could take up here, goes.
static func ask_instead_of_placing(city: City, blocks: Array) -> void:
	for block: Dictionary in blocks:
		if block.has("blocks"):
			ask_instead_of_placing(city, block["blocks"])
		if not block.has("buttons"):
			continue
		var kept: Array = []
		var asked: Array[String] = []
		for button: Dictionary in block["buttons"]:
			var action: Dictionary = button.get("action", {})
			if str(action.get("action", "")) in ["make_appeal", "ask_more"]:
				asked.append(str(action["good"]))
		for button: Dictionary in block["buttons"]:
			var action: Dictionary = button.get("action", {})
			if str(action.get("action", "")) != "select_tool" or not TownCommissions.is_retired_tool(city, str(action["tool"])):
				kept.append(button)
				continue
			var good: String = FamilyInitiative.get_activity(str(action["tool"]))
			if good == "" or asked.has(good) or FocusedAppeal.is_active(city, good) or not FocusedAppeal.get_askable(city).has(good):
				continue
			asked.append(good)
			kept.append({"text": "Ask families for %s" % GoodsNeedBucketHelper.get_good_display_name(good).to_lower(), "action": {"action": "make_appeal", "good": good}})
		block["buttons"] = kept

# --- Homes ----------------------------------------------------------------------------------------

# What building answers each need, for its button.
const NEED_BUTTONS: Dictionary = {
	HomeLadder.HOUSED: {"text": "Mark a home plot (P)", "action": {"action": "select_tool", "tool": TownConstruction.PLOT}},
	HomeLadder.FED: {"text": "Plan a farm (2)", "action": {"action": "select_tool", "tool": Building.BUILDING_FARM}},
	HomeLadder.WARM: {"text": "Plan a woodcutter", "action": {"action": "select_tool", "tool": Building.BUILDING_WOODCUTTER}},
	HomeLadder.TOOLS: {"text": "Plan a toolmaker", "action": {"action": "select_tool", "tool": Building.BUILDING_TOOLMAKER}},
	HomeLadder.CLOTHING: {"text": "Plan a herder's fold", "action": {"action": "select_tool", "tool": Building.BUILDING_HERDER}},
	HomeLadder.GOODS: {"text": "Plan a carver", "action": {"action": "select_tool", "tool": Building.BUILDING_CARVER}},
}
const HOME_NEEDS_SHOWN: int = 4

# How families live (HomeLadder): homes on each rung, then what they lack, the homes about to slip
# first, each with what answers it.
static func get_homes(city: City) -> Array:
	var counts: Array[int] = HomeLadder.count_rungs(city)
	var parts: Array[String] = []
	for rung in range(HomeLadder.NAMES.size()):
		if counts[rung] > 0:
			parts.append("%d %s" % [counts[rung], HomeLadder.NAMES[rung].to_lower()])
	var blocks: Array = [{"kind": "heading", "text": "How families live", "note": ", ".join(parts)}]
	if HomeNeeds.is_on(city):
		var answers: Array = HomeNeeds.get_needs().map(func(need: String) -> String: return HomeNeeds.get_answer(need))
		blocks.append({"kind": "expander", "id": "home_needs", "title": "What homes have", "blocks": [{"kind": "card", "title": "Need by need", "lines": HomeNeeds.get_lines(city), "muted": answers}]})
	var needs: Array[Dictionary] = HomeLadder.get_needs(city)
	if needs.is_empty():
		blocks.append({"kind": "text", "text": "Every home has what it needs for now." if counts[HomeLadder.PROSPEROUS] < city.households.size() else "Every home is prosperous.", "tone": SP.TONE_GOOD})
		return blocks
	for entry: Dictionary in needs.slice(0, HOME_NEEDS_SHOWN):
		var homes: int = int(entry["homes"])
		var slipping: int = int(entry["slipping"])
		var muted: Array = []
		if slipping > 0:
			muted.append("%d home%s will slip back a rung without it." % [slipping, "" if slipping == 1 else "s"])
		blocks.append({"kind": "card", "title": get_need_title(entry["need"], homes), "tone": SP.TONE_CAUTION if slipping > 0 else SP.TONE_INFO, "lines": [entry["answer"]], "muted": muted, "buttons": [NEED_BUTTONS[entry["need"]]]})
	return blocks

static func get_need_title(need: String, homes: int) -> String:
	if need == HomeLadder.HOUSED:
		return "%d famil%s in a tent or a hut" % [homes, "y lives" if homes == 1 else "ies live"]
	return "%d home%s %s" % [homes, " lacks" if homes == 1 else "s lack", HomeLadder.NEED_NAMES[need]]

# How hard families work (HouseholdEffort): families at each stage, and a caution when most ease off.
static func get_effort_card(city: City) -> Dictionary:
	var counts: Array[int] = HouseholdEffort.count_stages(city)
	var parts: Array[String] = []
	for stage in range(HouseholdEffort.STAGE_NAMES.size()):
		if counts[stage] > 0:
			parts.append("%d %s" % [counts[stage], HouseholdEffort.STAGE_NAMES[stage].to_lower()])
	var easing: int = counts[HouseholdEffort.SATISFIED] + counts[HouseholdEffort.LAZY]
	var lines: Array = [", ".join(parts)]
	var muted: Array = ["Families work as hard as they need to: short of something, they work harder to make it or to trade for it; with what they need, they ease off. Their values, and the town's wisdom, decide how far."]
	var tone: String = SP.TONE_CAUTION if easing * 2 > city.households.size() else SP.TONE_INFO
	if easing > 0:
		lines.append("%d famil%s easing off: the town makes less than it could." % [easing, "y is" if easing == 1 else "ies are"])
	return {"kind": "card", "title": "How hard families work", "tone": tone, "lines": lines, "muted": muted, "action": {"action": "show_tab", "tab": "families"}}

# --- Stage ----------------------------------------------------------------------------------------

# What a hamlet must do to be a village (SettlementStage.get_village_conditions).
const HAMLET_STEPS: int = 4

static func get_stage_card(city: City) -> Dictionary:
	var settlement: SettlementStage = city.settlement
	var lines: Array = []
	var progress: Dictionary = {}
	match settlement.stage:
		SettlementStage.CAMP:
			var housed: int = 0
			for household: Household in city.households:
				housed += 1 if household.housing_status == Household.RESIDENCE_HOUSED else 0
			progress = {"done": housed, "of": city.households.size(), "text": "%d of %d housed; then a hamlet" % [housed, city.households.size()]}
		SettlementStage.HAMLET:
			var met: Dictionary = settlement.get_village_conditions()
			var needed: Array[String] = []
			if not met["winter"]:
				needed.append("a winter survived")
			if not met["households"]:
				needed.append("%d of %d households" % [city.households.size(), SettlementStage.VILLAGE_HOUSEHOLDS])
			if not met["new_family"]:
				needed.append("a family formed here")
			if not met["stable_season"]:
				needed.append("a season without hunger or departures")
			progress = {"done": HAMLET_STEPS - needed.size(), "of": HAMLET_STEPS, "text": "For a village: %s" % ", ".join(needed) if not needed.is_empty() else "Ready to become a village"}
		_:
			var next: int = settlement.stage + 1
			if next > SettlementStage.GREAT_CITY:
				lines.append("One of the great cities of the world.")
			else:
				lines.append("Next, a %s: %s people, and ground opened beyond the first." % [SettlementStage.NAMES[next].to_lower(), TakenTown.format_people(int(SettlementStage.SIZES[next]))])
	# In the first year the promises have a row of their own.
	var charter: String = TownCharter.describe_standing(city) if not SidebarFirstYear.is_shown(city) else ""
	if charter != "":
		lines.append(charter)
	return {"kind": "card", "title": settlement.get_title(), "tag": "%s families · %s people" % [TakenTown.format_people(TownQuarters.get_town_families(city)), TakenTown.format_people(TownQuarters.get_town_people(city))], "lines": lines, "progress": progress}

# --- Summary --------------------------------------------------------------------------------------

static func get_summary(city: City) -> Array:
	var pressure: Dictionary = city.get_pressure_summary()
	var resources: Dictionary = city.resources
	var blocks: Array = []

	var food: Dictionary = pressure["food"]
	var days: int = int(floor(float(food["values"]["days_stored"])))
	var trend: float = float(food["values"]["trend"])
	var food_value: String = "%d day%s in store, %s" % [days, "" if days == 1 else "s", "growing" if trend > 0.25 else "shrinking" if trend < -0.25 else "steady"]
	if days <= 0 and trend <= 0.25:
		food_value = "Less than a day in store"
	blocks.append({"kind": "status", "label": "Food", "value": "None in store" if int(resources["food"]) <= 0 else food_value, "tone": severity_tone(food["severity"]), "detail": "Families are going hungry" if food["severity"] == "danger" else "the common store's and the families' together"})
	if city.influence.enabled:
		blocks.append_array(get_forecast(city))

	var unsheltered: int = int(resources["unsheltered_population"])
	var temporary: int = int(resources["temporary_sheltered_population"])
	if unsheltered > 0:
		blocks.append({"kind": "status", "label": "Shelter", "value": "%d people without shelter" % unsheltered, "tone": SP.TONE_ALERT})
	elif temporary > 0:
		blocks.append({"kind": "status", "label": "Shelter", "value": "Temporary shelters in use", "tone": SP.TONE_CAUTION, "detail": "%d people in tents or huts" % temporary})
	else:
		var huts: int = city.households.filter(func(household: Household) -> bool: return city.is_household_in_rough_housing(household)).size()
		if huts > 0:
			blocks.append({"kind": "status", "label": "Homes", "value": "%d famil%s in a hut" % [huts, "y lives" if huts == 1 else "ies live"], "tone": SP.TONE_NEUTRAL, "detail": FamilyDevelopment.describe_huts(city)})
		else:
			blocks.append({"kind": "status", "label": "Homes", "value": "Every family has a house", "tone": SP.TONE_GOOD})

	blocks.append(get_work_status(city, pressure["labor"]))

	var tools: Dictionary = pressure["tools"]
	var tool_words: Dictionary = {"danger": "Upkeep at risk", "warning": "Running low", "positive": "Adequate"}
	blocks.append({"kind": "status", "label": "Tools", "value": "%s — %d stored" % [tool_words.get(tools["severity"], str(tools["status"])), int(resources["tools"])], "tone": severity_tone(tools["severity"])})

	var upkeep: Dictionary = pressure["maintenance"]
	var upkeep_values: Dictionary = upkeep["values"]
	if upkeep["severity"] == "danger":
		blocks.append({"kind": "status", "label": "Upkeep", "value": "%d workplaces below half" % int(upkeep_values["critical"]), "tone": SP.TONE_ALERT})
	elif upkeep["severity"] == "warning":
		var parts: Array[String] = []
		if int(upkeep_values["worn"]) > 0:
			parts.append("%d worn" % int(upkeep_values["worn"]))
		if int(upkeep_values["disabled"]) > 0:
			parts.append("%d without upkeep" % int(upkeep_values["disabled"]))
		blocks.append({"kind": "status", "label": "Upkeep", "value": ", ".join(parts), "tone": SP.TONE_CAUTION})
	else:
		blocks.append({"kind": "status", "label": "Upkeep", "value": "All workplaces kept up", "tone": SP.TONE_GOOD})

	# Goods the families want beyond food: only those the town tracks, and only when wanted.
	var needs: Dictionary = city.get_need_pressure_summary()
	for bucket: String in [GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS, GoodsNeedBucketHelper.BUCKET_CLOTHING]:
		var need: Dictionary = needs.get(bucket, {})
		if not bool(need.get("active", false)) or int(need.get("demand", 0)) <= 0:
			continue
		var status: String = str(need.get("status", ""))
		var tone: String = SP.TONE_GOOD if status == "met" else SP.TONE_CAUTION
		var value: String = "Enough" if status == "met" else ("Short" if status == "low" else "None to be had")
		blocks.append({"kind": "status", "label": str(need.get("display_name", bucket)).replace("Household Goods", "House goods"), "value": value, "tone": tone, "detail": ("%d more in store; %d in use or wanted" if status == "met" else "%d in store, %d wanted") % [int(need.get("available", 0)), int(need.get("demand", 0))]})

	# Arms in the town, families' own among them (TownArms).
	if ProductLines.is_on(city) and (TownArms.get_defenders(city) > 0 or not TownArms.get_held(city).is_empty()):
		var arms: Dictionary = TownArms.get_held(city)
		blocks.append({"kind": "status", "label": "Arms", "value": "None" if arms.is_empty() else TownArms.list(arms), "tone": SP.TONE_CAUTION if arms.is_empty() else SP.TONE_NEUTRAL})

	var construction: TownConstruction = city.construction
	if construction.projects.is_empty():
		blocks.append({"kind": "status", "label": "Building", "value": "No projects underway", "tone": SP.TONE_NEUTRAL})
	else:
		blocks.append({"kind": "status", "label": "Building", "value": "%d site%s, %d famil%s at work today" % [construction.projects.size(), "" if construction.projects.size() == 1 else "s", construction.builders_today.size(), "y" if construction.builders_today.size() == 1 else "ies"], "tone": SP.TONE_INFO})
	blocks.append_array(GoodName.get_blocks(city))
	blocks.append({"kind": "status", "label": "Newcomers", "value": HouseholdMigration.get_arrival_blocker_text(HouseholdMigration.get_arrival_blocker(city)), "tone": SP.TONE_NEUTRAL})
	return blocks

# The season ahead (docs/PLAYER_AUTHORITY_INVESTIGATION.md: the player's edge is foresight): food in
# store, in larders and coming from the town's work over the next months, and wood to the end of the
# next winter, each against what the town will use. The same figures families weigh.
static func get_forecast(city: City) -> Array:
	var blocks: Array = []
	var months: int = FamilyInitiative.SURVIVAL_HORIZON_DAYS / Calendar.DAYS_PER_MONTH
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	if not is_inf(coverage):
		var tone: String = SP.TONE_ALERT if coverage < 1.0 else SP.TONE_CAUTION if coverage < 1.25 else SP.TONE_GOOD
		blocks.append({"kind": "status", "label": "Food ahead", "value": "%d%% of the next %d months' need" % [floori(coverage * 100.0), months], "tone": tone, "detail": "in store and coming, against what the town will eat"})
	var ahead: Dictionary = get_wood_ahead(city)
	if float(ahead["need"]) > 0.0:
		var wood: float = ahead["part"]
		var tone: String = SP.TONE_ALERT if wood < 1.0 else SP.TONE_CAUTION if wood < 1.25 else SP.TONE_GOOD
		blocks.append({"kind": "status", "label": "Wood ahead", "value": "%d%% of the need to winter's end" % floori(wood * 100.0), "tone": tone, "detail": describe_wood_need(ahead)})
	return blocks

# The town's wood to the end of this winter, or before one, of the next: {"held", "coming", "need", "part"} and what the
# need is for, the families' own counted, since it is their hearths that burn the most of it. Families begin to look to the
# following winter as soon as one begins (FamilyInitiative.get_wood_need); shown, that made the need leap on its first day.
static func get_wood_ahead(city: City) -> Dictionary:
	var days: int = Calendar.DAYS_PER_YEAR - (city.get_day_of_year() - 1)
	var held: float = float(int(city.resources["wood"]))
	var coming: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD) * days
	var hearths: float = TownFuel.get_need_over(city, days)
	var building: float = float(int(city.construction.get_committed_materials().get("wood", 0)))
	var need: float = FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_WOOD, days) + building
	return {"held": held, "coming": coming, "need": need, "hearths": hearths, "building": building, "work": maxf(0.0, need - hearths - building), "here": city.get_season_index() == 3, "part": INF if need <= 0.0 else (held + coming) / need}

# What the wood is for, so that a need that grows shows why: "To this winter's end: about 2,100 for hearths, 400 for
# building under way and 330 for workshops."
static func describe_wood_need(ahead: Dictionary) -> String:
	var parts: Array[String] = []
	for part: Array in [["hearths", "hearths"], ["building", "building under way"], ["work", "workshops"]]:
		if roundi(float(ahead[part[0]])) > 0:
			parts.append("%d for %s" % [roundi(float(ahead[part[0]])), part[1]])
	var what: String = parts[0] if parts.size() == 1 else ", ".join(parts.slice(0, -1)) + " and " + parts[-1] if parts.size() > 1 else "none"
	return "Needed to %s winter's end: about %s." % ["this" if bool(ahead["here"]) else "next", what]

static func get_work_status(city: City, labor: Dictionary) -> Dictionary:
	var values: Dictionary = labor["values"]
	var building: int = mini(int(values["idle"]), city.construction.builders_today.size())
	var idle: int = int(values["idle"]) - building
	var status: String = str(labor["status"])
	if TownQuarters.get_people(city) > 0 and status in ["Labor Shortage", "Overextended"]:
		return {"kind": "status", "label": "Work", "value": "%d old-town families at work" % int(values["assigned"]), "tone": SP.TONE_NEUTRAL, "detail": "%d old workshops stand empty" % int(values["unassigned_jobs"])}
	match status:
		"Labor Shortage", "Overextended":
			return {"kind": "status", "label": "Work", "value": "%d workplaces stand empty" % int(values["unassigned_jobs"]), "tone": severity_tone(labor["severity"])}
		"Idle Labor":
			return {"kind": "status", "label": "Work", "value": "%d families without work" % idle, "tone": SP.TONE_NEUTRAL, "detail": "%d building" % building if building > 0 else ""}
	var detail: String = "%d building" % building if building > 0 else ""
	return {"kind": "status", "label": "Work", "value": "%d of %d families at work" % [int(values["assigned"]), int(values["capacity"])], "tone": SP.TONE_GOOD, "detail": detail}

static func severity_tone(severity: String) -> String:
	match severity:
		"danger":
			return SP.TONE_ALERT
		"warning":
			return SP.TONE_CAUTION
		"positive":
			return SP.TONE_GOOD
	return SP.TONE_GOOD

# --- Needs attention ------------------------------------------------------------------------------

# Problems and chances the player can act on, most pressing first. Each comes from the town's own
# state; suggestions name only tools and appeals the game has.
static func get_attention(city: City, _context: Dictionary = {}) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	DayRunner.run_all(get_attention_parts(city, cards))
	return cards

# The same in parts (DayRunner), added to `cards`: the panel asks for a few a frame while the clock runs.
static func get_attention_parts(city: City, cards: Array[Dictionary]) -> Array:
	var pressure: Dictionary = city.get_pressure_summary()
	var parts: Array = []
	parts.append(add_dangers.bind(city, cards))
	parts.append(add_warnings.bind(city, cards))
	parts.append(add_leavers.bind(city, cards))
	parts.append(add_notices.bind(city, cards))
	for cards_from: Callable in [TownCharter.get_cards, TownLaws.get_cards, CommonCall.get_cards, WagonTrain.get_cards, CommonWoods.get_cards, LandWays.get_cards, LandCompanies.get_cards, TownMonuments.get_cards, TownWeather.get_cards, TownShocks.get_cards, Perils.get_cards, TownMood.get_cards, TownTenure.get_cards, Inheritance.get_cards, FamilyDebts.get_cards, GreatFamilies.get_cards]:
		parts.append(add_calls.bind(city, cards, cards_from))
	parts.append(add_homes_wanted.bind(city, cards))
	parts.append(add_food_ahead.bind(city, cards, pressure))
	parts.append(add_tools_short.bind(city, cards, pressure))
	parts.append(add_fuel_short.bind(city, cards))
	parts.append(add_empty_workplaces.bind(city, cards, pressure))
	parts.append(add_land_failing.bind(city, cards, pressure))
	parts.append(cards.sort_custom.bind(func(a: Dictionary, b: Dictionary) -> bool: return int(a["priority"]) > int(b["priority"])))
	return parts

const HUNGRY_TITLE: String = "Families are going hungry"

static func add_dangers(city: City, cards: Array[Dictionary]) -> void:
	var resources: Dictionary = city.resources
	var families_lead: bool = city.influence.enabled
	var holders: Dictionary = get_food_holders_card(city) if resources["food_shortage"] == true and TownCompact.is_set(city) else {}
	var kept: Dictionary = KeptFoodCard.get_card(city)
	if not kept.is_empty():
		cards.append(kept)
	elif not holders.is_empty():
		cards.append(holders)
	elif resources["food_shortage"] == true:
		var lines: Array = ["Families are going hungry. Hardship builds and newcomers stay away."]
		var buttons: Array = [FARM_BUTTON]
		if families_lead:
			lines.append_array(get_food_causes(city))
			buttons = get_food_responses(city, lines)
		cards.append(make_card(100, SP.TONE_ALERT, "Food has run out" if int(resources["food"]) <= 0 or not WholeWorld.is_on(city) else HUNGRY_TITLE, lines, buttons))

	if city.defense.is_band_coming():
		var days: int = maxi(0, city.defense.raid_day - city.construction.day)
		var lines: Array = ["A band of %d is on the road, here in %d day%s. The town's guard is %d." % [city.defense.raid_strength, days, "" if days == 1 else "s", city.defense.get_guard()]]
		var carried: Dictionary = TownArms.get_carried_now(city) if ProductLines.is_on(city) else {}
		if not carried.is_empty():
			lines.append("Those on guard carry %s." % TownArms.list(carried))
		var buttons: Array = []
		if city.defense.called_household_ids.is_empty():
			buttons.append({"text": "Call the militia (M)", "action": {"action": "call_militia"}})
			lines.append("Calling the militia takes %d families from their work until the band is dealt with." % city.defense.get_militia_size())
		else:
			lines.append("The militia is called: %d families have left their work." % city.defense.called_household_ids.size())
		if TownBattle.is_on(city):
			lines.append("Those on guard will fight: some may be wounded or killed. With no one on guard, no one is hurt and %s." % ("the town is lost" if TownFront.is_besieged(city) else "the band takes what it can carry"))
			lines.append(str(EconomyBalance.BATTLE_BANDS[city.defense.get_kind()]["says"]))
			var called: Array[int] = city.defense.called_household_ids
			lines.append("%s, the town %s." % ["If the militia is called" if called.is_empty() else "As it stands", TownBattle.describe_forecast(TownBattle.get_forecast(city, city.defense.choose_militia() if called.is_empty() else called))])
			var tribute: Dictionary = city.defense.get_tribute()
			if tribute.is_empty():
				lines.append("The community has too little food or coin of its own to pay them to go.")
			else:
				buttons.append({"text": "Pay them to go: %d %s" % [int(tribute["amount"]), tribute["good"]], "action": {"action": "train", "buy_off": true}})
				lines.append("Paid, they go and no one is hurt. Other bands will hear of it for a year, and proud families will be ashamed.")
		RealmGuard.add_help(city, lines, buttons)
		var besieged: bool = TownFront.is_besieged(city)
		if besieged:
			lines[0] = "%d soldiers of %s will be here in %d day%s." % [city.defense.raid_strength, TownFront.get_siege(city)["name"], days, "" if days == 1 else "s"]
			lines.append_array(TownFront.get_siege_lines(city))
			if not bool(TownFront.get_siege(city)["rising"]):
				buttons.append({"text": "Open the gates", "action": {"action": "train", "front": "surrender"}})
		cards.append(make_card(95, SP.TONE_ALERT, "An army marches on the town" if besieged else "Bandits on the road", lines, buttons))

static func add_warnings(city: City, cards: Array[Dictionary]) -> void:
	for word: Dictionary in TownFront.get_cards(city) + LostWar.get_cards(city) + TownFood.get_cards(city) + TakenTown.get_cards(city) + TradeWake.get_cards(city) + RealmTelling.get_cards(city) + TownCredit.get_warnings(city) + TownMasters.get_warnings(city) + Realm.get_warnings(city) + RealmGuard.get_warnings(city) + ForeignAffairs.get_warnings(city) + TownSteward.get_warnings(city) + GoodName.get_warnings(city):
		cards.append(make_card(int(word["priority"]), SP.TONE_ALERT if int(word["priority"]) > 90 else SP.TONE_CAUTION, word["title"], word["lines"], word["buttons"]))
	var summons: Dictionary = NationArms.get_summons(city)
	if not summons.is_empty():
		cards.append(make_card(92, SP.TONE_ALERT, "The crown calls for fighters", summons["lines"], summons["buttons"]))
	var camp: Dictionary = TownMarch.get_card(city)
	if not camp.is_empty():
		cards.append(make_card(55, SP.TONE_CAUTION, "The raiders' camp", camp["lines"], camp["buttons"]))
	if not city.defense.battle_reports.is_empty():
		var report: Dictionary = city.defense.battle_reports.back()
		if city.construction.day - int(report["day"]) <= EconomyBalance.BATTLE_CARD_DAYS:
			cards.append(make_card(60, SP.TONE_GOOD if bool(report["won"]) else SP.TONE_CAUTION, TownBattle.get_title(report), TownBattle.get_lines(report), []))

static func add_leavers(city: City, cards: Array[Dictionary]) -> void:
	var resources: Dictionary = city.resources
	var leaving: int = int(resources.get("households_considering_departure", 0))
	if Partings.is_on(city):
		for parting: Dictionary in Partings.get_cards(city):
			cards.append(make_card(int(parting["priority"]), SP.TONE_ALERT, parting["title"], parting["lines"], parting["buttons"]))
	elif leaving > 0:
		cards.append(make_card(90, SP.TONE_ALERT, "%d famil%s thinking of leaving" % [leaving, "y is" if leaving == 1 else "ies are"], ["Their hardship is close to what they will endure. Food, a home, and less crowding ease it."], [{"text": "See families", "action": {"action": "show_tab", "tab": "families"}}]))

	if city.trade.is_trader_here():
		cards.append(get_trader_card(city))
	# A change of policy the nation has announced (NationPolicy).
	if not (city.nation.get("coming", {}) as Dictionary).is_empty():
		var coming: Dictionary = SidebarTradeCards.get_coming_card(city)
		coming["priority"] = 82
		coming["buttons"] = [{"text": "See trade", "action": {"action": "show_tab", "tab": "trade"}}]
		cards.append(coming)
	# Offers from the nation's other towns (NationTrade).
	if NationTrade.is_on(city):
		for offer: Dictionary in city.nation["offers"]:
			var offered: Dictionary = SidebarTradeCards.get_offer_card(city, offer)
			offered["priority"] = 78
			cards.append(offered)

	# The family market (FamilyMarket, M3): what the last market day said about what is short.
	var market: Dictionary = get_market_card(city)
	if not market.is_empty():
		cards.append(market)

	# The quarrels over ground that who plans the town brings (GroundQuarrels).
	for quarrel: Dictionary in GroundQuarrels.get_cards(city) + WhoPlans.get_cards(city):
		cards.append(with_face(city, make_card(89 if not (quarrel["buttons"] as Array).is_empty() else 40, SP.TONE_CAUTION if not (quarrel["buttons"] as Array).is_empty() else SP.TONE_INFO, quarrel["title"], quarrel["lines"], quarrel["buttons"]).merged({"household": int(quarrel.get("household", -1)), "muted": quarrel.get("muted", [])})))

	# What families want for work the player asked for, and what was promised them (Bargains).
	for bargain: Dictionary in Bargains.get_cards(city):
		cards.append(with_face(city, make_card(91 if bargain.get("pressing", false) else 45, SP.TONE_CAUTION, bargain["title"], bargain["lines"], bargain["buttons"]).merged({"household": int(bargain.get("household", -1)), "muted": bargain.get("muted", [])})))

	# Families' petitions and the season's council (TownPetitions), where families lead.
	for petition: Dictionary in TownPetitions.get_cards(city):
		var is_council: bool = (petition["buttons"] as Array).any(func(b: Dictionary) -> bool: return str((b["action"] as Dictionary).get("action", "")) == "council_done")
		cards.append(with_face(city, make_card(80 if is_council else 88, SP.TONE_INFO if is_council else SP.TONE_CAUTION, str(petition["title"]), petition["lines"], petition["buttons"]).merged({"household": int(petition.get("household", -1)), "muted": petition.get("muted", []), "tag": petition.get("tag", "")})))

static func add_notices(city: City, cards: Array[Dictionary]) -> void:
	# The common store lacks what families hold (CommonCall), or has too much of one thing (WagonTrain);
	# or its woods are going, or their rule is broken (CommonWoods).
	for notice: Dictionary in TownQuarters.get_notices(city) + GreatWorks.get_notices(city) + RealmTies.get_notices(city):
		cards.append(make_card(int(notice["priority"]), SP.TONE_ALERT if notice.get("alert", false) else SP.TONE_INFO, notice["title"], notice["lines"], notice["buttons"]))
	for notice: Dictionary in DaughterTown.get_notices(city):
		cards.append(make_card(62, SP.TONE_INFO, notice["title"], notice["lines"], notice["buttons"]))

static func add_calls(city: City, cards: Array[Dictionary], cards_from: Callable) -> void:
	for call: Dictionary in cards_from.call(city):
		var alert: bool = call.get("alert", false)
		cards.append(make_card(90 if alert else 60, SP.TONE_ALERT if alert else SP.TONE_INFO, str(call["title"]), call["lines"], call["buttons"]).merged({"part": GrowingMenus.TRADE if cards_from == WagonTrain.get_cards else ""}))

static func add_homes_wanted(city: City, cards: Array[Dictionary]) -> void:
	var resources: Dictionary = city.resources
	var families_lead: bool = city.influence.enabled
	var unsheltered: int = int(resources["unsheltered_population"])
	var temporary: int = int(resources["temporary_sheltered_population"])
	var want_plot: int = city.construction.families_without_plot
	if unsheltered > 0 or temporary > 0:
		var homes_building: int = 0
		for project: ConstructionProject in city.construction.projects:
			homes_building += 1 if project.is_home() else 0
		var lines: Array = ["%d people have no shelter at all." % unsheltered if unsheltered > 0 else "Families are still living in temporary shelters."]
		var buttons: Array = []
		if want_plot > 0 and families_lead:
			lines.append(get_home_site_obstacle(city))
			buttons.append(LAND_BUTTON)
		elif want_plot > 0:
			lines.append("Suggested: designate residential land. %d famil%s waiting for a home plot." % [want_plot, "y is" if want_plot == 1 else "ies are"])
			buttons.append({"text": "Designate home plots (P)", "action": {"action": "select_tool", "tool": TownConstruction.PLOT}})
		elif homes_building > 0:
			lines.append("%d home%s being built." % [homes_building, " is" if homes_building == 1 else "s are"])
		elif families_lead and HomeSites.count_room(city) > 0:
			lines.append("Each family builds its own, on a place you stake for a home; one with none to suit it asks you where." if WhoPlans.is_planned(city) else "Families choose their own sites on the land set aside for homes, and build when they can.")
		elif families_lead:
			lines.append("Suggested: set aside residential land; families choose their own sites on it.")
			buttons.append(LAND_BUTTON)
		else:
			lines.append("Suggested: set aside home plots, or plan houses.")
			buttons.append({"text": "Designate home plots (P)", "action": {"action": "select_tool", "tool": TownConstruction.PLOT}})
		cards.append(make_card(85 if unsheltered > 0 else 60, SP.TONE_ALERT if unsheltered > 0 else SP.TONE_CAUTION, HOMES_TITLE, lines, buttons))
	elif want_plot > 0 and families_lead:
		cards.append(make_card(55, SP.TONE_CAUTION, "Families cannot find a home site", [get_home_site_obstacle(city)], [LAND_BUTTON]))
	# Grown children ready to start families of their own, and no empty home for them (City: a new
	# family forms only into an empty house). Until now this stopped a town's growth silently
	# (Player Agency A, 2026-11-08). Homes stand only on land set aside for them.
	var waiting: int = get_families_waiting_for_a_home(city)
	if waiting > 0 and families_lead and unsheltered == 0:
		var room: int = HomeSites.count_room(city)
		var lines: Array = ["%d grown %s ready to start a family, but no home stands empty for %s." % [waiting, "child is" if waiting == 1 else "children are", "it" if waiting == 1 else "them"]]
		lines.append("Stake a home for them, or their parents will ask you where." if WhoPlans.is_planned(city) else "Families build new homes only on land set aside for them, and %s." % ("there is room for %d more there" % room if room > 0 else "that land is full"))
		cards.append(make_card(52, SP.TONE_CAUTION, "Young families have no home to start in", lines, [LAND_BUTTON] if room < 3 else []))
	elif want_plot > 0 and not families_lead:
		cards.append(make_card(55, SP.TONE_CAUTION, "Families want home plots", ["%d famil%s ready to build a home but no plot is free." % [want_plot, "y is" if want_plot == 1 else "ies are"]], [{"text": "Designate home plots (P)", "action": {"action": "select_tool", "tool": TownConstruction.PLOT}}]))

static func add_food_ahead(city: City, cards: Array[Dictionary], pressure: Dictionary) -> void:
	var resources: Dictionary = city.resources
	var families_lead: bool = city.influence.enabled
	var food: Dictionary = pressure["food"]
	if resources["food_shortage"] != true:
		if families_lead:
			var card: Dictionary = get_food_outlook_card(city)
			if not card.is_empty():
				cards.append(card.merged({"part": "food_ahead"}))
		elif food["severity"] == "warning":
			cards.append(make_card(70, SP.TONE_CAUTION, "Food stores are falling", ["%d days of food left at today's rate." % int(floor(float(food["values"]["days_stored"])))], [FARM_BUTTON]))

static func add_tools_short(city: City, cards: Array[Dictionary], pressure: Dictionary) -> void:
	var resources: Dictionary = city.resources
	var families_lead: bool = city.influence.enabled
	var tools: Dictionary = pressure["tools"]
	# TOOLW: with `tools_outlook` the warning level is the outlook's card (below), which reads the balance and
	# the months the store lasts; the danger card stays as it is.
	var outlook_card: bool = ToolOutlook.is_on(city)
	if tools["severity"] == "danger" or (tools["severity"] == "warning" and not outlook_card):
		var danger: bool = tools["severity"] == "danger"
		var lines: Array = ["%d tools stored; workplaces use them for upkeep." % int(resources["tools"])]
		var buttons: Array = [TOOL_MENDER_BUTTON]
		if families_lead:
			buttons = get_tool_responses(city, lines)
		cards.append(make_card(75 if danger else 50, SP.TONE_ALERT if danger else SP.TONE_CAUTION, "Tools are running out" if danger else "Tools are low", lines, buttons))
	elif outlook_card:
		var outlook: Dictionary = ToolOutlook.read_cached(city)
		if ToolOutlook.shows_card(city, outlook):
			var lines: Array = ToolOutlook.get_lines(outlook)
			var buttons: Array = get_tool_responses(city, lines, true) if families_lead else [TOOL_MENDER_BUTTON]
			cards.append(make_card(50, SP.TONE_CAUTION, "Tools will run short", lines, buttons))

static func add_fuel_short(city: City, cards: Array[Dictionary]) -> void:
	# The iron line (C3b, under "c3_iron_line"): a stage that held up the next.
	var iron_line: Dictionary = get_iron_line_card(city)
	if not iron_line.is_empty():
		cards.append(iron_line)

	var fuel: Dictionary = get_fuel_card(city)
	if not fuel.is_empty():
		cards.append(fuel)
	cards.append_array(SidebarWinterStores.get_notice_cards(city))

static func add_empty_workplaces(city: City, cards: Array[Dictionary], pressure: Dictionary) -> void:
	var families_lead: bool = city.influence.enabled
	var upkeep: Dictionary = pressure["maintenance"]
	if upkeep["severity"] == "danger":
		cards.append(make_card(65, SP.TONE_ALERT, "Workplaces are wearing down", ["%d workplaces are below half their upkeep and lose output." % int(upkeep["values"]["critical"]), "Select a workplace to see its upkeep."], []))

	var labor: Dictionary = pressure["labor"]
	if (labor["severity"] == "danger" or labor["severity"] == "warning") and TownQuarters.get_people(city) == 0:
		var unstaffed: int = int(labor["values"]["unassigned_jobs"])
		var lines: Array = ["%d workplace%s no family to work %s." % [unstaffed, " has" if unstaffed == 1 else "s have", "it" if unstaffed == 1 else "them"], "Select one to see who could take it."]
		var buttons: Array = []
		if families_lead:
			var goods: Array[String] = []
			for building: Building in city.buildings:
				var good: String = FamilyInitiative.get_activity(building.type)
				if building.assigned_household_id < 0 and good != "" and not goods.has(good) and FocusedAppeal.get_askable(city).has(good):
					goods.append(good)
			for good: String in goods:
				if FocusedAppeal.get_remaining(city, good) < FocusedAppeal.MAX_WANTED:
					buttons.append(get_ask_button(city, good))
			if not buttons.is_empty():
				lines.append("Families take up empty work when it suits them; the gathering can ask for it.")
		cards.append(make_card(45, SP.TONE_CAUTION, "Workplaces stand empty", lines, buttons))

	if city.social.enabled:
		var open: int = city.social.disputes.filter(func(d: Dictionary) -> bool: return not bool(d["settled"])).size()
		if open > 0 and city.social.dispute_pressure >= 2 and not GuidingWisdom.is_active(city, GuidingWisdom.RESPECT):
			var choosable: bool = GuidingWisdom.can_choose(city, GuidingWisdom.RESPECT)
			cards.append(make_card(35, SP.TONE_CAUTION, "Quarrels over land", ["%d disputes are unsettled, and families are looking for agreed rules." % open], [{"text": "Wisdom: Respect What Others Build", "action": {"action": "show_tab", "tab": "community"}}] if choosable else []))

static func add_land_failing(city: City, cards: Array[Dictionary], pressure: Dictionary) -> void:
	var families_lead: bool = city.influence.enabled
	var needs: Dictionary = city.get_need_pressure_summary()
	var clothing: Dictionary = needs.get(GoodsNeedBucketHelper.BUCKET_CLOTHING, {})
	if bool(clothing.get("active", false)) and str(clothing.get("status", "")) == "unmet" and not has_working(city, Building.BUILDING_HERDER):
		cards.append(make_card(25, SP.TONE_INFO, "No clothing to be had", ["A herder's fold gives wool for clothing."], [{"text": "Plan a herder's fold (H)", "action": {"action": "select_tool", "tool": Building.BUILDING_HERDER}}]))

	if families_lead:
		cards.append_array(get_no_land_cards(city))
		cards.append_array(get_failing_livelihood_cards(city))
		cards.append_array(get_hunting_ground_cards(city))

# "The iron line is short of <stage>" (C3b; IronLine's line note): shown while a stage held up the
# next on IRON_LINE_WAIT_DAYS of this month or last, one line a stage naming who works it, with the
# open work petition for the line (back it from here) and the woods marks its charcoal fells. {} off.
static func get_iron_line_card(city: City) -> Dictionary:
	var short: Array[String] = IronLine.get_short_stages(city)
	if short.is_empty():
		return {}
	var lines: Array = IronLine.get_card_lines(city)
	var buttons: Array = []
	for record: Dictionary in city.petitions:
		if str(record["kind"]) == TownPetitions.WORK and IronLine.is_line_good(str(record.get("activity", ""))):
			buttons.append({"text": "Back %s in %s" % [city.get_household_label(int(record["household"])), TownPetitions.WORK_NAMES[str(record["activity"])]], "action": {"action": "petition", "id": int(record["id"]), "answer": TownPetitions.BACK}})
			break
	if buttons.is_empty() and city.influence.enabled:
		lines.append("A family may take the short stage up if the town backs it; the council brings such petitions.")
	buttons.append({"text": "Mark woods to fell for charcoal (C)", "action": {"action": "select_tool", "tool": TownWoodland.CLEAR}})
	return make_card(49, SP.TONE_CAUTION, "Too little %s to keep the forges in iron" % IronLine.STAGE_NAMES[short[0]], lines, buttons)

# Families who chose work in the last two months and could find no free land for it, and still do not
# have it (Household.blocked_work_type): what they want, why the land fails them, and the land tools
# that make such land.
const NO_LAND_DAYS: int = 60
const NO_LAND_REASONS: Dictionary = {
	"farm": "A field needs fertile land, and the fertile land within reach of their homes is taken.",
	"fisher": "A weir needs a bank with water beside it, and the banks within reach are taken.",
	"hunter": "A snare line needs woods close by, and none are free within reach.",
	"herder": "A pen needs open ground, and none is free within reach.",
}
const NO_LAND_TOOLS: Dictionary = {
	"farm": [{"text": "Till land into farmland (F)", "action": {"action": "select_tool", "tool": TownFarmland.TILL}}, {"text": "Clear woods (C)", "action": {"action": "select_tool", "tool": TownWoodland.CLEAR}}],
	"herder": [{"text": "Clear woods (C)", "action": {"action": "select_tool", "tool": TownWoodland.CLEAR}}],
}

static func get_no_land_cards(city: City) -> Array[Dictionary]:
	var wanting: Dictionary = {}
	for household: Household in city.households:
		if household.blocked_work_type == "" or city.construction.day - household.blocked_work_day > NO_LAND_DAYS:
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and BuildingTiers.get_base_type(holding.type) == BuildingTiers.get_base_type(household.blocked_work_type):
			continue
		var list: Array = wanting.get(household.blocked_work_type, [])
		list.append(household)
		wanting[household.blocked_work_type] = list
	var cards: Array[Dictionary] = []
	for building_type: String in wanting.keys():
		var families: Array = wanting[building_type]
		var base: String = BuildingTiers.get_base_type(building_type)
		var hungry: int = families.filter(func(h: Household) -> bool: return h.short_days_this_month > 0).size()
		var lines: Array = ["%d famil%s want to take up %s, but find no free land for it near their homes." % [families.size(), "y" if families.size() == 1 else "ies", FamilyInitiative.describe_type(building_type)]]
		lines.append(str(NO_LAND_REASONS.get(base, "The land it needs is taken within reach of their homes.")))
		if hungry > 0:
			lines.append("%d of them %s going hungry." % [hungry, "is" if hungry == 1 else "are"])
		cards.append(make_card(72 if hungry > 0 else 48, SP.TONE_ALERT if hungry > 0 else SP.TONE_CAUTION, "Families find no land for their work", lines, NO_LAND_TOOLS.get(base, [])))
	return cards

# Work that lives off the land whose yield has fallen to two thirds of the best it gave, or less:
# its water, woods or pasture are going (TownLand), with what is taking them.
const FAILING_SHARE: float = 0.67
const FAILING_MIN_PEAK: float = 0.5

static func get_failing_livelihood_cards(city: City) -> Array[Dictionary]:
	var failing: Dictionary = {}
	for building: Building in city.buildings:
		var kind: String = TownLand.get_reach_kind(building.type)
		# Woods have their own, earlier card (get_hunting_ground_cards).
		if kind == "woods":
			continue
		if kind == "" or building.assigned_household_id < 0 or building.peak_land_yield < FAILING_MIN_PEAK:
			continue
		# What its own land would give: felling woods the player marked farther off is a choice, not the trees giving out.
		var now: float = city.land.get_reach_factor(building) if kind != TownLand.TIMBER else city.land.get_land_factor_at(building.type, building.tile, building.size) * city.land.get_stock(TownLand.TIMBER)
		if now <= building.peak_land_yield * FAILING_SHARE:
			var row: Array = failing.get(kind, [0, 0.0, 0.0, 0])
			row[0] = int(row[0]) + 1
			row[1] = float(row[1]) + now
			row[2] = float(row[2]) + building.peak_land_yield
			var family: Household = city.get_household_by_id(building.assigned_household_id)
			row[3] = int(row[3]) + (1 if family != null and family.short_days_this_month > 0 else 0)
			failing[kind] = row
	var cards: Array[Dictionary] = []
	for kind: String in failing.keys():
		var row: Array = failing[kind]
		var count: int = int(row[0])
		var share: int = roundi(100.0 * float(row[1]) / maxf(0.01, float(row[2])))
		var plural: String = "" if count == 1 else "s"
		var title: String = ""
		var lines: Array = []
		var buttons: Array = []
		match kind:
			TownLand.CLAY:
				title = "Clay is running out"
				lines.append("The clay under %d brickworks now gives %d%% of what it did." % [count, share])
				lines.append("Worked-out clay pits let their families go; more clay lies along the water.")
			TownLand.STONE:
				title = "Stone is running out"
				lines.append("The stone under %d quarr%s now gives %d%% of what it did." % [count, "y" if count == 1 else "ies", share])
				lines.append("A worked-out quarry lets its family go; new stone means a new deposit.")
			TownLand.TIMBER:
				title = "Timber is running out"
				lines.append("The trees round %d woodcutter%s now give %d%% of the wood they did." % [count, plural, share])
				lines.append("Felled land grows young woods again only slowly; keeping woods saves them for later.")
				lines.append("Woodcutters fell woods marked for clearing before any others, wherever they are.")
				buttons.append({"text": "Mark woods to fell elsewhere (C)", "action": {"action": "select_tool", "tool": TownWoodland.CLEAR}})
			TownLand.IRON:
				# C3a (meta "c3_iron"): a smelter's ore or its charcoal's trees are going.
				title = "Smelting is failing"
				lines.append("The ore and woods round %d smelter%s now give %d%% of what they did." % [count, plural, share])
				lines.append("A worked-out smelter lets its family go; smelters fell woods marked for clearing first.")
				buttons.append({"text": "Mark woods to fell elsewhere (C)", "action": {"action": "select_tool", "tool": TownWoodland.CLEAR}})
			TownLand.ORE:
				# C3b (meta "c3_iron_line"): a mine's ore is going.
				title = "Ore is running out"
				lines.append("The ore under %d mine%s now gives %d%% of what it did." % [count, plural, share])
				lines.append("A worked-out mine lets its family go; new ore means a new deposit.")
			"pasture":
				title = "Grazing land is being lost"
				lines.append("The open ground round %d grazing workplace%s now feeds %d%% of the flock it did." % [count, plural, share])
				lines.append("Buildings, fields and spreading woods take the open ground.")
			_:
				title = "Fishing water is thinning"
				lines.append("The water round %d fishing workplace%s now gives %d%% of the catch it did." % [count, plural, share])
		if int(row[3]) > 0:
			lines.append("%d of their families %s going hungry." % [int(row[3]), "is" if int(row[3]) == 1 else "are"])
		cards.append(make_card(68 if int(row[3]) > 0 else 46, SP.TONE_ALERT if int(row[3]) > 0 else SP.TONE_CAUTION, title, lines, buttons))
	return cards

# Woodcutters felling inside the reach of a lodge a family hunts from, soon enough to cost it game
# (TownWoodland.get_hunting_threats): shown before much is lost. Both sides, as a choice and not a
# recommendation (owner, 2026-11-02): which lodges and woods, what continued felling costs the
# hunting, what keeping the woods costs the woodcutting, and what the town has of each now. Nothing
# is kept unless the player chooses it; what the player keeps is binding.
const HUNTING_GROUNDS_TITLE: String = "Woodcutting and hunting share the same woods"
const HUNTING_LODGES_NAMED: int = 3

static func get_hunting_ground_cards(city: City) -> Array[Dictionary]:
	var threats: Array[Dictionary] = city.woodland.get_hunting_threats().filter(func(threat: Dictionary) -> bool: return not is_felling_left(city, threat["building"]))
	if threats.is_empty():
		return []
	var lines: Array = []
	var buttons: Array = []
	var hungry: int = 0
	var cutters: Array[Building] = []
	var hunted: float = 0.0
	for threat: Dictionary in threats.slice(0, HUNTING_LODGES_NAMED):
		var lodge: Building = threat["building"]
		var family: Household = city.get_household_by_id(lodge.assigned_household_id)
		var whose: String = city.get_household_label(lodge.assigned_household_id)
		hungry += 1 if family != null and family.short_days_this_month > 0 else 0
		var place: String = describe_place(city, TownLogistics.center_tile(lodge.tile, lodge.size))
		hunted += FamilyInitiative.get_building_output(city, lodge) if family != null else 0.0
		lines.append("%s's %s%s hunts the woods within %d tiles of it: %d wooded tiles%s, and it brings home %d%% of what a lodge can." % [whose, FamilyInitiative.describe_type(lodge.type, false), place, EconomyBalance.HUNTER_REACH, roundi(float(threat["wooded"])), " (its share of woods it shares)" if city.land.get_rival_reaches(lodge.type, lodge.tile, false).size() > 0 else "", roundi(100.0 * float(threat["factor"]))])
		var felling: Array[String] = []
		if not (threat["woodcutters"] as Array).is_empty():
			felling.append("%s fell%s inside it" % [describe_woodcutters(city, threat["woodcutters"]), "s" if (threat["woodcutters"] as Array).size() == 1 else ""])
		if int(threat["marked"]) > 0:
			felling.append("%d of its wooded tiles are marked for clearing" % int(threat["marked"]))
		var when: String = "each tree felled there now takes from its bag" if float(threat["days"]) <= 0.0 else "at this pace its bag starts to fall in about %d days" % roundi(float(threat["days"]))
		var cause: String = " and ".join(felling)
		lines.append("If felling goes on: %s; %s, to about %d%% of what a lodge can bring in half a year." % [cause, when, roundi(100.0 * float(threat["after"]))])
		buttons.append({"text": "Keep %s's hunting grounds" % whose, "action": {"action": "keep_hunting_ground", "building": lodge.id}})
		if lines.size() == 2:
			lines.push_front("Felling here would leave %s about %d%% of what a lodge can bring, in half a year. It has %d%% now." % [whose, roundi(100.0 * float(threat["after"])), roundi(100.0 * float(threat["factor"]))])
		for woodcutter: Building in threat["woodcutters"]:
			if not cutters.has(woodcutter):
				cutters.append(woodcutter)
	if threats.size() > HUNTING_LODGES_NAMED:
		lines.append("%d more hunting workplaces are threatened." % (threats.size() - HUNTING_LODGES_NAMED))
	if hungry > 0:
		lines.append("%d of their families %s going hungry." % [hungry, "is" if hungry == 1 else "are"])
	var kept: String = "If the woods are kept: no one may fell them, whatever the families want, until you mark them for clearing"
	if not cutters.is_empty():
		var rect: Rect2i = threats[0]["rect"]
		var keeps: float = 1.0
		for woodcutter: Building in cutters:
			keeps = minf(keeps, city.woodland.estimate_felling_factor_if_kept(woodcutter, rect))
		for button: Dictionary in buttons:
			button["detail"] = "The woodcutters bring in %d%% of the wood they do now." % roundi(100.0 * minf(1.0, keeps))
		kept += ", and the woodcutters fell farther off, bringing in about %d%% of the wood they do now." % roundi(100.0 * keeps) if keeps < 0.97 else ", and the woodcutters, with other trees about as near, lose little wood."
	else:
		kept += "."
	lines.append(kept)
	var food: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_FOOD)
	var share: String = "about %d%% of the food the town's work brings in" % roundi(100.0 * hunted / food) if food > 0.0 else "food"
	lines.append("Neither is always right: these lodges bring in %s, and the town holds %d wood. Lumber builds homes, fields and workshops; game feeds families." % [share, int(city.resources["wood"])])
	# Said once and left alone for as long as the card looks ahead (docs/DECISION_CARDS.md): it had no "no", and stood for months.
	buttons.append({"text": "Let the felling go on", "detail": "The hunters lose game. Not asked again for half a year.", "action": {"action": "leave_felling", "buildings": threats.map(func(threat: Dictionary) -> int: return (threat["building"] as Building).id)}})
	lines.append("Woods of your own choosing can be kept from the Planning page (V).")
	return [make_card(68 if hungry > 0 else 58, SP.TONE_ALERT if hungry > 0 else SP.TONE_CAUTION, HUNTING_GROUNDS_TITLE, lines, buttons)]

# The player said to let the felling round a lodge go on: kept in City.petition_recent, for half a year.
const FELLING_LEFT_DAYS: int = 180

static func leave_felling(city: City, buildings: Array) -> void:
	for id: int in buildings:
		city.petition_recent["felling:%d" % id] = city.construction.day

static func is_felling_left(city: City, lodge: Building) -> bool:
	return city.construction.day - int(city.petition_recent.get("felling:%d" % lodge.id, -FELLING_LEFT_DAYS)) < FELLING_LEFT_DAYS

# "the woodcutter" or "2 woodcutters", with whose they are when one family works them.
static func describe_woodcutters(city: City, woodcutters: Array) -> String:
	if woodcutters.size() == 1:
		var woodcutter: Building = woodcutters[0]
		return "%s's %s" % [city.get_household_label(woodcutter.assigned_household_id), FamilyInitiative.describe_type(woodcutter.type, false)] if woodcutter.assigned_household_id >= 0 else "a woodcutter"
	return "%d woodcutters" % woodcutters.size()

# Where a tile lies from the town's stores, for naming a place: " (north-east of the stores)".
static func describe_place(city: City, tile: Vector2i) -> String:
	var heart: Vector2i = city.logistics.stockpile_tile
	if heart.x < 0:
		return ""
	var offset: Vector2 = Vector2(tile - heart)
	if offset.length() < 3.0:
		return " (by the stores)"
	var names: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return " (%s of the stores)" % names[posmod(roundi(offset.angle() / (PI / 4.0)), 8)]

const FARM_BUTTON: Dictionary = {"text": "Plan a farm (2)", "action": {"action": "select_tool", "tool": Building.BUILDING_FARM}}
const TOOL_MENDER_BUTTON: Dictionary = {"text": "Plan a tool mender", "action": {"action": "select_tool", "tool": "tool_mender"}}
const TILL_BUTTON: Dictionary = {"text": "Till land into farmland (F)", "detail": "Costs nothing: families in the fields do it, and their harvest is the same.", "action": {"action": "select_tool", "tool": TownFarmland.TILL}}

# --- Food and tools: what the families see coming, and what the player could do ----------------

# The town's food as its families judge it (FamilyInitiative: store, larders, and what the work
# families actually do will bring in over the coming months, seasons included): a warning while
# there is still time to act, with its causes. Reading it changes nothing. While families are still
# setting up their first work and no food work runs yet, the forecast is provisional and says so
# (owner, 2026-11-01), but a danger it already sees is still shown.
static func get_food_outlook_card(city: City) -> Dictionary:
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	var ratio: float = FamilyInitiative.get_food_ratio(city)
	if coverage >= 1.0 and ratio >= 1.0:
		return {}
	var eats: float = float(city.get_food_consumption_for_population(city.get_total_population()))
	var held: float = float(int(city.resources["food"]))
	for household: Household in city.households:
		held += household.larder
	var coming: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_FOOD, true) / float(FamilyInitiative.SURVIVAL_HORIZON_DAYS)
	var lines: Array = []
	var title: String = ""
	var priority: int = 0
	var tone: String = SP.TONE_CAUTION
	if is_food_unproven(city):
		var setting_up: int = 0
		for project: ConstructionProject in city.construction.projects:
			if project.claimant_household_id >= 0 and FamilyInitiative.get_activity(project.building_type) == TownInfluence.ACTIVITY_FOOD:
				setting_up += 1
		# The same days as the bar at the top: two figures for one store cost both blind players their trust in either.
		var stored: int = floori(city.get_food_days_stored())
		title = "Food supply not yet established"
		lines.append("Families are still setting up their work, and no food work has brought anything in yet: this forecast is provisional.")
		if setting_up > 0:
			lines.append("%d famil%s setting up food work; until it runs, the town lives on its stores, about %d days." % [setting_up, "y is" if setting_up == 1 else "ies are", stored])
		else:
			lines.append("No family has taken up food work yet; the town lives on its stores, about %d days." % stored)
		if coverage < 1.0:
			var days: int = int(floor(held / maxf(0.1, eats - coming)))
			lines.append("Counting the food work being set up, at the pace its families can manage, food runs out in about %d days, %s." % [days, "before the next harvest" if city.get_season_index() < 2 else "before the winter is out"])
		priority = 78 if stored < 30 or setting_up == 0 else 70
		tone = SP.TONE_ALERT if stored < 30 or setting_up == 0 else SP.TONE_CAUTION
	elif coverage < 1.0:
		var days: int = int(floor(held / maxf(0.1, eats - coming)))
		title = "Food will run short"
		lines.append("The town holds food for %d days. Counting what its work brings in, food runs out in about %d days, %s." % [floori(city.get_food_days_stored()), days, "before the next harvest" if city.get_season_index() < 2 else "before the winter is out"])
		priority = 78 if days < 30 else 70
		tone = SP.TONE_ALERT if days < 30 else SP.TONE_CAUTION
	else:
		var days: int = int(floor(held / maxf(0.1, eats - coming)))
		# More than a year off, a harvest will have settled it.
		if days > Calendar.DAYS_PER_YEAR:
			return {}
		title = "The town grows less food than it eats"
		lines.append("Its stores and what its work brings in carry it about %d days; after that it goes hungry unless more food is grown." % days)
		priority = 52
	lines.append_array(get_food_causes(city))
	var buttons: Array = get_food_responses(city, lines)
	return make_card(priority, tone, title, lines, buttons)

# Food production is unproven while no food workplace is yet worked and most families are still
# setting up their first work (the founding): the forecast then rests on plans, not on anything
# brought in. Once most families have settled, a town without food work has a real shortage.
static func is_food_unproven(city: City) -> bool:
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_FOOD:
			return false
	var working: Array = city.households.filter(func(h: Household) -> bool: return h.labor_capacity > 0)
	var settling: int = working.filter(func(h: Household) -> bool: return FamilyInitiative.get_holding(city, h) == null).size()
	return settling * 2 > working.size()

# Why the town's food falls short, from what the town holds: its work's share of what it eats, the
# season ahead, fields standing empty or worked by hand for want of tools, families going hungry.
static func get_food_causes(city: City) -> Array:
	var causes: Array = []
	causes.append("Its food work brings in %d%% of what its people eat." % roundi(100.0 * FamilyInitiative.get_food_ratio(city)))
	if FamilyInitiative.get_season_days(city, Building.BUILDING_FARM) < float(FamilyInitiative.SURVIVAL_HORIZON_DAYS) * 0.95:
		causes.append("Winter is coming: fields will yield less.")
	var empty: int = 0
	var by_hand: int = 0
	for building: Building in city.buildings:
		if FamilyInitiative.get_activity(building.type) != TownInfluence.ACTIVITY_FOOD:
			continue
		empty += 1 if building.assigned_household_id < 0 else 0
		by_hand += 1 if building.assigned_household_id >= 0 and building.is_working_by_hand() else 0
	if empty > 0:
		causes.append("%d food workplace%s stand%s empty." % [empty, "" if empty == 1 else "s", "s" if empty == 1 else ""])
	if by_hand > 0:
		causes.append(("%d food workplace%s make%s do with worn-out tools, at three fifths of a day's work." if city.makes_do else "%d food workplace%s work%s by hand for want of tools.") % [by_hand, "" if by_hand == 1 else "s", "s" if by_hand == 1 else ""])
	var hungry: int = city.households.filter(func(h: Household) -> bool: return h.short_days_this_month > 0).size()
	if hungry > 0:
		causes.append("%d famil%s already going hungry." % [hungry, "y is" if hungry == 1 else "ies are"])
	return causes

# The common table bare while families hold food of their own (FOOD2): under a compact the food stays with the families who grew it. The card says who holds
# the town's food and offers the levers that bring it to the table, the compact's food rate and the
# release; it says "Food has run out" only while families actually go short. Empty when families
# hold no food of their own (the card is then the usual one).

static func get_food_holders_card(city: City) -> Dictionary:
	var own: float = 0.0
	var food_workers_own: float = 0.0
	var hungry: int = 0
	for household: Household in city.households:
		var held: float = HouseholdEconomy.get_own_food(household)
		own += held
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD:
			food_workers_own += held
		hungry += 1 if household.short_days_this_month > 0 else 0
	if own < 1.0:
		return {}
	var community: float = float(TownLedger.get_community(city, "food"))
	var total: float = own + community
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var lines: Array = []
	if hungry > 0:
		lines.append("%d famil%s going hungry, though families hold food of their own. Hardship builds and newcomers stay away." % [hungry, "y is" if hungry == 1 else "ies are"])
	else:
		lines.append("The community's table is bare, but no family is going hungry: families eat what they hold of their own.")
	if food_workers_own >= own * 0.5:
		lines.append("The families who bring in the food hold %d%% of the town's food; the community holds %d%%." % [roundi(100.0 * food_workers_own / total), roundi(100.0 * community / total)])
	else:
		lines.append("Families hold %d%% of the town's food as their own; the community holds %d%%." % [roundi(100.0 * own / total), roundi(100.0 * community / total)])
	lines.append("What families hold would feed the whole town about %d days." % int(floor(own / eats)))
	var buttons: Array = []
	if TownCompact.is_set(city) and TownCompact.get_category_rate(city, TownCompact.FOOD) < 1.0:
		lines.append("The compact gives the community %d%% of the food families bring in. A larger share fills the common table, and families keep less of their own." % roundi(100.0 * TownCompact.get_category_rate(city, TownCompact.FOOD)))
		buttons.append({"text": "More food to the community", "action": {"action": "change_compact_rate", "category": TownCompact.FOOD, "steps": 1}})
	if TownRelease.is_on(city) and TownRelease.get_release(city) < 1.0:
		lines.append("The community opens %d%% of what it holds to families, and keeps %d food back for families in danger; releasing more opens it to all." % [roundi(100.0 * TownRelease.get_release(city)), TownRelease.get_held_back(city, "food")])
		buttons.append({"text": "Let families take more", "action": {"action": "change_release", "steps": 1}})
	if hungry > 0 and city.influence.enabled:
		lines.append_array(get_food_causes(city))
		buttons.append_array(get_food_responses(city, lines))
	if hungry > 0:
		return make_card(100, SP.TONE_ALERT, HUNGRY_TITLE, lines, buttons)
	return make_card(78, SP.TONE_CAUTION, "The common table is empty", lines, buttons)

# A focused appeal for a good, with who would likely answer, and its button while none stands (or,
# under the gathering's view, a button asking for one family more than the standing ask).
static func add_appeal_response(city: City, good: String, text: String, lines: Array, buttons: Array) -> void:
	lines.append_array(FocusedAppeal.describe(city, good))
	if not FocusedAppeal.is_active(city, good):
		buttons.append({"text": text, "detail": "Costs nothing. Each family decides for itself.", "action": {"action": "make_appeal", "good": good}})
	elif FocusedAppeal.is_gathering_view(city) and FocusedAppeal.get_remaining(city, good) < FocusedAppeal.MAX_WANTED:
		buttons.append(get_ask_button(city, good))

# A button asking for one more family at the work making `good` (FocusedAppeal.ask_more).
static func get_ask_button(city: City, good: String) -> Dictionary:
	var remaining: int = FocusedAppeal.get_remaining(city, good) if FocusedAppeal.is_active(city, good) else 0
	var name: String = GoodsNeedBucketHelper.get_good_display_name(good).to_lower()
	return {"text": "Ask: %d famil%s on %s" % [remaining + 1, "y" if remaining == 0 else "ies", name], "detail": "Costs nothing. Each family decides for itself.", "action": {"action": "ask_more", "good": good}}

# What the player could do about food, with what each costs; nothing is prescribed.
static func get_food_responses(city: City, lines: Array) -> Array:
	var buttons: Array = []
	add_appeal_response(city, TownInfluence.ACTIVITY_FOOD, "Ask families to grow food", lines, buttons)
	var fields: int = city.farmland.count_free_fields() if WholeWorld.is_on(city) else 0
	if fields > 0:
		lines.append("Land: there is open farmland for about %d more field%s, so it is hands that are short, not land." % [fields, "" if fields == 1 else "s"])
	else:
		lines.append("Land: more farmland lets more families farm. Families working fields till land you mark, as part of their work.")
		buttons.append(TILL_BUTTON)
	# Where families site and build their own work, the player has no farm to plan.
	if not TownCommissions.retires_placement(city):
		if not has_free_family(city):
			lines.append("A farm you plan yourself costs wood and a tool, and stands empty until a family is free to take it; none is now.")
		else:
			lines.append("A farm you plan yourself costs wood and a tool; a family free to work may take it.")
		buttons.append(FARM_BUTTON)
	if city.influence.priority != CommunityPriority.FOOD:
		lines.append("Putting food first would draw every family choosing its work toward food, and away from tools and wood.")
	return buttons

# What the player could do about tools, with what each costs.
static func get_tool_responses(city: City, lines: Array, outlook_lines: bool = false) -> Array:
	var makers: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS)
	# The outlook card (TOOLW) has said what is used and made; and it offers the answers while some
	# families make tools too, since the deficit is the trouble there.
	if not outlook_lines:
		var use: int = roundi(FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_TOOLS, FamilyInitiative.SHORTAGE_HORIZON_DAYS))
		if use > 0:
			lines.append("The town's workplaces will use about %d in the coming season." % use)
		lines.append("No one makes tools." if makers == 0 else "%d famil%s tools." % [makers, "y makes" if makers == 1 else "ies make"])
	var buttons: Array = []
	if makers == 0 or outlook_lines:
		add_appeal_response(city, TownInfluence.ACTIVITY_TOOLS, "Ask someone to take up toolmaking", lines, buttons)
		if has_free_family(city):
			lines.append("A tool mender you plan costs nothing to build; a family free to work may take it.")
		else:
			lines.append("A tool mender you plan costs nothing to build, but no family is free to take it now.")
		buttons.append(TOOL_MENDER_BUTTON)
	if city.influence.priority != CommunityPriority.INVESTMENT:
		lines.append("Putting investment first would draw families toward tools and better work, and away from food.")
	return buttons

# Winter fuel (TownFuel, sprint S3): hearths going cold now, or a cold season ahead that will burn
# more wood than the store holds and the town's wood work brings in. Empty otherwise.
const FUEL_COLD_TITLE: String = "Hearths are going cold"
const FUEL_SHORT_TITLE: String = "Firewood will run short"

static func get_fuel_card(city: City) -> Dictionary:
	if not TownFuel.is_on(city):
		return {}
	var horizon: int = FamilyInitiative.FUEL_RISK_DAYS
	var need: float = TownFuel.get_need_over(city, horizon)
	if need <= 0.0:
		return {}
	var cold: int = city.households.filter(func(h: Household) -> bool: return h.cold_today).size()
	var wood: int = int(city.resources.get("wood", 0))
	var coming: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD) * horizon
	if cold == 0 and float(wood) + coming >= need:
		return get_wood_card(city)
	var lines: Array = []
	if cold > 0:
		lines.append("%d famil%s no firewood. A cold hearth costs working days, and hardship builds." % [cold, "y has" if cold == 1 else "ies have"])
	lines.append("The hearths will burn about %d wood in the coming season; the town holds %d, the common store's and the families' together." % [roundi(need), wood])
	var makers: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_WOOD)
	lines.append("No one cuts wood." if makers == 0 else "%d famil%s cut wood; building and toolmaking use it too." % [makers, "y" if makers == 1 else "ies"])
	var buttons: Array = []
	add_winter_lines(city, lines, buttons)
	if city.influence.enabled:
		add_appeal_response(city, TownInfluence.ACTIVITY_WOOD, "Ask families for wood", lines, buttons)
	return make_card(88 if cold > 0 else 58, SP.TONE_ALERT if cold > 0 else SP.TONE_CAUTION, FUEL_COLD_TITLE if cold > 0 else FUEL_SHORT_TITLE, lines, buttons)

# The hearths have enough for the season, but not to the end of winter with the building and upkeep there is to do.
static func get_wood_card(city: City) -> Dictionary:
	if not WholeWorld.is_on(city) or not city.influence.enabled:
		return {}
	var ahead: Dictionary = get_wood_ahead(city)
	if float(ahead["part"]) >= 1.0:
		return {}
	var lines: Array = ["The town and its families hold %d wood, and its cutters bring in about %d by then." % [roundi(ahead["held"]), roundi(ahead["coming"])], describe_wood_need(ahead)]
	var buttons: Array = []
	add_appeal_response(city, TownInfluence.ACTIVITY_WOOD, "Ask families for wood", lines, buttons)
	return make_card(56, SP.TONE_CAUTION, "Wood is short for the winter", lines, buttons)

# WIN1c on the fuel card: where homes' wood came from and why homes went cold, and a pointer to the Winter stores options
# when one is open while hearths are cold or one that is on is costing.
static func add_winter_lines(city: City, lines: Array, buttons: Array) -> void:
	lines.append_array(WinterOptions.get_town_warmth_lines(city))
	var pointer: Dictionary = WinterOptions.get_pointer(city)
	if not pointer.is_empty():
		lines.append(str(pointer["text"]))
		buttons.append({"text": "Winter stores", "action": {"action": "show_winter_stores"}})

static func has_free_family(city: City) -> bool:
	return city.households.any(func(h: Household) -> bool: return h.labor_capacity > 0 and FamilyInitiative.get_holding(city, h) == null and not city.construction.is_promised_to_workplace(h.id))

const LAND_BUTTON: Dictionary = {"text": "Set aside residential land (N)", "action": {"action": "select_tool", "tool": HomeSites.TOOL_LAND}}

# Why families wanting a home last month could not build one, in the words of the latest of them
# (HomeSites: no land set aside, all of it taken, or none reachable from their work).
# Households whose grown children have waited past their culture's delay to start a family while no
# house stands empty (as City.advance_new_family_formation_month finds them).
static func get_families_waiting_for_a_home(city: City) -> int:
	if city.find_empty_house_building_id() >= 0:
		return 0
	var waiting: int = 0
	for household: Household in city.households:
		if household.can_form_new_family() and household.family_formation_wait_months > CultureEffects.get_family_formation_delay_months(household.values):
			waiting += 1
	return waiting

static func get_home_site_obstacle(city: City) -> String:
	var latest: Household = null
	for household: Household in city.households:
		if FamilyDevelopment.is_home_site_blocked(city, household) and (latest == null or household.home_site_day > latest.home_site_day):
			latest = household
	var waiting: int = city.construction.families_without_plot
	var count: String = "%d famil%s found nowhere to build last month" % [waiting, "y" if waiting == 1 else "ies"]
	if latest == null:
		return count + "."
	return "%s: %s." % [count, latest.home_site_obstacle]

static func get_trader_card(city: City) -> Dictionary:
	var stay: int = city.trade.trader_until_day - city.construction.day + 1
	var buttons: Array = []
	var lots: Array[Dictionary] = city.trade.get_lots()
	for index in range(lots.size()):
		buttons.append({"text": "Give " + TownTrade.describe_lot(lots[index], city), "action": {"action": "trade_lot", "lot": index}})
	var lines: Array = ["A trader from %s is here for %d more day%s." % [city.trade.partner_name, stay, "" if stay == 1 else "s"]]
	if lots.is_empty():
		lines.append("Nothing the town holds is wanted.")
	var muted: Array = []
	muted.append_array(city.trade.get_price_lines())
	if NationTrade.is_on(city):
		var dealt: Dictionary = city.nation["trader"]
		for side: Array in [["bought", "Bought from families: "], ["sold", "Sold to families: "]]:
			if not (dealt[side[0]] as Dictionary).is_empty():
				muted.append(str(side[1]) + NationTrade.list_amounts(city, dealt[side[0]]) + ".")
	if city.trade.last_trade_text != "":
		muted.append("Last trade: " + city.trade.last_trade_text)
	var card: Dictionary = make_card(80, SP.TONE_INFO, "A trader is in town", lines, buttons)
	card["muted"] = muted
	return card

# Under family_market, the goods the last market day found dear, cheap or offered by no one, read
# from what the market day noted (FamilyMarket.get_card_lines); empty when nothing stood out.
static func get_market_card(city: City) -> Dictionary:
	if not FamilyMarket.is_on(city):
		return {}
	var lines: Array = FamilyMarket.get_card_lines(city)
	if lines.is_empty():
		return {}
	var card: Dictionary = make_card(60, SP.TONE_CAUTION, "What the market day said", lines, [])
	card["muted"] = ["Families keep what they need for the months their values plan ahead, and offer the rest. Prices follow what they want against what they offer."]
	return card

static func make_card(priority: int, tone: String, title: String, lines: Array, buttons: Array) -> Dictionary:
	return {"kind": "card", "priority": priority, "tone": tone, "title": title, "lines": lines, "buttons": buttons}

static func has_working(city: City, building_type: String) -> bool:
	for building: Building in city.buildings:
		if building.type == building_type and building.assigned_workers > 0:
			return true
	return false

# --- Activity -------------------------------------------------------------------------------------

static func get_activity(city: City) -> Array:
	var blocks: Array = []
	var construction: TownConstruction = city.construction
	# Identical sites (two houses both waiting for builders) share a line.
	var project_counts: Dictionary = {}
	for project: ConstructionProject in construction.projects:
		var line: String = "%s: %s" % [ConstructionDisplayHelper.get_project_title(city, project), construction.get_status_text(project)]
		project_counts[line] = int(project_counts.get(line, 0)) + 1
	var project_lines: Array = []
	for line: String in project_counts.keys().slice(0, ACTIVITY_PROJECTS):
		project_lines.append(("%d × " % project_counts[line] if int(project_counts[line]) > 1 else "") + line)
	if project_counts.size() > ACTIVITY_PROJECTS:
		project_lines.append("and more under Planning")
	for completion: Dictionary in construction.recent_completions.slice(maxi(0, construction.recent_completions.size() - 2)):
		if int(completion["day"]) >= construction.day - RECENT_DAYS:
			project_lines.append("Finished %s: %s" % [days_ago(construction.day - int(completion["day"])), completion["label"]])
	if not project_lines.is_empty():
		blocks.append({"kind": "card", "title": "Building", "lines": project_lines})

	var decisions: Array = []
	for entry: Dictionary in get_recent_decisions(city):
		decisions.append("%s, %s: %s" % [entry["who"], entry["when"], entry["text"]])
	if not decisions.is_empty():
		blocks.append({"kind": "card", "title": "Family decisions", "lines": decisions, "muted": ["Their reasons are under Families."], "action": {"action": "show_tab", "tab": "families"}})

	var notices: Array = []
	notices.append_array(city.land.get_notices())
	notices.append_array(FamilyAmbitions.get_notices(city))
	notices.append_array(city.trade.get_notices())
	notices.append_array(city.defense.get_notices())
	if construction.families_without_plot > 0:
		notices.append("%d famil%s want a home plot" % [construction.families_without_plot, "y" if construction.families_without_plot == 1 else "ies"])
	if not city.woodland.marked.is_empty():
		notices.append("Woods to clear: %d tiles%s" % [city.woodland.marked.size(), "" if city.woodland.get_clearing_obstacle() == "" else " (%s)" % city.woodland.get_clearing_obstacle()])
	if not city.farmland.marked.is_empty():
		notices.append("Land to till: %d tiles%s" % [city.farmland.marked.size(), "" if not city.farmland.get_farms().is_empty() else " (needs a working field)"])
	if not notices.is_empty():
		blocks.append({"kind": "card", "title": "Around the town", "muted": notices})
	if blocks.is_empty():
		blocks.append({"kind": "text", "text": "The town is quiet.", "muted": true})
	return blocks

# The latest things families decided for themselves, newest first: {"who", "when", "text"}. The
# reasons in brackets are left to the Families page, and families who decided the same thing share
# an entry ("Households 1, 2").
static func get_recent_decisions(city: City, count: int = RECENT_DECISIONS) -> Array[Dictionary]:
	var today: int = city.construction.day
	var by_text: Dictionary = {}
	for household: Household in city.households:
		for note: Array in [[household.initiative_note, household.initiative_day], [household.social_note, household.social_note_day]]:
			if str(note[0]) == "" or int(note[1]) < today - RECENT_DAYS or not FamilyDevelopment.is_note_current(city, household, str(note[0])):
				continue
			var text: String = str(note[0])
			if text.contains(" ("):
				text = text.left(text.find(" ("))
			var entry: Dictionary = by_text.get(text, {"day": int(note[1]), "ids": [], "text": text})
			entry["day"] = maxi(int(entry["day"]), int(note[1]))
			(entry["ids"] as Array).append(household.id)
			by_text[text] = entry
	var entries: Array[Dictionary] = []
	for entry: Dictionary in by_text.values():
		var ids: Array = entry["ids"]
		entry["who"] = ", ".join(ids.slice(0, 3).map(func(id: int) -> String: return city.get_household_label(id))) + (" and %d more" % (ids.size() - 3) if ids.size() > 3 else "")
		entry["when"] = days_ago(today - int(entry["day"]))
		entries.append(entry)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) > int(b["day"]))
	return entries.slice(0, count)

static func days_ago(days: int) -> String:
	if days <= 0:
		return "today"
	if days == 1:
		return "yesterday"
	return "%d days ago" % days

# --- Figures (the detail view) --------------------------------------------------------------------

static func get_figures(city: City) -> Array:
	var resources: Dictionary = city.resources
	var blocks: Array = []
	var stock: Array[String] = []
	for key: String in ["food", "wood", "tools", "stone_blocks", "cut_stone", "bricks", "masonry", "lime", "mortar", "statues", "carved_goods", "tiles", "paving_stones", "wool", "clothing"]:
		if int(resources.get(key, 0)) != 0 or key in ["food", "wood", "tools"]:
			stock.append("%s %d" % [key.replace("_", " "), int(resources.get(key, 0))])
	blocks.append({"kind": "text", "text": "Stores: " + ", ".join(stock)})
	blocks.append({"kind": "text", "text": "Food eaten: %d a day" % int(resources["food_consumption_rate"]), "muted": true})
	var pressure: Dictionary = city.get_pressure_summary()
	for key: String in ["food", "shelter", "labor", "tools", "maintenance"]:
		var entry: Dictionary = pressure[key]
		blocks.append({"kind": "text", "text": "%s: %s. %s" % [key.capitalize(), entry["status"], entry["detail"]], "muted": true})
	var needs: Dictionary = city.get_need_pressure_summary()
	for bucket: String in needs.keys():
		var need: Dictionary = needs[bucket]
		var state: String = str(need.get("status", "")).replace("_", " ") if bool(need.get("active", false)) else "not tracked yet"
		blocks.append({"kind": "text", "text": "Need, %s: %s (%d available, %d demand)" % [str(need.get("display_name", bucket)).to_lower(), state, int(need.get("available", 0)), int(need.get("demand", 0))], "muted": true})
	blocks.append({"kind": "text", "text": "Shelter: %d homes' room, %d housed, %d temporary of %d, %d unsheltered" % [int(resources["house_shelter_capacity"]), int(resources["housed_population"]), int(resources["temporary_sheltered_population"]), int(resources["temporary_shelter_capacity"]), int(resources["unsheltered_population"])], "muted": true})
	var counts: Dictionary = city.get_household_counts_by_preference()
	blocks.append({"kind": "text", "text": "Homes by leaning: %d agrarian, %d industrial" % [int(counts.get(Household.WORK_PREF_AGRARIAN, 0)), int(counts.get(Household.WORK_PREF_INDUSTRIAL, 0))], "muted": true})
	blocks.append({"kind": "text", "text": "Developer views: F4 town pressures, F3 household inspector.", "muted": true})
	return blocks
