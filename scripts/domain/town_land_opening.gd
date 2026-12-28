class_name TownLandOpening
extends RefCounted

# Opening land for a commission (C2c; docs/COMMISSIONING_BRIEF.md). When an area the player named holds
# no clear site, the player can open the land: the trees on one footprint there are marked for clearing,
# the woodcutters fell them as they fell any marked woods (TownWoodland), and a family sites the work as
# soon as they are down. The player decides that land opens; the spot still isn't theirs to pick. Only
# woods open: water, rock and hill ground never do, nor woods the player keeps (TownWoodland.protected).
# The ground chosen takes the fewest trees, then lies nearest the heart (a petition's: the family's home).
#
# A commission's record carries it: "opened", the tiles being cleared, and "opened_marks", those of them
# it marked itself, which it unmarks if the commission is withdrawn, closed or sited elsewhere. Records
# without the keys (older saves) have opened none. Pure and unseeded; stored state only.

# What each area's opening would take, for the Planning page's buttons, read again when the town changes.
# A view's memo only: opening reads the town afresh.
const OFFERS_MEMO: String = "land_offers"

# The ground that could be opened for `work` in the area: {"tile", "trees"}, {} when none could.
static func find(city: City, work: String, area: PackedByteArray, anchor: Vector2i) -> Dictionary:
	if area.is_empty():
		return {}
	var size: Vector2i = city.logistics.map_size()
	var footprint_size: Vector2i = city.construction.get_size(work)
	var best: Dictionary = {}
	var best_trees: int = 0
	var best_distance: int = 0
	for y in range(size.y - footprint_size.y + 1):
		for x in range(size.x - footprint_size.x + 1):
			if area[y * size.x + x] != 1:
				continue
			var tile: Vector2i = Vector2i(x, y)
			var trees: Array[Vector2i] = get_trees(city, tile, footprint_size)
			if trees.is_empty():
				continue
			var distance: int = (TownLogistics.center_tile(tile, footprint_size) - anchor).length_squared()
			if best.is_empty() or trees.size() < best_trees or (trees.size() == best_trees and distance < best_distance):
				best = {"tile": tile, "trees": trees}
				best_trees = trees.size()
				best_distance = distance
	return best

# The trees to fell for a footprint to stand at `origin`; [] when felling them wouldn't clear it (or
# there are none).
static func get_trees(city: City, origin: Vector2i, footprint_size: Vector2i) -> Array[Vector2i]:
	var trees: Array[Vector2i] = []
	for tile: Vector2i in TownLogistics.footprint(origin, footprint_size):
		var data: Dictionary = city.local_map[tile.y][tile.x]
		if data["type"] != "ground" or data.get("occupied", false) == true or data.get("has_road", false) == true:
			return []
		if data["has_trees"] == true:
			if city.woodland.is_protected(tile):
				return []
			trees.append(tile)
	return trees

# Where distance is counted from: the heart, or the home of the family a petition's commission is near.
static func get_anchor(city: City, area: String, household_id: int) -> Vector2i:
	if area == TownCommissions.NEAR:
		var household: Household = city.get_household_by_id(household_id)
		if household != null:
			return city.logistics.get_home_tile(household)
	return TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)

static func find_for(city: City, record: Dictionary) -> Dictionary:
	var area: String = str(record["area"])
	var household_id: int = int(record["household"])
	return find(city, str(record["work"]), TownCommissions.get_area(city, area, household_id), get_anchor(city, area, household_id))

# How many wooded tiles opening an area for `work` would fell; 0 when it can't be opened. For the page.
static func count_offer(city: City, work: String, area: String, household_id: int = -1) -> int:
	var key: int = hash([TownCommissions.get_layout_key(city), work, area, household_id, city.woodland.protected.size()])
	var memo: Dictionary = city._notes.get_or_add(OFFERS_MEMO, {})
	if not memo.has(key):
		if memo.size() > 32:
			memo.clear()
		memo[key] = (find(city, work, TownCommissions.get_area(city, area, household_id), get_anchor(city, area, household_id)).get("trees", []) as Array).size()
	return int(memo[key])

static func is_opening(record: Dictionary) -> bool:
	return not (record.get("opened", []) as Array).is_empty()

# Whether the player can open land for this commission: it waits, none is being opened, and no family
# has found clear ground.
static func can_open(city: City, record: Dictionary) -> bool:
	return str(record["state"]) == TownCommissions.WAITING and not is_opening(record) and str(record["obstacle"]) != "" and count_offer(city, str(record["work"]), str(record["area"]), int(record["household"])) > 0

# The player opens the land. Returns the wooded tiles now being cleared (0 when none can be).
static func open(city: City, id: int) -> int:
	var record: Dictionary = TownCommissions.get_record(city, id)
	if record.is_empty() or str(record["state"]) != TownCommissions.WAITING or is_opening(record):
		return 0
	var ground: Dictionary = find_for(city, record)
	if ground.is_empty():
		return 0
	record["opened"] = ground["trees"]
	record["opened_marks"] = city.woodland.mark_tiles(ground["trees"])
	return (ground["trees"] as Array).size()

# The tiles still to fell.
static func get_left(city: City, record: Dictionary) -> Array[Vector2i]:
	var left: Array[Vector2i] = []
	for tile: Vector2i in record.get("opened", []):
		if city.woodland.is_wooded(tile):
			left.append(tile)
	return left

# Whether the last tree came down, so a family looks at once rather than at its next turn.
static func is_cleared(city: City, record: Dictionary) -> bool:
	return is_opening(record) and get_left(city, record).is_empty()

# The commission is sited, withdrawn or closed: the marks it made and no one has felled come off.
static func finish(city: City, record: Dictionary) -> void:
	for tile: Vector2i in record.get("opened_marks", []):
		city.woodland.unmark_tile(tile)
	if record.has("opened"):
		record["opened"] = []
		record["opened_marks"] = []

# How the clearing goes, for the commission's card: "" while none is under way.
static func get_stage_text(city: City, record: Dictionary) -> String:
	if not is_opening(record):
		return ""
	var total: int = (record["opened"] as Array).size()
	var felled: int = total - get_left(city, record).size()
	var held_up: String = city.woodland.get_clearing_obstacle()
	return "Opening the land: %d of %s felled%s. A family sites it once the ground is clear." % [felled, TownPetitions.plural(total, "wooded tile", "wooded tiles"), " (%s)" % held_up if held_up != "" else ""]

static func get_button(city: City, record: Dictionary) -> Dictionary:
	var count: int = count_offer(city, str(record["work"]), str(record["area"]), int(record["household"]))
	return {"text": "Open the land: fell %s" % TownPetitions.plural(count, "wooded tile", "wooded tiles"), "action": {"action": "open_commission_land", "id": int(record["id"])}}
