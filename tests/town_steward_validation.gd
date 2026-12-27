extends SceneTree

# A family that keeps a town for the player (TownSteward): what it holds to is how it rules; a charge against that is
# followed by a loyal family and not by another, and its letter says so; it answers what the player would, so nothing
# waits; it moves who owns what's made a step a council; an heir takes the post up, or the town comes back; dismissing it
# costs trust; it is saved; off, nothing happens.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_its_view", "test_the_charge", "test_it_answers", "test_the_compact", "test_other_towns", "test_it_keeps_its_mind", "test_the_letter", "test_after_it", "test_dismissed", "test_saved", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town steward validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town steward validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.social.set_enabled(true)
	city.role = City.ROLE_PLAYER
	ProductLines.turn_on(city)
	TownCompact.set_preset(city, "shared")
	if on:
		TownSteward.turn_on(city)
	city.resources["food"] = 3000
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.personality = {}
		household.larder = 100.0
	return city

func hold(household: Household, strengths: Dictionary) -> void:
	household.value_strengths = strengths

func test_its_view() -> bool:
	var city: City = town()
	var household: Household = city.households[0]
	_check(TownSteward.get_view(household).is_empty(), "a family that holds to nothing has no view")
	hold(household, {"sharing": 2, "martial": 1, "clannish": 1})
	var view: Dictionary = TownSteward.get_view(household)
	_check(view == {"own": "common", "belong": "ours", "outsiders": "arm"}, "what it holds to is how it would rule: %s" % [view])
	hold(household, {"sharing": 1, "private_holdings": 1})
	_check(not TownSteward.get_view(household).has("own"), "torn both ways, it takes no side")
	for question: String in TownSteward.LEANS:
		for answer: String in TownSteward.LEANS[question]:
			_check((TownRule.QUESTIONS[question] as Dictionary).has(answer) and TownSteward.WOULD[question].has(answer), "%s=%s is an answer a player can give" % [question, answer])
			for value: String in TownSteward.LEANS[question][answer]:
				_check(CultureValues.get_category_of(value) != "", "families can hold to " + value)
	return true

func test_the_charge() -> bool:
	var city: City = town()
	var household: Household = city.households[0]
	hold(household, {"acquisitive": 2, "self_governing": 2})
	household.trust = 0
	_check(TownSteward.get_quarrel(household, TownSteward.FED) == ["good"], "told to keep them fed, a family set on growth objects")
	_check(TownSteward.get_answers(city, household, TownSteward.FED)["good"] == "growth", "one that takes orders from no one goes its own way")
	household.trust = 3
	_check(TownSteward.get_answers(city, household, TownSteward.FED)["good"] == "security", "one that trusts you enough does as you ask")
	_check(TownSteward.get_quarrel(household, TownSteward.FREE).is_empty(), "left free, there is nothing to object to")
	return true

func send(city: City, strengths: Dictionary = {}, charge: String = TownSteward.FREE) -> Household:
	var household: Household = city.households[0]
	hold(household, strengths)
	_check(TownSteward.appoint(city, household, charge), "a family is given the town")
	return household

func test_it_answers() -> bool:
	var city: City = town()
	city.construction.day = 45
	send(city, {"welcoming": 2})
	var id: int = city.households[1].id
	city.petitions = [{"id": 1, "kind": TownPetitions.RELIEF, "household": id, "day": 45, "until": 60, "amount": 5}]
	TownSteward.advance_day(city)
	_check(city.petitions.is_empty(), "a petition is answered the day it comes")
	_check(not (city.steward["tally"] as Dictionary).is_empty(), "and remembered for the letter: %s" % [city.steward["tally"]])
	return true

func test_the_compact() -> bool:
	var city: City = town()
	send(city, {"private_holdings": 2})
	var before: float = float(city.compact[TownCompact.TOOLS])
	TownSteward.move_compact(city, TownSteward.get_answers(city, city.households[0], TownSteward.FREE))
	_check(is_equal_approx(float(city.compact[TownCompact.TOOLS]), before - EconomyBalance.COMPACT_RATE_STEP), "a step toward its view at a council, no more")
	for council: int in 20:
		TownSteward.move_compact(city, TownSteward.get_answers(city, city.households[0], TownSteward.FREE))
	_check(is_equal_approx(float(city.compact[TownCompact.TOOLS]), EconomyBalance.COMPACT_PRESETS["private"]), "and it stops there: %s" % city.compact[TownCompact.TOOLS])
	return true

func test_other_towns() -> bool:
	var city: City = town()
	_check(not TownSteward.get_charges(city).has(TownSteward.SEND), "with one town there is nowhere to send to")
	city.trade.sisters["towns"] = [{"key": "9,9", "name": "Newstead", "days": 2, "people": 20, "lacks": [], "spares": [], "buys": true}]
	_check(TownSteward.get_charges(city).has(TownSteward.SEND), "with two there is")
	var keeper: Household = send(city, {"sharing": 2})
	var how: Callable = func() -> String: return str(SisterTowns.get_deal(city, "9,9")["how"])
	TownSteward.deal_with_sisters(city, TownSteward.get_answers(city, keeper, TownSteward.FREE))
	_check(how.call() == SisterTowns.SHARE and SisterTowns.get_deal(city, "9,9")["what"] == SisterTowns.NEEDS, "a family that holds with sharing shares what is needed")
	hold(keeper, {"coin_minded": 2})
	TownSteward.deal_with_sisters(city, TownSteward.get_answers(city, keeper, TownSteward.FREE))
	_check(how.call() == SisterTowns.SELL, "one that lives by trade sells")
	hold(keeper, {"insular": 2, "self_governing": 3})
	keeper.trust = 0
	TownSteward.set_charge(city, TownSteward.SEND)
	TownSteward.deal_with_sisters(city, TownSteward.get_answers(city, keeper, TownSteward.SEND))
	_check(how.call() == SisterTowns.NONE, "one that keeps apart and takes no orders sends nothing, whatever is asked")
	keeper.trust = 3
	hold(keeper, {"insular": 2})
	TownSteward.deal_with_sisters(city, TownSteward.get_answers(city, keeper, TownSteward.SEND))
	_check(how.call() == SisterTowns.SHARE and SisterTowns.get_deal(city, "9,9")["what"] == SisterTowns.EVERYTHING, "a loyal one sends home what it can")
	return true

# A stretched town keeps one smith fed first and leaves it at that. It used to let the one go and keep the other, and
# the other way round the week after, for as long as food was short.
func test_it_keeps_its_mind() -> bool:
	var city: City = town()
	for index: int in 2:
		city.add_building(Building.new(-1, "toolmaker", Vector2i(4 + index * 5, 4), city.construction.get_size("toolmaker")), city.households[index])
		city.households[index].kept_at_work = true
	var style: Dictionary = {"keep": true}
	_check(TownRule.is_stretched(city, style), "no one grows food here")
	var changes: Array[String] = []
	for _week: int in 6:
		TownRule.keep_at_work(city, style, func(what: String) -> void: changes.append(what))
	_check(changes == (["let_go_from_work"] as Array[String]) and TownRule.count_kept(city, "toolmaker") == 1, "one change in six weeks, and one smith kept: %s" % [changes])
	var cutter: Household = city.households[2]
	city.add_building(Building.new(-1, "woodcutter", Vector2i(14, 4), city.construction.get_size("woodcutter")), cutter)
	TownRule.keep_at_work(city, style, func(_what: String) -> void: pass)
	_check(not cutter.kept_at_work, "a town's only woodcutter is left to itself while it eats")
	cutter.short_days_this_month = 1
	TownRule.keep_at_work(city, style, func(_what: String) -> void: pass)
	_check(cutter.kept_at_work, "and is fed first once it goes hungry")
	return true

func test_the_letter() -> bool:
	var city: City = town()
	var keeper: Household = send(city, {"acquisitive": 2, "self_governing": 2}, TownSteward.FED)
	city.steward["tally"] = {"petition_relief_give": 2, "commission_well": 1, "ask_food": 1}
	TownSteward.write_letter(city, keeper, TownSteward.get_answers(city, keeper, TownSteward.FED))
	var letter: Dictionary = (city.steward["letters"] as Array).back()
	var text: String = " ".join(letter["lines"])
	_check(text.contains("fed families that asked, 2 times") and text.contains("well"), "it tells what was decided: " + text)
	_check(text.contains("You asked otherwise"), "and where it went against you")
	_check((city.steward["tally"] as Dictionary).is_empty(), "the next letter starts afresh")
	print(text)
	for more: int in 20:
		TownSteward.write_letter(city, keeper, {})
	_check((city.steward["letters"] as Array).size() == EconomyBalance.STEWARD_LETTERS, "only the latest are kept")
	return true

func test_after_it() -> bool:
	var city: City = town()
	var keeper: Household = send(city, {}, TownSteward.GROW)
	var child: Household = city.households[1]
	child.parent_household_id = keeper.id
	child.working_adults = 2
	city.households.erase(keeper)
	TownSteward.advance_day(city)
	_check(TownSteward.get_keeper(city) == child and city.steward["charge"] == TownSteward.GROW, "a child of its house takes the post up, with the same charge")
	city.households.erase(child)
	TownSteward.advance_day(city)
	_check(not TownSteward.is_kept(city) and str(city.steward["news"]) != "", "with no one left the town looks to the player: " + str(city.steward["news"]))
	return true

func test_dismissed() -> bool:
	var city: City = town()
	var keeper: Household = send(city)
	keeper.trust = 0
	TownSteward.dismiss(city)
	_check(not TownSteward.is_kept(city), "the player keeps the town again")
	_check(TownSteward.get_blocks(city).size() > 1, "and may send another")
	return true

func test_saved() -> bool:
	var city: City = town()
	send(city, {"sharing": 1}, TownSteward.HOLD)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(again.steward == city.steward and TownSteward.is_on(again), "who keeps the town, and how, is saved")
	return true

func test_off() -> bool:
	var city: City = town(false)
	_check(not TownSteward.appoint(city, city.households[0]) and city.steward.is_empty() and TownSteward.get_blocks(city).is_empty(), "off, no one can be sent")
	return true
