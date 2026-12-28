extends SceneTree

# The same places on the atlas and on the regional map, side by side, to see that the two agree: lakes, passes, straits,
# havens, deltas and river mouths of one generated planet. Needs a window:
#   & (Get-Content .godot-exe).Trim() --path . --script res://tests/visual/atlas_region_capture.gd -- <output_dir> seed=7

const SIZE: Vector2i = Vector2i(1200, 800)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var output_dir: String = args[0]
	var world_seed: int = 7
	for arg: String in args:
		if arg.begins_with("seed="):
			world_seed = int(arg.trim_prefix("seed="))
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	for _frame: int in range(3):
		await process_frame
	var world: WorldMapData = WorldMaker.build(world_seed)
	var places: Array = []
	var kinds: Dictionary = {}
	for landmark: WorldMapData.Landmark in world.landmarks:
		if not kinds.has(landmark.kind):
			kinds[landmark.kind] = true
			places.append([landmark.kind, landmark.position, landmark.region_id])
	if not world.lakes.is_empty():
		var lake: WorldMapData.Lake = world.lakes[0]
		for other: WorldMapData.Lake in world.lakes:
			if other.cells.size() > lake.cells.size():
				lake = other
		places.append(["lake", lake.center, nearest_region(world, lake.center)])
	for place: Array in places:
		if int(place[2]) < 0:
			continue
		var region: WorldMapData.Region = world.get_region(place[2])
		print("[CAPTURE] %s in %s" % [place[0], region.name])
		var atlas: WorldMapView = WorldMapView.new()
		root.add_child(atlas)
		atlas.setup(world)
		atlas.finish_plan()
		atlas.focus_on(place[1], 2.2)
		await process_frame
		atlas.label_layer.place_now()
		await save("%s/%s_atlas.png" % [output_dir, place[0]])
		atlas.free()
		var terrain: RegionalTerrain = RegionalTerrain.new(world)
		var view: RegionMapView = RegionMapView.new()
		root.add_child(view)
		view.set_screen_rect(Rect2(Vector2.ZERO, Vector2(SIZE)))
		# Before any land is made: the view has each chunk's picture drawn up along with it.
		view.set_terrain(terrain)
		var made: Dictionary = RegionShowcase.build_continuous(world, terrain, region.name, false)
		view.set_neighbourhood(made["tiles"], made["cities"], made["roads"], made["origin"])
		view.focus_on_global_tile(terrain.world_to_tile(place[1]), 0.5)
		for _frame: int in range(240):
			await process_frame
		await save("%s/%s_region.png" % [output_dir, place[0]])
		view.free()
		terrain.wait_for_tasks()
	quit()

func save(path: String) -> void:
	for _frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)

func nearest_region(world: WorldMapData, at: Vector2) -> int:
	var best: int = -1
	for region: WorldMapData.Region in world.regions:
		if best < 0 or world.wrapped_distance(region.centroid, at) < world.wrapped_distance(world.get_region(best).centroid, at):
			best = region.id
	return best
