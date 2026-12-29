extends SceneTree

# Pictures of the Families page in towns too large for a list (docs/CITY_QUARTERS.md, docs/TOWN_UI.md): the largest town of
# an old save, lived on for a while; then the same town with quarters settled round it.
#   scripts/dev/godot_run.ps1 tests/visual/families_capture.gd -Windowed -ScriptArgs "<output_dir>" [months=14]

const SAVE: String = "res://tests/old_saves/2026-12-27_realm_year_nine.save"
const FILL: Array = [["n", "fields", 900], ["n", "cloth", 240], ["e", "tools", 300], ["e", "crafts", 420], ["s", "stone", 160], ["s", "fields", 380]]

var main: Node2D
var folder: String = "user://families"
var months: int = 14

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("months="):
			months = int(argument.trim_prefix("months="))
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var state: Dictionary = SaveStore.new().read_state(SAVE)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(state.get("use_authored_world", false))
	main.world_seed = int(state.get("world_seed", 0))
	main.pending_save_state = state
	root.add_child(main)
	await wait(60)
	var best: int = 0
	for index: int in main.cities.size():
		if main.cities[index].role == City.ROLE_PLAYER and main.cities[index].households.size() > main.cities[best].households.size():
			best = index
	main.selected_city_index = best
	main.current_view = main.VIEW_CITY
	main.simulation_clock.is_paused = true
	var city: City = main.cities[best]
	await live(months)
	print("[FAMILIES] %s: %d families, houses %s, leads %s" % [city.name, city.households.size(), HouseInfluence.get_ranked(city).map(func(line: int) -> String: return "%s %s" % [GreatFamilies.name_line(city, line), HouseInfluence.SPHERES.map(func(sphere: String) -> String: return "%.1f" % HouseInfluence.get_points(city, line, sphere))]), GreatFamilies.get_table(city, "leads")])
	await shots("town")
	settle(city)
	await live(months)
	print("[FAMILIES] with quarters: %d families, leads %s, voices %s" % [TownQuarters.get_town_families(city), GreatFamilies.get_table(city, "leads"), QuarterHouses.get_table(city, "voices")])
	await shots("city")
	quit()

func live(count: int) -> void:
	for day: int in count * Calendar.DAYS_PER_MONTH:
		main.begin_day()
		main.finish_day()
		if day % 30 == 0:
			await process_frame

func settle(city: City) -> void:
	var by_side: Dictionary = {}
	for row: Array in FILL:
		if not by_side.has(row[0]):
			by_side[row[0]] = TownQuarters.add(city, row[0])
		var quarter: Dictionary = by_side[row[0]]
		var place: Dictionary = {"food": 1.2, "craft": 0.4, "how": ""}
		TakenTown.fill(TownQuarters.get_cohort(quarter, row[1]), row[2], row[1], place, {"thrifty": 0.4, "sharing": 0.5, "peaceable": 0.2, "martial": 0.1, "devout": 0.3})
		quarter["homes"] = int(TownQuarters.count_quarter(quarter)["families"])

# What the page and the houses' month cost, in milliseconds, a middle one of nine.
func time_it(label: String, city: City) -> void:
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	for each: Array in [["page", SidebarFamiliesPage.get_roster_blocks.bind(city, SidebarFamiliesPage.DEFAULT_ROSTER)], ["houses' month", HouseInfluence.advance_month.bind(copy)], ["whole panel", main.town_sidebar.rebuild]]:
		var times: Array = []
		for _time: int in 9:
			var began: int = Time.get_ticks_usec()
			(each[1] as Callable).call()
			times.append(float(Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("[FAMILIES] %s, %s: %.1f ms" % [label, each[0], times[4]])

func shots(label: String) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	main.show_sidebar_tab(TownSidebar.TAB_FAMILIES)
	sidebar.expanded.clear()
	sidebar.rebuild()
	time_it(label, main.cities[main.selected_city_index])
	await page(label)
	for id: String in ["people_origins", "people_work", "people_ages", "people_homes", "people_beliefs", "people_arms"]:
		sidebar.expanded[id] = true
	for block: Dictionary in SidebarFamiliesPage.get_roster_blocks(main.cities[main.selected_city_index], sidebar.roster):
		if str(block.get("id", "")).begins_with("families_quarter_") or str(block.get("id", "")).begins_with("families_at_fields") or str(block.get("id", "")).begins_with("house_"):
			sidebar.expanded[block["id"]] = true
	sidebar.rebuild()
	await page(label + "_open")

func page(label: String) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	var at: float = 0.0
	for index: int in 8:
		sidebar.scroll_by_tab[TownSidebar.TAB_FAMILIES] = at
		sidebar.queue_redraw()
		await wait(12)
		var picture: Image = root.get_texture().get_image()
		picture.save_png(folder.path_join("%s_%d.png" % [label, index]))
		if at >= sidebar.get_max_scroll():
			return
		at = minf(at + 800.0, sidebar.get_max_scroll())

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
