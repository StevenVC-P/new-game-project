class_name FamilyFaces
extends RefCounted

# The engraved face a family is known by, wherever it is spoken of: chosen by the name of whoever heads the home, how
# old the household is, and its number, so it is the same every time and nothing is saved. A name ending in MIRRORED is
# the same engraving turned the other way, so neighbours seldom share a face.

const MIRRORED: String = "~"

const YOUNG: String = "young"
const MATURE: String = "mature"
const OLD: String = "old"

const MEN: Dictionary = {YOUNG: ["man_young", "man_broad"], MATURE: ["man_mature", "man_lean"], OLD: ["man_old"]}
const WOMEN: Dictionary = {YOUNG: ["woman_young", "woman_curly"], MATURE: ["woman_mature", "woman_strong"], OLD: ["woman_old"]}
# Those of FamilyNames.HEADS drawn as women; the rest are drawn as men.
const DRAWN_AS_WOMEN: Array[String] = [
	"Freya", "Odette", "Annis", "Sabine", "Ruth", "Marget", "Bess", "Cecily", "Rowena", "Hilda", "Lettice", "Greta", "Maud", "Ingrid", "Edith", "Dorothy",
	"Sibyl", "Ada", "Averil", "Joan", "Linnet", "Tilda", "Emma", "Thea", "Winifred", "Avice", "Isolde", "Mabel", "Alys", "Helena", "Gwen", "Juliana", "Merrin",
	"Clemence", "Rosamund", "Sunniva", "Beatrix", "Hester", "Edda", "Ysolt", "Orla", "Petra", "Elspeth", "Philippa", "Clara", "Matilda", "Agnes", "Nell", "Nesta",
]

static func get_age(household: Household) -> String:
	match household.lifecycle_stage:
		"newlywed", "young_family": return YOUNG
		"old_couple": return OLD
	return MATURE

static func get_face(head: String, household: Household) -> String:
	var faces: Array = (WOMEN if DRAWN_AS_WOMEN.has(head.get_slice(" ", 0)) else MEN)[get_age(household)]
	# Founders of the same age are usually numbered one or two apart; this keeps those apart.
	var pick: int = posmod(household.id + household.id / 2, faces.size() * 2)
	return faces[pick % faces.size()] + (MIRRORED if pick >= faces.size() else "")

static func get_town_face(city: City, household: Household) -> String:
	return get_face(FamilyNames.get_head(city, household), household)

# "Young family, 4 people".
static func describe_home(household: Household) -> String:
	return "%s, %d %s" % [UiKit.capital(household.lifecycle_stage.replace("_", " ")) if household.lifecycle_stage != "" else "Family", household.total_population, "person" if household.total_population == 1 else "people"]
