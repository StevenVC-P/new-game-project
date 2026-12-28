extends SceneTree

# How the maps show the player's own towns: a city drawn larger than a town on the regional map, and every
# town of the realm on the world map without entering the world's data.

var failure_count: int = 0

func _init() -> void:
	test_a_city_outgrows_a_town()
	test_streets_are_laid_quickly()
	test_the_realm_on_the_world_map()
	if failure_count > 0:
		push_error("Realm maps validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Realm maps validation passed.")
	quit()

func get_geometry() -> RegionMapGeometry:
	var tiles: Array = []
	for y in range(40):
		var row: Array = []
		for x in range(40):
			row.append({"type": "land", "has_forest": false, "is_fertile": true, "resource": "none", "has_road": false, "has_ford": false})
		tiles.append(row)
	var geometry: RegionMapGeometry = RegionMapGeometry.new()
	geometry.begin(tiles, Vector2i.ZERO)
	return geometry

func test_a_city_outgrows_a_town() -> void:
	var last: int = 0
	for people: int in [800, 5000, 40000, 100000]:
		var drawn: int = RegionMapGeometry.get_city_buildings(people)
		_check(drawn > last, "a place of %d people should show more houses than a smaller one (%d)" % [people, drawn])
		last = drawn
	_check(RegionMapGeometry.get_city_buildings(500000) <= RegionMapGeometry.MOST_BUILDINGS, "the houses drawn should have a limit")
	_check(RegionMapGeometry.get_city_buildings(300) == 0, "a small town is drawn from its own buildings")
	var town: RegionMapGeometry.SettlementShape = get_geometry().add_settlement(-1, "Holtham", Vector2(20, 20), RegionMapStyle.TIER_LARGE_TOWN, true, 60)
	var city: RegionMapGeometry.SettlementShape = get_geometry().add_settlement(-1, "Holtham", Vector2(20, 20), RegionMapStyle.TIER_GREAT_CITY, true, 420)
	_check(town.old_wall_radius == 0.0 and city.old_wall_radius > 0.0, "only a city has built past its old wall")
	_check(city.enclosure_radius > town.enclosure_radius * 1.6, "a great city should cover far more ground (%.0f against %.0f)" % [city.enclosure_radius, town.enclosure_radius])
	_check(city.wall.size() == RegionMapGeometry.WALL_SIDES and city.buildings.all(func(b: RegionMapGeometry.BuildingShape) -> bool: return b.position.distance_to(city.center) < city.enclosure_radius), "a wall should go round the city's houses")
	_check(city.buildings.size() == 420, "a great city should find room for its houses (%d)" % city.buildings.size())
	_check(city.buildings.filter(func(b: RegionMapGeometry.BuildingShape) -> bool: return b.kind == "church").size() >= 5, "a city should have a church to each parish")
	_check(RegionMapGeometry.get_tier_of_world_town(WorldMapData.TIER_GREAT_CITY) == RegionMapStyle.TIER_GREAT_CITY, "another people's great city should be drawn as one")

# The regional map is laid out again whenever a month changes a town.
func test_streets_are_laid_quickly() -> void:
	var geometry: RegionMapGeometry = get_geometry()
	var began: int = Time.get_ticks_msec()
	var city: RegionMapGeometry.SettlementShape = geometry.add_settlement(-1, "Holtham", Vector2(20, 20), RegionMapStyle.TIER_GREAT_CITY, true, 700)
	var streets: int = Time.get_ticks_msec() - began
	geometry.build_fields(city)
	print("streets %d ms, with fields %d ms, %d houses, %d fields" % [streets, Time.get_ticks_msec() - began, city.buildings.size(), geometry.fields.size()])
	_check(streets < 400, "laying out a great city took %d ms" % streets)

func test_the_realm_on_the_world_map() -> void:
	var layer: WorldRealmLayer = WorldRealmLayer.new()
	var entries: Array[Dictionary] = [
		{"name": "Seat", "position": Vector2(100, 100), "people": 300, "seat": true},
		{"name": "Near", "position": Vector2(101, 100), "people": 90000, "seat": false},
		{"name": "Far", "position": Vector2(400, 100), "people": 200, "seat": false}]
	layer.set_towns(entries)
	var far_out: Array[Dictionary] = layer.get_shown(0.4)
	_check(far_out.size() == 2, "towns that would touch should share a symbol (%d shown)" % far_out.size())
	_check(WorldRealmLayer.describe(far_out[0]) == "Seat and 1 more", "the seat should stand for those beside it, was: " + WorldRealmLayer.describe(far_out[0]))
	_check(layer.get_shown(60.0).size() == 3, "near in, every town should have its own symbol")
	_check(layer.towns[1].tier == WorldMapData.TIER_GREAT_CITY, "a town's symbol should follow its people")
	layer.free()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
