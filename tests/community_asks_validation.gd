extends SceneTree

# The community's asks and the gathering's view of the town (docs/PLAYER_AUTHORITY_INVESTIGATION.md,
# owner 2026-11-08): sized asks that end once enough families answer; under the gathering's view,
# town-level needs reach families only as asks the gathering raises at its monthly meeting or the
# player posts, sizes and withdraws; relief work paid from the commons; storehouses keeping food; a
# held wisdom's framing growing with the years. And the interface shows them.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const OccupationsTest = preload("res://tests/autonomous_occupations_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_sized_ask()
	test_gathering_view()
	test_player_and_gathering()
	test_relief_work()
	test_storehouse_keeps_food()
	test_wisdom_compounds()
	test_interface()
	test_saves()
	if failure_count > 0:
		push_error("Community asks validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Community asks validation passed.")
	quit()

# A town where families lead, every family at work on a farm, plenty of food and wood, few tools.
func town(tools: int = 3) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.set_meta("economy_no_proficiency_effects", true)
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = tools
	var x: int = 14
	for household: Household in city.households:
		give(city, household, "farm", Vector2i(x, 4))
		x += 4
	for building: Building in city.buildings:
		building.upkeep_grace_days = 0
	return city

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	household.work_since = city.construction.day
	return building

func free_family(city: City) -> Household:
	var household: Household = city.households[0]
	for building: Building in city.buildings:
		if building.assigned_household_id == household.id:
			building.unassign_worker(false)
	return household

func has_reason(terms: Array, text: String) -> bool:
	return terms.any(func(t: Dictionary) -> bool: return str(t["reason"]).contains(text))

func test_sized_ask() -> void:
	var city: City = town(200)
	var producers: int = FamilyInitiative.count_producers(city, "tools")
	_check(FocusedAppeal.make(city, "tools", 2) and FocusedAppeal.get_remaining(city, "tools") == 2, "an ask for two families waits for two")
	_check(not FocusedAppeal.make(city, "tools"), "one ask for a good at a time")
	_check(FocusedAppeal.ask_more(city, "tools") and FocusedAppeal.get_remaining(city, "tools") == 3, "the player can ask for one more")
	var first: Household = city.households[0]
	for building: Building in city.buildings:
		if building.assigned_household_id == first.id:
			building.unassign_worker(false)
	give(city, first, "tool_mender", Vector2i(40, 20))
	FocusedAppeal.advance_day(city)
	_check(FocusedAppeal.is_active(city, "tools") and FocusedAppeal.get_remaining(city, "tools") == 2, "one answer leaves the ask standing for the rest")
	_check(FocusedAppeal.get_answered(city, "tools").has(first), "it records who answered")
	city.influence.appeals["tools"]["wanted"] = FamilyInitiative.count_producers(city, "tools") - producers
	FocusedAppeal.advance_day(city)
	_check(not FocusedAppeal.is_active(city, "tools") and city.influence.appeals_answered == 1, "it ends once enough have answered, and stops pulling")
	FocusedAppeal.make(city, "food")
	FocusedAppeal.withdraw(city, "food")
	_check(not FocusedAppeal.is_active(city, "food"), "the player can take an ask back")

func test_gathering_view() -> void:
	var direct: City = town(3)
	var family: Household = free_family(direct)
	var terms: Array = FamilyInitiative.get_work_desire(direct, family, "toolmaker")["terms"]
	_check(has_reason(terms, "tools are running out") or has_reason(terms, "will run out of tools"), "under the direct view a family reads the town's tools itself")
	FocusedAppeal.gather(direct)
	_check(direct.influence.appeals.is_empty() and direct.influence.gathering_day < 0, "under the direct view the gathering raises nothing")

	var city: City = town(3)
	city.influence.town_view = TownInfluence.VIEW_GATHERING
	family = free_family(city)
	terms = FamilyInitiative.get_work_desire(city, family, "toolmaker")["terms"]
	_check(not has_reason(terms, "tools are running out") and not has_reason(terms, "will run out of tools"), "under the gathering's view it does not, before the gathering meets: %s" % str(terms))
	FocusedAppeal.gather(city)
	var ask: Dictionary = city.influence.appeals.get("tools", {})
	_check(not ask.is_empty() and str(ask["by"]) == FocusedAppeal.BY_GATHERING, "the gathering raises an ask for tools at its meeting")
	_check(float(ask.get("weight", 0.0)) == FocusedAppeal.URGENT_WEIGHT, "running out within the season, it is urgent: %s" % str(ask))
	terms = FamilyInitiative.get_work_desire(city, family, "toolmaker")["terms"]
	_check(has_reason(terms, "asks someone to take up toolmaking"), "families weigh the gathering's ask")
	_check(not has_reason(FamilyInitiative.get_work_desire(city, family, "farm")["terms"], "toolmaking"), "it pulls only on its own work")
	_check(OccupationReview.get_danger(city, "food") >= OccupationReview.SHORTAGE_TRIGGER, "an urgent ask is the danger that prompts a review elsewhere")
	var meeting: int = city.influence.gathering_day
	city.construction.day += 5
	FocusedAppeal.gather(city)
	_check(city.influence.gathering_day == meeting, "the gathering meets once a month")
	city.influence.gathering_food_danger = 0.0
	_check(float(FamilyInitiative.get_hardship(city, family)["level"]) == 0.0, "with the store full, the gathering sees no hunger")
	city.influence.gathering_food_danger = 0.8
	var hardship: Dictionary = FamilyInitiative.get_hardship(city, family)
	_check(float(hardship["level"]) >= 0.5, "the town's hunger is what the gathering last judged, not the full store: %s" % str(hardship))

func test_player_and_gathering() -> void:
	var city: City = town(3)
	city.influence.town_view = TownInfluence.VIEW_GATHERING
	FocusedAppeal.make(city, "tools", 2)
	FocusedAppeal.gather(city)
	_check(str(city.influence.appeals["tools"]["by"]) == FocusedAppeal.BY_PLAYER and int(city.influence.appeals["tools"]["wanted"]) == 2, "the gathering never overrides the player's ask")
	FocusedAppeal.withdraw(city, "tools")
	city.construction.day += FocusedAppeal.GATHERING_INTERVAL_DAYS
	FocusedAppeal.gather(city)
	_check(not city.influence.appeals.has("tools"), "an ask the player set aside the gathering leaves")
	city.construction.day += FocusedAppeal.SET_ASIDE_DAYS
	FocusedAppeal.gather(city)
	_check(city.influence.appeals.has("tools"), "and raises again once the set-aside is past")
	city.resources["tools"] = 500
	var mender: Household = free_family(city)
	give(city, mender, "tool_mender", Vector2i(40, 20))
	city.construction.day += FocusedAppeal.GATHERING_INTERVAL_DAYS
	FocusedAppeal.advance_day(city)
	_check(not city.influence.appeals.has("tools"), "the gathering's ask lapses once the town no longer needs it")

func test_relief_work() -> void:
	var city: City = town(200)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "private")
	var household: Household = city.households[1]
	household.short_days_this_month = 3
	var project: ConstructionProject = null
	for y in range(0, 40):
		for x in range(0, 60):
			if project == null and city.construction.validate("storehouse", Vector2i(x, y))["is_valid"] == true:
				project = city.construction.request_building("storehouse", Vector2i(x, y))
	_check(project != null, "a storehouse can be planned")
	if project == null:
		return
	_check(not TownCommons.offers_relief(city, project), "no relief unless the player sets it")
	TownCommons.set_relief(city, true)
	_check(TownCommons.offers_relief(city, project), "with relief on, a communal site offers it")
	_check(has_reason(SocialDecisions.get_help_desire(city, household, project, null)["terms"], "the commons pays food"), "a family in need weighs the pay")
	var fed: Household = city.households[2]
	fed.short_days_this_month = 0
	_check(not has_reason(SocialDecisions.get_help_desire(city, fed, project, null)["terms"], "the commons pays food"), "a family not in need is offered none")
	var before: int = TownLedger.get_share(household, "food")
	TownCommons.pay_relief(city, household, project)
	_check(TownLedger.get_share(household, "food") == before + EconomyBalance.RELIEF_FOOD_PER_DAY and city.commons_relief_days == 1, "a day's relief becomes the family's own food")

func test_storehouse_keeps_food() -> void:
	var city: City = town(200)
	city.food_mix = {"vegetables": 1000.0}
	city.resources["food"] = 1000
	_check(TownFood.get_kept_factor(city) == 1.0, "without a storehouse food spoils at the open rate")
	var open_loss: float = TownFood.get_expected_loss(city, 90)
	city.add_building(Building.new(-1, "storehouse", Vector2i(30, 20), city.construction.get_size("storehouse")))
	var kept: float = TownFood.get_kept_factor(city)
	_check(kept < 1.0 and kept >= EconomyBalance.STOREHOUSE_SPOIL_FACTOR, "a storehouse keeps part of the store: %.2f" % kept)
	_check(TownFood.get_expected_loss(city, 90) < open_loss, "and families foresee less spoiling")

func test_wisdom_compounds() -> void:
	var city: City = town(200)
	city.social.set_enabled(true)
	GuidingWisdom.choose(city, GuidingWisdom.ENDURE)
	var value: String = str(GuidingWisdom.QUALITIES[GuidingWisdom.ENDURE][0])
	_check(GuidingWisdom.get_lesson_support(city, value, 1) == GuidingWisdom.WISDOM_LESSON_SUPPORT, "a new wisdom frames as before")
	city.construction.day += Calendar.DAYS_PER_YEAR * 2
	_check(GuidingWisdom.get_lesson_support(city, value, 1) == GuidingWisdom.WISDOM_LESSON_SUPPORT + 2.0 * GuidingWisdom.WISDOM_SUPPORT_PER_YEAR, "two years held, it frames more readily")
	city.construction.day += Calendar.DAYS_PER_YEAR * 20
	_check(GuidingWisdom.get_lesson_support(city, value, 1) == GuidingWisdom.WISDOM_LESSON_SUPPORT_MAX, "up to its limit")
	_check(GuidingWisdom.get_lesson_support(city, "hopeful", 1) == 0.0, "a value no held wisdom frames gets nothing")

func test_interface() -> void:
	var city: City = town(3)
	city.influence.town_view = TownInfluence.VIEW_GATHERING
	FocusedAppeal.gather(city)
	var blocks: Array = SidebarCommunityPage.get_asks(city)
	var titles: Array = blocks.filter(func(b: Dictionary) -> bool: return b.get("kind", "") == "card").map(func(b: Dictionary) -> String: return str(b["title"]))
	_check(titles.has("Tools") and titles.has("Ask for work"), "the Community page shows the standing ask and the work to ask for: %s" % str(titles))
	var tool_card: Array = blocks.filter(func(b: Dictionary) -> bool: return str(b.get("title", "")) == "Tools")
	if not tool_card.is_empty():
		var actions: Array = (tool_card[0]["buttons"] as Array).map(func(b: Dictionary) -> String: return str(b["action"]["action"]))
		_check(actions.has("ask_more") and actions.has("withdraw_ask"), "with buttons to ask for more and withdraw: %s" % str(actions))
		_check(str(tool_card[0]["tag"]) == "the gathering's", "it says who raised it")
	var summary: Array = SidebarOverviewPage.get_summary(city)
	var labels: Array = summary.filter(func(b: Dictionary) -> bool: return b.get("kind", "") == "status").map(func(b: Dictionary) -> String: return str(b["label"]))
	_check(labels.has("Food ahead") and labels.has("Wood ahead"), "the overview forecasts food and wood: %s" % str(labels))

# What the asks and the gathering keep comes back with a saved town (domain fields save themselves).
func test_saves() -> void:
	var city: City = town(3)
	city.influence.town_view = TownInfluence.VIEW_GATHERING
	FocusedAppeal.gather(city)
	FocusedAppeal.make(city, "food", 2)
	FocusedAppeal.withdraw(city, "wood")
	city.commons_relief = true
	city.commons_relief_paid = 7
	var saved: Dictionary = GameState.capture_city(city)
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(saved)))
	_check(GameState.capture_city(loaded) == saved, "a town with asks, the gathering's view and relief comes back exactly")
	_check(loaded.influence.town_view == TownInfluence.VIEW_GATHERING and loaded.influence.appeals.has("food") and int(loaded.influence.appeals["food"]["wanted"]) == 2 and loaded.commons_relief, "its view, asks and relief are kept")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
