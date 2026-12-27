class_name SidebarFamiliesPage
extends RefCounted

# The town's families (docs/TOWN_UI.md): one card each with who they are, what they are doing,
# where they live, and what they want; the focused family opens to the reasons behind its
# decisions. Reasons come only from what the simulation recorded (FamilyInitiative's notes and
# reasons, TownSocial's notes, memories, ties); where it records none, the card says nothing.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

static func build(context: Dictionary) -> Array:
	var city: City = context["city"]
	var focused: int = int(context.get("focused_household_id", -1))
	var blocks: Array = []
	var content: int = 0
	var wanting: int = 0
	var leaving: int = 0
	for household: Household in city.households:
		content += 1 if household.contentment > 0 else 0
		wanting += 1 if household.ambition != "" else 0
		leaving += 1 if HouseholdMigration.is_considering_departure(household) else 0
	# Everyone first, then the families the player knows by name.
	var everyone: Dictionary = TownDemographics.get_card(city)
	if not everyone.is_empty():
		blocks.append(everyone)
	var is_city: bool = TownQuarters.get_families(city) > 0
	blocks.append({"kind": "heading", "text": "Families of the old town" if is_city else "Families", "note": "%d families" % city.households.size()})
	# Only what is so: "0 content, 0 wanting something" told a new player their town was miserable.
	var summary: Array[String] = []
	if content > 0:
		summary.append("%d content" % content)
	if wanting > 0:
		summary.append("%d with something they want of life here" % wanting)
	if leaving > 0:
		summary.append("%d thinking of leaving" % leaving)
	blocks.append({"kind": "text", "text": ", ".join(summary) + "." if not summary.is_empty() else "All still finding their feet: none has settled, and none thinks of leaving.", "muted": true})
	if HomeLadder.is_on(city):
		blocks.append({"kind": "text", "text": "A home climbs a rung after a season with all it needs, and slips back after a season without.", "muted": true})
	if is_city:
		blocks.append({"kind": "text", "text": "Those in the quarters are counted by what they do and believe (Community page). The families of note among them take a house here.", "muted": true})
	if city.households.is_empty():
		blocks.append({"kind": "text", "text": "No families live here.", "muted": true})
	blocks.append({"kind": "gap", "size": 4.0})

	# Families in trouble first, then in the order they came.
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool:
		var trouble_a: int = get_trouble(city, a)
		var trouble_b: int = get_trouble(city, b)
		return trouble_a > trouble_b or (trouble_a == trouble_b and a.id < b.id))
	for household: Household in ordered:
		blocks.append(get_card(city, household, household.id == focused))
	return blocks

# 2: thinking of leaving; 1: without shelter or going hungry; 0: otherwise.
static func get_trouble(city: City, household: Household) -> int:
	if HouseholdMigration.is_considering_departure(household):
		return 2
	if household.housing_status == Household.RESIDENCE_UNSHELTERED or city.resources["food_shortage"] == true:
		return 1
	return 0

static func get_card(city: City, household: Household, focused: bool) -> Dictionary:
	var tone: String = ""
	match get_trouble(city, household):
		2:
			tone = SP.TONE_ALERT
		1:
			tone = SP.TONE_CAUTION
	var lines: Array = []
	var calling: String = get_calling(household)
	lines.append((calling + " · " if calling != "" else "") + describe_now(city, household))
	if HomeLadder.is_on(city):
		lines.append(HomeLadder.describe(household))
	lines.append("Home: " + describe_home(city, household))
	if FamilyDevelopment.is_home_site_blocked(city, household):
		lines.append("Cannot build a home: " + household.home_site_obstacle)
	var wants: String = FamilyAmbitions.describe(city, household)
	if HouseholdMigration.is_considering_departure(household):
		lines.append("Thinking of leaving: its hardship is near what it will endure")
	elif wants != "":
		lines.append("Wants " + wants)
	elif household.contentment > 0:
		lines.append("Content")
	if household.humbled_months > 0:
		lines.append("Humbled: it had to take from the common stores")
	if household.wood_plan != "" and household.wood_plan != FamilyWood.HAVE:
		lines.append(FamilyWood.get_family_line(city, household))
	if HouseholdEffort.is_on(city) and household.effort_note != "":
		lines.append(household.effort_note)
	var muted: Array = []
	var brief: String = HouseholdCharacter.describe_briefly(household)
	if brief != "":
		muted.append(sentence(brief))
	# In the list a family is its work, the one thing that presses on it, and its temper; the rest opens with a click.
	var speaks: String = QuarterHouses.describe(city, household)
	if not focused:
		lines = [lines[0], get_pressing(city, household, wants)]
	if speaks != "":
		lines.append(speaks)
	var card: Dictionary = {"kind": "card", "title": city.get_household_label(household.id), "tag": "%d %s" % [household.total_population, "person" if household.total_population == 1 else "people"], "lines": lines, "muted": muted, "selected": focused, "action": {"action": "focus_household", "household": household.id}}
	if tone != "":
		card["tone"] = tone
	if focused:
		muted.append_array(get_detail_lines(city, household))
		card["buttons"] = get_detail_buttons(city, household)
		card["columns"] = 2
	return card

# The one thing to know about a family today.
static func get_pressing(city: City, household: Household, wants: String) -> String:
	if HouseholdMigration.is_considering_departure(household):
		return "Thinking of leaving: its hardship is near what it will endure"
	if FamilyDevelopment.is_home_site_blocked(city, household):
		return "Cannot build a home: " + household.home_site_obstacle
	if household.housing_status == Household.RESIDENCE_UNSHELTERED:
		return "Home: " + describe_home(city, household)
	if wants != "":
		return "Wants " + wants
	if HomeLadder.is_on(city):
		return HomeLadder.describe(household)
	return "Content" if household.contentment > 0 else "Home: " + describe_home(city, household)

static func sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

static func get_calling(household: Household) -> String:
	var names: Array[String] = []
	for calling in household.values.get(CultureValues.CATEGORY_CALLING, []):
		names.append(CultureValues.get_display_name(calling))
	return ", ".join(names)

# What the family is doing today, as the town records it.
static func describe_now(city: City, household: Household) -> String:
	if city.defense.called_household_ids.has(household.id):
		return "called up to the militia"
	if city.defense.drilling_household_ids.has(household.id):
		return "at drill"
	if household.is_laid_up():
		return "laid up: %s" % WarWounds.describe(household)
	for project: ConstructionProject in city.construction.projects:
		if project.crew_household_ids.has(household.id) and city.construction.builders_today.has(household.id):
			var what: String = ConstructionDisplayHelper.get_project_title(city, project).to_lower()
			return ("helping build " if city.construction.spare_time_today.has(household.id) else "building ") + what
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		return "works its %s%s%s" % [LineSpecialties.get_building_name(city, holding).to_lower(), ", long days" if household.long_days else "", "" if household.wounds.is_empty() else ", short-handed (%s)" % WarWounds.describe(household)]
	return "no work of its own yet"

static func describe_home(city: City, household: Household) -> String:
	match household.housing_status:
		Household.RESIDENCE_HOUSED:
			if city.is_household_in_rough_housing(household):
				return "a hut (rough shelter)"
			return "its own house"
		Household.RESIDENCE_TEMPORARY:
			return "temporary shelter"
	return "no shelter"

# The focused family's reasons and history, newest decision first.
static func get_detail_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	var origin: String = WorldTowns.get_origin(city, household)
	if origin != "":
		lines.append("It came %s." % origin)
	var today: int = city.construction.day
	if household.initiative_note != "" and FamilyDevelopment.is_note_current(city, household, household.initiative_note):
		lines.append("Decided (%s): %s" % [SidebarOverviewPage.days_ago(today - household.initiative_day), household.initiative_note])
	if household.home_site_note != "" and household.home_site_note != household.initiative_note and FamilyDevelopment.is_note_current(city, household, household.home_site_note):
		lines.append("Home site (%s): %s" % [SidebarOverviewPage.days_ago(today - household.home_site_day), household.home_site_note])
	if household.work_review_note != "" and household.work_review_note != household.initiative_note:
		lines.append("Its work (%s): %s" % [SidebarOverviewPage.days_ago(today - household.work_review_note_day), household.work_review_note])
	if HouseholdEconomy.is_on(city):
		var search: String = FoodSearch.describe(city, household)
		if search != "":
			lines.append(search)
		var hired: String = HiredHands.describe(city, household)
		if hired != "":
			lines.append(hired)
		var debts: String = FamilyDebts.describe(city, household)
		if debts != "":
			lines.append(debts)
		if household.economy_note != "":
			lines.append("Its time (%s): %s" % [SidebarOverviewPage.days_ago(today - household.economy_note_day), household.economy_note])
		if household.larder > 0.5 or household.larder_target_days > 0:
			lines.append("Larder: %d days of its food. %s" % [floori(HouseholdEconomy.get_larder_days(household)), household.larder_note])
		var known: Array[String] = []
		var trades: Array = household.proficiency.keys()
		trades.sort_custom(func(a: String, b: String) -> bool: return float(household.proficiency[a]) > float(household.proficiency[b]))
		for trade: String in trades.slice(0, 3):
			known.append("%s (%s)" % [FamilyInitiative.describe_type(trade, false), HouseholdEconomy.describe_level(float(household.proficiency[trade]))])
		if not known.is_empty():
			lines.append("Knows: " + ", ".join(known))
	if TownBattle.is_on(city) and MilitarySkill.describe(city, household) != "":
		lines.append("In a fight: " + MilitarySkill.describe(city, household))
	if TownBattle.is_on(city) and WarCulture.describe(household) != "":
		lines.append("How it fights: " + WarCulture.describe(household))
	if city.influence.enabled:
		var outlook: Dictionary = FamilyInitiative.predict_improvement(city, household, true)
		if str(outlook["outlook"]) != "":
			var reasons: Array = outlook["reasons"]
			lines.append("If investment were put first: %s%s" % [outlook["outlook"], " (" + "; ".join(reasons) + ")" if not reasons.is_empty() else ""])
		if city.influence.priority != CommunityPriority.NONE:
			var view: Dictionary = CommunityPriority.get_view(city, household, city.influence.priority)
			var view_reasons: Array = FamilyInitiative.get_reasons(view["terms"], view["stance"] != CommunityPriority.OPPOSES and float(view["score"]) > 0.0)
			lines.append("On %s first: %s%s" % [CommunityPriority.PHRASES[city.influence.priority], view["stance"], " (" + "; ".join(view_reasons) + ")" if not view_reasons.is_empty() else ""])
	if city.social.enabled and not city.social.wisdoms.is_empty():
		var takes: Array[String] = []
		for wisdom: String in city.social.wisdoms:
			var view: Dictionary = GuidingWisdom.get_view(household, wisdom)
			takes.append("%s %s" % [view["stance"], GuidingWisdom.NAMES[wisdom]])
		lines.append("The town's wisdom: it " + "; ".join(takes))
	lines.append_array(HouseholdRosterHelper.get_card_lines(city, household))
	var defining: Array[String] = []
	for value_id: String in city.get_household_defining_values(household):
		defining.append(CultureValues.get_display_name(value_id))
	if not defining.is_empty():
		lines.append("Holds to: " + ", ".join(defining))
	if household.wood_plan == FamilyWood.HAVE:
		lines.append(FamilyWood.get_family_line(city, household))
	lines.append_array(WinterOptions.get_home_lines(city, household))
	if TownRelease.is_on(city):
		var stance: String = TownRelease.get_stance(city, household)
		lines.append("The common stores: %s%s." % [str(TownRelease.STANCE_NAMES[stance]).to_lower() if stance != TownRelease.ORDINARY else "uses its own first, the community's for the rest", "; has taken from them on %d days" % household.stores_taken_days if household.stores_taken_days > 0 else ""])
	var came_with: String = FoundingCompany.describe_family(city, household)
	if came_with != "":
		lines.append(came_with)
	if household.prepared_trade != "":
		lines.append("Came prepared for %s." % FoundingPreparation.get_trade_name(household.prepared_trade))
	if household.kept_at_work:
		lines.append("The town keeps it at its work: in a shortage the store feeds it before the others.")
	var line: Array[String] = FamilyLines.get_card_lines(city, household)
	lines.append_array(line)
	lines.append_array(HouseholdLifecycleDisplayHelper.get_lifecycle_lines(household, city).filter(func(text: String) -> bool: return line.is_empty() or not text.begins_with("Lineage: ")))
	return lines

static func get_detail_buttons(city: City, household: Household) -> Array:
	var buttons: Array = []
	if household.residence_building_id >= 0 and household.residence_building_id < city.buildings.size() and city.buildings[household.residence_building_id].is_house():
		buttons.append({"text": "Show on map", "action": {"action": "select_household", "household": household.id, "focus_camera": true}})
	if city.influence.enabled and FamilyInitiative.get_holding(city, household) != null:
		buttons.append({"text": "Kept at its work: %s" % ("yes" if household.kept_at_work else "no"), "toggle": true, "active": household.kept_at_work, "action": {"action": "set_kept_at_work", "household": household.id, "on": not household.kept_at_work}})
	if TownCompact.is_set(city) and TownFuel.is_on(city):
		var gift: int = WinterOptions.get_gift_amount(city, household)
		buttons.append({"text": "Give firewood (%d)" % gift, "enabled": gift > 0 and TownLedger.get_community(city, "wood") > 0, "action": {"action": "give_wood", "household": household.id}})
	buttons.append({"text": "Close", "action": {"action": "focus_household", "household": household.id}})
	return buttons
