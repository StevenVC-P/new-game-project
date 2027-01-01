class_name WorldLabelLayer
extends WorldMapLayer

# The atlas's lettering, at a constant size on the screen. Each kind of name has a hand of its own: crowns in spaced capitals
# bent to the lie of their land, water in a pale italic, ranges and rivers written along themselves, towns upright beside
# their symbols.
#
# Names are placed once for the whole planet at each of a ladder of zooms (STEP apart), the most important first, and a name
# that would touch a symbol or an earlier name is left out. So nothing shifts, appears or vanishes while the map is
# dragged; only a change of zoom changes what is written. A long range or river is named again farther along.

const STEP: float = 1.12
const PADDING: float = 2.0
const OUTLINE_PX: int = 4
# A wide, faint wash behind the letters, so that they read over mountains and woods.
const HALO_PX: int = 11
const OUTLINE_LIGHT: Color = Color(0.96, 0.92, 0.80, 0.86)
const OUTLINE_WATER: Color = Color(0.09, 0.13, 0.23, 0.55)
const INK_KINGDOM: Color = Color(0.13, 0.08, 0.06)
const INK_RIVER: Color = Color(0.13, 0.27, 0.42)
const INK_RANGE: Color = Color(0.36, 0.20, 0.12)
const INK_WOODS: Color = Color(0.17, 0.28, 0.14)
const INK_DESERT: Color = Color(0.48, 0.30, 0.12)
const COLOR_OWN_TOWN: Color = Color(0.40, 0.26, 0.04)
const BUCKET: float = 64.0
# How far apart, in pixels, a long feature is named again.
const REPEAT: float = 640.0
# How long a frame may go on placing names, in microseconds: while the zoom on the screen waits for its own, and while the
# rest of the ladder is made ready behind it.
const HURRIED_USEC: int = 7000
const IDLE_USEC: int = 2000
# Names placed for another zoom stand in until the right ones are ready, if they are no more rungs away than this.
const MOST_RUNGS_AWAY: int = 3

class PlacedLabel:
	var font: Font
	var size: int
	var color: Color
	var outline: Color
	# Letter by letter, in world units: where each stands (the middle of its foot line) and how it leans.
	var letters: PackedStringArray = PackedStringArray()
	var places: PackedVector2Array = PackedVector2Array()
	var angles: PackedFloat32Array = PackedFloat32Array()
	# Or the whole at once: a level name without spacing. `places` then holds its left end.
	var is_whole: bool = false
	var bounds: Rect2 = Rect2()
	# What fades it as the zoom moves: see get_alpha.
	var kind: String = ""
	var region_id: int = -1
	var arms: Array = []
	var arms_at: Vector2 = Vector2.ZERO
	var arms_size: float = 0.0
	# A small sign before a landmark's name.
	var mark: String = ""

var selected_region_id: int = -1
# The player's towns, whose names come first; null on a map without them.
var realm: WorldRealmLayer = null
var plan: AtlasPlan = null

# {rung of the zoom ladder: Array[PlacedLabel]}
var ladder: Dictionary = {}
# The ladder before the last change to the map, shown until the new one is ready.
var last_ladder: Dictionary = {}
var shown: Array[PlacedLabel] = []
# Placing a rung stops when its share of the frame is up and goes on when `woken` is given: see work_for.
signal woken
var rung_in_hand: int = NOTHING
var is_outdated: bool = false
var stop_at: int = 0
var lowest_zoom: float = 1.0
const NOTHING: int = -100000
var placed: Array[PlacedLabel] = []
# While a rung is being placed: its zoom, the room taken so far, by square of the planet's sheet at that zoom.
var at_zoom: float = 1.0
var whole_sheet: bool = false
var occupied: Array[Rect2] = []
var squares: Dictionary = {}
var icon_rects: Dictionary = {}

func setup(world_data: WorldMapData) -> void:
	super.setup(world_data)
	forget()

func set_plan(new_plan: AtlasPlan) -> void:
	plan = new_plan
	forget()

# What the names say or make room for has changed.
func forget() -> void:
	if not ladder.is_empty():
		last_ladder = ladder
	ladder = {}
	is_outdated = rung_in_hand != NOTHING
	queue_redraw()

# The suggested places' pins, which every name makes room for.
var pins: PackedInt32Array = PackedInt32Array()

func set_pins(regions: PackedInt32Array) -> void:
	if regions != pins:
		pins = regions
		forget()

func set_selected_region(region_id: int) -> void:
	if region_id != selected_region_id:
		selected_region_id = region_id
		queue_redraw()

static func get_rung(zoom_now: float) -> int:
	return int(floor(log(maxf(zoom_now, 0.001)) / log(STEP) + 0.0001))

func before_draw() -> void:
	shown = get_nearest(get_rung(zoom))

func get_nearest(rung: int) -> Array[PlacedLabel]:
	for rungs: Dictionary in [ladder, last_ladder]:
		for away: int in range(MOST_RUNGS_AWAY + 1):
			for near: int in [rung - away, rung + away]:
				if rungs.has(near):
					return rungs[near]
	return []

func _process(_delta: float) -> void:
	if data != null:
		work_for(IDLE_USEC if ladder.has(get_rung(zoom)) else HURRIED_USEC)

# Places names for about this long: the rung on the screen first, then those nearest to it.
func work_for(usec: int) -> void:
	stop_at = Time.get_ticks_usec() + usec
	if rung_in_hand != NOTHING:
		woken.emit()
	while rung_in_hand == NOTHING and Time.get_ticks_usec() < stop_at:
		var rung: int = get_next_rung()
		if rung == NOTHING:
			return
		place_rung(rung)

# The names for the zoom on the screen, now, however long they take (pictures and tests).
func place_now() -> void:
	while not ladder.has(get_rung(zoom)):
		work_for(1 << 40)
	queue_redraw()

func get_next_rung() -> int:
	var here: int = get_rung(zoom)
	var lowest: int = mini(here, get_rung(lowest_zoom))
	var highest: int = maxi(here, get_rung(WorldMapStyle.MAX_ZOOM))
	for away: int in range(highest - lowest + 1):
		for near: int in [here - away, here + away]:
			if near >= lowest and near <= highest and not ladder.has(near):
				return near
	return NOTHING

func place_rung(rung: int) -> void:
	rung_in_hand = rung
	await place_all(pow(STEP, rung))
	rung_in_hand = NOTHING
	if is_outdated:
		is_outdated = false
		return
	ladder[rung] = placed
	if absi(rung - get_rung(zoom)) <= MOST_RUNGS_AWAY:
		queue_redraw()

func place_all(rung_zoom: float) -> void:
	at_zoom = rung_zoom
	placed = []
	occupied.clear()
	squares.clear()
	icon_rects.clear()
	for region_id: int in pins:
		take(WorldMarkerLayer.get_rect(data.get_region(region_id).centroid * at_zoom))
	# With the whole sheet in view, no name runs over its edges (WorldPlateLayer).
	whole_sheet = data.generation >= WorldMaker.ATLAS and data.world_size.x * at_zoom < 1900.0
	if whole_sheet:
		take(Rect2(-4.0, 0.0, 8.0, data.world_size.y * at_zoom))
	place_realm_labels()
	reserve_settlement_icons()
	await place_kingdom_labels()
	await place_settlement_labels(WorldMapData.TIER_CITY)
	await place_geo_labels([WorldMapData.LABEL_OCEAN, WorldMapData.LABEL_CONTINENT])
	await place_geo_labels([WorldMapData.LABEL_LANDFORM, WorldMapData.LABEL_SEA])
	await place_settlement_labels(WorldMapData.TIER_TOWN)
	await place_geo_labels([WorldMapData.LABEL_LAKE, WorldMapData.LABEL_DESERT, WorldMapData.LABEL_FOREST, WorldMapData.LABEL_ISLAND])
	await place_river_labels()
	await place_landmark_labels()
	await place_region_labels()
	await place_settlement_labels(WorldMapData.TIER_VILLAGE)

# --- Room -------------------------------------------------------------------------

# Rects are in pixels of the whole planet's sheet at the rung's zoom. One near the seam counts on both sides of it.
func take(rect: Rect2) -> int:
	var index: int = occupied.size()
	occupied.append(rect)
	var wide: float = data.world_size.x * at_zoom
	for shift: float in [0.0, wide, -wide]:
		if shift != 0.0 and (rect.end.x + shift < -400.0 or rect.position.x + shift > wide + 400.0):
			continue
		var from: Vector2i = Vector2i(((rect.position + Vector2(shift, 0.0)) / BUCKET).floor())
		var to: Vector2i = Vector2i(((rect.end + Vector2(shift, 0.0)) / BUCKET).floor())
		for y: int in range(from.y, to.y + 1):
			for x: int in range(from.x, to.x + 1):
				var square: Vector2i = Vector2i(x, y)
				if not squares.has(square):
					squares[square] = []
				squares[square].append([index, shift])
	return index

func count_touched(rects: Array[Rect2], ignored: int = -1) -> int:
	var touched: Dictionary = {}
	for rect: Rect2 in rects:
		var from: Vector2i = Vector2i((rect.position / BUCKET).floor())
		var to: Vector2i = Vector2i((rect.end / BUCKET).floor())
		for y: int in range(from.y, to.y + 1):
			for x: int in range(from.x, to.x + 1):
				for entry: Array in squares.get(Vector2i(x, y), []):
					if entry[0] != ignored and not touched.has(entry[0]):
						var other: Rect2 = occupied[entry[0]]
						other.position.x += entry[1]
						if other.intersects(rect):
							touched[entry[0]] = true
	return touched.size()

# --- Writing -----------------------------------------------------------------------

static func measure(text: String, font: Font, size: int, tracking: float) -> Vector2:
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	return Vector2(text_size.x + tracking * maxf(0.0, text.length() - 1.0), font.get_height(size))

func make_label(kind: String, font: Font, size: int, color: Color, outline: Color) -> PlacedLabel:
	var label: PlacedLabel = PlacedLabel.new()
	label.kind = kind
	label.font = font
	label.size = size
	label.color = color
	label.outline = outline
	return label

# A level name with its middle `offset` pixels from a place. False when something is already there.
func add_level(label: PlacedLabel, text: String, world_position: Vector2, offset: Vector2, tracking: float = 0.0, ignored: int = -1, avoid: bool = true) -> bool:
	var text_size: Vector2 = measure(text, label.font, label.size, tracking)
	var center: Vector2 = world_position * at_zoom + offset
	var rect: Rect2 = Rect2(center - text_size * 0.5, text_size).grow_individual(PADDING + 1.0, -text_size.y * 0.10, PADDING + 1.0, -text_size.y * 0.10)
	if avoid and count_touched([rect] as Array[Rect2], ignored) > 0:
		return false
	take(rect)
	label.bounds = Rect2(rect.position / at_zoom, rect.size / at_zoom)
	var pen: Vector2 = center + Vector2(-text_size.x * 0.5, label.font.get_ascent(label.size) - text_size.y * 0.5)
	if is_zero_approx(tracking):
		label.is_whole = true
		label.letters.append(text)
		label.places.append(world_position + (pen - world_position * at_zoom) / at_zoom)
		label.angles.append(0.0)
	else:
		for character: String in text:
			var wide: float = label.font.get_string_size(character, HORIZONTAL_ALIGNMENT_LEFT, -1, label.size).x
			label.letters.append(character)
			label.places.append((pen + Vector2(wide * 0.5, 0.0)) / at_zoom)
			label.angles.append(0.0)
			pen.x += wide + tracking
	placed.append(label)
	return true

# A name written along a line: `middle` is how far along it, in pixels, the middle of the name stands; `rise` how far above it
# the letters' middle runs. Returns the rects it needs, with the letters set in `label`.
func lay_along(label: PlacedLabel, text: String, path: PackedVector2Array, lengths: PackedFloat32Array, middle: float, tracking: float, rise: float) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	label.letters = PackedStringArray()
	label.places = PackedVector2Array()
	label.angles = PackedFloat32Array()
	var total: float = measure(text, label.font, label.size, tracking).x
	var backwards: bool = at_length(path, lengths, middle + total * 0.5).x < at_length(path, lengths, middle - total * 0.5).x
	var drop: float = label.size * 0.34 - rise
	var pen: float = -total * 0.5
	for character: String in text:
		var wide: float = label.font.get_string_size(character, HORIZONTAL_ALIGNMENT_LEFT, -1, label.size).x
		var on: float = pen + wide * 0.5
		var reach: float = label.size * 0.9
		var sign: float = -1.0 if backwards else 1.0
		var here: Vector2 = at_length(path, lengths, middle + on * sign)
		var lean: float = (at_length(path, lengths, middle + (on + reach) * sign) - at_length(path, lengths, middle + (on - reach) * sign)).angle()
		label.letters.append(character)
		label.places.append((here + Vector2(0.0, drop).rotated(lean)) / at_zoom)
		label.angles.append(lean)
		if character != " ":
			var half: Vector2 = Vector2(wide * absf(cos(lean)) + label.size * 0.8 * absf(sin(lean)), wide * absf(sin(lean)) + label.size * 0.8 * absf(cos(lean))) * 0.5
			var center: Vector2 = here - Vector2(0.0, rise).rotated(lean)
			rects.append(Rect2(center - half, half * 2.0).grow(PADDING * 0.5))
		pen += wide + tracking
	return rects

# A line in pixels, and how far along it each of its points is.
func scale_path(path: PackedVector2Array) -> PackedVector2Array:
	var scaled: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in path:
		scaled.append(point * at_zoom)
	return scaled

static func measure_path(path: PackedVector2Array) -> PackedFloat32Array:
	var lengths: PackedFloat32Array = PackedFloat32Array([0.0])
	for index: int in range(1, path.size()):
		lengths.append(lengths[-1] + path[index - 1].distance_to(path[index]))
	return lengths

# Runs on straight past either end.
static func at_length(path: PackedVector2Array, lengths: PackedFloat32Array, along: float) -> Vector2:
	var last: int = path.size() - 1
	if along <= 0.0:
		return path[0] + (path[0] - path[mini(2, last)]).normalized() * -along
	if along >= lengths[last]:
		return path[last] + (path[last] - path[maxi(last - 2, 0)]).normalized() * (along - lengths[last])
	var index: int = clampi(lengths.bsearch(along), 1, last)
	return path[index - 1].lerp(path[index], (along - lengths[index - 1]) / maxf(lengths[index] - lengths[index - 1], 0.0001))

# An even line through a wandering one, for letters to stand on.
static func smooth_path(path: PackedVector2Array, spacing: float, rounds: int) -> PackedVector2Array:
	var lengths: PackedFloat32Array = measure_path(path)
	var count: int = maxi(3, int(lengths[-1] / spacing) + 1)
	var even: PackedVector2Array = PackedVector2Array()
	for index: int in range(count):
		even.append(at_length(path, lengths, lengths[-1] * index / (count - 1)))
	for _round: int in range(rounds):
		var before: PackedVector2Array = even.duplicate()
		for index: int in range(1, count - 1):
			even[index] = (before[index - 1] + before[index] * 2.0 + before[index + 1]) * 0.25
	return even

func finish_along(label: PlacedLabel, rects: Array[Rect2]) -> void:
	var all: Rect2 = rects[0]
	for rect: Rect2 in rects:
		take(rect)
		all = all.merge(rect)
	label.bounds = Rect2(all.position / at_zoom, all.size / at_zoom)
	placed.append(label)

# Names a long feature along itself, once for every REPEAT pixels of it, wherever the line runs most evenly.
func add_along(kind: String, text: String, font: Font, size: int, color: Color, outline: Color, path: PackedVector2Array, tracking: float, rise: float, most_bend: float) -> bool:
	var lengths: PackedFloat32Array = measure_path(path)
	var total: float = measure(text, font, size, tracking).x
	var room: float = lengths[-1]
	if room < total * 1.15:
		return false
	var times: int = maxi(1, int(room / REPEAT))
	var any: bool = false
	for part: int in range(times):
		var from: float = room * part / times + total * 0.55
		var to: float = room * (part + 1) / times - total * 0.55
		var best: float = INF
		var best_at: float = -1.0
		var tries: int = clampi(int((to - from) / 28.0), 1, 14)
		for index: int in range(tries + 1):
			var middle: float = lerpf(from, to, float(index) / tries) if to > from else (from + to) * 0.5
			var a: Vector2 = at_length(path, lengths, middle - total * 0.5)
			var b: Vector2 = at_length(path, lengths, middle)
			var c: Vector2 = at_length(path, lengths, middle + total * 0.5)
			var bend: float = absf((b - a).angle_to(c - b))
			var steep: float = absf(sin((c - a).angle()))
			var cost: float = bend * 1.6 + steep * 0.8 + absf(middle / room - (part + 0.5) / times) * 0.5
			if bend < most_bend and cost < best:
				best = cost
				best_at = middle
		if best_at < 0.0:
			continue
		var label: PlacedLabel = make_label(kind, font, size, color, outline)
		var rects: Array[Rect2] = lay_along(label, text, path, lengths, best_at, tracking, rise)
		if count_touched(rects) > 0:
			continue
		finish_along(label, rects)
		any = true
	return any

# --- What is named, the most important first ------------------------------------------

func place_realm_labels() -> void:
	if realm == null:
		return
	for entry: Dictionary in realm.get_shown(at_zoom):
		var town: WorldMapData.Settlement = entry["town"]
		var icon: int = take(WorldRealmLayer.get_icon_rect(town, at_zoom))
		var text: String = WorldRealmLayer.describe(entry)
		var font: Font = WorldMapStyle.serif_bold_font()
		for offset: Vector2 in beside(WorldRealmLayer.get_icon_radius(town, at_zoom), measure(text, font, WorldRealmLayer.LABEL_SIZE, 0.0), 1.9):
			if add_level(make_label("own", font, WorldRealmLayer.LABEL_SIZE, COLOR_OWN_TOWN, OUTLINE_LIGHT), text, town.position, offset, 0.0, icon):
				break

# Under a symbol, to its right, to its left, over it.
static func beside(radius: float, text_size: Vector2, top: float = 1.4) -> Array[Vector2]:
	return [
		Vector2(0.0, radius * 0.85 + text_size.y * 0.5),
		Vector2(radius * 1.15 + text_size.x * 0.5, radius * 0.1),
		Vector2(-radius * 1.15 - text_size.x * 0.5, radius * 0.1),
		Vector2(0.0, -radius * top - text_size.y * 0.5)]

func reserve_settlement_icons() -> void:
	for settlement: WorldMapData.Settlement in data.settlements:
		if WorldMapStyle.settlement_visibility(settlement, at_zoom) <= 0.3:
			continue
		var radius: float = WorldMapStyle.settlement_icon_radius(settlement, at_zoom)
		icon_rects[settlement.id] = take(Rect2(settlement.position * at_zoom - Vector2(radius * 1.05, radius * 1.1), Vector2(radius * 2.1, radius * 1.95)))

func place_kingdom_labels() -> void:
	if WorldMapStyle.kingdom_label_visibility(at_zoom) <= 0.02:
		return
	var ordered: Array[WorldMapData.Kingdom] = data.kingdoms.duplicate()
	var counts: Dictionary = {}
	for kingdom: WorldMapData.Kingdom in data.kingdoms:
		counts[kingdom.id] = data.get_kingdom_regions(kingdom.id).size()
	ordered.sort_custom(func(a: WorldMapData.Kingdom, b: WorldMapData.Kingdom) -> bool: return counts[a.id] > counts[b.id] or (counts[a.id] == counts[b.id] and a.id < b.id))
	for kingdom: WorldMapData.Kingdom in ordered:
		if Time.get_ticks_usec() > stop_at:
			await woken
		if counts[kingdom.id] > 0:
			place_kingdom_label(kingdom, float(counts[kingdom.id]))

# As large as its land has room for, spaced out along it, wherever it covers the fewest towns.
func place_kingdom_label(kingdom: WorldMapData.Kingdom, regions: float) -> void:
	var font: Font = WorldMapStyle.serif_bold_font()
	var text: String = kingdom.name.to_upper()
	var line: Dictionary = plan.name_lines.get(kingdom.id, {}) if plan != null else {}
	var path: PackedVector2Array = PackedVector2Array([kingdom.label_position + Vector2(-60.0, 0.0), kingdom.label_position, kingdom.label_position + Vector2(60.0, 0.0)])
	var thick: float = sqrt(regions) * 55.0
	if not line.is_empty():
		path = line["path"]
		thick = line["thick"]
	path = scale_path(path)
	var lengths: PackedFloat32Array = measure_path(path)
	var room: float = lengths[-1] * 0.88
	var size: int = int(clampf(minf(room / (text.length() * 0.98), thick * at_zoom * 0.30), 12.0, 38.0))
	var bare: float = measure(text, font, size, 0.0).x
	while size > 11 and bare > room * 1.25:
		size -= 1
		bare = measure(text, font, size, 0.0).x
	var tracking: float = clampf((room - bare) / maxf(1.0, text.length() - 1.0), size * 0.06, size * 0.85)
	var color: Color = INK_KINGDOM.lerp(kingdom.color.darkened(0.62), 0.6)
	var best: PlacedLabel = null
	var best_rects: Array[Rect2] = []
	var least: float = INF
	var arms_size: float = clampf(size * 0.62, 8.0, 17.0)
	var deep: float = thick * at_zoom
	for rise: float in [0.0, deep * 0.12, -deep * 0.12, deep * 0.24, -deep * 0.24, deep * 0.34, -deep * 0.34]:
		for slide: float in [0.0, 0.10, -0.10]:
			var label: PlacedLabel = make_label("kingdom", font, size, color, Color(OUTLINE_LIGHT, 0.85))
			var middle: float = lengths[-1] * (0.5 + slide)
			var rects: Array[Rect2] = lay_along(label, text, path, lengths, middle, tracking, rise)
			var lean: float = label.angles[label.angles.size() / 2]
			var arms_at: Vector2 = at_length(path, lengths, middle) - Vector2(0.0, rise + size * 0.62 + arms_size * 1.25).rotated(lean)
			rects.append(Rect2(arms_at - Vector2(arms_size, arms_size * 1.1), Vector2(arms_size * 2.0, arms_size * 2.3)))
			var cost: float = count_touched(rects) + absf(rise) / maxf(deep, 1.0) * 1.2 + absf(slide) * 2.0
			if cost < least:
				least = cost
				best = label
				best.arms_at = arms_at / at_zoom
				best_rects = rects
	best.arms = Heraldry.get_arms(data.world_seed, kingdom)
	best.arms_size = arms_size
	finish_along(best, best_rects)

# Capitals and cities, or towns, or villages: those of one tier (cities: and above) that the zoom shows.
func place_settlement_labels(tier: int) -> void:
	var ordered: Array[WorldMapData.Settlement] = []
	for settlement: WorldMapData.Settlement in data.settlements:
		var ranked: int = WorldMapData.TIER_CITY if settlement.is_capital or settlement.tier >= WorldMapData.TIER_CITY else settlement.tier
		if ranked == tier and WorldMapStyle.settlement_visibility(settlement, at_zoom) > 0.3:
			ordered.append(settlement)
	ordered.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool:
		if a.is_capital != b.is_capital:
			return a.is_capital
		return a.population > b.population if a.population != b.population else a.id < b.id)
	for settlement: WorldMapData.Settlement in ordered:
		if Time.get_ticks_usec() > stop_at:
			await woken
		var size: int = WorldMapStyle.settlement_label_size(settlement)
		var font: Font = WorldMapStyle.serif_bold_font() if settlement.is_capital or settlement.tier >= WorldMapData.TIER_CITY else WorldMapStyle.serif_font()
		var text_size: Vector2 = measure(settlement.name, font, size, 0.0)
		for offset: Vector2 in beside(WorldMapStyle.settlement_icon_radius(settlement, at_zoom), text_size):
			if add_level(make_label("settlement", font, size, WorldMapStyle.COLOR_LABEL_SETTLEMENT, OUTLINE_LIGHT), settlement.name, settlement.position, offset, 0.0, icon_rects.get(settlement.id, -1)):
				break

func place_geo_labels(kinds: Array) -> void:
	var wanted: Array[WorldMapData.GeoLabel] = []
	for geo: WorldMapData.GeoLabel in data.geo_labels:
		if kinds.has(geo.kind) and WorldMapStyle.geo_label_visibility(geo.kind, at_zoom) > 0.02:
			wanted.append(geo)
	wanted.sort_custom(func(a: WorldMapData.GeoLabel, b: WorldMapData.GeoLabel) -> bool: return a.extent > b.extent or (a.extent == b.extent and a.text < b.text))
	var italic: Font = WorldMapStyle.serif_italic_font()
	# How wide a feature is on the screen, if the world says.
	for geo: WorldMapData.GeoLabel in wanted:
		if Time.get_ticks_usec() > stop_at:
			await woken
		var across: float = sqrt(float(geo.extent)) * data.world_size.x / maxf(data.political_size.x, 1.0) * at_zoom
		match geo.kind:
			WorldMapData.LABEL_OCEAN:
				place_open_water(geo, geo.text.to_upper(), int(clampf(13.0 + at_zoom * 26.0, 16.0, 30.0)), 0.75, WorldMapStyle.COLOR_LABEL_OCEAN)
			WorldMapData.LABEL_SEA:
				place_open_water(geo, geo.text, int(clampf(11.0 + at_zoom * 9.0, 13.0, 20.0)), 0.22, WorldMapStyle.COLOR_LABEL_SEA)
			WorldMapData.LABEL_CONTINENT:
				add_level(make_label(geo.kind, italic, 17, WorldMapStyle.COLOR_LABEL_CONTINENT, OUTLINE_LIGHT), geo.text.to_upper(), geo.position, Vector2.ZERO, 6.0)
			WorldMapData.LABEL_LANDFORM:
				var size: int = int(clampf(10.0 + at_zoom * 5.0, 12.0, 17.0))
				if geo.path.size() >= 3:
					add_along(geo.kind, geo.text, italic, size, INK_RANGE, OUTLINE_LIGHT, smooth_path(scale_path(geo.path), 8.0, 10), size * 0.18, 0.0, 0.9)
				else:
					add_level(make_label(geo.kind, italic, size, INK_RANGE, OUTLINE_LIGHT), geo.text, geo.position, Vector2.ZERO, 1.5)
			WorldMapData.LABEL_LAKE:
				if geo.extent == 0 or across > 26.0:
					var size: int = int(clampf(across * 0.16, 11.0, 15.0))
					var wide: float = measure(geo.text, italic, size, 0.0).x
					# In the water if it fits, else beside it.
					if across > wide * 1.1 and add_level(make_label(geo.kind, italic, size, WorldMapStyle.COLOR_LABEL_SEA, OUTLINE_WATER), geo.text, geo.position, Vector2.ZERO):
						continue
					for offset: Vector2 in beside(across * 0.55, Vector2(wide, size), 1.0):
						if add_level(make_label(geo.kind, italic, size, INK_RIVER, OUTLINE_LIGHT), geo.text, geo.position, offset):
							break
			WorldMapData.LABEL_ISLAND:
				if across > 14.0:
					var size: int = int(clampf(across * 0.18, 11.0, 15.0))
					if across > 90.0 and add_level(make_label(geo.kind, italic, size, WorldMapStyle.COLOR_LABEL_CONTINENT, OUTLINE_LIGHT), geo.text, geo.position, Vector2.ZERO, 1.0):
						continue
					for offset: Vector2 in beside(across * 0.75, measure(geo.text, italic, size, 0.0), 1.0):
						if add_level(make_label(geo.kind, italic, size, WorldMapStyle.COLOR_LABEL_SEA, OUTLINE_WATER), geo.text, geo.position, offset):
							break
			_:
				if across > 80.0:
					add_level(make_label(geo.kind, italic, int(clampf(across * 0.09, 12.0, 17.0)), INK_DESERT if geo.kind == WorldMapData.LABEL_DESERT else INK_WOODS, OUTLINE_LIGHT), geo.text, geo.position, Vector2.ZERO, 1.6)

# Oceans and seas on a shallow arc, spaced out as far as the open water allows: no letter stands on land or on another name.
func place_open_water(geo: WorldMapData.GeoLabel, text: String, size: int, spacing: float, color: Color) -> void:
	var font: Font = WorldMapStyle.serif_italic_font()
	for tighter: float in [1.0, 0.55, 0.2]:
		for smaller: float in [1.0, 0.8]:
			var letters: int = maxi(12, int(size * smaller))
			var tracking: float = letters * spacing * tighter
			var total: float = measure(text, font, letters, tracking).x
			for shift: Vector2 in [Vector2.ZERO, Vector2(0, -2), Vector2(0, 2), Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 4), Vector2(-7, -2), Vector2(7, 2), Vector2(7, -2), Vector2(-7, 2)]:
				var arc: PackedVector2Array = PackedVector2Array()
				for index: int in range(13):
					var s: float = index / 6.0 - 1.0
					arc.append(geo.position * at_zoom + shift * size + Vector2(s * total * 0.5, s * s * total * 0.045).rotated(geo.angle))
				var label: PlacedLabel = make_label(geo.kind, font, letters, color, OUTLINE_WATER)
				var lengths: PackedFloat32Array = measure_path(arc)
				var rects: Array[Rect2] = lay_along(label, text, arc, lengths, lengths[-1] * 0.5, tracking, 0.0)
				if is_on_open_water(rects) and count_touched(rects) == 0:
					finish_along(label, rects)
					return

func is_on_open_water(rects: Array[Rect2]) -> bool:
	var wide: float = data.world_size.x * at_zoom
	if whole_sheet and (rects[0].position.x < 0.0 or rects[-1].end.x > wide):
		return false
	for rect: Rect2 in rects:
		for corner: Vector2 in [rect.position, rect.end, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y)]:
			if corner.y < 4.0 or corner.y > data.world_size.y * at_zoom - 4.0 or data.is_land_at(corner / at_zoom):
				return false
	return true

func place_river_labels() -> void:
	if WorldMapStyle.geo_label_visibility("river", at_zoom) <= 0.02:
		return
	for river: WorldMapData.River in data.rivers:
		if Time.get_ticks_usec() > stop_at:
			await woken
		if river.name == "" or river.points.size() < 8 or WorldMapStyle.river_visibility(river, at_zoom) < 0.5:
			continue
		var size: int = 13 if river.is_major else 11
		var width: float = river.widths[river.widths.size() * 2 / 3] * at_zoom
		add_along("river", river.name, WorldMapStyle.serif_italic_font(), size, INK_RIVER, OUTLINE_LIGHT, smooth_path(scale_path(river.points), 9.0, 8), 0.8, size * 0.52 + width * 0.5, 0.8)

func place_landmark_labels() -> void:
	if WorldMapStyle.geo_label_visibility("landmark", at_zoom) <= 0.02:
		return
	for landmark: WorldMapData.Landmark in data.landmarks:
		if Time.get_ticks_usec() > stop_at:
			await woken
		var by_water: bool = landmark.kind == WorldLandmarks.STRAIT
		var font: Font = WorldMapStyle.serif_italic_font()
		var text_size: Vector2 = measure(landmark.name, font, 11, 0.0)
		var sign: int = -1
		if not by_water:
			var room: Rect2 = Rect2(landmark.position * at_zoom - Vector2(6.0, 6.0), Vector2(12.0, 12.0))
			if count_touched([room] as Array[Rect2]) > 0:
				continue
			sign = take(room)
		# A fire mountain is drawn by the art layer while that shows, and named under its foot.
		var is_drawn: bool = landmark.kind == WorldLandmarks.FIRE and WorldArtLayer.get_visibility(at_zoom) > 0.3
		var under: Array[Vector2] = [Vector2(0.0, 76.0 * 0.17 + 9.0)]
		for offset: Vector2 in ([Vector2.ZERO] as Array[Vector2] if by_water else under if is_drawn else [] as Array[Vector2]) + beside(8.0, text_size, 1.0):
			var label: PlacedLabel = make_label("landmark", font, 11, WorldMapStyle.COLOR_LABEL_SEA if by_water else INK_RANGE, OUTLINE_WATER if by_water else OUTLINE_LIGHT)
			label.mark = "" if by_water or is_drawn else landmark.kind
			label.arms_at = landmark.position
			if add_level(label, landmark.name, landmark.position, offset, 0.0, sign):
				break

func place_region_labels() -> void:
	if WorldMapStyle.region_label_visibility(at_zoom) <= 0.02:
		return
	var font: Font = WorldMapStyle.serif_font()
	for region: WorldMapData.Region in data.regions:
		if Time.get_ticks_usec() > stop_at:
			await woken
		for offset: Vector2 in [Vector2.ZERO, Vector2(0.0, -16.0), Vector2(0.0, 16.0), Vector2(0.0, -32.0), Vector2(0.0, 32.0)]:
			var label: PlacedLabel = make_label("region", font, 10 if at_zoom < 1.2 else 12, WorldMapStyle.COLOR_LABEL_REGION, OUTLINE_LIGHT)
			label.region_id = region.id
			if add_level(label, region.name.to_upper(), region.centroid, offset, 2.0):
				break

# --- Drawing ---------------------------------------------------------------

func get_alpha(label: PlacedLabel) -> float:
	match label.kind:
		"kingdom":
			return WorldMapStyle.kingdom_label_visibility(zoom)
		"region":
			return WorldMapStyle.region_label_visibility(zoom) * (0.0 if label.region_id == selected_region_id else 0.85)
		"own", "settlement":
			return 1.0
	return WorldMapStyle.geo_label_visibility(label.kind, zoom) * 0.95

func draw_world() -> void:
	for label: PlacedLabel in shown:
		var alpha: float = get_alpha(label)
		if alpha > 0.02 and is_in_view(label.bounds):
			draw_label(label, alpha)
	draw_selected_name()
	draw_set_transform(draw_offset)

func draw_label(label: PlacedLabel, alpha: float) -> void:
	# Scale 1/zoom cancels the camera's, so letters are drawn at their own size.
	var scale_back: Vector2 = Vector2(1.0 / zoom, 1.0 / zoom)
	var outline: Color = faded(label.outline, alpha)
	var color: Color = faded(label.color, alpha)
	if not label.arms.is_empty():
		draw_set_transform(draw_offset + label.arms_at, 0.0, scale_back)
		Heraldry.draw(self, label.arms, Vector2.ZERO, label.arms_size, alpha)
	elif label.mark != "":
		draw_set_transform(draw_offset + label.arms_at, 0.0, scale_back)
		draw_mark(label.mark, alpha)
	if label.is_whole:
		draw_set_transform(draw_offset + label.places[0], 0.0, scale_back)
		draw_string_outline(label.font, Vector2.ZERO, label.letters[0], HORIZONTAL_ALIGNMENT_LEFT, -1, label.size, HALO_PX, faded(outline, 0.45))
		draw_string_outline(label.font, Vector2.ZERO, label.letters[0], HORIZONTAL_ALIGNMENT_LEFT, -1, label.size, OUTLINE_PX, outline)
		draw_string(label.font, Vector2.ZERO, label.letters[0], HORIZONTAL_ALIGNMENT_LEFT, -1, label.size, color)
		return
	for pass_index: int in range(3):
		for index: int in range(label.letters.size()):
			var character: String = label.letters[index]
			if character == " ":
				continue
			draw_set_transform(draw_offset + label.places[index], label.angles[index], scale_back)
			var pen: Vector2 = Vector2(-label.font.get_string_size(character, HORIZONTAL_ALIGNMENT_LEFT, -1, label.size).x * 0.5, 0.0)
			if pass_index == 0:
				draw_char_outline(label.font, pen, character, label.size, HALO_PX + (4 if label.size > 20 else 0), faded(outline, 0.45))
			elif pass_index == 1:
				draw_char_outline(label.font, pen, character, label.size, OUTLINE_PX + (2 if label.size > 20 else 0), outline)
			else:
				draw_char(label.font, pen, character, label.size, color)

# A landmark's sign: an anchor's ring for a haven, a gap between slopes for a pass, a peak, a river's fan.
func draw_mark(mark: String, alpha: float) -> void:
	var ink: Color = Color(INK_RANGE, alpha)
	var paper: Color = Color(0.96, 0.92, 0.80, 0.85 * alpha)
	draw_circle(Vector2.ZERO, 6.5, paper)
	draw_arc(Vector2.ZERO, 6.5, 0.0, TAU, 20, ink, 1.0, true)
	match mark:
		WorldLandmarks.HARBOUR:
			draw_line(Vector2(0.0, -3.8), Vector2(0.0, 3.6), ink, 1.2, true)
			draw_line(Vector2(-2.0, -2.0), Vector2(2.0, -2.0), ink, 1.2, true)
			draw_arc(Vector2(0.0, 0.6), 3.2, 0.25, PI - 0.25, 10, ink, 1.2, true)
		WorldLandmarks.PASS:
			draw_arc(Vector2(-5.2, 0.0), 3.6, -0.9, 0.9, 8, ink, 1.2, true)
			draw_arc(Vector2(5.2, 0.0), 3.6, PI - 0.9, PI + 0.9, 8, ink, 1.2, true)
		WorldLandmarks.PEAK:
			draw_colored_polygon(PackedVector2Array([Vector2(-3.8, 2.8), Vector2(0.0, -3.8), Vector2(3.8, 2.8)]), ink)
		WorldLandmarks.FIRE:
			draw_colored_polygon(PackedVector2Array([Vector2(-4.2, 3.4), Vector2(-1.4, -0.8), Vector2(0.0, 0.2), Vector2(1.4, -0.8), Vector2(4.2, 3.4)]), ink)
			draw_arc(Vector2(1.0, -2.6), 1.5, PI * 0.6, PI * 1.9, 8, ink, 1.1, true)
		_:
			for reach: float in [-2.8, 0.0, 2.8]:
				draw_line(Vector2(0.0, -3.6), Vector2(reach, 3.6), ink, 1.1, true)

# The chosen region is named whatever the zoom, over everything else.
func draw_selected_name() -> void:
	var region: WorldMapData.Region = data.get_region(selected_region_id)
	if region == null:
		return
	var font: Font = WorldMapStyle.serif_bold_font()
	var size: Vector2 = measure(region.name, font, 16, 0.0)
	draw_set_transform(draw_offset + region.centroid, 0.0, Vector2(1.0 / zoom, 1.0 / zoom))
	var tag: Rect2 = Rect2(-size * 0.5 - Vector2(12.0, 2.0), size + Vector2(24.0, 4.0))
	var ribbon: PackedVector2Array = PackedVector2Array([tag.position, Vector2(tag.end.x, tag.position.y), Vector2(tag.end.x - 6.0, 0.0), tag.end, Vector2(tag.position.x, tag.end.y), Vector2(tag.position.x + 6.0, 0.0)])
	draw_colored_polygon(ribbon, Color(0.965, 0.925, 0.80, 0.94))
	ribbon.append(ribbon[0])
	draw_polyline(ribbon, Color(0.50, 0.36, 0.14), 1.2, true)
	draw_string(font, Vector2(-size.x * 0.5, font.get_ascent(16) - size.y * 0.5), region.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK_KINGDOM)
