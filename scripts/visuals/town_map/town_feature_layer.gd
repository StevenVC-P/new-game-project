class_name TownFeatureLayer
extends TownMapLayer

# Natural features on the town map, drawn by the hand that draws its buildings (TownNaturePainter): trees only on tree
# tiles, boulders only on rough ground and deposits, and up close shrubs on open ground and flowers on farmland, never under a building or on a trodden
# path. What the map shows as woods is woodland the town can use. Close up there is more to tell apart: kinds of tree,
# brush under the wood's edge, small stones round the boulders and tufts in the grass. None of it stands for anything.
#
# Trees and boulders are recorded in strips of a few rows, once per town map, and a strip again when woods are felled or
# spread in it or the season turns (refresh_woods). Shrubs and flowers sit on their own canvases, shown or
# hidden by level of detail in the rendering server (toggling `visible` would re-record them),
# and recorded again only when buildings cover new ground, paths wear, or woods change.

var tree_style: Dictionary = {}
# The wood's own green and two beside it, warmer and brighter, for the brush and shrubs.
var tree_styles: Array[Dictionary] = []
const OTHER_GREENS: Array[Color] = [Color(0.47, 0.52, 0.22), Color(0.34, 0.54, 0.26)]
# The land's two woods (LocalMaterials.WOODS_OF), hard and soft, each in its own colours; and its rock.
var woods: Array[String] = []
var wood_styles: Array[Dictionary] = []
var clime: int = 0
var rock: String = ""
var shrub_canvas: Canvas = null
var flower_canvas: Canvas = null
const STRIP_ROWS: int = 8
# The strips from north to south, each over the one before it, and what each was drawn from.
var strips: Array[Canvas] = []
var strip_looks: PackedInt64Array = []
var details_shown: int = -1
var season: int = 1

class Canvas:
	extends Node2D
	var painter: Callable

	func _draw() -> void:
		painter.call(self)

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	shrub_canvas = Canvas.new()
	shrub_canvas.name = "Shrubs"
	shrub_canvas.painter = paint_shrubs
	flower_canvas = Canvas.new()
	flower_canvas.name = "Flowers"
	flower_canvas.painter = paint_flowers
	# Ground details lie under the trees.
	shrub_canvas.show_behind_parent = true
	flower_canvas.show_behind_parent = true
	add_child(flower_canvas)
	add_child(shrub_canvas)

func rebuild() -> void:
	var climate: Dictionary = view.climate
	season = view.get_land_season()
	tree_style = RegionMapStyle.tree_style_for(float(climate.get("tree_temperature", 0.55)), str(climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))
	tree_styles = [tree_style]
	for green: Color in OTHER_GREENS:
		var other: Dictionary = tree_style.duplicate()
		for part: String in ["dark", "base", "light"]:
			other[part] = (tree_style[part] as Color).lerp(green.darkened(0.30) if part == "dark" else green.lightened(0.25) if part == "light" else green, 0.42)
		tree_styles.append(other)
	clime = TownFolkDress.get_clime(climate)
	rock = LocalMaterials.get_rock(view.city) if view.city != null else ""
	woods.assign(LocalMaterials.WOODS_OF[clime].slice(0, 2))
	wood_styles.assign(woods.map(func(wood: String) -> Dictionary: return TownNaturePainter.style_of(wood, tree_style)))
	var count: int = ceili(view.map_size.y / float(STRIP_ROWS))
	while strips.size() < count:
		var strip: Canvas = Canvas.new()
		strip.name = "Woods%d" % strips.size()
		strip.painter = paint_woods.bind(strips.size())
		strips.append(strip)
		add_child(strip)
	strip_looks.resize(strips.size())
	for index: int in strips.size():
		strip_looks[index] = get_strip_look(index)
		strips[index].queue_redraw()
	rebuild_details()

# Trees were felled or have spread, or the season has turned: the strips that changed, one a frame.
func refresh_woods() -> void:
	season = view.get_land_season()
	for index: int in strips.size():
		var look: int = get_strip_look(index)
		if look != strip_looks[index]:
			strip_looks[index] = look
			view.redraw_soon(strips[index].queue_redraw)

# What a strip is drawn from: its rows, and the rows beside them for the brush along a wood's edge.
func get_strip_look(index: int) -> int:
	var found: PackedByteArray = PackedByteArray([season])
	for y: int in range(maxi(0, index * STRIP_ROWS - 1), mini(view.map_size.y, (index + 1) * STRIP_ROWS + 1)):
		for tile: Dictionary in view.city.local_map[y]:
			found.append((1 if tile["has_trees"] == true else 0) + (2 if tile["occupied"] == true else 0) + (4 if tile["type"] == "rough" else 0))
	return hash(found)

# Buildings changed: only the ground details depend on where they stand.
func rebuild_details() -> void:
	shrub_canvas.queue_redraw()
	flower_canvas.queue_redraw()

func on_lod_changed() -> void:
	if shrub_canvas == null or details_shown == lod:
		return
	details_shown = lod
	RenderingServer.canvas_item_set_visible(shrub_canvas.get_canvas_item(), lod >= 1)
	RenderingServer.canvas_item_set_visible(flower_canvas.get_canvas_item(), lod >= 2)

static func hash01(x: int, y: int, salt: int) -> float:
	return LandscapePainter.hash01(x, y, salt)

func tile_at(x: int, y: int) -> Dictionary:
	return view.city.local_map[y][x]

func is_tree_tile(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= view.map_size.x or y >= view.map_size.y:
		return true
	return tile_at(x, y)["has_trees"] == true

func is_by_land(x: int, y: int) -> bool:
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var at: Vector2i = Vector2i(x, y) + offset
		if at.x >= 0 and at.y >= 0 and at.x < view.map_size.x and at.y < view.map_size.y and tile_at(at.x, at.y)["type"] != "water":
			return true
	return false

# The product lines' deposits show as scattered stones of their own colour (MineralDeposits).
const DEPOSIT_TINTS: Dictionary = {"coal": Color(0.17, 0.17, 0.19), "copper": Color(0.80, 0.42, 0.20), "tin": Color(0.55, 0.53, 0.66), "salt": Color(0.93, 0.92, 0.90), "sand": Color(0.86, 0.74, 0.46)}

# --- Trees and boulders -----------------------------------------------------------------------

func paint_woods(canvas: CanvasItem, index: int) -> void:
	if view == null or view.city == null:
		return
	var items: Array[PackedFloat32Array] = []
	var unit: float = TownMapStyle.TILE
	var radius: Vector2 = tree_style["radius"] * TownMapStyle.TREE_SCALE
	for y in range(index * STRIP_ROWS, mini(view.map_size.y, (index + 1) * STRIP_ROWS)):
		for x in range(view.map_size.x):
			var tile: Dictionary = tile_at(x, y)
			var h: Vector2i = view.hash_tile(x, y)
			var origin: Vector2 = Vector2(x, y) * unit
			if tile["has_trees"] == true:
				var neighbours: int = 0
				for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					neighbours += 1 if is_tree_tile(x + offset.x, y + offset.y) else 0
				var count: int = 1 + (1 if hash01(h.x, h.y, 1) > 0.4 else 0) + (1 if neighbours == 4 and hash01(h.x, h.y, 2) > 0.5 else 0)
				# Each stand is of one wood, as the town will fell it, with a stray of the other here and there. Slim crowns need more of
				# them to read as woods.
				var is_soft: bool = not LocalMaterials.is_hard_at(h, clime)
				if is_soft:
					count += 1
				for k in range(count):
					var position: Vector2 = origin + Vector2(0.1 + hash01(h.x, h.y, 10 + k) * 0.8, 0.05 + hash01(h.x, h.y, 20 + k) * 0.9) * unit
					var kind: float = 1.0 if is_soft != (hash01(h.x, h.y, 30 + k) < 0.08) else 0.0
					# Dry country's trees stand apart, in thorn.
					if tree_style["kind"] == "scrub" and k > 0 and hash01(h.x, h.y, 33 + k) < 0.6:
						kind = 2.0
					items.append(PackedFloat32Array([kind, position.x, position.y, lerpf(radius.x, radius.y, hash01(h.x, h.y, 40 + k)), hash01(h.x, h.y, 50 + k)]))
				# Brush where the light gets in under the wood's edge.
				if neighbours < 4 and hash01(h.x, h.y, 3) > 0.35:
					var under: Vector2 = origin + Vector2(0.1 + hash01(h.x, h.y, 4) * 0.8, 0.1 + hash01(h.x, h.y, 5) * 0.8) * unit
					items.append(PackedFloat32Array([-1.0, under.x, under.y, 1.5 + hash01(h.x, h.y, 6) * 1.1, 0.5 + hash01(h.x, h.y, 7) * 0.5]))
			elif DEPOSIT_TINTS.has(tile.get("resource", "none")) and not tile["occupied"]:
				for k in range(3):
					var position: Vector2 = origin + Vector2(0.2 + hash01(h.x, h.y, 61 + k) * 0.6, 0.25 + hash01(h.x, h.y, 71 + k) * 0.55) * unit
					items.append(PackedFloat32Array([5.0 + DEPOSIT_TINTS.keys().find(tile["resource"]), position.x, position.y, 1.0 + hash01(h.x, h.y, 81 + k) * 1.2, hash01(h.x, h.y, 91 + k)]))
			elif tile["type"] == "water":
				# Reeds in the shallows of rivers and lakes, in beds and not all along.
				if tile.get("water_kind", "") != "sea" and hash01(h.x / 5, h.y / 5, 8) > 0.45 and hash01(h.x, h.y, 9) > 0.4 and is_by_land(x, y):
					for k in range(2):
						items.append(PackedFloat32Array([-2.0, origin.x + (0.15 + hash01(h.x, h.y, 14 + k) * 0.7) * unit, origin.y + (0.3 + hash01(h.x, h.y, 16 + k) * 0.6) * unit, 2.6 + hash01(h.x, h.y, 18 + k) * 1.2, hash01(h.x, h.y, 24 + k)]))
			elif tile["type"] == "rough":
				var resource: String = tile.get("resource", "none")
				var kind: float = 4.0 if resource == "iron" else 3.0
				# The ground's own ledges show the rock; broken blocks lie on it here and there, in falls of a few.
				var boulders: int = TownNaturePainter.blocks_at(h)
				for k in range(boulders):
					var position: Vector2 = origin + Vector2(0.2 + hash01(h.x, h.y, 61 + k) * 0.6, 0.25 + hash01(h.x, h.y, 71 + k) * 0.55) * unit
					var size: float = (1.6 if resource != "none" else 1.3) + hash01(h.x, h.y, 81 + k) * 1.6
					items.append(PackedFloat32Array([kind, position.x, position.y, size, hash01(h.x, h.y, 91 + k)]))
				for k in range(3 if boulders > 0 else (1 if hash01(h.x, h.y, 62) > 0.7 else 0)):
					var position: Vector2 = origin + Vector2(0.08 + hash01(h.x, h.y, 160 + k) * 0.84, 0.08 + hash01(h.x, h.y, 170 + k) * 0.84) * unit
					items.append(PackedFloat32Array([kind, position.x, position.y, 0.35 + hash01(h.x, h.y, 180 + k) * 0.55, hash01(h.x, h.y, 190 + k)]))
	# Nearer (more southern) things draw over farther ones.
	items.sort_custom(func(a: PackedFloat32Array, b: PackedFloat32Array) -> bool: return a[2] < b[2])
	var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
	for item: PackedFloat32Array in items:
		var position: Vector2 = Vector2(item[1], item[2])
		match int(item[0]):
			-2:
				TownNaturePainter.add_reeds(batch, position, item[3], item[4], season)
			-1:
				TownNaturePainter.add_shrub(batch, tree_styles[2], position, item[3], item[4], season)
			0, 1:
				TownNaturePainter.add_tree(batch, woods[int(item[0])], wood_styles[int(item[0])], position, item[3], item[4], season)
			2:
				TownNaturePainter.add_scrub(batch, tree_style, position, item[3], item[4], season)
			3, 4:
				TownNaturePainter.add_boulder(batch, position, item[3], item[4], int(item[0]) == 4, Color.TRANSPARENT if int(item[0]) == 4 else BuildingLook.STONES.get(rock, TownNaturePainter.STONE))
			_:
				TownNaturePainter.add_boulder(batch, position, item[3], item[4], false, DEPOSIT_TINTS.values()[int(item[0]) - 5])
	batch.flush(canvas)

# --- Ground details -------------------------------------------------------------------------

func is_open_ground(tile: Dictionary, at: Vector2i) -> bool:
	return tile["type"] == "ground" and not tile["has_trees"] and not tile.get("has_road", false) and not tile["occupied"] and view.city.logistics.get_tile_path_level(at) == TownLogistics.PATH_NONE

func paint_shrubs(canvas: CanvasItem) -> void:
	if view == null or view.city == null:
		return
	var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
	for y in range(view.map_size.y):
		for x in range(view.map_size.x):
			var tile: Dictionary = tile_at(x, y)
			if not is_open_ground(tile, Vector2i(x, y)):
				continue
			var h: Vector2i = view.hash_tile(x, y)
			for k in range(2):
				if hash01(h.x, h.y, 200 + k) < 0.30:
					var tuft: Vector2 = (Vector2(x, y) + Vector2(hash01(h.x, h.y, 210 + k), hash01(h.x, h.y, 220 + k))) * TownMapStyle.TILE
					LandscapePainter.add_tuft(batch, tuft, 1.5 + hash01(h.x, h.y, 230 + k) * 0.9, hash01(h.x, h.y, 240 + k), Color(0.27, 0.40, 0.16, 0.55) if k == 0 else Color(0.80, 0.80, 0.48, 0.50))
			if hash01(h.x, h.y, 100) > (0.05 if tile["is_fertile"] else 0.11):
				continue
			var position: Vector2 = (Vector2(x, y) + Vector2(0.15 + hash01(h.x, h.y, 101) * 0.7, 0.15 + hash01(h.x, h.y, 102) * 0.7)) * TownMapStyle.TILE
			TownNaturePainter.add_shrub(batch, tree_styles[int(hash01(h.x, h.y, 105) * 2.99)], position, 1.5 + hash01(h.x, h.y, 103) * 2.1, 0.55 + hash01(h.x, h.y, 104) * 0.45, season)
	batch.flush(canvas)

func paint_flowers(canvas: CanvasItem) -> void:
	if view == null or view.city == null or season >= TownNaturePainter.AUTUMN:
		return
	var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
	for y in range(view.map_size.y):
		for x in range(view.map_size.x):
			var tile: Dictionary = tile_at(x, y)
			if not is_open_ground(tile, Vector2i(x, y)) or not tile["is_fertile"]:
				continue
			var h: Vector2i = view.hash_tile(x, y)
			for k in range(3):
				if hash01(h.x, h.y, 110 + k) > 0.14:
					continue
				var position: Vector2 = (Vector2(x, y) + Vector2(hash01(h.x, h.y, 120 + k), hash01(h.x, h.y, 130 + k))) * TownMapStyle.TILE
				LandscapePainter.add_flower(batch, position, 0.55, hash01(h.x, h.y, 140 + k))
	batch.flush(canvas)
