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

func draw_world() -> void:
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
