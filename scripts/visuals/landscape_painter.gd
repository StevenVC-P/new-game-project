class_name LandscapePainter
extends RefCounted

# Natural features painted the same way at every scale: trees, shrubs, peaks, and boulders,
# seen from above and a little to the south, with shadows falling southeast. The regional
# map and the town map both paint through these, so a wood is the same wood in both.
# Shapes go into a TriangleBatch so thousands of them flush as one draw command.

const FLOWER_COLORS: Array[Color] = [Color(0.98, 0.96, 0.88), Color(0.98, 0.84, 0.30), Color(0.76, 0.58, 0.88)]

# The ink round each, in map units.
const INK: Color = Color(0.15, 0.12, 0.08, 0.85)
const INK_WIDTH: float = 0.26

static func hash01(x: int, y: int, salt: int) -> float:
	return float(hash(Vector3i(x, y, salt)) & 0xFFFF) / 65535.0

static func faded(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)

# Dark, base, and light canopy colors of a tree style (RegionMapStyle.tree_style_for), shifted
# per tree so a wood is not one flat green.
static func tree_colors(style: Dictionary, variant: float) -> Array[Color]:
	var shift: float = (variant - 0.5) * 0.18
	var base: Color = style["base"]
	var dark: Color = style["dark"]
	var light: Color = style["light"]
	if shift > 0.0:
		return [dark.lightened(shift), base.lightened(shift), light.lightened(shift * 0.5)]
	return [dark.darkened(-shift), base.darkened(-shift), light.darkened(-shift * 0.5)]

static func add_broadleaf(batch: RegionMapLayer.TriangleBatch, style: Dictionary, center: Vector2, r: float, variant: float) -> void:
	var colors: Array[Color] = tree_colors(style, variant)
	batch.add_blob(center + Vector2(r * 0.5, r * 0.55), Vector2(r * 1.05, r * 0.78), RegionMapStyle.COLOR_SHADOW, 8)
	# Inked round, its edge in boughs, like the town's trees.
	batch.add_fan(center, crown(center, r + INK_WIDTH, variant), INK)
	batch.add_fan(center, crown(center, r, variant), colors[0])
	batch.add_fan(center + Vector2(-r * 0.14, -r * 0.18), crown(center + Vector2(-r * 0.14, -r * 0.18), r * 0.74, variant + 0.37), colors[1])
	batch.add_blob(center + Vector2(-r * 0.34, -r * 0.40), Vector2(r * 0.34, r * 0.28), colors[2], 6)

# The edge of a crown, in and out by its boughs.
static func crown(center: Vector2, r: float, variant: float) -> PackedVector2Array:
	var edge: PackedVector2Array = PackedVector2Array()
	for k: int in 12:
		edge.append(center + Vector2.from_angle(TAU * k / 12.0 + variant * TAU) * r * (1.04 if k % 3 == 1 else 0.98 if k % 3 == 2 else 0.84))
	return edge

# A crown seen near to: boughs round a trunk rather than one ball, each catching its own light.
static func add_near_broadleaf(batch: RegionMapLayer.TriangleBatch, style: Dictionary, center: Vector2, r: float, variant: float) -> void:
	var colors: Array[Color] = tree_colors(style, variant)
	batch.add_blob(center + Vector2(r * 0.45, r * 0.55), Vector2(r * 1.1, r * 0.86), RegionMapStyle.COLOR_SHADOW)
	var boughs: int = 5 + int(variant * 2.99)
	var salt: int = int(variant * 1000.0)
	for pass_index: int in range(2):
		for k: int in range(boughs):
			var angle: float = TAU * k / boughs + variant * TAU
			var reach: float = r * (0.46 + 0.16 * hash01(k, salt, 3))
			var size: float = r * (0.46 + 0.16 * hash01(k, salt, 4))
			var at: Vector2 = center + Vector2.from_angle(angle) * reach
			if pass_index == 0:
				batch.add_blob(at, Vector2(size, size), colors[0], 9)
			else:
				batch.add_blob(at + Vector2(-0.16, -0.20) * size, Vector2(size, size) * 0.74, colors[1].lerp(colors[0], 0.35 * hash01(k, salt, 5)), 8)
	batch.add_blob(center + Vector2(-r * 0.10, -r * 0.12), Vector2(r * 0.52, r * 0.50), colors[1], 9)
	for k: int in range(3):
		# Uneven, or three lights in a row look like a face.
		var at: Vector2 = center + Vector2.from_angle(PI * (1.02 + 0.55 * hash01(k, salt, 6))) * r * (0.18 + 0.27 * k)
		batch.add_blob(at, Vector2(r, r * 0.8) * (0.20 - 0.045 * k), Color(colors[2], 0.42), 7)

# A few blades leaning together.
static func add_tuft(batch: RegionMapLayer.TriangleBatch, center: Vector2, r: float, variant: float, color: Color) -> void:
	for k: int in range(4):
		var lean: float = (k - 1.5) * 0.36 + (variant - 0.5) * 0.4
		var foot: Vector2 = center + Vector2((k - 1.5) * r * 0.22, 0.0)
		batch.add_polygon(PackedVector2Array([foot - Vector2(r * 0.08, 0.0), foot + Vector2(sin(lean), -cos(lean)) * r * (0.8 + 0.3 * hash01(k, int(variant * 1000.0), 8)), foot + Vector2(r * 0.08, 0.0)]), color)

static func add_conifer(batch: RegionMapLayer.TriangleBatch, style: Dictionary, center: Vector2, r: float, variant: float) -> void:
	var colors: Array[Color] = tree_colors(style, variant)
	# Standing up, as the town draws them: two skirts of boughs, lit on the west.
	var foot: Vector2 = center + Vector2(0.0, r * 0.8)
	var tall: float = r * (2.3 + 0.5 * variant)
	batch.add_polygon(PackedVector2Array([foot + Vector2(-r * 0.5, 0.0), foot + Vector2(r * 0.5, -r * 0.25), foot + Vector2(r * 1.9, r * 0.5), foot + Vector2(r * 0.3, r * 0.3)]), RegionMapStyle.COLOR_SHADOW)
	var peak: Vector2 = foot - Vector2(0.0, tall)
	batch.add_polygon(PackedVector2Array([peak - Vector2(0.0, INK_WIDTH * 1.6), foot + Vector2(r * 0.86 + INK_WIDTH, INK_WIDTH), foot + Vector2(-r * 0.86 - INK_WIDTH, INK_WIDTH)]), INK)
	for skirt: int in 2:
		var hem: Vector2 = foot - Vector2(0.0, tall * 0.36 * skirt)
		var wide: float = r * (0.86 - 0.2 * skirt)
		var top: Vector2 = peak if skirt == 1 else peak + Vector2(0.0, tall * 0.3)
		batch.add_polygon(PackedVector2Array([top, hem + Vector2(wide, 0.0), hem + Vector2(0.0, r * 0.12), hem + Vector2(-wide, 0.0)]), colors[0] if skirt == 0 else colors[1].lerp(colors[0], 0.4))
		batch.add_polygon(PackedVector2Array([top, hem + Vector2(-wide * 0.1, r * 0.08), hem + Vector2(-wide * 0.92, 0.0)]), colors[1] if skirt == 0 else colors[1].lerp(colors[2], 0.35))

static func add_scrub(batch: RegionMapLayer.TriangleBatch, style: Dictionary, center: Vector2, r: float, variant: float) -> void:
	var colors: Array[Color] = tree_colors(style, variant)
	batch.add_blob(center + Vector2(r * 0.4, r * 0.45), Vector2(r, r * 0.75), RegionMapStyle.COLOR_SHADOW)
	batch.add_blob(center, Vector2(r + INK_WIDTH, r * 0.9 + INK_WIDTH), INK, 8)
	batch.add_blob(center, Vector2(r, r * 0.9), colors[0], 8)
	batch.add_blob(center + Vector2(-r * 0.2, -r * 0.22), Vector2(r * 0.6, r * 0.55), colors[1], 8)

static func add_shrub(batch: RegionMapLayer.TriangleBatch, style: Dictionary, center: Vector2, r: float, variant: float) -> void:
	var colors: Array[Color] = tree_colors(style, variant)
	batch.add_blob(center + Vector2(r * 0.4, r * 0.4), Vector2(r, r * 0.7), faded(RegionMapStyle.COLOR_SHADOW, 0.6), 6)
	batch.add_blob(center, Vector2(r, r * 0.85), colors[1], 7)
	batch.add_blob(center + Vector2(-r * 0.25, -r * 0.25), Vector2(r * 0.45, r * 0.4), colors[2], 6)

static func add_flower(batch: RegionMapLayer.TriangleBatch, center: Vector2, r: float, variant: float) -> void:
	var color: Color = FLOWER_COLORS[int(variant * FLOWER_COLORS.size()) % FLOWER_COLORS.size()]
	batch.add_blob(center, Vector2(r, r), color, 6)

static func star(center: Vector2, outer: float, inner: float, points: int, phase: float) -> PackedVector2Array:
	var polygon: PackedVector2Array = PackedVector2Array()
	for i in range(points * 2):
		var angle: float = phase + PI * i / points
		var radius: float = outer if i % 2 == 0 else inner
		polygon.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return polygon

# A peak seen from above and a little to the south: lit western face, shaded eastern face,
# a shadow cast toward the southeast, and snow on cold summits (variant >= 1).
static func add_peak(batch: RegionMapLayer.TriangleBatch, base_center: Vector2, size: float, variant: float, rock_light: Color, rock_dark: Color) -> void:
	var snowy: bool = variant >= 1.0
	var lean: float = (fmod(variant, 1.0) - 0.25) * 3.0
	var half_width: float = 7.4 * size
	var height: float = 8.4 * size + fmod(variant, 1.0) * 3.0
	var left: Vector2 = base_center + Vector2(-half_width, 0.0)
	var right: Vector2 = base_center + Vector2(half_width, 0.0)
	var apex: Vector2 = base_center + Vector2(lean, -height)
	var foot: Vector2 = base_center + Vector2(lean * 0.3 + half_width * 0.12, 1.2)
	batch.add_polygon(PackedVector2Array([apex + Vector2(height * 0.4, height * 0.5), right + Vector2(half_width * 0.5, 1.5), foot + Vector2(1.0, 1.6)]), RegionMapStyle.COLOR_SHADOW)
	var tint: float = (fmod(variant * 7.0, 1.0) - 0.5) * 0.16
	batch.add_polygon(PackedVector2Array([left - Vector2(INK_WIDTH * 2.0, 0.0), apex - Vector2(0.0, INK_WIDTH * 2.2), right + Vector2(INK_WIDTH * 2.0, 0.0), foot + Vector2(0.0, INK_WIDTH)]), INK)
	batch.add_polygon(PackedVector2Array([left, apex, foot]), rock_light.lightened(tint) if tint > 0.0 else rock_light.darkened(-tint))
	batch.add_polygon(PackedVector2Array([apex, right, foot]), rock_dark.lightened(tint) if tint > 0.0 else rock_dark.darkened(-tint))
	if snowy:
		var cap: float = 0.42
		var notch: Vector2 = apex.lerp(foot, cap * 1.15) + Vector2(0.0, -0.6)
		batch.add_polygon(PackedVector2Array([apex.lerp(left, cap), apex, notch, apex.lerp(left, cap * 0.7).lerp(notch, 0.5)]), RegionMapStyle.COLOR_SNOW)
		batch.add_polygon(PackedVector2Array([apex, apex.lerp(right, cap), apex.lerp(right, cap * 0.65).lerp(notch, 0.5), notch]), RegionMapStyle.COLOR_SNOW_SHADE)
	# Its ridge, and the gullies down its dark side, as a pen would hatch them.
	var pen: float = 0.16 + 0.1 * size
	batch.add_polygon(PackedVector2Array([apex, foot + Vector2(pen, 0.0), foot - Vector2(pen, 0.0)]), Color(INK, 0.55))
	for gully: int in 3:
		var from: Vector2 = apex.lerp(foot, 0.34 + 0.2 * gully)
		var to: Vector2 = from.lerp(right, 0.34 + 0.16 * hash01(gully, int(variant * 1000.0), 9)) + Vector2(0.0, height * 0.1)
		batch.add_polygon(PackedVector2Array([from, to, from + Vector2(0.0, pen * 2.2)]), Color(INK, 0.45))

static func add_boulder(batch: RegionMapLayer.TriangleBatch, center: Vector2, r: float, variant: float, is_iron: bool, tint: Color = Color.TRANSPARENT) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for i in range(7):
		var angle: float = TAU * i / 7.0 + variant * 2.0
		outline.append(center + Vector2(cos(angle), sin(angle) * 0.8) * r * (0.8 + 0.35 * hash01(i, int(variant * 1000.0), 7)))
	var body: Color = RegionMapStyle.COLOR_IRON_DARK if is_iron else RegionMapStyle.COLOR_STONE
	var top: Color = RegionMapStyle.COLOR_IRON_RUST if is_iron else RegionMapStyle.COLOR_STONE_LIGHT
	if tint.a > 0.0:
		body = tint.darkened(0.25)
		top = tint.lightened(0.15)
	batch.add_blob(center + Vector2(r * 0.4, r * 0.5), Vector2(r * 1.05, r * 0.7), RegionMapStyle.COLOR_SHADOW, 8)
	batch.add_fan(center, Transform2D(0.0, Vector2.ONE * (1.0 + INK_WIDTH / r), 0.0, center - center * (1.0 + INK_WIDTH / r)) * outline, INK)
	batch.add_fan(center, outline, body)
	batch.add_blob(center + Vector2(-r * 0.25, -r * 0.25), Vector2(r * 0.5, r * 0.4), top, 6)
