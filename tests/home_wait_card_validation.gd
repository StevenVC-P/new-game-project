extends SceneTree

# The "Young families have no home to start in" card (Player Agency, 2026-11-08): a new family forms
# only into an empty house, and families build homes only on land set aside for them. When grown
# children have waited past their culture's delay and no house stands empty, the town says so and
# offers the residential land tool when room has run short; with an empty house there is no card.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TITLE: String = "Young families have no home to start in"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	var household: Household = city.households[0]
	household.adult_children = 1
	household.family_formation_wait_months = CultureEffects.get_family_formation_delay_months(household.values) + 1
	for other: Household in city.households:
		other.housing_status = Household.RESIDENCE_HOUSED
	city.resources["unsheltered_population"] = 0
	var card: Dictionary = find(city)
	var has_empty: bool = city.find_empty_house_building_id() >= 0
	_check(not has_empty, "the test town has no empty house")
	_check(not card.is_empty(), "with no empty house, a grown child waiting shows the card")
	if not card.is_empty():
		_check(str(card["lines"][0]).contains("1 grown child is ready"), "it says who waits: %s" % str(card["lines"]))
		_check(SidebarOverviewPage.get_families_waiting_for_a_home(city) == 1, "one family waits")
		var offers_land: bool = (card["buttons"] as Array).any(func(b: Dictionary) -> bool: return str(b.get("action", {}).get("tool", "")) == HomeSites.TOOL_LAND)
		_check(offers_land == (HomeSites.count_room(city) < 3), "it offers residential land only when room has run short")
	household.family_formation_wait_months = 0
	_check(find(city).is_empty(), "a child not yet past the wait shows no card")
	var house: Building = Building.new(-1, "house", Vector2i(40, 30), Vector2i(2, 2))
	city.add_building(house)
	household.family_formation_wait_months = 99
	if city.find_empty_house_building_id() >= 0:
		_check(find(city).is_empty(), "with an empty house the family can form: no card")
	if failure_count > 0:
		push_error("Home wait card validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Home wait card validation passed.")
	quit()

func find(city: City) -> Dictionary:
	for card: Dictionary in SidebarOverviewPage.get_attention(city):
		if str(card["title"]) == TITLE:
			return card
	return {}

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
