extends SceneTree

# What other towns would buy, in a family's choice of work (OutsideDemand): off it changes nothing; on,
# a good the nation's towns would take is not one too many at home, a good price draws families, and a
# pile no one carries off, or hunger, ends it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_changes_nothing()
	test_a_good_price_draws_families()
	test_a_pile_no_one_takes_ends_it()
	if failure_count > 0:
		push_error("Outside demand validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Outside demand validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "private")
	city.resources["food"] = 5000
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	NationCoin.join(city, 1, kingdom)
	city.nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	city.nation["towns"] = [{"id": 1, "name": "Eastmere", "people": 2000, "days": 4, "stocks": {}}]
	return city

func set_stock(city: City, good: String, part: float) -> void:
	var there: Dictionary = NationTrade.get_towns(city)[0]
	there["stocks"][good] = NationTrade.get_wanted(city, there, good) * part

func test_off_changes_nothing() -> void:
	var city: City = town()
	set_stock(city, "stone_blocks", 0.2)
	var terms: Array = []
	OutsideDemand.add_term(city, "quarry", 1.0, 1.0, terms)
	_check(terms.is_empty() and OutsideDemand.get_enough_part(city, "quarry") == 1.0, "off, the towns' wants don't count")

func test_a_good_price_draws_families() -> void:
	var city: City = town()
	city.set_meta(OutsideDemand.SWITCH, true)
	set_stock(city, "stone_blocks", 0.2)
	var short: Dictionary = OutsideDemand.read(city, "quarry")
	set_stock(city, "stone_blocks", 3.0)
	var full: Dictionary = OutsideDemand.read(city, "quarry")
	_check(float(short["earns"]) > float(full["earns"]), "a town short of stone pays more: %s against %s" % [short, full])
	set_stock(city, "stone_blocks", 0.02)
	var terms: Array = []
	OutsideDemand.add_term(city, "quarry", 1.0, 1.0, terms)
	_check(terms.size() == 1 and float(terms[0]["weight"]) > 0.0 and str(terms[0]["reason"]).contains("Eastmere"), "a good price draws families, and says whose: %s" % [terms])
	_check(OutsideDemand.get_enough_part(city, "quarry") < 0.5, "and a second quarry is not one too many")
	terms = []
	OutsideDemand.add_term(city, "quarry", 1.0, 0.0, terms)
	_check(terms.is_empty(), "with hunger at the door it draws no one")

func test_a_pile_no_one_takes_ends_it() -> void:
	var city: City = town()
	city.set_meta(OutsideDemand.SWITCH, true)
	set_stock(city, "stone_blocks", 0.02)
	city.resources["stone_blocks"] = 100000
	var terms: Array = []
	OutsideDemand.add_term(city, "quarry", 1.0, 1.0, terms)
	_check(terms.is_empty() and OutsideDemand.get_enough_part(city, "quarry") == 1.0, "a pile no one has carried off is no living")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
