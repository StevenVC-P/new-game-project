extends SceneTree

# The quarrels over ground that each way of planning a town brings (GroundQuarrels), docs/BUILD_THE_TOWN.md.

const StakesTest = preload("res://tests/founding_stakes_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_not_where_never_asked()
	test_unasked()
	test_poorer()
	test_promise()
	test_moving()
	test_spot()
	test_spot_left_to_them()
	test_spot_comes_of_itself()
	test_giver()
	test_silence_and_rest()
	test_cards()
	test_world_views_differ()
	test_generations()
	test_saved()
	test_one_leaves()
	if failures > 0:
		push_error("Ground quarrels validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Ground quarrels validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

# A town of `planner`'s, at day 12, with nothing in the way of a quarrel.
func make_town(planner: String) -> City:
	var city: City = StakesTest.make_town(planner)
	city.construction.day = 12
	for household: Household in city.households:
		StakesTest.give_view(household, 0)
		TownLedger.set_share(household, "food", 40)
	return city

func open_unasked(city: City) -> Household:
	var household: Household = city.households[0]
	StakesTest.give_view(household, -1)
	FoundingStakes.ask(city, household, "hut", true, true, Vector2i(22, 16), "", {})
	FoundingStakes.build_own(city, FoundingStakes.get_ask(city, household.id, true), false)
	GroundQuarrels.advance_day(city)
	return household

func open_spot(city: City, first: int = 0, second: int = 1) -> Array[Household]:
	var sides: Array[Household] = [city.households[first], city.households[second]]
	var tile: Vector2i = Vector2i(22, 16)
	city.construction.set_occupied(TownLogistics.footprint(tile, Vector2i.ONE), true)
	GroundQuarrels.open(city, GroundQuarrels.SPOT, {"a": sides[0].id, "b": sides[1].id, "tile": tile, "size": Vector2i.ONE, "home": true})
	return sides

func trust(household: Household) -> float:
	return StakesTest.get_trust(household)

func has_home_at(city: City, household: Household, tile: Vector2i) -> bool:
	var project: ConstructionProject = city.construction.get_home_project_for(household.id)
	return project != null and project.tile == tile

func test_not_where_never_asked() -> void:
	var city: City = StakesTest.make_town("")
	city.construction.day = 50
	_check(not GroundQuarrels.can_open(city) and GroundQuarrels.get_cards(city).is_empty(), "a town never asked who plans has none of these quarrels")
	var off: City = make_town(WhoPlans.FAMILIES)
	off.set_meta("no_ground_quarrels", true)
	_check(not GroundQuarrels.can_open(off), "nor one with them switched off")

func test_unasked() -> void:
	for how: String in GroundQuarrels.ANSWERS[GroundQuarrels.UNASKED]:
		var city: City = make_town(WhoPlans.PLAYER)
		var opened: int = city.decisions_opened
		var household: Household = open_unasked(city)
		_check(GroundQuarrels.get_open(city).get("kind", "") == GroundQuarrels.UNASKED and city.decisions_opened == opened + 1, "building without leave comes before the player")
		_check(GroundQuarrels.get_answers(city).has(how), "%s can be answered" % how)
		var project: ConstructionProject = city.construction.get_home_project_for(household.id)
		project.materials_delivered["wood"] = 6
		var wood: int = city.resources["wood"]
		var before: float = trust(household)
		var way: float = WhoPlans.get_way(city)
		GroundQuarrels.answer(city, how)
		_check(GroundQuarrels.get_open(city).is_empty() and is_equal_approx(WhoPlans.get_way(city), way + EconomyBalance.PLAN_WAY_QUARREL * float(GroundQuarrels.WAYS[how])), "%s settles it and moves the town's way" % how)
		match how:
			"stand":
				_check(GroundQuarrels.get_haste(city) == 1 and has_home_at(city, household, Vector2i(22, 16)), "let stand, it stays, and others wait less")
			"down":
				_check(city.construction.get_home_project_for(household.id) == null and city.resources["wood"] == wood + 3 and trust(household) < before, "taken down, half its timber comes back, and it minds")
			"pay":
				_check(TownLedger.get_share(household, "food") == 40 - EconomyBalance.GROUND_FOOD and (city.founding["owed"] as Dictionary).is_empty() and has_home_at(city, household, Vector2i(22, 16)), "paid for, it stays")
		_check(GroundQuarrels.was_told(city, household) == (how != "stand"), "and it asks next time only if it was told to")
	var poor: City = make_town(WhoPlans.PLAYER)
	var debtor: Household = open_unasked(poor)
	TownLedger.set_share(debtor, "food", 0)
	GroundQuarrels.answer(poor, "pay")
	_check(int(poor.founding["owed"][debtor.id]) == EconomyBalance.GROUND_FOOD, "one with nothing owes it")
	TownLedger.set_share(debtor, "food", EconomyBalance.GROUND_FOOD_KEPT + 5)
	GroundQuarrels.advance_day(poor)
	_check(int(poor.founding["owed"][debtor.id]) == EconomyBalance.GROUND_FOOD - 5 and TownLedger.get_share(debtor, "food") == EconomyBalance.GROUND_FOOD_KEPT, "and pays as it can")
	var late: City = make_town(WhoPlans.PLAYER)
	late.construction.day = 1
	var early: Household = open_unasked(late)
	_check(GroundQuarrels.get_open(late).is_empty(), "nothing comes in the first week")
	late.construction.day = 12
	late.construction.projects.erase(late.construction.get_home_project_for(early.id))
	GroundQuarrels.advance_day(late)
	_check(GroundQuarrels.get_open(late).is_empty(), "and what already stands is let stand unasked")
	var built: City = make_town(WhoPlans.PLAYER)
	var settled: Household = open_unasked(built)
	built.construction.projects.erase(built.construction.get_home_project_for(settled.id))
	_check(not GroundQuarrels.get_answers(built).has("down"), "what already stands can't be taken down")

func open_poorer(city: City) -> Array[Household]:
	FoundingStakes.feel(city, city.households[1], {"tile": Vector2i(24, 16), "loss": 0.0, "why": ""}, true)
	FoundingStakes.feel(city, city.households[0], {"tile": Vector2i(30, 16), "loss": EconomyBalance.STAKE_POOR + 2.0, "why": "far from its work"}, true)
	GroundQuarrels.advance_day(city)
	return [city.households[0], city.households[1]]

func test_poorer() -> void:
	for how: String in GroundQuarrels.ANSWERS[GroundQuarrels.POORER]:
		var city: City = make_town(WhoPlans.PLAYER)
		var sides: Array[Household] = open_poorer(city)
		var quarrel: Dictionary = GroundQuarrels.get_open(city)
		_check(quarrel.get("kind", "") == GroundQuarrels.POORER and int(quarrel["b"]) == sides[1].id, "poor ground is set beside a neighbour's good ground")
		var before: float = trust(sides[0])
		var tie: int = HouseholdMemory.get_disposition(sides[0], sides[1].id)
		GroundQuarrels.answer(city, how)
		match how:
			"good":
				_check(TownLedger.get_share(sides[0], "food") == 40 + EconomyBalance.GROUND_FOOD and trust(sides[0]) > before, "made good from the store")
			"promise":
				_check((city.founding["promised"] as Array).has(sides[0].id), "a promise is kept in mind")
			"plan":
				_check(trust(sides[0]) < before and HouseholdMemory.get_disposition(sides[0], sides[1].id) < tie, "the plan stands, and it resents both")

# While its walls go up, a family with poor ground can start again where it likes; then the promise isn't offered beside it.
func test_moving() -> void:
	var city: City = make_town(WhoPlans.PLAYER)
	var a: Household = city.households[0]
	FoundingStakes.feel(city, city.households[1], {"tile": Vector2i(24, 16), "loss": 0.0, "why": ""}, true)
	var project: ConstructionProject = FamilyDevelopment.build_home(city, a, "hut", Vector2i(33, 25), true)
	FoundingStakes.feel(city, a, {"tile": project.tile, "loss": EconomyBalance.STAKE_POOR + 2.0, "why": "far from its work"}, true, project)
	GroundQuarrels.advance_day(city)
	var quarrel: Dictionary = GroundQuarrels.get_open(city)
	_check(quarrel.get("size", Vector2i.ZERO) == project.size and int(quarrel.get("project", -1)) == project.id, "the whole of the ground is shown")
	_check(GroundQuarrels.get_answers(city).has("move") and not GroundQuarrels.get_answers(city).has("promise"), "it may start again while it builds")
	var words: int = count_words(GroundQuarrels.get_cards(city)[0])
	_check(words <= 60, "in few words: %d in %s" % [words, GroundQuarrels.get_cards(city)[0]])
	GroundQuarrels.answer(city, "move")
	var next: ConstructionProject = city.construction.get_home_project_for(a.id)
	_check(city.construction.get_project(project.id) == null and next != null and next.tile != Vector2i(33, 25), "and does, where it likes")
	city = make_town(WhoPlans.PLAYER)
	a = open_moving(city, false)
	GroundQuarrels.answer(city, "move")
	_check(city.construction.get_home_project_for(a.id) == null and city.construction.projects.any(func(p: ConstructionProject) -> bool: return p.is_home() and p.requester_household_id == a.id), "a grown child's home starts again as the child's")

# A family whose home, or whose grown child's, is going up on poor ground, and minds it.
func open_moving(city: City, for_itself: bool) -> Household:
	var a: Household = city.households[0]
	FoundingStakes.feel(city, city.households[1], {"tile": Vector2i(24, 16), "loss": 0.0, "why": ""}, true)
	var project: ConstructionProject = FamilyDevelopment.build_home(city, a, "hut", Vector2i(33, 25), for_itself)
	FoundingStakes.feel(city, a, {"tile": project.tile, "loss": EconomyBalance.STAKE_POOR + 2.0, "why": "far from its work"}, true, project)
	GroundQuarrels.advance_day(city)
	return a

func test_promise() -> void:
	var city: City = make_town(WhoPlans.PLAYER)
	var household: Household = city.households[0]
	city.founding["promised"] = [household.id]
	FoundingStakes.put(city, FoundingStakes.HOME, Vector2i(33, 25))
	var before: float = trust(household)
	var project: ConstructionProject = FoundingStakes.seek_home(city, household, "hut", true)
	_check(project != null and project.tile != Vector2i(33, 25) and FoundingStakes.get_ask(city, household.id, true).is_empty(), "promised its choice, it builds where it likes and doesn't ask")
	_check((city.founding["promised"] as Array).is_empty() and trust(household) > before, "once, and thinks the better of it")

func test_spot() -> void:
	for how: String in ["first", "need"]:
		var city: City = make_town(WhoPlans.FAMILIES)
		var sides: Array[Household] = open_spot(city)
		var winner: Household = sides[0 if how == "first" else 1]
		var loser: Household = sides[1 if how == "first" else 0]
		var before: float = trust(loser)
		_check(GroundQuarrels.is_waiting(city, winner) and GroundQuarrels.is_waiting(city, loser) and FamilyDevelopment.claim_plot(city, winner) == null, "both wait for a word")
		GroundQuarrels.answer(city, how)
		_check(has_home_at(city, winner, Vector2i(22, 16)) and trust(loser) < before, "%s: one builds there and the other minds" % how)
		_check(city.construction.get_home_project_for(loser.id) != null and not has_home_at(city, loser, Vector2i(22, 16)), "and builds elsewhere at once")
		_check(WhoPlans.get_way(city) > -EconomyBalance.PLAN_WAY_FROM - 2.0 * EconomyBalance.PLAN_WAY_SITE, "the player's word leans the town toward a plan")

func test_spot_left_to_them() -> void:
	for friends: bool in [true, false]:
		var city: City = make_town(WhoPlans.FAMILIES)
		var sides: Array[Household] = open_spot(city)
		for i in range(2):
			HouseholdMemory.touch_tie(city, sides[i], sides[1 - i], 3 if friends else -3, "before")
			sides[i].personality[HouseholdCharacter.ASSERTIVENESS] = -2 if friends else 2
			sides[i].personality[HouseholdCharacter.EMPATHY] = 2 if friends else -2
		var said: Dictionary = GroundQuarrels.get_cards(city)[0]
		var price: String = said["buttons"][2]["detail"]
		_check(price.contains("in peace") if friends else price.contains("fall out"), "the card says how it will likely end: %s" % price)
		GroundQuarrels.answer(city, "leave")
		_check((city.founding.get("bad_ground", []) as Array).is_empty() == friends, "friends share it out, others fall out")
		_check(has_home_at(city, sides[0], Vector2i(22, 16)) or has_home_at(city, sides[1], Vector2i(22, 16)), "and one builds there")

# Two families that would choose the same ground, met in play and not put there by the test.
func test_spot_comes_of_itself() -> void:
	_check(meet_spots(-2) > 0, "two families come to want one spot of themselves")
	_check(meet_spots(3) == 0, "friends settle it between them, and no one is asked")

func meet_spots(tie: int) -> int:
	var met: int = 0
	for seed_offset in range(4):
		var city: City = StakesTest.make_town(WhoPlans.FAMILIES)
		city.founding_seed += seed_offset
		for i in range(city.households.size()):
			city.households[i].total_population = 2 + i
			for other: Household in city.households:
				if other != city.households[i]:
					HouseholdMemory.touch_tie(city, city.households[i], other, tie, "the road here")
		for day in range(40):
			city.tick()
			if GroundQuarrels.get_open(city).get("kind", "") == GroundQuarrels.SPOT:
				met += 1
				var quarrel: Dictionary = GroundQuarrels.get_open(city)
				_check(city.get_household_by_id(int(quarrel["b"])).total_population > city.get_household_by_id(int(quarrel["a"])).total_population, "the one that needs it more came second")
				break
	print("Spots met in 4 towns: %d" % met)
	return met

func open_giver(city: City) -> Dictionary:
	var household: Household = city.households[0]
	StakesTest.give_view(household, -1)
	var home: Building = Building.new(-1, Building.BUILDING_HOUSE, Vector2i(20, 14), city.construction.get_size(Building.BUILDING_HOUSE))
	city.add_building(home, household)
	household.residence_building_id = city.buildings.size() - 1
	household.housing_status = Household.RESIDENCE_HOUSED
	var record: Dictionary = TownCommissions.commission(city, Building.BUILDING_WELL, TownCommissions.ANYWHERE)
	_check(not record.is_empty(), "a well can be asked for")
	_check(GroundQuarrels.contest_work(city, record, Vector2i(21, 14)), "a well at a family's door waits for a word")
	return record

func test_giver() -> void:
	for how: String in GroundQuarrels.ANSWERS[GroundQuarrels.GIVER]:
		var city: City = make_town(WhoPlans.FAMILIES)
		var record: Dictionary = open_giver(city)
		var household: Household = city.households[0]
		var before: float = trust(household)
		GroundQuarrels.answer(city, how)
		match how:
			"take":
				_check(record["spot"] == Vector2i(21, 14) and trust(household) < before and not GroundQuarrels.contest_work(city, record, Vector2i(21, 14)), "taken, it goes there, and the family minds")
				TownCommissions.site(city, record, city.construction.day)
				_check(record["state"] == TownCommissions.BUILDING and record["site"] == Vector2i(21, 14), "and is begun: %s" % record["obstacle"])
			"ask":
				TownCommissions.site(city, record, city.construction.day)
				_check(record["state"] == TownCommissions.WAITING, "a giver takes time to find")
				city.construction.day += EconomyBalance.GROUND_GIVER_DAYS
				TownCommissions.site(city, record, city.construction.day)
				_check(record["state"] == TownCommissions.BUILDING and not (record["avoid"] as Rect2i).has_point(record["site"]), "and the work goes elsewhere: %s" % record["obstacle"])
			"without":
				_check(record["state"] == TownCommissions.WITHDRAWN, "done without, the work is given up")

func test_silence_and_rest() -> void:
	var city: City = make_town(WhoPlans.PLAYER)
	open_unasked(city)
	city.construction.day += EconomyBalance.GROUND_QUARREL_DAYS
	GroundQuarrels.advance_day(city)
	_check(GroundQuarrels.get_open(city).is_empty() and city.founding["settled"][0]["how"] == GroundQuarrels.SILENCE[GroundQuarrels.UNASKED], "silence is an answer")
	_check(not GroundQuarrels.can_open(city), "then there is peace for a while")
	city.construction.day += EconomyBalance.GROUND_QUARREL_REST
	_check(GroundQuarrels.can_open(city), "and a second may come")
	open_poorer(city)
	GroundQuarrels.answer(city, "good")
	city.construction.day += EconomyBalance.GROUND_QUARREL_REST
	_check(not GroundQuarrels.can_open(city), "but no third in the same year")
	var gone: City = make_town(WhoPlans.FAMILIES)
	open_spot(gone)
	WhoPlans.hand_over(gone)
	GroundQuarrels.advance_day(gone)
	_check(GroundQuarrels.get_open(gone).is_empty() and gone.construction.validate("hut", Vector2i(22, 16))["is_valid"] == true, "a quarrel of the old way ends when the planning changes hands, and its ground is free")

func count_words(card: Dictionary) -> int:
	var words: String = "%s %s" % [card["title"], card["lines"][0]]
	for button: Dictionary in card["buttons"]:
		words += " %s %s" % [button["text"], button["detail"]]
	return words.split(" ", false).size()

func test_cards() -> void:
	var opened: Array = []
	var planned: City = make_town(WhoPlans.PLAYER)
	open_unasked(planned)
	opened.append(planned)
	planned = make_town(WhoPlans.PLAYER)
	open_poorer(planned)
	opened.append(planned)
	var own: City = make_town(WhoPlans.FAMILIES)
	open_spot(own)
	opened.append(own)
	own = make_town(WhoPlans.FAMILIES)
	open_giver(own)
	opened.append(own)
	for city: City in opened:
		var card: Dictionary = GroundQuarrels.get_cards(city)[0]
		print("%d words: %s | %s | %s" % [count_words(card), card["title"], " ".join(card["lines"]), " / ".join(card["buttons"].map(func(b: Dictionary) -> String: return "%s: %s" % [b["text"], b["detail"]]))])
		_check(count_words(card) <= SidebarDecisions.OPEN_WORDS, "a quarrel can be read at a glance: %s" % card["title"])
		_check((card["buttons"] as Array).size() >= 2 and (card["buttons"] as Array).all(func(b: Dictionary) -> bool: return b["detail"] != ""), "and every answer has its price")
		_check(SidebarOverviewPage.get_attention(city).any(func(each: Dictionary) -> bool: return each["title"] == card["title"]), "and stands under Needs attention")

func test_world_views_differ() -> void:
	for kind: String in GroundQuarrels.ANSWERS:
		var chosen: Dictionary = {}
		for view: String in TownRule.VIEWS:
			var city: City = make_town(WhoPlans.PLAYER if GroundQuarrels.PLANNED_KINDS.has(kind) else WhoPlans.FAMILIES)
			match kind:
				GroundQuarrels.UNASKED:
					open_unasked(city)
				GroundQuarrels.POORER:
					open_poorer(city)
				GroundQuarrels.SPOT:
					open_spot(city)
				GroundQuarrels.GIVER:
					open_giver(city)
			var beliefs: Dictionary = {}
			for question: String in TownRule.VIEWS[view]:
				for value: String in TownRule.BELIEFS[question][TownRule.VIEWS[view][question]]:
					beliefs[value] = float(beliefs.get(value, 0.0)) + float(TownRule.BELIEFS[question][TownRule.VIEWS[view][question]][value])
			var how: String = GroundQuarrels.choose(city, beliefs)
			chosen[how] = int(chosen.get(how, 0)) + 1
		print("%s: %s" % [kind, chosen])
		_check(chosen.size() > 1, "people of different views settle %s differently" % kind)

func test_generations() -> void:
	var city: City = make_town(WhoPlans.PLAYER)
	var sides: Array[Household] = open_poorer(city)
	GroundQuarrels.answer(city, "plan")
	var lines: Array = [city.get_lineage_origin_id(sides[0]), city.get_lineage_origin_id(sides[1])]
	_check(GreatQuarrels.weigh(city, lines[1], lines[0])["causes"].any(func(cause: Dictionary) -> bool: return cause["over"] == "who got the good ground"), "a quarrel badly settled is a cause between their lines")

# Either family may leave while the player thinks it over: no card, no answer, and nothing of theirs for whoever gets their number.
func test_one_leaves() -> void:
	for gone: int in [0, 1]:
		for kind: String in [GroundQuarrels.POORER, GroundQuarrels.SPOT]:
			var city: City = make_town(WhoPlans.PLAYER if kind == GroundQuarrels.POORER else WhoPlans.FAMILIES)
			var pair: Array[Household] = open_poorer(city) if kind == GroundQuarrels.POORER else open_spot(city)
			_check(GroundQuarrels.get_open(city).get("kind", "") == kind and not GroundQuarrels.get_cards(city).is_empty(), "%s is asked" % kind)
			city.founding["promised"] = [pair[gone].id]
			city.founding["grounds"] = [{"household": pair[gone].id, "tile": Vector2i(20, 14), "loss": 9.0, "why": "", "day": city.construction.day, "home": true}]
			city.households.erase(pair[gone])
			_check(GroundQuarrels.get_cards(city).is_empty(), "%s: with one gone, nothing is asked" % kind)
			GroundQuarrels.answer(city, GroundQuarrels.SILENCE[kind])
			_check(GroundQuarrels.get_open(city).is_empty() and city.founding.get("settled", []).is_empty(), "%s: and it falls away unsettled" % kind)
			GroundQuarrels.advance_day(city)
			_check(city.founding["promised"].is_empty() and city.founding["grounds"].is_empty(), "%s: what was theirs isn't handed on" % kind)

func test_saved() -> void:
	var city: City = make_town(WhoPlans.FAMILIES)
	open_spot(city)
	var back: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(back.founding == city.founding, "an open quarrel comes back")
	for each: City in [city, back]:
		GroundQuarrels.answer(each, "leave")
		for i in range(20):
			each.tick()
	_check(GameState.capture_city(back) == GameState.capture_city(city), "and is settled the same")
	city = make_town(WhoPlans.PLAYER)
	open_moving(city, true)
	back = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	for each: City in [city, back]:
		_check(GroundQuarrels.get_answers(each).has("move"), "poor ground comes back with its answers")
		GroundQuarrels.answer(each, "move")
		for i in range(20):
			each.tick()
	_check(GameState.capture_city(back) == GameState.capture_city(city), "and the home starts again the same")
