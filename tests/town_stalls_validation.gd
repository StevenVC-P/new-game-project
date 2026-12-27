extends "res://tests/town_laws_validation.gd"

# Whose market it is (TownStalls; docs/LAWS.md): nobody asks a village; carts take home what they are worth and nothing
# comes from nowhere; a tenth reaches the chest; the fair comes once a year and brings fever; shut stalls change nothing;
# and what the cards say is so.

func count(town: City) -> Dictionary:
	var held: Dictionary = {"purse": 0.0}
	for good: String in QuarterLife.BOUGHT:
		held[good] = float((town.quarters["chest"] as Dictionary).get(good, 0.0))
		for cohort: Dictionary in QuarterLife.get_cohorts(town):
			held[good] += TownQuarters.get_goods(cohort, good)
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		held["purse"] += float(cohort["purse"])
	return held

# A town of about `families` with no bread to spare and more cloth than it can wear.
func make_market(families: int = 240, stage: int = SettlementStage.TOWN) -> City:
	var town: City = make_city(families)
	town.settlement.stage = stage
	town.day_of_year = 1
	town.quarters["chest"] = {}
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		cohort["values"] = {}
		cohort["purse"] = 500.0
		cohort["goods"]["food"] = 10.0
		cohort["goods"]["clothing"] = 400.0
	for good: String in QuarterLife.BOUGHT:
		town.quarters["prices"][good] = QuarterLife.worth_of(good)
	town.quarters["prices"]["food"] = 3.0
	town.quarters["prices"]["clothing"] = 1.5
	return town

func hold(town: City) -> Dictionary:
	TownStalls.hold(town, QuarterLife.get_rows(town))
	return TownStalls.get_state(town).get("last", {})

func run() -> void:
	var village: City = make_market(240, SettlementStage.VILLAGE)
	check(TownStalls.get_notices(village).is_empty() and TownStalls.get_blocks(village).is_empty(), "nobody asks a village whose market it is")
	var town: City = make_market()
	var asked: Array[Dictionary] = TownStalls.get_notices(town)
	check(asked.size() == 1 and asked[0]["buttons"].size() == 4, "a market town asks, with four ways")
	check(str(asked[0]["lines"][1]).contains("bring bread") and str(asked[0]["lines"][1]).contains("cloth"), "and says what carts would bring and take: %s" % asked[0]["lines"][1])
	var before: Dictionary = count(town)
	check(hold(town).is_empty() and count(town) == before, "until it is answered, nothing comes or goes")

	TownStalls.act(town, {"way": "own"})
	check(not TownStalls.is_asked(town) and hold(town).is_empty() and count(town) == before, "stalls kept for the town's own bring nothing")
	TownStalls.act(town, {"way": "open"})
	check(TownStalls.get_way(town) == "own", "it holds for some years")
	town.construction.day += EconomyBalance.STALLS_KEEPS_DAYS
	TownStalls.act(town, {"way": "open"})
	var last: Dictionary = hold(town)
	var after: Dictionary = count(town)
	check(float(last["worth"]) > 100.0 and after["food"] > before["food"] and after["clothing"] < before["clothing"], "all comers bring bread and take cloth (%s for %s)" % [last["came"], last["went"]])
	var came: float = (float(after["food"]) - float(before["food"])) * TownStalls.get_asked(town, "food")
	var went: float = -float(last["fine"])
	for good: String in last["went"]:
		went += (float(before[good]) - float(after[good])) * TownStalls.get_given(town, good)
	check(float(last["fine"]) == 0.0, "a hungry town fills every cart with bread, and none with silk")
	check(absf(came - went) < 1.0 and absf(float(after["purse"]) - float(before["purse"])) < 1.0, "as much worth leaves as comes, and the town's purses hold what they held (%.0f, %.0f)" % [came, went])
	check(TownStalls.get_factor(town, "arrivals") > 1.0 and TownStalls.get_fever(town) > 1.0, "some who come stay, and some bring fever")
	check(float(last["worth"]) + float(last["fine"]) <= TownStalls.get_carts(town) + 0.01, "no more than the carts can carry")

	var taxed: City = make_market()
	TownStalls.act(taxed, {"way": "tenth"})
	var toll: Dictionary = hold(taxed)
	var left: Dictionary = count(taxed)
	check(is_equal_approx(float(taxed.quarters["chest"]["food"]), float(toll["came"]["food"]) * EconomyBalance.STALLS_TENTH), "a tenth of every load is left in the chest")
	check(float(toll["worth"]) < float(last["worth"]) and absf(float(left["purse"]) - 3000.0) < 1.0, "fewer come for it, and what buyers pay is still what sellers get")

	var fair: City = make_market()
	TownStalls.act(fair, {"way": "fair"})
	check(hold(fair).is_empty() and TownStalls.get_fever(fair) == 1.0, "no carts before the fair")
	fair.day_of_year = EconomyBalance.STALLS_FAIR_MONTH * Calendar.DAYS_PER_MONTH + 3
	check(TownStalls.get_fever(fair) > 1.0 and TownStalls.get_carts(fair) > TownStalls.get_carts(town) * 3.0 and float(hold(fair)["worth"]) > float(last["worth"]), "a season's carts at once, and fever with them")

	# The worldly and the austere feel differently about a town grown used to fine things.
	var silk: City = make_market()
	TownStalls.act(silk, {"way": "open"})
	var cohorts: Array = QuarterLife.get_cohorts(silk)
	cohorts[0]["values"] = {"worldly": TownQuarters.count_families(cohorts[0])}
	cohorts[1]["values"] = {"austere": TownQuarters.count_families(cohorts[1])}
	for month: int in 12:
		for cohort: Dictionary in cohorts:
			cohort["goods"].merge({"food": 9000.0, "wood": 800.0}, true)
		silk.quarters["prices"]["food"] = 0.3
		hold(silk)
	check(count(silk).values().all(func(held: float) -> bool: return is_finite(held) and held >= 0.0), "a market where nobody lacks what is dear leaves every store whole")
	check(float(cohorts[0]["trust"]) > 0.0 and float(cohorts[1]["trust"]) < 0.0 and TownStalls.get_factor(silk, "ease") > 1.0, "fine things please the worldly, offend the austere and make life easier (%.2f, %.2f)" % [cohorts[0]["trust"], cohorts[1]["trust"]])
	silk.defense.front.merge({"since": 1, "region": 0, "siege": {"by": 1, "name": "Ostmark"}}, true)
	silk.defense.raid_kind = TownFront.ARMY
	check(TownStalls.get_carts(silk) == 0.0, "no carts through a siege")
	silk.defense.front["siege"] = {}

	# No town outgrows what the country round can carry to it.
	var great: City = make_market(60000, SettlementStage.GREAT_CITY)
	TownStalls.act(great, {"way": "open"})
	check(is_equal_approx(TownStalls.get_carts(great), EconomyBalance.STALLS_CARTS_MOST * TownStalls.get_level(great)), "the country round fills only so many carts")

	# What people believe decides what a town left to itself would choose, and how it feels about the choice.
	for pair: Array in [["insular", "own"], ["cosmopolitan", "open"], ["common_stores", "tenth"], ["festive", "fair"]]:
		var led: City = make_market()
		for cohort: Dictionary in QuarterLife.get_cohorts(led):
			cohort["values"] = {pair[0]: TownQuarters.count_families(cohort)}
		check(TownStalls.get_best(led) == pair[1], "%s people want %s, not %s" % [pair[0], pair[1], TownStalls.get_best(led)])
		TownStalls.rule(led, {})
		check(float(QuarterLife.get_cohorts(led)[0]["trust"]) > 0.0 and TownStalls.get_way(led) == pair[1], "and think better of whoever gives it to them")

	var blocks: Array = TownStalls.get_blocks(town)
	check(blocks.size() == 2 and " ".join(blocks[1]["lines"]).contains("brought in"), "the page tells what the last market brought: %s" % [blocks[1]["lines"]])
	# A whole month of the quarters runs with a market in it.
	QuarterLife.advance_month(town)
	print("%s town_stalls_validation (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
