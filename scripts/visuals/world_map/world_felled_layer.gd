class_name WorldFelledLayer
extends WorldMapLayer

# The country round a place whose woods are going (FarLand), whoever's axes they were: trodden ground and stumps, under the
# roads and the towns, wider and barer the less is left.

const NEAREST: float = 0.5
const REACH: float = 46.0
const GROUND: Color = Color(0.60, 0.47, 0.29)
const THIN: float = 0.5

func draw_world() -> void:
	if zoom < NEAREST:
		return
	var towns: Dictionary = (data.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {})
	for place: WorldMapData.Settlement in data.settlements:
		var woods: float = float((towns.get(place.id, {}) as Dictionary).get(FarLand.WOODS, -1.0))
		if woods >= 0.0 and woods < THIN and is_in_view(Rect2(place.position, Vector2.ZERO).grow(REACH * 1.5)):
			draw_felled(place, clampf(inverse_lerp(THIN, EconomyBalance.FAR_BARE, woods), 0.2, 1.0))

func draw_felled(place: WorldMapData.Settlement, gone: float) -> void:
	var stumps: PackedVector2Array = PackedVector2Array()
	for index: int in roundi(46.0 * gone):
		var lot: int = posmod(hash([place.id, index, "felled"]), 10000)
		var at: Vector2 = place.position + Vector2.from_angle(float(lot % 100) / 100.0 * TAU) * REACH * (0.55 + 0.45 * gone) * sqrt(0.04 + 0.96 * float(lot / 100) / 100.0) * Vector2(1.0, 0.8)
		if data.region_id_at(at) >= 0:
			stumps.append(at)
	for at: Vector2 in stumps:
		TownQuartersLayer.blot(self, at, 13.0, Color(GROUND, 0.55))
	for at: Vector2 in stumps:
		draw_circle(at + Vector2(0.7, 0.9), 2.5, Color(0.22, 0.15, 0.09, 0.85))
		draw_circle(at, 2.1, TownSignPainter.STUMP)
		draw_circle(at, 0.9, TownSignPainter.STUMP.darkened(0.3))
