class_name RegionStructureLayer
extends RegionMapLayer

# Built things: roads by class, bridges at river crossings, and settlements as clusters of
# miniature buildings. One early-to-late medieval building style throughout.

const YARD_COLOR: Color = Color(0.62, 0.56, 0.38, 0.22)
# How long a stroke of a road's edge is, in map units.
const ROAD_PIECE: float = 3.2

func on_lod_changed() -> void:
	queue_redraw()

func _draw() -> void:
	if view == null:
		return
	var shapes: RegionMapGeometry = geometry()
	for road: RegionMapGeometry.RoadShape in shapes.roads:
		if not road.is_context:
			draw_road(road)
	for bridge: RegionMapGeometry.BridgeShape in shapes.bridges:
		draw_bridge(bridge)
	for settlement: RegionMapGeometry.SettlementShape in shapes.settlements:
		draw_settlement(settlement)

# --- Roads -------------------------------------------------------------------------

# A road is trodden ground with a broken ink edge, and up close the ruts its carts have worn, as on the town's own map.
func draw_road(road: RegionMapGeometry.RoadShape) -> void:
	var half_width: float = RegionMapGeometry.ROAD_HALF_WIDTHS[road.road_class]
	var color: Color = [RegionMapStyle.COLOR_PATH, RegionMapStyle.COLOR_ROAD, RegionMapStyle.COLOR_ROAD_MAJOR][road.road_class]
	# From afar broken strokes would only flicker, so there its edge is one line.
	draw_polyline(road.points, RegionMapStyle.COLOR_ROAD_VERGE if lod >= 1 else RegionMapStyle.COLOR_ROAD_EDGE, half_width * 2.0 + 1.5, true)
	draw_polyline(road.points, color, half_width * 2.0, true)
	for end_point: Vector2 in [road.points[0], road.points[road.points.size() - 1]]:
		draw_circle(end_point, half_width, color)
	if lod < 1:
		return
	var edges: PackedVector2Array = PackedVector2Array()
	var ruts: PackedVector2Array = PackedVector2Array()
	var crown: PackedVector2Array = PackedVector2Array()
	var stones: PackedVector2Array = PackedVector2Array()
	var travelled: float = 0.0
	var mark: int = 0
	for index: int in road.points.size() - 1:
		var from: Vector2 = road.points[index]
		var along: Vector2 = road.points[index + 1] - from
		var length: float = along.length()
		if length < 0.01:
			continue
		along /= length
		var across: Vector2 = along.orthogonal()
		# In short pieces, each there or not by its place along the road, so the lines break as a pen's do.
		while travelled < length:
			var piece: float = minf(ROAD_PIECE, length - travelled)
			var at: Vector2 = from + along * travelled
			var end: Vector2 = at + along * piece
			for side: float in [-1.0, 1.0]:
				var luck: float = LandscapePainter.hash01(mark, int(side), 71)
				if luck > 0.16:
					edges.append_array([at + across * side * half_width, end + across * side * half_width])
				if luck < 0.9:
					ruts.append_array([at + across * side * half_width * 0.46, end + across * side * half_width * 0.46])
				if luck > 0.72 and piece >= ROAD_PIECE:
					var stone: Vector2 = at + across * side * half_width * (0.7 + luck * 0.6)
					stones.append_array([stone, stone + along * 0.35])
			if LandscapePainter.hash01(mark, 3, 71) > 0.35:
				crown.append_array([at, end])
			mark += 1
			travelled += piece
		travelled = 0.0
	if edges.size() < 2:
		return
	draw_multiline(edges, RegionMapStyle.COLOR_ROAD_EDGE, 0.34)
	if road.road_class != RegionMapGeometry.ROAD_PATH:
		if not crown.is_empty():
			draw_multiline(crown, Color(color.lightened(0.14), 0.8), half_width * 0.36)
		if not ruts.is_empty():
			draw_multiline(ruts, RegionMapStyle.COLOR_ROAD_RUT, half_width * 0.3)
	if not stones.is_empty():
		draw_multiline(stones, RegionMapStyle.COLOR_STONE_LIGHT, 0.3)

# The bridges of the town's map (GreatWorkPainter), at this map's size: stone arches on the great roads, planks on
# trestles elsewhere.
func draw_bridge(bridge: RegionMapGeometry.BridgeShape) -> void:
	var half: Vector2 = Vector2.from_angle(bridge.angle) * bridge.length * 0.5
	var drawn_width: float = TownMapStyle.TILE * (1.12 if bridge.is_stone else 0.76)
	var share: float = bridge.width * 1.2 / drawn_width
	draw_set_transform(bridge.center, 0.0, Vector2.ONE * share)
	if bridge.is_stone:
		GreatWorkPainter.bridge(self, -half / share, half / share, 1.0)
	else:
		GreatWorkPainter.timber_bridge(self, -half / share, half / share)
	draw_set_transform(Vector2.ZERO)

# --- Settlements ------------------------------------------------------------------

func draw_settlement(settlement: RegionMapGeometry.SettlementShape) -> void:
	# Trodden yards and gardens around each house make even a hamlet read as a settled spot.
	# Buildings stand only on open land, so their yards never spread over water.
	for building: RegionMapGeometry.BuildingShape in settlement.buildings:
		draw_blob(self, building.position + Vector2(0.4, 0.6), Vector2(4.4, 3.8), YARD_COLOR, 12)
	if settlement.plaza_radius > 0.0:
		draw_blob(self, settlement.center, Vector2(settlement.plaza_radius, settlement.plaza_radius * 0.9), RegionMapStyle.COLOR_PLAZA, 14)
	else:
		draw_blob(self, settlement.center, Vector2(2.8, 2.4), RegionMapStyle.COLOR_PATH, 10)
	if settlement.enclosure == "palisade":
		draw_arc(settlement.center + Vector2(0.5, 0.7), settlement.enclosure_radius, 0.0, TAU, 64, RegionMapStyle.COLOR_SHADOW, 1.4, true)
		draw_arc(settlement.center, settlement.enclosure_radius, 0.0, TAU, 64, RegionMapStyle.COLOR_PALISADE, 1.1, true)
		if lod >= 1:
			var posts: int = int(TAU * settlement.enclosure_radius / 1.6)
			for i in range(posts):
				var angle: float = TAU * i / posts
				draw_circle(settlement.center + Vector2(cos(angle), sin(angle)) * settlement.enclosure_radius, 0.55, RegionMapStyle.COLOR_PALISADE.darkened(0.25))
	var ordered: Array[RegionMapGeometry.BuildingShape] = settlement.buildings.duplicate()
	ordered.sort_custom(func(a: RegionMapGeometry.BuildingShape, b: RegionMapGeometry.BuildingShape) -> bool: return a.position.y < b.position.y)
	for building: RegionMapGeometry.BuildingShape in ordered:
		draw_building(building)
	if settlement.enclosure == "wall":
		draw_town_wall(settlement, 1.0)
	if settlement.old_wall_radius > 0.0:
		draw_town_wall(settlement, settlement.old_wall_radius / settlement.enclosure_radius)
	if settlement.is_player:
		draw_banner(settlement.center + Vector2(0.0, -1.0), RegionMapStyle.COLOR_PLAYER_BANNER)

# A building seen from above: its gable roof, lit on the side facing the light.
func draw_building(building: RegionMapGeometry.BuildingShape) -> void:
	var half: Vector2 = building.size * 0.5
	var height_offset: Vector2 = Vector2(1.0, 1.2) * (1.6 if building.kind == "church" else 1.0)
	var wall: Color = RegionMapStyle.COLOR_TOWN_WALL if building.kind == "church" else RegionMapStyle.COLOR_WALL_TIMBER
	BuildingPainter.draw_gabled(self, building.position, building.size, building.angle, building.roof, wall, height_offset, 0.9, 0.35)
	var axis: Vector2 = Vector2(cos(building.angle), sin(building.angle))
	if building.kind == "church":
		var tower: Vector2 = building.position + axis * (half.x + 0.9)
		draw_convex(self, rotated_rect(tower + Vector2(1.6, 2.0), Vector2(1.2, 1.2), building.angle), RegionMapStyle.COLOR_SHADOW)
		draw_convex(self, rotated_rect(tower, Vector2(1.2, 1.2), building.angle), RegionMapStyle.COLOR_TOWN_WALL.darkened(0.15))
		draw_blob(self, tower + Vector2(-0.25, -0.3), Vector2(0.75, 0.75), RegionMapStyle.COLOR_ROOF_SLATE.lightened(0.2), 6)

func draw_town_wall(settlement: RegionMapGeometry.SettlementShape, share: float) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for i in range(settlement.wall.size()):
		line.append(settlement.center + Vector2.from_angle(TAU * i / settlement.wall.size()) * settlement.wall[i] * share)
	line.append(line[0])
	draw_polyline(Transform2D(0.0, Vector2(0.6, 0.8)) * line, RegionMapStyle.COLOR_SHADOW, 1.8, true)
	draw_polyline(line, RegionMapStyle.COLOR_TOWN_WALL, 1.4, true)
	for i in range(0, line.size() - 1, 4):
		var tower: Vector2 = line[i]
		draw_blob(self, tower + Vector2(0.5, 0.6), Vector2(1.4, 1.2), RegionMapStyle.COLOR_SHADOW, 8)
		draw_blob(self, tower, Vector2(1.3, 1.3), RegionMapStyle.COLOR_TOWN_WALL.lightened(0.1), 8)

func draw_banner(base: Vector2, color: Color) -> void:
	var top: Vector2 = base + Vector2(0.0, -7.0)
	draw_line(base + Vector2(1.2, 1.0), top + Vector2(4.0, 3.5), RegionMapStyle.COLOR_SHADOW, 0.6)
	draw_line(base, top, Color(0.22, 0.17, 0.12), 0.5, true)
	draw_convex(self, PackedVector2Array([top, top + Vector2(4.2, 1.2), top + Vector2(0.0, 2.6)]), color)
