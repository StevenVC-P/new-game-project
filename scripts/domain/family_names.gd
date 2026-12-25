class_name FamilyNames
extends RefCounted

# What a family is called: "Edda Harrow", for the one who heads the home and the lineage it comes of. Families of one
# lineage share its name, so a town's great families can be told by it. Worked out from the town's founding seed and
# the family's ids, so nothing is saved; both lists' lengths are prime, so no two lineages, and no two homes, share
# a name until a town has seen more of them than the list holds.

const LINEAGES: Array[String] = [
	"Harrow", "Ashdown", "Birch", "Blackwood", "Bracken", "Bramley", "Brook", "Carden", "Chandler", "Clay", "Coldwell", "Coombe", "Copley", "Cotter", "Crane",
	"Croft", "Dale", "Darrow", "Dunmore", "Eastley", "Elder", "Ellwood", "Fairley", "Farrow", "Fenner", "Fernley", "Finch", "Flint", "Forrest", "Fuller",
	"Garth", "Gale", "Glover", "Greaves", "Greenhill", "Hale", "Halloway", "Hardwick", "Harper", "Hartley", "Hawthorn", "Hayward", "Hazel", "Heath", "Hedley",
	"Hollis", "Holt", "Hurst", "Ingram", "Ivey", "Kemp", "Kestrel", "Kirkby", "Lambert", "Langley", "Larkin", "Leigh", "Linden", "Lockwood", "Loft", "Lyle",
	"Marsh", "Marlow", "Mercer", "Merrow", "Milburn", "Moss", "Nash", "Netherby", "Norwood", "Oakes", "Orchard", "Otley", "Padley", "Pike", "Pryor", "Quarrel",
	"Radley", "Ramsey", "Redfern", "Reeve", "Ridley", "Rook", "Rowan", "Rushton", "Rydal", "Sedge", "Selwyn", "Shaw", "Shepley", "Sorrel", "Stark", "Stead",
	"Sterling", "Stroud", "Swale", "Tanner", "Tarn", "Teasel", "Thackeray", "Thatcher", "Thorne", "Tilden", "Tolley", "Turnbull", "Underhill", "Vale", "Wainwright",
	"Walden", "Warren", "Weaver", "Webb", "Weir", "Westlake", "Whitlock", "Wick", "Wilder", "Willow", "Winter", "Wolfe", "Wren", "Wychwood", "Yarrow", "Yates",
	"Yewdale", "Hobb", "Garrick"
]
const HEADS: Array[String] = [
	"Edda", "Bram", "Maud", "Osric", "Linnet", "Hal", "Isolde", "Wat", "Rowena", "Perrin", "Agnes", "Cuthbert", "Tilda", "Godric", "Bess", "Alaric", "Sunniva",
	"Tobin", "Hester", "Edmund", "Marget", "Corin", "Elspeth", "Wilf", "Odette", "Rafe", "Cecily", "Anselm", "Joan", "Piers", "Avice", "Gareth", "Merrin",
	"Hugh", "Sabine", "Dunstan", "Ysolt", "Ralf", "Annis", "Ivo", "Beatrix", "Tam", "Lettice", "Aldous", "Rosamund", "Jory", "Thea", "Bertram", "Philippa",
	"Garrett", "Nesta", "Simon", "Hilda", "Emrys", "Clemence", "Walter", "Mabel", "Leofric", "Sibyl", "Adam", "Greta", "Roland", "Orla", "Miles", "Winifred",
	"Kester", "Alys", "Gilbert", "Edith", "Rhys", "Matilda", "Oswin", "Freya", "Colm", "Juliana", "Jasper", "Ingrid", "Barnaby", "Averil", "Conrad", "Petra",
	"Martin", "Dorothy", "Eskil", "Helena", "Lucan", "Emma", "Stig", "Clara", "Ned", "Gwen", "Osbert", "Ada", "Fulk", "Ruth", "Hob", "Nell"
]

static func pick(names: Array[String], city: City, id: int, salt: String) -> String:
	var start: int = absi(hash([city.founding_seed, int(city.tile.x), int(city.tile.y), salt]))
	var stride: int = 1 + absi(hash([salt, int(city.tile.y), int(city.tile.x), city.founding_seed])) % (names.size() - 1)
	return names[posmod(start + id * stride, names.size())]

# The lineage's name: "Harrow".
static func get_lineage(city: City, household: Household) -> String:
	return pick(LINEAGES, city, city.get_lineage_origin_id(household), "lineage")

static func get_head(city: City, household: Household) -> String:
	return pick(HEADS, city, household.id, "head")

static func get_full(city: City, household: Household) -> String:
	return "%s %s" % [get_head(city, household), get_lineage(city, household)]
