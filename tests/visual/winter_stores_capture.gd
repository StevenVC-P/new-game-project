extends SceneTree

# Screenshots of the Winter stores card (WIN1c) in the real game: a founded town grown a year by the stand-in
# player, its winter options opened by their signals (set directly), some on and one misfiring, hearths cold,
# wood plans on, then the Community page with the options open, the Overview's notice and fuel card, and a
# family's page with its warmth and wood-plan lines and Give firewood. Needs a window (no --headless):
#
#   & (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/winter_stores_capture.gd -- <output_dir>

const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1366, 768)]

var output_dir: String = "user://winter_stores_capture"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	set_size(SIZES[0])
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.on_world_region_entry_requested(region.id)
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var site: Vector2i = main.region_founding_sites[0]
	for tile: Vector2i in main.region_founding_sites:
		if Vector2(tile).distance_to(middle) < Vector2(site).distance_to(middle):
			site = tile
	main.set_pending_founding_tile(site)
	main.found_player_city_at_pending_site()
	main.simulation_clock.is_paused = true
	var city: City = main.cities[main.selected_city_index]
	StandInPlayerScript.new().play(city, {}, 360)
	print("[CAPTURE] town: compact %s, fuel %s, %d families" % [TownCompact.is_set(city), TownFuel.is_on(city), city.households.size()])
	TownCompact.set_preset(city, "shared")
	# Options opened as their signals would open them, from the town's live readings (WinterOptions'
	# own notice text reads these); the player has chosen two, and one is costing.
	var short_days: int = 13
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var wanted: int = 0
	for units: int in TownMarket.get_wood_wants(city, ordered).values():
		wanted += units
	WinterOptions.unlock(city, WinterOptions.W2, "cold_while_families_hold", {"days": short_days, "own": TownLedger.get_shares_total(city, "wood"), "community": TownLedger.get_community(city, "wood")})
	WinterOptions.unlock(city, WinterOptions.W4, "cold_while_toolmaker", {"days": short_days})
	WinterOptions.unlock(city, WinterOptions.SELL, "spare_while_families_want", {"spare": TownMarket.get_spare_wood(city), "want": wanted, "price": int(round(TownMarket.get_price(city, "wood") * 100.0))})
	city.winter_buys_wood = true
	city.winter_bank_wood = true
	WinterOptions.note(city, "wood_bought", 36)
	WinterOptions.note(city, "food_for_bought", 80)
	WinterOptions.note(city, "toolmaker_waited", 9)
	city.fuel_short_days = short_days
	for index in range(mini(3, city.households.size())):
		city.households[index].cold_today = true
		city.households[index].cold_days_this_month = 4
	city.set_meta(FamilyWood.META, true)
	WinterOptions.advance_month(city)
	# Wood plans as the families reckon them (FamilyWood), reasons and all.
	FamilyWood.advance_month(city)
	var kinds: Dictionary = {}
	for household: Household in city.households:
		kinds[household.wood_plan] = int(kinds.get(household.wood_plan, 0)) + 1
	print("[CAPTURE] wood plans: ", kinds)
	for size: Vector2i in SIZES:
		set_size(size)
		await _settle()
		var tag: String = "%dx%d" % [size.x, size.y]
		main.show_sidebar_tab("overview")
		await shot("overview_" + tag)
		main.apply_city_action({"action": "show_winter_stores"})
		await shot("winter_stores_top_" + tag)
		main.town_sidebar.scroll_by_tab["community"] = float(main.town_sidebar.scroll_by_tab["community"]) + 560.0
		main.town_sidebar.clamp_scroll()
		await shot("winter_stores_rows_" + tag)
		main.town_sidebar.scroll_by_tab["community"] = float(main.town_sidebar.scroll_by_tab["community"]) + 560.0
		main.town_sidebar.clamp_scroll()
		await shot("winter_stores_end_" + tag)
		main.show_sidebar_tab("families")
		main.town_sidebar.scroll_to(0.0)
		main.town_sidebar.focus_household(city.households[1].id)
		await shot("families_" + tag)
		main.town_sidebar.scroll_to(560.0)
		await shot("families_focused_buttons_" + tag)
		main.town_sidebar.scroll_to(100000.0)
		await shot("families_buttons_" + tag)
		main.show_sidebar_tab("overview")
		main.town_sidebar.scroll_to(100000.0)
		await shot("overview_attention_" + tag)
	quit()

func set_size(size: Vector2i) -> void:
	DisplayServer.window_set_size(size)
	root.size = size

func _settle() -> void:
	for _frame in range(6):
		await process_frame

func shot(shot_name: String) -> void:
	main.town_sidebar.dirty = true
	main.queue_redraw()
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = output_dir.path_join(shot_name + ".png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("[CAPTURE] ", path)
