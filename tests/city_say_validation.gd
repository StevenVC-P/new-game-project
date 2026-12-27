extends "res://tests/town_laws_validation.gd"

# What a city and a great city ask of the player (CitySay, CityBread; docs/LAWS.md): nobody asks before the city stage;
# who sits decides who pays, and the whole pays what the card says; an unheard quarter grows bitter, works slower, bars its
# gates and asks for another way; every answer does what its card says; and bread from abroad, from the realm and by right
# each cost what they say.

func make_great(families: int = 6000, stage: int = SettlementStage.CITY) -> City:
	var town: City = make_city(families)
	town.settlement.stage = stage
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		cohort["values"] = {}
	return town

# A month's dues by livelihood from the same work, with nobody's feelings in it.
func get_dues(town: City) -> Dictionary:
	var quarter: Dictionary = TownQuarters.get_newest(town)
	var mean: float = CitySay.get_mean_heard(town)
	var dues: Dictionary = {"sum": 0.0}
	for livelihood: String in quarter["cohorts"]:
		if TownQuarters.count_families(quarter["cohorts"][livelihood]) > 0:
			dues[livelihood] = CitySay.get_dues_factor(town, quarter, livelihood, mean)
			dues["sum"] += float(dues[livelihood]) / 6.0
	return dues

func pass_months(town: City, months: int) -> void:
	for index: int in months:
		town.construction.day += Calendar.DAYS_PER_MONTH
		CitySay.advance_month(town)

func rise(way: String = "old_town") -> City:
	var town: City = make_great()
	pass_months(town, 1)
	CitySay.act(town, {"do": "say", "way": way})
	town.quarters["chest"]["food"] = 0.0
	for index: int in 90:
		if CitySay.get_rising(town).is_empty():
			pass_months(town, 1)
	return town

func run() -> void:
	var small: City = make_great(600, SettlementStage.TOWN)
	pass_months(small, 2)
	check(CitySay.get_notices(small).is_empty() and CityBread.get_notices(small).is_empty() and not small.quarters.has("say"), "a market town has one leader, and nobody asks")
	QuarterLife.get_cohorts(small)[0]["trust"] = -300.0
	pass_months(small, 24)
	check(float(QuarterLife.get_cohorts(small)[0]["trust"]) > -150.0, "there an old grudge fades")

	var town: City = make_great()
	pass_months(town, 1)
	var asked: Array[Dictionary] = CitySay.get_notices(town)
	check(asked.size() == 1 and asked[0]["buttons"].size() == CitySay.WAYS.size(), "at ten thousand people they ask who has a say, five ways")
	var even: Dictionary = get_dues(town)
	check(is_equal_approx(even["fields"], even["cloth"]) and absf(even["sum"] - 1.0) < 0.02, "until it is settled all pay alike")
	CitySay.act(town, {"do": "say", "way": "trades"})
	var by_trades: Dictionary = get_dues(town)
	check(by_trades["cloth"] < 0.85 and by_trades["fields"] > 1.15 and absf(by_trades["sum"] - 1.0) < 0.02, "with the masters sitting, the crafts pay less and the fields pay it for them (cloth %.2f, fields %.2f, all %.2f)" % [by_trades["cloth"], by_trades["fields"], by_trades["sum"]])
	check(CitySay.get_notices(town).is_empty() and not CitySay.may_change(town), "it is settled, for years")
	CitySay.act(town, {"do": "say", "way": "quarters"})
	check(CitySay.get_way(town) == "trades", "and can't be changed on a whim")
	town.construction.day += EconomyBalance.SAY_KEEPS_DAYS
	CitySay.act(town, {"do": "say", "way": "wealth"})
	var quarter: Dictionary = TownQuarters.get_newest(town)
	quarter["cohorts"]["stone"]["rung"] = 2.0 * TownQuarters.count_families(quarter["cohorts"]["stone"])
	CitySay.own_state(town)["common"] = CitySay.get_common_rung(town)
	var by_wealth: Dictionary = get_dues(town)
	check(by_wealth["stone"] < 0.6 and by_wealth["fields"] > 1.05 and absf(by_wealth["sum"] - 1.0) < 0.05, "with the well-off sitting, the poor pay for them (%.2f, %.2f, all %.2f)" % [by_wealth["stone"], by_wealth["fields"], by_wealth["sum"]])
	town.construction.day += EconomyBalance.SAY_KEEPS_DAYS
	CitySay.act(town, {"do": "say", "way": "quarters"})
	check(absf(float(get_dues(town)["sum"]) - 0.8) < 0.03, "quarters that sit for themselves pay a fifth less")

	# Belief decides whether the old families' rule is borne.
	var plain: City = rise()
	var rising: Dictionary = CitySay.get_rising(plain)
	check(not rising.is_empty(), "a quarter nobody hears grows bitter and bars its gates (after %d months)" % ((plain.construction.day) / Calendar.DAYS_PER_MONTH))
	var devoted: City = make_great()
	for cohort: Dictionary in QuarterLife.get_cohorts(devoted):
		cohort["values"] = {"ancestral": 700, "elder_reverence": 700, "traditionalist": 500}
	pass_months(devoted, 1)
	CitySay.act(devoted, {"do": "say", "way": "old_town"})
	pass_months(devoted, 90)
	check(CitySay.get_rising(devoted).is_empty() and CitySay.get_quarter_feeling(TownQuarters.get_newest(devoted)) > 0.0, "one that reveres its elders is glad of the same rule")
	var cohort: Dictionary = QuarterLife.get_cohorts(plain)[0]
	check(CitySay.get_work_factor(cohort) < 0.95 and CitySay.get_work_factor(QuarterLife.get_cohorts(devoted)[0]) > 1.0, "the bitter work slower, the glad a little harder")
	check(get_dues(plain)["sum"] == 0.0, "nothing comes to the chest from behind barred gates")
	var card: Dictionary = CitySay.get_notices(plain)[0]
	check("barred its gates" in card["title"] and card["buttons"].size() == 2, "the player is asked: grant it or send the watch, with no bread in the chest")

	var fed: City = rise()
	fed.quarters["chest"]["food"] = 1000000.0
	var before: float = count_all(fed)["larder"]
	var lost_from_chest: float = CitySay.get_bread_asked(fed)
	check(CitySay.get_notices(fed)[0]["buttons"].size() == 3, "with bread in it, that too")
	CitySay.act(fed, {"do": "chest"})
	check(CitySay.get_rising(fed).is_empty() and CitySay.get_way(fed) == "old_town" and absf(1000000.0 - float(fed.quarters["chest"]["food"]) - lost_from_chest) < 1.0 and absf(float(count_all(fed)["larder"]) - before - lost_from_chest) < 2.0, "the chest's bread reaches their homes and changes nothing else")

	var granted: City = rise()
	var wanted: String = CitySay.get_rising(granted)["way"]
	var felt: float = CitySay.get_quarter_feeling(TownQuarters.get_newest(granted))
	CitySay.act(granted, {"do": "grant"})
	check(CitySay.get_way(granted) == wanted and CitySay.get_quarter_feeling(TownQuarters.get_newest(granted)) > felt, "granted, they have the way they asked for")

	var beaten: City = rise()
	var people: int = TownQuarters.get_people(beaten)
	CitySay.act(beaten, {"do": "watch"})
	check(CitySay.get_way(beaten) != "old_town" and TownQuarters.get_people(beaten) < people, "a watch too small is thrown out, people die, and the quarter has its way (%d dead)" % (people - TownQuarters.get_people(beaten)))
	var broken: City = rise()
	broken.works = {"list": [], "plan": "", "asked": -1}
	broken.defense.called_household_ids.assign(range(100))
	felt = CitySay.get_quarter_feeling(TownQuarters.get_newest(broken))
	CitySay.act(broken, {"do": "watch"})
	check(CitySay.get_way(broken) == "old_town" and CitySay.get_rising(broken).is_empty() and CitySay.get_quarter_feeling(TownQuarters.get_newest(broken)) < felt, "a strong one breaks the gates, and they hate you for it")
	pass_months(broken, 48)
	check(CitySay.get_rising(broken).is_empty(), "and are held quiet for years")

	var ignored: City = rise()
	pass_months(ignored, 5)
	check(CitySay.get_way(ignored) != "old_town" and CitySay.get_rising(ignored).is_empty(), "left unanswered they take their seats themselves")
	var ruled: City = rise()
	ruled.quarters["chest"]["food"] = 1000000.0
	var against: Dictionary = {}
	for value: String in CitySay.WAYS[CitySay.get_rising(ruled)["way"]]["felt"]:
		if float(CitySay.WAYS[CitySay.get_rising(ruled)["way"]]["felt"][value]) < 0.0:
			against[value] = 3
	check(CitySay.rule(rise(), {}) == "rising_grant" and CitySay.rule(ruled, against) == "rising_chest", "leaders answer by what they believe")

	# Those who sit bear on the laws.
	var lawful: City = make_great()
	pass_law(lawful, "hunger", "bread_usual")
	var strength: float = TownLaws.get_strength(lawful, TownLaws.get_law(lawful, "bread_usual"))
	for each: Dictionary in QuarterLife.get_cohorts(lawful):
		each["values"] = {"soil": 1000}
	pass_months(lawful, 1)
	CitySay.act(lawful, {"do": "say", "way": "quarters"})
	pass_months(lawful, 1)
	check(TownLaws.get_strength(lawful, TownLaws.get_law(lawful, "bread_usual")) < strength, "a law those who sit don't want is kept worse")

	test_bread()
	test_saved()
	print("%s city_say_validation (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)

# A city with everything settled, saved in the middle of it, lives the next months as the one never saved does.
func test_saved() -> void:
	var town: City = make_great(6000, SettlementStage.GREAT_CITY)
	pass_months(town, 1)
	CitySay.act(town, {"do": "say", "way": "quarters"})
	CityBread.act(town, {"way": "right"})
	TownStalls.act(town, {"way": "tenth"})
	town.product_lines["rots"] = true
	town.defense.front[LostWar.KEY] = {"men": 12, "until": town.construction.day + 40, "by": "Rii"}
	var live: Callable = func(one: City, days: int) -> void:
		for _day in range(days):
			one.day_of_year = posmod(one.construction.day, Calendar.DAYS_PER_YEAR) + 1
			one.tick()
	seed(11)
	live.call(town, 35)
	var saved: PackedByteArray = var_to_bytes(GameState.capture_city(town))
	var again: City = GameState.restore_city(bytes_to_var(saved))
	check(var_to_bytes(GameState.capture_city(again)) == saved, "a city with its say, bread, stalls and soldiers comes back as it was saved")
	seed(12)
	live.call(town, 65)
	seed(12)
	live.call(again, 65)
	check(TownStalls.get_way(again) == "tenth" and CityBread.get_way(again) == "right" and CitySay.get_way(again) == "quarters", "and holds to what was settled")
	# Soldiers go with the realm's month, which a town by itself doesn't have.
	for one: City in [town, again]:
		LostWar.advance_month(one)
	check(not LostWar.is_quartered(town) and not LostWar.is_quartered(again), "the soldiers leave both on the same day")
	check(GameState.capture_city(again) == GameState.capture_city(town), "and lives the next months the same")

func test_bread() -> void:
	var town: City = make_great(6000)
	check(CityBread.get_notices(town).is_empty() and CityBread.get_blocks(town).size() == 2, "a city may settle its bread, and isn't asked")
	town.settlement.stage = SettlementStage.GREAT_CITY
	check(CityBread.get_notices(town).size() == 1 and CityBread.get_notices(town)[0]["buttons"].size() == 3, "a great city asks; without a realm, three ways")
	CityBread.act(town, {"way": "realm"})
	check(CityBread.get_way(town) == "fields" and CityBread.is_asked(town), "a city with no other towns can't live off them")
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		cohort["goods"]["food"] = 0.0
	town.quarters["chest"] = {"food": 0.0, "wares": 1000.0, "clothing": 500.0}
	var worth: float = 1000.0 * QuarterLife.worth_of("wares") + 500.0 * QuarterLife.worth_of("clothing")
	CityBread.act(town, {"way": "merchants"})
	CityBread.advance_month(town)
	var last: Dictionary = CityBread.get_state(town)["last"]
	var left: float = float(town.quarters["chest"]["wares"]) * QuarterLife.worth_of("wares") + float(town.quarters["chest"]["clothing"]) * QuarterLife.worth_of("clothing")
	check(float(last["came"]) > 0.0 and absf(worth - left - float(last["paid"])) < 1.0 and is_equal_approx(town.quarters["chest"]["food"], last["came"]), "merchants bring what the chest pays for (%d food for %d worth)" % [last["came"], last["paid"]])
	check(CityBread.get_factor(town, "arrivals") == 1.0, "and nothing else changes")
	town.construction.day += EconomyBalance.BREAD_KEEPS_DAYS
	CityBread.act(town, {"way": "right"})
	check(CityBread.get_factor(town, "arrivals") > 1.0 and CityBread.get_factor(town, "work") < 1.0 and CityBread.get_factor(town, "dues") > 1.0, "bread by right draws the poor, eases work and is paid for by growers")
	town.quarters["chest"]["food"] = 0.0
	var trust: float = float(QuarterLife.get_cohorts(town)[0]["trust"])
	CityBread.advance_month(town)
	check(float(QuarterLife.get_cohorts(town)[0]["trust"]) < trust, "an empty chest is a broken promise")
	town.construction.day += EconomyBalance.BREAD_KEEPS_DAYS
	town.realm["towns"] = 3
	CityBread.act(town, {"way": "realm"})
	var other: City = make_town(12)
	other.add_resource("food", 50000, "test")
	var held: int = int(other.resources["food"])
	var sent: float = CityBread.send(other, town, 4)
	var carts: Array = town.trade.sisters.get("carts", [])
	check(sent > 0.9 and carts.size() == 1 and int(carts[0]["goods"]["food"]) == held - int(other.resources["food"]), "each town of the realm sends its part, by cart (%d food)" % (held - int(other.resources["food"])))
	check(TakenTown.format_people(1234567) == "1,234,567", "large numbers read well")
