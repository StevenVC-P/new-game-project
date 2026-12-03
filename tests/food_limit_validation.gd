extends SceneTree

# The food limit's real causes (FOOD2; docs/sprint/briefs/FOOD1_food_limit.md), four fixes each behind
# its own city meta, off by default but for the second and third (sprint defaults, SprintDefaults:
# the tests turn those off with "no_<meta>" where they mean off):
# - "food_card_shows_holders": while the common table is bare and families hold food of their own,
#   the Overview's food card says who holds it and offers the compact's food rate and the release;
#   it says "Food has run out" only while families go short;
# - "arrivals_read_hunger": the newcomers' food-shortage gate reads families actually short this
#   month, not the table's flag, and the production gate counts the newcomer's hands and passes while
#   what the town holds covers its shortfall plus the newcomer's eating for ARRIVAL_STORES_COVER_DAYS;
# - "land_failing_review": a family on woods, water or pasture work whose land yields far below its
#   best looks at its work again, and improving hand work weighs the land under it;
# - "field_fertile_share": a field's tiles that aren't farmland yield nothing, so it yields by its
#   fertile share and all it yields tires.
# With all four off, a 240-day reference town plays exactly as before FOOD2 (field for field).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/food_limit_reference_town.gd")

const ALL_METAS: Array[String] = [SidebarOverviewPage.FOOD_CARD_SHOWS_HOLDERS, HouseholdMigration.ARRIVALS_READ_HUNGER, OccupationReview.LAND_FAILING_REVIEW, TownLand.FIELD_FERTILE_SHARE]
const FIELD: Vector2i = Vector2i(28, 4)
# Far from the test map's woods (x >= 56): a snare line here finds no game.
const BARE: Vector2i = Vector2i(30, 24)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_card_names_holders_and_levers()
	test_card_says_run_out_only_when_hungry()
	test_card_off_and_without_holders()
	test_arrivals_read_hunger_not_the_table()
	test_month_keeps_the_hungry_count()
	test_arrivals_count_hands_and_stores()
	test_spent_land_starts_a_review()
	test_spent_land_reviews_in_play()
	test_improving_weighs_the_land()
	test_field_yields_by_fertile_share()
	test_whole_field_tires()
	test_off_is_unchanged()
	if failure_count > 0:
		push_error("Food limit validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Food limit validation passed.")
	quit()

# --- 1. The food card names who holds the food ---------------------------------------------------

# A family-led town under the shared compact whose common table is bare: the first family farms and
# holds 300 food of its own in the store; the community holds 10.
func bare_table(metas: Array = [SidebarOverviewPage.FOOD_CARD_SHOWS_HOLDERS]) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	city.release = 0.6
	for household: Household in city.households:
		household.larder = 0.0
		household.short_days_this_month = 0
	city.add_building(Building.new(-1, Building.BUILDING_FARM, FIELD, city.construction.get_size(Building.BUILDING_FARM)), city.households[0])
	TownLedger.set_share(city.households[0], "food", 300)
	city.resources["food"] = 310
	city.resources["food_shortage"] = true
	SprintDefaults.turn_all_off(city, metas)
	for meta: String in metas:
		city.set_meta(meta, true)
	return city

func find_card(city: City, title: String) -> Dictionary:
	for card: Dictionary in SidebarOverviewPage.get_attention(city):
		if str(card["title"]) == title:
			return card
	return {}

func has_action(card: Dictionary, action: String) -> Dictionary:
	for button: Dictionary in card.get("buttons", []):
		if str((button["action"] as Dictionary).get("action", "")) == action:
			return button["action"]
	return {}

func test_card_names_holders_and_levers() -> void:
	var city: City = bare_table()
	_check(find_card(city, "Food has run out").is_empty(), "on: no 'Food has run out' while no family is short")
	var card: Dictionary = find_card(city, "The common table is empty")
	_check(not card.is_empty(), "on: the card says the common table is empty")
	if card.is_empty():
		return
	var text: String = " | ".join(card["lines"])
	print("[FOOD2] card: " + text)
	_check(text.contains("families who bring in the food hold 97% of the town's food"), "on: the card names who holds the food (%s)" % text)
	var rate: Dictionary = has_action(card, "change_compact_rate")
	_check(str(rate.get("category", "")) == TownCompact.FOOD and int(rate.get("steps", 0)) == 1, "on: it offers the compact's food rate")
	_check(int(has_action(card, "change_release").get("steps", 0)) == 1, "on: and the release")
	# The buttons carry what main.gd's apply_city_action reads for those actions.
	var before: float = TownCompact.get_category_rate(city, TownCompact.FOOD)
	TownCompact.change_rate(city, str(rate["category"]), int(rate["steps"]))
	_check(TownCompact.get_category_rate(city, TownCompact.FOOD) > before, "the food-rate button raises the community's share")
	city.release = 1.0
	TownCompact.set_preset(city, "communal")
	var full: Dictionary = find_card(city, "The common table is empty")
	_check(not full.is_empty() and has_action(full, "change_release").is_empty() and has_action(full, "change_compact_rate").is_empty(), "with all released and all food given, neither lever is offered")

func test_card_says_run_out_only_when_hungry() -> void:
	var city: City = bare_table()
	city.households[1].short_days_this_month = 3
	var card: Dictionary = find_card(city, "Food has run out")
	_check(not card.is_empty(), "on: a family going short makes it 'Food has run out'")
	if card.is_empty():
		return
	var text: String = " | ".join(card["lines"])
	_check(text.contains("1 family is going hungry") and text.contains("hold 97%"), "on: it says who is hungry and who holds the food (%s)" % text)
	_check(not has_action(card, "change_compact_rate").is_empty() and not has_action(card, "make_appeal").is_empty(), "on: with the levers and the usual responses")

func test_card_off_and_without_holders() -> void:
	var off: City = bare_table([])
	var card: Dictionary = find_card(off, "Food has run out")
	_check(not card.is_empty() and str(card["lines"][0]).begins_with("Families are going hungry") and has_action(card, "change_compact_rate").is_empty(), "off: the card is as before")
	var empty: City = bare_table()
	TownLedger.set_share(empty.households[0], "food", 0)
	_check(not find_card(empty, "Food has run out").is_empty() and find_card(empty, "The common table is empty").is_empty(), "on, with no family holding food: the usual card")

# --- 2. Arrivals read hunger ---------------------------------------------------------------------

# A town of `families` families of four, each housed, with `farms` farms worked and an empty house.
func fed_town(families: int, farms: int, metas: Array = []) -> City:
	var city: City = City.new("Test", Vector2(5, 5), City.ROLE_PLAYER, 0)
	city.resources["food"] = 500
	city.resources["food_shortage"] = false
	for index in range(families):
		var house: Building = add_house(city)
		var household: Household = Household.new(city.get_next_household_id(), house.id, Household.WORK_PREF_NEUTRAL, 4, Household.RESIDENCE_HOUSED)
		household.working_adults = 2
		household.update_labor_capacity()
		household.move_to_house(house.id)
		household.larder = 0.0
		city.households.append(household)
	for index in range(farms):
		city.buildings.append(Building.new(city.buildings.size(), Building.BUILDING_FARM))
	city.update_shelter_counts()
	city.auto_assign_workers()
	add_house(city)
	SprintDefaults.turn_all_off(city, metas)
	for meta: String in metas:
		city.set_meta(meta, true)
	return city

func add_house(city: City) -> Building:
	var house: Building = Building.new(city.buildings.size(), Building.BUILDING_HOUSE)
	city.buildings.append(house)
	return house

func test_arrivals_read_hunger_not_the_table() -> void:
	var off: City = fed_town(2, 4)
	var on: City = fed_town(2, 4, [HouseholdMigration.ARRIVALS_READ_HUNGER])
	_check(off.resources.has("food_shortage") and HouseholdMigration.get_arrival_blocker(on) == "", "the town would take a newcomer")
	off.resources["food_shortage"] = true
	on.resources["food_shortage"] = true
	_check(HouseholdMigration.get_arrival_blocker(off) == HouseholdMigration.BLOCKER_FOOD_SHORTAGE, "off: the bare table's flag shuts the gate")
	_check(HouseholdMigration.get_arrival_blocker(on) == "", "on: the flag alone, with no family short, doesn't")
	on.resources["shortage_days_this_month"] = 4
	_check(HouseholdMigration.get_arrival_blocker(on) == HouseholdMigration.BLOCKER_FOOD_SHORTAGE, "on: families short this month shut it")
	on.resources["shortage_days_this_month"] = 0
	on.resources[HouseholdMigration.FAMILIES_SHORT_KEY] = 1
	_check(HouseholdMigration.get_arrival_blocker(on) == HouseholdMigration.BLOCKER_FOOD_SHORTAGE, "on: and so do families short in the month just closed")

# The month's pass keeps its hungry families for the gate, which it weighs after their short days are
# cleared; and the count survives a save.
func test_month_keeps_the_hungry_count() -> void:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.set_meta(HouseholdMigration.ARRIVALS_READ_HUNGER, true)
	_check(HouseholdEconomy.is_on(city), "families keep larders in a family-led town")
	city.households[0].short_days_this_month = 6
	city.households[1].short_days_this_month = 1
	HouseholdMigration.advance_month(city)
	_check(int(city.resources.get(HouseholdMigration.FAMILIES_SHORT_KEY, -1)) == 2 and city.households[0].short_days_this_month == 0, "the month keeps its 2 hungry families after clearing their days")
	var restored: City = GameState.restore_city(GameState.capture_city(city))
	_check(int(restored.resources.get(HouseholdMigration.FAMILIES_SHORT_KEY, -1)) == 2 and HouseholdMigration.get_arrival_blocker(restored) == HouseholdMigration.get_arrival_blocker(city), "the count survives a save")
	var plain: City = ConstructionTest.make_city()
	plain.influence.enabled = true
	SprintDefaults.turn_all_off(plain)
	HouseholdMigration.advance_month(plain)
	_check(not plain.resources.has(HouseholdMigration.FAMILIES_SHORT_KEY), "off: nothing is kept")

func test_arrivals_count_hands_and_stores() -> void:
	# Hands: towns whose food work falls short of the newcomer's mouths but not of its hands too.
	var hands_helped: bool = false
	for farms in range(0, 5):
		var off: City = fed_town(2, farms)
		var on: City = fed_town(2, farms, [HouseholdMigration.ARRIVALS_READ_HUNGER])
		off.resources["food"] = 0
		on.resources["food"] = 0
		var made: float = HouseholdMigration.estimate_daily_food_production(on)
		var hands: float = HouseholdMigration.get_newcomer_hands(on, made)
		_check(is_equal_approx(hands, made * 2.0 / 4.0), "a newcomer's two hands make the town's food per working adult (%.2f of %.2f)" % [hands, made])
		for size in range(2, 9):
			var after: int = on.get_food_consumption_for_population(on.get_total_population() + size)
			var expected: String = "" if made + hands >= float(after) else HouseholdMigration.BLOCKER_FOOD_NOT_SUSTAINABLE
			_check(HouseholdMigration.get_arrival_blocker(on, size) == expected, "on, %d farms, a family of %d: made %.1f + hands %.1f against %d" % [farms, size, made, hands, after])
			if made < float(after) and expected == "" and HouseholdMigration.get_arrival_blocker(off, size) == HouseholdMigration.BLOCKER_FOOD_NOT_SUSTAINABLE:
				hands_helped = true
	_check(hands_helped, "some town is shut off but open once the newcomer's hands count")
	# Stores: no food work at all; what is held must carry the town's shortfall and the newcomer to
	# its first harvest.
	var bare: City = fed_town(2, 0, [HouseholdMigration.ARRIVALS_READ_HUNGER])
	var now: int = bare.get_food_consumption_for_population(bare.get_total_population())
	var newcomer: int = bare.get_food_consumption_for_population(bare.get_total_population() + 2) - now
	var needed: int = EconomyBalance.ARRIVAL_STORES_COVER_DAYS * (now + newcomer)
	bare.resources["food"] = needed - 1
	_check(HouseholdMigration.get_arrival_blocker(bare) == HouseholdMigration.BLOCKER_FOOD_NOT_SUSTAINABLE, "on: stores short of %d days' cover keep the gate shut" % EconomyBalance.ARRIVAL_STORES_COVER_DAYS)
	bare.households[0].larder = 1.0
	_check(HouseholdMigration.get_arrival_blocker(bare) == "", "on: stores with larders covering %d food open it" % needed)
	var plain: City = fed_town(2, 0)
	plain.resources["food"] = needed * 10
	_check(HouseholdMigration.get_arrival_blocker(plain) == HouseholdMigration.BLOCKER_FOOD_NOT_SUSTAINABLE, "off: stores don't count, as before")

# --- 3. A holding on spent land ------------------------------------------------------------------

func review_town(metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	SprintDefaults.turn_all_off(city, metas)
	for meta: String in metas:
		city.set_meta(meta, true)
	return city

func snare(city: City, household: Household, origin: Vector2i = BARE) -> Building:
	var building: Building = Building.new(-1, "snare_line", origin, city.construction.get_size("snare_line"))
	city.add_building(building, household)
	return building

func test_spent_land_starts_a_review() -> void:
	for on: bool in [false, true]:
		var city: City = review_town([OccupationReview.LAND_FAILING_REVIEW] if on else [])
		var family: Household = city.households[0]
		var line: Building = snare(city, family)
		line.peak_land_yield = 0.8
		_check(city.land.get_reach_factor(line) <= 0.8 * EconomyBalance.LAND_FAILING_SHARE, "the snare line's woods give far below its best (%.2f)" % city.land.get_reach_factor(line))
		for _month in range(2):
			OccupationReview.update_strain(city, family, line)
		_check(not OccupationReview.get_triggers(city, family, line).has(OccupationReview.LAND_FAILING), "two months on spent land are not yet a reason")
		OccupationReview.update_strain(city, family, line)
		var triggers: Array[String] = OccupationReview.get_triggers(city, family, line)
		if on:
			_check(triggers.has(OccupationReview.LAND_FAILING) and OccupationReview.is_urgent(triggers), "on: a season on spent land starts a review at once")
		else:
			_check(not triggers.has(OccupationReview.LAND_FAILING) and not family.work_strain.has(OccupationReview.LAND_FAILING), "off: the land isn't read")

# Months of the review's own pass: on, the family on spent land looks again within a season, without
# waiting for its tenure; off it doesn't.
func test_spent_land_reviews_in_play() -> void:
	for on: bool in [false, true]:
		var city: City = review_town([OccupationReview.LAND_FAILING_REVIEW] if on else [])
		var family: Household = city.households[0]
		var line: Building = snare(city, family)
		line.peak_land_yield = 0.8
		for _month in range(4):
			city.construction.day += 30
			OccupationReview.advance_month(city)
		var reviewed: int = int(city.influence.work_triggers.get(OccupationReview.LAND_FAILING, 0))
		if on:
			_check(reviewed >= 1 and family.work_review_day >= 0, "on: the family on spent land reviewed its work (%d)" % reviewed)
		else:
			_check(reviewed == 0, "off: spent land starts no review")

func test_improving_weighs_the_land() -> void:
	var off: City = review_town()
	var on: City = review_town([OccupationReview.LAND_FAILING_REVIEW])
	var off_line: Building = snare(off, off.households[0])
	var on_line: Building = snare(on, on.households[0])
	var off_desire: Dictionary = FamilyInitiative.get_improve_desire(off, off.households[0], Building.BUILDING_HUNTER, off_line)
	var on_desire: Dictionary = FamilyInitiative.get_improve_desire(on, on.households[0], Building.BUILDING_HUNTER, on_line)
	var land_reason: String = FamilyInitiative.LAND_REASONS["woods"]
	var sees: bool = (on_desire["terms"] as Array).any(func(t: Dictionary) -> bool: return str(t["reason"]) == land_reason)
	_check(sees, "on: improving a snare line with no game in reach sees the land")
	_check(not (off_desire["terms"] as Array).any(func(t: Dictionary) -> bool: return str(t["reason"]) == land_reason), "off: it doesn't")
	_check(float(on_desire["score"]) <= float(off_desire["score"]) - 2.5, "on: no game in reach weighs strongly against improving (%.2f against %.2f)" % [float(on_desire["score"]), float(off_desire["score"])])
	var unknown: Dictionary = FamilyInitiative.get_improve_desire(on, on.households[0], Building.BUILDING_HUNTER)
	_check(is_equal_approx(float(unknown["score"]), float(off_desire["score"])), "without the holding, nothing changes")

# --- 4. A field yields by its fertile share ------------------------------------------------------

# A field on the test map's farmland with all but its corner tile made land that isn't farmland.
func one_in_nine(metas: Array = []) -> Array:
	var city: City = ConstructionTest.make_city()
	var farm: Building = Building.new(-1, Building.BUILDING_FARM, FIELD, Vector2i(3, 3))
	city.add_building(farm, city.households[0])
	for y in range(FIELD.y, FIELD.y + 3):
		for x in range(FIELD.x, FIELD.x + 3):
			city.local_map[y][x]["is_fertile"] = x == FIELD.x and y == FIELD.y
	SprintDefaults.turn_all_off(city, metas)
	for meta: String in metas:
		city.set_meta(meta, true)
	return [city, farm]

func test_field_yields_by_fertile_share() -> void:
	var off: Array = one_in_nine()
	var on: Array = one_in_nine([TownLand.FIELD_FERTILE_SHARE])
	var off_city: City = off[0]
	var on_city: City = on[0]
	_check(is_equal_approx(off_city.land.get_fertility_at(FIELD, Vector2i(3, 3)), 1.0), "off: one fertile tile in nine yields in full (the defect)")
	_check(is_equal_approx(on_city.land.get_fertility_at(FIELD, Vector2i(3, 3)), 1.0 / 9.0), "on: it yields a ninth (%.3f)" % on_city.land.get_fertility_at(FIELD, Vector2i(3, 3)))
	_check(is_equal_approx(on_city.land.get_output_factor(on[1]), off_city.land.get_output_factor(off[1]) / 9.0), "on: and the field's output follows")
	var full: City = ConstructionTest.make_city()
	full.set_meta(TownLand.FIELD_FERTILE_SHARE, true)
	_check(is_equal_approx(full.land.get_fertility_at(FIELD, Vector2i(3, 3)), 1.0), "on: a field all on farmland yields as before")

# Ten years cropped: on, what the field yields tires toward the soil's steady level; off, eight
# tiles of nine never tire and the field barely notices.
func test_whole_field_tires() -> void:
	var steady: float = EconomyBalance.SOIL_RECOVERY_PER_YEAR / (EconomyBalance.SOIL_RECOVERY_PER_YEAR + EconomyBalance.SOIL_TIRING_PER_YEAR)
	var shares: Dictionary = {}
	for on: bool in [false, true]:
		var made: Array = one_in_nine([TownLand.FIELD_FERTILE_SHARE] if on else [])
		var city: City = made[0]
		var fresh: float = city.land.get_fertility_at(FIELD, Vector2i(3, 3))
		for _month in range(120):
			city.land.advance_soil_month()
		shares[on] = city.land.get_fertility_at(FIELD, Vector2i(3, 3)) / fresh
	print("[FOOD2] ten years cropped, share of fresh yield: off %.3f, on %.3f (steady %.3f)" % [float(shares[false]), float(shares[true]), steady])
	_check(absf(float(shares[true]) - steady) < 0.08, "on: the whole field's yield tires to the soil's steady level")
	_check(float(shares[false]) > 0.9, "off: the field barely tires")

# --- Off means unchanged -------------------------------------------------------------------------

func test_off_is_unchanged() -> void:
	var off: City = Reference.make()
	Reference.play(off)
	var md5: String = Reference.fingerprint(off)
	print("[FOOD2] reference off md5 " + md5)
	_check(md5 == Reference.REFERENCE_MD5, "with all four metas off the reference town plays exactly as before FOOD2: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	var on: City = Reference.make()
	SprintDefaults.turn_all_off(on, ALL_METAS)
	for meta: String in ALL_METAS:
		on.set_meta(meta, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "with them on the same town plays differently, so the reference meets what FOOD2 changes")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
