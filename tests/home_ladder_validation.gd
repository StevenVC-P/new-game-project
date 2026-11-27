extends SceneTree

# The home ladder (HomeLadder; docs/BUILDER_DIRECTION.md, milestone B1): on where the player builds
# and the town has a map; each day records what a home had (housed, fed, warm, proper work kept in
# tools, clothing, household goods), the store's soft goods reaching whole homes best off first; a
# month counts a need only when the home had it nearly every day; a season of the next rung's needs
# lifts a home and makes it more content, a season short of its own drops it; a higher rung works
# better, endures more, and draws newcomers; household goods wear out a home at a time; the sidebar
# names what homes lack and what answers it, and a town the player builds has no community page;
# the ladder is saved with the family.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_on_only_where_the_player_builds()
	test_a_day_records_what_a_home_had()
	test_soft_goods_reach_whole_homes()
	test_a_season_lifts_a_home()
	test_a_month_needs_nearly_every_day()
	test_a_season_short_drops_it()
	test_what_a_rung_gives()
	test_goods_wear_out_slowly()
	test_the_player_sees_what_homes_lack()
	test_the_ladder_is_saved()
	test_a_played_town_climbs()
	if failure_count > 0:
		push_error("Home ladder validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Home ladder validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = 100
	return city

func house(household: Household) -> void:
	household.housing_status = Household.RESIDENCE_HOUSED
	household.residence_building_id = -1

func give_work(city: City, household: Household, building_type: String = Building.BUILDING_FARM) -> Building:
	var building: Building = Building.new(city.buildings.size(), building_type)
	city.buildings.append(building)
	building.assign_household(household)
	return building

# A month in which the home had exactly these needs every day.
func month_with(city: City, household: Household, needs: Array) -> void:
	household.ladder_days = 30
	household.ladder_met = {}
	for need: String in needs:
		household.ladder_met[need] = 30
	HomeLadder.advance_month(city)

func test_on_only_where_the_player_builds() -> void:
	var city: City = town()
	_check(HomeLadder.is_on(city), "a town the player builds, with a map, has the ladder")
	city.influence.enabled = true
	_check(HomeLadder.is_on(city), "and so does a town where families lead (owner, 2026-11-21)")
	_check(not HomeLadder.is_on(ConstructionTest.make_city(false)), "but not a town without a map")
	var off: City = town()
	off.set_meta("no_home_ladder", true)
	_check(not HomeLadder.is_on(off), "and comparisons can switch it off")
	var household: Household = off.households[0]
	household.ladder_rung = 2
	_check(HomeLadder.get_output_factor(off, household) == 1.0 and HomeLadder.get_attraction(off) == 0, "where it is off, a rung changes nothing")

func test_a_day_records_what_a_home_had() -> void:
	var city: City = town()
	var housed: Household = city.households[0]
	var rough: Household = city.households[1]
	house(housed)
	give_work(city, housed)
	var hand: Household = city.households[2]
	house(hand)
	give_work(city, hand, "forager_garden")
	housed.cold_today = false
	rough.cold_today = true
	rough.housing_status = Household.RESIDENCE_TEMPORARY
	HomeLadder.record_day(city)
	_check(int(housed.ladder_met.get(HomeLadder.HOUSED, 0)) == 1 and int(housed.ladder_met.get(HomeLadder.FED, 0)) == 1 and int(housed.ladder_met.get(HomeLadder.WARM, 0)) == 1 and int(housed.ladder_met.get(HomeLadder.TOOLS, 0)) == 1, "a housed, fed, warm family at a proper farm had those today: %s" % str(housed.ladder_met))
	_check(not rough.ladder_met.has(HomeLadder.HOUSED) and not rough.ladder_met.has(HomeLadder.WARM) and not rough.ladder_met.has(HomeLadder.TOOLS), "a family in a tent, cold and without work had none of those: %s" % str(rough.ladder_met))
	_check(not hand.ladder_met.has(HomeLadder.TOOLS), "hand work is not proper work kept in tools")
	city.buildings[0].maintenance_level = 50
	housed.ladder_met = {}
	city.resources["food_shortage"] = true
	HomeLadder.record_day(city)
	_check(not housed.ladder_met.has(HomeLadder.TOOLS) and not housed.ladder_met.has(HomeLadder.FED), "a workplace run down, and the town hungry, take those away")
	_check(housed.ladder_days == 2, "each day is counted")

func test_soft_goods_reach_whole_homes() -> void:
	var city: City = town()
	for household: Household in city.households:
		household.ladder_rung = HomeLadder.SETTLERS
	city.households[3].ladder_rung = HomeLadder.ESTABLISHED
	city.soft_need_results = {GoodsNeedBucketHelper.BUCKET_CLOTHING: {"status": "low", "satisfaction_ratio": 2.0 / city.households.size()}}
	var supplied: Dictionary = HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING)
	_check(supplied.size() == 2 and supplied.has(city.households[3].id) and supplied.has(city.households[0].id), "a store for two homes clothes two whole homes, the established one first: %s" % str(supplied.keys()))
	city.soft_need_results = {GoodsNeedBucketHelper.BUCKET_CLOTHING: {"status": "unavailable", "satisfaction_ratio": 0.0}}
	_check(HomeLadder.get_supplied(city, GoodsNeedBucketHelper.BUCKET_CLOTHING).is_empty(), "and nothing to be had clothes no one")
	var home: Household = city.households[0]
	city.construction.day = 100
	_check(HomeLadder.keeps(city, home, HomeLadder.CLOTHING, true), "a home clothed today has clothing")
	city.construction.day = 100 + EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS
	_check(HomeLadder.keeps(city, home, HomeLadder.CLOTHING, false), "and keeps it on days the store has none")
	city.construction.day += 1
	_check(not HomeLadder.keeps(city, home, HomeLadder.CLOTHING, false), "until its clothes wear out")

func test_a_season_lifts_a_home() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	household.contentment = 0
	var established: Array = HomeLadder.NEEDS[HomeLadder.ESTABLISHED]
	month_with(city, household, established)
	month_with(city, household, established)
	_check(household.ladder_rung == HomeLadder.SETTLERS and household.ladder_ready_months == 2, "two months are not yet a season")
	month_with(city, household, established)
	_check(household.ladder_rung == HomeLadder.ESTABLISHED, "a season with all it needs makes a home established")
	_check(household.contentment == EconomyBalance.FULFILLED_CONTENTMENT, "and the family more content")
	var elsewhere: City = town()
	var other: Household = elsewhere.households[1]
	for _month in range(3):
		month_with(elsewhere, other, [HomeLadder.HOUSED, HomeLadder.FED, HomeLadder.WARM])
	_check(other.ladder_rung == HomeLadder.SETTLERS, "without proper work a home stays settlers")
	var prosperous: Array = HomeLadder.NEEDS[HomeLadder.PROSPEROUS]
	for _month in range(3):
		month_with(city, household, prosperous)
	_check(household.ladder_rung == HomeLadder.PROSPEROUS, "another season, clothed and furnished, makes it prosperous")

func test_a_month_needs_nearly_every_day() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	for _month in range(3):
		household.ladder_days = 30
		household.ladder_met = {}
		for need: String in HomeLadder.NEEDS[HomeLadder.ESTABLISHED]:
			household.ladder_met[need] = 30
		household.ladder_met[HomeLadder.WARM] = 25
		HomeLadder.advance_month(city)
	_check(household.ladder_rung == HomeLadder.SETTLERS, "five cold days a month are a month without a warm hearth")
	_check(Array(household.ladder_wants) == [HomeLadder.WARM], "and the home wants warmth: %s" % str(household.ladder_wants))

func test_a_season_short_drops_it() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	household.ladder_rung = HomeLadder.ESTABLISHED
	household.contentment = 2
	var cold: Array = [HomeLadder.HOUSED, HomeLadder.FED, HomeLadder.TOOLS]
	month_with(city, household, cold)
	_check(household.ladder_rung == HomeLadder.ESTABLISHED and HomeLadder.get_endurance(household) == EconomyBalance.LADDER_ENDURANCE_PER_RUNG, "a month short is a warning, not a fall")
	month_with(city, household, cold)
	_check(HomeLadder.get_endurance(household) == EconomyBalance.LADDER_ENDURANCE_PER_RUNG - EconomyBalance.LADDER_SLIPPING_STRAIN, "two months in, it endures less")
	month_with(city, household, cold)
	_check(household.ladder_rung == HomeLadder.SETTLERS and household.contentment == 1, "a season without a warm hearth drops it back, less content")
	household.ladder_rung = HomeLadder.ESTABLISHED
	household.ladder_short_months = 0
	month_with(city, household, cold)
	month_with(city, household, HomeLadder.NEEDS[HomeLadder.ESTABLISHED])
	month_with(city, household, cold)
	month_with(city, household, cold)
	_check(household.ladder_rung == HomeLadder.ESTABLISHED, "a good month between restarts the count")

func test_what_a_rung_gives() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	var farm: Building = give_work(city, household)
	household.working_adults = 2
	var settlers: int = 0
	var prosperous: int = 0
	for tick in range(100):
		household.ladder_rung = HomeLadder.SETTLERS
		settlers += city.apply_building_output_modifiers(10.0, tick, farm)
		household.ladder_rung = HomeLadder.PROSPEROUS
		prosperous += city.apply_building_output_modifiers(10.0, tick, farm)
	_check(prosperous > settlers, "a prosperous family works better (%d against %d)" % [prosperous, settlers])
	household.ladder_rung = HomeLadder.SETTLERS
	var threshold: int = HouseholdMigration.get_departure_threshold(household)
	household.ladder_rung = HomeLadder.PROSPEROUS
	_check(HouseholdMigration.get_departure_threshold(household) == threshold + 2 * EconomyBalance.LADDER_ENDURANCE_PER_RUNG, "and endures more hardship before leaving")
	for other: Household in city.households:
		other.ladder_rung = HomeLadder.SETTLERS
	var plain: int = HouseholdMigration.get_attractiveness(city)
	city.households[1].ladder_rung = HomeLadder.ESTABLISHED
	var drawn: int = HouseholdMigration.get_attractiveness(city)
	_check(drawn == mini(HouseholdMigration.MAX_ARRIVAL_CHANCE, plain + EconomyBalance.LADDER_ATTRACTION_PER_RUNG), "homes that live well draw newcomers (%d, from %d)" % [drawn, plain])
	for other: Household in city.households:
		other.ladder_rung = HomeLadder.PROSPEROUS
	_check(HomeLadder.get_attraction(city) == EconomyBalance.LADDER_ATTRACTION_MAX, "up to a limit")

func test_goods_wear_out_slowly() -> void:
	_check(HomeLadder.get_goods_demand(0) == 0 and HomeLadder.get_goods_demand(10) == 1 and HomeLadder.get_goods_demand(31) == 2, "a home uses an item of household goods now and then, not daily")
	var city: City = town()
	for household: Household in city.households:
		house(household)
	_check(city.get_household_goods_need_demand() == 1, "so the town's homes want one a day between them")
	city.influence.enabled = true
	_check(city.get_household_goods_need_demand() == 1, "and where families lead too, now the ladder runs there")
	city.set_meta("no_home_ladder", true)
	_check(city.get_household_goods_need_demand() == city.households.size(), "with the ladder off, the old count stands")

func test_the_player_sees_what_homes_lack() -> void:
	var city: City = town()
	for household: Household in city.households:
		house(household)
		household.ladder_wants = [HomeLadder.WARM, HomeLadder.TOOLS] as Array[String]
	city.households[0].ladder_rung = HomeLadder.ESTABLISHED
	city.households[0].ladder_wants = [HomeLadder.WARM] as Array[String]
	var needs: Array[Dictionary] = HomeLadder.get_needs(city)
	_check(not needs.is_empty() and needs[0]["need"] == HomeLadder.WARM and int(needs[0]["homes"]) == city.households.size() and int(needs[0]["slipping"]) == 1, "the town lacks warmth most, and one home slips without it: %s" % str(needs))
	_check(HomeLadder.describe(city.households[0]).begins_with("Established, slipping"), "an established home short of warmth is slipping: " + HomeLadder.describe(city.households[0]))
	_check(HomeLadder.describe(city.households[1]).contains("to become established"), "a settler home says what it needs to climb: " + HomeLadder.describe(city.households[1]))
	var overview: Array = SidebarOverviewPage.build({"city": city})
	var heading: Array = overview.filter(func(block: Dictionary) -> bool: return block.get("kind") == "heading" and block.get("text") == "How families live")
	var cards: Array = overview.filter(func(block: Dictionary) -> bool: return block.get("kind") == "card" and str(block.get("title", "")).contains("a warm hearth"))
	_check(not heading.is_empty() and not cards.is_empty() and not (cards[0]["buttons"] as Array).is_empty(), "the overview shows how families live, what they lack, and a button to answer it")
	var sidebar: TownSidebar = TownSidebar.new()
	sidebar.context = {"city": city}
	_check(sidebar.get_tabs().all(func(entry: Dictionary) -> bool: return entry["id"] != TownSidebar.TAB_COMMUNITY), "a town the player builds has no community page")
	sidebar.tab = TownSidebar.TAB_COMMUNITY
	sidebar.rebuild()
	_check(sidebar.tab == TownSidebar.TAB_OVERVIEW, "and a sidebar left on it goes back to the overview")
	city.influence.enabled = true
	_check(sidebar.get_tabs().size() == TownSidebar.TABS.size(), "where families lead it is there")
	sidebar.free()

func test_the_ladder_is_saved() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	household.ladder_rung = HomeLadder.ESTABLISHED
	household.ladder_ready_months = 2
	household.ladder_met = {HomeLadder.WARM: 12}
	household.ladder_wants = [HomeLadder.GOODS] as Array[String]
	var copy: Household = Household.new(household.id, -1)
	SaveCodec.restore(copy, SaveCodec.capture(household))
	_check(copy.ladder_rung == HomeLadder.ESTABLISHED and copy.ladder_ready_months == 2 and int(copy.ladder_met.get(HomeLadder.WARM, 0)) == 12 and copy.ladder_wants == household.ladder_wants, "a family's place on the ladder survives a save")

# A town played a year with homes, food, wood, tools and proper work: homes climb.
func test_a_played_town_climbs() -> void:
	var city: City = town()
	city.resources["food"] = 20000
	city.resources["wood"] = 2000
	city.resources["tools"] = 400
	for household: Household in city.households:
		house(household)
		give_work(city, household)
	var calendar: Calendar = Calendar.new()
	for _day in range(150):
		var month: int = calendar.current_month
		calendar.advance_day()
		city.tick()
		if calendar.current_month != month:
			city.advance_household_lifecycle_month(0)
	var counts: Array[int] = HomeLadder.count_rungs(city)
	_check(counts[HomeLadder.ESTABLISHED] > 0, "families with what they need become established within months: %s" % str(counts))

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
