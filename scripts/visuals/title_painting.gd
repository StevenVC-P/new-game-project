class_name TitlePainting
extends Control

# The picture behind the start menu: a few families' homes on both banks of a river at dusk, their fires lit. Painted by
# code like the rest of the game's art, so that there is nothing to license. The land and sky are shaders/title_dusk.

const DUSK: Shader = preload("res://shaders/title_dusk.gdshader")
const WALL: Color = Color(0.085, 0.065, 0.060)
const ROOF: Color = Color(0.125, 0.090, 0.075)
const LIT_EDGE: Color = Color(0.72, 0.42, 0.24)
const FIRE: Color = Color(1.0, 0.72, 0.34)
const TREE: Color = Color(0.030, 0.045, 0.036)
# Where each home stands and how large: x from the middle of the picture and y down it, in picture heights.
const HOMES: Array[Array] = [
	[-0.74, 0.800, 0.052], [-0.63, 0.842, 0.064], [-0.50, 0.796, 0.046], [-0.41, 0.850, 0.058], [-0.34, 0.795, 0.038],
	[0.33, 0.792, 0.036], [0.41, 0.842, 0.055], [0.52, 0.800, 0.047], [0.62, 0.862, 0.068], [0.76, 0.806, 0.052],
]
const PUFFS: int = 9
# The smoke and the firelight are redrawn this often; the shader moves by itself.
const REDRAW: float = 0.05

var land: ColorRect = null
var clock: float = 0.0
var since: float = 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	land = ColorRect.new()
	land.set_anchors_preset(Control.PRESET_FULL_RECT)
	land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	land.show_behind_parent = true
	var painted: ShaderMaterial = ShaderMaterial.new()
	painted.shader = DUSK
	land.material = painted
	add_child(land)
	resized.connect(func() -> void: painted.set_shader_parameter("aspect", size.x / maxf(1.0, size.y)))

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	since += delta
	if since >= REDRAW:
		since = 0.0
		queue_redraw()

func _draw() -> void:
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = 1066
	draw_wood(luck, 0.775, 0.030, 46)
	for home: Array in HOMES:
		draw_home(place(float(home[0]), float(home[1])), float(home[2]) * size.y, int(absf(float(home[0])) * 1000.0))
	draw_wood(luck, 0.99, 0.120, 26)

func place(from_middle: float, down: float) -> Vector2:
	return Vector2(size.x * 0.5 + from_middle * size.y, down * size.y)

# Trees along a line, thinner toward the river in the middle.
func draw_wood(luck: RandomNumberGenerator, down: float, tall: float, count: int) -> void:
	var half: float = size.x / size.y * 0.5
	for _tree: int in count:
		var from_middle: float = luck.randf_range(-half, half)
		var foot: Vector2 = place(from_middle, down + luck.randf_range(-0.012, 0.012))
		var height: float = tall * luck.randf_range(0.65, 1.35) * size.y
		var leafy: bool = luck.randf() < 0.45
		if absf(from_middle) < 0.30:
			continue
		if leafy:
			draw_line(foot, foot - Vector2(0, height * 0.6), TREE, maxf(1.0, height * 0.06))
			for _tuft: int in 6:
				draw_circle(foot + Vector2(luck.randf_range(-0.26, 0.26), -luck.randf_range(0.45, 0.95)) * height, height * luck.randf_range(0.14, 0.24), TREE)
		else:
			for step: int in 4:
				var low: float = height * (0.12 + step * 0.20)
				var wide: float = height * (0.26 - step * 0.052)
				draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide, -low), foot + Vector2(wide, -low), foot + Vector2(0, -low - height * 0.36)]), TREE)

# A gabled home with its fire lit, seen a little from the side.
func draw_home(foot: Vector2, tall: float, id: int) -> void:
	var wide: float = tall * 0.62
	var deep: float = tall * (0.80 + 0.35 * float(id % 7) / 7.0) * (-1.0 if foot.x > size.x * 0.5 else 1.0)
	var wall: float = tall * 0.48
	var ridge: Vector2 = foot + Vector2(0, -tall)
	var glow: float = 0.86 + 0.10 * sin(clock * 2.3 + id) + 0.05 * sin(clock * 7.1 + id * 1.7)
	# The light it throws on the ground.
	for ring: int in 5:
		draw_circle(foot + Vector2(deep * 0.3, 0), tall * (0.35 + ring * 0.22), Color(FIRE, 0.035 * glow))
	var side: PackedVector2Array = PackedVector2Array([foot + Vector2(signf(deep) * wide * 0.5, 0), foot + Vector2(signf(deep) * wide * 0.5, -wall), foot + Vector2(signf(deep) * wide * 0.5 + deep, -wall), foot + Vector2(signf(deep) * wide * 0.5 + deep, 0)])
	draw_colored_polygon(side, WALL.lightened(0.03))
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide * 0.5, 0), foot + Vector2(-wide * 0.5, -wall), ridge, foot + Vector2(wide * 0.5, -wall), foot + Vector2(wide * 0.5, 0)]), WALL)
	var eave: Vector2 = foot + Vector2(signf(deep) * wide * 0.60, -wall * 0.90)
	draw_colored_polygon(PackedVector2Array([ridge, ridge + Vector2(deep * 1.04, 0), eave + Vector2(deep * 1.04, 0), eave]), ROOF)
	draw_line(ridge, ridge + Vector2(deep * 1.04, 0), Color(LIT_EDGE, 0.75), maxf(1.0, tall * 0.022), true)
	draw_line(ridge, foot + Vector2(-signf(deep) * wide * 0.60, -wall * 0.90), Color(LIT_EDGE, 0.45), maxf(1.0, tall * 0.030), true)
	draw_line(ridge, eave, Color(LIT_EDGE, 0.25), maxf(1.0, tall * 0.030), true)
	var window: Vector2 = Vector2(wide * 0.20, wall * 0.36)
	for spot: Vector2 in [foot + Vector2(0, -wall * 0.62), foot + Vector2(signf(deep) * wide * 0.5 + deep * 0.34, -wall * 0.55), foot + Vector2(signf(deep) * wide * 0.5 + deep * 0.72, -wall * 0.55)]:
		draw_circle(spot, tall * 0.13, Color(FIRE, 0.12 * glow))
		draw_rect(Rect2(spot - window * 0.5, window), Color(FIRE * glow, 1.0))
		draw_line(spot - Vector2(0, window.y * 0.5), spot + Vector2(0, window.y * 0.5), WALL, maxf(1.0, tall * 0.016))
	var chimney: Vector2 = ridge + Vector2(deep * 0.68, tall * 0.02)
	draw_rect(Rect2(chimney - Vector2(tall * 0.05, tall * 0.18), Vector2(tall * 0.10, tall * 0.20)), WALL)
	for puff: int in PUFFS:
		var age: float = fposmod(clock * 0.055 + float(puff) / PUFFS + id * 0.37, 1.0)
		var drift: Vector2 = Vector2(age * age * 1.5 + sin(age * 6.0 + id) * 0.10, -0.2 - age * 2.3) * tall
		draw_circle(chimney + drift, tall * (0.05 + age * 0.26), Color(0.62, 0.52, 0.52, 0.15 * (1.0 - age) * minf(1.0, age * 8.0)))
