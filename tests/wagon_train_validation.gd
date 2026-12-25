extends SceneTree

# The wagon train (WagonTrain, a sprint default; docs/MIDDLE_YEARS.md): offered when a town lacks one
# thing and has another to spare; takes families from work and goods from the common store, and brings
# back what it said unless the road or its leader had other ideas; the market town tires of one good.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_offered_on_plenty_and_want()
	test_there_and_back()
	test_what_stays()
	test_the_market_tires()
	test_who_leads()
	test_every_ending()
	test_saved()
	if failure_count > 0:
		push_error("Wagon train validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Wagon train validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

func town(food: int = 0, wood: int = 3000) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.trust_progress = 0.0
		household.housing_status = Household.RESIDENCE_HOUSED
		household.stores_share = {}
	city.resources["food"] = food
	city.resources["wood"] = wood
	city.resources["tools"] = 0
	return city

func test_offered_on_plenty_and_want() -> void:
	var city: City = town()
	check(WagonTrain.is_on(city), "a frontier town may send wagons")
	var idea: Dictionary = WagonTrain.get_suggestion(city)
	check(str(idea.get("give", "")) == "wood" and str(idea.get("get", "")) == "food", "wood goes for food")
	check(WagonTrain.get_cards(city).size() == 1 and (WagonTrain.get_cards(city)[0]["buttons"] as Array).size() >= 2, "a card offers a leader")
	check(WagonTrain.get_suggestion(town(0, 0)).is_empty(), "a town with nothing to spare is offered nothing")
	check(WagonTrain.get_suggestion(town(20000, 3000)).get("get", "") != "food", "nor food for a full store")
	var off: City = town()
	off.set_meta("no_wagon_train", true)
	check(WagonTrain.get_cards(off).is_empty() and not WagonTrain.send(off, "wood", "food", 1, off.households[0].id), "off, there is none")

func test_there_and_back() -> void:
	var city: City = town()
	var leader: Household = city.households[2]
	var plan: Dictionary = WagonTrain.get_plan(city, "wood", "food", 1, leader)
	check(int(plan["give_amount"]) <= EconomyBalance.WAGON_LOAD and int(plan["get_amount"]) > 0, "a wagon has its load")
	check(WagonTrain.send(city, "wood", "food", 1, leader.id), "they set out")
	check(int(city.resources["wood"]) == 3000 - int(plan["give_amount"]), "the goods leave the store")
	check(city.defense.is_called_up(leader.id) and not city.defense.is_called_up(city.households[1].id), "the family does no work at home")
	check(not city.defense.choose_militia().has(leader.id), "and can't be called to the militia")
	check(not WagonTrain.send(city, "wood", "food", 1, city.households[1].id), "one train at a time")
	city.wagon_train["road"]["tale"] = WagonTrain.FAIR
	WagonTrain.advance_day(city)
	check(WagonTrain.is_out(city), "it is away for its days")
	city.construction.day = int(city.wagon_train["road"]["arrives"])
	WagonTrain.advance_day(city)
	check(not WagonTrain.is_out(city) and int(city.resources["food"]) == int(plan["get_amount"]), "and brings what was planned")
	check(TownLedger.get_share(leader, "food") == int(floor(float(plan["get_amount"]) * EconomyBalance.WAGON_DUE)), "less the family's due")
	check(leader.trust_progress > 0.0 and leader.standing_progress > 0.0, "and is the better thought of")
	check(not city.defense.is_called_up(leader.id), "and goes back to work")
	check(WagonTrain.get_suggestion(city).is_empty() and not WagonTrain.send(city, "wood", "food", 1, leader.id), "the oxen rest")
	city.construction.day += EconomyBalance.WAGON_REST_DAYS
	check(WagonTrain.send(city, "wood", "food", 1, leader.id), "and can go again")

# The town's tools and its toolmaker stay home.
func test_what_stays() -> void:
	var city: City = town(0, 0)
	city.resources["tools"] = 60
	var shop: Building = Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.construction.get_size(Building.BUILDING_TOOLMAKER))
	city.add_building(shop, city.households[0])
	shop.assigned_workers = 1
	check(not WagonTrain.can_go(city, city.households[0]) and WagonTrain.can_go(city, city.households[1]), "the toolmaker doesn't go")
	for index in range(1, 6):
		city.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(20 + 6 * index, 12), city.construction.get_size(Building.BUILDING_FARM)), city.households[index])
	if float(ToolOutlook.read(city)["cover_months"]) < EconomyBalance.WAGON_KEEPS_TOOLS_MONTHS:
		check(WagonTrain.get_surplus(city, "tools") == 0, "nor tools the town is wearing out")

func test_the_market_tires() -> void:
	var city: City = town()
	var before: float = WagonTrain.get_glut(city, "wood")
	WagonTrain.send(city, "wood", "food", 1, city.households[0].id)
	check(before == 1.0 and WagonTrain.get_glut(city, "wood") < 1.0 and WagonTrain.get_glut(city, "tools") == 1.0, "wood sold makes wood cheaper there, and nothing else")
	city.construction.day += Calendar.DAYS_PER_YEAR
	check(WagonTrain.get_glut(city, "wood") == 1.0, "for a year")

func test_who_leads() -> void:
	var city: City = town()
	check(WagonTrain.get_candidates(city).size() == 2, "there is always a choice of leader")
	var sharp: Household = city.households[1]
	sharp.value_strengths = {"acquisitive": 2}
	var loyal: Household = city.households[3]
	loyal.trust = 2
	var chosen: Array[Household] = WagonTrain.get_candidates(city)
	check(chosen[0] == loyal and chosen.has(sharp), "the trusting family and the bargainer are both offered")
	check(int(WagonTrain.get_plan(city, "wood", "food", 1, sharp)["get_amount"]) >= int(WagonTrain.get_plan(city, "wood", "food", 1, loyal)["get_amount"]), "the bargainer brings no less")
	check(WagonTrain.may_skim(sharp) and not WagonTrain.may_skim(loyal), "but may keep some")
	loyal.trust = -3
	check(WagonTrain.may_vanish(loyal), "one that distrusts the leaders may not return")
	check(WagonTrain.get_danger(city, sharp, 3) < WagonTrain.get_danger(city, sharp, 1), "more wagons are safer")

func test_every_ending() -> void:
	for tale: String in WagonTrain.TALES:
		var city: City = town()
		var leader: Household = city.households[2]
		var families: int = city.households.size()
		WagonTrain.send(city, "wood", "food", 1, leader.id)
		var due: int = int(city.wagon_train["road"]["get_amount"])
		city.wagon_train["road"]["tale"] = tale
		city.construction.day = int(city.wagon_train["road"]["arrives"])
		WagonTrain.advance_day(city)
		var food: int = int(city.resources["food"])
		var ok: bool = food == due
		match tale:
			WagonTrain.LUCKY:
				ok = food > due
			WagonTrain.ROBBED:
				ok = food < due and food > 0
			WagonTrain.GONE:
				ok = food == 0 and city.households.size() == families - 1
		check(ok, "a journey that ends %s brings what it should (%d of %d)" % [tale, food, due])
		check(TownLedger.get_community(city, "food") >= 0, "and the ledger balances (%s)" % tale)
		print(" / ".join(city.wagon_train["news"]["lines"]))

func test_saved() -> void:
	var city: City = town()
	print("\n".join(WagonTrain.get_cards(city)[0]["lines"]))
	WagonTrain.send(city, "wood", "food", 1, city.households[0].id)
	var saved: Dictionary = bytes_to_var(var_to_bytes(GameState.capture_city(city)))
	check(saved["fields"]["wagon_train"] == city.wagon_train and not city.wagon_train.is_empty(), "a train on the road is saved")
	check(WagonTrain.get_blocks(city).size() == 3, "and shown on the Trade page")
