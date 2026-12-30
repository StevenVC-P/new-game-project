class_name TownStructureLayer
extends TownMapLayer

# What the town has built, drawn by TownBuildingPainter from each type's BuildingVisuals
# profile, north to south so nearer roofs overlap farther ones. Families without a house show
# where they live: tents for temporary shelter, a bedroll by the fire for the unsheltered,
# camped on open ground near the town's heart.
#
# What is being built shows too: the founders' stockpile, staked residential plots, building
# sites (TownConstructionPainter), planned roads, scaffolding around upgrades, and fences.
#
# Recorded again only when the development signature changes (TownMapView), never per frame:
# a building's type and place, its upkeep in steps of ten, whether a family works it, how many
# families are camped, and how far each site has come.

func on_lod_changed() -> void:
	queue_redraw()

# The town in strips, lowest first: the plots and sites, the buildings from the back of the town to the front, then the
# camp. Each is drawn again in a frame of its own (TownMapView.redraw_soon): all together took a frame and a half.
const STRIPS: int = 6
var strip: int = -1
var strips: Array[TownStructureLayer] = []

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	for index in range(STRIPS + 2):
		var made: TownStructureLayer = TownStructureLayer.new()
		made.view = map_view
		made.strip = index
		add_child(made)
		strips.append(made)

func rebuild() -> void:
	for made: TownStructureLayer in strips:
		made.queue_redraw()

func set_view_zoom(new_zoom: float) -> void:
	super.set_view_zoom(new_zoom)
	for made: TownStructureLayer in strips:
		made.set_view_zoom(new_zoom)

func _draw() -> void:
	if view == null or view.city == null or strip < 0:
		return
	var city: City = view.city
	if strip == 0:
		draw_planning(city)
		return
	if strip > STRIPS:
		draw_camp(city)
		return
	homes = TownMapView.get_homes(city)
	var order: Array[int] = []
	for index in range(city.buildings.size()):
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool: return building_bottom(city.buildings[a]) < building_bottom(city.buildings[b]))
	for index: int in order.slice(order.size() * (strip - 1) / STRIPS, order.size() * strip / STRIPS):
		var building: Building = city.buildings[index]
		var rect: Rect2 = TownMapStyle.tile_rect(building.tile, building.size)
		TownBuildingPainter.draw(self, rect, LineSpecialties.get_profile(city, building), building_state(building))
		var upgrade: ConstructionProject = city.construction.get_upgrade_project(building.id)
		if upgrade != null:
			TownConstructionPainter.scaffold(self, rect, upgrade.get_progress())
		if building.fenced:
			TownConstructionPainter.fence(self, rect, 1.0)
		else:
			var fencing: ConstructionProject = city.construction.get_fence_project(building.id)
			if fencing != null:
				TownConstructionPainter.fence(self, rect, maxf(0.1, fencing.get_progress()))

# Flat things first: the stockpile, plots, sites, and planned roads lie under the buildings.
func draw_planning(city: City) -> void:
	var stockpile: Vector2i = city.logistics.stockpile_tile
	if stockpile.x >= 0:
		TownConstructionPainter.stockpile(self, TownMapStyle.tile_rect(stockpile, TownLogistics.STOCKPILE_SIZE), lod)
	for plot: Dictionary in city.construction.plots:
		if int(plot["project_id"]) < 0:
			TownConstructionPainter.plot(self, TownMapStyle.tile_rect(plot["tile"], plot["size"]), false)
	for project: ConstructionProject in city.construction.projects:
		match project.kind:
			ConstructionProject.KIND_ROAD:
				for tile: Vector2i in project.road_tiles:
					var center: Vector2 = TownMapStyle.tile_rect(tile).get_center()
					RegionMapLayer.draw_blob(self, center, Vector2(TownMapStyle.TILE * 0.42, TownMapStyle.TILE * 0.36), TownConstructionPainter.CLEARED, 8)
					TownConstructionPainter.stake(self, center + Vector2(-TownMapStyle.TILE * 0.3, -TownMapStyle.TILE * 0.3), 0.7)
			ConstructionProject.KIND_BUILDING:
				TownConstructionPainter.site(self, TownMapStyle.tile_rect(project.tile, project.size), project.get_supply_fraction(), project.get_progress(), lod)

func building_bottom(building: Building) -> float:
	return building.tile.y + building.size.y + building.tile.x * 0.001

# The family in each house, by the building's id (TownMapView.get_homes), while a strip is drawn.
var homes: Dictionary = {}

func building_state(building: Building) -> Dictionary:
	var h: Vector2i = view.hash_tile(building.tile.x, building.tile.y)
	var state: Dictionary = {
		"season": view.city.get_season_index(),
		"variant": LandscapePainter.hash01(h.x, h.y, 300),
		"lod": lod,
		"weathered": 1.0 - float(TownMapView.upkeep_band(building)) / 10.0 if building.needs_maintenance() else 0.0,
		"idle": building.is_production_building() and building.assigned_workers <= 0,
		"material": building.material,
	}
	if building.is_house():
		var family: Household = homes.get(building.id, null)
		state["lit"] = family != null
		state["rung"] = HomeLadder.SETTLERS if family == null else family.ladder_rung
	return state

func draw_camp(city: City) -> void:
	var camped: Array[String] = TownMapView.camped_households(city)
	if camped.is_empty():
		return
	var spots: Array[Vector2i] = view.camp_spots(camped.size())
	for i in range(mini(spots.size(), camped.size())):
		var center: Vector2 = (Vector2(spots[i]) + Vector2(0.5, 0.55)) * TownMapStyle.TILE
		if camped[i] == Household.RESIDENCE_UNSHELTERED:
			TownBuildingPainter.bedroll(self, center, TownMapStyle.TILE * 0.8)
			TownBuildingPainter.fire_ring(self, center + Vector2(TownMapStyle.TILE * 0.55, TownMapStyle.TILE * 0.1), TownMapStyle.TILE * 0.16, true)
		else:
			TownBuildingPainter.tent(self, center, TownMapStyle.TILE * 0.85)
