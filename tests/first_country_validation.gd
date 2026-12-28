extends SceneTree

# The countries a new player is offered (FirstCountry): there in every world, different from one another and what they are said
# to be; and the list and the map as one: a pin for every entry, lit together, and the camera carried to the one chosen.

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		print("[FAIL] ", what)

func run_all() -> void:
	for world_seed: int in [1, 7, 61, 201, 898601]:
		test_world(WorldMaker.build(world_seed, WorldMaker.FIRST), world_seed)
	for world_seed: int in [1, 7, 61]:
		test_world(WorldMaker.build(world_seed), world_seed, 5)
	test_world(FixedWorldDefinition.build(), 0)
	await test_card(WorldMaker.build(61))
	if failure_count > 0:
		push_error("First country validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("First country validation passed.")
	quit()

func test_world(world: WorldMapData, world_seed: int, least: int = 3) -> void:
	var offered: Array[Dictionary] = FirstCountry.suggest(world)
	check(offered.size() >= least and offered.size() <= 6, "world %d offers %d to six countries, not %d" % [world_seed, least, offered.size()])
	var regions: Array = offered.map(func(country: Dictionary) -> int: return int(country["region"]))
	for index: int in offered.size():
		var region: WorldMapData.Region = world.get_region(regions[index])
		print("[COUNTRY] world %d, %s (%s): %s" % [world_seed, offered[index]["title"], region.name, offered[index]["why"]])
		check(regions.count(region.id) == 1 and not world.is_frozen_region(region), "%s is offered once and can be settled" % region.name)
		var told: Dictionary = RegionFacts.describe(world, region)
		check(not (told["good"] as Array).is_empty() and (told["conditions"] as Array).size() == 5, "%s says what speaks for it and on what terms" % region.name)
	if offered.size() >= 3:
		check(world.get_region(regions[0]).owner_kingdom_id < 0 and world.get_region(regions[0]).has_river, "world %d: the easier one is free land on a river" % world_seed)
		check(world.get_region(regions[1]).owner_kingdom_id >= 0, "world %d: the trading one is under a crown" % world_seed)
		check(world.get_region(regions[2]).is_unclaimed(), "world %d: the hard one is no one's" % world_seed)

func test_card(world: WorldMapData) -> void:
	var view: WorldMapView = WorldMapView.new()
	root.add_child(view)
	view.setup(world)
	view.set_active(true)
	await process_frame
	await process_frame
	var offered: Array = view.panel.get_places().map(func(place: Dictionary) -> int: return int(place["region"]))
	check(Array(view.marker_layer.places) == offered, "every place on the list has its pin on the map, in the same order")
	# Pointing at a pin lights the place, wherever the camera is.
	var region: WorldMapData.Region = world.get_region(offered[1])
	view.focus_on(region.centroid, 0.4)
	var pin: Vector2 = WorldMarkerLayer.get_head(view.world_root.position + region.centroid * view.zoom)
	check(view.place_at(pin) == region.id, "the pin is where it is drawn")
	# Nothing is drawn without a window, so the entry's action is what can be checked here.
	view.reset_camera()
	view.apply_hud_action("country_%d" % offered[0])
	check(view.selected_region_id == offered[0], "choosing one selects it")
	check(not view.flight.is_empty(), "and sets the camera on its way")
	for _step: int in range(40):
		view._process(0.1)
	check(view.flight.is_empty() and view.zoom >= WorldMapView.COUNTRY_ZOOM * 0.99, "and brings it near")
	var there: Vector2 = view.world_root.position + world.get_region(offered[0]).centroid * view.zoom
	check(absf(posmod(int(there.x), int(world.world_size.x * view.zoom)) - view.get_open_rect().get_center().x) < 3.0, "to the middle of the open map")
	view.apply_hud_action("all_places")
	check(view.selected_region_id < 0, "and back to the whole list")
	view.set_home_region(offered[0], true)
	check(view.marker_layer.places.is_empty(), "with a home chosen, the pins are gone")
	view.queue_free()
