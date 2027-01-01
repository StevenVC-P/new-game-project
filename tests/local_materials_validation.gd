extends SceneTree

# Local materials (LocalMaterials, BuildingLook; docs/LOCAL_MATERIALS.md): every climate's two woods stand in their shares; the store
# knows what was felled and quarried; what is planned is settled in a kind, with its work, wear, warmth and weakness in a quake; walls
# of earth where wood is short; the rock follows the plates; all of it kept in a save, and none of it with the switch off.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_stands()
	test_the_store_knows_its_wood()
	test_kinds_are_settled()
	test_families_choose_their_wood()
	test_earth()
	test_rock()
	test_quakes()
	test_kept_in_a_save()
	test_off()
	test_looks()
	if failure_count > 0:
		push_error("Local materials validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Local materials validation passed.")
	quit()

func town(family: String = "temperate", temperature: float = 0.55, moisture: float = 0.6) -> City:
	var city: City = ConstructionTest.make_city()
	city.local_map = HuntingTest.open_map([Rect2i(2, 2, 12, 12)])
	city.logistics.mark_layout_changed()
	city.site_profile = SettlementSiteProfile.new()
	city.site_profile.climate = {"temperature": temperature, "moisture": moisture, "family": family, "tree_temperature": temperature}
	city.influence.enabled = true
	city.resources["food"] = 5000
	city.resources["wood"] = 200
	city.resources["tools"] = 50
	return city

func test_stands() -> void:
	for clime: int in LocalMaterials.WOODS_OF.size():
		var hard: int = 0
		var changes: int = 0
		for y: int in 200:
			for x: int in 200:
				var here: bool = LocalMaterials.is_hard_at(Vector2i(x, y), clime)
				hard += 1 if here else 0
				changes += 1 if here != LocalMaterials.is_hard_at(Vector2i(x + 1, y), clime) else 0
		var share: float = float(LocalMaterials.WOODS_OF[clime][2])
		_check(absf(hard / 40000.0 - share) < 0.09, "%s woods are about %.2f hard (%.2f)" % [TownFolkDress.CLIMES[clime], share, hard / 40000.0])
		_check(changes < 40000 * 0.12, "and grow in stands, not tree by tree (%d changes)" % changes)
		_check(LocalMaterials.is_hardwood(LocalMaterials.WOODS_OF[clime][0]) and not LocalMaterials.is_hardwood(LocalMaterials.WOODS_OF[clime][1]), "a hard and a soft wood each")

# A wooded tile of one kind on the town's map.
func find_tree(city: City, hard: bool) -> Vector2i:
	for y: int in city.local_map.size():
		for x: int in city.local_map[y].size():
			if city.local_map[y][x]["has_trees"] == true and LocalMaterials.is_hardwood(LocalMaterials.get_wood_at(city, Vector2i(x, y))) == hard:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func test_the_store_knows_its_wood() -> void:
	var city: City = town()
	_check(is_equal_approx(LocalMaterials.get_hard_share(city), 0.7), "before any is felled the store is as the land is")
	for hard: bool in [true, false]:
		var tile: Vector2i = find_tree(city, hard)
		if tile.x < 0:
			continue
		city.hardwood_share = 0.5
		city.resources["wood"] = 10
		var cut: int = city.woodland.cut_from(tile, 10)
		_check(cut > 0 and is_equal_approx(city.hardwood_share, (5.0 + (cut if hard else 0)) / (10.0 + cut)), "felling %s moves the store's share (%.2f)" % ["hardwood" if hard else "softwood", city.hardwood_share])

func test_kinds_are_settled() -> void:
	var plain: float = EconomyBalance.get_build_work_days("toolmaker")
	for case: Array in [[1.0, "oak", 1.15, 1.2], [0.0, "pine", 0.9, 0.9]]:
		var city: City = town()
		city.hardwood_share = case[0]
		var project: ConstructionProject = city.construction.request_building("toolmaker", Vector2i(30, 24))
		_check(project != null and project.wood_kind == case[1], "the town builds of what it felled: %s" % case[1])
		_check(is_equal_approx(project.work_required, plain * float(case[2])), "%s takes its own time to raise" % case[1])
		var building: Building = Building.new(-1, "toolmaker")
		building.material = project.material
		LocalMaterials.finish(city, project, building)
		_check(building.get_maintenance_interval() == int(round(EconomyBalance.get_maintenance_interval("toolmaker") * float(case[3]))), "and wears at its own pace (%d)" % building.get_maintenance_interval())
	var digger: City = town()
	var well: ConstructionProject = digger.construction.request_building(Building.BUILDING_WELL, Vector2i(30, 24), ConstructionProject.REQUESTED_BY_TOWN, -1, -1, EconomyBalance.MATERIAL_EARTH)
	_check(well != null and well.material == EconomyBalance.MATERIAL_TIMBER and well.wood_kind == "" and is_equal_approx(well.work_required, EconomyBalance.get_build_work_days(Building.BUILDING_WELL)), "a well is as much digging whatever its frame")
	var mixed: City = town()
	mixed.hardwood_share = 0.5
	mixed.resources["wood"] = 20
	var taken: ConstructionProject = mixed.construction.request_building("toolmaker", Vector2i(30, 24))
	var wood: float = float(taken.materials_needed["wood"])
	_check(is_equal_approx(mixed.hardwood_share, (10.0 - (wood if taken.wood_kind == "oak" else 0.0)) / (20.0 - wood)), "what a building takes is gone from its own kind")
	var stony: City = town()
	stony.resources["stone_blocks"] = 100
	stony.quarried_stone = LocalMaterials.GRANITE
	var granite: ConstructionProject = stony.construction.request_building("toolmaker", Vector2i(30, 24), ConstructionProject.REQUESTED_BY_TOWN, -1, -1, EconomyBalance.MATERIAL_STONE)
	_check(granite.stone_kind == LocalMaterials.GRANITE and is_equal_approx(granite.work_required, plain * EconomyBalance.STONE_WORK_FACTOR * 1.15), "granite walls, slower than stone's own slowness")
	_check(granite.wood_kind != "", "on a frame of wood of a kind")
	var log_home: Building = Building.new(-1, "house")
	log_home.wood_kind = "pine"
	var frame_home: Building = Building.new(-1, "house")
	frame_home.wood_kind = "oak"
	_check(LocalMaterials.get_warmth(log_home) < LocalMaterials.get_warmth(frame_home) and LocalMaterials.get_warmth(frame_home) == 1.0, "logs are warmer than a frame")

func test_families_choose_their_wood() -> void:
	var city: City = town()
	city.hardwood_share = 0.5
	var family: Household = city.households[0]
	family.housing_status = Household.RESIDENCE_HOUSED
	var hard: int = 0
	for round_index: int in 40:
		city.construction.next_project_id = 1000 + round_index
		hard += 1 if LocalMaterials.is_hardwood(LocalMaterials.choose_wood(city, 6, family)) else 0
	var again: String = LocalMaterials.choose_wood(city, 6, family)
	_check(again == LocalMaterials.choose_wood(city, 6, family), "the same choice twice over")
	city.hardwood_share = 0.01
	_check(LocalMaterials.choose_wood(city, 6, family) == "pine", "no family frames in oak the store hasn't got")
	city.hardwood_share = 0.99
	_check(LocalMaterials.choose_wood(city, 6, family) == "oak", "nor lays logs it hasn't got")
	print("LOCAL a family with both to hand took oak %d times of 40" % hard)

# Just enough wood for a house of earth, past what the store keeps back.
func get_wood_for_earth(city: City) -> int:
	var reserve: Dictionary = EssentialsFirst.adjust_reserve(city, FamilyDevelopment.STORE_RESERVE, [] as Array[String])
	return int(reserve["wood"]) + int(EconomyBalance.get_build_cost("house", EconomyBalance.MATERIAL_EARTH)["wood"])

func test_earth() -> void:
	var timber: Dictionary = EconomyBalance.get_build_cost("house")
	var earth: Dictionary = EconomyBalance.get_build_cost("house", EconomyBalance.MATERIAL_EARTH)
	_check(int(earth["wood"]) * 2 < int(timber["wood"]) and earth.keys().size() == timber.keys().size(), "earth saves most of the wood and asks for nothing else")
	_check(EconomyBalance.get_build_work_days("house", EconomyBalance.MATERIAL_EARTH) > EconomyBalance.get_build_work_days("house", EconomyBalance.MATERIAL_STONE), "and is the most work")
	var bare: City = town("arid", 0.8, 0.2)
	for row: Array in bare.local_map:
		for tile: Dictionary in row:
			tile["has_trees"] = false
	var family: Household = bare.households[0]
	bare.resources["wood"] = get_wood_for_earth(bare)
	_check(LocalMaterials.is_short_of_trees(bare), "a land without trees is short of them")
	if not CultureValues.has_value(family.values, "simple_living"):
		_check(FamilyDevelopment.choose_home_type(bare, family) == Building.BUILDING_HOUSE, "a family there builds a house on the little wood earth needs")
		_check(FamilyDevelopment.choose_material(bare, family) == EconomyBalance.MATERIAL_EARTH, "of earth")
	var wooded: City = town()
	wooded.resources["wood"] = get_wood_for_earth(wooded)
	_check(not LocalMaterials.is_short_of_trees(wooded), "a wooded land is not")
	_check(FamilyDevelopment.choose_home_type(wooded, wooded.households[0]) == "hut", "and there a family waits for timber in a hut, as before")
	for case: Array in [["arid", 0.2, 1.0], ["temperate", 0.6, EconomyBalance.EARTH_UPKEEP_RAIN]]:
		var city: City = town(case[0], 0.6, case[1])
		var project: ConstructionProject = city.construction.request_building("toolmaker", Vector2i(30, 24), ConstructionProject.REQUESTED_BY_TOWN, -1, -1, EconomyBalance.MATERIAL_EARTH)
		var building: Building = Building.new(-1, "toolmaker")
		building.material = project.material
		LocalMaterials.finish(city, project, building)
		_check(is_equal_approx(building.wear_factor, float(case[2])), "earth wears by the rain (%s)" % case[0])

func test_rock() -> void:
	var site: Vector2i = Vector2i(400, 300)
	var here: Array = [site.x * 4, site.y * 4, 200]
	_check(LocalMaterials.get_rock_of({"ores": [["copper"] + here]}, site) == LocalMaterials.BASALT, "where the fires brought copper the rock is basalt")
	_check(LocalMaterials.get_rock_of({"ores": [["tin"] + here]}, site) == LocalMaterials.GRANITE, "where old granite left tin it is granite")
	_check(LocalMaterials.get_rock_of({"rock": "slate", "ores": [["tin"] + here]}, site) == "slate", "a town keeps the rock it was founded on")
	var found: Dictionary = {}
	for index: int in 400:
		var rock: String = LocalMaterials.get_rock_of({"family": "temperate"}, Vector2i(index * LocalMaterials.ROCK_REACH, index * 7))
		found[rock] = int(found.get(rock, 0)) + 1
	_check(found.size() == 4 and found.values().min() > 30, "elsewhere every rock has its country (%s)" % found)
	_check(LocalMaterials.get_stone_of({"stone_kind": "limestone"}, "granite") == LocalMaterials.LIMESTONE, "limestone in granite country is limestone")
	var city: City = town()
	city.local_map[30][30].merge({"resource": "stone", "type": "rough", "deposit_left": 50, "stone_kind": "limestone"}, true)
	TownDeposits.extract(city, Building.new(-1, "quarry", Vector2i(30, 30), Vector2i(2, 2)), 3)
	_check(LocalMaterials.get_stone(city) == LocalMaterials.LIMESTONE, "the store holds what was last quarried (%s)" % LocalMaterials.get_stone(city))

func test_quakes() -> void:
	var city: City = town()
	var building: Building = Building.new(-1, "house")
	var shaken: Array[float] = []
	for made: Array in [["timber", "oak"], ["timber", "pine"], ["dressed_stone", "oak"], ["stone", "oak"], ["brick", "oak"], ["earth", "pine"]]:
		building.material = made[0]
		building.wood_kind = made[1]
		shaken.append(LocalMaterials.get_shaken(city, building))
	var sorted: Array[float] = shaken.duplicate()
	sorted.sort()
	_check(shaken == sorted and shaken[0] < shaken[1] and shaken[5] > shaken[4], "a hardwood frame stands best in a quake and earth worst (%s)" % [shaken])

func test_kept_in_a_save() -> void:
	var city: City = town()
	city.hardwood_share = 0.31
	city.quarried_stone = LocalMaterials.SLATE
	city.resources["stone_blocks"] = 100
	city.construction.request_building("toolmaker", Vector2i(30, 24), ConstructionProject.REQUESTED_BY_TOWN, -1, -1, EconomyBalance.MATERIAL_STONE)
	var standing: Building = Building.new(-1, "toolmaker", Vector2i(40, 24), Vector2i(2, 2))
	standing.wood_kind = "pine"
	standing.stone_kind = "slate"
	standing.wear_factor = 0.9
	city.add_building(standing, null)
	var loaded: City = GameState.restore_city(GameState.capture_city(city))
	_check(is_equal_approx(loaded.hardwood_share, city.hardwood_share) and loaded.quarried_stone == "slate", "the store's kinds are saved")
	var project: ConstructionProject = loaded.construction.projects[0]
	_check(project.stone_kind == "slate" and project.wood_kind == city.construction.projects[0].wood_kind, "and a project's")
	var building: Building = loaded.buildings[loaded.buildings.size() - 1]
	_check(building.wood_kind == "pine" and building.stone_kind == "slate" and is_equal_approx(building.wear_factor, 0.9), "and a building's")

func test_off() -> void:
	var city: City = town()
	city.set_meta(SprintDefaults.get_off_meta(LocalMaterials.SWITCH), true)
	var tile: Vector2i = find_tree(city, true)
	city.woodland.cut_from(tile, 5)
	_check(city.hardwood_share < 0.0, "off, the store keeps no account of kinds")
	var project: ConstructionProject = city.construction.request_building("toolmaker", Vector2i(30, 24), ConstructionProject.REQUESTED_BY_TOWN, -1, -1, EconomyBalance.MATERIAL_EARTH)
	_check(project.material == EconomyBalance.MATERIAL_TIMBER and project.wood_kind == "" and is_equal_approx(project.work_required, EconomyBalance.get_build_work_days("toolmaker")), "a building is plain timber at plain timber's work, and there is no earth")
	_check(LocalMaterials.get_shaken(city, Building.new()) == 1.0 and not LocalMaterials.get_materials(city).has(EconomyBalance.MATERIAL_EARTH), "and nothing else differs")

# Every kind has its tree, its colour and its roof, in every climate.
func test_looks() -> void:
	for wood: String in LocalMaterials.HARDWOODS + LocalMaterials.SOFTWOODS:
		_check(BuildingLook.WOODS.has(wood) and TownNaturePainter.KINDS.has(wood), "%s has a tree and a timber" % wood)
	for stone: String in LocalMaterials.HARD_STONES + ([LocalMaterials.SANDSTONE, LocalMaterials.LIMESTONE] as Array[String]):
		_check(BuildingLook.STONES.has(stone) and BuildingLook.SLABS.has(stone), "%s has a wall and a roof" % stone)
	for clime: int in TownFolkDress.CLIMES.size():
		var looks: Dictionary = {}
		for material: String in EconomyBalance.MATERIALS + ([EconomyBalance.MATERIAL_EARTH] as Array[String]):
			for wood: int in 2:
				var state: Dictionary = {"material": material, "wood": LocalMaterials.WOODS_OF[clime][wood], "stone": "granite", "clime": clime, "rung": 1, "season": 1}
				var colours: Array[Color] = BuildingLook.dress(state, BuildingVisuals.get_profile("house"))
				looks[[state["build"], colours[1].to_html()]] = true
				_check((state["roofing"] == TownInk.FLAT) == (clime == TownFolkDress.DESERT), "flat roofs are the desert's")
		_check(looks.size() == 6, "six ways of building look like six in %s (%d)" % [TownFolkDress.CLIMES[clime], looks.size()])

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAIL: " + message)
