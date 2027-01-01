class_name AtlasPlan
extends RefCounted

# What the atlas works out about a planet once, before drawing it: how far every spot of water is from land, the line each
# kingdom's name is written along, and where every engraved mountain and tree stands. Only drawing reads it, never play, so
# it is worked out on a worker while the map is already up (WorldMapView), and a map without it is only plainer.

const RELIEF_PEAK: float = 0.38
const RELIEF_HILL: float = 0.13
const WOODS: float = 0.44

# The zooms the symbols are drawn for; each set serves until the next takes over at twice the scale.
const BAND_ZOOMS: Array[float] = [0.16, 0.32, 0.64]
# Rows of assets/ui/atlas_stamps.png (scripts/dev/make_atlas_stamps.py).
enum Row { PEAK, HIGH, HILL, BROADLEAF, PINE, WARM, DUNE, GRASS }
const FLOATS_PER_STAMP: int = 16

var data: WorldMapData
var coast: Image = null
var name_lines: Dictionary = {}
# One MultiMesh buffer per band.
var stamps: Array[PackedFloat32Array] = []

static func make(world: WorldMapData) -> AtlasPlan:
	var plan: AtlasPlan = AtlasPlan.new()
	plan.data = world
	plan.coast = measure_coast(world)
	plan.name_lines = find_name_lines(world)
	for band: int in range(BAND_ZOOMS.size()):
		plan.stamps.append(plan.place_stamps(BAND_ZOOMS[band], band))
	return plan

# --- Distance from the coast ------------------------------------------------------

# R: distance to the coast in political cells, land above 0 and water below. G: 1 on a lake.
static func measure_coast(world: WorldMapData) -> Image:
	var w: int = world.political_size.x
	var h: int = world.political_size.y
	var small: Image = world.terrain_image.duplicate()
	small.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var fields: PackedFloat32Array = small.get_data().to_float32_array()
	var count: int = w * h
	var level: PackedFloat32Array = PackedFloat32Array()
	level.resize(count)
	for i: int in range(count):
		level[i] = fields[i * 4]
	var away: PackedFloat32Array = PackedFloat32Array()
	away.resize(count)
	away.fill(9999.0)
	for y: int in range(h):
		for x: int in range(w):
			var i: int = y * w + x
			var here: float = level[i]
			for n: int in [y * w + (x + 1) % w, y * w + (x + w - 1) % w, mini(y + 1, h - 1) * w + x, maxi(y - 1, 0) * w + x]:
				if (level[n] > 0.0) != (here > 0.0):
					away[i] = minf(away[i], absf(here) / maxf(absf(here - level[n]), 0.000001))
	# Down and up again, twice, so that distances also reach round the planet.
	for _pass: int in range(2):
		for y: int in range(h):
			for x: int in range(w):
				var i: int = y * w + x
				var left: int = y * w + (x + w - 1) % w
				var best: float = minf(away[i], away[left] + 1.0)
				if y > 0:
					best = minf(best, minf(away[i - w] + 1.0, minf(away[left - w], away[(y - 1) * w + (x + 1) % w]) + 1.4142))
				away[i] = best
		for y: int in range(h - 1, -1, -1):
			for x: int in range(w - 1, -1, -1):
				var i: int = y * w + x
				var right: int = y * w + (x + 1) % w
				var best: float = minf(away[i], away[right] + 1.0)
				if y < h - 1:
					best = minf(best, minf(away[i + w] + 1.0, minf(away[right + w], away[(y + 1) * w + (x + w - 1) % w]) + 1.4142))
				away[i] = best
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count * 2)
	for i: int in range(count):
		out[i * 2] = away[i] if level[i] > 0.0 else -away[i]
	for lake: WorldMapData.Lake in world.lakes:
		for cell: int in lake.cells:
			out[cell * 2 + 1] = 1.0
	var image: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGF, out.to_byte_array())
	image.convert(Image.FORMAT_RGH)
	return image

# --- The line a kingdom's name is written along --------------------------------------

# {kingdom id: {"path": PackedVector2Array (unwrapped), "thick": how deep the land is across it}}. The name follows the lie
# of the kingdom's largest piece of land, gently curved, as on a drawn map.
static func find_name_lines(world: WorldMapData) -> Dictionary:
	var w: int = world.political_size.x
	var h: int = world.political_size.y
	var owner: PackedInt32Array = PackedInt32Array()
	owner.resize(w * h)
	for i: int in range(w * h):
		owner[i] = world.regions[world.region_grid[i]].owner_kingdom_id if world.region_grid[i] >= 0 else -1
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(w * h)
	var largest: Dictionary = {}
	for start: int in range(w * h):
		if owner[start] < 0 or seen[start] == 1:
			continue
		# Cells as (x, y), x running on past the seam.
		var piece: PackedVector2Array = PackedVector2Array([Vector2(start % w, start / w)])
		seen[start] = 1
		var head: int = 0
		while head < piece.size():
			var at: Vector2 = piece[head]
			head += 1
			for by: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var to: Vector2 = at + by
				if to.y < 0 or to.y >= h:
					continue
				var n: int = int(to.y) * w + posmod(int(to.x), w)
				if seen[n] == 0 and owner[n] == owner[start]:
					seen[n] = 1
					piece.append(to)
		if not largest.has(owner[start]) or piece.size() > (largest[owner[start]] as PackedVector2Array).size():
			largest[owner[start]] = piece
	var lines: Dictionary = {}
	for kingdom: int in largest:
		lines[kingdom] = fit_line(largest[kingdom], world.world_size.x / w)
	return lines

static func fit_line(cells: PackedVector2Array, cell_size: float) -> Dictionary:
	var middle: Vector2 = Vector2.ZERO
	for cell: Vector2 in cells:
		middle += cell
	middle /= cells.size()
	var xx: float = 0.0
	var yy: float = 0.0
	var xy: float = 0.0
	for cell: Vector2 in cells:
		var d: Vector2 = cell - middle
		xx += d.x * d.x
		yy += d.y * d.y
		xy += d.x * d.y
	# The long way through it, but never so steep that the name is hard to read.
	var angle: float = clampf(0.5 * atan2(2.0 * xy, xx - yy), -0.52, 0.52)
	if absf(0.5 * atan2(2.0 * xy, xx - yy)) > 1.0:
		angle = 0.0
	var along: Vector2 = Vector2.from_angle(angle)
	var across: Vector2 = Vector2(-along.y, along.x)
	var ss: PackedFloat32Array = PackedFloat32Array()
	for cell: Vector2 in cells:
		ss.append((cell - middle).dot(along))
	var sorted: PackedFloat32Array = ss.duplicate()
	sorted.sort()
	var from: float = sorted[int(sorted.size() * 0.03)]
	var to: float = sorted[int(sorted.size() * 0.97)]
	# How far the land's middle lies to either side at each step along: a parabola through those.
	const BINS: int = 11
	var sums: PackedFloat32Array = PackedFloat32Array()
	sums.resize(BINS)
	var counts: PackedFloat32Array = sums.duplicate()
	for index: int in range(cells.size()):
		var bin: int = clampi(int((ss[index] - from) / maxf(to - from, 0.001) * BINS), 0, BINS - 1)
		sums[bin] += (cells[index] - middle).dot(across)
		counts[bin] += 1.0
	var m: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	var b: Array = [0.0, 0.0, 0.0]
	for bin: int in range(BINS):
		if counts[bin] <= 0.0:
			continue
		var s: float = (bin + 0.5) / BINS * 2.0 - 1.0
		var value: float = sums[bin] / counts[bin]
		var power: float = counts[bin]
		for k: int in range(5):
			m[k] += power
			if k < 3:
				b[k] += power * value
			power *= s
	var solved: Basis = Basis(Vector3(m[0], m[1], m[2]), Vector3(m[1], m[2], m[3]), Vector3(m[2], m[3], m[4]))
	var fit: Vector3 = Vector3.ZERO
	if absf(solved.determinant()) > 0.0001:
		fit = solved.inverse() * Vector3(b[0], b[1], b[2])
	var half: float = (to - from) * 0.5
	fit.y = clampf(fit.y, -half * 0.5, half * 0.5)
	fit.z = clampf(fit.z, -half * 0.45, half * 0.45)
	var path: PackedVector2Array = PackedVector2Array()
	for step: int in range(25):
		var s: float = step / 12.0 - 1.0
		var point: Vector2 = middle + along * (from + half * (s + 1.0)) + across * (fit.x + fit.y * s + fit.z * s * s)
		path.append((point + Vector2(0.5, 0.5)) * cell_size)
	var land: Dictionary = {}
	for cell: Vector2 in cells:
		land[Vector2i(cell)] = true
	var inside: int = 0
	for point: Vector2 in path:
		if land.has(Vector2i((point / cell_size).floor())):
			inside += 1
	if inside < 17:
		var chord: PackedVector2Array = find_longest_chord(cells, land)
		if chord.size() == 2:
			path = PackedVector2Array()
			for step: int in range(25):
				path.append((chord[0].lerp(chord[1], step / 24.0) + Vector2(0.5, 0.5)) * cell_size)
			return {"path": path, "thick": minf(cells.size() / maxf(chord[0].distance_to(chord[1]), 1.0), 10.0) * cell_size}
	return {"path": path, "thick": cells.size() / maxf(to - from, 1.0) * cell_size}

# A land bent round a bay or another's country has its middle outside it. Its name then goes along the longest straight way
# through it, of those not too steep to read.
static func find_longest_chord(cells: PackedVector2Array, land: Dictionary) -> PackedVector2Array:
	var best: PackedVector2Array = PackedVector2Array()
	var longest: float = 0.0
	for index: int in range(0, cells.size(), maxi(1, cells.size() / 160)):
		for lean: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
			var way: Vector2 = Vector2.from_angle(lean)
			var ends: PackedVector2Array = PackedVector2Array()
			for along: float in [-1.0, 1.0]:
				var at: Vector2 = cells[index]
				while land.has(Vector2i((at + way * along).round())):
					at += way * along
				ends.append(at)
			var long: float = ends[0].distance_to(ends[1]) * (1.0 - absf(lean) * 0.2)
			if long > longest:
				longest = long
				best = ends
	return best

# --- Where the symbols stand -----------------------------------------------------------

static func hash_of(x: int, y: int, salt: int) -> float:
	return float(posmod(hash(Vector3i(x, y, salt)), 9973)) / 9973.0

# Every symbol for one band, north to south, as a MultiMesh buffer. Symbols stand only where the world's own relief, forest and
# drought are: the map never shows a range that isn't there. The highest peaks take their places first, then the lower
# ones round them, then hills, woods and the rest where there is still room.
func place_stamps(at_zoom: float, band: int) -> PackedFloat32Array:
	var fields: PackedFloat32Array = data.terrain_image.get_data().to_float32_array()
	var tw: int = data.terrain_size.x
	var th: int = data.terrain_size.y
	var px: float = 1.0 / at_zoom
	var step: float = 9.0 * px
	var columns: int = int(data.world_size.x / step)
	step = data.world_size.x / columns
	var rows: int = int(data.world_size.y / step)
	var taken: Dictionary = {}
	var bucket: float = 26.0 * px
	var busy: PackedByteArray = mark_busy(step * 0.5, at_zoom)
	var busy_columns: int = columns * 2
	# [rank, x, y, size, row, column, tint]
	var peaks: Array = []
	var hills: Array = []
	var woods: Array = []
	var rest: Array = []
	for row: int in range(rows):
		for column: int in range(columns):
			var x: float = (column + 0.5 + (hash_of(column, row, band * 8 + 1) - 0.5) * 0.85) * step
			var y: float = (row + 0.5 + (hash_of(column, row, band * 8 + 2) - 0.5) * 0.85) * step
			var at: int = (mini(int(y / data.world_size.y * th), th - 1) * tw + int(x / data.world_size.x * tw) % tw) * 4
			var e: float = fields[at]
			if e < 0.005 or busy[int(y / step * 2.0) * busy_columns + int(x / step * 2.0) % busy_columns] == 1:
				continue
			var m: float = fields[at + 1]
			var f: float = fields[at + 2]
			var r: float = fields[at + 3]
			var t: float = WorldFieldBuilder.temperature(data.latitude_at(y), e)
			# Close by the water only what is small enough to stand on the land there.
			var beside: float = 7.0 * px / data.world_size.x * tw
			var row_at: int = mini(int(y / data.world_size.y * th), th - 1) * tw
			var by_water: bool = fields[(row_at + posmod(int(x / data.world_size.x * tw + beside), tw)) * 4] < 0.0 or fields[(row_at + posmod(int(x / data.world_size.x * tw - beside), tw)) * 4] < 0.0
			var pick: float = hash_of(column, row, band * 8 + 3)
			var which: float = hash_of(column, row, band * 8 + 4)
			var arid: bool = m < 0.23 and t > 0.45
			if by_water and f <= WOODS and r <= RELIEF_PEAK:
				continue
			if r > RELIEF_PEAK:
				var size: float = lerpf(17.0, 37.0, smoothstep(RELIEF_PEAK, 1.0, r)) * lerpf(0.84, 1.14, pick) * (0.6 if by_water else 1.0)
				var snowy: bool = t < 0.34 or (r > 0.86 and e > 0.55 and t < 0.6)
				var tint: Color = Color(0.95, 0.84, 0.68) if arid else Color(0.95, 0.96, 0.98) if t < 0.3 else Color(0.95, 0.91, 0.82)
				var mesa: bool = arid and r < 0.62
				peaks.append([-r - pick * 0.12, x, y, size * (0.85 if mesa else 1.0), Row.HIGH if snowy or mesa else Row.PEAK, (4 if mesa else 0) + int(which * 4.0) if snowy or mesa else int(which * 8.0), tint])
			elif r > RELIEF_HILL:
				if pick < 0.75:
					hills.append([0.0, x, y, lerpf(17.0, 25.0, which), Row.HILL, int(pick / 0.75 * 8.0), Color(0.93, 0.80, 0.58) if arid else Color(0.86, 0.87, 0.80) if t < 0.32 else Color(0.84, 0.85, 0.62)])
			elif f > WOODS:
				# Whole stands inside a wood, single trees at its edge.
				var edge: bool = by_water or f < WOODS + 0.07
				# Glades: woods are never one even carpet.
				if hash_of(column / 3, row / 3, band * 8 + 6) < 0.16 or pick < 0.10:
					continue
				var tree: int = Row.BROADLEAF
				var kind: int = 6 + int(which * 2.0) if edge else int(which * 6.0)
				var tint: Color = Color(0.66, 0.77, 0.49)
				if t < 0.44 or e > 0.34:
					tree = Row.PINE
					tint = Color(0.55, 0.69, 0.54)
				elif t > 0.74 and m > 0.5:
					tree = Row.WARM
					kind = int(which * 2.0) if edge else 2 + int(which * 2.0)
					tint = Color(0.52, 0.72, 0.43)
				elif t > 0.70 and m < 0.46:
					tree = Row.WARM
					kind = 4 + int(which * 4.0)
					tint = Color(0.80, 0.80, 0.50)
				tint = tint.lerp(Color(0.78, 0.76, 0.44), (hash_of(column / 6, row / 6, band * 8 + 5) - 0.3) * 0.45)
				woods.append([0.0, x, y, (15.0 if edge else 19.0) * lerpf(0.9, 1.15, pick), tree, kind, tint])
			elif arid:
				if pick < 0.30:
					rest.append([0.0, x, y, lerpf(20.0, 30.0, which), Row.DUNE, int(which * 4.0), Color(0.97, 0.86, 0.62)])
			elif m > 0.66 and e < 0.05 and t > 0.3:
				if pick < 0.34:
					rest.append([0.0, x, y, lerpf(16.0, 21.0, which), Row.DUNE, 4 + int(which * 4.0), Color.WHITE])
			elif t < 0.27:
				if pick < 0.16:
					rest.append([0.0, x, y, 17.0, Row.GRASS, 4 + int(which * 4.0), Color(0.93, 0.94, 0.94)])
			elif t > 0.66 and m < 0.42:
				if pick < 0.07:
					rest.append([0.0, x, y, 17.0, Row.WARM, 4 + int(which * 4.0), Color(0.82, 0.81, 0.52)])
				elif pick < 0.22:
					rest.append([0.0, x, y, 17.0, Row.GRASS, int(which * 4.0), Color.WHITE])
			elif pick < 0.10:
				rest.append([0.0, x, y, 17.0, Row.GRASS, int(which * 4.0), Color.WHITE])
			elif pick < 0.14 and m > 0.4:
				rest.append([0.0, x, y, 14.0, Row.BROADLEAF, 6 + int(which * 2.0), Color(0.70, 0.79, 0.50)])
	peaks.sort()
	var kept: Array = []
	# How near another may stand, as shares of a symbol's size: ranges overlap like roof tiles, dunes keep their distance.
	for group: Array in [[peaks, 0.62, 0.34], [hills, 0.74, 0.42], [woods, 0.60, 0.34], [rest, 1.1, 0.9]]:
		for stamp: Array in group[0]:
			if find_room(taken, bucket, Vector2(stamp[1], stamp[2]), Vector2(group[1], group[2]) * float(stamp[3]) * px):
				kept.append(stamp)
	var order: PackedVector2Array = PackedVector2Array()
	for index: int in range(kept.size()):
		order.append(Vector2(kept[index][2], index))
	order.sort()
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(kept.size() * FLOATS_PER_STAMP)
	var to: int = 0
	for entry: Vector2 in order:
		var stamp: Array = kept[int(entry.y)]
		var size: float = float(stamp[3]) * px
		var tint: Color = stamp[6]
		buffer[to] = size
		buffer[to + 3] = stamp[1]
		buffer[to + 5] = size
		buffer[to + 7] = stamp[2]
		buffer[to + 8] = tint.r
		buffer[to + 9] = tint.g
		buffer[to + 10] = tint.b
		buffer[to + 11] = 1.0
		buffer[to + 12] = stamp[5]
		buffer[to + 13] = stamp[4]
		to += FLOATS_PER_STAMP
	return buffer

# Takes the place if nothing stands too near it. The larger claim counts.
func find_room(taken: Dictionary, bucket: float, at: Vector2, claim: Vector2) -> bool:
	var home: Vector2i = Vector2i((at / bucket).floor())
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			for other: Vector4 in taken.get(home + Vector2i(x, y), []):
				var reach: Vector2 = (claim + Vector2(other.z, other.w)) * 0.5
				var apart: Vector2 = (at - Vector2(other.x, other.y)) / reach
				if apart.length_squared() < 1.0:
					return false
	if not taken.has(home):
		taken[home] = []
	taken[home].append(Vector4(at.x, at.y, claim.x, claim.y))
	return true

# Ground kept clear of symbols: under the towns shown at this scale and along the larger rivers.
func mark_busy(cell: float, at_zoom: float) -> PackedByteArray:
	var w: int = roundi(data.world_size.x / cell)
	var h: int = int(data.world_size.y / cell) + 3
	var busy: PackedByteArray = PackedByteArray()
	busy.resize(w * h)
	for settlement: WorldMapData.Settlement in data.settlements:
		if WorldMapStyle.settlement_visibility(settlement, at_zoom * 1.5) > 0.3:
			var reach: float = WorldMapStyle.settlement_icon_radius(settlement, at_zoom) * 1.1 / at_zoom
			mark_round(busy, w, h, settlement.position / cell, Vector2(reach, reach * 0.8) / cell)
	# The fire mountains are drawn by themselves (WorldArtLayer.draw_fire).
	for fire: Dictionary in data.fires:
		var width: float = WorldArtLayer.get_fire_width(fire, at_zoom * 1.4)
		mark_round(busy, w, h, (Vector2(fire["at"]) + Vector2(0.0, -width * 0.12)) / cell, Vector2(width * 0.5, width * 0.36) / cell)
	for river: WorldMapData.River in data.rivers:
		if not river.is_major and at_zoom < 0.3:
			continue
		for index: int in range(0, river.points.size(), 2):
			mark_round(busy, w, h, river.points[index] / cell, Vector2.ONE * (3.0 / at_zoom + river.widths[index]) / cell)
	return busy

static func mark_round(busy: PackedByteArray, w: int, h: int, at: Vector2, reach: Vector2) -> void:
	for y: int in range(maxi(0, int(at.y - reach.y)), mini(h - 1, int(at.y + reach.y)) + 1):
		for x: int in range(int(floor(at.x - reach.x)), int(at.x + reach.x) + 1):
			busy[y * w + posmod(x, w)] = 1
