class_name TownNaturePainter
extends RefCounted

# Trees, brush, rocks and reeds of the town map, drawn as its buildings are (TownInk): standing on their foot, seen from the
# south, inked round, lit from the northwest, their shadow lying to the east. The regional map keeps its own, seen from above
# (LandscapePainter). Everything goes into a TriangleBatch, a wood being thousands of trees: a line round a shape is the same
# shape a little larger, laid under it in ink.

const LINE: float = 0.34
# Small things get a finer line, or from far off they are all ink.
static func line_of(r: float) -> float:
	return minf(LINE, r * 0.08)
const BARK: Color = Color(0.42, 0.30, 0.20)
const BIRCH: Color = Color(0.80, 0.77, 0.69)
const REED: Color = Color(0.50, 0.55, 0.28)
const REED_HEAD: Color = Color(0.42, 0.27, 0.16)
const STONE: Color = Color(0.66, 0.64, 0.59)
const IRON: Color = Color(0.50, 0.33, 0.24)
# What leaves turn to, and the snow that lies on what keeps them.
const TURNED: Array[Color] = [Color(0.80, 0.47, 0.18), Color(0.82, 0.62, 0.22), Color(0.66, 0.30, 0.18), Color(0.60, 0.55, 0.24)]
const SNOW: Color = Color(0.93, 0.95, 0.97)

const SPRING: int = TownBuildingPainter.SPRING
const SUMMER: int = TownBuildingPainter.SUMMER
const AUTUMN: int = TownBuildingPainter.AUTUMN
const WINTER: int = TownBuildingPainter.WINTER
# Warmer than this, or in dry country, the land stays as it is the year round.
const EVERGREEN_FROM: float = 0.68

# The season the wild land shows.
static func season_of(season: int, climate: Dictionary) -> int:
	if float(climate.get("temperature", 0.55)) > EVERGREEN_FROM or str(climate.get("family", "")) == RegionalTerrain.CLIMATE_ARID:
		return SUMMER
	return season

static func luck(index: int, salt: int, kind: int) -> float:
	return LandscapePainter.hash01(index, salt, kind)

# The ink round leaves is their own shade, nearly black.
static func ink_of(color: Color) -> Color:
	return color.darkened(0.62).lerp(TownInk.INK, 0.35)

static func lay_shadow(batch: RegionMapLayer.TriangleBatch, foot: Vector2, along: float, deep: float) -> void:
	batch.add_blob(foot + Vector2(along * 0.62, deep * 0.1), Vector2(along, deep), RegionMapStyle.COLOR_SHADOW, 11)

static func trunk(batch: RegionMapLayer.TriangleBatch, foot: Vector2, wide: float, tall: float, bark: Color) -> void:
	var line: float = line_of(tall * 1.4)
	batch.add_polygon(PackedVector2Array([foot + Vector2(-wide * 0.72 - line, line), foot + Vector2(-wide * 0.45 - line, -tall), foot + Vector2(wide * 0.45 + line, -tall), foot + Vector2(wide * 0.72 + line, line)]), ink_of(bark))
	batch.add_polygon(PackedVector2Array([foot + Vector2(-wide * 0.72, 0), foot + Vector2(-wide * 0.45, -tall), foot + Vector2(wide * 0.45, -tall), foot + Vector2(wide * 0.72, 0)]), bark.darkened(0.25))
	batch.add_polygon(PackedVector2Array([foot + Vector2(-wide * 0.72, 0), foot + Vector2(-wide * 0.45, -tall), foot + Vector2(0, -tall), foot + Vector2(-wide * 0.05, 0)]), bark)

# --- Trees ----------------------------------------------------------------------------------------------------------

static func add_broadleaf(batch: RegionMapLayer.TriangleBatch, style: Dictionary, foot: Vector2, r: float, variant: float, season: int = SUMMER) -> void:
	var salt: int = int(variant * 1000.0)
	var bark: Color = BIRCH if salt % 7 == 0 else BARK
	lay_shadow(batch, foot, r * 1.35, r * 0.5)
	if season == WINTER:
		bare_tree(batch, foot, r, salt, bark)
		return
	var colors: Array[Color] = LandscapePainter.tree_colors(style, variant)
	if season == AUTUMN and luck(salt, 1, 11) < 0.8:
		var turned: Color = TURNED[int(luck(salt, 2, 11) * (TURNED.size() - 0.01))]
		colors = [colors[0].lerp(turned.darkened(0.38), 0.75), colors[1].lerp(turned, 0.75), colors[2].lerp(turned.lightened(0.3), 0.8)]
	elif season == SPRING:
		colors = [colors[0], colors[1].lightened(0.07), colors[2].lerp(Color(0.80, 0.86, 0.45), 0.25)]
	trunk(batch, foot, r * 0.17, r * 0.7, bark)
	var middle: Vector2 = foot + Vector2((luck(salt, 3, 11) - 0.5) * r * 0.2, -r * 1.08)
	# Taller than wide, or wider than tall: no two crowns are one shape.
	var stretch: Vector2 = Vector2(1.0, 0.86).lerp(Vector2(0.86, 1.06), luck(salt, 4, 11))
	var boughs: Array[Vector3] = [Vector3(middle.x, middle.y, r * 0.62)]
	var count: int = 6 + salt % 2
	for k: int in count:
		var way: Vector2 = Vector2.from_angle(TAU * (k + 0.35 * luck(k, salt, 3)) / count + variant * TAU)
		var at: Vector2 = middle + way * stretch * r * (0.52 + 0.14 * luck(k, salt, 4))
		boughs.append(Vector3(at.x, at.y, r * (0.36 + 0.14 * luck(k, salt, 5))))
	for bough: Vector3 in boughs:
		batch.add_blob(Vector2(bough.x, bough.y), Vector2.ONE * (bough.z + line_of(r)), ink_of(colors[0]), 9)
	for bough: Vector3 in boughs:
		batch.add_blob(Vector2(bough.x, bough.y), Vector2.ONE * bough.z, colors[0], 9)
	# Each bough catches the light on its own upper left; those low on the east stay in shade.
	for bough: Vector3 in boughs:
		var side: Vector2 = (Vector2(bough.x, bough.y) - middle) / r
		var lit: float = clampf(0.62 - side.x * 0.55 - side.y * 0.75, 0.0, 1.0)
		if lit > 0.12:
			batch.add_blob(Vector2(bough.x, bough.y) + Vector2(-0.15, -0.2) * bough.z, Vector2.ONE * bough.z * 0.78, colors[0].lerp(colors[1], 0.35 + 0.65 * lit), 9)
		if lit > 0.62:
			batch.add_blob(Vector2(bough.x, bough.y) + Vector2(-0.3, -0.38) * bough.z, Vector2(0.44, 0.36) * bough.z, colors[1].lerp(colors[2], 0.75), 7)
	# A few leaves picked out with the pen.
	for k: int in 4:
		var at: Vector2 = middle + Vector2.from_angle(TAU * luck(k, salt, 6)) * r * (0.2 + 0.45 * luck(k, salt, 7))
		arc_mark(batch, at, r * 0.15, Color(ink_of(colors[0]), 0.55))

# A small cup of a line, as leaves are drawn.
static func arc_mark(batch: RegionMapLayer.TriangleBatch, at: Vector2, s: float, color: Color) -> void:
	batch.add_polygon(PackedVector2Array([at + Vector2(-s, -s * 0.5), at + Vector2(-s * 0.3, s * 0.35), at + Vector2(-s * 0.35, 0.0)]), color)
	batch.add_polygon(PackedVector2Array([at + Vector2(-s * 0.35, 0.0), at + Vector2(-s * 0.3, s * 0.35), at + Vector2(s, -s * 0.4)]), color)

static func bare_tree(batch: RegionMapLayer.TriangleBatch, foot: Vector2, r: float, salt: int, bark: Color) -> void:
	trunk(batch, foot, r * 0.17, r * 0.8, bark)
	var fork: Vector2 = foot + Vector2(0, -r * 0.72)
	for k: int in 5:
		var way: Vector2 = Vector2.from_angle(-PI * (0.14 + 0.18 * k + 0.08 * (luck(k, salt, 8) - 0.5)))
		var tip: Vector2 = fork + way * r * (0.95 + 0.25 * luck(k, salt, 9))
		limb(batch, fork, tip, r * 0.075, ink_of(bark).lerp(bark, 0.35))
		var part: Vector2 = fork.lerp(tip, 0.5)
		for side: float in [-0.6, 0.55]:
			limb(batch, part, part + way.rotated(side) * r * 0.42, r * 0.045, ink_of(bark).lerp(bark, 0.35))

static func limb(batch: RegionMapLayer.TriangleBatch, from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	var across: Vector2 = (to - from).normalized().orthogonal() * wide
	batch.add_polygon(PackedVector2Array([from - across, to - across * 0.35, to + across * 0.35, from + across]), color)

# Skirts of boughs one over another, the west side lit.
static func add_conifer(batch: RegionMapLayer.TriangleBatch, style: Dictionary, foot: Vector2, r: float, variant: float, season: int = SUMMER) -> void:
	var salt: int = int(variant * 1000.0)
	var colors: Array[Color] = LandscapePainter.tree_colors(style, variant)
	# Darker and bluer than the leaf trees beside it.
	var base: Color = colors[1].lerp(Color(0.15, 0.32, 0.27), 0.4)
	var dark: Color = base.darkened(0.32)
	lay_shadow(batch, foot, r * 1.45, r * 0.38)
	trunk(batch, foot, r * 0.13, r * 0.4, BARK)
	var tall: float = r * (2.35 + 0.45 * luck(salt, 1, 12))
	var tiers: int = 4
	for tier: int in tiers:
		var low: float = -r * 0.22 - tall * 0.78 * tier / tiers
		var high: float = low - tall * 0.42
		var half: float = r * lerpf(0.86, 0.34, float(tier) / (tiers - 1.0))
		var skirt: PackedVector2Array = PackedVector2Array([foot + Vector2(0, high)])
		var teeth: int = 6
		for k: int in teeth + 1:
			var part: float = 1.0 - 2.0 * k / teeth
			skirt.append(foot + Vector2(part * half, low + (r * 0.13 if k % 2 == 0 else 0.0) - absf(part) * r * 0.1))
		var under: PackedVector2Array = PackedVector2Array()
		var heart: Vector2 = foot + Vector2(0, (low + high) * 0.5)
		for point: Vector2 in skirt:
			under.append(point + (point - heart).normalized() * line_of(r) * 1.15)
		batch.add_polygon(under, ink_of(dark))
		batch.add_polygon(skirt, dark)
		var west: PackedVector2Array = PackedVector2Array([skirt[0]])
		for k: int in range(4, skirt.size()):
			west.append(skirt[k])
		batch.add_polygon(west, base)
		batch.add_polygon(PackedVector2Array([skirt[0], foot + Vector2(-half * 0.45, low - r * 0.06), foot + Vector2(-half * 0.86, low - r * 0.02)]), (SNOW if season == WINTER else colors[2].lerp(base, 0.45)))

# --- Low growth -------------------------------------------------------------------------------------------------------

static func add_shrub(batch: RegionMapLayer.TriangleBatch, style: Dictionary, foot: Vector2, r: float, variant: float, season: int = SUMMER) -> void:
	var salt: int = int(variant * 1000.0)
	var colors: Array[Color] = LandscapePainter.tree_colors(style, variant)
	if season == AUTUMN:
		colors = [colors[0].lerp(TURNED[salt % 4].darkened(0.4), 0.45), colors[1].lerp(TURNED[salt % 4], 0.45), colors[2].lerp(TURNED[salt % 4].lightened(0.3), 0.45)]
	elif season == WINTER:
		colors = [Color(0.36, 0.31, 0.24), Color(0.48, 0.42, 0.33), SNOW.darkened(0.08)]
	lay_shadow(batch, foot, r * 1.05, r * 0.4)
	var mounds: Array[Vector3] = [Vector3(-0.42, -0.3, 0.46), Vector3(0.42, -0.28, 0.44), Vector3(0.02, -0.52, 0.56 + 0.1 * variant)]
	for mound: Vector3 in mounds:
		batch.add_blob(foot + Vector2(mound.x, mound.y) * r, Vector2(mound.z * r + line_of(r), mound.z * r * 0.9 + line_of(r)), ink_of(colors[0]), 8)
	for mound: Vector3 in mounds:
		batch.add_blob(foot + Vector2(mound.x, mound.y) * r, Vector2(mound.z, mound.z * 0.9) * r, colors[0], 8)
	for mound: Vector3 in mounds:
		batch.add_blob(foot + Vector2(mound.x - 0.08, mound.y - 0.1) * r, Vector2(mound.z, mound.z * 0.9) * r * 0.72, colors[1], 8)
	batch.add_blob(foot + Vector2(-0.14, -0.72) * r, (Vector2(0.52, 0.26) if season == WINTER else Vector2(0.24, 0.15)) * r, colors[2], 7)

# The thorny growth of dry country: a low crown on several stems.
static func add_scrub(batch: RegionMapLayer.TriangleBatch, style: Dictionary, foot: Vector2, r: float, variant: float, season: int = SUMMER) -> void:
	for side: float in [-0.35, 0.05, 0.4]:
		limb(batch, foot + Vector2(side * 0.3 * r, 0), foot + Vector2(side * r, -r * 0.8), r * 0.07, ink_of(BARK).lerp(BARK, 0.4))
	add_shrub(batch, style, foot + Vector2(0, -r * 0.42), r * 1.02, variant, SUMMER if season == WINTER else season)

static func add_reeds(batch: RegionMapLayer.TriangleBatch, foot: Vector2, r: float, variant: float, season: int = SUMMER) -> void:
	var salt: int = int(variant * 1000.0)
	var green: Color = REED if season < AUTUMN else Color(0.66, 0.56, 0.32)
	for k: int in 6:
		var from: Vector2 = foot + Vector2((k - 2.5) * r * 0.2, luck(k, salt, 13) * r * 0.25)
		var tip: Vector2 = from + Vector2((k - 2.5) * 0.09 + 0.12, -0.8 - 0.55 * luck(k, salt, 14)) * r
		limb(batch, from, tip, r * 0.075, green.darkened(0.3 if k % 2 == 0 else 0.0))
		if k % 3 == 1:
			limb(batch, tip + Vector2(0, r * 0.12), tip + Vector2(0.02, -0.24) * r, r * 0.1, REED_HEAD)

# --- Rock --------------------------------------------------------------------------------------------------------------

# How many blocks lie on a tile of rock: falls of a few, and a stray one here and there. The town's quarters ask it too.
static func blocks_at(h: Vector2i) -> int:
	if luck(h.x / 3, h.y / 3, 59) > 0.62:
		return 1 + (1 if luck(h.x, h.y, 60) > 0.6 else 0)
	return 1 if luck(h.x, h.y, 60) > 0.93 else 0

# A broken block: its top in light, its south face, and its east side in shade.
static func add_boulder(batch: RegionMapLayer.TriangleBatch, foot: Vector2, r: float, variant: float, is_iron: bool = false, tint: Color = Color.TRANSPARENT) -> void:
	var salt: int = int(variant * 1000.0)
	var stone: Color = tint if tint.a > 0.0 else (IRON if is_iron else STONE)
	stone = stone.darkened(0.12 * luck(salt, 1, 15))
	var wide: float = r * (0.95 + 0.3 * luck(salt, 2, 15))
	var tall: float = r * (0.75 + 0.5 * luck(salt, 3, 15))
	var lean: float = (luck(salt, 4, 15) - 0.5) * 0.4 * r
	var a: Vector2 = foot + Vector2(-wide, 0)
	var b: Vector2 = foot + Vector2(-wide * 0.78, -tall * 0.62)
	var top_west: Vector2 = foot + Vector2(-wide * 0.3 + lean, -tall * 1.12)
	var top_east: Vector2 = foot + Vector2(wide * 0.42 + lean, -tall)
	var c: Vector2 = foot + Vector2(wide * 0.95, -tall * 0.42)
	var d: Vector2 = foot + Vector2(wide * 0.86, 0)
	var ridge: Vector2 = foot + Vector2(wide * 0.28, -tall * 0.55)
	batch.add_polygon(PackedVector2Array([foot + Vector2(-wide * 0.6, r * 0.14), foot + Vector2(wide * 1.1, r * 0.16), foot + Vector2(wide * 2.0, -r * 0.18), foot + Vector2(wide * 1.5, -r * 0.42), foot + Vector2(0, -r * 0.4)]), RegionMapStyle.COLOR_SHADOW)
	var outline: PackedVector2Array = PackedVector2Array([a, b, top_west, top_east, c, d])
	var heart: Vector2 = foot + Vector2(0, -tall * 0.45)
	var under: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		under.append(point + (point - heart).normalized() * line_of(r) * 1.1)
	batch.add_polygon(under, ink_of(stone))
	batch.add_polygon(outline, stone.darkened(0.08))
	batch.add_polygon(PackedVector2Array([b, top_west, top_east, ridge]), stone.lightened(0.32))
	batch.add_polygon(PackedVector2Array([ridge, top_east, c, d, foot + Vector2(wide * 0.3, 0)]), stone.darkened(0.34))
	if r > 1.4:
		limb(batch, ridge, foot + Vector2(-wide * 0.25, -tall * 0.12), line_of(r) * 0.45, Color(ink_of(stone), 0.6))
