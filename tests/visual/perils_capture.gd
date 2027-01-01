extends SceneTree

# The cards of a town that feels the perils (docs/PERILS.md), drawn in the game's own sidebar: a band gathered, travellers' news, a quake
# to mend, and the notices' line on the risk. Silent and off screen:
#   <godot> --audio-driver Dummy --position -8000,100 --path . --script res://tests/visual/perils_capture.gd -- <output_dir>

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://perils"
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame: int in 10:
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Highmoor").id)
	var deadline: int = Time.get_ticks_msec() + 30000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	main.set_pending_founding_tile(main.region_founding_sites[0])
	main.apply_region_action({"action": "open_founding_dialog"})
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var city: City = main.cities[main.selected_city_index]
	print("felt ", Perils.is_felt(city), " places ", (city.perils["land"]["places"] as Array).map(func(place: Dictionary) -> String: return "%s %d/%d" % [place["name"], int(place["worth"]), int(place["guard"])]))
	for _day: int in 440:
		main.run_simulation_day()
	main.apply_city_action({"action": "show_tab", "tab": "overview"})
	city.resources["food"] = 9000
	Perils.reckon(city)
	city.perils["about"] = 5.0
	Perils.gather(city)
	Perils.note(city, "heard", WorldWeather.RAIN, ["the rains are failing round Farholm"], {"strength": -0.8})
	TownShocks.strike(city, RestlessGround.QUAKE, 3.0, "two lands grind together here")
	for card: Dictionary in TownShocks.get_cards(city) + Perils.get_cards(city):
		print("[CARD] ", card["title"], " | ", " / ".join(card["lines"]), " | ", card["buttons"].map(func(button: Dictionary) -> String: return button["text"]))
	for line: String in city.defense.get_notices():
		print("[NOTICE] ", line)
	for _frame: int in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("saved ", root.get_texture().get_image().save_png(folder + "/perils.png"))
	quit()
