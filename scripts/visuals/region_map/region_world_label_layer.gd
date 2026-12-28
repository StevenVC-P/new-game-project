class_name RegionWorldLabelLayer
extends RegionLabelLayer

# Names on the continuous regional map, at a constant screen size: the world settlements the
# chunks draw, the world's rivers and lakes in view, and, from afar, the regions. The game's
# own towns in the neighbourhood are named by the view's RegionLabelLayer.

const REGION_FONT_SIZE: int = 17
const WATER_FONT_SIZE: int = 14
# Below this zoom the map reads as a landscape of regions, so they are named.
const REGION_LABEL_ZOOM: float = 0.9

func _draw() -> void:
	if view == null or view.terrain == null or not view.show_labels:
		return
	var visible: Rect2 = view.visible_map_rect()
	var terrain: RegionalTerrain = view.terrain
	var planet: float = terrain.size_tiles.x * RegionMapStyle.TILE
	var tile_size: float = RegionMapStyle.TILE
	var serif: Font = RegionMapStyle.serif_font()
	var italic: Font = RegionMapStyle.serif_italic_font()

	for entry: Array in view.streamer.settlement_shapes():
		var settlement: RegionMapGeometry.SettlementShape = entry[0]
		var below: Vector2 = settlement.center + (entry[1] as Vector2) + Vector2(0.0, maxf(settlement.enclosure_radius, 6.0) + 2.0)
		draw_label(below, settlement.name, serif, SETTLEMENT_FONT_SIZE, RegionMapStyle.COLOR_LABEL, 0.0, Vector2(0.0, 12.0))

	# Two names never touch: the one placed first keeps its place, the other waits for a nearer view.
	var named: Array[Rect2] = []
	for line: RegionalTerrain.Polyline in terrain.water_lines:
		if line.kind != RegionalTerrain.LINE_RIVER or line.name == "":
			continue
		var width: float = italic.get_string_size(line.name, HORIZONTAL_ALIGNMENT_LEFT, -1, WATER_FONT_SIZE).x
		for place: Vector3 in get_river_places(line, zoom):
			var at: Vector2 = Vector2(place.x + roundf((visible.get_center().x - place.x) / planet) * planet, place.y)
			var room: Rect2 = Rect2(at, Vector2.ZERO).grow((width * 0.5 + 10.0) / maxf(zoom, 0.01))
			if not visible.intersects(room) or named.any(func(other: Rect2) -> bool: return other.intersects(room)):
				continue
			named.append(room)
			draw_label(at, line.name, italic, WATER_FONT_SIZE, RegionMapStyle.COLOR_LABEL_WATER, place.z, Vector2.ZERO)

	for lake: WorldMapData.Lake in terrain.world.lakes:
		var center: Vector2 = terrain.world_to_tile(lake.center) * tile_size
		center.x += roundf((visible.get_center().x - center.x) / planet) * planet
		if visible.has_point(center):
			draw_label(center, lake.name, italic, WATER_FONT_SIZE, RegionMapStyle.COLOR_LABEL_WATER, 0.0, Vector2.ZERO)

	if zoom < REGION_LABEL_ZOOM:
		var fade: float = 1.0 - smoothstep(REGION_LABEL_ZOOM * 0.8, REGION_LABEL_ZOOM, zoom)
		var color: Color = faded(RegionMapStyle.COLOR_LABEL_REGION, fade)
		for region: WorldMapData.Region in terrain.world.regions:
			var center: Vector2 = terrain.world_to_tile(region.centroid) * tile_size
			center.x += roundf((visible.get_center().x - center.x) / planet) * planet
			if visible.has_point(center):
				draw_label(center, region.name.to_upper(), serif, REGION_FONT_SIZE, color, 0.0, Vector2(0.0, -24.0))
	draw_set_transform(Vector2.ZERO)

# Where a river is named: places fixed on its course, so a name stays by the same bend however the map is moved. The
# course is marked off in equal lengths, and nearer views add names halfway between those already there, so zooming
# in never moves one either. Each is the straightest stretch near its mark: (x, y in map units, the angle of the name).
const RIVER_MARK: float = 40.0 * RegionMapStyle.TILE
const RIVER_SEARCH: float = 9.0 * RegionMapStyle.TILE
const RIVER_APART_PX: float = 620.0
const RIVER_CHORD: float = 3.0 * RegionMapStyle.TILE

# {line: every place on it, one a mark}, worked out once a river.
var river_places: Dictionary = {}

func get_river_places(line: RegionalTerrain.Polyline, at_zoom: float) -> Array[Vector3]:
	if not river_places.has(line):
		river_places[line] = find_river_places(line.points)
	var every: Array[Vector3] = river_places[line]
	var step: int = get_mark_step(at_zoom)
	var shown: Array[Vector3] = []
	for index: int in range(0, every.size(), step):
		shown.append(every[index])
	return shown

# Every how many marks a name stands: a power of two, so each nearer view keeps the names of the one before.
static func get_mark_step(at_zoom: float) -> int:
	var step: int = 1
	while step < 1024 and RIVER_MARK * step * at_zoom < RIVER_APART_PX:
		step *= 2
	return step

static func find_river_places(points: PackedVector2Array) -> Array[Vector3]:
	var places: Array[Vector3] = []
	if points.size() < 2:
		return places
	var along: PackedFloat32Array = [0.0]
	for index: int in range(1, points.size()):
		along.append(along[index - 1] + points[index].distance_to(points[index - 1]) * RegionMapStyle.TILE)
	var length: float = along[-1]
	var mark: float = minf(RIVER_MARK * 0.5, length * 0.5)
	while mark < length:
		var best: Vector3 = Vector3.ZERO
		var straightest: float = -1.0
		var at: float = maxf(0.0, mark - RIVER_SEARCH)
		while at <= minf(length, mark + RIVER_SEARCH):
			var before: Vector2 = point_along(points, along, at - RIVER_CHORD)
			var middle: Vector2 = point_along(points, along, at)
			var after: Vector2 = point_along(points, along, at + RIVER_CHORD)
			var straight: float = before.distance_to(after) / maxf(0.001, before.distance_to(middle) + middle.distance_to(after))
			if straight > straightest + 0.002:
				straightest = straight
				best = Vector3(middle.x, middle.y, wrapf((after - before).angle(), -PI * 0.5, PI * 0.5))
			at += RegionMapStyle.TILE
		places.append(best)
		mark += RIVER_MARK
	return places

static func point_along(points: PackedVector2Array, along: PackedFloat32Array, at: float) -> Vector2:
	at = clampf(at, 0.0, along[-1])
	var index: int = clampi(along.bsearch(at), 1, points.size() - 1)
	var share: float = (at - along[index - 1]) / maxf(0.001, along[index] - along[index - 1])
	return points[index - 1].lerp(points[index], clampf(share, 0.0, 1.0)) * RegionMapStyle.TILE
