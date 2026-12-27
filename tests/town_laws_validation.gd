extends "res://tests/town_quarters_validation.gd"

# Fire, fever and the law book (QuarterTroubles, TownLaws; docs/LAWS.md): a law is only asked for when something has
# happened; a family of the town keeps it; it does what its card says and costs what its card says; people feel it as
# their beliefs lean; and nobody and nothing goes missing in a fire, a fever or a year of forgiveness.

func make_city(families: int, seed_value: int = 77) -> City:
	var town: City = make_town(12)
	town.founding_seed = seed_value
	TownLaws.turn_on(town)
	town.settlement.stage = SettlementStage.TOWN
	var quarter: Dictionary = TownQuarters.add(town, "e", "Longfield")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for livelihood: String in ["fields", "woods", "tools", "cloth", "stone", "crafts"]:
		var cohort: Dictionary = TownQuarters.get_cohort(quarter, livelihood)
		var here: int = families / 6
		cohort["stages"][1] = [here, here, here, here / 4]
		for good: String in QuarterLife.BOUGHT:
			cohort["goods"][good] = here * (300.0 if good == "food" else 10.0)
		cohort["callings"] = {"": here}
		cohort["trust"] = 0.0
		cohort["values"] = {"sharing": here / 2, "soil": here / 4, "insular": here / 3}
	quarter["homes"] = families
	return town

func ask(town: City, why: String, event: String) -> void:
	town.laws["asked"] = {}
	town.laws["last"] = -1
	town.laws["remembered"] = {}
	TownLaws.remember(town, why, event)

func pass_law(town: City, why: String, id: String) -> void:
	ask(town, why, "the test")
	TownLaws.act(town, {"do": "make", "law": id})

func run() -> void:
	var town: City = make_city(600)
	town.settlement.stage = SettlementStage.HAMLET
	TownLaws.remember(town, "fire", "the Longfield fire")
	check(TownLaws.get_cards(town).is_empty(), "a hamlet has no need of laws")
	town.settlement.stage = SettlementStage.VILLAGE
	TownLaws.remember(town, "fire", "the Longfield fire")
	var cards: Array[Dictionary] = TownLaws.get_cards(town)
	check(cards.size() == 1 and "the Longfield fire" in cards[0]["title"], "a fire has people ask for a law (%s)" % str(cards[0]["title"] if not cards.is_empty() else ""))
	check(not cards.is_empty() and cards[0]["buttons"].size() == 3, "they put what would have helped, or none")
	TownLaws.act(town, {"do": "make", "law": "bread_usual"})
	check(TownLaws.get_book(town).is_empty(), "only what was asked for can be made law")
	TownLaws.act(town, {"do": "make", "law": "no_thatch"})
	var law: Dictionary = TownLaws.get_law(town, "no_thatch")
	check(not law.is_empty() and law["after"] == "the Longfield fire", "the book says what it was made after")
	check(town.get_household_by_id(int(law["keeper"])) != null, "a family of the town keeps it")
	TownLaws.remember(town, "fever", "the Longfield fever")
	check(TownLaws.get_cards(town).is_empty(), "nobody asks for another so soon")
	check(TownLaws.get_blocks(town).size() == 2, "the community page shows the book")
	ask(town, "hunger", "the hungry winter")
	check(TownLaws.get_best(town, {"devout": 3, "leisurely": 3}) == "rest_day" and TownLaws.get_best(town, {"charitable": 3, "egalitarian": 3}) == "bread_usual", "a leader makes the law it believes in")
	town.laws["asked"] = {}
	var firm: float = TownLaws.get_factor(town, "fire")
	law["keeper"] = -1
	check(firm < TownLaws.get_factor(town, "fire") and TownLaws.get_factor(town, "fire") < 1.0, "a law nobody keeps does less (%.2f, %.2f)" % [firm, TownLaws.get_factor(town, "fire")])

	# Over many deals of the same quarter: laws do what they say.
	var plain: Dictionary = tally([])
	var loose: Dictionary = burn_often([])
	var guarded: Dictionary = burn_often(["fire", "no_thatch", "fire", "night_watch"])
	check(guarded["chance"] < loose["chance"] * 0.7 and guarded["burnt"] < loose["burnt"] * 0.7, "fire laws make fires fewer and smaller (%.4f a month and %d homes without, %.4f and %d with)" % [loose["chance"], loose["burnt"], guarded["chance"], guarded["burnt"]])
	check(loose["kept"] and guarded["kept"], "what burns is counted")
	var washed: Dictionary = tally(["fever", "clean_wells", "fever", "foul_trades"])
	check(plain["fever"] > 0 and washed["fever"] < plain["fever"] * 0.75, "fever laws save lives (%d dead without, %d with)" % [plain["fever"], washed["fever"]])
	check(plain["kept"] and washed["kept"], "everyone in a fever is accounted for")

	var bread: City = make_city(600)
	bread.quarters["prices"]["food"] = 3.0 * QuarterLife.worth_of("food")
	pass_law(bread, "hunger", "bread_usual")
	check(is_equal_approx(TownLaws.get_bread_limit(bread), 1.0), "a law holds the price of bread")
	check(TownLaws.get_kept_back(bread, 3.0, 1.0) > 0.5 and TownLaws.get_kept_back(bread, 1.0, 1.0) == 0.0, "growers keep back what the law underpays")
	check(TownLaws.hold_price(bread, "wood", 0.01) >= TownMarket.get_base_price("wood"), "in the old town, wood fetches its usual bread")
	pass_law(bread, "hunger", "bread_half")
	check(not TownLaws.has_law(bread, "bread_usual") and TownLaws.has_law(bread, "bread_half"), "a new law on bread takes the old one's place")
	var outlook: Dictionary = QuarterLife.get_outlook(bread, QuarterLife.get_hauls(bread))
	check(float(outlook["food"]) <= QuarterLife.worth_of("food") * 1.5 + 0.001, "and fewer think of the fields for what it would fetch")

	var debts: City = make_city(600)
	var purse: float = 90.0
	for cohort: Dictionary in QuarterLife.get_cohorts(debts):
		cohort["purse"] = purse
		purse -= 40.0
	var before: float = QuarterLife.get_cohorts(debts).reduce(func(sum: float, cohort: Dictionary) -> float: return sum + float(cohort["purse"]), 0.0)
	TownLaws.forgive(debts)
	var after: float = QuarterLife.get_cohorts(debts).reduce(func(sum: float, cohort: Dictionary) -> float: return sum + float(cohort["purse"]), 0.0)
	check(is_equal_approx(before, after), "what debtors are let off, lenders lose")
	check(QuarterLife.get_cohorts(debts).all(func(cohort: Dictionary) -> bool: return float(cohort["purse"]) >= -60.0), "and no one is deeper in debt")

	var gates: City = make_city(600)
	var trust: float = float(QuarterLife.get_cohorts(gates)[0]["trust"])
	pass_law(gates, "fever", "shut_gates")
	check(not is_equal_approx(float(QuarterLife.get_cohorts(gates)[0]["trust"]), trust), "a law is felt in the quarters as their beliefs lean")
	var quarter: Dictionary = TownQuarters.get_newest(gates)
	check(not QuarterTroubles.is_shut(gates, quarter), "gates stand open while there's no fever")
	quarter["fever"] = 3
	check(QuarterTroubles.is_shut(gates, quarter), "and shut by law when there is")
	TownLaws.act(gates, {"do": "strike", "law": "shut_gates"})
	check(TownLaws.get_book(gates).is_empty() and not QuarterTroubles.is_shut(gates, quarter), "a law can be struck out")
	quarter["dead"] = 40
	check(QuarterTroubles.get_notices(gates).size() == 1, "then the player is asked, quarter by quarter")
	QuarterTroubles.act(gates, {"do": "shut", "id": quarter["id"]})
	check(QuarterTroubles.is_shut(gates, quarter) and QuarterTroubles.get_notices(gates).is_empty(), "once")
	print("%s town_laws_validation (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)

# Forty fires in the same quarter, each from its beginning.
func burn_often(laws: Array) -> Dictionary:
	var sum: Dictionary = {"burnt": 0, "chance": 0.0, "kept": true}
	for deal: int in 40:
		var town: City = make_city(1800, 100 + deal)
		for index: int in range(0, laws.size(), 2):
			pass_law(town, laws[index], laws[index + 1])
		var quarter: Dictionary = TownQuarters.get_newest(town)
		sum["chance"] = QuarterTroubles.get_fire_chance(town, quarter, 1800)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = deal
		var tale: Dictionary = {"used": {}}
		var food: float = count_all(town)["larder"]
		QuarterTroubles.burn(town, quarter, rng, tale)
		sum["burnt"] += int(tale["burnt"])
		sum["kept"] = sum["kept"] and int(quarter["homes"]) + int(tale["burnt"]) == 1800 and absf(food - count_all(town)["larder"] - float(tale["used"]["food"])) < 1.0
	return sum

# Two years of the same quarter under the laws given as [why, id, …], dealt eight times.
func tally(laws: Array) -> Dictionary:
	var sum: Dictionary = {"fever": 0, "kept": true}
	for deal: int in 8:
		var town: City = make_city(1800, 100 + deal)
		town.settlement.stage = SettlementStage.CITY
		for index: int in range(0, laws.size(), 2):
			pass_law(town, laws[index], laws[index + 1])
		for month: int in 24:
			town.resources["migration_month_index"] = month + 1
			var before: int = TownQuarters.get_people(town)
			QuarterLife.advance_month(town)
			QuarterLife.finish(town)
			var last: Dictionary = town.quarters["last"]
			sum["fever"] += int(last.get("fever", 0))
			var change: int = int(last["born"]) + int(last["came"]) - int(last["died"]) - int(last["left"])
			sum["kept"] = sum["kept"] and TownQuarters.get_people(town) == before + change
	return sum
