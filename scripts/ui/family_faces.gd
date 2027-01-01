class_name FamilyFaces
extends RefCounted

# The engraved face a family is known by, wherever it is spoken of: chosen by the name of whoever heads the home, how
# old the household is, and its number, so it is the same every time and nothing is saved. A name ending in MIRRORED is
# the same engraving turned the other way, so neighbours seldom share a face.

const MIRRORED: String = "~"

const YOUNG: String = "young"
const MATURE: String = "mature"
const OLD: String = "old"

# The third of an age borrows from the next age, turned the other way: there are only five engravings of each.
const MEN: Dictionary = {YOUNG: ["man_young", "man_broad", "man_lean~"], MATURE: ["man_mature", "man_lean", "man_broad~"], OLD: ["man_old", "man_mature~", "man_lean~"]}
const WOMEN: Dictionary = {YOUNG: ["woman_young", "woman_curly", "woman_strong~"], MATURE: ["woman_mature", "woman_strong", "woman_curly~"], OLD: ["woman_old", "woman_mature~", "woman_strong~"]}
# Those of FamilyNames.HEADS drawn as women; the rest are drawn as men.
const DRAWN_AS_WOMEN: Array[String] = [
	"Freya", "Odette", "Annis", "Sabine", "Ruth", "Marget", "Bess", "Cecily", "Rowena", "Hilda", "Lettice", "Greta", "Maud", "Ingrid", "Edith", "Dorothy",
	"Sibyl", "Ada", "Averil", "Joan", "Linnet", "Tilda", "Emma", "Thea", "Winifred", "Avice", "Isolde", "Mabel", "Alys", "Helena", "Gwen", "Juliana", "Merrin",
	"Clemence", "Rosamund", "Sunniva", "Beatrix", "Hester", "Edda", "Ysolt", "Orla", "Petra", "Elspeth", "Philippa", "Clara", "Matilda", "Agnes", "Nell", "Nesta",
]

# Families are counted in groups this large, so that a city's ten-thousandth costs no more than its tenth.
const COUNTED_TOGETHER: int = 24

static func get_age(household: Household) -> String:
	match household.lifecycle_stage:
		"newlywed", "young_family": return YOUNG
		"old_couple": return OLD
	return MATURE

static func is_drawn_as_woman(head: String) -> bool:
	return DRAWN_AS_WOMEN.has(head.get_slice(" ", 0))

# head_of names the head of any home by its number (FamilyNames), so that this one's place among the women or the men can
# be counted: neighbours in that count are dealt one engraving after the other, so founders of an age don't share one
# while there are others. Counted from names alone, no family's face changes when another comes, ages or goes.
static func get_face(head: String, household: Household, head_of: Callable) -> String:
	var woman: bool = is_drawn_as_woman(head)
	var faces: Array = (WOMEN if woman else MEN)[get_age(household)]
	var place: int = 0
	for id: int in range(household.id - posmod(household.id, COUNTED_TOGETHER), household.id):
		if is_drawn_as_woman(head_of.call(id)) == woman:
			place += 1
	var face: String = faces[place % faces.size()]
	if (place / faces.size()) % 2 == 0:
		return face
	return face.trim_suffix(MIRRORED) if face.ends_with(MIRRORED) else face + MIRRORED

static func get_town_face(city: City, household: Household) -> String:
	return get_face(FamilyNames.get_head(city, household), household, func(id: int) -> String: return FamilyNames.pick(FamilyNames.HEADS, city, id, "head"))

# "Young family, 4 people".
static func describe_home(household: Household) -> String:
	return "%s, %d %s" % [UiKit.capital(household.lifecycle_stage.replace("_", " ")) if household.lifecycle_stage != "" else "Family", household.total_population, "person" if household.total_population == 1 else "people"]
