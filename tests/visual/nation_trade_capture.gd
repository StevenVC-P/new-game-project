extends SceneTree

# Screenshots of coins and trade in the real game (docs/COINS_AND_NATIONS.md): the founding window on a
# nation's land, and the Overview and Trade pages a year on, with a trader in town. Needs a window:
#
#   & (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/nation_trade_capture.gd -- <output_dir>

var output_dir: String = "user://nation_trade_capture"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.size = Vector2i(1600, 1000)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Highmoor").id)
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var sites: Array = main.region_founding_sites.filter(func(tile: Vector2i) -> bool: return main.get_kingdom_holding_tile(tile) != null)
	sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(middle) < Vector2(b).distance_to(middle))
	main.set_pending_founding_tile(sites[0])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	await shot("founding_site")
	main.found_player_city_at_pending_site()
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	for day in range(720):
		main.run_simulation_day()
		if day > 300 and town.trade.is_trader_here() and not (town.nation["offers"] as Array).is_empty():
			break
	main.show_sidebar_tab("overview")
	await shot("overview")
	main.town_sidebar.expanded["nation_towns"] = true
	main.show_sidebar_tab("trade")
	for step in range(3):
		main.town_sidebar.scroll_to(620.0 * step)
		await shot("trade_%d" % step)
	# The notice a nation gives before its policies change, on both pages.
	town.nation["event"] = NationPolicy.WAR
	town.nation["coming"] = {"policy": NationPolicy.decide(town.nation["character"], NationPolicy.WAR), "day": town.construction.day + EconomyBalance.NATION_NOTICE_DAYS}
	main.town_sidebar.scroll_to(0.0)
	await shot("policy_notice")
	main.show_sidebar_tab("overview")
	for step in range(3):
		main.town_sidebar.scroll_to(620.0 * step)
		await shot("policy_overview_%d" % step)
	# Foreign money, with a trader from abroad and some of every coin in the chest.
	for good: String in ForeignCoin.get_goods(town):
		town.add_resource(good, 40, "made")
	town.nation["policy"]["foreign"] = ForeignCoin.FREE
	town.nation["coming"] = {}
	while not NationTrade.is_abroad(NationTrade.get_trader_town(town)):
		town.trade.arrive(town.construction.day, TownTrade.LINK_ROAD)
	ForeignCoin.set_margin(town, 0.05)
	main.town_sidebar.expanded["nation_towns"] = false
	main.town_sidebar.expanded["towns_abroad"] = true
	main.show_sidebar_tab("trade")
	for step in range(5):
		main.town_sidebar.scroll_to(620.0 * step)
		await shot("money_%d" % step)
	main.regional_terrain.wait_for_tasks()
	quit()

func shot(shot_name: String) -> void:
	main.town_sidebar.dirty = true
	main.queue_redraw()
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(shot_name + ".png"))
