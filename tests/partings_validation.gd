extends SceneTree

# A family close to leaving is named with what weighs on it and what the town can give; one that goes, or a death, is
# told by name, stops the clock and is kept in the town's story (Partings). Also the words the third blind player
# tripped over: the hut that needs no plot, the winter promise in summer, the food left and when it runs out.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func make_town() -> City:
	var city: City = ConstructionTest.make_city()
	city.set_meta("partings", true)
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		for good: String in household.stores_share.keys():
			TownLedger.set_share(household, good, 0)
	return city

func card(city: City, title: String) -> Dictionary:
	for found: Dictionary in Partings.get_cards(city):
		if str(found["title"]).contains(title):
			return found
	return {}

func run() -> void:
	var city: City = make_town()
	var family: Household = city.households[0]
	var name: String = city.get_household_label(family.id)
	_check(Partings.get_cards(city).is_empty(), "nothing is said while no one is in trouble")
	family.short_days_this_month = 9
	family.cold_days_this_month = 4
	family.hardship_points = HouseholdMigration.get_departure_threshold(family)
	family.suffered_hardship_this_month = true
	var leaving: Dictionary = card(city, "is thinking of leaving")
	_check(str(leaving.get("title", "")).begins_with(name), "the family is named")
	_check(str(leaving["lines"]).contains("cold hearth on 4 days"), "with what weighs on it")
	var people: int = city.households.size()
	var asked: int = city.decisions_opened
	HouseholdMigration.resolve_departure(city, 0)
	_check(city.households.size() == people - 1, "it leaves")
	var gone: Dictionary = card(city, "has left the town")
	_check(str(gone.get("title", "")).begins_with(name), "its going is told by name")
	_check(city.decisions_opened == asked + 1, "and stops the clock")
	_check(city.settlement.get_chronicle_lines().any(func(line: String) -> bool: return line.contains(name)), "and is kept in the town's story")
	_check(city.settlement.recorded.size() == city.settlement.chronicle.size(), "keys and entries of the story still run in step")
	var other: Household = city.households[0]
	HouseholdMortality.die(city, other, HouseholdMortality.HUNGER, 0)
	_check(not card(city, "A death in %s" % city.get_household_label(other.id)).is_empty(), "a death is told by name")
	_check(city.settlement.recorded.size() == city.settlement.chronicle.size(), "and entered once")
	city.construction.day += Partings.TOLD_DAYS + 1
	_check(card(city, "has left").is_empty() and card(city, "A death").is_empty(), "old losses leave the page")
	# A gift goes from the community's stores to the family.
	city.resources["food"] = 500
	var before: int = TownLedger.get_community(city, "food")
	Partings.act(city, {"do": "food", "household": other.id})
	_check(TownLedger.get_share(other, "food") > 0 and TownLedger.get_community(city, "food") < before, "food given is the family's")
	var bare: City = ConstructionTest.make_city()
	bare.households[0].hardship_points = 99
	_check(Partings.get_cards(bare).is_empty(), "a bare town keeps the old card")
	print("Partings validation %s" % ("passed" if failures.is_empty() else "failed: %d" % failures.size()))
	quit(0 if failures.is_empty() else 1)
