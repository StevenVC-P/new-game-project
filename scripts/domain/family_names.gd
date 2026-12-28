class_name FamilyNames
extends RefCounted

# What a family is called: "Edda Harrow", for the one who heads the home and the lineage it comes of. Families of one
# lineage share its name, so a town's great families can be told by it. Worked out from the town's founding seed and
# the family's ids, so nothing is saved; both lists' lengths are prime, so no two lineages, and no two homes, share
# a name until a town has seen more of them than the list holds. The lists are out of order on purpose: neighbours
# in one can be neighbours in a town.

const LINEAGES: Array[String] = [
	"Greenhill", "Stark", "Dale", "Marlow", "Radley", "Nash", "Blackwood", "Vale", "Kestrel", "Sedge", "Heath", "Harrow", "Moss", "Milburn", "Selwyn", "Thorne",
	"Pryor", "Rydal", "Hollis", "Ashdown", "Quarrel", "Hazel", "Fuller", "Redfern", "Weir", "Hale", "Crane", "Fernley", "Ingram", "Warren", "Kirkby", "Fairley",
	"Tarn", "Elder", "Linden", "Birch", "Garrick", "Westlake", "Wren", "Leigh", "Coldwell", "Winter", "Glover", "Yarrow", "Webb", "Harper", "Rushton", "Sorrel",
	"Wilder", "Ellwood", "Gale", "Greaves", "Marsh", "Halloway", "Shepley", "Lyle", "Ivey", "Hedley", "Wolfe", "Stead", "Rook", "Yewdale", "Ramsey", "Lockwood",
	"Loft", "Hawthorn", "Tolley", "Mercer", "Finch", "Swale", "Wainwright", "Turnbull", "Willow", "Hurst", "Fenner", "Ridley", "Sterling", "Cotter", "Farrow",
	"Shaw", "Hartley", "Stroud", "Thatcher", "Norwood", "Dunmore", "Walden", "Hardwick", "Darrow", "Orchard", "Bramley", "Thackeray", "Hobb", "Yates", "Tanner",
	"Padley", "Tilden", "Wick", "Teasel", "Reeve", "Forrest", "Croft", "Otley", "Whitlock", "Langley", "Oakes", "Weaver", "Garth", "Chandler", "Lambert",
	"Larkin", "Coombe", "Bracken", "Flint", "Merrow", "Carden", "Pike", "Holt", "Copley", "Netherby", "Underhill", "Clay", "Brook", "Rowan", "Kemp", "Eastley",
	"Wychwood", "Hayward"
]
const HEADS: Array[String] = [
	"Anselm", "Hal", "Barnaby", "Freya", "Oswin", "Odette", "Perrin", "Annis", "Sabine", "Rhys", "Ruth", "Marget", "Hob", "Bess", "Colm", "Alaric", "Ralf",
	"Cecily", "Rowena", "Roland", "Hilda", "Lettice", "Greta", "Maud", "Gareth", "Ingrid", "Cuthbert", "Lucan", "Stig", "Adam", "Gilbert", "Edith", "Dorothy",
	"Sibyl", "Ada", "Wat", "Averil", "Joan", "Godric", "Linnet", "Tilda", "Emma", "Thea", "Winifred", "Avice", "Isolde", "Mabel", "Martin", "Alys", "Rafe",
	"Helena", "Gwen", "Osbert", "Garrett", "Juliana", "Osric", "Kester", "Aldous", "Tam", "Ivo", "Merrin", "Clemence", "Rosamund", "Sunniva", "Beatrix", "Bertram",
	"Eskil", "Hester", "Edda", "Ysolt", "Hugh", "Wilf", "Orla", "Bram", "Jasper", "Petra", "Conrad", "Elspeth", "Fulk", "Edmund", "Piers", "Philippa", "Jory",
	"Emrys", "Clara", "Ned", "Walter", "Tobin", "Dunstan", "Matilda", "Simon", "Leofric", "Corin", "Agnes", "Miles", "Nell", "Nesta"
]

static func pick(names: Array[String], city: City, id: int, salt: String) -> String:
	if city.carried_names.is_empty():
		return pick_at(names, city.founding_seed, city.tile, id, salt)
	# A town founded from another: its settlers keep their names, and no one else is given one of those.
	var carried: Dictionary = city.carried_names.get(salt, {})
	if carried.has(id):
		return carried[id]
	var taken: Array = carried.values()
	var name: String = pick_at(names, city.founding_seed, city.tile, id, salt)
	for step: int in range(1, names.size()):
		if not taken.has(name):
			break
		name = pick_at(names, city.founding_seed, city.tile, id + names.size() / 2 + step, salt)
	return name

static func pick_at(names: Array[String], founding_seed: int, tile: Vector2, id: int, salt: String) -> String:
	var start: int = absi(hash([founding_seed, int(tile.x), int(tile.y), salt]))
	var stride: int = 1 + absi(hash([salt, int(tile.y), int(tile.x), founding_seed])) % (names.size() - 1)
	return names[posmod(start + id * stride, names.size())]

# The lineage's name: "Harrow".
static func get_lineage(city: City, household: Household) -> String:
	return pick(LINEAGES, city, city.get_lineage_origin_id(household), "lineage")

static func get_head(city: City, household: Household) -> String:
	return pick(HEADS, city, household.id, "head")

static func get_full(city: City, household: Household) -> String:
	return "%s %s" % [get_head(city, household), get_lineage(city, household)]

# What a founding family will be called in the town founded at this tile from this seed, before there is a town.
static func get_founder(founding_seed: int, tile: Vector2, id: int) -> String:
	return "%s %s" % [pick_at(HEADS, founding_seed, tile, id, "head"), pick_at(LINEAGES, founding_seed, tile, id, "lineage")]
