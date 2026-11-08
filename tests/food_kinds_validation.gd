extends SceneTree

# Kinds of food (sprint S10, master roadmap Phase 2; TownFood): each workplace's food is of its kind;
# the store's make-up follows what it holds, food leaving it going most perishable first; each kind
# spoils at its own rate, grain slowly and dried fish and game fastest; spoiled food leaves owners'
# shares alike; families count the coming spoiling in what the town will use; the make-up is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_kinds_follow_the_workplace()
	test_what_leaves_goes_perishable_first()
	test_kinds_keep_differently()
	test_owners_lose_alike()
	test_families_count_the_spoiling()
	test_the_mix_is_saved()
	if failure_count > 0:
		push_error("Food kinds validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Food kinds validation passed.")
	quit()

func store(food: Dictionary) -> City:
	var city: City = City.new("Larder Town", Vector2(20, 20), City.ROLE_PLAYER, 0)
	var total: int = 0
	for kind: String in food:
		city.food_mix[kind] = float(food[kind])
		total += int(food[kind])
	city.resources["food"] = total
	return city

func test_kinds_follow_the_workplace() -> void:
	_check(TownFood.kind_of("farm") == "grain" and TownFood.kind_of("forager_garden") == "vegetables", "fields give grain, gardens vegetables")
	_check(TownFood.kind_of("fish_weir") == "fish" and TownFood.kind_of("fisher") == "fish" and TownFood.kind_of("snare_line") == "game" and TownFood.kind_of("hunter") == "game", "water gives fish and woods game, by hand or in a proper workplace")
	var city: City = store({})
	city.resources["food"] = 7
	TownFood.note_made(city, Building.new(-1, "fish_weir"), 7)
	_check(is_equal_approx(float(city.food_mix["fish"]), 7.0), "a catch joins the store as fish")

func test_what_leaves_goes_perishable_first() -> void:
	var city: City = store({"grain": 100, "vegetables": 50, "fish": 30})
	city.resources["food"] = 140
	TownFood.reconcile(city)
	_check(is_equal_approx(float(city.food_mix["fish"]), 0.0) and is_equal_approx(float(city.food_mix["vegetables"]), 40.0) and is_equal_approx(float(city.food_mix["grain"]), 100.0), "eaten food goes fish, then vegetables, then grain: %s" % str(city.food_mix))
	city.resources["food"] = 160
	TownFood.reconcile(city)
	_check(is_equal_approx(float(city.food_mix["grain"]), 120.0), "food from elsewhere counts as grain")

func test_kinds_keep_differently() -> void:
	var grain: City = store({"grain": 1000})
	var fish: City = store({"fish": 1000})
	for _day in range(360):
		TownFood.advance_day(grain)
		TownFood.advance_day(fish)
	print("[FOOD] after a year in store: grain %d of 1000, fish %d of 1000" % [int(grain.resources["food"]), int(fish.resources["food"])])
	_check(int(grain.resources["food"]) > 880 and int(grain.resources["food"]) < 920, "grain keeps about nine-tenths a year (%d)" % int(grain.resources["food"]))
	_check(int(fish.resources["food"]) < 150, "dried fish mostly spoils within a year (%d)" % int(fish.resources["food"]))
	_check(grain.food_spoiled == 1000 - int(grain.resources["food"]) and int(fish.resources.get("food", 0)) + fish.food_spoiled == 1000, "every unit lost is counted as spoiled")

func test_owners_lose_alike() -> void:
	var city: City = ConstructionTest.make_city()
	TownCompact.set_preset(city, "private")
	city.resources["food"] = 1000
	city.food_mix = {"fish": 1000.0}
	var owner: Household = city.households[0]
	TownLedger.set_share(owner, "food", 500)
	for _day in range(30):
		TownFood.advance_day(city)
	var share: int = TownLedger.get_share(owner, "food")
	_check(share < 500 and absf(float(share) / 500.0 - float(city.resources["food"]) / 1000.0) < 0.02, "a family's own food spoils as the store's does (%d of 500, store %d of 1000)" % [share, int(city.resources["food"])])

func test_families_count_the_spoiling() -> void:
	var city: City = ConstructionTest.make_city()
	city.food_mix = {"fish": float(city.resources["food"])}
	var with_fish: float = FamilyInitiative.get_use(city, "food", 90)
	city.food_mix = {"grain": float(city.resources["food"])}
	var with_grain: float = FamilyInitiative.get_use(city, "food", 90)
	_check(with_fish > with_grain and with_grain > float(city.get_food_consumption_for_population(city.get_total_population())) * 90.0, "a store of fish will lose more by spoiling than one of grain, and both count it (%.0f, %.0f)" % [with_fish, with_grain])

func test_the_mix_is_saved() -> void:
	var city: City = ConstructionTest.make_city()
	city.food_mix = {"grain": 120.5, "fish": 3.25}
	city.food_spoil_owed = 0.4
	var restored: City = GameState.restore_city(GameState.capture_city(city))
	_check(restored.food_mix == city.food_mix and is_equal_approx(restored.food_spoil_owed, 0.4), "the store's make-up survives a save")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
