class_name WorldMarkerLayer
extends WorldMapLayer

# The numbered pins of the places suggested to a new player, the same numbers as in the list beside the map
# (WorldMapPanel). Pointing at a pin lights its entry in the list and the other way round.

const RADIUS: float = 13.0

# Regions in the list's order; empty once the choice is made.
var places: PackedInt32Array = PackedInt32Array()
var hovered_region_id: int = -1

func set_places(regions: PackedInt32Array) -> void:
	if regions != places:
		places = regions
		queue_redraw()

func set_hovered(region_id: int) -> void:
	if region_id != hovered_region_id:
		hovered_region_id = region_id
		queue_redraw()

# The pin stands on its point, its head above it.
static func get_head(anchor: Vector2) -> Vector2:
	return anchor - Vector2(0.0, RADIUS * 2.0)

static func get_rect(anchor: Vector2) -> Rect2:
	return Rect2(get_head(anchor) - Vector2(RADIUS, RADIUS), Vector2(RADIUS * 2.0, RADIUS * 3.0))

func draw_world() -> void:
	for index: int in range(places.size()):
		var region: WorldMapData.Region = data.get_region(places[index])
		draw_set_transform(draw_offset + region.centroid, 0.0, Vector2.ONE / zoom)
		draw_pin(self, Vector2.ZERO, index + 1, region.id == hovered_region_id)
	draw_set_transform(draw_offset)

static func draw_pin(canvas: CanvasItem, anchor: Vector2, number: int, lit: bool) -> void:
	var size: float = RADIUS * (1.22 if lit else 1.0)
	var head: Vector2 = anchor - Vector2(0.0, size * 2.0)
	SettlementIconPainter.draw_ellipse(canvas, anchor, Vector2(size * 0.55, size * 0.2), Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(-size * 0.62, size * 0.70), anchor, head + Vector2(size * 0.62, size * 0.70)]), Color(0.24, 0.10, 0.06))
	draw_seal(canvas, head, size, number, lit)

# The seal alone, as it stands in the list.
static func draw_seal(canvas: CanvasItem, middle: Vector2, size: float, number: int, lit: bool) -> void:
	canvas.draw_circle(middle, size + 1.5, Color(0.24, 0.10, 0.06), true, -1.0, true)
	canvas.draw_circle(middle, size, UiKit.BRASS_LIGHT if lit else UiKit.BRASS, true, -1.0, true)
	canvas.draw_circle(middle, size - 2.4, Color(0.62, 0.17, 0.12) if lit else Color(0.46, 0.11, 0.09), true, -1.0, true)
	var letters: int = roundi(size * 1.25)
	canvas.draw_string(UiKit.title_font(), middle + Vector2(-size, letters * 0.35), str(number), HORIZONTAL_ALIGNMENT_CENTER, size * 2.0, letters, UiKit.CREAM)
