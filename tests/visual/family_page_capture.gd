extends SceneTree

# A family's page through a first year where the player builds (docs/FAMILIES_IN_PLAY.md): what it thinks of them, its ties,
# what it says when asked, and a house held for it over the ground. Prints what the pages have to show, and how long the
# answers take to work out.
#   scripts/dev/godot_run.ps1 tests/visual/family_page_capture.gd -Windowed -ScriptArgs "<output_dir> days=4,120,400"

const StandInPlanner = preload("res://tests/sim/stand_in_planner.gd")
const PlaytestCapture = preload("res://tests/visual/playtest_capture.gd")

var main: Node2D
var folder: String = "user://family_page"
var stops: Array = [4, 120, 400]
var region: String = "Meander Plains"

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("days="):
			stops = Array(argument.trim_prefix("days=").split(",")).map(func(day: String) -> int: return int(day))
		elif argument.begins_with("region="):
			region = argument.trim_prefix("region=").replace("_", " ")
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = true
	root.add_child(main)
	await wait(60)
	if main.world_map_data.find_region_by_name(region) == null:
		push_error("No region is called %s" % region)
		quit(1)
		return
	main.world_map_view.request_region_entry(main.world_map_data.find_region_by_name(region).id)
	main.wait_for_neighbourhood_job()
	await wait(60)
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	main.apply_region_action({"action": "open_founding_dialog"})
	main.apply_region_action({"action": "found_player_city", "planner": WhoPlans.BUILDER})
	await wait(60)
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	var city: City = main.get_player_city()
	main.selected_city_index = main.cities.find(city)
	for stop: int in stops:
		while city.construction.day < stop:
			StandInPlanner.plan(city, "build_friends", func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: pass)
			main.begin_day()
			main.finish_day()
			if city.construction.day % 30 == 0:
				await process_frame
		tell(city)
		await show_families(city, "day%d" % stop)
		await show_land(city, "day%d" % stop)
		await show_newcomers(city, "day%d" % stop)
	quit()

func tell(city: City) -> void:
	var counts: Dictionary = {"close": 0, "odds": 0, "beside_good": 0, "beside_bad": 0, "pairs_good": 0, "pairs_bad": 0, "pairs": 0}
	for household: Household in city.households:
		for tie: Dictionary in household.ties:
			counts["close"] += 1 if int(tie["disposition"]) > 0 else 0
			counts["odds"] += 1 if int(tie["disposition"]) < 0 else 0
		for other: Household in city.households:
			if other != household:
				var side: int = int(NextDoor.judge(city, household, other)["side"])
				counts["pairs"] += 1
				counts["pairs_good"] += 1 if side == NextDoor.GOOD else 0
				counts["pairs_bad"] += 1 if side == NextDoor.BAD else 0
		if household.housing_status == Household.RESIDENCE_HOUSED:
			for other: Household in NextDoor.get_beside(city, household, city.logistics.get_home_tile(household)):
				var side: int = int(NextDoor.judge(city, household, other)["side"])
				counts["beside_good"] += 1 if side == NextDoor.GOOD else 0
				counts["beside_bad"] += 1 if side == NextDoor.BAD else 0
	print("[PAGE] day %d, %d families, %s" % [city.construction.day, city.households.size(), counts])
	print("[PAGE]  the builder %s acted %d times; %d buildings, %d going up, %d projects; food %d, wood %d, tools %d, stone %d" % ["on" if FounderBuilds.is_on(city) else "off", int(city.get_meta("builder_acts", 0)), city.buildings.size(), FounderBuilds.get_places(city).size(), city.construction.projects.size(), TownLedger.get_community(city, "food"), TownLedger.get_community(city, "wood"), TownLedger.get_community(city, "tools"), TownLedger.get_community(city, "stone")])
	print("[PAGE]  places %s; woods near %d" % [city.buildings.map(func(building: Building) -> String: return "%s:%s" % [building.type, city.get_household_label(building.assigned_household_id) if building.assigned_household_id >= 0 else "nobody"]), city.woodland.get_wooded_in_block(Vector2i.ZERO, city.map_size).size() if "map_size" in city else -1])
	print("[PAGE]  most needed %s; says %s" % [BuildAdvice.find_most_needed(city), FounderBuilds.describe_now(city)])
	for household: Household in city.households:
		var from: int = Time.get_ticks_usec()
		var asks: Array = FamilyFavours.get_asks(city, household)
		var took: int = (Time.get_ticks_usec() - from) / 1000
		var honour: Dictionary = FamilyFavours.weigh_honour(city, household)
		print("[PAGE]  %s trust %d%+.2f, %s | asks %s (%d ms) %s | hopes %s | honour %s | %s" % [city.get_household_label(household.id), household.trust, household.trust_progress, FamilyFavours.get_trust_reasons(city, household).map(func(one: Dictionary) -> String: return ("+" if one["good"] else "-") + str(one["text"])), asks.map(func(offer: Dictionary) -> String: return "%s:%s%s" % [offer["good"], offer["says"], " " + str(offer["amount"]) if int(offer["amount"]) > 0 else ""]), took, FamilyFavours.get_why_not_asked(city, household), FamilyAmbitions.describe(city, household), "%s glad %d mind %d" % [honour["category"], honour["glad"].size(), honour["mind"].size()] if not honour.is_empty() else "none", FamilyFavours.describe_watchers(city, household)])

func show_families(city: City, label: String) -> void:
	var view: TownMapView = PlaytestCapture.new().find_view(main)
	main.show_sidebar_tab(TownSidebar.TAB_FAMILIES)
	# The one with most to show, and the first without a house.
	var by_ties: Array = city.households.duplicate()
	by_ties.sort_custom(func(a: Household, b: Household) -> bool: return FamilyBonds.get_bonds(city, a).size() > FamilyBonds.get_bonds(city, b).size())
	main.town_sidebar.focus_household(by_ties[0].id)
	main.town_sidebar.scroll_by_tab[main.town_sidebar.get_scroll_key()] = 0.0
	view.look_at_homes()
	await shot(label + "_page")
	main.town_sidebar.scroll_by_tab[main.town_sidebar.get_scroll_key()] = 520.0
	await shot(label + "_page_down")
	for household: Household in city.households:
		if FamilyFavours.can_house(city, household):
			main.town_sidebar.focus_household(household.id)
			await shot(label + "_homeless")
			main.build_strip.hold_house_for(city, household)
			var liked: Dictionary = HomeSites.choose(city, household, FounderBuilds.HOME)
			print("[PAGE]  held for %s: %s" % [city.get_household_label(household.id), FamilyFavours.describe_ground(city, household, liked["tile"], liked)])
			await shot(label + "_house_for")
			main.build_strip.put_down()
			break

# The strip offering land to mark, then a block of woods by the town half drawn, and kept.
func show_land(city: City, label: String) -> void:
	main.town_sidebar.focus_household(-1)
	main.build_strip.is_choosing_land = true
	await shot(label + "_land")
	var heart: Vector2i = city.logistics.get_home_tile(city.households[0])
	var best: Vector2i = heart
	var most: int = -1
	for y: int in range(heart.y - 9, heart.y + 10):
		for x: int in range(heart.x - 9, heart.x + 10):
			var woods: int = city.woodland.get_wooded_in_block(Vector2i(x - 3, y - 2), Vector2i(x + 3, y + 2)).size()
			if woods > most:
				most = woods
				best = Vector2i(x, y)
	main.build_strip.put_down()
	for kind: String in [TownWoodland.PROTECT, TownWoodland.CLEAR]:
		main.build_strip.kind = kind
		main.build_strip.click_map(city, best + Vector2i(-3, -2))
		main.city_hovered_tile = best + Vector2i(3, 2)
		print("[PAGE]  %s: %s" % [kind, main.build_strip.speak(city, main.city_hovered_tile)])
		await shot("%s_%s" % [label, kind])
		main.build_strip.land_from = FoundingStakes.NOWHERE
	main.build_strip.put_down()

# Who would come to an empty house, where the town has one; what the strip says with nothing in hand, and the terms compared.
func show_newcomers(city: City, label: String) -> void:
	await shot(label + "_strip")
	main.build_strip.is_choosing_terms = true
	await shot(label + "_terms")
	main.build_strip.is_choosing_terms = false
	print("[PAGE]  empty houses %d, offers %s, coming '%s'" % [SentFor.count_free_houses(city), SentFor.get_offers(city).map(func(offer: Dictionary) -> String: return SentFor.describe_fits(city, offer)), SentFor.describe_coming(city)])
	main.show_sidebar_tab(TownSidebar.TAB_FAMILIES)
	main.town_sidebar.scroll_by_tab[main.town_sidebar.get_scroll_key()] = 0.0
	await shot(label + "_newcomers")

func wait(frames: int) -> void:
	for i: int in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(40)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
