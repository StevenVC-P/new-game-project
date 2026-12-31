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
# What an errand brings home: water, firewood, goods.
const ERRAND_LOADS: Dictionary = {
	"water": Color(0.42, 0.62, 0.78),
	"firewood": Color(0.50, 0.36, 0.22),
	"store": Color(0.80, 0.72, 0.52),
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
			draw_walkers(city)
			draw_errand_walkers(city)
			draw_builders(city)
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
		if not workplace.is_production_building() or workplace.assigned_workers <= 0 or workplace.assigned_household_id < 0:
			continue
		var color: Color = TownMapStyle.preference_color(city.get_household_preference_for_worker_modifier(workplace))
		var key: int = workplace.assigned_household_id * 10 + index
		# The family walks its route from home and back; one of it carries goods to the store and
		# back along the store route, half a day out of step.
		var commute: Dictionary = walker_path(city, "commute", workplace)
		for walker_index in range(workplace.assigned_workers):
			draw_walker(position_on(commute, out_and_back(0.0), walker_index, key), color)
		if TownLogistics.get_daily_units(city, workplace) > 0.0:
			var haul: Dictionary = walker_path(city, "haul", workplace)
			var phase: float = out_and_back(0.5)
			draw_walker(position_on(haul, phase, 0, key + 5), color, TownConstructionPainter.SACK if phase_outbound(0.5) else NO_LOAD)

# Where along its route a walker is: out for the first half of the cycle, back for the second.
func out_and_back(offset: float) -> float:
	var cycle: float = fposmod(view.walker_time / maxf(view.walker_cycle_seconds, 0.01) + offset, 1.0)
	return cycle * 2.0 if cycle < 0.5 else 1.0 - (cycle - 0.5) * 2.0

func phase_outbound(offset: float) -> bool:
	return fposmod(view.walker_time / maxf(view.walker_cycle_seconds, 0.01) + offset, 1.0) < 0.5

# Routes in map units, kept until routes change. Walkers follow the routes the town's travel is
# reckoned on (TownLogistics), so what the player sees walked is what wears the paths.
func refresh_walker_paths(city: City) -> void:
	if walker_paths_version != city.logistics.routes_version:
		walker_paths_version = city.logistics.routes_version
		walker_paths.clear()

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
	var points: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in route:
		points.append(TownLogistics.cell_position(cell) * TownMapStyle.TILE)
	return make_path_from_points(points)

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
const WALKER_SIZE: float = 0.72

# A point a share of the way along a path, walkers side by side across it; INF while they are indoors.
func position_on(path: Dictionary, share: float, walker_index: int, key: int) -> Vector2:
	var points: PackedVector2Array = path["points"]
	if points.is_empty():
		return Vector2.ZERO
	var lengths: PackedFloat32Array = path["lengths"]
	var total: float = path["total"]
	var distance: float = clampf(share, 0.0, 1.0) * total
	# At either end of the walk they are indoors.
	if minf(distance, total - distance) < minf(INDOORS, total * 0.2):
		return Vector2.INF
	var i: int = 1
	while i < points.size() - 1 and lengths[i] < distance:
		i += 1
	if points.size() == 1:
		return points[0]
	var span: float = maxf(lengths[i] - lengths[i - 1], 0.0001)
	var along: float = clampf((distance - lengths[i - 1]) / span, 0.0, 1.0)
	var position: Vector2 = points[i - 1].lerp(points[i], along)
	var sides: PackedVector2Array = path.get("sides", PackedVector2Array())
	var side: Vector2 = sides[i - 1].lerp(sides[i], along) if sides.size() == points.size() else segment_side(points[i - 1], points[i])
	var lane: float = (float(walker_index) - 0.5) * 1.6
	var bob: float = sin(view.walker_time * 5.0 + float(key + walker_index)) * 0.3
	return position + side * (lane + bob)

# Home is the family's house, or its tent at the camp.
func household_home(city: City, household_id: int, house_index: int) -> Vector2:
	if house_index >= 0 and house_index < city.buildings.size():
		var house: Building = city.buildings[house_index]
		return TownMapStyle.tile_rect(house.tile, house.size).get_center()
	var spots: Array[Vector2i] = view.camp_spots(TownMapView.camped_households(city).size())
	if spots.is_empty():
		return Vector2(view.map_size) * TownMapStyle.TILE * 0.5
	return (Vector2(spots[posmod(household_id, spots.size())]) + Vector2(0.5, 0.5)) * TownMapStyle.TILE

# A small figure seen from above: shadow, an inked edge, tunic in the family's color, head, and a sack of goods on its back
# when it carries one. They are drawn again every frame, so all of them go to the card as one shape: each is the same
# outline moved to its place.
const NO_LOAD: Color = Color(0.0, 0.0, 0.0, 0.0)
# The figure's rounds: where, how large, and their colour (the tunic's and the load's are given).
const FIGURE_SIDES: int = 8
const FIGURE: Array = [[Vector2(0.9, 1.1), Vector2(1.5, 1.0)], [Vector2.ZERO, Vector2(1.6, 1.8)], [Vector2.ZERO, Vector2(1.3, 1.5)], [Vector2(0.0, -1.3), Vector2(0.85, 0.85)], [Vector2(1.1, 0.2), Vector2(0.9, 1.0)]]
static var figure: PackedVector2Array = PackedVector2Array()
static var figure_corners: PackedInt32Array = PackedInt32Array()
# {[tunic, load]: the figure's colours}.
static var figure_colors: Dictionary = {}
var crowd: PackedVector2Array = PackedVector2Array()
var crowd_colors: PackedColorArray = PackedColorArray()

func draw_walker(position: Vector2, tunic: Color, load_color: Color = NO_LOAD) -> void:
	if not position.is_finite():
		return
	if figure.is_empty():
		for part: Array in FIGURE:
			for side: int in FIGURE_SIDES:
				figure.append((part[0] + Vector2.from_angle(TAU * side / FIGURE_SIDES) * part[1]) * WALKER_SIZE)
	var key: Array = [tunic, load_color]
	if not figure_colors.has(key):
		var colors: PackedColorArray = PackedColorArray()
		for color: Color in [RegionMapStyle.COLOR_SHADOW, TownInk.INK, tunic, TownMapStyle.COLOR_SKIN, load_color]:
			for _side: int in FIGURE_SIDES:
				colors.append(color)
		figure_colors[key] = colors
	crowd.append_array(Transform2D(0.0, position) * figure)
	crowd_colors.append_array(figure_colors[key])

func show_crowd() -> void:
	if crowd.is_empty():
		return
	var rounds: int = crowd.size() / FIGURE_SIDES
	var wanted: int = rounds * (FIGURE_SIDES - 2) * 3
	while figure_corners.size() < wanted:
		var base: int = figure_corners.size() / ((FIGURE_SIDES - 2) * 3) * FIGURE_SIDES
		for side: int in range(1, FIGURE_SIDES - 1):
			figure_corners.append_array([base, base + side, base + side + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), figure_corners.slice(0, wanted), crowd, crowd_colors)
	crowd.clear()
	crowd_colors.clear()

# One of each family out on an errand (TownErrands), a different one each walk: water from the
# bank, firewood from the woods, goods from the store, or a visit to kin, bringing back what the
# errand is for.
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
		var position: Vector2 = position_on(walker_paths[key], out_and_back(offset), 0, household.id * 13)
		draw_walker(position, TownMapStyle.preference_color(household.preference), NO_LOAD if phase_outbound(offset) else ERRAND_LOADS.get(kind, NO_LOAD))

# Builders carry materials from the store along the site's delivery route while a site waits
# for them, then work on the site.
func draw_builders(city: City) -> void:
	for project: ConstructionProject in city.construction.projects:
		var site: Vector2 = TownMapStyle.tile_rect(project.get_site_tile()).get_center()
		var supplying: bool = project.get_stage() == ConstructionProject.STAGE_SUPPLYING and city.logistics.has_map()
		var delivery: Dictionary = {}
		if supplying:
			var key: Array = ["site", project.id]
			if not walker_paths.has(key):
				var route: Array = city.logistics.get_site_store_route(project.get_site_tile())["route"]
				walker_paths[key] = make_path(route)
			delivery = walker_paths[key]
		for i in range(project.crew_household_ids.size()):
			var household: Household = city.get_household_by_id(project.crew_household_ids[i])
			if household == null:
				continue
			var color: Color = TownMapStyle.preference_color(household.preference)
			if supplying and (delivery["points"] as PackedVector2Array).size() >= 2:
				# Routes run from the site to the store: loaded on the way back.
				var offset: float = float(i) * 0.3
				var position: Vector2 = position_on(delivery, out_and_back(offset), i, project.id * 7 + household.id)
				draw_walker(position, color, NO_LOAD if phase_outbound(offset) else TownConstructionPainter.SACK)
			else:
				var jitter: Vector2 = Vector2(sin(view.walker_time * 2.0 + float(i) * 2.1), cos(view.walker_time * 1.7 + float(i))) * TownMapStyle.TILE * 0.3
				draw_walker(site + jitter + Vector2((float(i) - 1.0) * TownMapStyle.TILE * 0.4, 0.0), color)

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

func draw_route(route: Array, color: Color) -> void:
	if route.size() < 2:
		return
	var points: PackedVector2Array = PackedVector2Array()
	# Routes run through tile middles and along the lines between tiles (TownLogistics cells).
	for cell: Vector2i in route:
		points.append(TownLogistics.cell_position(cell) * TownMapStyle.TILE)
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
