class_name MarkedLand
extends RefCounted

# Ground marked out in blocks by a player who builds the town (docs/FAMILIES_IN_PLAY.md, What is built): woods to clear, woods to
# keep, ground to till. What a mark does is TownWoodland's and TownFarmland's; this says who is glad of it and who minds.
#
# A family judges the woods by holding the land holy, then by its own work in them, then by its way of seeing the land (LandWays),
# and only where the block is big enough and near enough to the town to be noticed. It answers each way once a season, however
# many blocks are marked, and those who would answer are named before the second corner is clicked.
# Kept in City.favours["land"]: {family id: {"side" (1 glad to see trees stand, -1 to see them felled), "day", "glad"}}.

const PART: String = "marked_land"
# The strip's button, which offers the three.
const TOOL: String = "mark_land"
const KINDS: Array[String] = [TownWoodland.CLEAR, TownWoodland.PROTECT, TownFarmland.TILL]
const NAMES: Dictionary = {TownWoodland.CLEAR: "Clear woods", TownWoodland.PROTECT: "Keep woods", TownFarmland.TILL: "Till ground"}
const DOES: Dictionary = {
	TownWoodland.CLEAR: "Families fell them for timber, and the ground is open to build on.",
	TownWoodland.PROTECT: "Nobody may fell them. Game stays, and the timber in them is out of reach.",
	TownFarmland.TILL: "Those who work the fields turn it to farmland, a little at a time.",
}
const AT_WORK: Dictionary = {"hunter": [1, "hunts there"], "woodcutter": [-1, "fells there"], "collier": [-1, "burns its charcoal there"]}
const BY_WAY: Dictionary = {LandWays.HOLY: [1, "holds the land holy"], LandWays.KEEP: [1, "keeps it for those to come"], LandWays.TAKE: [-1, "takes what the land gives"]}
const NAMED: int = 1

static func is_on(city: City) -> bool:
	return FounderBuilds.is_on(city) and WholeWorld.has_part(city, PART)

# What one family makes of the woods there: [side, why], [] for nothing much.
static func get_view(city: City, household: Household, work: String, middle: Vector2i) -> Array:
	var way: String = LandWays.get_way(city, household)
	if way == LandWays.HOLY:
		return BY_WAY[way]
	if AT_WORK.has(work) and is_near(city, middle, household.id):
		return AT_WORK[work]
	return BY_WAY.get(way, [])

# Whether the town, or the workplace of one family, is near enough to care.
static func is_near(city: City, middle: Vector2i, household_id: int = -1) -> bool:
	for building: Building in city.buildings:
		if household_id >= 0 and (building.assigned_household_id != household_id or not building.is_production_building()):
			continue
		var off: Vector2i = (building.tile - middle).abs()
		if maxi(off.x, off.y) <= EconomyBalance.MARKED_LAND_REACH:
			return true
	return false

# What marking this block would do: {"tiles" (that would change), "lifts" (the marks would come off), "side", "glad" and "minds"
# [[Household, why]]}.
static func judge(city: City, kind: String, from: Vector2i, to: Vector2i) -> Dictionary:
	var said: Dictionary = {"tiles": 0, "lifts": false, "side": 0, "glad": [], "minds": []}
	var tills: bool = kind == TownFarmland.TILL
	var all: Array[Vector2i] = city.farmland.get_tillable_in_block(from, to) if tills else city.woodland.get_wooded_in_block(from, to)
	var marks: Dictionary = city.farmland.marked if tills else city.woodland.protected if kind == TownWoodland.PROTECT else city.woodland.marked
	var unmarked: int = all.filter(func(tile: Vector2i) -> bool: return not marks.has(tile)).size()
	said["lifts"] = not all.is_empty() and unmarked == 0
	said["tiles"] = all.size() if said["lifts"] else unmarked
	var block: Rect2i = city.woodland.block_rect(from, to)
	var middle: Vector2i = block.position + block.size / 2
	if tills or int(said["tiles"]) < EconomyBalance.MARKED_LAND_FEWEST or not is_near(city, middle):
		return said
	said["side"] = 1 if (kind == TownWoodland.PROTECT) != bool(said["lifts"]) else -1
	var works: Dictionary = LandWays.get_works(city)
	for household: Household in city.households:
		var view: Array = get_view(city, household, str(works.get(household.id, "")), middle)
		if view.is_empty() or has_answered(city, household, int(said["side"])):
			continue
		said["glad" if int(view[0]) == int(said["side"]) else "minds"].append([household, view[1]])
	return said

static func has_answered(city: City, household: Household, side: int) -> bool:
	var last: Dictionary = (city.favours.get("land", {}) as Dictionary).get(household.id, {})
	return not last.is_empty() and int(last["side"]) == side and city.construction.day - int(last["day"]) < EconomyBalance.MARKED_LAND_DAYS

# Marks the block, or takes its marks off, and the families answer. Returns what judge said of it.
static func mark(city: City, kind: String, from: Vector2i, to: Vector2i) -> Dictionary:
	var said: Dictionary = judge(city, kind, from, to)
	if not is_on(city) or int(said["tiles"]) == 0:
		return said
	match kind:
		TownFarmland.TILL:
			city.farmland.mark_block(from, to)
		TownWoodland.PROTECT:
			city.woodland.protect_block(from, to)
		_:
			city.woodland.mark_block(from, to)
	var done: String = "the woods by the town are to stand" if int(said["side"]) > 0 else "woods by the town are to be felled"
	for feeling: String in ["glad", "minds"]:
		for answer: Array in said[feeling]:
			var household: Household = answer[0]
			city.social.adjust_trust(household, EconomyBalance.FAVOUR_GLAD if feeling == "glad" else -EconomyBalance.FAVOUR_MINDED, "the woods", "%s, and it %s" % [done, answer[1]])
			(city.favours.get_or_add("land", {}) as Dictionary)[household.id] = {"side": said["side"], "day": city.construction.day}
	return said

# "Ewan Reed is glad: it holds the land holy. Tom Ash and 2 more mind: it fells there.", "" where nobody cares.
static func describe_feelings(city: City, said: Dictionary) -> String:
	var parts: Array[String] = []
	for feeling: String in ["glad", "minds"]:
		var answers: Array = said[feeling]
		if answers.is_empty():
			continue
		var others: int = answers.size() - NAMED
		var verb: String = ("is glad" if others == 0 else "are glad") if feeling == "glad" else ("minds" if others == 0 else "mind")
		parts.append("%s%s %s: %s %s." % [city.get_household_label(answers[0][0].id), "" if others == 0 else " and %d more" % others, verb, "it" if others == 0 else "the first", answers[0][1]])
	return " ".join(parts)

# For the strip, while the block is drawn or once it is marked.
static func describe(city: City, kind: String, from: Vector2i, to: Vector2i, said: Dictionary) -> String:
	if int(said["tiles"]) == 0:
		return city.farmland.describe_why_none(from, to) if kind == TownFarmland.TILL else "There are no woods there."
	var what: String = "%d tile%s%s. " % [said["tiles"], "" if said["tiles"] == 1 else "s", " lose their marks" if said["lifts"] else ""]
	return (what + describe_feelings(city, said)).strip_edges()
