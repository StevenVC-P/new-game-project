extends SceneTree

# What goes wrong bites (docs/M1_BALANCE.md, 12): food rots in the open, and lofts and storehouses keep it; a town
# that rose and was beaten pays for two years. A town made bare, as older measures make it, has none of the rot.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_food_rots_in_the_open()
	test_a_leader_builds_for_it()
	test_a_lost_war()
	if failures > 0:
		push_error("What goes wrong validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("What goes wrong validation passed.")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town(whole: bool) -> City:
	var city: City = City.new("Rot Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	if whole:
		WholeWorld.turn_on(city)
	return city

func fill(city: City, food: int) -> void:
	city.resources["food"] = food
	city.food_mix = {"grain": float(food)}

func add_building(city: City, type: String) -> void:
	var building: Building = Building.new()
	building.type = type
	city.buildings.append(building)

func test_food_rots_in_the_open() -> void:
	var bare: City = make_town(false)
	var whole: City = make_town(true)
	fill(bare, 6000)
	fill(whole, 6000)
	var bare_year: float = TownFood.get_expected_loss(bare, 360)
	var whole_year: float = TownFood.get_expected_loss(whole, 360)
	_check(bare_year < 700.0, "bare, a year takes a tenth: %.0f" % bare_year)
	_check(whole_year > 2000.0, "in the whole world a heap in the open loses a third or more: %.0f" % whole_year)
	_check(TownFood.is_rotting(whole) and not TownFood.is_rotting(bare), "and the town is told")
	_check(TownFood.get_cards(whole).size() == 1, "in a card")
	for _one: int in range(4):
		add_building(whole, Building.BUILDING_STOREHOUSE)
	var roofed_year: float = TownFood.get_expected_loss(whole, 360)
	_check(roofed_year < whole_year * 0.35, "roofs keep it: %.0f against %.0f" % [roofed_year, whole_year])
	_check(not TownFood.is_rotting(whole), "and nothing more is said")
	var small: City = make_town(true)
	fill(small, 100)
	add_building(small, Building.BUILDING_HOUSE)
	add_building(small, Building.BUILDING_HOUSE)
	add_building(small, Building.BUILDING_HOUSE)
	_check(TownFood.get_open_share(small) == 0.0, "what families keep in their lofts is dry")
	var before: float = TownFood.get_mix_total(whole)
	TownFood.advance_day(whole)
	_check(TownFood.get_mix_total(whole) < before, "and what rots is gone")

func test_a_leader_builds_for_it() -> void:
	var city: City = make_town(true)
	fill(city, 6000)
	_check(TownRule.get_works(city, {"works": [], "heeds": true}) == [Building.BUILDING_STOREHOUSE], "one who heeds has a storehouse built")
	_check(TownRule.get_works(city, {"works": [], "heeds": false}).is_empty(), "one who doesn't lets it rot")

func test_a_lost_war() -> void:
	var city: City = make_town(true)
	city.defense.front = {"unrest": 0.0, "siege": {"by": 3, "name": "Sudao", "relief": 0, "rising": true, "conduct": "plunder", "founding": true}, "founding": "silver"}
	fill(city, 5000)
	var trust: float = get_trust(city)
	TownFront.end_siege(city, false, true)
	_check(LostWar.is_quartered(city) and LostWar.get_men(city) >= 2, "soldiers stay")
	_check(get_trust(city) < trust - 0.4 * city.households.size(), "and families remember who led them into it: %.1f from %.1f" % [get_trust(city), trust])
	_check(OwnNation.get_bar(city) != "", "nobody rises while they are there")
	_check(LostWar.get_cards(city).size() == 1, "a card says what they cost")
	var food: int = int(city.resources["food"])
	LostWar.advance_month(city)
	_check(food - int(city.resources["food"]) == LostWar.get_food_a_month(LostWar.get_men(city)), "they eat what the card says")
	city.construction.day += EconomyBalance.WAR_QUARTERED_DAYS
	LostWar.advance_month(city)
	_check(not LostWar.is_quartered(city), "and they leave")

func get_trust(city: City) -> float:
	var total: float = 0.0
	for household: Household in city.households:
		total += household.trust + household.trust_progress
	return total
