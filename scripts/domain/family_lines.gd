class_name FamilyLines
extends RefCounted

# Every home a town has had, and whose child it was (docs/CULTURE_AND_VALUES_MODEL.md, Family lines). A home that dies out
# or moves away leaves its place in the line behind it, so a family in the town's sixtieth year can be followed back to
# the one that came with the founders.
#
# Kept in City.record["homes"], {home's id: [line, parent, other parent, generation, day it began, day it was gone or -1]},
# while the town keeps a record (TownRecord). Names are worked out from the ids (FamilyNames), so none are kept. Looked
# over once a month, so a home that came and went within one was never here. When there are too many, those longest
# gone that no one here descends from are forgotten.

const KEY: String = "homes"
const LINE: int = 0
const PARENT: int = 1
const OTHER: int = 2
const GENERATION: int = 3
const BEGAN: int = 4
const GONE: int = 5
const FULL: int = 3000

static func is_on(city: City) -> bool:
	return TownRecord.is_on(city)

static func get_homes(city: City) -> Dictionary:
	return city.record.get(KEY, {})

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	if not city.record.has(KEY):
		city.record[KEY] = {}
	var homes: Dictionary = city.record[KEY]
	var today: int = city.construction.day
	var here: Dictionary = {}
	for household: Household in city.households:
		here[household.id] = true
		if not homes.has(household.id):
			homes[household.id] = [city.get_lineage_origin_id(household), household.parent_household_id, household.second_parent_household_id, household.generation, today, -1]
	for id: int in homes:
		if int(homes[id][GONE]) < 0 and not here.has(id):
			homes[id][GONE] = today
	if homes.size() > FULL:
		forget(homes)

static func forget(homes: Dictionary) -> void:
	var needed: Dictionary = {}
	for id: int in homes:
		if int(homes[id][GONE]) < 0:
			var at: int = id
			while homes.has(at) and not needed.has(at):
				needed[at] = true
				at = int(homes[at][PARENT])
	var gone: Array = homes.keys().filter(func(id: int) -> bool: return not needed.has(id))
	gone.sort_custom(func(a: int, b: int) -> bool: return int(homes[a][GONE]) < int(homes[b][GONE]) or homes[a][GONE] == homes[b][GONE] and a < b)
	for id: int in gone.slice(0, homes.size() - FULL * 3 / 4):
		homes.erase(id)

static func name_home(city: City, id: int) -> String:
	var homes: Dictionary = get_homes(city)
	var line: int = int(homes[id][LINE]) if homes.has(id) else id
	return "%s %s" % [FamilyNames.pick(FamilyNames.HEADS, city, id, "head"), FamilyNames.pick(FamilyNames.LINEAGES, city, line, "lineage")]

# The homes it comes of, its parent first and the first of the line last.
static func get_forebears(city: City, id: int) -> Array[int]:
	var homes: Dictionary = get_homes(city)
	var found: Array[int] = []
	var at: int = int(homes[id][PARENT]) if homes.has(id) else -1
	while at >= 0 and not found.has(at):
		found.append(at)
		at = int(homes[at][PARENT]) if homes.has(at) else -1
	return found

static func get_children(city: City, id: int) -> Array[int]:
	var homes: Dictionary = get_homes(city)
	var found: Array[int] = []
	for child: int in homes:
		if int(homes[child][PARENT]) == id or int(homes[child][OTHER]) == id:
			found.append(child)
	return found

static func is_founder(city: City, id: int) -> bool:
	var homes: Dictionary = get_homes(city)
	return homes.has(id) and int(homes[id][BEGAN]) <= Calendar.DAYS_PER_MONTH + 1 and int(homes[id][PARENT]) < 0 and not TakenTown.is_lived(city)

# How long a line has been here, and how many homes it has had.
static func describe_line(city: City, line: int) -> String:
	var homes: Dictionary = get_homes(city)
	var all: Array = homes.keys().filter(func(id: int) -> bool: return int(homes[id][LINE]) == line)
	if all.size() < 2:
		return ""
	var deepest: int = all.reduce(func(most: int, id: int) -> int: return maxi(most, int(homes[id][GENERATION])), 0)
	return "%s homes in %d generations." % [TakenTown.format_people(all.size()), deepest + 1]

# For a family's own card.
static func get_card_lines(city: City, household: Household) -> Array[String]:
	var lines: Array[String] = []
	if not get_homes(city).has(household.id):
		return lines
	var forebears: Array[int] = get_forebears(city, household.id)
	if not forebears.is_empty():
		var first: int = forebears.back()
		var words: String = "Child of %s" % name_home(city, forebears[0])
		if forebears.size() == 2:
			words += ", child of %s" % name_home(city, first)
		elif forebears.size() > 2:
			words += ", and back through %d more to %s" % [forebears.size() - 2, name_home(city, first)]
		lines.append(words + (", who came with the founders." if is_founder(city, first) else "."))
		var other: int = int(get_homes(city)[household.id][OTHER])
		if other >= 0:
			lines.append("On the other side, of %s." % name_home(city, other))
	elif is_founder(city, household.id):
		lines.append("It came with the founders.")
	# As people there would say when: "in the year of the fire", where that year has a name.
	var when: String = YearNames.tell_when(city, int(get_homes(city)[household.id][BEGAN]))
	if when != "" and not is_founder(city, household.id):
		lines.append(("It set up house %s." if not forebears.is_empty() else "It came to the town %s.") % when)
	var children: Array[int] = get_children(city, household.id)
	if not children.is_empty():
		var named: Array = children.slice(0, 4).map(func(id: int) -> String: return name_home(city, id) + ("" if int(get_homes(city)[id][GONE]) < 0 else " (gone)"))
		lines.append("Its children's homes: %s%s." % [", ".join(named), " and %d more" % (children.size() - 4) if children.size() > 4 else ""])
	return lines
