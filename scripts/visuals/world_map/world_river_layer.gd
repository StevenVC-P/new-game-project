class_name WorldRiverLayer
extends WorldMapLayer

# Rivers widen toward their mouths but never thin below a hairline on screen.

# All of them are one mesh, and the shader sets their width for the zoom, so they are recorded once: drawn as lines they took
# up to a quarter of a second at every step of a zoom.

const SHADER: Shader = preload("res://shaders/atlas_rivers.gdshader")

var mesh: ArrayMesh = null

# {river index: [Vector2i(first point, last point)]}: the stretches of each river that run over land. It isn't drawn across
# the lakes on its way, nor out over the sea.
var runs: Dictionary = {}

func setup(world_data: WorldMapData) -> void:
	runs.clear()
	mesh = null
	if material == null:
		var river_material: ShaderMaterial = ShaderMaterial.new()
		river_material.shader = SHADER
		river_material.set_shader_parameter("water", WorldMapStyle.COLOR_RIVER)
		river_material.set_shader_parameter("bank", WorldMapStyle.COLOR_RIVER_EDGE)
		material = river_material
	super.setup(world_data)

# The rivers themselves have changed.
func rebuild() -> void:
	setup(data)

# Every frame of a zoom.
func set_live_zoom(new_zoom: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("zoom", new_zoom)
	(material as ShaderMaterial).set_shader_parameter("small_rivers", WorldMapStyle.small_river_visibility(new_zoom))

func set_view_zoom(new_zoom: float) -> void:
	zoom = new_zoom

func set_cull_rect(rect: Rect2) -> void:
	cull_rect = rect

func get_runs(index: int) -> Array:
	if not runs.has(index):
		var river: WorldMapData.River = data.rivers[index]
		var found: Array = []
		var from: int = -1
		for at: int in range(river.points.size()):
			var wet: bool = data.elevation_at(river.points[at]) < -0.003
			if not wet and from < 0:
				from = maxi(at - 1, 0)
			if from >= 0 and (wet or at == river.points.size() - 1):
				# A shallow spot in the middle of a lake is no stretch of river.
				if at - from > 2 or (at > from and (from == 0 or at == river.points.size() - 1)):
					found.append(Vector2i(from, at))
				from = -1
		runs[index] = found
	return runs[index]

func draw_world() -> void:
	if mesh == null:
		mesh = make_mesh()
	if mesh.get_surface_count() > 0:
		draw_mesh(mesh, null)

func make_mesh() -> ArrayMesh:
	var points: PackedVector2Array = PackedVector2Array()
	var to_bank: PackedVector2Array = PackedVector2Array()
	var marks: PackedColorArray = PackedColorArray()
	var corners: PackedInt32Array = PackedInt32Array()
	for banks: float in [1.0, 0.0]:
		for index: int in range(data.rivers.size()):
			var river: WorldMapData.River = data.rivers[index]
			var major: float = 1.0 if river.is_major else 0.0
			for run: Vector2i in get_runs(index):
				for at: int in range(run.x, run.y + 1):
					var along: Vector2 = (river.points[mini(at + 1, run.y)] - river.points[maxi(at - 1, run.x)]).normalized()
					var side: Vector2 = along.orthogonal() * (1.0 + river.widths[at])
					var first: int = points.size()
					points.append_array([river.points[at], river.points[at]])
					to_bank.append_array([side, -side])
					marks.append_array([Color(1.0, banks, major), Color(0.0, banks, major)])
					if at < run.y:
						corners.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
	var made: ArrayMesh = ArrayMesh.new()
	if corners.is_empty():
		return made
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = to_bank
	arrays[Mesh.ARRAY_COLOR] = marks
	arrays[Mesh.ARRAY_INDEX] = corners
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
