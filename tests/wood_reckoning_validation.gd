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
	test_the_horizon_follows_values()
	test_surplus_is_shared()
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
	test_nothing_trades_for_nothing()
	test_a_make_plan_nobody_can_carry_out()
	test_buyers_close_only_what_they_can_pay()
	test_a_woodcutter_offers_beyond_its_own_cutting()
	test_the_community_buys_a_month_at_a_time()
	test_the_communitys_intake_counts()
	test_the_horizon_changes_the_flow()
	test_the_cover_matches_what_the_hearths_draw()
	test_the_same_seed_plans_the_same_with_the_flow()
	test_the_drawers_are_stable()
	test_the_reach_bugs()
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
	_check(need > 3.0, "an autumn family's winter need is real wood: %.1f" % need)
	_check(FamilyWood.get_gap(city, family) == int(ceil(need)), "with no wood of its own the gap is its need")
	give(city, family, "wood", int(ceil(need)) + 5)
	_check(FamilyWood.get_gap(city, family) == 0 and FamilyWood.get_plan(city, family)["plan"] == FamilyWood.HAVE, "a family with its winter's wood has no gap and reckons no further")
	var own: Household = city.households[1]
	var before: int = FamilyWood.get_gap(city, own)
	work(city, own, Building.BUILDING_WOODCUTTER, NEAR)
	_check(FamilyWood.get_expected_cutting(city, own) > 0.0 and FamilyWood.get_gap(city, own) < before, "a woodcutter's own cutting over its horizon counts in what it has (%d, was %d)" % [FamilyWood.get_gap(city, own), before])
	# In winter's last days a neutral family's three months reach into spring, so its need is small beside
	# the autumn one (and still not the winter's pace over three months).
	var late: City = town()
	late.day_of_year = 355
	_check(FamilyWood.get_need(late, late.households[0]) < need * 0.5, "the need over the horizon shrinks as winter passes")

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
	_check(not bool(FamilyWood.get_make(near, idle)["possible"]), "a family with no holding has no side time to gather in")
	# A holding whose goods are worth more makes its family's time dearer.
	var smith: Household = near.households[2]
	house(near, smith, NEAR)
	work(near, smith, Building.BUILDING_TOOLMAKER, Vector2i(12, 12))
	_check(float(FamilyWood.get_make(near, smith)["per_wood"]) > float(gather["per_wood"]), "a toolmaker's hours are worth more than a farmer's, so its gathering costs more")

func test_a_self_reliant_family_near_woods_gathers() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	house(city, family, NEAR)
	work(city, family, Building.BUILDING_FARM, Vector2i(28, 4))
	blank(family, {"hands_on": 3})
	give(city, city.households[1], "wood", 400)
	give(city, family, "food", 600)
	var plan: Dictionary = FamilyWood.get_plan(city, family)
	_check(plan["plan"] == FamilyWood.MAKE, "a hands-on family with a holding to take side time from and woods near gathers, though it could buy: %s" % plan["plan"])
	_check(str(plan["reason"]).contains("it would rather cut its own"), "and says why: %s" % plan["reason"])
	_check(terms(plan, FamilyWood.MAKE) > terms(plan, FamilyWood.BUY) + 2.0 * FamilyInitiative.NOISE, "by more than the unknown could turn")
	# Self-reliance is not counted here again: the draw stance (TownRelease) already reads it.
	var plain_terms: float = terms(plan, FamilyWood.MAKE)
	blank(family, {"self_reliant": 2})
	_check(terms(FamilyWood.get_plan(city, family), FamilyWood.MAKE) == terms(plan, FamilyWood.MAKE) - 3.0 * EconomyBalance.WOOD_HANDS_ON_WEIGHT, "self-reliant adds no term to gathering of its own (%.2f)" % plain_terms)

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
	work(city, family, Building.BUILDING_FARM, Vector2i(28, 4))
	blank(family)
	var base: Dictionary = FamilyWood.get_plan(city, family)
	blank(family, {"hands_on": 2})
	_check(terms(FamilyWood.get_plan(city, family), FamilyWood.MAKE) - terms(base, FamilyWood.MAKE) == 2.0 * EconomyBalance.WOOD_HANDS_ON_WEIGHT, "hands-on pulls toward gathering")
	# Private holdings are read by TownRelease's stance, not added to the draw again here.
	blank(family, {"private_holdings": 1})
	_check(is_equal_approx(terms(FamilyWood.get_plan(city, family), FamilyWood.DRAW), terms(base, FamilyWood.DRAW)), "private holdings add no draw term of their own")
	blank(family, {"coin_minded": 2})
	_check(terms(FamilyWood.get_plan(city, family), FamilyWood.BUY) - terms(base, FamilyWood.BUY) == 2.0 * EconomyBalance.WOOD_COIN_MINDED_WEIGHT, "coin-minded pulls toward buying")
	blank(family, {"insular": 2})
	var cost_plain: float = float(FamilyWood.get_buy(city, family, 50)["price"])
	_check(cost_plain > TownMarket.get_price(city, "wood"), "an insular family pays more for the same wood")
	blank(family, {"hagglers": 3})
	_check(float(FamilyWood.get_buy(city, family, 50)["price"]) < TownMarket.get_price(city, "wood"), "a haggler pays less")
	blank(family)
	city.resources["wood"] = int(city.resources["wood"]) + 100
	var plain_cover: float = FamilyWood.get_draw_cover(family, 40, 1.0)
	family.personality[HouseholdCharacter.RISK] = -2
	_check(plain_cover == 40.0 and FamilyWood.get_draw_cover(family, 40, 1.0) < plain_cover, "a cautious family discounts what the store will cover")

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
	var month: float = minf(1.0, float(EconomyBalance.COMMUNITY_WOOD_DAYS) / float(FamilyWood.get_horizon_days(city.households[0])))
	_check(TownMarket.get_community_wood_want(city) >= int(floor(float(drawing) * month)), "the community's want covers a month of what the families who will draw lack (%d, a month %.2f)" % [drawing, month])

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

# Families all settled (have), but the ones a case sets plans for.
func settle(city: City) -> void:
	for household: Household in city.households:
		household.wood_plan = FamilyWood.HAVE
		household.wood_gap = 0

func test_nothing_trades_for_nothing() -> void:
	# One buyer's single unit is paid for with nothing (the price is a fraction of a food): it does not
	# trade. This is no trade for nothing, not a price floor: the price stays whatever demand and supply make it.
	var city: City = town()
	var wanter: Household = city.households[0]
	var seller: Household = city.households[5]
	settle(city)
	wanter.wood_plan = FamilyWood.BUY
	wanter.wood_gap = 1
	give(city, wanter, "food", 3000)
	give(city, seller, "wood", int(ceil(FamilyWood.get_keep(city, seller))) + 2000)
	var food_before: int = TownLedger.get_share(wanter, "food")
	TownMarket.hold(city)
	var price: float = TownMarket.get_price(city, "wood")
	_check(price < 0.5, "the price is a fraction of a food: %.2f" % price)
	_check(not city.market_traded.has("wood") and TownLedger.get_share(wanter, "wood") == 0 and TownLedger.get_share(wanter, "food") == food_before, "a unit whose payment rounds to nothing does not trade")
	# A second buyer who pays something does trade, and the first still goes without.
	var other: Household = city.households[1]
	other.wood_plan = FamilyWood.BUY
	other.wood_gap = 20
	give(city, other, "food", 3000)
	TownMarket.hold(city)
	_check(int(city.market_traded.get("wood", 0)) > 0 and TownLedger.get_share(other, "wood") > 0, "a buyer who pays does trade")
	_check(TownLedger.get_share(wanter, "wood") == 0, "and the one whose unit would cost nothing still does not")

func test_a_make_plan_nobody_can_carry_out() -> void:
	var city: City = town()
	var idle: Household = city.households[0]
	house(city, idle, NEAR)
	blank(idle, {"hands_on": 3})
	var make: Dictionary = FamilyWood.get_make(city, idle)
	_check(not bool(make["possible"]) and str(make["out"]).contains("no work of its own"), "an unemployed family near woods has no side time to gather in: %s" % make["out"])
	_check(FamilyWood.get_plan(city, idle)["plan"] != FamilyWood.MAKE, "so it does not plan to gather")
	var worker: Household = city.households[1]
	house(city, worker, NEAR)
	work(city, worker, Building.BUILDING_FARM, Vector2i(28, 4))
	_check(bool(FamilyWood.get_make(city, worker)["possible"]), "a family with a holding can")
	worker.labor_capacity = 0
	_check(not bool(FamilyWood.get_make(city, worker)["possible"]), "unless it has no hands")
	worker.labor_capacity = 2
	city.set_meta("economy_no_secondary", true)
	_check(not bool(FamilyWood.get_make(city, worker)["possible"]), "or the town runs without side work")
	city.remove_meta("economy_no_secondary")
	# A plan to gather that nobody carries out is a gap no plan closes.
	settle(city)
	idle.wood_plan = FamilyWood.MAKE
	idle.wood_gap = 40
	_check(FamilyWood.count_unclosed(city) == 40, "the unemployed family's plan to gather leaves its gap unclosed (%d)" % FamilyWood.count_unclosed(city))
	idle.secondary_activity = "wood"
	_check(FamilyWood.count_unclosed(city) == 0, "and closed once it gathers (%d)" % FamilyWood.count_unclosed(city))
	# A family with no plan yet (an arrival) is its gap, unclosed.
	worker.wood_plan = ""
	_check(FamilyWood.count_unclosed(city) == FamilyWood.get_gap(city, worker), "a family with no plan yet counts by its gap (%d)" % FamilyWood.count_unclosed(city))

func test_buyers_close_only_what_they_can_pay() -> void:
	var city: City = town()
	settle(city)
	give(city, city.households[1], "wood", 2000)
	var buyer: Household = city.households[0]
	blank(buyer, {"proud": 3})
	var price: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var keep: float = float(TownMarket.get_keep(city, buyer, "food"))
	give(city, buyer, "food", int(keep) + int(ceil(5.0 * price)))
	var afford: int = int(floor(TownMarket.get_food_budget(city, buyer) / price))
	_check(afford == 5, "the buyer's food pays for five units (%d)" % afford)
	buyer.wood_plan = FamilyWood.BUY
	buyer.wood_gap = 50
	_check(FamilyWood.count_unclosed(city) == 45, "a buyer with food for 5 and a gap of 50 leaves 45 unclosed (%d)" % FamilyWood.count_unclosed(city))
	give(city, buyer, "food", 5000)
	_check(FamilyWood.count_unclosed(city) == 0, "with the food it is closed (%d)" % FamilyWood.count_unclosed(city))

func test_a_woodcutter_offers_beyond_its_own_cutting() -> void:
	var city: City = town()
	city.day_of_year = 40
	var cutter: Household = city.households[0]
	house(city, cutter, NEAR)
	work(city, cutter, Building.BUILDING_WOODCUTTER, NEAR)
	var need: float = FamilyWood.get_need(city, cutter)
	var cutting: float = FamilyWood.get_expected_cutting(city, cutter)
	_check(cutting > 0.0, "a spring woodcutter will cut wood over its horizon (%.1f against a need of %.1f)" % [cutting, need])
	_check(is_equal_approx(FamilyWood.get_keep(city, cutter), maxf(0.0, need - cutting)), "it keeps its need less its own cutting")
	give(city, cutter, "wood", int(ceil(need)) + 50)
	var offer: int = int(TownMarket.get_offers(city, cutter).get("wood", 0))
	_check(offer == TownLedger.get_share(cutter, "wood") - int(ceil(FamilyWood.get_keep(city, cutter))) and offer > 0, "it offers its wood beyond that: %d of %d" % [offer, TownLedger.get_share(cutter, "wood")])
	# A woodcutter of less cutting than its need keeps the difference.
	cutter.value_strengths["thrifty"] = 3
	_check(FamilyWood.get_keep(city, cutter) == maxf(0.0, FamilyWood.get_need(city, cutter) - cutting), "a longer horizon still counts its need against its cutting")
	var farmer: Household = city.households[1]
	house(city, farmer, NEAR)
	work(city, farmer, Building.BUILDING_FARM, Vector2i(28, 4))
	give(city, farmer, "wood", int(ceil(FamilyWood.get_need(city, farmer))))
	_check(int(TownMarket.get_offers(city, farmer).get("wood", 0)) == 0, "a family that cuts none keeps its whole need")

func test_the_community_buys_a_month_at_a_time() -> void:
	var city: City = town()
	city.day_of_year = 40
	city.set_meta(TownMarket.COMMUNITY_BUYS_WOOD, true)
	settle(city)
	var total: int = 0
	for i in range(4):
		city.households[i].wood_plan = FamilyWood.DRAW
		city.households[i].wood_gap = 300
		total += 300
	var reserve: int = TownFuel.get_reserve(city, "wood")
	var want: int = TownMarket.get_community_wood_want(city) - reserve + TownLedger.get_community(city, "wood")
	var month: float = float(total) * float(EconomyBalance.COMMUNITY_WOOD_DAYS) / float(FamilyWood.get_horizon_days(city.households[0]))
	_check(want <= int(ceil(month)) + 1 and want < total / 2, "in spring it buys about a month of what the drawers lack (%d, a month is %.0f of %d)" % [want, month, total])
	# A one-month planner's whole gap is a month's.
	for i in range(4):
		blank(city.households[i], {"lavish": 1})
	var late: int = TownMarket.get_community_wood_want(city) - TownFuel.get_reserve(city, "wood") + TownLedger.get_community(city, "wood")
	_check(late == total, "for one-month planners it buys the whole gap (%d of %d)" % [late, total])

func test_the_communitys_intake_counts() -> void:
	var city: City = town()
	city.day_of_year = 40
	var store: float = maxf(0.0, float(TownLedger.get_community(city, "wood") - TownRelease.get_held_back(city, "wood")))
	_check(is_equal_approx(FamilyWood.get_supply_over(city, 360), store), "with no woodcutters the community's supply is its store")
	work(city, city.households[0], Building.BUILDING_WOODCUTTER, NEAR)
	_check(FamilyWood.get_supply_over(city, 360) > store, "a woodcutter's compact share is expected too (%.1f against a store of %.1f)" % [FamilyWood.get_supply_over(city, 360), store])
	# Drawers' gaps are covered by it in the unclosed count: what the drawers burn over their horizons,
	# less what the store and the intake give, is unclosed (a town without woodcutters, so only the store).
	var bare: City = town()
	bare.day_of_year = 200
	settle(bare)
	var drawing: int = 0
	for household: Household in bare.households:
		household.wood_plan = FamilyWood.DRAW
		household.wood_gap = FamilyWood.get_gap(bare, household)
		drawing += household.wood_gap
	var burn: float = FamilyWood.get_pool_need(bare, FamilyWood.make_pool({}, true), FamilyWood.get_horizon_days(bare.households[0]))
	_check(drawing > 20 and FamilyWood.count_unclosed(bare) == drawing, "with an empty store every drawer's gap is unclosed (%d of %d)" % [FamilyWood.count_unclosed(bare), drawing])
	bare.resources["wood"] = int(ceil(burn)) + 5
	_check(FamilyWood.count_unclosed(bare) == 0, "a gap the store covers is closed (%d)" % FamilyWood.count_unclosed(bare))
	bare.resources["wood"] = int(burn / 2.0)
	_check(absf(float(FamilyWood.count_unclosed(bare)) - float(drawing) / 2.0) <= 3.0, "half the burn in store leaves about half unclosed (%d of %d)" % [FamilyWood.count_unclosed(bare), drawing])

func test_the_horizon_changes_the_flow() -> void:
	# A longer horizon counts more of the intake and more of the burn: the same town reads a different
	# cover for a one-month planner and a year's.
	var city: City = town()
	city.day_of_year = 120
	work(city, city.households[0], Building.BUILDING_WOODCUTTER, NEAR)
	var month: float = FamilyWood.get_supply_over(city, 30)
	var season: float = FamilyWood.get_supply_over(city, 90)
	var year: float = FamilyWood.get_supply_over(city, 360)
	_check(month < season and season < year, "the flow grows with the horizon (%.1f, %.1f, %.1f)" % [month, season, year])
	_check(is_equal_approx(year, FamilyWood.get_supply_over(city, 360)), "the same state reads the same")
	var pool: Dictionary = FamilyWood.make_pool({}, true)
	_check(FamilyWood.get_pool_need(city, pool, 30) < FamilyWood.get_pool_need(city, pool, 360), "so does the hearths' burn")
	# The unwrapped calendar year's wood was what the old supply read, whatever the horizon: a month
	# in spring is not the year's.
	_check(month < year * 0.2, "a month's flow is a small part of the year's in spring (%.1f of %.1f)" % [month, year])

# A town shaped like WOOD3's day 929 (autumn, year 3): a nearly empty store, most of the supply still to be
# cut, every hearth about to burn it. What the families' covers add up to must come within 20% of what the
# hearths draw from the store over the horizon when the days are played.
func test_the_cover_matches_what_the_hearths_draw() -> void:
	var city: City = Reference.make()
	city.set_meta(META, true)
	city.set_meta(TownFuel.HEARTHS_WARM_IN_PART, true)
	# A cold site: autumn already burns wood, as WOOD3's did.
	city.site_profile.climate = {"temperature": 0.25, "moisture": 0.6, "family": "temperate", "tree_temperature": 0.25}
	city.day_of_year = 209
	city.resources["wood"] = 50
	for household: Household in city.households:
		blank(household)
	HouseholdEconomy.advance_month(city)
	var horizon: int = 90
	var pool: Dictionary = FamilyWood.get_saved_pool(city)
	var context: Dictionary = FamilyWood.get_context(city)
	var reckoned: float = 0.0
	var gaps: float = 0.0
	for household: Household in city.households:
		household.warmth_store_month = 0.0
		household.warmth_own_month = 0.0
		if household.wood_plan != FamilyWood.DRAW:
			continue
		gaps += float(household.wood_gap)
		reckoned += FamilyWood.get_draw_cover(household, household.wood_gap, FamilyWood.get_cover_share(city, household, pool, context, horizon))
	var old_supply: float = float(city.resources["wood"]) + TownFuel.get_coming_wood(city)
	for day in range(horizon):
		city.day_of_year = 209 + day
		city.tick()
	# What the drawers' hearths took from the community's wood over the horizon.
	var drawn: float = 0.0
	for household: Household in city.households:
		if household.wood_plan == FamilyWood.DRAW:
			drawn += household.warmth_store_month
	_check(gaps > drawn * 1.2, "the hearths are short of wood over the horizon: gaps %.0f, drawn %.0f" % [gaps, drawn])
	_check(drawn > 100.0 and absf(reckoned - drawn) <= 0.2 * drawn, "the reckoned cover (%.0f) is within 20%% of what the hearths drew (%.0f)" % [reckoned, drawn])
	var old_cover: float = minf(gaps, old_supply)
	_check(old_cover > drawn * 1.2, "the old supply read (store and the year's coming wood) promised well beyond that (%.0f against %.0f)" % [old_cover, drawn])

func test_the_same_seed_plans_the_same_with_the_flow() -> void:
	var plans: Array = []
	for _run in range(2):
		var city: City = Reference.make()
		city.set_meta(META, true)
		city.day_of_year = 209
		city.resources["wood"] = 50
		HouseholdEconomy.advance_month(city)
		var summary: Array = []
		for household: Household in city.households:
			summary.append([household.id, household.wood_plan, household.wood_gap, household.wood_plan_reason])
		plans.append(summary)
	_check(var_to_str(plans[0]) == var_to_str(plans[1]), "the same state plans the same under the flow")

func test_the_drawers_are_stable() -> void:
	var city: City = town()
	city.resources["wood"] = 120
	for household: Household in city.households:
		blank(household, {"common_stores": 3})
	give(city, city.households[1], "wood", 60)
	HouseholdEconomy.advance_month(city)
	var drawers: Dictionary = {}
	for household: Household in city.households:
		if household.wood_plan == FamilyWood.DRAW:
			drawers[household.id] = true
	_check(drawers.size() >= 2, "several families draw (%d)" % drawers.size())
	for household: Household in city.households:
		var again: Dictionary = FamilyWood.reckon(city, household, FamilyWood.make_pool(drawers))
		_check(again["plan"] == household.wood_plan, "family %d plans the same sharing the commons with the families that drew (%s, was %s)" % [household.id, again["plan"], household.wood_plan])

# A reference town played a season through with the meta on plans every month and trades without error.
func test_a_played_town() -> void:
	var city: City = Reference.make()
	city.set_meta(META, true)
	Reference.play(city, 150)
	var planned: int = 0
	for household: Household in city.households:
		planned += 1 if household.wood_plan != "" else 0
	_check(planned == city.households.size(), "every family of a played town has reckoned its wood: %d of %d" % [planned, city.households.size()])

func test_the_horizon_follows_values() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	_check(FamilyWood.get_horizon_months(family) == 3, "a family with none of the values plans a season")
	blank(family, {"thrifty": 1, "cautious": 1})
	_check(FamilyWood.get_horizon_months(family) == 12, "a thrifty cautious family plans a year")
	blank(family, {"thrifty": 1})
	_check(FamilyWood.get_horizon_months(family) == 6, "a thrifty family alone plans half a year")
	blank(family, {"lavish": 1, "daring": 1})
	_check(FamilyWood.get_horizon_months(family) == 1, "a lavish daring family plans a month")
	blank(family, {"thrifty": 2, "lavish": 2})
	_check(FamilyWood.get_horizon_months(family) == 3, "opposed values cancel")
	_check(FamilyWood.describe_horizon(family) != "", "the values that set the horizon are told")
	# The need follows the horizon: a month in autumn is little, a year banks the winter.
	var short: Household = city.households[1]
	var long: Household = city.households[2]
	blank(short, {"lavish": 1, "daring": 1})
	blank(long, {"thrifty": 1, "cautious": 1})
	var autumn_short: float = FamilyWood.get_need(city, short)
	var autumn_long: float = FamilyWood.get_need(city, long)
	_check(autumn_short < autumn_long * 0.3, "in autumn a one-month planner plans little beside a year's (%.1f against %.1f)" % [autumn_short, autumn_long])
	city.day_of_year = 60
	_check(FamilyWood.get_need(city, short) < FamilyWood.get_need(city, long) * 0.2, "in spring the gap between them is wider still")
	_check(FamilyWood.get_need(city, short) <= autumn_short, "the same family plans no more in spring than in autumn")
	city.day_of_year = 265
	_check(FamilyWood.get_need(city, short) > autumn_short, "a one-month planner plans more as winter comes within its month")
	city.day_of_year = 60
	_check(FamilyWood.get_need(city, long) > autumn_long * 0.9, "a year's plan is a whole winter either way")
	# The keep (what market day holds back) is the horizon's need.
	_check(is_equal_approx(FamilyWood.get_keep(city, long), FamilyWood.get_need(city, long)), "keep follows the horizon")
	_check(TownMarket.get_keep(city, long, "wood") == int(ceil(FamilyWood.get_keep(city, long))), "market keeps what the horizon needs")
	# The year wraps: a year from late winter counts every season once.
	var days: Array[int] = FamilyWood.get_season_days(city, 360)
	_check(days == [90, 90, 90, 90], "twelve months count every season whole: %s" % [days])

func test_surplus_is_shared() -> void:
	# A sharing family with a surplus warms a short neighbour; kin come first.
	var city: City = town()
	var giver: Household = city.households[0]
	var needy: Household = city.households[1]
	blank(giver, {"sharing": 2})
	var keep: int = int(ceil(FamilyWood.get_keep(city, giver)))
	give(city, giver, "wood", keep + 100)
	giver.parent_household_id = -1
	needy.parent_household_id = giver.id
	var before: int = TownLedger.get_share(needy, "wood")
	var gap: int = FamilyWood.get_gap(city, needy)
	FamilyWood.share_surplus(city)
	var given: int = TownLedger.get_share(needy, "wood") - before
	_check(given > 0 and given <= int(floor(100.0 * EconomyBalance.WOOD_SHARE_SURPLUS_PER_STRENGTH * 2.0)) and given <= gap, "a sharing family gives a fifth of its surplus to a short kin (%d)" % given)
	var all_gains: int = 0
	for household: Household in city.households:
		if household != giver:
			all_gains += TownLedger.get_share(household, "wood")
	_check(all_gains <= 20 and TownLedger.get_share(giver, "wood") == keep + 100 - all_gains, "what it gave left its own share, a fifth at most (%d)" % all_gains)
	_check(giver.wood_plan_reason.contains("Shared") and needy.wood_plan_reason.contains("Was given"), "both plan reasons say so")
	_check(int(city.resources["wood"]) == keep + 100, "the store itself is the same wood")
	# A family with no surplus gives nothing.
	var poor: City = town()
	blank(poor.households[0], {"sharing": 3})
	var share_before: int = TownLedger.get_share(poor.households[0], "wood")
	FamilyWood.share_surplus(poor)
	_check(TownLedger.get_share(poor.households[0], "wood") == share_before, "with no surplus nothing is shared")
	# Common stores give to the community.
	var common: City = town()
	var commoner: Household = common.households[0]
	blank(commoner, {"common_stores": 1})
	var holds: int = int(ceil(FamilyWood.get_keep(common, commoner))) + 100
	give(common, commoner, "wood", holds)
	var community_before: int = TownLedger.get_community(common, "wood")
	FamilyWood.share_surplus(common)
	var gift: int = TownLedger.get_community(common, "wood") - community_before
	_check(gift == int(floor(100.0 * EconomyBalance.WOOD_SHARE_SURPLUS_PER_STRENGTH)) and TownLedger.get_share(commoner, "wood") == holds - gift, "a common-stores family adds a tenth of its surplus to the community (%d)" % gift)
	_check(commoner.wood_plan_reason.contains("community"), "and says so")
	# An acquisitive family only offers.
	var greedy: City = town()
	var seller: Household = greedy.households[0]
	blank(seller, {"acquisitive": 2})
	var seller_holds: int = int(ceil(FamilyWood.get_keep(greedy, seller))) + 100
	give(greedy, seller, "wood", seller_holds)
	var offered: int = int(TownMarket.get_offers(greedy, seller).get("wood", 0))
	var greedy_community: int = TownLedger.get_community(greedy, "wood")
	FamilyWood.share_surplus(greedy)
	_check(TownLedger.get_share(seller, "wood") == seller_holds and TownLedger.get_community(greedy, "wood") == greedy_community, "an acquisitive family gives nothing away")
	_check(offered > 0 and offered == seller_holds - TownMarket.get_keep(greedy, seller, "wood"), "its surplus is on offer at market (%d)" % offered)
	# Off: nothing moves.
	var off: City = town(false)
	blank(off.households[0], {"sharing": 3, "common_stores": 3})
	give(off, off.households[0], "wood", 500)
	FamilyWood.share_surplus(off)
	_check(TownLedger.get_share(off.households[0], "wood") == 500, "with the meta off nothing is shared")

# WOOD4 S1: kept woods are not "woods in reach"; "no woods", "no home" and "no side time" are three reasons;
# the cold-home advice no longer says to mark woods to fell. All behind the meta (off: as before).
func test_the_reach_bugs() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	house(city, family, NEAR)
	work(city, family, Building.BUILDING_FARM, Vector2i(28, 4))
	var home: Vector2i = city.logistics.get_home_tile(family)
	var before: float = HouseholdEconomy.get_woods_land(city, family)
	_check(before > 0.0 and bool(FamilyWood.get_make(city, family)["possible"]), "woods stand by NEAR and the family can gather (%.2f)" % before)
	# Keep every tree within reach (several blocks, each within the mark limit).
	var reach: int = HouseholdEconomy.WOODS_REACH
	for y in range(home.y - reach, home.y + reach + 1, 3):
		for x in range(home.x - reach, home.x + reach + 1, 3):
			city.woodland.protect_block(Vector2i(x, y), Vector2i(x + 2, y + 2))
	_check(city.land.count_near(home, Vector2i.ONE, reach, "woods") > 0 and city.woodland.count_fellable_near(home, reach) == 0, "every tree near the home is kept, and still stands")
	_check(HouseholdEconomy.get_woods_land(city, family) == 0.0, "kept woods are not woods in reach for gathering (on)")
	var kept: Dictionary = FamilyWood.get_make(city, family)
	_check(not bool(kept["possible"]) and str(kept["out"]).contains("kept"), "and the reason says the woods are kept: %s" % kept["out"])
	var off: City = town(false)
	var off_family: Household = off.households[0]
	house(off, off_family, NEAR)
	var off_home: Vector2i = off.logistics.get_home_tile(off_family)
	for y in range(off_home.y - reach, off_home.y + reach + 1, 3):
		for x in range(off_home.x - reach, off_home.x + reach + 1, 3):
			off.woodland.protect_block(Vector2i(x, y), Vector2i(x + 2, y + 2))
	_check(HouseholdEconomy.get_woods_land(off, off_family) > 0.0, "with the meta off the count is as before (kept woods still count)")
	# Three different reasons.
	var open: City = town()
	var homeless: Household = open.households[0]
	house(open, homeless, NEAR)
	work(open, homeless, Building.BUILDING_FARM, Vector2i(28, 4))
	homeless.residence_building_id = -1
	var idle: Household = open.households[1]
	house(open, idle, NEAR)
	var far: Household = open.households[2]
	house(open, far, FAR)
	work(open, far, Building.BUILDING_FARM, Vector2i(28, 4))
	var no_home: String = str(FamilyWood.get_make(open, homeless)["out"])
	var no_time: String = str(FamilyWood.get_make(open, idle)["out"])
	var no_woods: String = str(FamilyWood.get_make(open, far)["out"])
	_check(no_home.contains("no home") and no_time.contains("no work of its own") and no_woods.contains("no woods within reach"), "no home, no side time and no woods read apart: [%s] [%s] [%s]" % [no_home, no_time, no_woods])
	# The cold reasons and the advice.
	_check(WinterOptions.get_cold_reason(open, homeless) == WinterOptions.NO_HOME, "a cold family with no home reads no_home: %s" % WinterOptions.get_cold_reason(open, homeless))
	_check(WinterOptions.get_cold_reason(open, idle) == WinterOptions.NO_SIDE_TIME, "one with no work reads no_side_time: %s" % WinterOptions.get_cold_reason(open, idle))
	_check(WinterOptions.get_cold_reason(open, far) == WinterOptions.NO_WOODS, "one with work and no woods reads no_woods: %s" % WinterOptions.get_cold_reason(open, far))
	var advice: String = WinterOptions.get_cold_answer(open, WinterOptions.NO_WOODS)
	_check(not advice.contains("mark woods") and advice.contains("keep the woods") and advice.contains("woodcutter") and advice.contains("trade"), "the advice names what works, not marking woods to fell: %s" % advice)
	var closed: City = town(false)
	var closed_idle: Household = closed.households[0]
	house(closed, closed_idle, NEAR)
	_check(WinterOptions.get_cold_reason(closed, closed_idle) == WinterOptions.OTHER_WORK or WinterOptions.get_cold_reason(closed, closed_idle) == WinterOptions.NO_WOODS, "with the meta off the reasons are the old three: %s" % WinterOptions.get_cold_reason(closed, closed_idle))
	_check(WinterOptions.get_cold_answer(closed, WinterOptions.NO_WOODS) == WinterOptions.COLD_ANSWERS[WinterOptions.NO_WOODS], "and the advice is unchanged")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
