extends SceneTree

# The Families page in the real game (docs/TOWN_UI.md): the list, its search, filters and orders by real keys and clicks;
# one family's page in the list's place, and back to the same place in the list; the ways to its work and tent on the map;
# and what the page says of a family checked against what is so. Reading never moves the clock or the town.

const MainScript = preload("res://scripts/main.gd")
const FOUNDING_SEED: int = 20261101

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	root.size = Vector2i(1280, 600)
	test_reading_a_decision()
	var main: Node2D = MainScript.new()
	main.use_authored_world = true
	root.add_child(main)
	main.rng.seed = FOUNDING_SEED
	await _settle()
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.world_map_view.request_region_entry(region.id)
	main.wait_for_neighbourhood_job()
	await _settle()
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	_check(main.found_player_city_at_pending_site(), "founding should open the town")
	main.simulation_clock.is_paused = true
	await _settle()
	var city: City = main.cities[main.selected_city_index]
	test_first_days(city)
	test_past_decisions(city)
	main.show_sidebar_tab(TownSidebar.TAB_FAMILIES)
	await _settle()
	await test_search(main, city)
	await test_filters(main, city)
	await test_reading_on(main, city)
	await test_ways_to_the_map(main, city)
	await test_actions(main, city)
	test_work_is_told_as_it_is(city)
	test_map_cards(city)
	main.regional_terrain.wait_for_tasks()
	print("Families page validation: %s" % ("ok" if failure_count == 0 else "%d failures" % failure_count))
	quit(0 if failure_count == 0 else 1)

# The owner's example (2026-12-28): two rules had both noticed that nobody cut wood, and the page said it twice.
func test_reading_a_decision() -> void:
	var read: Dictionary = SidebarFamiliesPage.read_note("Took up a gatherer's camp (no one cuts wood; the gathering asks someone to cut wood, and it shares the town's ways; the town will run out of wood within the season, and no one here makes any)")
	_check(read["did"] == "Took up a gatherer's camp", "what it did: %s" % read["did"])
	_check(read["reasons"] == ["the gathering asks someone to cut wood, and it shares the town's ways", "the town will run out of wood within the season, and no one here makes any"], "each reason once: %s" % [read["reasons"]])
	read = SidebarFamiliesPage.read_note("Thought of a snare line (the town grows less food than it eats), but keeps its farm (it has built up its farm; it is settled)")
	_check(read["did"] == "Thought of a snare line, but keeps its farm" and read["reasons"] == ["it has built up its farm", "it is settled", "what drew it: the town grows less food than it eats"], "a change thought better of is told whole: %s" % [read])
	read = SidebarFamiliesPage.read_note("Found no work it could take up")
	_check(read["did"] == "Found no work it could take up" and (read["reasons"] as Array).is_empty(), "a note without reasons gives none")
	read = SidebarFamiliesPage.read_note("Took up a farm (no one cuts wood)")
	_check(read["reasons"] == ["no one cuts wood"], "a reason that stands alone is kept")

# Its last eight decisions, newest first, and the same one twice running counts once.
func test_past_decisions(city: City) -> void:
	var family: Household = city.households[0]
	var was: Array = [family.decision_log.duplicate(true), family.initiative_note, family.initiative_day]
	family.decision_log.clear()
	for index: int in 10:
		FamilyInitiative.note(city, family, "Took up work %d (it is the family's calling; no one cuts wood)" % index)
	FamilyInitiative.note(city, family, "Took up work 9 (wood is short)")
	_check(family.decision_log.size() == 8 and str(family.decision_log[0][1]).begins_with("Took up work 2"), "eight are kept: %s" % [family.decision_log])
	var lines: Array = SidebarFamiliesPage.get_decision_lines(city, family)
	_check(lines.size() >= 7 and str(lines[-1]).ends_with("Took up work 2, mostly because it is the family's calling."), "and told with the main reason: %s" % [lines])
	family.decision_log = was[0]
	family.initiative_note = was[1]
	family.initiative_day = was[2]

# The card beside a building on the map: whose, what goes on there, and nothing that sends or removes a worker.
func test_map_cards(city: City) -> void:
	_check(city.buildings.any(func(b: Building) -> bool: return b.assigned_household_id >= 0), "somebody has taken up work")
	for building: Building in city.buildings:
		var card: Dictionary = MapCard.get_card(city, building)
		for option: Dictionary in card["options"]:
			_check(str(option["action"]) in ["upgrade", "fence", "toggle_maintenance", "cancel_project"], "%s offers only what is the community's: %s" % [card["title"], option["action"]])
		var family: Household = city.get_household_by_id(building.assigned_household_id)
		if family != null and not building.is_house():
			_check(str(card["title"]).begins_with(city.get_household_label(family.id)), "it says whose it is: %s" % card["title"])
		for line: String in card["lines"]:
			_check(not line.contains("Assigned") and not line.contains("Inputs") and not line.contains("_"), "in words: %s" % line)
		print("[CARD] %s | %s | %s" % [card["title"], " / ".join(card["lines"]), " / ".join((card["options"] as Array).map(func(o: Dictionary) -> String: return o["text"]))])

# A family in a tent was told to have "all it needs", because no month had been counted yet.
func test_first_days(city: City) -> void:
	var family: Household = city.households[0]
	_check(family.housing_status != Household.RESIDENCE_HOUSED, "the founders arrive without houses")
	_check(not HomeLadder.describe(family).contains("has all it needs"), "nothing is claimed on the first day: %s" % HomeLadder.describe(family))
	var decided_by: Array[String] = HomeLadder.get_missing(family)
	city.tick()
	_check(HomeLadder.get_shown_missing(family).has(HomeLadder.HOUSED), "a day on, it is said to lack a home")
	_check(HomeLadder.describe(family).contains("a proper home"), "in words: %s" % HomeLadder.describe(family))
	_check(HomeLadder.get_missing(family) == decided_by, "and what families decide by is as it was")
	var card: Dictionary = SidebarFamiliesPage.get_settling_card(city, family)
	_check((card["checks"] as Array).any(func(check: Dictionary) -> bool: return check["text"] == "A proper home" and not check["done"] and str(check["answer"]) != ""), "its page says so, and what answers it")

func test_search(main: Node2D, city: City) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	var family: Household = city.households[3]
	var name: String = city.get_household_label(family.id)
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "roster" and a.get("do") == "type"), "there is a box to type a name in")
	_check(sidebar.typing, "a click on it takes the keys")
	var paused: bool = main.simulation_clock.is_paused
	for letter: String in name.to_lower():
		_type(letter)
	await _settle()
	_check(str(sidebar.roster["search"]) == name.to_lower(), "the letters go into the box: %s" % sidebar.roster["search"])
	_check(main.simulation_clock.is_paused == paused and not main.is_placing_building and sidebar.tab == TownSidebar.TAB_FAMILIES, "and none is taken for a shortcut, the space among them")
	_check(SidebarFamiliesPage.get_listed(city, sidebar.roster).has(family), "the family is found")
	_check(SidebarFamiliesPage.get_listed(city, sidebar.roster).size() < city.households.size(), "and others are left out")
	_type("", KEY_BACKSPACE)
	_check(str(sidebar.roster["search"]).length() == name.length() - 1, "backspace takes a letter back")
	_type("", KEY_ESCAPE)
	_check(not sidebar.typing and str(sidebar.roster["search"]) != "", "escape leaves the box and keeps what was typed")
	sidebar.roster["search"] = "zzz"
	_check(str(SidebarFamiliesPage.get_roster_blocks(city, sidebar.roster)).contains("No family is called"), "an empty list says why")
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "roster" and a.get("do") == "clear"), "and has a way out")
	_check(sidebar.roster == SidebarFamiliesPage.DEFAULT_ROSTER, "which shows every family again")

func test_filters(main: Node2D, city: City) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	for filter: Dictionary in SidebarFamiliesPage.FILTERS:
		_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("do") == "filter" and a.get("to") == filter["id"]), "there is a button for %s" % filter["text"])
		_check(sidebar.roster["filter"] == filter["id"], "which filters by it")
	_check(SidebarFamiliesPage.get_listed(city, {"search": "", "filter": "homeless", "sort": "need"}).size() == city.households.filter(func(h: Household) -> bool: return h.housing_status != Household.RESIDENCE_HOUSED).size(), "no house: those without one")
	for sort: Dictionary in SidebarFamiliesPage.SORTS:
		_check(SidebarFamiliesPage.get_listed(city, {"search": "", "filter": "all", "sort": sort["id"]}).size() == city.households.size(), "an order loses no one: %s" % sort["id"])
	var names: Array = SidebarFamiliesPage.get_listed(city, {"search": "", "filter": "all", "sort": "name"}).map(func(h: Household) -> String: return city.get_household_label(h.id))
	var sorted: Array = names.duplicate()
	sorted.sort()
	_check(names == sorted, "by name is by name")
	sidebar.roster = SidebarFamiliesPage.DEFAULT_ROSTER.duplicate()

func test_reading_on(main: Node2D, city: City) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	sidebar.roster["sort"] = "name"
	sidebar.rebuild()
	var day: int = city.construction.day
	var listed: Array[Household] = SidebarFamiliesPage.get_listed(city, sidebar.roster)
	_check(await _click_action(main, _opens(listed[2])), "a family's row opens it")
	var place: float = sidebar.scroll_by_tab[TownSidebar.TAB_FAMILIES]
	_check(place > 0.0, "the list was scrolled, so there is a place to keep")
	_check(sidebar.focused_household_id == listed[2].id and sidebar.get_scroll() == 0.0, "its page takes the list's place and starts at the top")
	_check(not sidebar.prims.any(func(p: Dictionary) -> bool: return str(p["p"]) == "hit" and p["action"].get("action") == "focus_household" and int(p["action"]["household"]) == listed[5].id), "with no list under it")
	_check(await _click_action(main, _opens(listed[3])), "on to the next family")
	_check(sidebar.focused_household_id == listed[3].id, "in the list's order")
	_check(await _click_action(main, _opens(listed[2])), "and back to the one before")
	sidebar.show_tab(TownSidebar.TAB_PLANNING)
	await _settle()
	sidebar.show_tab(TownSidebar.TAB_FAMILIES)
	await _settle()
	_check(sidebar.focused_household_id == listed[2].id, "another page and back: still the same family")
	city.tick()
	sidebar.rebuild()
	_check(sidebar.focused_household_id == listed[2].id, "a day passing leaves it open")
	day += 1
	_check(await _click_action(main, _opens(listed[2])), "all families: back to the list")
	_check(sidebar.focused_household_id == -1 and is_equal_approx(sidebar.get_scroll(), place), "at the same place in it (%.0f, was %.0f)" % [sidebar.get_scroll(), place])
	_check(sidebar.roster["sort"] == "name", "in the same order")
	await _click_action(main, _opens(listed[1]))
	_type("", KEY_ESCAPE)
	await _settle()
	_check(sidebar.focused_household_id == -1, "escape closes a family that has no house on the map too")
	_check(main.simulation_clock.is_paused and city.construction.day == day, "and none of it moved the clock")
	sidebar.roster["filter"] = "idle"
	var hidden: Array = city.households.filter(func(h: Household) -> bool: return FamilyInitiative.get_holding(city, h) != null)
	if not hidden.is_empty():
		_check(str(SidebarFamiliesPage.get_pager(city, hidden[0], sidebar.roster)["at"]).ends_with("of %d" % city.households.size()), "a family opened from the map that the list leaves out is counted among all")
	sidebar.roster = SidebarFamiliesPage.DEFAULT_ROSTER.duplicate()

func test_ways_to_the_map(main: Node2D, city: City) -> void:
	for _day in range(30):
		city.tick()
	await _settle()
	var worker: Household = null
	for household: Household in city.households:
		if FamilyInitiative.get_holding(city, household) != null and household.housing_status != Household.RESIDENCE_HOUSED:
			worker = household
	_check(worker != null, "a month on, a family has work and still a tent")
	if worker == null:
		return
	main.town_sidebar.focus_household(worker.id)
	await _settle()
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "look_at_family" and a.get("what") == "work"), "its work is a way to the map")
	var holding: Building = FamilyInitiative.get_holding(city, worker)
	_check(main.town_map_view.camera_center.distance_to(TownMapStyle.tile_rect(holding.tile, holding.size).get_center()) < TownMapStyle.TILE * 4.0, "which turns the map to it")
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "look_at_family" and a.get("what") == "home"), "and so is its tent")
	_check(main.town_sidebar.focused_household_id == worker.id, "and its page stays open")

func test_actions(main: Node2D, city: City) -> void:
	var family: Household = city.households[0]
	var date: int = city.day_of_year
	city.day_of_year = 150
	_check(_find_button(city, family, "Give firewood").is_empty(), "in summer no firewood is offered, since nobody needs any")
	city.day_of_year = 330
	var give: Dictionary = _find_button(city, family, "Give firewood")
	_check(not give.is_empty(), "in winter a family can be given firewood")
	var wood: int = TownLedger.get_community(city, "wood")
	_check(int(str(give["text"])) <= wood or str(give["text"]) == "Give firewood (0)", "the button never offers more than the store has: %s of %d" % [give["text"], wood])
	city.resources["wood"] = 0
	give = _find_button(city, family, "Give firewood")
	_check(not give["enabled"] and str(give["detail"]) != "", "with none to give it is dimmed and says why: %s" % give["detail"])
	city.resources["wood"] = 400
	give = _find_button(city, family, "Give firewood")
	if give["enabled"]:
		var share: int = TownLedger.get_share(family, "wood")
		main.apply_city_action(give["action"])
		_check(TownLedger.get_share(family, "wood") - share == int(str(give["text"]).get_slice("(", 1)), "it gives what it says")
		_check(SidebarAnswerNote.describe(city, give["action"], "").contains(city.get_household_label(family.id)), "and the panel says who has it")
	city.day_of_year = date

# What a family's work is said to be is what the work makes.
func test_work_is_told_as_it_is(city: City) -> void:
	for type: String in SidebarFamiliesPage.DOES:
		_check(EconomyBalance.PRODUCTION.has(type), "%s is work that makes something" % type)
	_check(BuildingTiers.get_base_type("gatherer_camp") == "woodcutter" and EconomyBalance.PRODUCTION["woodcutter"]["output"] == "wood", "a gatherer's camp brings in wood")
	for building: Building in city.buildings:
		if building.type == "gatherer_camp":
			_check(SidebarFamiliesPage.describe_making(building) == "cuts wood by hand", "and is told so: %s" % SidebarFamiliesPage.describe_making(building))
	for need: String in HomeLadder.ANSWERS:
		_check(not str(HomeLadder.ANSWERS[need]).begins_with("Build ") and not str(HomeLadder.ANSWERS[need]).contains("Mark home plots"), "no answer tells the player to build what only families build: %s" % HomeLadder.ANSWERS[need])

func _opens(household: Household) -> Callable:
	return func(a: Dictionary) -> bool: return a.get("action") == "focus_household" and int(a.get("household", -1)) == household.id

func _find_button(city: City, family: Household, start: String) -> Dictionary:
	for button: Dictionary in SidebarFamiliesPage.get_detail_buttons(city, family):
		if str(button["text"]).begins_with(start):
			return button
	return {}

func _click_action(main: Node2D, matches: Callable) -> bool:
	var sidebar: TownSidebar = main.town_sidebar
	sidebar.rebuild()
	for prim: Dictionary in sidebar.prims:
		if str(prim["p"]) != "hit" or not matches.call(prim["action"]):
			continue
		var rect: Rect2 = prim["rect"]
		if rect.end.y - sidebar.get_scroll() > sidebar.get_view_bottom() or rect.position.y - sidebar.get_scroll() < TownSidebar.HEADER_HEIGHT:
			sidebar.scroll_to(rect.position.y - TownSidebar.HEADER_HEIGHT - 20.0)
		var at: Vector2 = sidebar.position + rect.get_center() - Vector2(0.0, sidebar.get_scroll())
		for pressed: bool in [true, false]:
			var event: InputEventMouseButton = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			event.position = at
			event.global_position = at
			root.push_input(event)
		await _settle()
		return true
	return false

func _type(letter: String, key: Key = KEY_NONE) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.pressed = pressed
		event.keycode = key if letter == "" else OS.find_keycode_from_string("Space" if letter == " " else letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = 0 if letter == "" else letter.unicode_at(0)
		root.push_input(event)

func _settle() -> void:
	for _frame in range(3):
		await process_frame

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
