extends SceneTree

# What a new player's town puts in front of them, day by day: when it grows, what stops the clock, which matters come up, and
# how much stands on each page of the panel (docs/TOWN_UI.md, Pages open as the town grows). The town is left alone.
#
#   .\scripts\dev\godot_run.ps1 tests/sim/opening_load.gd -ScriptArgs "--world-seed=290568 days=720"
#   first=<what>: what the player does on the first morning, to see what it is worth: ask (families for food), food or
#   housing or cooperation (what comes first), communal or private (what families give), farmers (three families prepared)
#   load=<some of each by default>: what the wagons carry

var days: int = 720
var first: String = ""
var wagons: String = FoundingLoad.DEFAULT

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("days="):
			days = int(arg.trim_prefix("days="))
		elif arg.begins_with("first="):
			first = arg.trim_prefix("first=")
		elif arg.begins_with("load="):
			wagons = arg.trim_prefix("load=")
	var main: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	# The same founders every run of a world, so that two runs can be set beside each other.
	main.rng.seed = 20261230
	for _frame in range(20):
		await process_frame
	var region: WorldMapData.Region = null
	for other: WorldMapData.Region in main.world_map_data.regions:
		if region == null and other.owner_kingdom_id < 0:
			region = other
	main.on_world_region_entry_requested(region.id)
	var deadline: int = Time.get_ticks_msec() + 60000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending() or main.first_sites.is_looking()) and Time.get_ticks_msec() < deadline:
		await process_frame
	main.set_pending_founding_tile(main.first_sites.found[0]["tile"] if not main.first_sites.found.is_empty() else main.region_founding_sites[0])
	main.founding_dialog.wagon_load = wagons
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	var seen: Dictionary = {}
	var stage: int = town.settlement.stage
	var opened: int = town.decisions_opened
	print("[LOAD] %s, %d families, first=%s, load=%s, %d food" % [town.name, town.households.size(), first, wagons, int(town.resources["food"])])
	print_pages(main, town)
	match first:
		"farmers":
			var trades: Dictionary = {}
			for household: Household in town.households.slice(0, 3):
				trades[household.id] = "farm"
			FoundingPreparation.apply(town, trades)
		"ask":
			FocusedAppeal.make(town, "food")
		"food", "housing", "cooperation":
			main.apply_city_action({"action": "set_priority", "priority": first})
		"communal", "private":
			main.apply_city_action({"action": "set_compact_preset", "preset": first})
	var hungry: int = 0
	for day in range(1, days + 1):
		main.begin_day()
		main.finish_day()
		hungry += 1 if town.resources["food_shortage"] == true else 0
		if day in [90, 180, 360]:
			print("[LOAD] day %d: hungry on %d days so far, %d growing food, %d people" % [day, hungry, SidebarFirstYear.count_growers(town), town.get_total_population()])
		var cards: Array[Dictionary] = SidebarOverviewPage.get_attention(town)
		if town.settlement.stage != stage:
			stage = town.settlement.stage
			print("[LOAD] day %d: %s, %d families" % [day, SettlementStage.NAMES[stage], town.households.size()])
			print_pages(main, town)
		if town.decisions_opened != opened:
			print("[LOAD] day %d: the clock stops: %s" % [day, ", ".join(town.petitions.filter(func(p: Dictionary) -> bool: return int(p.get("day", -1)) >= town.construction.day - 1).map(func(p: Dictionary) -> String: return str(p.get("kind", "?"))))])
			opened = town.decisions_opened
		for card: Dictionary in cards:
			var title: String = str(card["title"])
			if not seen.has(title):
				seen[title] = day
				print("[LOAD] day %d: card %d%s: %s" % [day, int(card["priority"]), " (news)" if SidebarDecisions.is_news(card) else "", title])
		if day in [30, 90, 180, 360]:
			print_pages(main, town)
	main.regional_terrain.wait_for_tasks()
	quit()

# Headings, buttons and words on each page the panel shows.
func print_pages(main: Node2D, town: City) -> void:
	main.sync_town_sidebar()
	var parts: PackedStringArray = []
	for entry: Dictionary in main.town_sidebar.get_tabs():
		main.town_sidebar.show_tab(entry["id"])
		main.town_sidebar.rebuild()
		var headings: int = 0
		var buttons: int = 0
		var words: int = 0
		for prim: Dictionary in main.town_sidebar.prims:
			if str(prim["p"]) == "hit":
				buttons += 1
			elif str(prim["p"]) == "text":
				words += str(prim["text"]).split(" ", false).size()
				headings += 1 if str(prim["text"]) == str(prim["text"]).to_upper() and str(prim["text"]).length() > 4 else 0
		parts.append("%s %d headings %d buttons %d words" % [entry["title"], headings, buttons, words])
	main.town_sidebar.show_tab(TownSidebar.TAB_OVERVIEW)
	print("[LOAD]   day %d pages: %s" % [town.construction.day, "; ".join(parts)])
