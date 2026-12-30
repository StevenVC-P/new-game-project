extends SceneTree

# Pictures of how a town looks, for before-and-after review by eye: a saved town whole, at its homes and close up, and a sheet
# of every building drawing at its own size. Needs a saved game, as campaign.gd --keep makes.
#   scripts/dev/godot_run.ps1 tests/visual/town_looks_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

var main: Node2D
var folder: String = "user://town_looks"
var path: String = ""

# Every kind on the plot it has in play: three of each side by side.
class Sheet extends Node2D:
	const WIDE: float = 444.0
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var at: Vector2 = Vector2(6.0, 6.0)
		var tallest: float = 0.0
		for type: String in BuildingVisuals.TIER0_DRAWINGS.keys() + BuildingVisuals.PROFILES.keys():
			var size: Vector2 = Vector2(BuildingPlacement.new().get_building_size(type)) * TownMapStyle.TILE
			for variant: int in (3 if type in ["house", "hut", "farm"] else 1):
				if at.x + size.x > WIDE:
					at = Vector2(6.0, at.y + tallest + 5.0)
					tallest = 0.0
				TownBuildingPainter.draw(self, Rect2(at, size), BuildingVisuals.get_profile(type), {"variant": 0.15 + variant * 0.33, "lod": 2, "weathered": 0.0, "idle": false})
				at.x += size.x + 5.0
				tallest = maxf(tallest, size.y)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var state: Dictionary = SaveStore.new().read_state(path)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(state.get("authored_world", false))
	main.world_seed = int(state.get("world_seed", 0))
	main.pending_save_state = state
	root.add_child(main)
	await wait(60)
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	await wait(30)
	var view: TownMapView = find_view(main)
	view.reset_camera()
	await shot("whole")
	view.look_at_homes()
	await shot("homes")
	var homes: Vector2 = view.camera_center
	view.focus_on(homes, 3.4)
	await shot("near")
	view.focus_on(homes, 6.0)
	await shot("close")
	main.visible = false
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var above: CanvasLayer = CanvasLayer.new()
	above.layer = 100
	root.add_child(above)
	var sheet: Sheet = Sheet.new()
	sheet.scale = Vector2(3.6, 3.6)
	above.add_child(sheet)
	await shot("sheet")
	quit()

func find_view(node: Node) -> TownMapView:
	if node is TownMapView:
		return node
	for child: Node in node.get_children():
		var found: TownMapView = find_view(child)
		if found != null:
			return found
	return null

func shot(label: String) -> void:
	await wait(40)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
