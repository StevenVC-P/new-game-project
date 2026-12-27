extends SceneTree

# Work for wood (WOOD4 slices S2 and S3; docs/sprint/briefs/WOOD4_work_for_wood.md), behind the city meta
# "work_for_wood", which needs "wood_reckoning". A family with side time and no wood cuts on shares at a
# woodcutter's camp: the bargain, the camps' choice of hands (culture, kin and neighbours, ties, two a camp),
# the haul split as it is cut, planned workers counted as wood demand on market day, and "off changes
# nothing": with the meta off the game is byte-identical, including with wood_reckoning on.
#
# Scores carry a seeded unknown of up to +-FamilyInitiative.NOISE, so a case that asserts a choice is built to
# a margin over it (acquisitive or hands-on strength 3 is 1.5 or more).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const META: String = "wood_reckoning"
const WORK_META: String = "work_for_wood"
const NEED_META: String = "wood_need_value"
const FAR: Vector2i = Vector2i(10, 5)
# The hands live a short walk from the camp with no trees within gathering reach of home.
const HAND_HOME: Vector2i = Vector2i(40, 20)
const CAMP_TILE: Vector2i = Vector2i(52, 20)
# TOOLR's reference town played 150 days with wood_reckoning on, before WOOD4 (sprint base 940bf55; the work
# fields are stripped with the other sprint-added ones).
# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
const WOOD_RECKONING_REFERENCE_MD5: String = "507b256d0f0636c03c7ee6a28320b40c"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_bargain()
	test_a_broke_family_works_for_its_wood()
	test_a_coin_minded_cutter_refuses()
	test_an_insular_cutter_takes_kin_and_neighbours()
	test_values_and_grievances_count()
	test_two_hands_a_camp()
	test_the_haul_is_split_and_conserved()
	test_a_changed_cutter_lapses_the_contract()
	test_a_family_on_other_side_work_waits_for_a_place()
	test_live_readings_use_the_real_share()
	test_the_same_state_plans_the_same()
	test_work_demand_raises_the_price()
	test_need_value()
	test_off_changes_nothing()
	test_a_loaded_winter_goes_on_the_same()
	if failure_count > 0:
		push_error("Work for wood validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Work for wood validation passed.")
	quit()

# --- Constructed towns ---------------------------------------------------------------------------

# An autumn town under the shared compact, every family blank of values with a home far from the woods and no
# food or wood of its own; the reckoning on, work for wood on or off.
func town(work: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.day_of_year = 200
	city.resources["wood"] = 0
	city.resources["food"] = 5000
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		blank(household)
		house(city, household, FAR)
	city.set_meta(META, true)
	if work:
		city.set_meta(WORK_META, true)
	return city

func blank(household: Household, strengths: Dictionary = {}) -> void:
	household.values = {}
	household.value_strengths.clear()
	household.parent_household_id = -1
	household.second_parent_household_id = -1
	household.ties.clear()
	for axis: String in HouseholdCharacter.AXES:
		household.personality[axis] = 0
	for value_id: String in strengths.keys():
		household.value_strengths[value_id] = int(strengths[value_id])

func house(city: City, household: Household, tile: Vector2i) -> void:
	var home: Building = Building.new(-1, Building.BUILDING_HOUSE, tile, Vector2i(2, 2))
	city.add_building(home, household)

func work(city: City, household: Household, type: String, tile: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

# A camp: the household moves next to the trees and cuts for the town. Acquisitive, so it takes hands.
func camp(city: City, cutter: Household, strengths: Dictionary = {"acquisitive": 3}) -> Building:
	blank(cutter, strengths)
	house(city, cutter, CAMP_TILE + Vector2i(0, 6))
	return work(city, cutter, Building.BUILDING_WOODCUTTER, CAMP_TILE)

# A family with a farm to give side time from, far from any trees, with the values that make it want to work.
func hand(city: City, household: Household, farm_at: Vector2i, strengths: Dictionary = {"hands_on": 3, "self_reliant": 3}) -> Building:
	blank(household, strengths)
	house(city, household, HAND_HOME)
	return work(city, household, Building.BUILDING_FARM, farm_at)

func total_timber(city: City) -> int:
	var total: int = 0
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			total += TownWoodland.get_timber(tile)
	return total

func check_camp_works(city: City, cutter: Household, camp_building: Building) -> void:
	_check(camp_building.can_produce() and city.woodland.get_felling_factor(camp_building) > 0.0, "the camp stands by trees and works (factor %.2f)" % city.woodland.get_felling_factor(camp_building))
	_check(FamilyInitiative.get_holding(city, cutter) == camp_building, "its cutter holds it")

func contracts_at(city: City, camp_building: Building) -> Array[Household]:
	var found: Array[Household] = []
	for household: Household in city.households:
		if household.wood_plan == FamilyWood.WORK and household.wood_work_camp == camp_building.id:
			found.append(household)
	return found

# --- The bargain -----------------------------------------------------------------------------------

func test_the_bargain() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	check_camp_works(city, cutter, camp_building)
	var context: Dictionary = FamilyWood.get_context(city)
	var entry: Dictionary = FamilyWood.get_asked_camps(city, family, context)[0]
	var deal: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	_check(bool(deal["ok"]), "a family far from the camp can still strike a bargain: %s" % [deal])
	var price: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var haul: float = float(deal["haul"])
	var least: float = FamilyWood.get_lost_per_day(city, family, FamilyInitiative.get_holding(city, family)) / (price * haul)
	_check(is_equal_approx(float(deal["least"]), least), "its least share is what its time earns at its own work, in wood, over the haul (%.3f)" % least)
	# Equal haggling and wood at its base price: it takes its least and half of what lies above it.
	_check(is_equal_approx(price, TownMarket.get_base_price("wood")), "wood stands at its base price here")
	_check(is_equal_approx(float(deal["share"]), least + (1.0 - least) * 0.5), "share = least + (1 - least) x w_hand / (w_hand + w_cutter): %.3f" % float(deal["share"]))
	_check(float(deal["share"]) >= least and float(deal["share"]) <= 1.0, "it takes no less than its time earns")
	# A haggling cutter keeps more; haggling hands keep more; dear wood raises the cutter's weight.
	blank(cutter, {"acquisitive": 3, "hagglers": 3})
	var hard: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	_check(float(hard["share"]) < float(deal["share"]) and float(hard["share"]) >= least, "a cutter who haggles hard leaves the hand less (%.3f against %.3f)" % [float(hard["share"]), float(deal["share"])])
	blank(cutter, {"acquisitive": 3})
	city.market_prices["wood"] = TownMarket.get_base_price("wood") * 3.0
	var dear: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	_check(float(dear["share"]) < float(dear["least"]) + (1.0 - float(dear["least"])) * 0.5 + 0.0001 and float(dear["share"]) >= float(dear["least"]), "dear wood: the cutter's weight rises and the hand's share beyond its least falls")
	var dear_excess: float = (float(dear["share"]) - float(dear["least"])) / (1.0 - float(dear["least"]))
	_check(is_equal_approx(dear_excess, 1.0 / 4.0), "at three times the base the weights are 1 and 3, so the hand takes a quarter of what lies above its least (%.3f)" % dear_excess)
	city.market_prices["wood"] = TownMarket.get_base_price("wood") * 0.8
	var cheap: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	var cheap_excess: float = (float(cheap["share"]) - float(cheap["least"])) / (1.0 - float(cheap["least"]))
	_check(is_equal_approx(cheap_excess, 0.5), "cheap wood does not raise the hand's weight beyond equal (the cutter's rises only above base)")
	# Its own time worth more than the haul: no deal, and no price cap or floor on what it takes.
	city.market_prices["wood"] = 0.02
	var worthless: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	_check(not bool(worthless["ok"]) and str(worthless["why"]).contains("worth more"), "when its time is worth more at home there is no deal: %s" % worthless["why"])

func test_a_broke_family_works_for_its_wood() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	_check(not bool(FamilyWood.get_make(city, family)["possible"]) and not bool(FamilyWood.get_buy(city, family, 40)["possible"]), "a broke family far from woods can neither gather nor buy")
	HouseholdEconomy.advance_month(city)
	_check(family.wood_plan == FamilyWood.WORK, "it plans to cut on shares: %s (%s)" % [family.wood_plan, family.wood_plan_reason])
	_check(family.wood_work_camp == camp_building.id and family.wood_work_share > 0.0 and family.wood_work_share < 1.0, "with a contract at the camp: camp %d share %.3f" % [family.wood_work_camp, family.wood_work_share])
	_check(family.wood_plan_reason.contains("cutting on shares") and family.wood_plan_reason.contains("Cuts on shares at"), "its reason says so: %s" % family.wood_plan_reason)
	_check(cutter.wood_plan_reason.contains("cut on shares at its camp"), "and the cutter's line names its hands: %s" % cutter.wood_plan_reason)
	_check(family.secondary_activity == "wood" and family.secondary_share > 0.0, "its side time goes to wood (%s, %.1f)" % [family.secondary_activity, family.secondary_share])
	_check(FamilyWood.count_unclosed(city) < FamilyWood.get_gap(city, family) * city.households.size(), "the town's reading counts what the work cuts")
	# It cuts, and receives its part: a month of days.
	var before: int = TownLedger.get_share(family, "wood")
	run_days(city, 30)
	var gained: int = TownLedger.get_share(family, "wood") - before
	_check(gained > 0, "after a month's side work it holds wood of its own (%d)" % gained)
	# A family that has a camp's contract but no plan to work does not cut there.
	family.wood_plan = FamilyWood.DRAW
	_check(FamilyWood.get_contract_camp(city, family) == null, "a contract belongs to the plan to work")

# Days of the town's economy: side work planned and carried out, no production or burning.
func run_days(city: City, days: int) -> void:
	for _day in range(days):
		HouseholdEconomy.plan_day(city)
		HouseholdEconomy.work_day(city)

func test_a_coin_minded_cutter_refuses() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter, {"coin_minded": 1, "acquisitive": 3, "sharing": 3})
	hand(city, family, Vector2i(28, 4))
	_check(camp_building.can_produce(), "the camp works")
	var way: Dictionary = FamilyWood.get_work(city, family, FamilyWood.get_context(city))
	_check(not bool(way["possible"]) and str(way["out"]).contains("wants food, not hands"), "a coin-minded cutter turns the hands away, whatever else it holds: %s" % way["out"])
	HouseholdEconomy.advance_month(city)
	_check(family.wood_plan != FamilyWood.WORK and family.wood_work_camp == -1, "so the family plans another way (%s)" % family.wood_plan)
	_check(family.wood_plan_reason.contains("no woodcutter will take its hands"), "and says why: %s" % family.wood_plan_reason)

func test_an_insular_cutter_takes_kin_and_neighbours() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var kin: Household = city.households[1]
	var stranger: Household = city.households[2]
	var neighbour: Household = city.households[3]
	camp(city, cutter, {"insular": 2, "acquisitive": 3})
	hand(city, kin, Vector2i(28, 4))
	hand(city, stranger, Vector2i(28, 10))
	hand(city, neighbour, Vector2i(28, 16))
	kin.parent_household_id = cutter.id
	# The neighbour's home is a few tiles from the cutter's; the stranger's stays far away.
	neighbour.residence_building_id = city.buildings.size()
	house(city, neighbour, CAMP_TILE + Vector2i(4, 6))
	var context: Dictionary = FamilyWood.get_context(city)
	_check(FamilyWood.is_neighbour(city, cutter, neighbour, context) and not FamilyWood.is_neighbour(city, cutter, stranger, context), "the town's social grid reads one a neighbour and one a stranger")
	var by_family: Dictionary = {}
	for family: Household in [kin, stranger, neighbour]:
		by_family[family.id] = FamilyWood.get_work(city, family, context)
	_check(bool((by_family[kin.id] as Dictionary)["possible"]), "an insular cutter takes kin")
	_check(bool((by_family[neighbour.id] as Dictionary)["possible"]), "and a neighbour")
	var turned: Dictionary = by_family[stranger.id]
	_check(not bool(turned["possible"]) and str(turned["out"]).contains("kin and neighbours"), "but not a stranger: %s" % turned["out"])
	# The same cutter, not insular, takes the stranger.
	blank(cutter, {"acquisitive": 3})
	_check(bool(FamilyWood.get_work(city, stranger, FamilyWood.get_context(city))["possible"]), "an acquisitive cutter takes a stranger")

func test_values_and_grievances_count() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	camp(city, cutter, {"sharing": 1})
	hand(city, family, Vector2i(28, 4))
	var entry: Dictionary = FamilyWood.get_asked_camps(city, family, FamilyWood.get_context(city))[0]
	var deal: Dictionary = FamilyWood.get_deal(city, family, entry, FamilyInitiative.get_holding(city, family))
	var context: Dictionary = FamilyWood.get_context(city)
	var plain: float = FamilyInitiative.sum(FamilyWood.get_hands_offer(city, cutter, family, deal, context)["terms"])
	# Sharing helps kin: the hand is the cutter's child.
	family.parent_household_id = cutter.id
	var kin: float = FamilyInitiative.sum(FamilyWood.get_hands_offer(city, cutter, family, deal, context)["terms"])
	_check(kin > plain, "a sharing cutter weighs its kin more (%.2f against %.2f)" % [kin, plain])
	family.parent_household_id = -1
	# A grievance counts against.
	HouseholdMemory.touch_tie(city, cutter, family, -1, "", 0, "does not return help")
	var grudge: float = FamilyInitiative.sum(FamilyWood.get_hands_offer(city, cutter, family, deal, context)["terms"])
	_check(grudge < plain, "a grievance counts against the hand (%.2f against %.2f)" % [grudge, plain])
	var offer: Dictionary = FamilyWood.get_hands_offer(city, cutter, family, deal, context)
	_check(str(offer["terms"]).contains("grievance"), "and is named: %s" % [offer["terms"]])
	# Shared values count for; clashing ones against.
	HouseholdMemory.touch_tie(city, cutter, family, 0, "", 0, "-")
	cutter.values = {"community": ["common_stores"]}
	family.values = {"community": ["common_stores"]}
	var shared: float = FamilyInitiative.sum(FamilyWood.get_hands_offer(city, cutter, family, deal, context)["terms"])
	_check(shared > plain, "a value they share counts for the hand (%.2f against %.2f)" % [shared, plain])

func test_two_hands_a_camp() -> void:
	# The camps' choice itself: four families ask one camp; it keeps the two it scores best (ties in id order).
	var ordered: Array[Household] = []
	var plans: Dictionary = {}
	var scores: Array[float] = [0.5, 2.0, 2.0, 1.0]
	for i in range(4):
		var family: Household = Household.new()
		family.id = 10 + i
		ordered.append(family)
		plans[family.id] = {"plan": FamilyWood.WORK, "work": {"offers": [{"camp_id": 7, "score": scores[i], "share": 0.5}]}}
	var context: Dictionary = {"rejected": {}}
	var turned_away: int = FamilyWood.match_hands(plans, ordered, context)
	var kept: Array[int] = []
	for family: Household in ordered:
		if (plans[family.id] as Dictionary).has("contract"):
			kept.append(family.id)
	_check(kept == [11, 12] and turned_away == 2, "the camp keeps the two best scores, ties by id: %s, turned away %d" % [kept, turned_away])
	_check((context["rejected"] as Dictionary).has(10) and (context["rejected"] as Dictionary).has(13), "the others are turned away for the month")
	# A family turned away from the first camp asks the next.
	var second: Dictionary = {}
	var second_order: Array[Household] = []
	for i in range(3):
		var family: Household = Household.new()
		family.id = 20 + i
		second_order.append(family)
		second[family.id] = {"plan": FamilyWood.WORK, "work": {"offers": [{"camp_id": 1, "score": 1.0, "share": 0.5}, {"camp_id": 2, "score": 1.0, "share": 0.6}]}}
	var next_context: Dictionary = {"rejected": {}}
	_check(FamilyWood.match_hands(second, second_order, next_context) == 0, "three families, two camps: all placed")
	var at_two: int = 0
	for family: Household in second_order:
		at_two += 1 if int((second[family.id]["contract"] as Dictionary)["camp_id"]) == 2 else 0
	_check(at_two == 1, "the third family goes on to the second camp")
	# In a town: five hands, one camp, the cap of two holds across the whole month's reckoning.
	var city: City = town()
	var cutter: Household = city.households[0]
	var camp_building: Building = camp(city, cutter)
	for i in range(1, 6):
		hand(city, city.households[i], Vector2i(28, 4 + 6 * (i - 1)))
	HouseholdEconomy.advance_month(city)
	var working: Array[Household] = contracts_at(city, camp_building)
	_check(working.size() <= EconomyBalance.WOOD_HANDS_PER_CAMP, "no more than %d hands cut at a camp (%d)" % [EconomyBalance.WOOD_HANDS_PER_CAMP, working.size()])
	_check(working.size() == EconomyBalance.WOOD_HANDS_PER_CAMP, "and the camp fills its two places from five families who would work (%d)" % working.size())
	var refused: int = 0
	for i in range(1, 6):
		var family: Household = city.households[i]
		if family.wood_plan != FamilyWood.WORK:
			refused += 1
			_check(family.wood_work_camp == -1 and family.wood_plan_reason.contains("have their helpers"), "a family without a place says so and has no contract: %s" % family.wood_plan_reason)
	_check(refused == 3, "three families plan another way (%d)" % refused)

func test_the_haul_is_split_and_conserved() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	HouseholdEconomy.advance_month(city)
	_check(family.wood_plan == FamilyWood.WORK, "the family works for wood: %s" % family.wood_plan)
	var rate: float = TownCompact.get_rate(city, "wood")
	var timber_before: int = total_timber(city)
	var hand_before: int = TownLedger.get_share(family, "wood")
	var cutter_before: int = TownLedger.get_share(cutter, "wood")
	var community_before: int = TownLedger.get_community(city, "wood")
	family.gathered_wood = 0.0
	cutter.gathered_wood = 0.0
	run_days(city, 90)
	var cut: int = timber_before - total_timber(city)
	var hand_part: int = TownLedger.get_share(family, "wood") - hand_before
	var cutter_part: int = TownLedger.get_share(cutter, "wood") - cutter_before
	var compact_take: int = TownLedger.get_community(city, "wood") - community_before
	_check(cut > 5, "wood was cut at the camp (%d)" % cut)
	_check(cut == hand_part + cutter_part + compact_take, "wood is conserved: cut %d = family's part %d + cutter's part %d + the compact's take %d" % [cut, hand_part, cutter_part, compact_take])
	var cutter_units: int = cutter_part + compact_take
	var expected_hand: float = float(cut) * family.wood_work_share
	_check(absf(float(hand_part) - expected_hand) <= 2.0, "the family's part is its share of the cut (%d of %d at %.3f)" % [hand_part, cut, family.wood_work_share])
	_check(absf(float(compact_take) - float(cutter_units) * rate) <= 2.0, "and the cutter's part pays the compact's rate (%d of %d at %.2f)" % [compact_take, cutter_units, rate])
	_check(family.gathered_wood < 1.0 and cutter.gathered_wood < 1.0, "only a fraction of a unit is pending on either side: no debt, no credit")
	# A camp that stops producing lapses the contract on the next day.
	camp_building.assigned_household_id = -1
	run_days(city, 1)
	_check(FamilyWood.get_contract_camp(city, family) == null, "a camp that no longer works holds no contract")

func test_a_changed_cutter_lapses_the_contract() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	HouseholdEconomy.advance_month(city)
	_check(family.wood_plan == FamilyWood.WORK and family.wood_work_cutter == cutter.id, "the contract names the cutter it was struck with (%d)" % family.wood_work_cutter)
	_check(FamilyWood.get_contract_camp(city, family) == camp_building, "and holds while that cutter holds the camp")
	var saved: City = GameState.restore_city(GameState.capture_city(city))
	_check(saved.households[1].wood_work_cutter == cutter.id and saved.households[1].wood_work_camp == camp_building.id, "the cutter field saves and loads (%d)" % saved.households[1].wood_work_cutter)
	var heir: Household = city.households[2]
	camp_building.assigned_household_id = heir.id
	_check(FamilyWood.get_contract_camp(city, family) == null, "a camp in other hands holds no contract")
	run_days(city, 1)
	_check(family.wood_work_camp == -1 and family.wood_work_cutter == -1 and family.wood_work_share == 0.0, "and the contract lapses on the next day")

func test_a_family_on_other_side_work_waits_for_a_place() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var camp_building: Building = camp(city, cutter)
	for i in range(1, 4):
		hand(city, city.households[i], Vector2i(28, 4 + 6 * (i - 1)))
	# Family 1 gives a fifth of its days to a garden.
	var gardener: Household = city.households[1]
	gardener.secondary_activity = "food"
	gardener.secondary_share = 0.2
	FamilyWood.advance_month(city)
	_check(gardener.wood_plan == FamilyWood.WORK and gardener.wood_work_camp == -1, "a family on other side work still plans to cut, with no place yet (%s, camp %d)" % [gardener.wood_plan, gardener.wood_work_camp])
	var holders: Array[Household] = contracts_at(city, camp_building)
	_check(holders.size() == 2 and not holders.has(gardener), "the two places go to the families whose side time is free (%d)" % holders.size())
	_check(FamilyWood.get_work_want(city, gardener) == 0, "it is no demand at market while its side time is not wood")
	_check(FamilyWood.is_waiting(city, gardener), "it is waiting")
	var gap: int = gardener.wood_gap
	_check(FamilyWood.count_unclosed(city) >= gap, "its gap stays unclosed while it waits (%d)" % FamilyWood.count_unclosed(city))
	# Its side work winds down under the pull toward wood, and it asks again.
	var months: int = 0
	while gardener.wood_work_camp < 0 and months < 5:
		HouseholdEconomy.advance_month(city)
		months += 1
	_check(gardener.secondary_activity != "food" or gardener.wood_work_camp >= 0, "its garden time winds down within %d months (%s %.1f)" % [months, gardener.secondary_activity, gardener.secondary_share])

func test_live_readings_use_the_real_share() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	var camp_building: Building = camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	for household: Household in city.households:
		household.wood_plan = FamilyWood.HAVE
		household.wood_gap = 0
	contract(family, cutter, camp_building)
	family.wood_gap = 400
	family.secondary_share = 0.3
	var full: float = FamilyWood.get_contract_cover(city, family, 90)
	family.secondary_share = 0.1
	var third: float = FamilyWood.get_contract_cover(city, family, 90)
	_check(full > third and third >= 0.0, "cover follows the share it really gives (%.1f at 0.3, %.1f at 0.1)" % [full, third])
	family.secondary_activity = "food"
	_check(FamilyWood.get_contract_cover(city, family, 90) == 0.0 and FamilyWood.get_work_want(city, family) == 0, "and is nothing while its side time is not wood")
	# The walk comes out of the day: a share no larger than the walk cuts nothing.
	var entry: Dictionary = FamilyWood.get_asked_camps(city, family, FamilyWood.get_context(city))[0]
	var walk: float = FamilyWood.get_commute_share(city, family, camp_building)
	var factor: float = float(entry["factor"])
	_check(FamilyWood.get_work_haul(city, family, factor, walk, walk) == 0.0, "a day's share as short as the walk cuts nothing")
	var rate: float = FamilyWood.get_work_rate(city, family, factor)
	_check(is_equal_approx(FamilyWood.get_work_haul(city, family, factor, walk, 0.3), rate * (0.3 - walk) / 0.3) or walk >= 0.3, "haul = rate x (side - walk) / side")
	# A month's worth, not a horizon's, is what the market is told.
	family.secondary_activity = "wood"
	family.secondary_share = 0.3
	_check(FamilyWood.get_work_want(city, family) <= int(ceil(FamilyWood.get_contract_cover(city, family, 30))), "the work want is a month of its cover")

func summary(city: City) -> Array:
	var rows: Array = []
	for household: Household in city.households:
		rows.append([household.id, household.wood_plan, household.wood_gap, household.wood_plan_reason, household.wood_work_camp, household.wood_work_share])
	return rows

func test_the_same_state_plans_the_same() -> void:
	var plans: Array = []
	for _run in range(2):
		var city: City = town()
		var cutter: Household = city.households[0]
		camp(city, cutter, {"acquisitive": 1})
		for i in range(1, 6):
			hand(city, city.households[i], Vector2i(28, 4 + 6 * (i - 1)), {"hands_on": 1})
		HouseholdEconomy.advance_month(city)
		plans.append(summary(city))
	_check(var_to_str(plans[0]) == var_to_str(plans[1]), "the same state plans the same, contracts and all")
	var worked: int = 0
	for row: Array in plans[0]:
		worked += 1 if row[1] == FamilyWood.WORK else 0
	_check(worked > 0, "and some families did plan to work (%d)" % worked)

# --- Demand at market (S3) -------------------------------------------------------------------------

func test_work_demand_raises_the_price() -> void:
	var prices: Array[float] = []
	var food_before: Array[int] = []
	var food_after: Array[int] = []
	var wants: Array[int] = []
	for arm in range(3):
		# Arm 0: families plan to work (contract in hand); arm 1: the same families plan to draw; arm 2: work
		# planned with the meta off.
		var city: City = town(arm != 2)
		var cutter: Household = city.households[0]
		var camp_building: Building = camp(city, cutter)
		var seller: Household = city.households[5]
		give(city, seller, "wood", int(ceil(FamilyWood.get_keep(city, seller))) + 20)
		for household: Household in city.households:
			household.wood_plan = FamilyWood.HAVE
			household.wood_gap = 0
		for i in range(1, 5):
			var family: Household = city.households[i]
			hand(city, family, Vector2i(28, 4 + 6 * (i - 1)))
			give(city, family, "food", 3000)
			family.wood_gap = 200
			if arm == 1:
				family.wood_plan = FamilyWood.DRAW
			else:
				contract(family, cutter, camp_building)
		wants.append(int(TownMarket.get_wants(city, city.households[1]).get("wood", 0)))
		food_before.append(TownLedger.get_share(city.households[1], "food"))
		TownMarket.hold(city)
		prices.append(TownMarket.get_price(city, "wood"))
		food_after.append(TownLedger.get_share(city.households[1], "food"))
	_check(wants[0] > 0 and wants[1] == 0 and wants[2] == 0, "planned workers want wood at market, drawers do not, and off nobody does (%s)" % [wants])
	_check(prices[0] > prices[1], "planned workers raise wood's price in a short-store market (%.2f against %.2f)" % [prices[0], prices[1]])
	_check(prices[2] == prices[1], "with the meta off the same plans leave the price as the drawers' (%.2f)" % prices[2])
	_check(food_after[0] == food_before[0], "work-planners pay no food at market, whatever they hold (%d to %d)" % [food_before[0], food_after[0]])
	var wanted_sum: int = 0
	var base: float = TownMarket.get_base_price("wood")
	var tuned: City = town()
	var hands_city: Household = tuned.households[0]
	var camp_two: Building = camp(tuned, hands_city)
	var vendor: Household = tuned.households[5]
	give(tuned, vendor, "wood", int(ceil(FamilyWood.get_keep(tuned, vendor))) + 20)
	for household: Household in tuned.households:
		household.wood_plan = FamilyWood.HAVE
		household.wood_gap = 0
	for i in range(1, 5):
		var family: Household = tuned.households[i]
		hand(tuned, family, Vector2i(28, 4 + 6 * (i - 1)))
		contract(family, hands_city, camp_two)
		family.wood_gap = 100
		wanted_sum += FamilyWood.get_work_want(tuned, family)
	TownMarket.hold(tuned)
	var expected: float = snappedf(base * sqrt(float(wanted_sum) / 20.0), 0.01)
	_check(wanted_sum > 20 and is_equal_approx(TownMarket.get_price(tuned, "wood"), expected), "the price is the base times sqrt(demand / supply) with their wants in the demand: %.2f (got %.2f)" % [expected, TownMarket.get_price(tuned, "wood")])

# A family cutting at a camp on a contract it holds (as the month's reckoning writes it), side time on wood.
func contract(family: Household, cutter: Household, camp_building: Building) -> void:
	family.wood_plan = FamilyWood.WORK
	family.wood_work_camp = camp_building.id
	family.wood_work_cutter = cutter.id
	family.wood_work_share = 0.6
	family.secondary_activity = "wood"
	family.secondary_share = 0.3

func give(city: City, household: Household, good: String, amount: int) -> void:
	TownLedger.credit(city, household, good, amount, "made")

# --- WOOD5: wood valued at the family's own need ------------------------------------------------------

func test_need_value() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	var family: Household = city.households[1]
	camp(city, cutter)
	hand(city, family, Vector2i(28, 4))
	var holding: Building = FamilyInitiative.get_holding(city, family)
	var entry: Dictionary = FamilyWood.get_asked_camps(city, family, FamilyWood.get_context(city))[0]
	# A cold family, the community holds nothing for it, wood cheap because nobody with coin wants it.
	city.compact[TownCompact.get_category("wood")] = 0.0
	city.market_prices["wood"] = 0.02
	var off: Dictionary = FamilyWood.get_deal(city, family, entry, holding)
	_check(not bool(off["ok"]), "meta off: at a cheap price its time is worth more at home (no deal)")
	_check(not FamilyWood.is_need_value_on(city) and is_equal_approx(FamilyWood.get_family_worth(city, family), 0.02), "meta off: wood is worth the market price to it")
	city.set_meta(NEED_META, true)
	var base: float = TownMarket.get_base_price("wood")
	var context: Dictionary = FamilyWood.get_context(city)
	var pool: Dictionary = FamilyWood.make_pool({}, true)
	var cover: float = FamilyWood.get_cover_share(city, family, pool, context, FamilyWood.get_horizon_days(family))
	var worth: float = FamilyWood.get_family_worth(city, family, pool, context)
	_check(cover < 0.5, "the community can cover little of its hearth (cover %.2f, supply %.1f, burn %.1f, days %d)" % [cover, FamilyWood.get_supply_in(city, context, FamilyWood.get_horizon_days(family)), FamilyWood.get_pool_need(city, pool, FamilyWood.get_horizon_days(family)), FamilyWood.get_horizon_days(family)])
	_check(is_equal_approx(worth, maxf(0.02, base * (1.0 - cover))), "its wood is worth base x the uncovered share (%.3f)" % worth)
	_check(is_equal_approx(TownMarket.get_price(city, "wood"), 0.02), "the market price itself is untouched")
	var on: Dictionary = FamilyWood.get_deal(city, family, entry, holding, pool, context)
	_check(bool(on["ok"]), "meta on: the cold family now gets a deal at the same low price: %s" % [on])
	_check(is_equal_approx(float(on["least"]), FamilyWood.get_lost_per_day(city, family, holding) / (worth * float(on["haul"]))), "its least share reads its own worth")
	_check(is_equal_approx(float(on["price"]), 0.02), "the cutter's side still reads the market price")
	# A covered family: the community's store holds its whole hearth, so the price is what it counts.
	city.resources["wood"] = 1000000
	city.market_prices["wood"] = base * 0.3
	var covered: float = FamilyWood.get_cover_share(city, family, pool, FamilyWood.get_context(city), FamilyWood.get_horizon_days(family))
	_check(is_equal_approx(covered, 1.0), "a store that holds it all covers it (%.2f)" % covered)
	var on_covered: Dictionary = FamilyWood.get_deal(city, family, entry, holding)
	city.remove_meta(NEED_META)
	var off_covered: Dictionary = FamilyWood.get_deal(city, family, entry, holding)
	_check(is_equal_approx(float(on_covered["least"]), float(off_covered["least"])) and is_equal_approx(float(on_covered["share"]), float(off_covered["share"])), "a covered family's least share is unchanged (%.3f)" % float(on_covered["least"]))
	# wood_need_value alone, without work_for_wood, does nothing.
	var alone: City = town(false)
	alone.set_meta(NEED_META, true)
	_check(not FamilyWood.is_need_value_on(alone), "wood_need_value needs work_for_wood")

# --- Off, and a loaded game --------------------------------------------------------------------------

func test_off_changes_nothing() -> void:
	# The reference town with wood_reckoning on, as it played before WOOD4: its fingerprint is pinned.
	var reckoned: City = Reference.make()
	reckoned.set_meta(META, true)
	Reference.play(reckoned, 150)
	var md5: String = Reference.fingerprint(reckoned)
	_check(md5 == WOOD_RECKONING_REFERENCE_MD5, "with work_for_wood off the WOOD3 behaviour is unchanged: %s, expected %s" % [md5, WOOD_RECKONING_REFERENCE_MD5])
	for household: Household in reckoned.households:
		_check(household.wood_work_camp == -1 and household.wood_work_share == 0.0 and household.wood_plan != FamilyWood.WORK, "no family works for wood with the meta off")
	# work_for_wood without wood_reckoning does nothing at all.
	var alone: City = Reference.make()
	alone.set_meta(WORK_META, true)
	Reference.play(alone, 150)
	var plain: City = Reference.make()
	Reference.play(plain, 150)
	_check(Reference.fingerprint(alone) == Reference.fingerprint(plain), "work_for_wood needs wood_reckoning: alone it changes nothing")
	# The off town's plans are written with no work way.
	var off: City = town(false)
	camp(off, off.households[0])
	hand(off, off.households[1], Vector2i(28, 4))
	HouseholdEconomy.advance_month(off)
	_check(off.households[1].wood_plan != FamilyWood.WORK and not off.households[1].wood_plan_reason.contains("cutting on shares"), "off, a family's reasons never mention cutting on shares: %s" % off.households[1].wood_plan_reason)
	_check(FamilyWood.get_ways(off) == FamilyWood.WAYS, "off, the ways are make, buy, draw")

# A town of a camp and hands in midwinter, month planned and some days cut, saved and loaded (metas set again:
# they are comparison switches, not saved), goes on 30 days the same.
func test_a_loaded_winter_goes_on_the_same() -> void:
	var original: City = town()
	original.day_of_year = 290
	_check(original.get_season_index() == 3, "it is winter (season %d, day %d)" % [original.get_season_index(), original.get_day_of_year()])
	var camp_building: Building = camp(original, original.households[0])
	for i in range(1, 4):
		hand(original, original.households[i], Vector2i(28, 4 + 6 * (i - 1)))
	HouseholdEconomy.advance_month(original)
	run_days(original, 7)
	_check(contracts_at(original, camp_building).size() == 2, "two families hold contracts at the save (%d)" % contracts_at(original, camp_building).size())
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta(META, true)
	loaded.set_meta(WORK_META, true)
	for i in range(original.households.size()):
		var a: Household = original.households[i]
		var b: Household = loaded.households[i]
		_check(a.wood_work_camp == b.wood_work_camp and is_equal_approx(a.wood_work_share, b.wood_work_share) and is_equal_approx(a.gathered_wood, b.gathered_wood), "a loaded town keeps family %d's contract (%d, %.3f)" % [a.id, a.wood_work_camp, a.wood_work_share])
	# Days 8 to 30 of the month, then the next month's reckoning and 30 days more.
	for city: City in [original, loaded]:
		run_days(city, 23)
	_check(Reference.fingerprint(loaded) == Reference.fingerprint(original), "the rest of the month goes the same (days 8 to 30)")
	for city: City in [original, loaded]:
		HouseholdEconomy.advance_month(city)
		run_days(city, 30)
	_check(var_to_str(summary(loaded)) == var_to_str(summary(original)), "the plans and contracts of the next month are the same")
	_check(Reference.fingerprint(loaded) == Reference.fingerprint(original), "and so is the whole town after 30 days more")
	var hands: int = 0
	for household: Household in original.households:
		hands += TownLedger.get_share(household, "wood")
	_check(hands > 0, "families cut wood in that month (%d)" % hands)

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
