class_name TownOverlayLayer
extends TownMapLayer

# What the player needs to read off the town, in four sheets, each drawn again only when what is on it can have changed
# (looking over the whole map's homes land every frame cost a third of the frame): the building being placed
# (a ghost of it on a green or red footprint), hover and selection, the selected family's home
# and work, who works each workplace (a badge in the family's color, or a red vacancy badge),
# upkeep (a slim plate under each workplace), each house's family (a pennant in its color),
# families walking their routes between home and work, carriers taking goods to the store, and
# builders carrying materials to their sites, all along the routes that wear the paths; how far
# each site has come (a plate: materials, then work), the road being laid, woods marked for
# clearing, and for the selected workplace the routes its goods and family travel (to the
# nearest store, from home).
#
# Badges and plates keep their size on screen so they stay readable when zoomed out; walkers
# and pennants are part of the scene and scale with it.

const BADGE_RADIUS_PX: float = 5.5
const PLATE_HEIGHT_PX: float = 4.0
const COLOR_SUPPLY: Color = Color(0.72, 0.52, 0.30)
const COLOR_WORK: Color = Color(0.96, 0.80, 0.36)
const COLOR_HAUL_ROUTE: Color = Color(0.96, 0.72, 0.30, 0.9)
const COLOR_COMMUTE_ROUTE: Color = Color(0.70, 0.86, 0.98, 0.9)
const COLOR_CLEARING: Color = Color(0.95, 0.56, 0.22)
const COLOR_KEPT_WOODS: Color = Color(0.35, 0.8, 0.95)
const COLOR_QUARREL: Color = Color(0.86, 0.36, 0.24)
const COLOR_ASKED: Color = Color(1.0, 0.86, 0.36)
const COLOR_TILLING: Color = Color(0.62, 0.42, 0.22)
# Ground the player opened for families' workplaces (influence prototype).
const COLOR_WORK_GROUND: Color = Color(0.48, 0.66, 0.92)
# Residential land (HomeSites): set aside for homes, and the part the community prefers.
const COLOR_RESIDENTIAL: Color = Color(0.93, 0.82, 0.55)
const COLOR_PREFERRED: Color = Color(0.98, 0.62, 0.36)
const RESIDENTIAL_SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
# What is carried on an errand: on the way there, and home again.
const ERRAND_GEAR: Dictionary = {
	"water": [TownFolkPainter.PAILS, TownFolkPainter.PAILS],
	"firewood": [TownFolkPainter.NOTHING, TownFolkPainter.FIREWOOD],
	"store": [TownFolkPainter.BASKET, TownFolkPainter.SACK],
}

# Routes shown for the selected workplace, kept until the selection or the layout changes.
var route_key: Array = []
var routes: Array = []
# Walkers' paths in map units, by [kind, id], and the routes version they were made from.
var walker_paths: Dictionary = {}
var walker_paths_version: int = -1

var ghost: TownFeatureLayer.Canvas = null

# The sheets, lowest first: families' pennants; whoever is walking; the homes land; badges, plates and marked tiles; and what the
# player points at or has chosen.
const PENNANTS: String = "Pennants"
const WALKERS: String = "Walkers"
const LAND: String = "Land"
const MARKS: String = "Marks"
const CHOSEN: String = "Chosen"
# Marks and pennants stand for this long at most, whatever happens.
const STANDS_MSEC: int = 2000
var sheet: String = ""
var sheets: Dictionary = {}
# The player did something (main._input), which may have marked land or moved a family.
var is_stale: bool = true
var drawn_for: Array = []
var drawn_msec: int = 0
var walked_at: float = -1.0

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	for named: String in [PENNANTS, WALKERS, LAND, MARKS, CHOSEN]:
		var made: TownOverlayLayer = TownOverlayLayer.new()
		made.view = map_view
		made.sheet = named
		made.name = named
		add_child(made)
		sheets[named] = made
	ghost = TownFeatureLayer.Canvas.new()
	ghost.name = "Ghost"
	ghost.painter = paint_ghost
	ghost.modulate = Color(1.0, 1.0, 1.0, 0.6)
	add_child(ghost)

func refresh() -> void:
	if view.city == null:
		return
	(sheets[CHOSEN] as TownOverlayLayer).queue_redraw()
	ghost.queue_redraw()
	if view.walker_time != walked_at or is_stale:
		walked_at = view.walker_time
		(sheets[WALKERS] as TownOverlayLayer).queue_redraw()
	var now: Array = [view.city.get_instance_id(), view.city.construction.day, view.city.buildings.size(), view.city.construction.projects.size(), zoom, view.preview_type, view.lens]
	if is_stale or now != drawn_for or Time.get_ticks_msec() - drawn_msec > STANDS_MSEC:
		drawn_for = now
		drawn_msec = Time.get_ticks_msec()
		is_stale = false
		(sheets[PENNANTS] as TownOverlayLayer).queue_redraw()
		(sheets[MARKS] as TownOverlayLayer).queue_redraw()
		var land: int = read_homes_land(view.city)
		if land != homes_land or zoom != land_zoom:
			homes_land = land
			land_zoom = zoom
			(sheets[LAND] as TownOverlayLayer).queue_redraw()

# The land set aside for homes, as one number: it seldom changes, and drawing it takes 30 ms.
var homes_land: int = 0
var land_zoom: float = -1.0

func read_homes_land(city: City) -> int:
	var levels: PackedByteArray = PackedByteArray()
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			levels.append(int(tile.get(HomeSites.RESIDENTIAL_KEY, HomeSites.LAND_NONE)))
	return hash(levels)

func rebuild() -> void:
	is_stale = true

func set_view_zoom(new_zoom: float) -> void:
	super.set_view_zoom(new_zoom)
	for named: String in sheets:
		(sheets[named] as TownOverlayLayer).set_view_zoom(new_zoom)

func _draw() -> void:
	if view == null or view.city == null:
		return
	var city: City = view.city
	match sheet:
		PENNANTS:
			for household: Household in city.households:
				var index: int = household.residence_building_id
				if index >= 0 and index < city.buildings.size() and city.buildings[index].is_house():
					draw_pennant(city, city.buildings[index], household)
		WALKERS:
			meet_families(city)
			draw_walkers(city)
			draw_errand_walkers(city)
			draw_builders(city)
			draw_children(city)
			show_crowd()
		MARKS:
			# A grown town's work is in its quarters, and many an old workshop stands empty for good: no cause for alarm.
			var has_quarters: bool = TownQuarters.get_people(city) > 0
			for building: Building in city.buildings:
				if building.is_production_building() and not (has_quarters and building.assigned_workers <= 0):
					draw_workplace_marks(building)
			draw_site_plates(city)
			draw_clearing(city)
			draw_stakes(city)
		LAND:
			draw_residential(city)
		CHOSEN:
			draw_asked_spots(city)
			draw_routes(city)
			draw_bonds(city)
			draw_selection(city)
			draw_site_selection(city)
			draw_road_preview()
			draw_block_preview()
			draw_placement()

# --- Families --------------------------------------------------------------------------------

const RIDGE_ENDS: Array[Vector2] = [Vector2(0.14, 0.28), Vector2(0.08, 0.23), Vector2(0.07, 0.15)]

func draw_pennant(city: City, house: Building, household: Household) -> void:
	var rect: Rect2 = TownMapStyle.tile_rect(house.tile, house.size)
	# On the west end of the ridge, which stands higher on a better home (TownBuildingPainter.draw_house).
	var base: Vector2 = rect.position + rect.size * RIDGE_ENDS[clampi(household.ladder_rung, 0, 2)]
	var top: Vector2 = base - Vector2(0.0, TownMapStyle.TILE * 0.3)
	draw_line(base, top, TownInk.INK, 0.45, true)
	var cloth: PackedVector2Array = PackedVector2Array([top, top + Vector2(2.5, 0.75), top + Vector2(0.0, 1.6)])
	RegionMapLayer.draw_convex(self, cloth, TownMapStyle.preference_color(household.preference))
	TownInk.outline(self, cloth, 0.25)
	if HomeLadder.is_on(city):
		draw_home_rung(household, rect)

# How the home lives (HomeLadder): a gold pip for each rung above settlers, amber while it slips.
const COLOR_RUNG: Color = Color(0.98, 0.84, 0.34)
const COLOR_RUNG_SLIPPING: Color = Color(0.95, 0.52, 0.22)
const RUNG_PIP_PX: float = 2.5

func draw_home_rung(household: Household, rect: Rect2) -> void:
	if household == null or household.ladder_rung <= HomeLadder.SETTLERS:
		return
	var radius: float = px(RUNG_PIP_PX)
	var color: Color = COLOR_RUNG_SLIPPING if household.ladder_short_months > 0 else COLOR_RUNG
	for pip in range(household.ladder_rung):
		var center: Vector2 = Vector2(rect.end.x - radius * (1.4 + 2.6 * pip), rect.position.y + radius * 1.4)
		draw_circle(center + Vector2(px(0.8), px(1.0)), radius, RegionMapStyle.COLOR_SHADOW)
		draw_circle(center, radius, TownMapStyle.COLOR_BADGE_RIM)
		draw_circle(center, radius * 0.7, color)

func draw_walkers(city: City) -> void:
	refresh_walker_paths(city)
	for index in range(city.buildings.size()):
		var workplace: Building = city.buildings[index]
		if not workplace.is_production_building() or workplace.assigned_workers <= 0:
			continue
		var household: Household = families.get(workplace.assigned_household_id)
		if household == null:
			continue
		var base_type: String = BuildingTiers.get_base_type(workplace.type)
		var tool: int = TownFolkPainter.TOOLS.get(base_type, TownFolkPainter.NOTHING)
		var in_the_open: bool = open_work.has(workplace.id)
		# The family walks its route from home and back; one of it carries goods to the store and
		# back along the store route, half a day out of step.
		var commute: Dictionary = walker_path(city, "commute", workplace)
		var offset: float = get_luck(household.id, 3) * 0.14
		for walker_index in range(workplace.assigned_workers):
			if in_the_open and is_there(offset):
				work_ground(workplace, household, walker_index, tool, offset)
			elif find_on(commute, offset, walker_index, household.id, not in_the_open):
				stand_figure(found_at, found_way, household, walker_index, tool)
		if TownLogistics.get_daily_units(city, workplace) > 0.0:
			var haul: Dictionary = walker_path(city, "haul", workplace)
			if find_on(haul, offset + 0.5, 0, household.id + 5, true):
				var load: int = TownFolkPainter.SACK
				if not BuildingTiers.is_tier0(workplace.type) and TownFolkPainter.CARTS.has(base_type):
					load = TownFolkPainter.CARTS[base_type]
				elif trades.get(household.id, 0) == TownFolkDress.get_outfit("baker"):
					load = TownFolkPainter.LOAVES
				elif TownFolkPainter.LOADS.has(base_type):
					load = TownFolkPainter.LOADS[base_type]
				var empty: int = TownFolkPainter.CART_EMPTY if TownFolkPainter.is_cart_of(load) else TownFolkPainter.NOTHING
				stand_figure(found_at, found_way, household, workplace.assigned_workers, load if is_outbound(offset + 0.5) else empty)

# A turn of the walkers' clock: out, a while there, and back.
const THERE: float = 0.16
const OUT: float = (1.0 - THERE) * 0.5

func get_cycle(offset: float) -> float:
	return fposmod(view.walker_time / maxf(view.walker_cycle_seconds, 0.01) + offset, 1.0)

# Where along its route a walker is, 0 at the start and 1 at the far end.
func out_and_back(offset: float) -> float:
	var cycle: float = get_cycle(offset)
	return minf(1.0, cycle / OUT) if cycle < OUT + THERE else (1.0 - cycle) / OUT

func is_outbound(offset: float) -> bool:
	return get_cycle(offset) < OUT

func is_there(offset: float) -> bool:
	var cycle: float = get_cycle(offset)
	return cycle >= OUT and cycle < OUT + THERE

# At work on open ground: each on a stretch of its own, turning to the other side halfway.
func work_ground(workplace: Building, household: Household, walker_index: int, tool: int, offset: float) -> void:
	var rect: Rect2 = TownMapStyle.tile_rect(workplace.tile, workplace.size)
	var part: float = (get_cycle(offset) - OUT) / THERE
	var key: int = household.id * 5 + walker_index
	var spot: Vector2 = rect.position + rect.size * Vector2(0.2 + 0.5 * get_luck(key, 11) + part * 0.1, 0.35 + 0.5 * get_luck(key, 12))
	stand_figure(spot, Vector2.RIGHT if get_luck(key, 13) < 0.5 else Vector2.LEFT, household, walker_index, tool, true)

# Routes in map units, kept until routes change. Walkers follow the routes the town's travel is
# reckoned on (TownLogistics), so what the player sees walked is what wears the paths.
func refresh_walker_paths(city: City) -> void:
	if walker_paths_version != city.logistics.routes_version:
		walker_paths_version = city.logistics.routes_version
		walker_paths.clear()
		# The ways they walk on, as they will next be drawn.
		view.ground_layer.update_ways()

func walker_path(city: City, kind: String, building: Building) -> Dictionary:
	var key: Array = [kind, building.id, building.assigned_household_id]
	if walker_paths.has(key):
		return walker_paths[key]
	# Commutes run from home to work, store routes from work to the store.
	var route: Array = city.logistics.get_commute(building)["route"] if kind == "commute" else city.logistics.get_store_route(building)["route"]
	var path: Dictionary = make_path(route)
	if path["points"].size() < 2:
		# No town map or no route: a straight walk from home (or the camp) to work.
		var work: Vector2 = TownMapStyle.tile_rect(building.tile, building.size).get_center()
		var start: Vector2 = household_home(city, building.assigned_household_id, city.get_assigned_house_building_id(building)) if kind == "commute" else work
		path = make_path_from_points(PackedVector2Array([start, work]))
	walker_paths[key] = path
	return path

func make_path(route: Array) -> Dictionary:
	return make_path_from_points(get_way(route))

# A route on the map, along the worn ways as they are drawn (TownFootWays).
func get_way(route: Array) -> PackedVector2Array:
	var points: PackedVector2Array = view.ground_layer.ways.along(route)
	for i: int in points.size():
		points[i] *= TownMapStyle.TILE
	return points

# A polyline with each point's distance from the start, for walking along it, and a sideways
# direction at each point: at a bend, between the two segments' sideways directions, so a walker
# keeping to its lane eases round the bend instead of hopping across it.
func make_path_from_points(points: PackedVector2Array) -> Dictionary:
	var lengths: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for i in range(points.size()):
		if i > 0:
			total += points[i].distance_to(points[i - 1])
		lengths.append(total)
	var sides: PackedVector2Array = PackedVector2Array()
	for i in range(points.size()):
		var side: Vector2 = Vector2.ZERO
		if i > 0:
			side += segment_side(points[i - 1], points[i])
		if i < points.size() - 1:
			side += segment_side(points[i], points[i + 1])
		sides.append(side.normalized() if side.length() > 0.01 else Vector2.ZERO)
	return {"points": points, "lengths": lengths, "total": total, "sides": sides}

static func segment_side(from: Vector2, to: Vector2) -> Vector2:
	var direction: Vector2 = to - from
	if direction.length() <= 0.01:
		return Vector2.ZERO
	return Vector2(-direction.normalized().y, direction.normalized().x)

# How near the end of a walk its walker has gone in at the door.
const INDOORS: float = TownMapStyle.TILE * 0.6
# They keep to one side going and the other coming back, and go one behind another.
const KEEP_TO_SIDE: float = 1.5
const FOLLOWING: float = 4.2

# Where the walker find_on last looked for is, and the way they are going.
var found_at: Vector2 = Vector2.ZERO
var found_way: Vector2 = Vector2.ZERO

# Finds a walker on a path at this moment; false while they are indoors, at home or (enters) at the far end.
func find_on(path: Dictionary, offset: float, walker_index: int, key: int, enters: bool) -> bool:
	var points: PackedVector2Array = path["points"]
	if points.size() < 2:
		return false
	var lengths: PackedFloat32Array = path["lengths"]
	var total: float = path["total"]
	var cycle: float = get_cycle(offset)
	var is_out: bool = cycle < OUT + THERE * 0.5
	var distance: float = out_and_back(offset) * total - walker_index * FOLLOWING * (1.0 if is_out else -1.0)
	var inside: float = minf(INDOORS, total * 0.2)
	if distance < inside or (enters and distance > total - inside):
		return false
	distance = minf(distance, total)
	var i: int = clampi(lengths.bsearch(distance), 1, points.size() - 1)
	var along: float = clampf((distance - lengths[i - 1]) / maxf(lengths[i] - lengths[i - 1], 0.0001), 0.0, 1.0)
	var sides: PackedVector2Array = path["sides"]
	found_way = (points[i] - points[i - 1]) * (1.0 if is_out else -1.0)
	found_at = points[i - 1].lerp(points[i], along) + sides[i - 1].lerp(sides[i], along) * (KEEP_TO_SIDE * (1.0 if is_out else -1.0) + get_luck(key, 7) - 0.5)
	return true

# Home is the family's house, or its tent at the camp.
func household_home(city: City, household_id: int, house_index: int) -> Vector2:
	if house_index >= 0 and house_index < city.buildings.size():
		var house: Building = city.buildings[house_index]
		return TownMapStyle.tile_rect(house.tile, house.size).get_center()
	var spots: Array[Vector2i] = view.camp_spots(TownMapView.camped_households(city).size())
	if spots.is_empty():
		return Vector2(view.map_size) * TownMapStyle.TILE * 0.5
	return (Vector2(spots[posmod(household_id, spots.size())]) + Vector2(0.5, 0.5)) * TownMapStyle.TILE

# --- The people out of doors ------------------------------------------------------------------------------------

# This moment's families by id, and whether it is winter.
var families: Dictionary = {}
var is_winter: bool = false
# The part of the map on screen. Whoever is beyond it isn't drawn.
var in_sight: Rect2 = Rect2()
# How far on they are in their step. It keeps its own time, so that nobody's feet blur at ten times the speed.
var stride: float = 0.0
var stride_msec: int = 0
var tunics: Dictionary = {}
# Figures waiting to be drawn: [mesh, place], and the order to draw them in, the farthest north first.
var figures: Array = []
var shown_figures: Array = []
var order: Array[Vector2i] = []

func meet_families(city: City) -> void:
	in_sight = (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(TownMapStyle.TILE)
	families.clear()
	for household: Household in city.households:
		families[household.id] = household
	clime = TownFolkDress.get_clime(view.climate)
	is_winter = view.get_land_season() == TownNaturePainter.WINTER
	var now_for: Array = [city.get_instance_id(), city.logistics.layout_version, city.buildings.size(), city.construction.day]
	if roofs_for != now_for:
		roofs_for = now_for
		roofs.clear()
		open_work.clear()
		trades.clear()
		for building: Building in city.buildings:
			if building.is_production_building() and building.assigned_workers > 0 and not trades.has(building.assigned_household_id):
				trades[building.assigned_household_id] = TownFolkDress.get_trade(city, building)
			if TownFolkPainter.is_in_the_open(city, building):
				open_work[building.id] = true
				continue
			var plot: Rect2 = TownMapStyle.tile_rect(building.tile, building.size)
			for tile: Vector2i in TownLogistics.footprint(building.tile, building.size):
				roofs[tile] = plot.position.y + plot.size.y * YARD_FROM
	var now: int = Time.get_ticks_msec()
	stride += minf((now - stride_msec) / 1000.0, 0.1)
	stride_msec = now

# Under each tile of a roofed building, where its yard begins: north of that they are indoors or behind it.
const YARD_FROM: float = 0.74
var roofs: Dictionary = {}
var roofs_for: Array = []
# The workplaces whose work is done on open ground, by id.
var open_work: Dictionary = {}
# What each family wears for its work, by its id, and how people dress in this climate (TownFolkDress).
var trades: Dictionary = {}
var clime: int = TownFolkDress.TEMPERATE

# Out of sight: under a roof, or among trees with one standing in front.
func is_hidden(at: Vector2) -> bool:
	var tile: Vector2i = Vector2i((at / TownMapStyle.TILE).floor())
	if at.y < float(roofs.get(tile, -INF)):
		return true
	var map: Array = view.city.local_map
	return tile.y >= 0 and tile.x >= 0 and tile.y < map.size() - 1 and tile.x < (map[tile.y] as Array).size() and bool(map[tile.y][tile.x]["has_trees"]) and bool(map[tile.y + 1][tile.x]["has_trees"])

static func get_luck(key: int, salt: int) -> float:
	return float(posmod(hash(key * 7919 + salt * 104729), 1000)) / 1000.0

# Who of a family someone is: its couple first, then its grown children.
static func get_person(household: Household, index: int) -> int:
	var first_is_man: bool = household.id % 2 == 0
	if household.lifecycle_stage == Household.LIFECYCLE_OLD_COUPLE and index < 2:
		return TownFolkPainter.OLD_MAN if first_is_man == (index == 0) else TownFolkPainter.OLD_WOMAN
	return TownFolkPainter.MAN if first_is_man == (index % 2 == 0) else TownFolkPainter.WOMAN

# The family's colour (what work it would rather do), dyed a little differently in each home.
func get_tunic(household: Household) -> Color:
	var key: Array = [household.id, household.preference]
	if not tunics.has(key):
		var dyed: Color = TownMapStyle.preference_color(household.preference)
		var cloth: Color = TownFolkPainter.CLOTHS[posmod(household.id, TownFolkPainter.CLOTHS.size())]
		dyed = dyed.lerp(cloth, 0.22 + 0.25 * get_luck(household.id, 21))
		tunics[key] = dyed.lightened(0.14 * get_luck(household.id, 22))
	return tunics[key]

func stand_figure(at: Vector2, way: Vector2, household: Household, index: int, gear: int, working: bool = false, who: int = -1, is_still: bool = false) -> void:
	if not in_sight.has_point(at) or is_hidden(at):
		return
	var luck: int = posmod(hash(household.id * 31 + index), 64)
	var step: int = 0 if is_still else posmod(int(stride * (3.0 if working else 6.0)) + luck, TownFolkPainter.STEPS)
	var person: int = who if who >= 0 else get_person(household, index)
	var look: int = TownFolkPainter.get_look(person, TownFolkPainter.get_facing(way), step, gear, luck, is_winter, working, zoom >= TownMapStyle.DETAIL_ZOOM, 0 if person == TownFolkPainter.CHILD else int(trades.get(household.id, 0)), clime)
	order.append(Vector2i(int(at.y * 16.0), figures.size()))
	figures.append([TownFolkPainter.get_mesh(look, get_tunic(household)), at])

# Whoever stands farther south is drawn in front.
func show_crowd() -> void:
	order.sort()
	for next: Vector2i in order:
		var one: Array = figures[next.y]
		# Moved by the canvas, not by draw_mesh: the engine leaves draw_mesh's own transform out of a layer's bounds, and
		# would take the whole crowd for off screen.
		draw_set_transform(one[1])
		draw_mesh(one[0], null)
	draw_set_transform(Vector2.ZERO)
	# The meshes drawn stay held until the next crowd is, whatever the painter lets go of.
	shown_figures = figures
	figures = []
	order.clear()

# One of each family out on an errand (TownErrands), a different one each walk: water from the
# bank, firewood from the woods, goods from the store, or a visit to kin with a child along.
# The older children run errands as their parents do.
func draw_errand_walkers(city: City) -> void:
	if not city.logistics.has_map():
		return
	var cycle: float = view.walker_time / maxf(view.walker_cycle_seconds, 0.01)
	for household: Household in city.households:
		var offset: float = fposmod(float(household.id) * 0.37 + 0.25, 1.0)
		var round_index: int = int(floor(cycle + offset))
		var kind: String = TownErrands.KINDS[posmod(round_index + household.id, TownErrands.KINDS.size())]
		var errand: Dictionary = city.errands.get_errand(household, kind)
		if (errand["route"] as Array).size() < 2:
			continue
		var key: Array = ["errand", household.id, kind]
		if not walker_paths.has(key):
			walker_paths[key] = make_path(errand["route"])
		var enters: bool = kind == TownErrands.KIN or kind == TownErrands.STORE
		if not find_on(walker_paths[key], offset, 0, household.id * 13, enters):
			continue
		var gear: int = TownFolkPainter.NOTHING
		if ERRAND_GEAR.has(kind):
			gear = ERRAND_GEAR[kind][0 if is_outbound(offset) else 1]
		var helps: bool = household.older_children > 0 and kind != TownErrands.KIN and get_luck(household.id, 31) < 0.5
		# Bent over the water or the fallen branches while they are there.
		var stoops: bool = is_there(offset)
		stand_figure(found_at, found_way, household, 7 if helps else 1, TownFolkPainter.NOTHING if stoops else gear, stoops, TownFolkPainter.CHILD if helps else -1)
		if kind == TownErrands.KIN and household.young_children + household.older_children > 0 and find_on(walker_paths[key], offset, 1, household.id * 13, true):
			stand_figure(found_at, found_way, household, 8, TownFolkPainter.NOTHING, false, TownFolkPainter.CHILD)

# Builders carry materials from the store along the site's delivery route while a site waits
# for them, then work on the site.
func draw_builders(city: City) -> void:
	for project: ConstructionProject in city.construction.projects:
		var ground: Rect2 = TownMapStyle.tile_rect(project.get_site_tile()) if project.kind == ConstructionProject.KIND_ROAD else TownMapStyle.tile_rect(project.tile, project.size)
		var supplying: bool = project.get_stage() == ConstructionProject.STAGE_SUPPLYING and city.logistics.has_map()
		var delivery: Dictionary = {}
		if supplying:
			var key: Array = ["site", project.id]
			if not walker_paths.has(key):
				var route: Array = city.logistics.get_site_store_route(project.get_site_tile())["route"]
				walker_paths[key] = make_path(route)
			delivery = walker_paths[key]
		var crew: int = project.crew_household_ids.size()
		for i in range(crew):
			var household: Household = families.get(project.crew_household_ids[i])
			if household == null:
				continue
			if supplying and (delivery["points"] as PackedVector2Array).size() >= 2:
				# Routes run from the site to the store: loaded on the way back.
				var offset: float = float(i) * 0.3
				if find_on(delivery, offset, 0, project.id * 7 + household.id, true):
					stand_figure(found_at, found_way, household, 0, TownFolkPainter.NOTHING if is_outbound(offset) else TownFolkPainter.PLANK)
			else:
				# Along the front of the work, half of them turned each way.
				var at: Vector2 = Vector2(ground.position.x + ground.size.x * (i + 0.5) / crew, ground.end.y - 0.5 - 2.5 * get_luck(household.id, 41))
				var tool: int = TownFolkPainter.HOE if project.kind == ConstructionProject.KIND_ROAD else TownFolkPainter.HAMMER
				stand_figure(at, Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT, household, 0, tool, true)

# Where each home's children play: open ground beside it, looked for again when the town's layout changes.
var playgrounds: Dictionary = {}
var playgrounds_version: int = -1

# A family's children run about beside their home, two to a home at most, and stay in when it is winter.
func draw_children(city: City) -> void:
	if is_winter or not city.logistics.has_map():
		return
	if playgrounds_version != city.logistics.layout_version:
		playgrounds_version = city.logistics.layout_version
		playgrounds.clear()
	for household: Household in city.households:
		var children: int = mini(2, household.young_children + household.older_children)
		if children <= 0:
			continue
		if not playgrounds.has(household.id):
			playgrounds[household.id] = find_playground(city, household)
		var ground: Vector2 = playgrounds[household.id]
		if not ground.is_finite():
			continue
		for child: int in children:
			# Once round in a turn of the clock, one after the other, so the game never jumps.
			var angle: float = TAU * (get_cycle(get_luck(household.id, 51)) * (1.0 if household.id % 2 == 0 else -1.0) * 2.0 + child * 0.3)
			var at: Vector2 = ground + Vector2(cos(angle) * 3.8, sin(angle) * 2.2)
			var way: Vector2 = Vector2(-sin(angle), cos(angle)) * (1.0 if household.id % 2 == 0 else -1.0)
			stand_figure(at, way, household, 9 + child, TownFolkPainter.NOTHING, false, TownFolkPainter.CHILD)

func find_playground(city: City, household: Household) -> Vector2:
	var home: Vector2i = Vector2i(household_home(city, household.id, household.residence_building_id) / TownMapStyle.TILE)
	for step: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		var tile: Vector2i = home + step
		if city.construction.is_inside(tile) and city.logistics.is_open_footprint(tile, Vector2i.ONE) and not (city.local_map[tile.y][tile.x] as Dictionary)["has_trees"]:
			return TownMapStyle.tile_rect(tile).get_center()
	return Vector2.INF

# --- Building sites ------------------------------------------------------------------------------

# A plate over each site: the brown part fills as materials arrive, the gold part as work is done.
func draw_site_plates(city: City) -> void:
	var builds: bool = FounderBuilds.is_on(city)
	var still: Array = FounderBuilds.get_still(city) if builds else []
	for project: ConstructionProject in city.construction.projects:
		var rect: Rect2 = TownMapStyle.tile_rect(project.get_site_tile()) if project.kind == ConstructionProject.KIND_ROAD else TownMapStyle.tile_rect(project.tile, project.size)
		var width: float = maxf(rect.size.x * 0.8, px(26.0))
		var plate: Rect2 = Rect2(Vector2(rect.get_center().x - width * 0.5, rect.position.y - px(PLATE_HEIGHT_PX) - px(2.0)), Vector2(width, px(PLATE_HEIGHT_PX)))
		draw_rect(plate.grow(px(1.0)), TownMapStyle.COLOR_PLATE)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x * 0.3 * project.get_supply_fraction(), plate.size.y)), COLOR_SUPPLY)
		if project.get_progress() > 0.0:
			draw_rect(Rect2(plate.position + Vector2(plate.size.x * 0.3, 0.0), Vector2(plate.size.x * 0.7 * project.get_progress(), plate.size.y)), COLOR_WORK)
		if project.blocked_reason != "":
			draw_circle(Vector2(plate.end.x + px(5.0), plate.get_center().y), px(3.0), TownMapStyle.COLOR_VACANT)
			# Where the player builds, a site that stands still says why: the dot alone told two players nothing.
			if builds and (project.blocked_reason != TownConstruction.NO_HANDS or still.has(project)):
				var said: String = "No hands to build it" if still.has(project) else project.blocked_reason.left(1).to_upper() + project.blocked_reason.substr(1)
				draw_label(said, Vector2(rect.get_center().x, plate.position.y - px(5.0)))

# A few words centred over a site, the same size on screen at any zoom.
func draw_label(said: String, at: Vector2) -> void:
	var font: Font = RegionMapStyle.serif_font()
	var wide: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_set_transform(at, 0.0, Vector2.ONE * px(1.0))
	draw_string_outline(font, Vector2(-wide * 0.5, 0.0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, RegionMapStyle.COLOR_LABEL_HALO)
	draw_string(font, Vector2(-wide * 0.5, 0.0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RegionMapStyle.COLOR_LABEL)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_road_preview() -> void:
	for tile: Vector2i in view.road_preview:
		var rect: Rect2 = TownMapStyle.tile_rect(tile).grow(-px(1.0))
		draw_rect(rect, RegionMapLayer.faded(TownMapStyle.COLOR_VALID, 0.35))
		draw_rect(rect, TownMapStyle.COLOR_VALID, false, px(1.0))

# Land set aside for homes, marked out on the ground as the town's plots are
# (TownConstructionPainter.plot): a faint wash, a string line along its edge (and between plain and
# preferred land), and stakes at its corners and every few tiles along it, so a block reads as
# staked-out land rather than a box drawn over the map.
func draw_residential(city: City) -> void:
	# Edge points: where each line of string meets another, and which ways it runs from there.
	var ends: Dictionary = {}
	var first: Vector2i = Vector2i(-1, -1)
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			var level: int = int((row[x] as Dictionary).get(HomeSites.RESIDENTIAL_KEY, HomeSites.LAND_NONE))
			if level == HomeSites.LAND_NONE:
				continue
			var tile: Vector2i = Vector2i(x, y)
			first = tile if first.x < 0 else first
			var color: Color = COLOR_PREFERRED if level == HomeSites.LAND_PREFERRED else COLOR_RESIDENTIAL
			var rect: Rect2 = TownMapStyle.tile_rect(tile)
			draw_rect(rect, RegionMapLayer.faded(color, 0.07 if level == HomeSites.LAND_PREFERRED else 0.04))
			for side: Vector2i in RESIDENTIAL_SIDES:
				var next: Vector2i = tile + side
				if next.y >= 0 and next.y < city.local_map.size() and next.x >= 0 and next.x < row.size() and HomeSites.get_land(city, next) == level:
					continue
				var from: Vector2 = rect.get_center() + (Vector2(side) + Vector2(side.y, side.x)) * rect.size * 0.5
				var to: Vector2 = rect.get_center() + (Vector2(side) - Vector2(side.y, side.x)) * rect.size * 0.5
				var string: Color = RegionMapLayer.faded(color.lerp(TownConstructionPainter.STRING_LINE, 0.5), 0.28)
				draw_line(from, to, string, maxf(0.35, px(0.8)))
				var along: String = "v" if side.x != 0 else "h"
				for point: Vector2 in [from, to]:
					var key: Vector2 = point.snapped(Vector2(0.01, 0.01))
					var seen: Dictionary = ends.get(key, {"color": color})
					seen[along] = true
					# Along a straight edge, a stake every third tile.
					if (along == "h" and posmod(x, 3) == 0) or (along == "v" and posmod(y, 3) == 0):
						seen["every"] = true
					ends[key] = seen
	# What the staked ground is, for as long as the town is small enough to wonder.
	if first.x >= 0 and city.settlement.stage < SettlementStage.VILLAGE:
		var font: Font = RegionMapStyle.serif_font()
		var at: Vector2 = TownMapStyle.tile_rect(first).position + Vector2(px(8.0), px(17.0))
		draw_set_transform(at, 0.0, Vector2.ONE * px(1.0))
		draw_string_outline(font, Vector2.ZERO, "Land for homes", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, RegionMapStyle.COLOR_LABEL_HALO)
		draw_string(font, Vector2.ZERO, "Land for homes", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, RegionMapStyle.COLOR_LABEL)
		draw_set_transform(Vector2.ZERO)
	for point: Vector2 in ends.keys():
		var seen: Dictionary = ends[point]
		var corner: bool = seen.has("h") and seen.has("v")
		if corner or seen.has("every"):
			TownConstructionPainter.stake(self, point, 1.0)
		# A strip of cloth tied to each corner stake, in the land's colour.
		if corner:
			draw_line(point + Vector2(0.2, -0.3), point + Vector2(1.4, -0.8), (seen["color"] as Color).darkened(0.1), 0.6)

# Woods marked for clearing and land marked for tilling (a tint that fills as the work goes on).
func draw_clearing(city: City) -> void:
	for tile: Vector2i in city.woodland.marked.keys():
		draw_marked_tile(tile, float(city.woodland.marked[tile]) / EconomyBalance.CLEAR_DAYS_PER_TILE, COLOR_CLEARING)
	for tile: Vector2i in city.farmland.marked.keys():
		draw_marked_tile(tile, float(city.farmland.marked[tile]) / EconomyBalance.TILL_DAYS_PER_TILE, COLOR_TILLING)
	# Rules that stand rather than work under way: a grid over the land all year hid it, so only with a tool or a lens.
	if view.preview_type == "" and view.lens == "":
		return
	for tile: Vector2i in city.woodland.protected.keys():
		draw_marked_tile(tile, 0.0, COLOR_KEPT_WOODS)
	for tile: Vector2i in city.influence.get_work_ground():
		draw_marked_tile(tile, 0.0, COLOR_WORK_GROUND)

# The block the clearing or tilling tool would mark.
func draw_block_preview() -> void:
	if view.block_preview.size == Vector2i.ZERO:
		return
	var block: Rect2 = Rect2(TownMapStyle.tile_rect(view.block_preview.position).position, Vector2(view.block_preview.size) * TownMapStyle.TILE)
	draw_rect(block, RegionMapLayer.faded(TownMapStyle.COLOR_VALID, 0.12))
	draw_rect(block, TownMapStyle.COLOR_VALID, false, px(2.0))

func draw_marked_tile(tile: Vector2i, done: float, color: Color) -> void:
	var rect: Rect2 = TownMapStyle.tile_rect(tile).grow(-px(1.0))
	draw_rect(rect, RegionMapLayer.faded(color, 0.18 + 0.3 * clampf(done, 0.0, 1.0)))
	draw_rect(rect, color, false, px(1.0))

# The selected workplace's routes: its goods to the nearest store, its family from home.
func draw_routes(city: City) -> void:
	for route: Array in view.walked_routes:
		draw_route(route, COLOR_COMMUTE_ROUTE)
	var index: int = view.inspected_index
	if index < 0 or index >= city.buildings.size() or not city.buildings[index].is_production_building():
		return
	var building: Building = city.buildings[index]
	var key: Array = [index, city.logistics.routes_version, building.assigned_household_id]
	if key != route_key:
		route_key = key
		var work: Vector2i = TownLogistics.center_tile(building.tile, building.size)
		var store: Vector2i = city.logistics.get_travel(building)["store_tile"]
		var household: Household = city.get_household_by_id(building.assigned_household_id)
		routes = [
			city.logistics.find_route(work, store) if store.x >= 0 else [],
			city.logistics.find_route(city.logistics.get_home_tile(household), work) if household != null else [],
		]
	draw_route(routes[0], COLOR_HAUL_ROUTE)
	draw_route(routes[1], COLOR_COMMUTE_ROUTE)

# Who is close to whom, and who is at odds: a green line home to home, or a broken red one.
func draw_bonds(city: City) -> void:
	for bond: Dictionary in view.bonds:
		var to: Household = city.get_household_by_id(int(bond["to"]))
		var from: Household = city.get_household_by_id(int(bond["from"]))
		if to == null or (from == null and not bond.has("tile")):
			continue
		var start: Vector2 = household_home(city, from.id, from.residence_building_id) if from != null else TownMapStyle.tile_rect(bond["tile"]).get_center()
		var end: Vector2 = TownMapStyle.tile_rect(bond["to_tile"]).get_center() if bond.has("to_tile") else household_home(city, to.id, to.residence_building_id)
		if start.distance_to(end) < px(4.0):
			continue
		var color: Color = TownMapStyle.COLOR_VALID if bond["good"] else TownMapStyle.COLOR_INVALID
		draw_line(start, end, Color(0.05, 0.05, 0.05, 0.45), px(5.0), true)
		if bond["good"]:
			draw_line(start, end, color, px(2.5), true)
		else:
			draw_dashed_line(start, end, color, px(2.5), px(8.0))
		draw_circle(end, px(5.0), color)

# Corners cut twice over, so that a way lit on the map runs as softly as the paths under it.
static func ease_corners(points: PackedVector2Array) -> PackedVector2Array:
	for _pass: int in 2:
		if points.size() < 3:
			return points
		var eased: PackedVector2Array = [points[0]]
		for i: int in range(points.size() - 1):
			eased.append(points[i].lerp(points[i + 1], 0.25))
			eased.append(points[i].lerp(points[i + 1], 0.75))
		eased.append(points[points.size() - 1])
		points = eased
	return points

func draw_route(route: Array, color: Color) -> void:
	if route.size() < 2:
		return
	var points: PackedVector2Array = ease_corners(get_way(route))
	draw_polyline(points, Color(0.05, 0.05, 0.05, 0.55), px(4.0), true)
	draw_polyline(points, color, px(2.0), true)
	draw_circle(points[points.size() - 1], px(3.5), color)

# --- Workplaces --------------------------------------------------------------------------------

func draw_workplace_marks(building: Building) -> void:
	var rect: Rect2 = TownMapStyle.tile_rect(building.tile, building.size)
	var radius: float = px(BADGE_RADIUS_PX)
	var badge: Vector2 = rect.position + Vector2(rect.size.x - radius * 1.4, radius * 1.4)
	draw_circle(badge + Vector2(px(1.0), px(1.2)), radius, RegionMapStyle.COLOR_SHADOW)
	draw_circle(badge, radius, TownMapStyle.COLOR_BADGE_RIM)
	if building.assigned_workers > 0:
		draw_circle(badge, radius * 0.72, TownMapStyle.preference_color(building.assigned_preference))
	else:
		draw_circle(badge, radius * 0.72, TownMapStyle.COLOR_VACANT)
		draw_line(badge - Vector2(radius * 0.4, 0.0), badge + Vector2(radius * 0.4, 0.0), Color.WHITE, px(1.4))
	# Upkeep shows only when it needs attention: below full, or switched off.
	if not building.needs_maintenance() or (building.maintenance_level >= 100 and building.receives_maintenance):
		return
	var plate: Rect2 = Rect2(Vector2(rect.position.x + rect.size.x * 0.12, rect.end.y - px(PLATE_HEIGHT_PX) - px(3.0)), Vector2(rect.size.x * 0.76, px(PLATE_HEIGHT_PX)))
	draw_rect(plate.grow(px(1.0)), TownMapStyle.COLOR_PLATE)
	var level: float = clampf(building.maintenance_level / 100.0, 0.0, 1.0)
	draw_rect(Rect2(plate.position, Vector2(plate.size.x * level, plate.size.y)), upkeep_color(building))

# The sidebar's upkeep colors, toned down to sit on the land.
static func upkeep_color(building: Building) -> Color:
	if not building.receives_maintenance:
		return VisualStyle.COLOR_MAINTENANCE_DISABLED
	if building.maintenance_level < 50:
		return VisualStyle.COLOR_MAINTENANCE_BAD.darkened(0.1)
	if building.maintenance_level < 75:
		return VisualStyle.COLOR_MAINTENANCE_WARNING.darkened(0.1)
	return VisualStyle.COLOR_MAINTENANCE_GOOD.darkened(0.3)

# --- Selection and placement ---------------------------------------------------------------------

func draw_selection(city: City) -> void:
	for index: int in [view.inspected_index, view.selected_house_index]:
		if index < 0 or index >= city.buildings.size():
			continue
		var building: Building = city.buildings[index]
		var rect: Rect2 = TownMapStyle.tile_rect(building.tile, building.size).grow(px(2.0))
		draw_rect(rect, RegionMapLayer.faded(TownMapStyle.COLOR_SELECTION, 0.16))
		draw_rect(rect, TownMapStyle.COLOR_SELECTION, false, px(2.0))
	if view.inspected_index < 0 or view.inspected_index >= city.buildings.size():
		return
	var start: Vector2 = building_center(city, view.inspected_index)
	for related: int in view.linked_indices:
		if related < 0 or related >= city.buildings.size():
			continue
		var end: Vector2 = building_center(city, related)
		# Along the way the family walks, so a workplace out of sight still reads as somewhere it goes.
		var workplace: Building = city.buildings[view.inspected_index] if city.buildings[view.inspected_index].is_production_building() else city.buildings[related]
		var way: PackedVector2Array = PackedVector2Array([start, end])
		if workplace.is_production_building() and walker_path(city, "commute", workplace)["points"].size() > 1:
			way = walker_path(city, "commute", workplace)["points"]
		draw_polyline(way, Color(0.05, 0.05, 0.05, 0.7), px(4.0))
		draw_polyline(way, TownMapStyle.COLOR_LINK, px(2.0))
		draw_circle(start, px(4.0), TownMapStyle.COLOR_LINK)
		draw_circle(end, px(5.0), TownMapStyle.COLOR_LINK)

# Where the player plans the town (FoundingStakes): ground staked for work, its trade's sign on it. A home's stake is a plot,
# drawn with the land.
func draw_stakes(city: City) -> void:
	for stake: Dictionary in FoundingStakes.get_list(city, "stakes") if WhoPlans.is_planned(city) else []:
		var rect: Rect2 = TownMapStyle.tile_rect(stake["tile"], stake["size"])
		TownConstructionPainter.plot(self, rect, false)
		draw_stake_sign(rect, BuildingTiers.get_base_type(stake["type"]))
	for record: Dictionary in TownCommissions.get_open(city):
		if record.has("spot") and str(record["state"]) == TownCommissions.WAITING:
			var rect: Rect2 = TownMapStyle.tile_rect(record["spot"], city.construction.get_size(record["work"]))
			TownConstructionPainter.plot(self, rect, false)
			draw_stake_sign(rect, str(record["work"]))

	# A workplace the town built, and no one works.
	if FounderBuilds.is_on(city):
		for open: Dictionary in FounderBuilds.get_open(city):
			if open.has("building") and not BuildingTiers.is_tier0(open["type"]):
				draw_rect(TownMapStyle.tile_rect(open["tile"], open["size"]).grow(px(1.5)), RegionMapLayer.faded(COLOR_QUARREL, 0.7), false, px(2.0))

func draw_stake_sign(rect: Rect2, kind: String) -> void:
	# No larger than on a home's ground, however wide the work.
	var side: float = minf(minf(rect.size.x, rect.size.y), TownMapStyle.tile_rect(Vector2i.ZERO, Vector2i.ONE).size.x) * 0.8
	UiKit.draw_icon(self, str(BuildStrip.ICONS.get(kind, "")), Rect2(rect.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), Color(UiKit.INK, 0.8))

# The ground a family likes and asks for: lit, the one the strip speaks for brightest.
func draw_asked_spots(city: City) -> void:
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	# The ground two families, or a family and the town, are at odds over (GroundQuarrels).
	var quarrel: Dictionary = GroundQuarrels.get_open(city)
	if not quarrel.is_empty():
		var ground: Rect2 = TownMapStyle.tile_rect(quarrel["tile"], quarrel["size"])
		draw_rect(ground.grow(px(4.0 + 3.0 * beat)), RegionMapLayer.faded(COLOR_QUARREL, 0.2 + 0.15 * beat))
		draw_rect(ground.grow(px(2.0)), COLOR_QUARREL, false, px(2.5))
		# The neighbour's, who got what it wanted.
		if quarrel.has("other"):
			draw_rect(TownMapStyle.tile_rect(quarrel["other"].position, quarrel["other"].size).grow(px(2.0)), RegionMapLayer.faded(Color.WHITE, 0.85), false, px(2.0))
	var asks: Array = FoundingStakes.get_asking(city) if WhoPlans.is_planned(city) else []
	if not WhoPlans.is_planned(city):
		# The spot of the family speaking first, as below.
		var spoken: Dictionary = GroundMarks.get_spoken(city)
		asks = [] if not GroundMarks.is_on(city) else GroundMarks.get_marks(city).filter(func(mark: Dictionary) -> bool: return mark != spoken)
		if not spoken.is_empty():
			asks.push_front(spoken)
		for mark: Dictionary in asks:
			draw_stake_sign(TownMapStyle.tile_rect(mark["tile"], mark["size"]), "house" if mark["home"] else BuildingTiers.get_base_type(mark["type"]))
	for i: int in range(asks.size()):
		if (asks[i]["tile"] as Vector2i).x < 0:
			continue
		var rect: Rect2 = TownMapStyle.tile_rect(asks[i]["tile"], city.construction.get_size(asks[i]["type"]))
		# Only the ground of the family speaking under the map is lit; the others' is a faint outline.
		if i > 0:
			draw_rect(rect.grow(px(1.0)), RegionMapLayer.faded(COLOR_ASKED, 0.4), false, px(1.5))
			continue
		draw_rect(rect.grow(px(3.0 + 3.0 * beat)), RegionMapLayer.faded(COLOR_ASKED, 0.25 + 0.2 * beat))
		draw_rect(rect.grow(px(2.0)), RegionMapLayer.faded(COLOR_ASKED, 0.95), false, px(2.5))

# The selected building site or plot.
func draw_site_selection(city: City) -> void:
	var site: Rect2 = Rect2()
	var project: ConstructionProject = city.construction.get_project(view.inspected_project_id)
	if project != null:
		if project.kind == ConstructionProject.KIND_ROAD:
			for tile: Vector2i in project.road_tiles:
				draw_rect(TownMapStyle.tile_rect(tile), TownMapStyle.COLOR_SELECTION, false, px(1.5))
		else:
			site = TownMapStyle.tile_rect(project.tile, project.size)
	var plot: Dictionary = city.construction.get_plot(view.inspected_plot_id)
	if not plot.is_empty():
		site = TownMapStyle.tile_rect(plot["tile"], plot["size"])
	if site.has_area():
		draw_rect(site.grow(px(2.0)), RegionMapLayer.faded(TownMapStyle.COLOR_SELECTION, 0.16))
		draw_rect(site.grow(px(2.0)), TownMapStyle.COLOR_SELECTION, false, px(2.0))

func building_center(city: City, index: int) -> Vector2:
	var building: Building = city.buildings[index]
	return TownMapStyle.tile_rect(building.tile, building.size).get_center()

func draw_placement() -> void:
	if view.hovered_tile.x < 0:
		return
	if view.preview_type == "":
		draw_rect(TownMapStyle.tile_rect(view.hovered_tile), TownMapStyle.COLOR_HOVER, false, px(1.5))
		return
	var rect: Rect2 = TownMapStyle.tile_rect(view.hovered_tile, view.preview_size)
	var color: Color = TownMapStyle.COLOR_VALID if view.preview_valid else TownMapStyle.COLOR_INVALID
	draw_rect(rect, RegionMapLayer.faded(color, 0.28))
	draw_rect(rect, color, false, px(2.0))

func paint_ghost(canvas: CanvasItem) -> void:
	if view == null or view.city == null or view.hovered_tile.x < 0 or view.preview_type == "" or not view.preview_valid:
		return
	var rect: Rect2 = TownMapStyle.tile_rect(view.hovered_tile, view.preview_size)
	if view.preview_type == TownConstruction.PLOT:
		TownConstructionPainter.plot(canvas, rect, false)
	elif view.preview_type != TownWoodland.CLEAR and view.preview_type != TownFarmland.TILL and view.preview_type != TownConstruction.ROAD:
		TownBuildingPainter.draw(canvas, rect, BuildingVisuals.get_profile(view.preview_type), {"variant": 0.3, "lod": lod})
