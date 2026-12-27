extends "res://tests/town_laws_validation.gd"

# The great works (GreatWorks; docs/LAWS.md): one at a time, in a quarter the player names, paid for out of the common
# chest over years, and each does what its card says for the side it stands on.

func run() -> void:
	var town: City = make_city(600)
	GreatWorks.turn_on(town)
	town.settlement.stage = SettlementStage.VILLAGE
	check(GreatWorks.get_choices(town).is_empty(), "a village raises none")
	town.settlement.stage = SettlementStage.TOWN
	TownQuarters.add(town, "n", "Woodend")
	check(GreatWorks.get_choices(town).has("conduit") and not GreatWorks.get_choices(town).has("bridge"), "a town may, but no bridge where there's no river")
	check(GreatWorks.get_notices(town).is_empty(), "nobody asks for one while the chest is bare")
	town.quarters["chest"] = {"stone_blocks": 900.0}
	check(GreatWorks.get_notices(town).size() == 1, "they ask when there is stone to spare")
	GreatWorks.act(town, {"do": "plan", "work": "conduit"})
	var places: Dictionary = GreatWorks.get_notices(town)[0]
	check(places["buttons"].size() == 3, "the player is asked which quarter it stands in")
	GreatWorks.act(town, {"do": "begin", "work": "conduit", "quarter": 1})
	var work: Dictionary = GreatWorks.get_underway(town)
	check(not work.is_empty() and work["side"] == "e" and int(work["master"]) >= 0, "a family has the raising of it (%s)" % str(work.get("name", "")))
	check(GreatWorks.get_choices(town).is_empty(), "one at a time")
	check(GreatWorks.get_factor(town, "fever", "e") == 1.0, "half a conduit carries no water")
	GreatWorks.advance_month(town)
	var stone: float = float(work["given"]["stone_blocks"])
	check(stone > 0.0 and is_equal_approx(stone + float(town.quarters["chest"]["stone_blocks"]), 900.0), "what goes into it comes out of the chest")
	for month: int in 24:
		GreatWorks.advance_month(town)
	check(not GreatWorks.is_done(work) and int(work["lean"]) > 0, "an empty chest leaves it standing half built")
	for good: String in GreatWorks.WORKS["conduit"]["cost"]:
		town.quarters["chest"][good] = 1000000.0
	var months: int = 0
	while not GreatWorks.is_done(work) and months < 200:
		GreatWorks.advance_month(town)
		months += 1
	check(GreatWorks.is_done(work) and months >= 36, "a full one still takes years (%d months more)" % months)
	check(GreatWorks.get_factor(town, "fever", "e") < 0.5 and GreatWorks.get_factor(town, "fever", "n") == 1.0, "it serves the side it stands on")
	check(GreatWorks.get_places(town, "conduit").size() == 1, "the other side may have its own")
	check(GreatWorks.get_blocks(town).size() >= 2, "the community page shows it")
	var saved: Dictionary = str_to_var(var_to_str(town.works))
	check(saved == town.works, "it saves whole")
	print("%s great_works_validation (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
