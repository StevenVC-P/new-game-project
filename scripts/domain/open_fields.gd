class_name OpenFields
extends RefCounted

# Whether another family could live off the land here: the best open ground for a farm, and how many people it would feed.
# A newcomer's card said only that the town's work feeds fewer than live in it, so a sensible player turned away four
# families in five, some of whom would have fed themselves and others besides (docs/M1_BALANCE.md, section 10).

# Kept for the day and what stands, since a card asks for it each time it is drawn. It is worked out again after a load.
const KEPT: String = "open_field"

# {"tile", "feeds": people, by a whole family's hands}, or {} where no ground near is worth a farm.
static func look(city: City) -> Dictionary:
	# A town yet to live its first day has no stockpile, and looking for ground would set one down.
	if city.local_map.is_empty() or city.logistics.stockpile_tile.x < 0:
		return {}
	var stamp: Array = [city.construction.day, city.buildings.size(), city.construction.projects.size(), city.get_total_population()]
	var kept: Array = city._notes.get(KEPT, [[], {}])
	if kept[0] == stamp:
		return kept[1]
	var found: Dictionary = {}
	var tile: Vector2i = FamilyInitiative.search_site(city, Building.BUILDING_FARM, city.logistics.stockpile_tile, 0.0)
	if tile.x >= 0:
		var a_head: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population()))) / maxf(1.0, float(city.get_total_population()))
		var brings: float = float(city.get_base_building_output_amount(Building.BUILDING_FARM)) * city.land.get_fertility_at(tile, city.construction.get_size(Building.BUILDING_FARM))
		found = {"tile": tile, "feeds": brings / a_head}
	city._notes[KEPT] = [stamp, found]
	return found

# How many people this family would feed from it, by its own hands.
static func feeds(city: City, family: Household) -> int:
	return floori(float(look(city).get("feeds", 0.0)) * city.get_family_labor_factor(family))

# For a family's card, where the town doesn't feed itself; "" where it does.
static func get_line(city: City, family: Household) -> String:
	if FamilyInitiative.get_food_ratio(city) >= 1.0 or city.logistics.stockpile_tile.x < 0:
		return ""
	var fed: int = feeds(city, family)
	if fed <= 0:
		return "No open ground near is worth another farm."
	return "There is open ground for a farm that would feed about %d. %s" % [fed, "Working it, they would feed themselves and others." if fed > family.total_population else "It would not feed all of them."]
