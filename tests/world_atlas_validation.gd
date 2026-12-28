extends SceneTree

# The atlas's drawing keeps to the world it is given: names stay put while the map is dragged and come out the same however
# the work is spread over frames, symbols and crowns' names are placed the same way every time, and every region can say
# what it offers a founder.
#   & (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/world_atlas_validation.gd

var failures: PackedStringArray = PackedStringArray()

func _init() -> void:
	call_deferred("run")

func check(is_true: bool, what: String) -> void:
	if not is_true:
		failures.append(what)

func run() -> void:
	root.size = Vector2i(1600, 900)
	var world: WorldMapData = WorldMaker.build(7)
	check_plan(world)
	check_facts(world)
	await check_names(world)
	for failure: String in failures:
		push_error(failure)
		print("FAIL: ", failure)
	print("world_atlas_validation: %s" % ("pass" if failures.is_empty() else "%d failures" % failures.size()))
	quit(0 if failures.is_empty() else 1)

func check_plan(world: WorldMapData) -> void:
	var plan: AtlasPlan = AtlasPlan.make(world)
	var again: AtlasPlan = AtlasPlan.make(world)
	check(plan.stamps == again.stamps, "the symbols should stand in the same places every time")
	check(plan.name_lines == again.name_lines, "the crowns' names should run the same way every time")
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		if world.get_kingdom_regions(kingdom.id).is_empty():
			continue
		check(plan.name_lines.has(kingdom.id), "%s should have a line for its name" % kingdom.name)
		var path: PackedVector2Array = plan.name_lines.get(kingdom.id, {}).get("path", PackedVector2Array())
		var inside: int = 0
		for point: Vector2 in path:
			var region: WorldMapData.Region = world.get_region(world.region_id_at(Vector2(world.wrap_x(point.x), point.y)))
			if region != null and region.owner_kingdom_id == kingdom.id:
				inside += 1
		check(inside * 2 >= path.size(), "%s's name should run through its own land (%d of %d points)" % [kingdom.name, inside, path.size()])

func check_facts(world: WorldMapData) -> void:
	for region: WorldMapData.Region in world.regions:
		var facts: Dictionary = RegionFacts.describe(world, region)
		check(not facts["good"].is_empty(), "%s should have something for it" % region.name)
		check(not facts["bad"].is_empty(), "%s should have something against it" % region.name)

func check_names(world: WorldMapData) -> void:
	var view: WorldMapView = WorldMapView.new()
	root.add_child(view)
	view.setup(world)
	view.finish_plan()
	# The view's own frames would go on with the work between the checks.
	view.process_mode = Node.PROCESS_MODE_DISABLED
	var capital: Vector2 = world.get_settlement(world.kingdoms[0].capital_settlement_id).position
	for zoom: float in [view.min_zoom(), 0.5, 1.4]:
		view.focus_on(capital, zoom)
		var layer: WorldLabelLayer = view.label_layer
		layer.zoom = zoom
		layer.forget()
		layer.place_now()
		layer.before_draw()
		var at_once: Array = write_down(layer.shown)
		check(at_once.size() > 10, "zoom %.2f should show names" % zoom)
		view.camera_center.x += 900.0
		view.apply_camera()
		layer.before_draw()
		check(write_down(layer.shown) == at_once, "names should stay put while the map is dragged at %.2f" % zoom)
		layer.forget()
		var slices: int = 0
		while not layer.ladder.has(WorldLabelLayer.get_rung(zoom)) and slices < 100000:
			layer.work_for(200)
			slices += 1
		layer.before_draw()
		check(slices > 1, "names at %.2f should have been placed over several frames" % zoom)
		check(write_down(layer.shown) == at_once, "names at %.2f should come out the same over several frames" % zoom)
	view.queue_free()
	await process_frame

func write_down(labels: Array[WorldLabelLayer.PlacedLabel]) -> Array:
	return labels.map(func(label: WorldLabelLayer.PlacedLabel) -> Array: return ["".join(label.letters), label.places, label.size])
