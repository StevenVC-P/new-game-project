extends SceneTree

# Pictures of land bought and sold (LandCompanies, FarLand): a company's offer, its camp and stumps on the town map, a family
# asking to go abroad, and the world map's signs and its places left bare. Needs a saved game, as campaign.gd --keep makes.
#   scripts/dev/godot_run.ps1 tests/visual/land_companies_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file> [world|racks|camp]"
# "camp" stops once a company has worked here a while.
# "racks" takes only the drying racks by the huts (KeptCatch).

var main: Node2D
var folder: String = "user://land_companies"
var path: String = ""
var only_world: bool = false
var only_racks: bool = false

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		elif argument == "world":
			only_world = true
		elif argument == "racks":
			only_racks = true
		elif argument != "camp":
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var saved: Dictionary = SaveStore.new().read_state(path)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(saved.get("authored_world", false))
	main.world_seed = int(saved.get("world_seed", 0))
	main.pending_save_state = saved
	root.add_child(main)
	await wait(60)
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	var city: City = main.get_player_city()
	if only_racks:
		var racks: Array[Dictionary] = KeptCatch.get_racks(city)
		print("[LAND] racks %s" % [racks])
		for index: int in racks.size():
			if index % 2 == 0:
				main.find_children("*", "TownMapView", true, false).front().focus_on(Vector2(racks[index]["at"]) * TownMapStyle.TILE, 5.0)
				await wait(20)
				picture("racks_%d" % index)
		quit()
		return
	var state: Dictionary = LandCompanies.get_state(city)
	for key: String in ["here", "offer", "ask"]:
		state.erase(key)
	state["quiet"] = 0
	var today: int = city.construction.day
	for later: int in 60:
		city.construction.day = today + later
		state["offer"] = LandCompanies.make_offer(city, state)
		if str(state["offer"].get("kind", "")) == "take" and state["offer"]["what"] == "woods":
			break
	city.construction.day = today
	state["offer"]["day"] = today
	state["scars"] = []
	state["ask"] = LandCompanies.find_venture(city, state)
	if (state["ask"] as Dictionary).is_empty():
		state.erase("ask")
	print("[LAND] %s" % [LandCompanies.get_cards(city)])
	for part: int in 3:
		await shot("overview", "cards_%d" % part, 800.0 * part)
	LandCompanies.act(city, {"part": "ask", "say": "yes"})
	LandCompanies.act(city, {"part": "offer", "say": "yes"})
	live(0 if only_world else 330)
	await shot("community", "community", 1500.0)
	await on_the_ground(city, "camp")
	if not only_world and OS.get_cmdline_user_args().has("camp"):
		quit()
		return
	live(0 if only_world else 500)
	await on_the_ground(city, "stumps")
	# As if the place its families are at had been felled for years: the world is worked out again from what was done to it.
	var facts: Dictionary = city.defense.front.get_or_add(FarLand.FELLED, {})
	var year: int = main.world_calendar.get_elapsed_years()
	for venture: Dictionary in LandCompanies.get_ventures(city):
		for back: int in 6:
			facts["%d:%d" % [year - back, int(venture["id"])]] = {"woods": 220, "fish": 220, "by": "the %s carts" % city.name, "own": true}
	while main.world_calendar.get_elapsed_years() == year:
		main.run_simulation_day()
	print("[LAND] bare %s; coming %s" % [FarLand.get_marked(main.world_map_data), city.defense.front.get(TradeWake.COMING, [])])
	main.open_world_map()
	await wait(40)
	picture("world")
	var near: Vector2 = main.world_map_view.camera_center
	for id: int in FarLand.get_marked(main.world_map_data):
		near = main.world_map_data.get_settlement(id).position
	for zoom: float in [1.0, 1.8, 3.5]:
		main.world_map_view.focus_on(near, zoom)
		await wait(20)
		picture("world_%d" % roundi(zoom * 10.0))
	quit()

func live(days: int) -> void:
	for _day: int in days:
		main.run_simulation_day()

func on_the_ground(city: City, label: String) -> void:
	var scars: Array = LandCompanies.get_scars(city)
	print("[LAND] %s: %s" % [label, scars.map(func(scar: Dictionary) -> Array: return [scar["at"], scar["kind"], scar["until"], (scar["stumps"] as Array).size()])])
	if scars.is_empty():
		return
	var view: TownMapView = main.find_children("*", "TownMapView", true, false).front()
	var at: Vector2 = (Vector2(scars[-1]["at"]) + Vector2.ONE) * TownMapStyle.TILE
	for zoom: float in [1.6, 4.0]:
		view.focus_on(at, zoom)
		await wait(20)
		picture("%s_%d" % [label, roundi(zoom * 10.0)])

func shot(tab: String, label: String, down: float) -> void:
	main.show_sidebar_tab(tab)
	main.town_sidebar.rebuild()
	main.town_sidebar.scroll_to(down)
	main.town_sidebar.queue_redraw()
	await wait(12)
	picture(label)

func picture(label: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
