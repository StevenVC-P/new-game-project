class_name SidebarFamiliesPage
extends RefCounted

# The town's families (docs/TOWN_UI.md): a list to read down, one family three lines tall, and one family's own page in
# its place when it is opened. Past GROUPED_FROM families nobody reads a list: who needs the player comes first, then the
# houses that count for something (HouseInfluence), everyone in tables (TownDemographics.get_tables), the families folded by
# their work, and each quarter. A family's page says who they are, what they do and why, what stands between them and a settled
# home, and what the player can do for them; the rest is folded under names.
# Reasons come only from what the simulation recorded (FamilyInitiative's notes and reasons, TownSocial's notes,
# memories, ties); where it records none, the page says nothing. Reads the town and changes nothing.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

const DEFAULT_ROSTER: Dictionary = {"search": "", "filter": "all", "sort": "need"}
const FILTERS: Array[Dictionary] = [
	{"id": "all", "text": "All"},
	{"id": "trouble", "text": "In trouble"},
	{"id": "homeless", "text": "No house"},
	{"id": "idle", "text": "No work"},
]
const SORTS: Array[Dictionary] = [
	{"id": "need", "text": "Most pressing"},
	{"id": "name", "text": "Name"},
	{"id": "work", "text": "Work"},
	{"id": "size", "text": "Size"},
]
# A list this short is read at a glance and needs no tools.
const TOOLS_FROM: int = 5
# From this many the page is by groups (owner, 2026-12-29: "when towns are significantly bigger").
const GROUPED_FROM: int = 13
# As many as are shown of those in need before the rest are folded.
const NEEDS_SHOWN: int = 5
const NO_WORK: String = "~"

# What a family at each work does, in words that don't need the building's name explained.
const DOES: Dictionary = {
	"farm": "grows food", "fisher": "catches fish", "hunter": "hunts for food", "herder": "keeps sheep for wool",
	"woodcutter": "cuts wood", "toolmaker": "makes tools from wood", "quarry": "cuts stone", "stonecutter": "dresses stone",
	"brickworks": "makes bricks", "carver": "carves household goods", "weaver": "weaves cloth", "potter": "makes pots",
	"collier": "burns charcoal", "mine": "digs ore", "bloomery": "smelts iron",
}

static func build(context: Dictionary) -> Array:
	var city: City = context["city"]
	var household: Household = city.get_household_by_id(int(context.get("focused_household_id", -1)))
	var roster: Dictionary = context.get("roster", DEFAULT_ROSTER)
	if household != null:
		return [get_pager(city, household, roster)] + get_household_blocks(city, household)
	return get_roster_blocks(city, roster, context.get("typing", false))

# --- The list -------------------------------------------------------------------------------------

static func get_roster_blocks(city: City, roster: Dictionary, typing: bool = false) -> Array:
	if is_grouped(city):
		return get_grouped_blocks(city, roster, typing)
	var blocks: Array = [SidebarPurpose.get_block(city, "families")]
	var everyone: Dictionary = TownDemographics.get_card(city)
	if not everyone.is_empty():
		blocks.append(everyone)
	blocks.append_array(NewcomerCards.get_blocks(city))
	var listed: Array[Household] = get_listed(city, roster)
	var note: String = "%d families" % city.households.size() if listed.size() == city.households.size() else "%d of %d" % [listed.size(), city.households.size()]
	blocks.append({"kind": "heading", "text": "Families", "note": note})
	if city.households.is_empty():
		blocks.append({"kind": "text", "text": "No families live here."})
		return blocks
	if city.households.size() >= TOOLS_FROM:
		blocks.append_array(get_tools(roster, typing))
	blocks.append_array(get_flat_list(city, roster, listed))
	return blocks

static func get_tools(roster: Dictionary, typing: bool, first_order: String = "Most pressing") -> Array:
	var sorts: Array = SORTS.map(func(sort: Dictionary) -> Dictionary: return sort if sort["id"] != "need" else {"id": "need", "text": first_order})
	return [
		{"kind": "search", "text": roster["search"], "typing": typing, "hint": "Find a family by name"},
		{"kind": "buttons", "columns": 4, "items": FILTERS.map(func(filter: Dictionary) -> Dictionary: return {"text": filter["text"], "active": roster["filter"] == filter["id"], "action": {"action": "roster", "do": "filter", "to": filter["id"]}})},
		{"kind": "expander", "id": "families_sort", "title": "In order of: %s" % str(sorts.filter(func(sort: Dictionary) -> bool: return sort["id"] == roster["sort"])[0]["text"]).to_lower(), "blocks": [{"kind": "buttons", "columns": 2, "items": sorts.map(func(sort: Dictionary) -> Dictionary: return {"text": sort["text"], "active": roster["sort"] == sort["id"], "action": {"action": "roster", "do": "sort", "to": sort["id"]}})}]},
	]

static func get_flat_list(city: City, roster: Dictionary, listed: Array[Household]) -> Array:
	var blocks: Array = []
	if listed.is_empty():
		blocks.append({"kind": "text", "text": describe_none(roster)})
	if str(roster["search"]) != "" or str(roster["filter"]) != "all":
		blocks.append({"kind": "buttons", "items": [{"text": "Show every family", "action": {"action": "roster", "do": "clear"}}]})
	for household: Household in listed:
		blocks.append(get_row(city, household))
	return blocks

# --- A town too large for a list ------------------------------------------------------------------

static func is_grouped(city: City) -> bool:
	return city.households.size() >= GROUPED_FROM or TownQuarters.get_families(city) > 0

static func get_grouped_blocks(city: City, roster: Dictionary, typing: bool) -> Array:
	var blocks: Array = [SidebarPurpose.get_block(city, "families")]
	var needs: Array[Household] = city.households.filter(func(household: Household) -> bool: return get_need(city, household) > 0)
	needs.sort_custom(func(a: Household, b: Household) -> bool: return get_need(city, a) > get_need(city, b) or (get_need(city, a) == get_need(city, b) and a.id < b.id))
	blocks.append({"kind": "heading", "text": "Needs you", "note": str(needs.size()) if not needs.is_empty() else ""})
	if city.resources["food_shortage"] == true:
		blocks.append({"kind": "text", "text": "The common store is out of food.", "tone": SP.TONE_ALERT})
	elif needs.is_empty():
		blocks.append({"kind": "text", "text": "No family is in trouble, and none is waiting for an answer."})
	for household: Household in needs.slice(0, NEEDS_SHOWN):
		blocks.append(get_need_row(city, household))
	if needs.size() > NEEDS_SHOWN:
		blocks.append({"kind": "expander", "id": "families_needs", "title": "%d more" % (needs.size() - NEEDS_SHOWN), "blocks": needs.slice(NEEDS_SHOWN).map(func(household: Household) -> Dictionary: return get_need_row(city, household))})
	blocks.append_array(HouseInfluence.get_blocks(city))
	blocks.append_array(NewcomerCards.get_blocks(city))
	blocks.append({"kind": "heading", "text": "Who lives here", "note": "%s families, %s people" % [TownLenses.thousands(TownQuarters.get_town_families(city)), TownLenses.thousands(TownQuarters.get_town_people(city))]})
	for table: Dictionary in TownDemographics.get_tables(city):
		blocks.append({"kind": "expander", "id": table["id"], "title": table["title"], "blocks": table["blocks"]})
	var is_city: bool = TownQuarters.get_families(city) > 0
	var listed: Array[Household] = get_listed(city, roster)
	blocks.append({"kind": "heading", "text": "Families of the old town" if is_city else "Families", "note": "%d by name" % listed.size() if listed.size() == city.households.size() else "%d of %d" % [listed.size(), city.households.size()]})
	blocks.append_array(get_tools(roster, typing, "Their work, in groups"))
	if str(roster["search"]) != "" or str(roster["filter"]) != "all" or str(roster["sort"]) != "need":
		blocks.append_array(get_flat_list(city, roster, listed))
	else:
		var groups: Dictionary = get_groups(city)
		for group: String in groups:
			var members: Array = groups[group]
			var in_need: int = members.filter(func(household: Household) -> bool: return get_need(city, household) > 0).size()
			blocks.append({"kind": "expander", "id": "families_at_" + group, "title": "%s: %s%s" % ["No work of their own" if group == NO_WORK else sentence(TownQuarters.NAMES[group]), count_families(members.size()), ", %d in need" % in_need if in_need > 0 else ""], "blocks": members.map(func(household: Household) -> Dictionary: return get_short_row(city, household))})
	if is_city:
		blocks.append({"kind": "heading", "text": "The quarters", "note": count_families(TownQuarters.get_families(city))})
		blocks.append({"kind": "text", "text": "Too many to know by name: each is counted by what its people do and believe. A family that comes to stand for one takes a house in the old town.", "muted": true})
		for quarter: Dictionary in TownQuarters.get_list(city):
			blocks.append(get_quarter_block(city, quarter))
	return blocks

static func count_families(count: int) -> String:
	return "1 family" if count == 1 else "%s families" % TownLenses.thousands(count)

# What a family itself needs of the player: 3 it thinks of leaving, 2 it has no shelter or went hungry today, 1 it waits for an
# answer, 0 nothing. An empty common store is everyone's trouble, and is said once for all of them.
static func get_need(city: City, household: Household) -> int:
	if HouseholdMigration.is_considering_departure(household):
		return 3
	if household.housing_status == Household.RESIDENCE_UNSHELTERED or household.short_today:
		return 2
	return 1 if city.petitions.any(func(petition: Dictionary) -> bool: return int(petition.get("household", -1)) == household.id) else 0

static func get_need_row(city: City, household: Household) -> Dictionary:
	var row: Dictionary = get_row(city, household)
	if get_need(city, household) == 1:
		row["line"] = "Has asked something of you (Overview)"
		row["tone"] = SP.TONE_INFO
	return row

# {livelihood: its families, those in need first}, the largest first and those without work last.
static func get_groups(city: City) -> Dictionary:
	var found: Dictionary = {}
	for household: Household in city.households:
		(found.get_or_add(NO_WORK if FamilyInitiative.get_holding(city, household) == null else TownQuarters.get_livelihood(city, household), []) as Array).append(household)
	var names: Array = found.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return b == NO_WORK and a != NO_WORK or (a == NO_WORK) == (b == NO_WORK) and (found[a].size() > found[b].size() or found[a].size() == found[b].size() and a < b))
	var groups: Dictionary = {}
	for name: String in names:
		(found[name] as Array).sort_custom(func(a: Household, b: Household) -> bool: return get_need(city, a) > get_need(city, b) or (get_need(city, a) == get_need(city, b) and a.id < b.id))
		groups[name] = found[name]
	return groups

# One line for one family: who, and the one thing to know.
static func get_short_row(city: City, household: Household) -> Dictionary:
	var pressing: Dictionary = get_pressing(city, household)
	var says: String = HomeLadder.NAMES[clampi(household.ladder_rung, 0, 2)] if str(pressing["tone"]) == SP.TONE_NEUTRAL and HomeLadder.is_on(city) else str(pressing["text"])
	return {"kind": "row", "label": city.get_household_label(household.id), "value": says, "tone": pressing["tone"], "action": {"action": "focus_household", "household": household.id}}

static func get_quarter_block(city: City, quarter: Dictionary) -> Dictionary:
	var families: int = int(TownQuarters.count_quarter(quarter)["families"])
	var card: Dictionary = TownQuarters.get_card(city, quarter)
	var blocks: Array = []
	for line: String in card["lines"]:
		blocks.append({"kind": "text", "text": line})
	var voice: Household = QuarterHouses.get_voice(city, quarter)
	if voice != null:
		blocks.append({"kind": "row", "label": city.get_household_label(voice.id), "value": "speaks for them", "action": {"action": "focus_household", "household": voice.id}})
	var work: Array = []
	var origins: Dictionary = {}
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var here: int = TownQuarters.count_families(cohort)
		if here == 0:
			continue
		work.append([here, "%s, %s" % [TownDemographics.tell(here, families), HouseholdEconomy.describe_level(float(cohort["skill"]) / float(here))], sentence(TownQuarters.NAMES[livelihood])])
		var places: Dictionary = TownOrigins.read(cohort, here)
		for place: String in places:
			TownDemographics.add(origins, place, places[place])
	work.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[2] < b[2])
	if families > 0:
		blocks.append({"kind": "shares", "items": work.map(func(row: Array) -> Dictionary: return TownDemographics.make_share(row[2], row[0], families, row[1]))})
		blocks.append({"kind": "text", "text": "Where their homes come from:"})
		blocks.append({"kind": "shares", "items": TownDemographics.rank(origins).slice(0, 4).map(func(row: Array) -> Dictionary: return TownDemographics.make_share(TownOrigins.name_place(row[0]), row[1], families))})
	return {"kind": "expander", "id": "families_quarter_%d" % int(quarter["id"]), "title": "%s: %s%s" % [quarter["name"], count_families(families), ", in trouble" if str(card["tone"]) != "" else ""], "blocks": blocks}

static func describe_none(roster: Dictionary) -> String:
	if str(roster["search"]) != "":
		return "No family%s is called \"%s\"." % ["" if str(roster["filter"]) == "all" else " shown here", roster["search"]]
	return {"trouble": "No family is in trouble.", "homeless": "Every family has a house.", "idle": "Every family has work of its own."}.get(roster["filter"], "No families to show.")

# The families as the player has them listed: the order the page before and after goes by.
static func get_listed(city: City, roster: Dictionary) -> Array[Household]:
	var sought: String = str(roster["search"]).strip_edges().to_lower()
	var listed: Array[Household] = []
	for household: Household in city.households:
		if sought != "" and not city.get_household_label(household.id).to_lower().contains(sought):
			continue
		match str(roster["filter"]):
			"trouble":
				if get_trouble(city, household) == 0:
					continue
			"homeless":
				if household.housing_status == Household.RESIDENCE_HOUSED:
					continue
			"idle":
				if FamilyInitiative.get_holding(city, household) != null:
					continue
		listed.append(household)
	# Worked out once a family, not once a comparison.
	var keys: Dictionary = {}
	var order: Array[Household] = []
	if str(roster["sort"]) == "need" and is_grouped(city):
		# As the page has them: those in need, then group by group.
		for members: Array in get_groups(city).values():
			order.append_array(members)
	for household: Household in listed:
		match str(roster["sort"]):
			"name":
				keys[household.id] = city.get_household_label(household.id)
			"work":
				keys[household.id] = get_work_name(city, household)
			"size":
				keys[household.id] = -household.total_population
			_:
				keys[household.id] = -get_trouble(city, household) if order.is_empty() else order.find(household) - get_need(city, household) * city.households.size()
	listed.sort_custom(func(a: Household, b: Household) -> bool: return keys[a.id] < keys[b.id] or (keys[a.id] == keys[b.id] and a.id < b.id))
	return listed

# 2: thinking of leaving; 1: without shelter or going hungry; 0: otherwise.
static func get_trouble(city: City, household: Household) -> int:
	if HouseholdMigration.is_considering_departure(household):
		return 2
	if household.housing_status == Household.RESIDENCE_UNSHELTERED or city.resources["food_shortage"] == true:
		return 1
	return 0

static func get_row(city: City, household: Household) -> Dictionary:
	var pressing: Dictionary = get_pressing(city, household)
	return {"kind": "family", "face": FamilyFaces.get_town_face(city, household), "title": city.get_household_label(household.id), "tag": count_people(household), "work": sentence(describe_now(city, household)), "line": pressing["text"], "tone": pressing["tone"], "action": {"action": "focus_household", "household": household.id}}

static func count_people(household: Household) -> String:
	return "1 person" if household.total_population == 1 else "%d people" % household.total_population

# The one thing to know about a family today.
static func get_pressing(city: City, household: Household) -> Dictionary:
	if HouseholdMigration.is_considering_departure(household):
		return {"text": "Thinking of leaving", "tone": SP.TONE_ALERT}
	if household.housing_status == Household.RESIDENCE_UNSHELTERED:
		return {"text": "No shelter", "tone": SP.TONE_ALERT}
	if household.short_today:
		return {"text": "Going hungry", "tone": SP.TONE_ALERT}
	if city.resources["food_shortage"] == true:
		return {"text": "The common store is out of food", "tone": SP.TONE_CAUTION}
	if household.cold_today:
		return {"text": "Its hearth is cold", "tone": SP.TONE_CAUTION}
	if FamilyDevelopment.is_home_site_blocked(city, household):
		return {"text": "Cannot build a home: " + household.home_site_obstacle, "tone": SP.TONE_CAUTION}
	if household.housing_status != Household.RESIDENCE_HOUSED:
		return {"text": "Lives in a tent", "tone": SP.TONE_CAUTION}
	var wants: String = FamilyAmbitions.describe(city, household)
	if wants != "":
		return {"text": "Wants " + wants, "tone": SP.TONE_INFO}
	if HomeLadder.is_on(city):
		return {"text": HomeLadder.describe(household), "tone": SP.TONE_NEUTRAL}
	return {"text": "Content" if household.contentment > 0 else "Lives in " + describe_home(city, household), "tone": SP.TONE_GOOD if household.contentment > 0 else SP.TONE_NEUTRAL}

static func sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

static func get_calling(household: Household) -> String:
	var names: Array[String] = []
	for calling in household.values.get(CultureValues.CATEGORY_CALLING, []):
		names.append(CultureValues.get_display_name(calling))
	return ", ".join(names)

static func get_work_name(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return "~" if holding == null else LineSpecialties.get_building_name(city, holding)

# "cuts wood by hand", or "" for work that has no plain word.
static func describe_making(building: Building) -> String:
	var does: String = str(DOES.get(BuildingTiers.get_base_type(building.type), ""))
	return does + (" by hand" if does != "" and BuildingTiers.TIER0_TO_TIER1.has(building.type) else "")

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
			# The work in small letters, but not the family it is for.
			var titled: String = ConstructionDisplayHelper.get_project_title(city, project)
			var plain: String = TownConstruction.get_display_name(project)
			var what: String = plain.to_lower() + titled.trim_prefix(plain)
			return ("helping build " if city.construction.spare_time_today.has(household.id) else "building ") + what
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		return "no work of its own yet"
	var making: String = describe_making(holding)
	var place: String = LineSpecialties.get_building_name(city, holding).to_lower()
	return "%s%s%s" % [making + ", at its " + place if making != "" else "works its " + place, ", long days" if household.long_days else "", "" if household.wounds.is_empty() else ", short-handed (%s)" % WarWounds.describe(household)]

static func describe_home(city: City, household: Household) -> String:
	match household.housing_status:
		Household.RESIDENCE_HOUSED:
			if city.is_household_in_rough_housing(household):
				return "a hut, not yet a house"
			return "its own house"
		Household.RESIDENCE_TEMPORARY:
			return "a tent, for now"
	return "no shelter"

# --- One family -----------------------------------------------------------------------------------

static func get_pager(city: City, household: Household, roster: Dictionary) -> Dictionary:
	var listed: Array[Household] = get_listed(city, roster)
	if not listed.has(household):
		# Opened from the map while the list leaves it out.
		listed = get_listed(city, DEFAULT_ROSTER)
	var at: int = listed.find(household)
	var pager: Dictionary = {"kind": "pager", "at": "%d of %d" % [at + 1, listed.size()], "back": {"action": "focus_household", "household": household.id}}
	if at > 0:
		pager["previous"] = {"action": "focus_household", "household": listed[at - 1].id}
	if at < listed.size() - 1:
		pager["next"] = {"action": "focus_household", "household": listed[at + 1].id}
	return pager

static func get_household_blocks(city: City, household: Household) -> Array:
	var who: Array[String] = [count_people(household)]
	who.append(str(LIFE_STAGES.get(household.lifecycle_stage, "")))
	var calling: String = get_calling(household)
	var blocks: Array = [{"kind": "portrait", "face": FamilyFaces.get_town_face(city, household), "title": city.get_household_label(household.id), "lines": who.filter(func(line: String) -> bool: return line != ""), "spoken": calling}]
	var house: String = HouseInfluence.describe_family(city, household)
	if house != "":
		blocks.append({"kind": "text", "text": house})
	var speaks: String = QuarterHouses.describe(city, household)
	if speaks != "":
		blocks.append({"kind": "text", "text": speaks})
	var pressing: Dictionary = get_pressing(city, household)
	if str(pressing["tone"]) == SP.TONE_ALERT:
		blocks.append({"kind": "text", "text": "Its hardship is near what it will endure, and then it goes." if get_trouble(city, household) == 2 else str(pressing["text"]) + ".", "tone": SP.TONE_ALERT})
	var knows_you: bool = FamilyFavours.is_on(city)
	if knows_you:
		blocks.append(FamilyBonds.get_ways_block(household))
		blocks.append(FamilyBonds.get_regard_block(city, household))
	blocks.append({"kind": "facts", "items": get_facts(city, household)})
	if knows_you:
		blocks.append_array(FamilyBonds.get_bond_blocks(city, household))
		blocks.append_array(FamilyBonds.get_ask_blocks(city, household))
	var buttons: Array = FamilyBonds.get_favour_buttons(city, household) + get_detail_buttons(city, household)
	if not buttons.is_empty():
		blocks.append({"kind": "heading", "text": "What you can do for them"})
		blocks.append({"kind": "buttons", "items": buttons})
	blocks.append_array(get_reason_blocks(city, household))
	if HomeLadder.is_on(city):
		blocks.append(get_settling_card(city, household))
	blocks.append({"kind": "heading", "text": "More about them"})
	for section: Dictionary in get_sections(city, household):
		blocks.append({"kind": "section", "id": "family_" + str(section["id"]), "title": section["title"], "blocks": (section["lines"] as Array).map(func(line: String) -> Dictionary: return {"kind": "text", "text": line})})
	return blocks

const LIFE_STAGES: Dictionary = {
	Household.LIFECYCLE_NEWLYWED: "Newlyweds",
	Household.LIFECYCLE_YOUNG_FAMILY: "A young family",
	Household.LIFECYCLE_ESTABLISHED_FAMILY: "A grown family",
	Household.LIFECYCLE_MATURE_FAMILY: "Parents of grown children",
	Household.LIFECYCLE_OLD_COUPLE: "An old couple",
}

# Work and home, each a way to its place on the map.
static func get_facts(city: City, household: Household) -> Array:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	var work: Dictionary = {"icon": "axe", "label": "Work", "value": sentence(describe_now(city, household))}
	if holding != null:
		work["action"] = {"action": "look_at_family", "household": household.id, "what": "work"}
		work["hint"] = "See it"
	else:
		work["detail"] = "It looks for work by itself, weighing what it believes, what it knows and what the town lacks."
	var home: Dictionary = {"icon": "house" if household.housing_status == Household.RESIDENCE_HOUSED else "tent", "label": "Home", "value": sentence(describe_home(city, household)), "action": {"action": "look_at_family", "household": household.id, "what": "home"}, "hint": "See it"}
	if FamilyDevelopment.is_home_site_blocked(city, household):
		home["detail"] = "Cannot build: " + household.home_site_obstacle
	elif household.housing_status != Household.RESIDENCE_HOUSED:
		home["detail"] = "Build them one, or they ask you where to build their own." if FounderBuilds.is_on(city) else "It builds a house itself, on land you open for homes, once it has timber."
	var facts: Array = [work, home]
	var wants: String = FamilyAmbitions.describe(city, household)
	if wants != "":
		facts.append({"icon": "candle", "label": "Hopes", "value": "Wants " + wants})
	return facts

# A decision as the simulation wrote it down, "Took up a farm (reason; reason)", taken apart. Two of its rules can both
# notice that nobody cuts wood; that is one reason, said once.
static func read_note(note: String) -> Dictionary:
	# "Thought of a snare line (what drew it), but keeps its farm (why)": what it did is both halves, and the reasons are for staying.
	var turns: int = note.find("), but ")
	if turns >= 0:
		var drawn: int = note.find(" (")
		var stays: Dictionary = read_note(note.left(drawn) + note.substr(turns + 1))
		stays["reasons"].append_array(Array(note.substr(drawn + 2, turns - drawn - 2).split("; ", false)).map(func(reason: String) -> String: return "what drew it: " + reason))
		return stays
	var opens: int = note.find(" (")
	if opens < 0 or not note.ends_with(")"):
		return {"did": note, "reasons": []}
	var reasons: Array = Array(note.substr(opens + 2, note.length() - opens - 3).split("; ", false))
	if reasons.any(func(reason: String) -> bool: return reason.contains("no one here makes any")):
		reasons = reasons.filter(func(reason: String) -> bool: return not reason in ["no one cuts wood", "tools are running out, and no one makes any", "no one makes tools"])
	return {"did": note.left(opens), "reasons": reasons}

const WORK_DECISIONS: Array[String] = ["Took up", "Took over", "Keeps to", "Improving", "Making its"]

# Its latest decision, with the reasons it had on the day; the state of things now stands apart, because it may have changed.
static func get_reason_blocks(city: City, household: Household) -> Array:
	var today: int = city.construction.day
	var notes: Array = []
	if household.initiative_note != "" and FamilyDevelopment.is_note_current(city, household, household.initiative_note):
		notes.append([household.initiative_note, household.initiative_day])
	if household.work_review_note != "" and household.work_review_note != household.initiative_note:
		notes.append([household.work_review_note, household.work_review_note_day])
	if household.home_site_note != "" and household.home_site_note != household.initiative_note and FamilyDevelopment.is_note_current(city, household, household.home_site_note):
		notes.append([household.home_site_note, household.home_site_day])
	notes.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	var blocks: Array = []
	for index: int in range(notes.size()):
		var read: Dictionary = read_note(notes[index][0])
		var about_work: bool = WORK_DECISIONS.any(func(start: String) -> bool: return str(read["did"]).begins_with(start))
		var reasons: Array = read["reasons"]
		var card: Dictionary = {"kind": "card", "title": "Why this work?" if about_work else "What it decided", "tag": SettlementStage.format_day(city, int(notes[index][1])).to_lower(), "lines": [str(read["did"]) + "."], "muted": []}
		if not reasons.is_empty():
			(card["lines"] as Array).append("Mostly because " + str(reasons[0]) + ".")
		if reasons.size() > 1:
			card["more"] = {"id": "family_why_%d" % index, "title": "Its other reasons that day", "lines": reasons.slice(1).map(sentence)}
		var now: String = describe_need_now(city, household) if about_work else ""
		if now != "":
			card["muted"] = [now]
		blocks.append(card)
	return blocks

# How the town stands today for what the family makes: not why it chose, which was another day.
static func describe_need_now(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		return ""
	var good: String = str((EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(holding.type), {}) as Dictionary).get("output", ""))
	if good == "":
		return ""
	var others: int = city.buildings.filter(func(building: Building) -> bool: return building != holding and building.assigned_household_id >= 0 and str((EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(building.type), {}) as Dictionary).get("output", "")) == good).size()
	return "Today the town holds %d %s, and %s." % [int(city.resources.get(good, 0)), GoodsNeedBucketHelper.get_good_display_name(good).to_lower(), "nobody else brings it in" if others == 0 else "1 other family brings it in" if others == 1 else "%d other families bring it in" % others]

# What stands between a home and the next rung: what it has now, and apart from that how long it has kept it up.
static func get_settling_card(city: City, household: Household) -> Dictionary:
	var rung: int = household.ladder_rung
	if rung >= HomeLadder.PROSPEROUS:
		var short: Array[String] = HomeLadder.get_shown_missing(household)
		return {"kind": "card", "title": "Prosperous", "lines": ["It lives as well as a family here can." if short.is_empty() else "It is slipping, and lacks:"], "checks": short.map(func(need: String) -> Dictionary: return {"text": sentence(HomeLadder.NEED_NAMES[need]), "done": false, "answer": HomeLadder.get_answer(city, need)})}
	var next: String = HomeLadder.NAMES[rung + 1].to_lower()
	var card: Dictionary = {"kind": "card", "title": "Settling in", "tag": HomeLadder.NAMES[rung].to_lower(), "progress": {"done": household.ladder_ready_months, "of": EconomyBalance.LADDER_RISE_MONTHS, "text": "%d of %d months kept up" % [household.ladder_ready_months, EconomyBalance.LADDER_RISE_MONTHS]}}
	if not HomeLadder.is_judged(household):
		card["lines"] = ["To be %s, a home must have all of these for %d months:" % [next, EconomyBalance.LADDER_RISE_MONTHS]]
		card["checks"] = (HomeLadder.NEEDS[rung + 1] as Array).map(func(need: String) -> Dictionary: return {"text": sentence(HomeLadder.NEED_NAMES[need]), "done": false})
		card["muted"] = ["They have only just arrived; the first days will tell."]
		return card
	var missing: Array[String] = HomeLadder.get_shown_missing(household)
	card["lines"] = ["It has all it needs to be %s, and must keep it up." % next if missing.is_empty() else "To be %s, a home must have all of these for %d months:" % [next, EconomyBalance.LADDER_RISE_MONTHS]]
	card["checks"] = (HomeLadder.NEEDS[rung + 1] as Array).map(func(need: String) -> Dictionary: return {"text": sentence(HomeLadder.NEED_NAMES[need]), "done": not missing.has(need), "answer": HomeLadder.get_answer(city, need) if missing.has(need) else ""})
	return card

# What the player can do for this family, each with what it changes.
static func get_detail_buttons(city: City, household: Household) -> Array:
	var buttons: Array = []
	if city.influence.enabled and FamilyInitiative.get_holding(city, household) != null:
		buttons.append({"text": "Keep at its work", "toggle": true, "active": household.kept_at_work, "detail": "In a shortage the store feeds them first, and everyone else after." if FamilyFavours.is_on(city) else "When food runs short the store feeds it before the others, so hunger is less likely to drive it to other work. The others eat after it. You can take this back at any time.", "action": {"action": "set_kept_at_work", "household": household.id, "on": not household.kept_at_work}})
	if TownCompact.is_set(city) and TownFuel.is_on(city):
		var wanted: int = WinterOptions.get_gift_amount(city, household)
		var held: int = TownLedger.get_community(city, "wood")
		var gift: int = mini(wanted, held)
		var detail: String = "It needs no firewood at this time of year."
		if wanted <= 0 and FamilyFavours.is_on(city):
			return buttons
		if wanted > 0:
			detail = "The community's store has no wood to give." if held <= 0 else "From the community's %d wood into its own: %s. The other families will have their view of it." % [held, "%d days of its hearth" % EconomyBalance.WINTER_GIFT_DAYS if gift == wanted else "all there is, of the %d it would burn in %d days" % [wanted, EconomyBalance.WINTER_GIFT_DAYS]]
		buttons.append({"text": "Give firewood (%d)" % gift, "detail": detail, "enabled": gift > 0, "action": {"action": "give_wood", "household": household.id}})
	return buttons

# --- The rest, under names ------------------------------------------------------------------------

static func get_sections(city: City, household: Household) -> Array:
	var social: Array[String] = HouseholdRosterHelper.get_card_lines(city, household)
	var sections: Array = [
		{"id": "skills", "title": "Skills and working days", "lines": get_skill_lines(city, household) + pick(social, ["Hours: "])},
		{"id": "beliefs", "title": "Beliefs and temper", "lines": pick(social, ["Temperament: ", "Convictions: ", "Way of life: ", "Changed: "]) + get_belief_lines(city, household)},
		{"id": "neighbours", "title": "Among neighbours", "lines": pick(social, ["Among neighbours: ", "Lately: ", "Inspired "] + ([] if FamilyFavours.is_on(city) else ["Ties: "])) + get_fight_lines(city, household)},
		{"id": "stores", "title": "What it holds and shares", "lines": get_store_lines(city, household)},
		{"id": "decisions", "title": "What it decided before", "lines": get_decision_lines(city, household)},
		{"id": "history", "title": "Family and history", "lines": get_history_lines(city, household) + pick(social, ["Remembers: "])},
	]
	return sections.filter(func(section: Dictionary) -> bool: return not (section["lines"] as Array).is_empty())

static func pick(lines: Array[String], starts: Array) -> Array:
	return lines.filter(func(line: String) -> bool: return starts.any(func(start: String) -> bool: return line.begins_with(start)))

static func get_skill_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	var today: int = city.construction.day
	if HouseholdEconomy.is_on(city):
		var known: Array[String] = []
		var trades: Array = household.proficiency.keys()
		trades.sort_custom(func(a: String, b: String) -> bool: return float(household.proficiency[a]) > float(household.proficiency[b]))
		for trade: String in trades.slice(0, 3):
			known.append("%s (%s)" % [TownDemographics.name_trade(trade), HouseholdEconomy.describe_level(float(household.proficiency[trade]))])
		if not known.is_empty():
			lines.append("Knows: " + ", ".join(known) + ". A learner does part of a full day's work, and gets better by doing it.")
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		match CultureEffects.get_calling_match(household.values, holding.type):
			CultureEffects.MATCH_GOOD:
				lines.append("This work is its calling: it gets %d%% more from the day." % CultureEffects.CALLING_MATCH_PERCENT)
			CultureEffects.MATCH_POOR:
				lines.append("This work goes against its calling: it gets %d%% less from the day." % absi(CultureEffects.CALLING_POOR_MATCH_PERCENT))
	if household.prepared_trade != "":
		lines.append("Came prepared for %s." % FoundingPreparation.get_trade_name(household.prepared_trade))
	if HouseholdEffort.is_on(city) and household.effort_note != "":
		lines.append(household.effort_note)
	if HouseholdEconomy.is_on(city):
		var hired: String = HiredHands.describe(city, household)
		if hired != "":
			lines.append(hired)
		if household.economy_note != "":
			lines.append("Its time (%s): %s" % [SidebarOverviewPage.days_ago(today - household.economy_note_day), household.economy_note])
	return lines

const BELIEFS_SHOWN: int = 3
# More than are shown, since some may be ones the family has let go of.
const BELIEFS_READ: int = 12

static func get_belief_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	var defining: Array[String] = []
	for value_id: String in city.get_household_defining_values(household, BELIEFS_READ):
		if defining.size() < BELIEFS_SHOWN and HouseholdCharacter.still_holds(household, value_id):
			defining.append(CultureValues.get_display_name(value_id))
	if not defining.is_empty():
		lines.append("Holds to: " + ", ".join(defining))
	if city.influence.enabled:
		if city.influence.priority != CommunityPriority.NONE:
			var view: Dictionary = CommunityPriority.get_view(city, household, city.influence.priority)
			var view_reasons: Array = FamilyInitiative.get_reasons(view["terms"], view["stance"] != CommunityPriority.OPPOSES and float(view["score"]) > 0.0)
			lines.append("On %s first: %s%s" % [CommunityPriority.PHRASES[city.influence.priority], view["stance"], " (" + "; ".join(view_reasons) + ")" if not view_reasons.is_empty() else ""])
		var outlook: Dictionary = FamilyInitiative.predict_improvement(city, household, true)
		if str(outlook["outlook"]) != "":
			var reasons: Array = outlook["reasons"]
			lines.append("If you put investment first, would it improve its workplace? %s%s" % [sentence(str(outlook["outlook"])), " (" + "; ".join(reasons) + ")" if not reasons.is_empty() else ""])
	if city.social.enabled and not city.social.wisdoms.is_empty():
		var takes: Array[String] = []
		for wisdom: String in city.social.wisdoms:
			var view: Dictionary = GuidingWisdom.get_view(household, wisdom)
			takes.append("%s %s" % [view["stance"], GuidingWisdom.NAMES[wisdom]])
		lines.append("The town's wisdom: it " + "; ".join(takes))
	return lines

static func get_fight_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	if TownBattle.is_on(city) and MilitarySkill.describe(city, household) != "":
		lines.append("In a fight: " + MilitarySkill.describe(city, household))
	if TownBattle.is_on(city) and WarCulture.describe(household) != "":
		lines.append("How it fights: " + WarCulture.describe(household))
	return lines

static func get_store_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	if HouseholdEconomy.is_on(city):
		if household.larder > 0.5 or household.larder_target_days > 0:
			lines.append("Larder: %d days of its food. %s" % [floori(HouseholdEconomy.get_larder_days(household)), household.larder_note])
		var debts: String = FamilyDebts.describe(city, household)
		if debts != "":
			lines.append(debts)
	if TownRelease.is_on(city):
		var stance: String = TownRelease.get_stance(city, household)
		lines.append("The common stores: %s%s." % [str(TownRelease.STANCE_NAMES[stance]).to_lower() if stance != TownRelease.ORDINARY else "uses its own first, the community's for the rest", "; has taken from them on %d days" % household.stores_taken_days if household.stores_taken_days > 0 else ""])
	if household.humbled_months > 0:
		lines.append("Humbled: it had to take from the common stores")
	lines.append_array(WinterOptions.get_home_lines(city, household))
	return lines

# Newest first, without the one the page opens with.
static func get_decision_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	for index: int in range(household.decision_log.size() - 1, -1, -1):
		var made: Array = household.decision_log[index]
		if str(made[1]) == household.initiative_note:
			continue
		var read: Dictionary = read_note(made[1])
		lines.append("%s: %s%s." % [SettlementStage.format_day(city, int(made[0])), read["did"], ", mostly because " + str(read["reasons"][0]) if not (read["reasons"] as Array).is_empty() else ""])
	return lines

static func get_history_lines(city: City, household: Household) -> Array:
	var lines: Array = []
	var origin: String = WorldTowns.get_origin(city, household)
	if origin != "":
		lines.append("It came %s." % origin)
	var came_with: String = FoundingCompany.describe_family(city, household)
	if came_with != "":
		lines.append(came_with)
	var line: Array[String] = FamilyLines.get_card_lines(city, household)
	lines.append_array(line)
	var children: Array[String] = []
	for ages: Array in [[household.young_children, "small"], [household.older_children, "half grown"], [household.adult_children, "grown"]]:
		if int(ages[0]) > 0:
			children.append("%d %s" % ages)
	lines.append("Children at home: " + (", ".join(children) if not children.is_empty() else "none yet" if household.lifecycle_stage in [Household.LIFECYCLE_NEWLYWED, Household.LIFECYCLE_YOUNG_FAMILY] else "none"))
	# Said above in plainer words, or a count with no meaning to a reader.
	var said: Array[String] = ["Stage: ", "Children: ", "Age in stage: ", "Family trade: General"]
	if not line.is_empty():
		said.append("Lineage: ")
	lines.append_array(HouseholdLifecycleDisplayHelper.get_lifecycle_lines(household, city).filter(func(text: String) -> bool: return not said.any(func(start: String) -> bool: return text.begins_with(start))))
	return lines
