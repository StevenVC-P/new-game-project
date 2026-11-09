extends SceneTree

# Founding preparation and keeping a family at its work (docs/FOUNDING_AND_LEADERSHIP.md, owner
# 2026-11-09): the families shown before founding are the ones who found the town; a prepared family
# knows its trade and weighs it as a calling; a family the town keeps at its work eats first in a
# shortage and weighs that support while the store holds food; both are saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_preview_matches_founding()
	test_preparation()
	test_kept_fed_first()
	test_kept_pull()
	test_saves()
	if failure_count > 0:
		push_error("Founding and leadership validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Founding and leadership validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = 50
	return city

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	household.work_since = city.construction.day
	return building

func has_reason(terms: Array, text: String) -> bool:
	return terms.any(func(t: Dictionary) -> bool: return str(t["reason"]).contains(text))

func test_preview_matches_founding() -> void:
	var tile: Vector2i = Vector2i(12, 9)
	var founders: Array[Household] = FoundingPreparation.preview_founders(tile, 4242)
	var city: City = City.new("Player Town", Vector2(tile), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 4242)
	_check(founders.size() == city.households.size() and founders.size() == EconomyBalance.FOUNDING_FAMILIES, "the preview shows every founding family")
	var same: bool = true
	for i in range(founders.size()):
		same = same and founders[i].id == city.households[i].id and founders[i].values == city.households[i].values and founders[i].lifecycle_stage == city.households[i].lifecycle_stage
	_check(same, "the families prepared are the families who found the town")
	_check(FoundingPreparation.describe_family(founders[0]).contains("called to"), "a founder is described by its stage and calling")
	_check(FoundingPreparation.next_choice("") == FoundingPreparation.TRADES[0] and FoundingPreparation.next_choice(FoundingPreparation.TRADES[-1]) == "", "the trade button cycles through every trade and back to the family's own choice")

func test_preparation() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	FoundingPreparation.apply(city, {household.id: "toolmaker", city.households[1].id: "nonsense"})
	_check(household.prepared_trade == "toolmaker" and household.family_trade == "toolmaking", "a prepared family takes the trade as its own")
	_check(city.households[1].prepared_trade == "", "an unknown trade is ignored")
	HouseholdEconomy.ensure_seeded(city, household)
	_check(HouseholdEconomy.get_level(household, "toolmaker") >= HouseholdEconomy.ESTABLISHED, "it starts established in its trade, seeded or not")
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, "toolmaker")
	_check(has_reason(desire["terms"], "it came prepared for this work"), "it weighs the trade it came prepared for")
	var other: Dictionary = FamilyInitiative.get_work_desire(city, household, "farm")
	_check(not has_reason(other["terms"], "it came prepared"), "and no other")

func test_kept_fed_first() -> void:
	var city: City = town()
	var x: int = 14
	for household: Household in city.households:
		give(city, household, "farm", Vector2i(x, 4))
		x += 4
	var kept: Household = city.households[0]
	KeptAtWork.set_kept(kept, true)
	var from_store: Dictionary = {}
	for household: Household in city.households:
		from_store[household.id] = 2.0
	var shares: Dictionary = KeptAtWork.get_fed_shares(city, from_store, 3.0)
	_check(is_equal_approx(float(shares[kept.id]), 1.0), "a kept family is fed in full first")
	_check(is_equal_approx(float(shares[city.households[1].id]), 1.0 / float(2 * (city.households.size() - 1))), "the others share what is left alike")
	var starved: Dictionary = KeptAtWork.get_fed_shares(city, from_store, 1.0)
	_check(is_equal_approx(float(starved[kept.id]), 0.5) and is_zero_approx(float(starved[city.households[1].id])), "below its need, only the kept family eats")
	# A real day short of food: the kept family is not short, others are.
	city.resources["food"] = 3
	for household: Household in city.households:
		household.larder = 0.0
	HouseholdEconomy.feed(city, city.get_food_consumption_for_population(city.get_total_population()))
	_check(not kept.short_today and city.households[1].short_today, "in a shortage the kept family eats and the others go short")

func test_kept_pull() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	var holding: Building = give(city, household, "toolmaker", Vector2i(14, 4))
	_check(not has_reason(FamilyInitiative.get_work_desire(city, household, "toolmaker", holding)["terms"], "the town keeps it"), "no pull before the player keeps it")
	KeptAtWork.set_kept(household, true)
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, household, "toolmaker", holding)
	_check(has_reason(desire["terms"], "the town keeps it at this work"), "a kept family weighs the town's support for staying")
	_check(not has_reason(FamilyInitiative.get_work_desire(city, household, "farm", holding)["terms"], "the town keeps it"), "but not for other work")
	city.resources["food"] = 0
	_check(has_reason(FamilyInitiative.get_work_desire(city, household, "toolmaker", holding)["terms"], "the store is empty"), "with the store empty, the support is only a promise")
	_check(SidebarFamiliesPage.get_detail_buttons(city, household).any(func(b: Dictionary) -> bool: return str(b["text"]).begins_with("Kept at its work")), "the family's card offers the choice")

func test_saves() -> void:
	var city: City = town()
	FoundingPreparation.apply(city, {city.households[0].id: "woodcutter"})
	KeptAtWork.set_kept(city.households[1], true)
	var saved: Dictionary = GameState.capture_city(city)
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(saved)))
	_check(GameState.capture_city(loaded) == saved, "a prepared town with a kept family comes back exactly")
	_check(loaded.households[0].prepared_trade == "woodcutter" and loaded.households[1].kept_at_work, "its preparation and kept family are kept")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
