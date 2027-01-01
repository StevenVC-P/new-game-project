extends SceneTree

# What the town sells, who makes it and why (TownExports; docs/FAMILY_TO_WORLD.md, FW4): only what goes to others counts,
# less what is bought of them; the year turns; the card names the makers and their reasons; the same land worked by other
# families gives other reasons; fame comes after two years; and a save keeps it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
		failures += 1

func make_town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	WholeWorld.turn_on(city)
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
	city.add_building(Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(30, 16), city.construction.get_size(Building.BUILDING_TOOLMAKER)), city.households[0])
	return city

func run() -> void:
	var city: City = make_town()
	check(TownExports.get_card(city).is_empty(), "a town that has sold nothing has no such card")
	for good: String in ["tools", "wood", "wool"]:
		city.resources[good] = 500
	city.remove_resource("tools", 100, "traded")
	city.add_resource("tools", 20, "traded")
	city.remove_resource("wood", 60, "traded")
	city.remove_resource("wood", 300, "used")
	city.add_resource("wool", 50, "traded")
	var top: Array[Dictionary] = TownExports.get_top({"sold": TownExports.get_state(city)["this"]})
	check(top.size() == 2 and top[0]["good"] == "tools" and int(top[0]["units"]) == 80 and int(top[1]["units"]) == 60, "only what went to others counts, less what was bought of them: %s" % [top])
	var smith: Household = city.households[0]
	check(TownExports.get_makers(city, "tools").is_empty() and not TownExports.describe(city, top[0]).contains("make"), "with no one practised at it, no one is named")
	for _day: int in 400:
		ProductLines.practise(city, smith.id, "tools")
	smith.values = {CultureValues.CATEGORY_CALLING: ["forge_bench"], CultureValues.CATEGORY_WORK_ETHIC: ["industrious"]}
	var told: String = TownExports.describe(city, top[0])
	print("  " + told)
	check(told.contains(FamilyNames.get_lineage(city, smith)) and told.contains("calling"), "its maker is named, and the reason is the calling")
	smith.values = {CultureValues.CATEGORY_WORK_ETHIC: ["leisurely"]}
	var other: String = TownExports.describe(city, top[0])
	check(not other.contains("calling") and not other.contains("suits"), "another family at the same work gives no such reason: %s" % other)
	city.founding_company = {"kind": "broken_guild"}
	check(TownExports.describe(city, top[0]).contains("founders knew"), "what the founders knew before they came is a reason: %s" % TownExports.describe(city, top[0]))
	# The years turn.
	for year: int in 2:
		city.construction.day += Calendar.DAYS_PER_YEAR
		TownExports.advance_month(city)
		check(str(TownExports.get_card(city).get("tag", "")) == "last year", "year %d: the card tells of the year gone" % (year + 1))
		if year == 0:
			check(not city.settlement.recorded.has("exports_known_tools"), "one good year makes no name")
			city.remove_resource("tools", 100, "traded")
	check(city.settlement.recorded.has("exports_known_tools"), "two do: %s" % [city.settlement.chronicle.map(func(entry: Dictionary) -> String: return entry["text"]).back()])
	check(str_to_var(var_to_str(city.product_lines))[TownExports.KEY] == city.product_lines[TownExports.KEY], "a save keeps it")
	city.set_meta("no_" + TownExports.PART, true)
	check(TownExports.get_card(city).is_empty(), "a comparison can turn it off")
	print("town_exports_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)
