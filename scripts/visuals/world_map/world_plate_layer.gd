class_name WorldPlateLayer
extends Node2D

# The paper round the map when the whole world is on the screen: a planet wraps round for ever, but a sheet of it has edges.
# Where the open map is wider than the world, the rest is margin, ruled and marked off in degrees, instead of the same
# lands a second time. It slides away as the view closes.

const RULE: float = 9.0

var view: WorldMapView = null

# The strips left and right of the sheet; empty when the world fills the view.
func get_margins() -> Array[Rect2]:
	var open: Rect2 = view.get_open_rect()
	var spare: float = (open.size.x - view.data.world_size.x * view.zoom) * 0.5
	if spare <= 0.5:
		return []
	return [Rect2(open.position, Vector2(spare, open.size.y)), Rect2(open.end.x - spare, open.position.y, spare, open.size.y)]

func is_over(at: Vector2) -> bool:
	return get_margins().any(func(margin: Rect2) -> bool: return margin.has_point(at))

func _draw() -> void:
	if view == null or view.data == null:
		return
	var margins: Array[Rect2] = get_margins()
	for index: int in range(margins.size()):
		var margin: Rect2 = margins[index]
		UiKit.draw_paper(self, margin, Color(0.885, 0.835, 0.715))
		var edge: float = margin.end.x if index == 0 else margin.position.x
		var outward: float = -1.0 if index == 0 else 1.0
		for step: int in range(5):
			draw_rect(Rect2(edge - outward * step - 0.5, margin.position.y, 1.0, margin.size.y), Color(0.0, 0.0, 0.0, 0.10))
		var ink: Color = Color(UiKit.INK, 0.8)
		draw_rect(Rect2(edge - 1.0, margin.position.y, 2.0, margin.size.y), ink)
		if margin.size.x < RULE + 4.0:
			continue
		# A scale of latitude: filled and empty by turns every five degrees.
		var out: float = edge + outward * RULE
		draw_rect(Rect2(out - 0.5, margin.position.y, 1.0, margin.size.y), ink)
		var top: int = int(floor(view.data.latitude_range.x / 5.0))
		for band: int in range(top, int(view.data.latitude_range.y / 5.0) - 1, -1):
			var from: float = get_y(band * 5.0)
			var to: float = get_y(band * 5.0 - 5.0)
			if band % 2 == 0:
				draw_rect(Rect2(minf(edge, out) + 2.0, from, RULE - 4.0, to - from).intersection(margin), ink)
			if margin.size.x >= 38.0 and band % 4 == 0 and from > margin.position.y + 12.0 and from < margin.end.y - 6.0:
				var words: String = "%d°" % absi(band * 5)
				var wide: float = UiKit.width_of(UiKit.story_font(), words, 12)
				draw_string(UiKit.story_font(), Vector2(out + 5.0 if index == 1 else out - 5.0 - wide, from + 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, UiKit.INK_SOFT)

func get_y(latitude: float) -> float:
	return view.world_root.position.y + view.data.y_of_latitude(latitude) * view.zoom
