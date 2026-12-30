class_name WorldRealmLayer
extends WorldMapLayer

# The player's own towns on the world map. They're drawn from the simulation's towns, handed over when the
# map opens, and never enter the world's data: the other peoples' towns are reckoned from that.
#
# A realm's towns stand close together at this scale, so where symbols would touch only the most important is
# drawn, and its label says how many more are there. Nearer in, they come apart.

const LABEL_SIZE: int = 14

# The seat first, then the largest.
var towns: Array[WorldMapData.Settlement] = []

# Town names, positions and people, the seat first: [{"name", "position", "people", "seat"}].
func set_towns(entries: Array[Dictionary]) -> void:
	towns.clear()
	for entry: Dictionary in entries:
		var town: WorldMapData.Settlement = WorldMapData.Settlement.new()
		town.name = str(entry["name"])
		town.position = entry["position"]
		town.population = int(entry["people"])
		town.tier = WorldTowns.get_tier(town.population)
		town.is_capital = bool(entry["seat"])
		towns.append(town)
	towns.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool:
		if a.is_capital != b.is_capital:
			return a.is_capital
		return a.population > b.population if a.population != b.population else a.name < b.name)
	queue_redraw()

# Never smaller than a town's symbol: these are the ones the player is looking for.
static func get_icon_radius(town: WorldMapData.Settlement, at_zoom: float) -> float:
	return maxf(WorldMapStyle.settlement_icon_radius(town, at_zoom), 9.0)

static func get_icon_rect(town: WorldMapData.Settlement, at_zoom: float) -> Rect2:
	var radius: float = get_icon_radius(town, at_zoom)
	return Rect2(town.position * at_zoom - Vector2(radius * 1.1, radius * 1.3), Vector2(radius * 2.2, radius * 2.2))

# The towns with room for a symbol at a zoom: [{"town", "more"}], where "more" is how many others lie under it.
func get_shown(at_zoom: float) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for town: WorldMapData.Settlement in towns:
		var rect: Rect2 = get_icon_rect(town, at_zoom)
		var under: int = -1
		for i in range(shown.size()):
			if get_icon_rect(shown[i]["town"], at_zoom).intersects(rect):
				under = i
				break
		if under >= 0:
			shown[under]["more"] = int(shown[under]["more"]) + 1
		else:
			shown.append({"town": town, "more": 0})
	return shown

static func describe(entry: Dictionary) -> String:
	var more: int = int(entry["more"])
	var town: WorldMapData.Settlement = entry["town"]
	return town.name if more == 0 else "%s and %d more" % [town.name, more]

# A smith's hammer struck through, on parchment: a trade the player's own put an end to (TradeWake).
static func draw_cold_forge(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at, radius, Color(0.96, 0.91, 0.78))
	canvas.draw_arc(at, radius, 0.0, TAU, 24, UiKit.INK, radius * 0.16, true)
	canvas.draw_line(at + Vector2(0.0, -radius * 0.1), at + Vector2(0.0, radius * 0.65), UiKit.INK, radius * 0.22)
	canvas.draw_rect(Rect2(at + Vector2(-radius * 0.45, -radius * 0.55), Vector2(radius * 0.9, radius * 0.45)), UiKit.INK)
	canvas.draw_line(at + Vector2(-radius * 0.7, radius * 0.7), at + Vector2(radius * 0.7, -radius * 0.7), Color(0.68, 0.18, 0.12), radius * 0.24)

# Over each such place, with a line back to the player's seat.
func draw_wake() -> void:
	if towns.is_empty():
		return
	for id: int in TradeWake.get_marked(data):
		var place: WorldMapData.Settlement = data.get_settlement(id)
		if place == null or not is_in_view(Rect2(place.position, Vector2.ZERO).expand(towns[0].position)):
			continue
		var radius: float = 8.0 / zoom
		var line: Vector2 = place.position - towns[0].position
		# The short way round the world is the long way on the sheet: no line across the whole map.
		if absf(line.x) < data.world_size.x * 0.5:
			draw_dashed_line(towns[0].position, place.position, Color(0.68, 0.18, 0.12, 0.75), 1.6 / zoom, 6.0 / zoom)
		draw_cold_forge(self, place.position + Vector2(radius, -radius) * 1.3, radius)

# Nearer than this, each town shows what is carved over its doors.
const SIGN_ZOOM: float = 1.4

func draw_land() -> void:
	var towns_now: Dictionary = (data.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {})
	if zoom >= SIGN_ZOOM and data.has_meta(WorldTowns.SHOWN):
		for place: WorldMapData.Settlement in data.settlements:
			var side: float = maxf(WorldMapStyle.settlement_icon_radius(place, zoom), 9.0) / zoom
			if is_in_view(Rect2(place.position, Vector2.ZERO).grow(side * 3.0)):
				TownSignPainter.board(self, FarLand.get_sign(data, place), place.position + Vector2(-side - 13.0 / zoom, -side * 0.2), 11.0 / zoom, 1.0 / zoom)
	if towns.is_empty():
		return
	for id: int in FarLand.get_marked(data):
		var place: WorldMapData.Settlement = data.get_settlement(id)
		if place == null or not is_in_view(Rect2(place.position, Vector2.ZERO).expand(towns[0].position)):
			continue
		var radius: float = 12.0 / zoom
		if absf(place.position.x - towns[0].position.x) < data.world_size.x * 0.5:
			draw_dashed_line(towns[0].position, place.position, Color(0.36, 0.28, 0.12, 0.8), 1.6 / zoom, 6.0 / zoom)
		TownSignPainter.draw_bare(self, place.position + Vector2(radius * 1.9, -radius * 1.2), radius, "tree" if towns_now[id]["bare"].has(FarLand.WOODS) else "fish")

func draw_world() -> void:
	draw_set_transform(draw_offset)
	draw_wake()
	draw_land()
	var shown: Array[Dictionary] = get_shown(zoom)
	shown.reverse()
	for entry: Dictionary in shown:
		var town: WorldMapData.Settlement = entry["town"]
		var icon_scale: float = get_icon_radius(town, zoom) / zoom
		if not is_in_view(Rect2(town.position, Vector2.ZERO).grow(icon_scale * 2.0)):
			continue
		draw_set_transform(draw_offset + town.position, 0.0, Vector2(icon_scale, icon_scale))
		SettlementIconPainter.draw_icon(self, town, RegionMapStyle.COLOR_PLAYER_BANNER, 1.0, Color(0, 0, 0, 0))
	draw_set_transform(draw_offset)
