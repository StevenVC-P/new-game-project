extends SceneTree

# The tools outlook (TOOLW slice 1; docs/sprint/briefs/TOOLW_tools_wall.md, "How it works" 1): a pure
# reader of "tools hold N months", the monthly balance and what one toolmaker keeps. Hand-built towns:
# a deficit town reads short, a surplus town does not, and a winter with no spare wood counts no
# winter making. Reading changes no saved state, and a reference town played with a read every day
# keeps its pinned fingerprint.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_deficit_town_reads_short()
	test_surplus_town_keeps_up()
	test_winter_counts_no_making_without_wood()
	test_per_maker()
	test_reading_changes_nothing()
	test_reference_town_unchanged_by_reading()
	if failure_count > 0:
		push_error("Tool outlook validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Tool outlook validation passed.")
	quit()

# farms: how many farms the town keeps (every farm draws upkeep tools; only the first six are worked,
# the rest stand unworked, which still draws upkeep). toolmakers: worked toolmaking workplaces.
func town(farms: int, toolmakers: int, tools: int, wood: int) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	SprintDefaults.turn_all_off(city)
	city.resources["tools"] = tools
	city.resources["wood"] = wood
	city.resources["food"] = 5000
	TownCompact.set_preset(city, "shared")
	var next_household: int = 0
	for i in range(toolmakers):
		place(city, Building.BUILDING_TOOLMAKER, Vector2i(12 + 5 * i, 12), city.households[next_household])
		next_household += 1
	for i in range(farms):
		var household: Household = city.households[next_household] if next_household < city.households.size() else null
		place(city, Building.BUILDING_FARM, Vector2i(10 + 4 * (i % 12), 30 + 4 * (i / 12)), household)
		next_household += 1
	return city

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func test_deficit_town_reads_short() -> void:
	# One toolmaker against twenty farms: upkeep outruns making.
	var city: City = town(20, 1, 120, 5000)
	var out: Dictionary = ToolOutlook.read(city)
	_check(float(out["use"]) > float(out["making"]), "twenty farms use more than one toolmaker makes (use %.1f, making %.1f)" % [out["use"], out["making"]])
	_check(float(out["balance"]) < 0.0, "the balance is negative: %.1f" % out["balance"])
	var expected: float = 120.0 / -float(out["balance"])
	_check(is_equal_approx(float(out["cover_months"]), expected), "cover is the stock over the monthly shortfall: %.2f vs %.2f" % [out["cover_months"], expected])
	_check(ToolOutlook.is_short(out, 24.0) == (expected < 24.0), "is_short reads the threshold")
	var big: Dictionary = ToolOutlook.read(town(20, 1, 1000000, 5000))
	_check(not ToolOutlook.is_short(big) and float(big["cover_months"]) > 24.0, "a deep store covers the deficit for years and reads not short")
	var empty: Dictionary = ToolOutlook.read(town(20, 1, 0, 5000))
	_check(ToolOutlook.is_short(empty) and float(empty["cover_months"]) == 0.0, "an empty store reads short, zero months")

func test_surplus_town_keeps_up() -> void:
	var city: City = town(2, 2, 50, 5000)
	var out: Dictionary = ToolOutlook.read(city)
	_check(float(out["balance"]) >= 0.0, "two toolmakers keep two farms in tools: balance %.1f" % out["balance"])
	_check(is_inf(float(out["cover_months"])) and not ToolOutlook.is_short(out), "a town that keeps up has infinite cover and does not read short")

func test_winter_counts_no_making_without_wood() -> void:
	var dry: Dictionary = ToolOutlook.read(town(6, 1, 100, 0))
	var wet: Dictionary = ToolOutlook.read(town(6, 1, 100, 100000))
	_check(float(dry["winter_share"]) == 0.0 and float(wet["winter_share"]) == 1.0, "no spare wood counts no winter making, plenty counts all (%s, %s)" % [dry["winter_share"], wet["winter_share"]])
	_check(is_equal_approx(float(dry["making"]), float(dry["making_open"]) * 0.75), "with no wood the year's making is three quarters of the open making")
	_check(is_equal_approx(float(wet["making"]), float(wet["making_open"])), "with plenty of wood the winter counts in full")
	_check(float(dry["balance"]) < float(wet["balance"]), "the dry winter lowers the balance")
	# Partial: wood for half of the winter's tools.
	var half_city: City = town(6, 1, 100, 0)
	var open_making: float = float(ToolOutlook.read(half_city)["making_open"])
	# Spare wood is the store plus the wood coming, less the hearths' need, all to winter's end (TownFuel).
	var hearths: float = TownFuel.get_need_over(half_city, Calendar.DAYS_PER_YEAR - (half_city.get_day_of_year() - 1)) - TownFuel.get_coming_wood(half_city)
	half_city.resources["wood"] = int(ceil(hearths + open_making * 3.0 * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL) * 0.5))
	var share: float = float(ToolOutlook.read(half_city)["winter_share"])
	_check(absf(share - 0.5) < 0.05, "wood for half the winter's tools counts about half (%.3f)" % share)

func test_per_maker() -> void:
	var out: Dictionary = ToolOutlook.read(town(10, 1, 100, 5000))
	_check(int(out["makers"]) == 1 and int(out["workplaces"]) == 11, "one maker; ten farms and the toolmaker draw upkeep (%s, %s)" % [out["makers"], out["workplaces"]])
	var expected: float = float(out["making"]) / (float(out["use"]) / 11.0)
	_check(is_equal_approx(float(out["per_maker"]), expected) and float(out["per_maker"]) > 0.0, "per maker is making over the mean upkeep a workplace draws: %.2f" % out["per_maker"])
	var none: Dictionary = ToolOutlook.read(town(10, 0, 100, 5000))
	_check(float(none["per_maker"]) == 0.0 and float(none["making"]) == 0.0, "no toolmaker keeps no workplaces")

func snapshot(city: City) -> String:
	return JSON.stringify(GameState.capture_city(city))

func test_reading_changes_nothing() -> void:
	for pooled: bool in [false, true]:
		var city: City = town(12, 2, 80, 300)
		if pooled:
			city.resources["wood"] = 0
		# The town's logistics layout is made on first use by any reader (FamilyInitiative's output
		# reads do it too), so one read runs first; what must stay unchanged is every read after it.
		ToolOutlook.read(city)
		var before: String = snapshot(city)
		var first: String = var_to_str(ToolOutlook.read(city))
		for _i in range(3):
			_check(var_to_str(ToolOutlook.read(city)) == first, "repeated reads agree")
		_check(snapshot(city) == before, "reading the outlook changes no saved state (wood %d)" % int(city.resources["wood"]))

func test_reference_town_unchanged_by_reading() -> void:
	var plain: City = Reference.make()
	Reference.play(plain)
	_check(Reference.fingerprint(plain) == Reference.REFERENCE_MD5, "the pinned reference town still matches its md5: %s" % Reference.fingerprint(plain))
	var read_daily: City = Reference.make()
	for day in range(1, Reference.DAYS + 1):
		read_daily.tick()
		ToolOutlook.read(read_daily)
		if day % Calendar.DAYS_PER_MONTH == 0:
			read_daily.advance_household_lifecycle_month()
	_check(Reference.fingerprint(read_daily) == Reference.REFERENCE_MD5, "reading the outlook every day leaves the reference town's md5 unchanged")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAIL: " + message)
