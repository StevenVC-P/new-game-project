extends SceneTree

# The panel opens as the town grows (GrowingMenus): little on the first morning, one thing at a time after it, nothing kept
# from a town that struggles, whatever the player is sent to is there, and the town lives the same either way.

const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_all_open_unless_asked()
	test_first_morning()
	test_one_at_a_time()
	test_growth_and_cause()
	test_what_is_sent_to_opens()
	test_trouble_shows()
	test_open_everything()
	test_saved()
	test_the_town_lives_the_same()
	if failures > 0:
		push_error("Growing menus validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Growing menus validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town(growing: bool = true) -> City:
	var city: City = City.new("Growing Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	WholeWorld.turn_on(city)
	var woods: Array[Rect2i] = [Rect2i(2, 2, 8, 8)]
	city.local_map = HuntingTest.open_map(woods)
	city.influence.enabled = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, EconomyBalance.DEFAULT_COMPACT_PRESET)
	if growing:
		GrowingMenus.turn_on(city)
	return city

func make_panel(city: City) -> TownSidebar:
	var sidebar: TownSidebar = TownSidebar.new()
	sidebar.size = Vector2(384, 1000)
	sidebar.update({"city": city, "map_household_id": -1, "tool": "", "placing": false}, [])
	return sidebar

func get_ids(sidebar: TownSidebar) -> Array:
	return sidebar.get_tabs().map(func(entry: Dictionary) -> String: return entry["id"])

func reads(sidebar: TownSidebar, words: String) -> bool:
	sidebar.rebuild()
	return sidebar.prims.any(func(prim: Dictionary) -> bool: return str(prim["p"]) == "text" and str(prim["text"]).containsn(words))

func pass_to(city: City, day: int) -> void:
	while city.construction.day < day:
		city.construction.day += 1
		GrowingMenus.advance_day(city)

func test_all_open_unless_asked() -> void:
	var city: City = make_town(false)
	for part: Dictionary in GrowingMenus.PARTS:
		_check(GrowingMenus.is_open(city, part["id"]), "a town not asked to wait has everything: " + part["id"])
	var blocks: Array = [{"kind": "heading", "text": "Guiding wisdom"}, {"kind": "text", "text": "x"}]
	_check(GrowingMenus.keep_open(city, blocks) == blocks and GrowingMenus.get_blocks(city).is_empty() and GrowingMenus.describe_next(city) == "", "and its pages as they were")
	GrowingMenus.advance_day(city)
	GrowingMenus.go_to(city, "trade")
	_check(city.menus.is_empty(), "and nothing starts it waiting")

func test_first_morning() -> void:
	var city: City = make_town()
	FirstYearGuide.turn_on(city)
	var sidebar: TownSidebar = make_panel(city)
	_check(get_ids(sidebar) == ["overview", "families"], "two pages on the first morning: %s" % str(get_ids(sidebar)))
	_check(not reads(sidebar, "Food supply not yet established") and not reads(sidebar, "No clothing to be had"), "food is asked of the player once")
	_check(not reads(sidebar, "What is this town for?") and reads(sidebar, "Later:"), "the promises are named and wait")
	var items: Array = SidebarFirstYear.get_blocks(city)[1]["items"]
	_check(items.map(func(item: Dictionary) -> String: return item["id"]).has("first_food") and items.size() <= 3, "food leads the year's list")
	var asked: Array = (FirstYearGuide.get_card(city)["buttons"] as Array).slice(0, 2).map(func(button: Dictionary) -> Dictionary: return button["action"])
	_check(asked == [{"action": "set_priority", "priority": "food"}, {"action": "set_priority", "priority": "housing"}], "the first word asks one real thing: %s" % str(asked))
	city.influence.set_priority("housing")
	_check(FirstYearGuide.get_step(city)["id"] == "time", "answered, the days may run")
	var food: Dictionary = SidebarFirstYear.get_food(city)
	_check((food["buttons"] as Array).any(func(button: Dictionary) -> bool: return button["action"] == {"action": "set_priority", "priority": "food"}), "and the other can still be put first, before there is a Community page")
	sidebar.free()

func test_one_at_a_time() -> void:
	var city: City = make_town()
	var opened: Dictionary = {}
	for day in range(1, 720):
		city.construction.day = day
		GrowingMenus.advance_day(city)
		if not GrowingMenus.is_on(city):
			break
		for id: String in city.menus["open"]:
			if not opened.has(id):
				opened[id] = day
	_check(opened.size() == GrowingMenus.PARTS.size(), "a town that never grows still gets everything in under two years: %s" % str(opened))
	_check(city.menus.is_empty(), "and then nothing is left of it")
	var before: int = -GrowingMenus.DAYS_BETWEEN
	for part: Dictionary in GrowingMenus.PARTS:
		_check(int(opened.get(part["id"], 0)) >= 12 and int(opened.get(part["id"], 999)) <= int(part["day"]) + GrowingMenus.DAYS_BETWEEN * 2, "%s opens near its day: %s" % [part["id"], opened.get(part["id"], "never")])
	var days: Array = GrowingMenus.PARTS.filter(func(part: Dictionary) -> bool: return part.has("title")).map(func(part: Dictionary) -> int: return int(opened.get(part["id"], 0)))
	days.sort()
	for day: int in days:
		_check(day - before >= GrowingMenus.DAYS_BETWEEN, "never two at once: %s" % str(days))
		before = day

func test_growth_and_cause() -> void:
	var city: City = make_town()
	pass_to(city, 40)
	_check(not GrowingMenus.is_tab_open(city, "community") and GrowingMenus.is_tab_open(city, "planning"), "a camp has the land and not yet the course")
	city.settlement.stage = SettlementStage.HAMLET
	pass_to(city, 41)
	_check(GrowingMenus.is_open(city, GrowingMenus.LEADING) and not GrowingMenus.is_open(city, GrowingMenus.WORKS), "a hamlet may say what comes first, and only that today")
	_check(GrowingMenus.get_card(city).get("tag", "") == "new" and GrowingMenus.is_new_tab(city, "community"), "it is told, and its tab marked")
	GrowingMenus.note_page(city, "community")
	_check(not GrowingMenus.is_new_tab(city, "community"), "until it has been looked at")
	pass_to(city, 41 + GrowingMenus.DAYS_BETWEEN)
	_check(GrowingMenus.is_open(city, GrowingMenus.WORKS), "then common works")
	_check(not GrowingMenus.is_tab_open(city, "trade"), "no trade before a trader")
	city.defense.battle_reports.append({"day": 50})
	pass_to(city, city.construction.day + 1)
	_check(GrowingMenus.is_open(city, GrowingMenus.WATCH), "a fight opens the watch at once")

func test_what_is_sent_to_opens() -> void:
	var city: City = make_town()
	var sidebar: TownSidebar = make_panel(city)
	sidebar.apply_own_action({"action": "show_tab", "tab": "planning", "to": "Commission a common work"})
	_check(sidebar.tab == "planning" and GrowingMenus.is_open(city, GrowingMenus.WORKS) and reads(sidebar, "Commission a common work"), "a button to a closed part opens it")
	sidebar.apply_own_action({"action": "show_tab", "tab": "trade"})
	_check(sidebar.tab == "trade" and not reads(sidebar, "Masters and their ways"), "a page asked for is there, with its first part: %s %s" % [sidebar.tab, str(get_ids(sidebar))])
	SidebarCommunityPage.open_policies(sidebar, city, {})
	_check(sidebar.tab == "community" and reads(sidebar, "Standing answers"), "and so is a rule to look over")
	_check(not reads(sidebar, "Customs forming"), "while the rest waits")
	sidebar.free()

func test_trouble_shows() -> void:
	var city: City = make_town()
	var hungry: Dictionary = SidebarOverviewPage.make_card(100, "alert", "Food has run out", [], [])
	var idle: Dictionary = SidebarOverviewPage.make_card(25, "info", "No clothing to be had", [], [])
	var wagons: Dictionary = SidebarOverviewPage.make_card(90, "alert", "Plenty of tools, too little food", [], []).merged({"part": GrowingMenus.TRADE})
	var cards: Array[Dictionary] = [hungry, wagons, idle]
	city.resources["food_shortage"] = false
	_check(SidebarOverviewPage.keep_timely(city, cards) == [hungry], "hunger always shows; wagons and quiet ideas wait")
	city.resources["food_shortage"] = true
	_check(SidebarOverviewPage.keep_timely(city, cards) == [hungry, wagons], "a hungry camp is told what it could sell for food")

func test_open_everything() -> void:
	var city: City = make_town()
	var blocks: Array = GrowingMenus.get_blocks(city)
	_check(blocks.size() == 1 and (blocks[0]["blocks"][0]["buttons"][0]["action"] as Dictionary) == {"action": "menus", "do": "all"}, "the way to have it all now is on the page")
	GrowingMenus.open_all(city)
	var sidebar: TownSidebar = make_panel(city)
	_check(get_ids(sidebar).has("community") and get_ids(sidebar).has("planning"), "and gives every page")
	sidebar.free()

func test_saved() -> void:
	var city: City = make_town()
	pass_to(city, 30)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(restored != null and restored.menus == city.menus and city.menus["open"].size() == 2, "a saved town remembers what has opened: %s" % [str(restored.menus) if restored != null else "none"])

# The same town with and without.
func test_the_town_lives_the_same() -> void:
	var growing: City = make_town()
	var whole: City = make_town(false)
	for day in range(60):
		for city: City in [growing, whole]:
			city.construction.day = maxi(city.construction.day, 1)
			city.tick()
	growing.menus = {}
	_check(str(growing.resources) == str(whole.resources) and growing.households.size() == whole.households.size() and growing.social.trust_by_source == whole.social.trust_by_source, "what the player sees changes nothing in the town")
