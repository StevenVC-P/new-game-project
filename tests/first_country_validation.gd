extends SceneTree

# The three countries a new player is offered (FirstCountry): there in every world, different from one another, what they
# are said to be, and gone from the map once one is chosen.

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		print("[FAIL] ", what)

func run_all() -> void:
	for world_seed: int in [1, 7, 61, 201, 898601]:
		test_world(WorldGenerator.build(world_seed), world_seed)
	test_world(FixedWorldDefinition.build(), 0)
	await test_card(WorldGenerator.build(61))
	if failure_count > 0:
		push_error("First country validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("First country validation passed.")
	quit()

func test_world(world: WorldMapData, world_seed: int) -> void:
	var offered: Array[Dictionary] = FirstCountry.suggest(world)
	check(offered.size() == 3, "world %d offers three countries, not %d" % [world_seed, offered.size()])
	var regions: Array = offered.map(func(country: Dictionary) -> int: return int(country["region"]))
	for index: int in offered.size():
		var region: WorldMapData.Region = world.get_region(regions[index])
		print("[COUNTRY] world %d, %s (%s): %s" % [world_seed, offered[index]["title"], region.name, offered[index]["why"]])
		check(regions.count(region.id) == 1 and not world.is_frozen_region(region), "%s is offered once and can be settled" % region.name)
	if offered.size() == 3:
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
	# Nothing is drawn without a window, so the button's action is what can be checked here.
	view.apply_hud_action("country_%d" % int(FirstCountry.suggest(world)[0]["region"]))
	check(view.selected_region_id == int(FirstCountry.suggest(world)[0]["region"]), "choosing one selects it")
	check(view.zoom >= WorldMapView.COUNTRY_ZOOM * 0.99, "and brings it near")
	view.queue_free()
