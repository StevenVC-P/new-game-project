extends SceneTree

# Founding companies (FoundingCompany): the world offers three of different kinds and the same three each time;
# a company's families share its creed but not all its families do; none has a bonus; the families shown are the
# families founded; a bare City keeps random founders; and the choice survives a save.

const SEEDS: Array[int] = [1, 7, 42, 1009, 77777]

var failure_count: int = 0

func _init() -> void:
	test_catalog()
	test_offers()
	test_families()
	test_town()
	if failure_count > 0:
		push_error("Founding company validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Founding company validation passed.")
	quit()

func test_catalog() -> void:
	for kind_id: String in FoundingCompany.KINDS:
		var kind: Dictionary = FoundingCompany.KINDS[kind_id]
		var shared: Array = [kind["creed"]] + kind["leans"]
		for value: String in shared + kind["callings"]:
			_check(CultureValues.get_category_of(value) != "", "%s: %s is a value" % [kind_id, value])
			_check(not HouseholdCharacter.MIGRATED_VALUES.has(kind["creed"]), "%s: the creed is a value families hold, not a temper" % kind_id)
			for other: String in shared:
				_check(not CultureValues.values_conflict(value, other), "%s: %s and %s can be held together" % [kind_id, value, other])
		_check(kind["callings"].has("soil"), "%s has a family of the soil" % kind_id)
		_check(kind["knows"].size() == FoundingCompany.KNOWN_SKILLS, "%s knows as much as the others" % kind_id)
		for skill: String in kind["knows"]:
			_check(FoundingPreparation.TRADES.has(skill) or MilitarySkill.NAMES.has(skill), "%s: %s can be known" % [kind_id, skill])
		var worth: int = 0
		for good: String in kind["carries"]:
			worth += int(kind["carries"][good]) * int(FoundingCompany.WORTH[good])
		_check(worth == 0, "%s carries goods of equal worth (%d)" % [kind_id, worth])

func test_offers() -> void:
	var seen: Dictionary = {}
	for world_seed: int in range(1, 40):
		var world: WorldMapData = WorldMapData.new()
		world.world_seed = world_seed
		for i in range(4):
			var home: WorldMapData.Settlement = WorldMapData.Settlement.new()
			home.id = i
			home.name = "Home %d" % i
			world.settlements.append(home)
		var offers: Array[Dictionary] = FoundingCompany.get_offers(world)
		_check(offers == FoundingCompany.get_offers(world), "a world offers the same companies each time")
		var roots: Dictionary = {}
		var homes: Dictionary = {}
		for offer: Dictionary in offers:
			roots[FoundingCompany.KINDS[offer["kind"]]["root"]] = true
			homes[offer["home"]] = true
			seen[offer["kind"]] = true
		_check(offers.size() == FoundingCompany.OFFERS and roots.size() == FoundingCompany.OFFERS and homes.size() == FoundingCompany.OFFERS, "three of different kinds, from different homes")
	_check(seen.size() == FoundingCompany.KINDS.size(), "every kind is offered somewhere (%d)" % seen.size())
	_check(FoundingCompany.get_offers(null).size() == FoundingCompany.OFFERS, "a game without a world still offers three")

func test_families() -> void:
	for kind_id: String in FoundingCompany.KINDS:
		var creed: String = FoundingCompany.KINDS[kind_id]["creed"]
		for founding_seed: int in SEEDS:
			var founders: Array[Household] = FoundingPreparation.preview_founders(Vector2i(3, 4), founding_seed)
			var apart: Array[int] = FoundingCompany.shape(founders, {"kind": kind_id}, founding_seed)
			_check(apart.size() == founders.size() / FoundingCompany.APART_ONE_IN, "%s: some joined on the road" % kind_id)
			for household: Household in founders:
				_check(CultureValues.is_valid_profile(household.values), "%s: family %d holds a valid set of values %s" % [kind_id, household.id, str(household.values)])
				_check(CultureValues.has_value(household.values, creed) != apart.has(household.id), "%s: its own families hold its creed, the others don't" % kind_id)
			_check(founders.any(func(h: Household) -> bool: return CultureValues.has_value(h.values, "soil")), "%s: someone farms" % kind_id)

func test_town() -> void:
	var offer: Dictionary = {"kind": "levellers", "home": "Harrow", "kingdom": "Torhed"}
	var plain: City = make_town()
	var city: City = make_town()
	_check(plain.founding_company.is_empty(), "a bare town has no company")
	var shown: Array[Household] = FoundingPreparation.preview_founders(Vector2i(3, 4), 7, offer)
	FoundingCompany.apply(city, offer)
	_check(shown.map(func(h: Household) -> Dictionary: return h.values) == city.households.map(func(h: Household) -> Dictionary: return h.values), "the families shown are the families founded")
	_check(int(city.resources["tools"]) - int(plain.resources["tools"]) == 5 and int(plain.resources["wood"]) - int(city.resources["wood"]) == 13, "its wagons differ as the window says")
	_check(FoundingCompany.describe_wagons(offer).contains("5 more tools") and FoundingCompany.describe_wagons(offer).contains("13 less wood"), FoundingCompany.describe_wagons(offer))
	_check(FoundingCompany.describe_story(offer).begins_with("Levellers from Harrow in Torhed."), FoundingCompany.describe_story(offer))
	var apart: int = int((city.founding_company["apart"] as Array)[0])
	_check(FoundingCompany.describe_family(city, city.get_household_by_id(apart)).contains("on the road"), "a family who joined on the road says so")
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(restored.founding_company == city.founding_company, "the company is saved")
	FoundingCompany.apply(plain, {})
	_check(plain.founding_company.is_empty(), "no company changes nothing")

func make_town() -> City:
	return City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
