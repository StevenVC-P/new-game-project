extends SceneTree

# A family's own wood: make, buy or draw (WOOD2 slices 1 and 2; docs/sprint/briefs/WOOD2_scarcity_value.md),
# behind the city meta "wood_reckoning", off by default. Constructed cases: the gap, each way's cost and
# the culture terms, plans that follow, the plan's fields saved, the wiring (side work, waiting risk, market
# wants, wood's price with no clamp), and "off writes nothing". With the meta off the pinned reference
# towns (TOOLR's, FUEL1's) prove play is unchanged field for field.
#
# Scores carry a seeded unknown of up to +-FamilyInitiative.NOISE a way, so where a test asserts a plan
# the cases are built to a margin over twice that, and elsewhere it asserts the noise-free terms.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const META: String = "wood_reckoning"
const FAR: Vector2i = Vector2i(10, 5)
const NEAR: Vector2i = Vector2i(52, 20)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_gap()
	test_a_farmer_far_from_woods_buys_or_draws()
	test_a_self_reliant_family_near_woods_gathers()
	test_a_proud_family_avoids_drawing()
	test_a_family_with_no_food_cannot_buy()
	test_culture_terms()
	test_the_same_state_plans_the_same()
	test_the_plan_is_saved()
	test_off_writes_nothing()
	test_side_work_cost()
	test_the_towns_reading()
	test_market_wants()
	test_price_has_no_clamp()
	test_a_played_town()
	if failure_count > 0:
		push_error("Wood reckoning validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Wood reckoning validation passed.")
	quit()

# An autumn town under the shared compact, every family blank of values with a home far from the woods
# and no food or wood of its own, and the meta on or off.
func town(on: bool = true) -> City:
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
	if on:
		city.set_meta(META, true)
	return city

func blank(household: Household, strengths: Dictionary = {}) -> void:
	household.values = {}
	household.value_strengths.clear()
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

func give(city: City, household: Household, good: String, amount: int) -> void:
	TownLedger.credit(city, household, good, amount, "made")

# A way's terms summed, without the unknown.
func terms(plan: Dictionary, way: String) -> float:
	return FamilyInitiative.sum((plan["ways"] as Dictionary)[way]["terms"])

func test_the_gap() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	var need: float = FamilyWood.get_need(city, family)
	_check(need > 10.0, "an autumn family's winter need is real wood: %.1f" % need)
	_check(FamilyWood.get_gap(city, family) == int(ceil(need)), "with no wood of its own the gap is its need")
	give(city, family, "wood", int(ceil(need)) + 5)
	_check(FamilyWood.get_gap(city, family) == 0 and FamilyWood.get_plan(city, family)["plan"] == FamilyWood.HAVE, "a family with its winter's wood has no gap and reckons no further")
	var own: Household = city.households[1]
	var before: int = FamilyWood.get_gap(city, own)
	work(city, own, Building.BUILDING_WOODCUTTER, NEAR)
	_check(FamilyWood.get_expected_cutting(city, own) > 0.0 and FamilyWood.get_gap(city, own) < before, "a woodcutter's own cutting to winter's end counts in what it has (%d, was %d)" % [FamilyWood.get_gap(city, own), before])
	var thrifty: City = town()
	var bare: float = FamilyWood.get_need(thrifty, thrifty.households[0])
	thrifty.households[0].value_strengths["thrifty"] = 2
	_check(FamilyWood.get_need(thrifty, thrifty.households[0]) > bare * 1.2, "a thrifty family plans for more")
	# In winter's last days the need to winter's end is small.
	var late: City = town()
	late.day_of_year = 355
	_check(FamilyWood.get_need(late, late.households[0]) < need * 0.1, "the need to winter's end shrinks as winter passes")

func test_a_farmer_far_from_woods_buys_or_draws() -> void:
	var city: City = town()
	var farmer: Household = city.households[0]
	work(city, farmer, Building.BUILDING_FARM, Vector2i(28, 4))
	# Another family has wood to sell, and the farmer has food to pay with.
	give(city, city.households[1], "wood", 400)
	give(city, farmer, "food", 600)
	var plan: Dictionary = FamilyWood.get_plan(city, farmer)
	var make: Dictionary = (plan["ways"] as Dictionary)[FamilyWood.MAKE]
	_check(not bool(make["possible"]) and str(make["out"]).contains("no woods"), "far from the woods it cannot gather, and says so")
	_check(plan["plan"] == FamilyWood.BUY or plan["plan"] == FamilyWood.DRAW, "so it buys or draws: %s" % plan["plan"])
	_check(terms(plan, FamilyWood.BUY) > terms(plan, FamilyWood.DRAW), "with food and wood on offer buying outscores a store with no wood in it (%.2f against %.2f)" % [terms(plan, FamilyWood.BUY), terms(plan, FamilyWood.DRAW)])
	# A farmer near the woods still finds its own work dear against the market's price.
	var near: City = town()
	var close: Household = near.households[0]
	house(near, close, NEAR)
	work(near, close, Building.BUILDING_FARM, Vector2i(28, 4))
	var gather: Dictionary = FamilyWood.get_make(near, close)
	_check(bool(gather["possible"]) and float(gather["per_wood"]) > 0.0, "a farmer's time has a price: gathering costs %.2f food a wood against %.2f at market" % [float(gather["per_wood"]), TownMarket.get_price(near, "wood")])
	var idle: Household = near.households[1]
	house(near, idle, NEAR)
	_check(float(FamilyWood.get_make(near, idle)["per_wood"]) == 0.0, "a family with no holding gives up nothing to gather")
	# A holding whose goods are worth more makes its family's time dearer.
	var smith: Household = near.households[2]
	house(near, smith, NEAR)
	work(near, smith, Building.BUILDING_TOOLMAKER, Vector2i(12, 12))
	_check(float(FamilyWood.get_make(near, smith)["per_wood"]) > float(gather["per_wood"]), "a toolmaker's hours are worth more than a farmer's, so its gathering costs more")

func test_a_self_reliant_family_near_woods_gathers() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	house(city, family, NEAR)
	blank(family, {"self_reliant": 2})
	give(city, city.households[1], "wood", 400)
	give(city, family, "food", 600)
	var plan: Dictionary = FamilyWood.get_plan(city, family)
	_check(plan["plan"] == FamilyWood.MAKE, "a self-reliant family with time on its hands and woods near gathers, though it could buy: %s" % plan["plan"])
	_check(str(plan["reason"]).contains("it would rather cut its own"), "and says why: %s" % plan["reason"])
	_check(terms(plan, FamilyWood.MAKE) > terms(plan, FamilyWood.BUY) + 2.0 * FamilyInitiative.NOISE, "by more than the unknown could turn")
	# The same family without the value: idle time is free, so gathering still beats a price in food.
	blank(family)
	var plain: Dictionary = FamilyWood.get_plan(city, family)
	_check(terms(plain, FamilyWood.MAKE) > terms(plain, FamilyWood.BUY), "idle time costs nothing, so gathering beats buying even without the value")

func test_a_proud_family_avoids_drawing() -> void:
	var city: City = town()
	city.resources["wood"] = 3000
	TownLedger.credit(city, city.households[3], "wood", 0, "made")
	# The community's store holds plenty: an ordinary family that holds to common stores draws.
	var common: Household = city.households[0]
	blank(common, {"common_stores": 3, "coin_minded": 0})
	var proud: Household = city.households[1]
	blank(proud, {"proud": 3, "coin_minded": 3})
	for household: Household in [common, proud]:
		give(city, household, "food", 600)
	give(city, city.households[2], "wood", 400)
	_check(TownLedger.get_community(city, "wood") > 1000, "the community holds wood: %d" % TownLedger.get_community(city, "wood"))
	_check(TownRelease.get_stance(city, proud) == TownRelease.PROUD, "a proud family's stance is proud")
	var drawer: Dictionary = FamilyWood.get_plan(city, common)
	var avoider: Dictionary = FamilyWood.get_plan(city, proud)
	_check(drawer["plan"] == FamilyWood.DRAW, "a family that holds to common stores draws from a full store: %s" % drawer["plan"])
	_check(avoider["plan"] != FamilyWood.DRAW, "a proud family does not draw while it can buy: %s" % avoider["plan"])
	_check(str(((avoider["ways"] as Dictionary)[FamilyWood.DRAW]["terms"] as Array).map(func(t: Dictionary) -> String: return str(t["reason"]))).contains("too proud"), "its reason for not drawing is pride")

func test_a_family_with_no_food_cannot_buy() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	give(city, city.households[1], "wood", 400)
	_check(TownMarket.get_food_budget(city, family) <= 0.0, "the family has no food to spare: %.1f" % TownMarket.get_food_budget(city, family))
	var plan: Dictionary = FamilyWood.get_plan(city, family)
	var buy: Dictionary = (plan["ways"] as Dictionary)[FamilyWood.BUY]
	_check(not bool(buy["possible"]) and str(buy["out"]) == "it has no food to spare to buy wood", "buying is scored out: %s" % buy["out"])
	_check(plan["plan"] != FamilyWood.BUY, "and it does not plan to buy")
	_check(str(plan["reason"]).contains("it has no food to spare to buy wood"), "the family's reason says so: %s" % plan["reason"])
	HouseholdEconomy.advance_month(city)
	_check(family.wood_plan_reason.contains("no food to spare to buy wood") and family.wood_gap > 0, "and the saved reason the same")

func test_culture_terms() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	give(city, family, "food", 600)
	give(city, city.households[1], "wood", 400)
	house(city, family, NEAR)
	blank(family)
	var base: Dictionary = FamilyWood.get_plan(city, family)
	blank(family, {"hands_on": 2})
	_check(terms(FamilyWood.get_plan(city, family), FamilyWood.MAKE) - terms(base, FamilyWood.MAKE) == 2.0 * EconomyBalance.WOOD_HANDS_ON_WEIGHT, "hands-on pulls toward gathering")
	# (At strength 2 private holdings also make a hoarder, TownRelease's stance, which draws first: a
	# strength of 1 shows the term alone.)
	blank(family, {"private_holdings": 1})
	_check(is_equal_approx(terms(FamilyWood.get_plan(city, family), FamilyWood.DRAW) - terms(base, FamilyWood.DRAW), -EconomyBalance.WOOD_PRIVATE_HOLDINGS_WEIGHT), "private holdings pull away from drawing")
	blank(family, {"coin_minded": 2})
	_check(terms(FamilyWood.get_plan(city, family), FamilyWood.BUY) - terms(base, FamilyWood.BUY) == 2.0 * EconomyBalance.WOOD_COIN_MINDED_WEIGHT, "coin-minded pulls toward buying")
	blank(family, {"insular": 2})
	var cost_plain: float = float(FamilyWood.get_buy(city, family, 50)["price"])
	_check(cost_plain > TownMarket.get_price(city, "wood"), "an insular family pays more for the same wood")
	blank(family, {"hagglers": 3})
	_check(float(FamilyWood.get_buy(city, family, 50)["price"]) < TownMarket.get_price(city, "wood"), "a haggler pays less")
	blank(family)
	city.resources["wood"] = int(city.resources["wood"]) + 100
	var plain_cover: float = FamilyWood.get_draw_cover(city, family, 40, 40)
	family.personality[HouseholdCharacter.RISK] = -2
	_check(plain_cover == 40.0 and FamilyWood.get_draw_cover(city, family, 40, 40) < plain_cover, "a cautious family discounts what the store will cover")

func test_the_same_state_plans_the_same() -> void:
	var plans: Array = []
	for _run in range(2):
		var city: City = town()
		give(city, city.households[1], "wood", 400)
		give(city, city.households[0], "food", 600)
		house(city, city.households[2], NEAR)
		HouseholdEconomy.advance_month(city)
		var summary: Array = []
		for household: Household in city.households:
			summary.append([household.id, household.wood_plan, household.wood_gap, household.wood_plan_reason])
		plans.append(summary)
	_check(var_to_str(plans[0]) == var_to_str(plans[1]), "the same state plans the same, reasons and all")
	var kinds: Dictionary = {}
	for entry: Array in plans[0]:
		kinds[entry[1]] = true
		_check(entry[1] != "" and (entry[2] > 0 or entry[1] == FamilyWood.HAVE), "every family has a plan: %s" % [entry])
	_check(not kinds.is_empty(), "plans were written")

func test_the_plan_is_saved() -> void:
	var city: City = town()
	give(city, city.households[1], "wood", 400)
	HouseholdEconomy.advance_month(city)
	var loaded: City = GameState.restore_city(GameState.capture_city(city))
	for i in range(city.households.size()):
		var a: Household = city.households[i]
		var b: Household = loaded.households[i]
		_check(a.wood_plan == b.wood_plan and a.wood_gap == b.wood_gap and a.wood_plan_reason == b.wood_plan_reason and a.wood_plan != "", "a loaded town keeps family %d's plan: %s" % [a.id, a.wood_plan])
	loaded.set_meta(META, true)
	HouseholdEconomy.advance_month(loaded)
	HouseholdEconomy.advance_month(city)
	for i in range(city.households.size()):
		_check(city.households[i].wood_plan_reason == loaded.households[i].wood_plan_reason, "and plans again as the original would")

func test_off_writes_nothing() -> void:
	var city: City = town(false)
	give(city, city.households[1], "wood", 400)
	HouseholdEconomy.advance_month(city)
	for household: Household in city.households:
		_check(household.wood_plan == "" and household.wood_gap == 0 and household.wood_plan_reason == "", "with the meta off no plan is written")
	_check(not FamilyWood.is_on(city), "the reckoning is off")
	# And the market's old want and keep stand.
	var family: Household = city.households[0]
	var winter: float = TownFuel.get_household_need(city, family, 3) * float(EconomyBalance.MARKET_WANTS_FUEL_DAYS)
	_check(TownMarket.get_keep(city, family, "wood") == int(ceil(winter)), "the keep is the old one: a winter's days at its pace")

func test_side_work_cost() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	house(city, family, NEAR)
	work(city, family, Building.BUILDING_FARM, Vector2i(28, 4))
	var holding: Building = FamilyInitiative.get_holding(city, family)
	var desire: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "wood", {})
	var reasons: Array = (desire["terms"] as Array).map(func(t: Dictionary) -> String: return str(t["reason"]))
	_check(bool(desire["possible"]) and not reasons.has("it would take time from its own work"), "under the meta wood's side work no longer pays the flat cost")
	_check(str(reasons).contains("worth"), "it pays what its own work would have made instead: %s" % [reasons])
	var off: City = town(false)
	var other: Household = off.households[0]
	house(off, other, NEAR)
	work(off, other, Building.BUILDING_FARM, Vector2i(28, 4))
	var plain: Dictionary = HouseholdEconomy.get_secondary_desire(off, other, FamilyInitiative.get_holding(off, other), "wood", {})
	_check((plain["terms"] as Array).any(func(t: Dictionary) -> bool: return t["reason"] == "it would take time from its own work"), "off, the flat cost stands")
	# Its plan to gather pulls the side work up, by the share of its need the gap is.
	family.wood_plan = FamilyWood.MAKE
	family.wood_gap = int(FamilyWood.get_need(city, family))
	var pulled: Dictionary = HouseholdEconomy.get_secondary_desire(city, family, holding, "wood", {})
	var pulls: Array = (pulled["terms"] as Array).filter(func(t: Dictionary) -> bool: return str(t["reason"]).begins_with("gathering is cheaper"))
	_check(pulls.size() == 1 and is_equal_approx(float(pulls[0]["weight"]), EconomyBalance.WOOD_PLAN_MAKE_WEIGHT * minf(1.0, float(family.wood_gap) / FamilyWood.get_need(city, family))), "a plan to gather adds its pull to the side work: %s" % [pulls])
	# Taking up woodcutting: its own reason to cut.
	var cutter: Dictionary = FamilyInitiative.get_work_desire(city, family, "woodcutter")
	_check(str(cutter["terms"]).contains("short") and str(cutter["terms"]).contains("could cut its own"), "taking up woodcutting adds its own reason: it is short wood and could cut its own")

func test_the_towns_reading() -> void:
	# Hearths with no wood and no food to buy it with, in a town whose woodcutters hold plenty: the
	# whole-store reading says no risk (one family's pile is the town's), the families' reading says there is.
	var city: City = town()
	TownLedger.credit(city, city.households[5], "wood", 900, "made")
	for household: Household in city.households:
		var food: int = TownLedger.get_share(household, "food")
		if food > 0:
			TownLedger.charge(household, "food", food)
	_check(FamilyInitiative.get_waiting_risk(city, TownInfluence.ACTIVITY_WOOD) == 0.0, "with 900 wood in one family's hands the whole store reads no risk")
	HouseholdEconomy.advance_month(city)
	var risk: float = FamilyInitiative.get_waiting_risk(city, TownInfluence.ACTIVITY_WOOD)
	_check(risk > 0.0 and risk <= EconomyBalance.WOOD_UNCLOSED_RISK, "the families' own gaps no plan closes read a risk: %.2f" % risk)
	_check(GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_WOOD), "and the town is short of wood for those who read it")
	# Everyone has theirs: no risk.
	var warm: City = town()
	for household: Household in warm.households:
		give(warm, household, "wood", 200)
	HouseholdEconomy.advance_month(warm)
	_check(FamilyInitiative.get_waiting_risk(warm, TownInfluence.ACTIVITY_WOOD) == 0.0, "with every family holding its winter's wood the reading is none")

func test_market_wants() -> void:
	var city: City = town()
	give(city, city.households[1], "wood", 400)
	give(city, city.households[0], "food", 600)
	HouseholdEconomy.advance_month(city)
	var buyer: Household = city.households[0]
	var planned: int = buyer.wood_gap if buyer.wood_plan == FamilyWood.BUY else 0
	_check(int(TownMarket.get_wants(city, buyer).get("wood", 0)) == planned, "its market want for wood is its planned purchase (%d)" % planned)
	_check(buyer.wood_plan != FamilyWood.BUY or planned > 0, "a family that plans to buy wants wood")
	# Wood a family holds beyond its need is on offer.
	var seller: Household = city.households[1]
	_check(int(TownMarket.get_offers(city, seller).get("wood", 0)) == TownLedger.get_share(seller, "wood") - int(ceil(FamilyWood.get_keep(city, seller))), "what it holds beyond its winter's need is what it offers")
	# The community buys for the families who will draw.
	city.set_meta(TownMarket.COMMUNITY_BUYS_WOOD, true)
	var drawing: int = 0
	for household: Household in city.households:
		drawing += household.wood_gap if household.wood_plan == FamilyWood.DRAW else 0
	_check(TownMarket.get_community_wood_want(city) >= drawing, "the community's want covers the families who will draw (%d)" % drawing)

func test_price_has_no_clamp() -> void:
	var city: City = town()
	# Five families want 200 wood each; one has 20 spare.
	var base: float = TownMarket.get_base_price("wood")
	for i in range(5):
		var household: Household = city.households[i]
		household.wood_plan = FamilyWood.BUY
		household.wood_gap = 200
		give(city, household, "food", 3000)
	var seller: Household = city.households[5]
	give(city, seller, "wood", int(ceil(FamilyWood.get_keep(city, seller))) + 20)
	TownMarket.hold(city)
	var price: float = TownMarket.get_price(city, "wood")
	var expected: float = snappedf(base * sqrt(1000.0 / 20.0), 0.01)
	_check(price > 2.0 * base, "wood's price rises above twice its base when demand far exceeds supply: %.2f against base %.2f" % [price, base])
	_check(is_equal_approx(price, expected), "it is the base times sqrt(demand / supply), %.2f (got %.2f)" % [expected, price])
	_check(float(city.market_last["wood"]["price"]) == price, "and it is the price the market day traded at")
	# Plenty against little demand: no floor either, and never zero.
	var glut: City = town()
	var wanter: Household = glut.households[0]
	wanter.wood_plan = FamilyWood.BUY
	wanter.wood_gap = 1
	give(glut, wanter, "food", 3000)
	give(glut, glut.households[5], "wood", int(ceil(FamilyWood.get_keep(glut, glut.households[5]))) + 2000)
	TownMarket.hold(glut)
	var cheap: float = TownMarket.get_price(glut, "wood")
	_check(cheap < 0.5 * TownMarket.get_base_price("wood") and cheap > 0.0, "and falls below half its base when wood is plentiful: %.2f" % cheap)
	# No supply: nothing trades and the last price stands (the base before there was one).
	var dry: City = town()
	var asker: Household = dry.households[0]
	asker.wood_plan = FamilyWood.BUY
	asker.wood_gap = 50
	give(dry, asker, "food", 3000)
	TownMarket.hold(dry)
	_check(not dry.market_traded.has("wood") and TownMarket.get_price(dry, "wood") == base, "with no wood on offer nothing trades and the price is the base")
	dry.market_prices["wood"] = 4.5
	TownMarket.hold(dry)
	_check(TownMarket.get_price(dry, "wood") == 4.5, "the last price stands with no supply")
	# Off, the clamp stands.
	var capped: City = town(false)
	for i in range(5):
		give(capped, capped.households[i], "food", 3000)
	give(capped, capped.households[5], "wood", int(ceil(TownFuel.get_household_need(capped, capped.households[5], 3) * float(EconomyBalance.MARKET_WANTS_FUEL_DAYS))) + 1)
	TownMarket.hold(capped)
	_check(TownMarket.get_price(capped, "wood") <= 2.0 * base + 0.01, "with the meta off wood's price keeps its ceiling")

# A reference town played a season through with the meta on plans every month and trades without error.
func test_a_played_town() -> void:
	var city: City = Reference.make()
	city.set_meta(META, true)
	Reference.play(city, 150)
	var planned: int = 0
	for household: Household in city.households:
		planned += 1 if household.wood_plan != "" else 0
	_check(planned == city.households.size(), "every family of a played town has reckoned its wood: %d of %d" % [planned, city.households.size()])

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
