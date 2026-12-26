extends SceneTree

# Bringing in a master (TownMasters) and the way of a craft it brings (CraftWays): the terms, its coming, its keep in a
# hungry month, teaching one family or all comers or none, staying or going, the way passed on, grown old and lost,
# other towns sending for those who hold it, and that all of it is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const CRAFT: String = "joiner"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_off", "test_the_draft", "test_a_right_bars_it", "test_it_comes", "test_a_home", "test_the_first_keep", "test_its_keep", "test_a_pupil_pays", "test_a_pupil", "test_open_teaching", "test_secrets", "test_staying_and_going", "test_the_way", "test_a_tradition", "test_bids", "test_cards", "test_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town masters validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town masters validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.influence.reconsider_work = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	if on:
		TownMasters.turn_on(city)
	TownCompact.set_preset(city, "private")
	city.resources["food"] = 60000
	city.construction.day = 400
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.trust_progress = 0.0
		household.contentment = 0
		household.hardship_points = 0
		household.short_days_this_month = 0
	return city

func give_work(city: City, household: Household, type: String) -> Building:
	var building: Building = Building.new(-1, type, Vector2i(30 + 4 * household.id, 30))
	city.add_building(building)
	building.assigned_household_id = household.id
	building.assigned_workers = 1
	return building

# The town's own are housed before a stranger is.
func make_room(city: City) -> void:
	for i in range(20):
		if city.get_empty_house_building_ids().is_empty():
			city.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(10 + 3 * i, 50)))

func bring(city: City, teach: String, keep: String = TownMasters.PLAIN) -> Household:
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": teach, "keep": keep}
	_check(TownMasters.send(city), "the town sends for a master")
	make_room(city)
	var master: Household = TownMasters.arrive(city)
	master.set_values({})
	# Past the months handed over when it came (test_the_first_keep).
	TownMasters.get_part(city, "master")["laid_by"] = 0
	TownLedger.set_share(master, "food", 0)
	return master

func lost(household: Household) -> float:
	return -(float(household.trust) + household.trust_progress)

func month(city: City) -> void:
	city.construction.day += 30
	city.resources["migration_month_index"] = int(city.resources["migration_month_index"]) + 1
	TownMasters.advance_month(city)

func test_off() -> bool:
	var city: City = town(false)
	_check(not TownMasters.is_on(city) and not TownMasters.send(city) and TownMasters.get_blocks(city).is_empty() and TownMasters.get_warnings(city).is_empty(), "off, no one is sent for")
	TownMasters.advance_month(city)
	_check(not city.product_lines.has(TownMasters.KEY) and not city.product_lines.has(CraftWays.KEY), "and nothing is kept")
	return true

func test_the_draft() -> bool:
	var city: City = town()
	var crafts: Array[String] = TownMasters.get_crafts(city)
	_check(crafts.has(CRAFT) and crafts.size() > 1, "crafts to choose from: %s" % [crafts])
	var first: String = str(TownMasters.get_draft(city)["craft"])
	TownMasters.act(city, {"do": "draft", "part": "craft", "steps": 1})
	_check(str(TownMasters.get_draft(city)["craft"]) != first, "the next craft")
	var chances: Dictionary = {}
	for teach: String in TownMasters.TEACHING:
		chances[teach] = int(TownMasters.get_chance(city, {"craft": CRAFT, "teach": teach, "keep": TownMasters.PLAIN})["percent"])
	_check(chances["own"] > chances["pupil"] and chances["pupil"] > chances["open"], "masters come readiest who may keep their secrets: %s" % [chances])
	_check(int(TownMasters.get_chance(city, {"craft": CRAFT, "teach": "pupil", "keep": "generous"})["percent"]) > int(chances["pupil"]), "and for a generous keep")
	city.households[0].short_days_this_month = 5
	_check(int(TownMasters.get_chance(city, {"craft": CRAFT, "teach": "own", "keep": "generous"})["percent"]) == 0, "none to a hungry town")
	city.households[0].short_days_this_month = 0
	TownMasters.act(city, {"do": "send"})
	_check(not TownMasters.get_part(city, "offer").is_empty() and not TownMasters.send(city), "one offer at a time")
	var before: float = lost(city.households[0])
	TownMasters.act(city, {"do": "withdraw"})
	_check(TownMasters.get_part(city, "offer").is_empty() and is_equal_approx(lost(city.households[0]), before), "taken back before an answer, it costs nothing")
	return true

func test_a_home() -> bool:
	for housed: bool in [true, false]:
		var city: City = town()
		var neighbour: Household = city.households[0]
		ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": "own", "keep": "plain"}
		TownMasters.send(city)
		var chance: int = int(TownMasters.get_chance(city, TownMasters.get_part(city, "offer"))["percent"])
		_check(TownMasters.get_home_timber(city) > 0, "no house stands empty")
		var master: Household = TownMasters.arrive(city)
		_check(TownMasters.is_homeless(master), "it lodges until it has built one")
		for i in range(EconomyBalance.MASTER_HOME_DAYS / 30 - 1):
			month(city)
		_check(city.get_household_by_id(master.id) != null and not TownMasters.get_warnings(city).is_empty(), "the player hears it still has none")
		if housed:
			make_room(city)
			master.move_to_house(int(city.get_empty_house_building_ids()[0]))
		var before: float = lost(neighbour)
		month(city)
		_check((city.get_household_by_id(master.id) != null) == housed, "housed %s, it %s" % [housed, "stays" if housed else "goes"])
		if not housed:
			_check(lost(neighbour) > before and int(TownMasters.get_chance(city, {"craft": CRAFT, "teach": "own", "keep": "plain"})["percent"]) < chance, "the town's word is worth less, to its own and to other masters")
	return true

func test_the_first_keep() -> bool:
	var city: City = town()
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": "own", "keep": "plain"}
	var first: int = TownMasters.get_first_keep(city, "plain")
	var shares: int = TownLedger.get_shares_total(city, "food")
	city.resources["food"] = shares + first - 1
	_check(TownMasters.get_blocker(city, TownMasters.get_draft(city)).contains(str(first)) and not TownMasters.send(city), "a town that can't show the first keep is told so, and can't send")
	city.resources["food"] = shares + first
	_check(TownMasters.send(city), "one that can, can")
	city.resources["food"] = shares + first - 1
	var chance: Dictionary = TownMasters.get_chance(city, TownMasters.get_part(city, "offer"))
	_check(int(chance["percent"]) == 0 and TownMasters.describe_chance(city, TownMasters.get_part(city, "offer")).contains(str(first)), "having spent it since, none comes")
	city.resources["food"] = shares + first
	var master: Household = TownMasters.arrive(city)
	_check(TownLedger.get_share(master, "food") >= first and TownLedger.get_community(city, "food") <= 0, "it is handed over when it comes")
	var hungry: Household = city.households[0]
	hungry.short_days_this_month = 12
	for i in range(EconomyBalance.MASTER_LAID_BY_MONTHS - 1):
		TownMasters.pay_keep(city, master, TownMasters.get_part(city, "master"))
	_check(int(TownMasters.get_part(city, "master")["unpaid"]) == 0 and lost(hungry) > 0.0, "it is paid through those months, and the hungry see it")
	for i in range(2):
		TownMasters.pay_keep(city, master, TownMasters.get_part(city, "master"))
	_check(int(TownMasters.get_part(city, "master")["unpaid"]) == 1, "then the town owes it each month")
	return true

func test_a_pupil_pays() -> bool:
	for rich: bool in [true, false]:
		var city: City = town()
		var master: Household = bring(city, "pupil")
		var pupil: Household = TownMasters.get_candidates(city)[0]["household"]
		TownMasters.choose_pupil(city, pupil.id)
		var owed: int = TownMasters.get_keep_cost(city, master.total_population, "plain")
		var own: int = 20 * owed if rich else owed
		TownLedger.set_share(pupil, "food", own)
		city.resources["food"] = TownLedger.get_shares_total(city, "food")
		month(city)
		var record: Dictionary = TownMasters.get_part(city, "master")
		_check(int(record["unpaid"]) == (0 if rich else 1) and TownLedger.get_share(pupil, "food") == (own - owed if rich else own), "the community bare, a pupil with food to spare pays, one without does not")
		_check(int(record["paid_by"]) == (pupil.id if rich else -1), "and the card can say who")
	return true

func test_a_right_bars_it() -> bool:
	var city: City = town()
	GreatFamilies.own_table(city, "rights")[CRAFT] = {"line": city.get_lineage_origin_id(city.households[0]), "since": 0}
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": "pupil", "keep": "plain"}
	_check(TownMasters.get_blocker(city, TownMasters.get_draft(city)) != "" and not TownMasters.send(city), "no master comes where one family holds the right to its trade")
	return true

func test_it_comes() -> bool:
	var city: City = town()
	var homes: int = city.households.size()
	give_work(city, city.households[0], CRAFT)
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": "own", "keep": "generous"}
	TownMasters.send(city)
	make_room(city)
	for i in range(12):
		if TownMasters.get_master(city) == null and not TownMasters.get_part(city, "offer").is_empty():
			month(city)
	var master: Household = TownMasters.get_master(city)
	_check(master != null and city.households.size() == homes + 1, "a master comes within the year")
	if master == null:
		return true
	_check(HouseholdEconomy.get_level(master, CRAFT) > 0.95 and CraftWays.holds(city, master, CRAFT), "it knows its trade whole, and holds its way")
	_check(ProductLines.is_offered(city, CRAFT), "and the trade is open to it")
	_check(lost(city.households[0]) > 0.0 and HouseholdMemory.get_disposition(city.households[0], master.id) < 0, "the family already at the craft resents it")
	var terms: Array = []
	TownMasters.add_term(city, master, CRAFT, terms)
	TownMasters.add_term(city, city.households[0], CRAFT, terms)
	_check(terms.size() == 1, "it came to do this work; no one else did")
	var bench: Building = give_work(city, master, CRAFT)
	_check(OccupationReview.get_triggers(city, master, bench).is_empty(), "and doesn't look for other work")
	return true

func test_its_keep() -> bool:
	var city: City = town()
	var hungry: Household = city.households[0]
	var fed: Household = city.households[1]
	var master: Household = bring(city, "own")
	give_work(city, master, CRAFT)
	var owed: int = TownMasters.get_keep_cost(city, master.total_population, "plain")
	var share: int = TownLedger.get_share(master, "food")
	var held: int = TownLedger.get_community(city, "food")
	hungry.short_days_this_month = 12
	var before: float = lost(fed)
	month(city)
	_check(owed > 0 and TownLedger.get_share(master, "food") == share + owed and TownLedger.get_community(city, "food") == held - owed, "the community pays its keep: %d" % owed)
	_check(lost(hungry) > 0.0 and HouseholdMemory.get_disposition(hungry, master.id) < 0 and is_equal_approx(lost(fed), before), "a hungry family sees it, a fed one doesn't mind")
	hungry.short_days_this_month = 0
	TownMasters.act(city, {"do": "keep", "keep": "stopped"})
	month(city)
	_check(int(TownMasters.get_part(city, "master")["unpaid"]) == 1 and not TownMasters.get_warnings(city).is_empty(), "unpaid once, the player is warned")
	TownLedger.set_share(master, "food", 100 * owed)
	month(city)
	_check(city.get_household_by_id(master.id) != null and int(TownMasters.get_part(city, "master")["unpaid"]) == 2, "unpaid twice, one who lives by its craft stays")
	TownLedger.set_share(master, "food", 0)
	month(city)
	_check(city.get_household_by_id(master.id) == null and CraftWays.get_way(city, CRAFT).is_empty() and (city.product_lines[CraftWays.LOST] as Dictionary).has(CRAFT), "one with an empty larder leaves, and its way with it")
	return true

func test_a_pupil() -> bool:
	var city: City = town()
	var master: Household = bring(city, "pupil")
	TownLedger.set_share(master, "food", 1000)
	master.set_values({"community": ["welcoming"]})
	var candidates: Array = TownMasters.get_candidates(city)
	_check(candidates.size() >= 2 and candidates.size() <= EconomyBalance.MASTER_CANDIDATES, "a few families to choose from")
	var pupil: Household = candidates[0]["household"]
	var other: Household = candidates[1]["household"]
	other.personality[HouseholdCharacter.AMBITION] = 2
	HouseholdEconomy.ensure_seeded(city, other)
	other.proficiency[CRAFT] = 0.5
	_check(not TownMasters.choose_pupil(city, master.id) and TownMasters.choose_pupil(city, pupil.id) and not TownMasters.choose_pupil(city, other.id), "one is chosen, once")
	_check(HouseholdMemory.get_disposition(other, pupil.id) < 0 and lost(other) > 0.0 and lost(pupil) < 0.0, "an ambitious family passed over remembers it")
	_check(TownMasters.get_output_factor(city, pupil) < 1.0 and TownMasters.get_output_factor(city, other) == 1.0, "a pupil's own work suffers a little")
	month(city)
	_check((TownMasters.get_part(city, "master")["taught"] as Dictionary).is_empty(), "with no bench there is no teaching")
	give_work(city, master, CRAFT)
	TownMasters.act(city, {"do": "keep", "keep": "stopped"})
	for i in range(3):
		month(city)
	_check(int(TownMasters.get_part(city, "master")["taught"].get(str(pupil.id), 0)) == 1, "it teaches no one for nothing")
	TownMasters.act(city, {"do": "keep", "keep": "plain"})
	TownMasters.get_part(city, "master")["taught"] = {}
	for i in range(EconomyBalance.MASTER_TEACH_MONTHS):
		_check(not CraftWays.holds(city, pupil, CRAFT), "not learned before its time")
		month(city)
	_check(CraftWays.holds(city, pupil, CRAFT) and HouseholdEconomy.get_level(pupil, CRAFT) >= HouseholdEconomy.ESTABLISHED, "in %d months it has the way" % EconomyBalance.MASTER_TEACH_MONTHS)
	_check(HouseholdMemory.get_disposition(pupil, master.id) > 0 and HouseholdMemory.get_disposition(master, pupil.id) > 0, "and the two are friends")
	_check(TownMasters.get_output_factor(city, pupil) == 1.0 and CraftWays.get_output_factor(city, pupil, CRAFT) > 1.0, "and it works the better for it")
	_check(not pupil.value_evidence.is_empty() or HouseholdCharacter.get_strength(pupil, "welcoming") > 0, "something of the master's values came with the craft")
	return true

func test_open_teaching() -> bool:
	var city: City = town()
	var master: Household = bring(city, "open")
	give_work(city, master, CRAFT)
	give_work(city, city.households[0], CRAFT)
	give_work(city, city.households[1], CRAFT)
	give_work(city, city.households[2], "farm")
	_check(TownMasters.get_pupils(city).size() == 2 and not TownMasters.choose_pupil(city, city.households[2].id), "all at the craft learn, and no one is chosen")
	var keen: Household = city.households[3]
	HouseholdEconomy.ensure_seeded(city, keen)
	keen.proficiency[CRAFT] = 0.3
	month(city)
	var coming: Array = TownMasters.get_part(city, "master")["class"]
	_check(coming.has(keen.id) and coming.size() <= EconomyBalance.MASTER_CLASS and not coming.has(city.households[0].id), "others who want to learn come too, a few at a time: %s" % [coming])
	_check(TownMasters.get_output_factor(city, keen) < 1.0 and TownMasters.get_output_factor(city, city.households[0]) == 1.0, "and their own work suffers a little")
	for i in range(EconomyBalance.MASTER_TEACH_MONTHS_OPEN - 1):
		month(city)
	_check(CraftWays.holds(city, keen, CRAFT) and not (TownMasters.get_part(city, "master").get("class", []) as Array).has(keen.id), "one who came to learn holds it, and makes room")
	_check(CraftWays.get_holders(city, CRAFT).size() >= 4, "in time they all hold it: %d" % CraftWays.get_holders(city, CRAFT).size())
	return true

func test_secrets() -> bool:
	var city: City = town()
	var master: Household = bring(city, "own")
	give_work(city, master, CRAFT)
	give_work(city, city.households[0], CRAFT)
	for i in range(6):
		month(city)
	_check(TownMasters.get_pupils(city).is_empty() and CraftWays.get_holders(city, CRAFT).size() == 1, "it keeps its secrets")
	return true

func test_staying_and_going() -> bool:
	for treated_well: bool in [true, false]:
		var city: City = town()
		var master: Household = bring(city, "pupil", "generous" if treated_well else "plain")
		if treated_well:
			give_work(city, master, CRAFT)
			_check(TownMasters.give_gift(city) and not TownMasters.give_gift(city), "it is honoured, once")
			HouseholdMemory.touch_tie(city, city.households[0], master, 2, "Good neighbours")
		else:
			master.trust = -2
			TownMasters.get_part(city, "master")["pupil"] = -1
		TownMasters.get_part(city, "master")["until"] = city.construction.day + 30
		month(city)
		_check(TownMasters.get_part(city, "master").is_empty(), "its years are up")
		_check((city.get_household_by_id(master.id) != null) == treated_well, "treated %s, it %s" % ["well" if treated_well else "badly", "stays" if treated_well else "goes"])
		_check(CraftWays.get_way(city, CRAFT).is_empty() != treated_well, "and so does its way")
		_check(str(TownMasters.get_state(city)["news"]) != "", "the player is told")
	return true

func test_the_way() -> bool:
	var city: City = town()
	var parent: Household = city.households[0]
	var plain: Household = city.households[1]
	for household: Household in [parent, plain]:
		HouseholdEconomy.ensure_seeded(city, household)
		household.proficiency[CRAFT] = 1.0
	CraftWays.give(city, parent, CRAFT, -1)
	var with_it: float = HouseholdEconomy.get_output_factor(city, parent, CRAFT)
	_check(is_equal_approx(with_it, 1.0 + EconomyBalance.WAY_OUTPUT) and is_equal_approx(HouseholdEconomy.get_output_factor(city, plain, CRAFT), 1.0), "as skilled, the one who holds the way makes more: %.2f" % with_it)
	_check(is_equal_approx(CraftWays.get_output_factor(city, parent, "farm"), 1.0), "at that craft and no other")
	_check(CraftWays.get_renown(city, "baskets") > 1.0 and is_equal_approx(CraftWays.get_renown(city, "tools"), 1.0), "its goods are worth more elsewhere")
	var child: Household = Household.new(900, -1, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_TEMPORARY)
	child.parent_household_id = parent.id
	city.households.append(child)
	HouseholdEconomy.ensure_seeded(city, child)
	_check(CraftWays.holds(city, child, CRAFT) and int(CraftWays.get_way(city, CRAFT)["holders"]["900"]["from"]) == parent.id, "a child takes it along")
	child.proficiency[CRAFT] = 0.1
	month(city)
	_check(not CraftWays.holds(city, child, CRAFT) and CraftWays.holds(city, parent, CRAFT), "and forgets it if it leaves the trade")
	city.households.erase(parent)
	month(city)
	_check(CraftWays.get_way(city, CRAFT).is_empty() and is_equal_approx(CraftWays.get_renown(city, "baskets"), 1.0), "with the last of them it is gone")
	_check(str(city.settlement.chronicle.back()["text"]).contains("No one was left"), "and the town remembers that it had it")
	CraftWays.give(city, plain, CRAFT, -1)
	_check(not (city.product_lines[CraftWays.LOST] as Dictionary).has(CRAFT), "until another brings it back")
	return true

func test_a_tradition() -> bool:
	var city: City = town()
	for i in range(EconomyBalance.WAY_COMMON_HOLDERS):
		HouseholdEconomy.ensure_seeded(city, city.households[i])
		city.households[i].proficiency[CRAFT] = 1.0
		CraftWays.give(city, city.households[i], CRAFT, -1)
	var worth: float = CraftWays.get_renown(city, "baskets")
	CraftWays.advance_month(city)
	_check(not bool(CraftWays.get_way(city, CRAFT)["old"]) and CraftWays.get_draw(city) == 0, "a new way is no tradition")
	city.construction.day += EconomyBalance.WAY_OLD_DAYS
	CraftWays.advance_month(city)
	_check(bool(CraftWays.get_way(city, CRAFT)["old"]) and CraftWays.get_draw(city) > 0 and CraftWays.get_renown(city, "baskets") > worth, "years on, and widely held, it is: it is worth more, and draws families")
	return true

func test_bids() -> bool:
	for answer: String in ["match", "forbid", "choose"]:
		var city: City = town()
		var holder: Household = city.households[0]
		var free: Household = city.households[1]
		free.value_strengths["self_governing"] = 2
		HouseholdEconomy.ensure_seeded(city, holder)
		holder.proficiency[CRAFT] = 1.0
		holder.contentment = 2
		CraftWays.give(city, holder, CRAFT, -1)
		for i in range(400):
			if TownMasters.get_part(city, "bid").is_empty():
				month(city)
		_check(int(TownMasters.get_part(city, "bid").get("id", -1)) == holder.id, "in time another town sends for it")
		_check(not TownMasters.get_warnings(city).is_empty(), "and the player hears of it")
		var held: int = TownLedger.get_community(city, "food")
		var trust: float = lost(free)
		if answer == "choose":
			holder.trust = -3
		_check(TownMasters.answer_bid(city, answer) and TownMasters.get_part(city, "bid").is_empty(), "the town answers: " + answer)
		match answer:
			"match":
				_check(TownLedger.get_community(city, "food") < held and city.get_household_by_id(holder.id) != null, "matched at a cost, it stays")
			"forbid":
				_check(city.get_household_by_id(holder.id) != null and lost(holder) > 0.0 and lost(free) > trust, "forbidden, it stays and resents it, and so do the free-minded")
				_check(FamilyInitiative.get_reasons(TownMasters.get_mood(city, holder)["terms"], false, 9).has("it was forbidden to go"), "and it will remember")
			"choose":
				_check(city.get_household_by_id(holder.id) == null and str(TownMasters.get_state(city)["news"]).contains("took the"), "distrusting the town, it goes, and the way with it")
	return true

func test_cards() -> bool:
	var city: City = town()
	_check(str(TownMasters.get_blocks(city)[1]["title"]).begins_with("Send for a master"), "a master to send for")
	TownMasters.send(city)
	_check(str(TownMasters.get_blocks(city)[1]["title"]).begins_with("Word is out"), "word is out")
	TownMasters.withdraw(city)
	var master: Household = bring(city, "pupil")
	var card: Dictionary = TownMasters.get_master_card(city)
	_check((card["buttons"] as Array).any(func(b: Dictionary) -> bool: return b["action"]["do"] == "pupil") and str(TownMasters.get_warnings(city)[0]["title"]).contains("whom to teach"), "it asks whom to teach")
	_check(CraftWays.get_cards(city).size() == 1 and CraftWays.describe(city, CRAFT).contains(FamilyNames.get_full(city, master)), "the way it holds is shown")
	return true

func test_save() -> bool:
	var city: City = town()
	var master: Household = bring(city, "pupil")
	give_work(city, master, CRAFT)
	TownMasters.choose_pupil(city, TownMasters.get_candidates(city)[0]["household"].id)
	for i in range(3):
		month(city)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(again.product_lines == city.product_lines, "the master and the ways are saved")
	for each: City in [city, again]:
		for i in range(EconomyBalance.MASTER_TEACH_MONTHS):
			month(each)
	_check(again.product_lines == city.product_lines and CraftWays.get_holders(again, CRAFT).size() == 2, "and go on the same")
	return true
