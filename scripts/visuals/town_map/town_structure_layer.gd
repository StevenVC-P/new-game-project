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
# Each building is a sheet of its own (Stand), recorded again only when its own look changes: its line of work, its upkeep in
# steps of ten, whether a family works it or lives in it, the season, how far a scaffold or fence has come. Drawing a building
# takes most of a millisecond, so when many change at once, as when the season turns or the player comes nearer, they are
# drawn again a few to a frame.

const STANDS_A_FRAME: int = 4

class Stand extends Node2D:
	var layer: TownStructureLayer
	var building: Building
	var look: int = 0
	var is_drawn: bool = false

	func _draw() -> void:
		is_drawn = true
		layer.draw_building(self, building)

var planning: TownFeatureLayer.Canvas = null
var row: Node2D = null
var camp: TownFeatureLayer.Canvas = null
# {a building's id: its stand}, and those to be drawn again.
var stands: Dictionary = {}
var due: Array[Stand] = []

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	planning = TownFeatureLayer.Canvas.new()
	planning.painter = draw_planning
	add_child(planning)
	row = Node2D.new()
	add_child(row)
	camp = TownFeatureLayer.Canvas.new()
	camp.painter = draw_camp
	add_child(camp)

# Another town: every building at once.
func rebuild() -> void:
	for stand: Stand in stands.values():
		stand.free()
	stands.clear()
	due.clear()
	refresh()

# The town has changed somewhere: find the buildings that look different.
func refresh() -> void:
	planning.queue_redraw()
	camp.queue_redraw()
	var city: City = view.city
	var here: Dictionary = {}
	if city != null:
		homes = TownMapView.get_homes(city)
		works = LandWays.get_works(city)
		stuff = get_stuff(city, view.climate)
		var order: Array[Building] = city.buildings.duplicate()
		order.sort_custom(func(a: Building, b: Building) -> bool: return building_bottom(a) < building_bottom(b))
		for place: int in order.size():
			var building: Building = order[place]
			here[building.id] = true
			var stand: Stand = stands.get(building.id, null)
			if stand == null:
				stand = Stand.new()
				stand.layer = self
				stands[building.id] = stand
				row.add_child(stand)
			stand.building = building
			if stand.get_index() != place:
				row.move_child(stand, place)
			var look: int = get_look(city, building)
			if look != stand.look:
				stand.look = look
				if stand.is_drawn and not due.has(stand):
					due.append(stand)
	for id: Variant in stands.keys():
		if not here.has(id):
			due.erase(stands[id])
			(stands[id] as Stand).free()
			stands.erase(id)

func on_lod_changed() -> void:
	if planning == null:
		return
	planning.queue_redraw()
	due.clear()
	for stand: Stand in stands.values():
		if stand.is_drawn:
			due.append(stand)
	# Those the player is looking at first.
	var middle: Vector2 = view.camera_center / TownMapStyle.TILE
	due.sort_custom(func(a: Stand, b: Stand) -> bool: return Vector2(a.building.tile).distance_squared_to(middle) < Vector2(b.building.tile).distance_squared_to(middle))

# Draws the next few again. True when there were any.
func advance() -> bool:
	if due.is_empty():
		return false
	for stand: Stand in due.slice(0, STANDS_A_FRAME):
		stand.queue_redraw()
	due = due.slice(STANDS_A_FRAME)
	return true

func get_look(city: City, building: Building) -> int:
	var upgrade: ConstructionProject = city.construction.get_upgrade_project(building.id)
	var fencing: ConstructionProject = null if building.fenced else city.construction.get_fence_project(building.id)
	var state: Dictionary = building_state(building)
	state.erase("lod")
	return hash([building.type, building.tile, building.size, building.fenced, ProductLines.get_specialty(city, building), state, -1 if upgrade == null else int(upgrade.get_progress() * 10.0), -1 if fencing == null else int(fencing.get_progress() * 10.0)])

func draw_building(canvas: Node2D, building: Building) -> void:
	var city: City = view.city
	var rect: Rect2 = TownMapStyle.tile_rect(building.tile, building.size)
	TownBuildingPainter.draw(canvas, rect, LineSpecialties.get_profile(city, building), building_state(building))
	var upgrade: ConstructionProject = city.construction.get_upgrade_project(building.id)
	if upgrade != null:
		TownConstructionPainter.scaffold(canvas, rect, upgrade.get_progress())
	if building.fenced:
		TownConstructionPainter.fence(canvas, rect, 1.0)
	else:
		var fencing: ConstructionProject = city.construction.get_fence_project(building.id)
		if fencing != null:
			TownConstructionPainter.fence(canvas, rect, maxf(0.1, fencing.get_progress()))

# Flat things first: the stockpile, plots, sites, and planned roads lie under the buildings.
func draw_planning(canvas: CanvasItem) -> void:
	var city: City = view.city
	if city == null:
		return
	var stockpile: Vector2i = city.logistics.stockpile_tile
	if stockpile.x >= 0:
		TownConstructionPainter.stockpile(canvas, TownMapStyle.tile_rect(stockpile, TownLogistics.STOCKPILE_SIZE), lod)
	for rack: Dictionary in KeptCatch.get_racks(city):
		var tile: Rect2 = TownMapStyle.tile_rect(rack["at"], Vector2i.ONE)
		TownTradePainter.put(canvas, rack["what"], TownBuildingPainter.spot(tile, 12.0, 20.0), tile.size.x / 8.0, {"lod": lod})
	for spot: Dictionary in TownScars.get_spots(city):
		var lost: Rect2 = TownMapStyle.tile_rect(spot["at"], Vector2i.ONE)
		if spot["state"] == TownScars.SHELL:
			ScarPainter.shell(canvas, lost, posmod((spot["at"] as Vector2i).x, 2))
		else:
			ScarPainter.bare(canvas, lost)
	for scar: Dictionary in LandCompanies.get_scars(city):
		TownSignPainter.scar(canvas, scar, city, lod)
	for place: Dictionary in LandWays.get_places(city):
		TownSignPainter.place(canvas, place, LandWays.get_signs(city), city, lod)
	for one: Dictionary in TownMonuments.get_list(city):
		if int(one["lost"]) < 0 and (one["at"] as Vector2i).x >= 0:
			TownMonumentPainter.draw(canvas, one, TownMonuments.get_wear(city, one), lod)
		elif one["form"] != "post" and city.construction.day - int(one["lost"]) < EconomyBalance.MONUMENT_RUBBLE_YEARS * Calendar.DAYS_PER_YEAR and KeptCatch.is_open(city, one["at"]):
			TownMonumentPainter.broken(canvas, one["at"], lod)
	if LandWays.is_loud(city):
		var ask: Dictionary = LandWays.get_state(city)["ask"]
		TownSignPainter.asked(canvas, LandWays.gather(city, ask["at"], ask["place"]) if ask["kind"] == LandWays.ASK_KEEP else LandWays.get_standing(city).filter(func(place: Dictionary) -> bool: return place["at"] == ask["at"])[0]["tiles"])
	for plot: Dictionary in city.construction.plots:
		if int(plot["project_id"]) < 0:
			TownConstructionPainter.plot(canvas, TownMapStyle.tile_rect(plot["tile"], plot["size"]), false)
	for project: ConstructionProject in city.construction.projects:
		match project.kind:
			ConstructionProject.KIND_ROAD:
				for tile: Vector2i in project.road_tiles:
					var center: Vector2 = TownMapStyle.tile_rect(tile).get_center()
					RegionMapLayer.draw_blob(canvas, center, Vector2(TownMapStyle.TILE * 0.42, TownMapStyle.TILE * 0.36), TownConstructionPainter.CLEARED, 8)
					TownConstructionPainter.stake(canvas, center + Vector2(-TownMapStyle.TILE * 0.3, -TownMapStyle.TILE * 0.3), 0.7)
			ConstructionProject.KIND_BUILDING:
				TownConstructionPainter.site(canvas, TownMapStyle.tile_rect(project.tile, project.size), project.get_supply_fraction(), project.get_progress(), lod)

func building_bottom(building: Building) -> float:
	return building.tile.y + building.size.y + building.tile.x * 0.001

# The family in each house, by the building's id (TownMapView.get_homes).
var homes: Dictionary = {}
# What each family works at (LandWays.get_works).
var works: Dictionary = {}
# What the land here gives, for what was built before the kinds were written down (LocalMaterials): {"clime", "wood", "stone"}.
var stuff: Dictionary = {}

func building_state(building: Building) -> Dictionary:
	var h: Vector2i = view.hash_tile(building.tile.x, building.tile.y)
	var state: Dictionary = {
		"season": view.city.get_season_index(),
		"variant": LandscapePainter.hash01(h.x, h.y, 300),
		"lod": lod,
		"weathered": 1.0 - float(TownMapView.upkeep_band(building)) / 10.0 if building.needs_maintenance() else 0.0,
		"idle": building.is_production_building() and building.assigned_workers <= 0,
		"material": building.material,
		"wood": building.wood_kind if building.wood_kind != "" else stuff["wood"],
		"stone": building.stone_kind if building.stone_kind != "" else stuff["stone"],
		"clime": stuff["clime"],
	}
	if building.is_house():
		var family: Household = homes.get(building.id, null)
		state["lit"] = family != null
		state["rung"] = HomeLadder.SETTLERS if family == null else family.ladder_rung
		state["sign"] = LandWays.get_door_sign(view.city, family, str(works.get(family.id, "")) if family != null else "")
	elif not building.is_production_building():
		state["signs"] = LandWays.get_signs(view.city)
	return state

static func get_stuff(city: City, climate: Dictionary) -> Dictionary:
	var clime: int = TownFolkDress.get_clime(climate)
	return {"clime": clime, "wood": LocalMaterials.WOODS_OF[clime][0 if float(LocalMaterials.WOODS_OF[clime][2]) >= 0.5 else 1], "stone": LocalMaterials.get_stone(city)}

func draw_camp(canvas: CanvasItem) -> void:
	var city: City = view.city
	if city == null:
		return
	var camped: Array[String] = TownMapView.camped_households(city)
	if camped.is_empty():
		return
	var spots: Array[Vector2i] = view.camp_spots(camped.size())
	for i in range(mini(spots.size(), camped.size())):
		var center: Vector2 = (Vector2(spots[i]) + Vector2(0.5, 0.55)) * TownMapStyle.TILE
		if camped[i] == Household.RESIDENCE_UNSHELTERED:
			TownBuildingPainter.bedroll(canvas, center, TownMapStyle.TILE * 0.8)
			TownBuildingPainter.fire_ring(canvas, center + Vector2(TownMapStyle.TILE * 0.55, TownMapStyle.TILE * 0.1), TownMapStyle.TILE * 0.16, true)
		else:
			TownBuildingPainter.tent(canvas, center, TownMapStyle.TILE * 0.95, spots[i].x * 7 + spots[i].y * 3)
