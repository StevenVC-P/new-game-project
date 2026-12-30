extends SceneTree

# What towns set in stone (TownMonumentPainter): every kind, clear, faint and past reading, and every sign on a stone; then, with
# a saved game (campaign.gd --keep), a town with three of them, the card that asks, and Community.
#   scripts/dev/godot_run.ps1 tests/visual/monuments_capture.gd -Windowed -ScriptArgs "<output_dir> [save=<file> [as_it_is]]"

var folder: String = "user://monuments"
var main: Node2D = null

class Sheet extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var id: int = 0
		for wear: int in 3:
			for index: int in TownMonuments.FORMS.size():
				id += 1
				TownMonumentPainter.draw(self, {"id": id, "at": Vector2i(1 + index * 2, 1 + wear * 2), "form": TownMonuments.FORMS[index], "group": "loss", "says": ["names", "store", "spring"][index % 3]}, wear, 2)
		TownMonumentPainter.broken(self, Vector2i(11, 1), 2)
		var place: int = 0
		for group: String in TownMonuments.READINGS:
			for says: String in TownMonuments.READINGS[group]:
				TownMonumentPainter.draw(self, {"id": 1, "at": Vector2i(1 + place % 11, 7 + 2 * (place / 11)), "form": "stone", "group": group, "says": says}, 0, 2)
				place += 1

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = ""
	var as_it_is: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		elif argument == "as_it_is":
			as_it_is = true
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.size = Vector2i(1600, 1000)
	var sheet: Sheet = Sheet.new()
	sheet.scale = Vector2.ONE * 1600.0 / (13.0 * TownMapStyle.TILE)
	root.add_child(sheet)
	await wait(10)
	await picture("sheet")
	sheet.queue_free()
	if path == "":
		quit()
		return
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
	print("[STONE] stage %d, common stone %d, wood %d, tools %d; %s" % [city.settlement.stage, TownLedger.get_community(city, "stone_blocks"), TownLedger.get_community(city, "wood"), TownLedger.get_community(city, "tools"), city.year_tale.get("past", []).map(func(entry: Dictionary) -> String: return "%d %s %s" % [entry["year"], entry.get("called", {}).get("name", "-"), entry.get("called", {}).get("weight", "")])])
	if as_it_is:
		for one: Dictionary in TownMonuments.get_standing(city):
			main.find_children("*", "TownMapView", true, false).front().focus_on((Vector2(one["at"]) + Vector2(0.5, 0.5)) * TownMapStyle.TILE, 2.6)
			await wait(20)
			await picture("lived_%d" % int(one["id"]))
		quit()
		return
	city.product_lines.erase(TownMonuments.KEY)
	TownMonuments.advance_month(city)
	var state: Dictionary = TownMonuments.get_state(city)
	var family: int = city.households[0].id
	for year: Array in [["the year of the fire", "loss", "store", "stone", 2, 5], ["the year the town held", "won", "watch", "pillar", 5, 70], ["the first winter", "loss", "names", "stone", 1, 90]]:
		var one: Dictionary = TownMonuments.raise(city, {"event": year[0], "year": year[4], "group": year[1], "family": family}, year[2])
		one["form"] = year[3]
		one["cut"] = city.construction.day - int(year[5]) * Calendar.DAYS_PER_YEAR
	state["ask"] = {"kind": TownMonuments.RAISE, "year": 6, "event": "the year of the fever", "group": "loss", "day": city.construction.day, "family": family}
	main.show_sidebar_tab("overview")
	main.town_sidebar.rebuild()
	await wait(20)
	print("[STONE] %s" % [TownMonuments.get_cards(city)])
	print("[STONE] %s" % [TownMonuments.get_blocks(city)])
	for zoom: float in [2.6, 5.0]:
		main.find_children("*", "TownMapView", true, false).front().focus_on((Vector2(TownMonuments.get_list(city)[0]["at"]) + Vector2(0.5, 0.5)) * TownMapStyle.TILE, zoom)
		await wait(20)
		await picture("town_%d" % roundi(zoom * 10.0))
	main.show_sidebar_tab("community")
	main.town_sidebar.rebuild()
	main.town_sidebar.scroll_to(900.0)
	await wait(20)
	await picture("community")
	quit()

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame

func picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	print("saved ", root.get_texture().get_image().save_png("%s/%s.png" % [folder, name]))
