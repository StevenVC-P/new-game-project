extends SceneTree

# The card fixes (docs/DECISION_CARDS.md, 1 to 4): silence costs what "no" costs, once a season and never where nobody minds;
# every answer says its price; what asks for nothing stands apart; and a card is short before it is answered.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

var _failures: int = 0

func _initialize() -> void:
	test_silence_costs_what_no_costs()
	test_silence_costs_a_family_once_a_season()
	test_a_newcomer_left_waiting_goes()
	test_no_cost_where_nobody_minds()
	test_the_card_says_so_and_says_it_louder()
	test_every_answer_says_its_price()
	test_questions_and_news_part_ways()
	test_plain_asks_are_one_card()
	test_cards_are_short()
	print("decision_cards_validation: %s" % ("ok" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAILED: " + what)

func make_town(silence: bool = true) -> City:
	var city: City = City.new("Cards", Vector2.ZERO, City.ROLE_PLAYER, 6, 77)
	city.influence.enabled = true
	city.social.set_enabled(true)
	if silence:
		city.set_meta(TownPetitions.SILENCE, true)
	return city

func trust(household: Household) -> float:
	return household.trust + household.trust_progress

func ask(city: City, kind: String, household: Household, more: Dictionary = {}) -> Dictionary:
	var record: Dictionary = {"kind": kind, "household": household.id}.merged(more)
	TownPetitions.open(city, record, city.construction.day)
	return record

func pass_days(city: City, days: int) -> void:
	for i: int in days:
		city.construction.day += 1
		TownPetitions.expire(city, city.construction.day)

func test_silence_costs_what_no_costs() -> void:
	for case: Array in [[TownPetitions.RELIEF, TownPetitions.REFUSE, {"amount": 10}], [TownPetitions.WORK, TownPetitions.DECLINE, {"activity": "tools"}], [TownPetitions.LAND, TownPetitions.NOT_NOW, {}]]:
		var said: City = make_town()
		var unsaid: City = make_town()
		var off: City = make_town(false)
		var before: float = trust(said.households[0])
		TownPetitions.answer(said, int(ask(said, case[0], said.households[0], case[2])["id"]), case[1])
		ask(unsaid, case[0], unsaid.households[0], case[2])
		ask(off, case[0], off.households[0], case[2])
		pass_days(unsaid, EconomyBalance.PETITION_EXPIRY_DAYS)
		pass_days(off, EconomyBalance.PETITION_EXPIRY_DAYS)
		_check(trust(said.households[0]) < before and is_equal_approx(trust(said.households[0]), trust(unsaid.households[0])), "%s: silence costs what no costs (%f, %f)" % [case[0], trust(said.households[0]), trust(unsaid.households[0])])
		_check(unsaid.households[0].memories.any(func(m: Dictionary) -> bool: return str(m["text"]).contains("no one answered")), "%s: and the family remembers it was never answered" % case[0])
		_check(is_equal_approx(trust(off.households[0]), before), "%s: with the switch off it costs nothing" % case[0])

func test_silence_costs_a_family_once_a_season() -> void:
	var city: City = make_town()
	var family: Household = city.households[0]
	ask(city, TownPetitions.WORK, family, {"activity": "tools"})
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS)
	var once: float = trust(family)
	var again: Dictionary = ask(city, TownPetitions.LAND, family)
	_check(not TownPetitions.silence_costs(city, again), "the second within a season says it costs nothing")
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(is_equal_approx(trust(family), once), "and it does cost nothing")
	pass_days(city, EconomyBalance.SILENCE_REST_DAYS)
	ask(city, TownPetitions.LAND, family)
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(trust(family) < once, "a season on, it costs again")

func test_a_newcomer_left_waiting_goes() -> void:
	var city: City = make_town()
	var guest: Household = city.households[5]
	ask(city, TownPetitions.NEWCOMER, guest, {"arrived": 0})
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(not city.households.has(guest) and int(city.resources.get("turned_away_households", 0)) == 1, "a newcomer nobody answers goes, as if turned away")

func test_no_cost_where_nobody_minds() -> void:
	var city: City = make_town()
	var settler: Dictionary = {"kind": TownPetitions.SETTLER, "household": TownPetitions.NO_HOUSEHOLD}
	TownPetitions.open(city, settler, 0)
	_check(not TownPetitions.silence_costs(city, settler), "a settler who never came has nobody to mind")
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(city.petitions.is_empty(), "and it is let go")

func get_card(city: City) -> Dictionary:
	return TownPetitions.get_cards(city).filter(func(card: Dictionary) -> bool: return card.has("household"))[0]

func test_the_card_says_so_and_says_it_louder() -> void:
	var city: City = make_town()
	ask(city, TownPetitions.RELIEF, city.households[0], {"amount": 10})
	var card: Dictionary = get_card(city)
	_check(str(card["lines"][-1]).contains("counts as a no") and str(card.get("tag", "")).contains("days left"), "from the first day, the days on the card and the rest behind it: %s" % card)
	pass_days(city, EconomyBalance.PETITION_EXPIRY_DAYS - EconomyBalance.SILENCE_LOUD_DAYS)
	card = get_card(city)
	_check(str(card["muted"][0]).contains("counts as a no") and str(card.get("tag", "")).contains("5 days left"), "and outright in the last days: %s" % card)
	_check(SidebarDecisions.shape(card)["muted"] == card["muted"], "where it is not folded away")

func test_every_answer_says_its_price() -> void:
	var city: City = make_town()
	var records: Array = [
		ask(city, TownPetitions.RELIEF, city.households[0], {"amount": 10}), ask(city, TownPetitions.LAND, city.households[1]),
		ask(city, TownPetitions.WORK, city.households[2], {"activity": "tools"}), ask(city, TownPetitions.NEWCOMER, city.households[3], {"arrived": 0}),
		ask(city, TownPetitions.CALLING, city.households[4], {"building": "carver"}), ask(city, TownPetitions.COMMONS, city.households[5], {"work": Building.BUILDING_STOREHOUSE, "why": "Food lies in the open."})]
	for card: Dictionary in TownPetitions.get_cards(city):
		for button: Dictionary in card["buttons"]:
			if SidebarDecisions.is_question({"buttons": [button]}):
				_check(str(button.get("detail", "")) != "", "\"%s\" on \"%s\" says its price" % [button["text"], card["title"]])
	_check(TownPetitions.get_price(city, records[0], TownPetitions.REFUSE).contains("2 times"), "a refusal in want says it costs twice: %s" % TownPetitions.get_price(city, records[0], TownPetitions.REFUSE))

func test_questions_and_news_part_ways() -> void:
	var ask_card: Dictionary = {"kind": "card", "priority": 60, "tone": SP.TONE_INFO, "title": "A question", "lines": [], "buttons": [{"text": "Yes", "action": {"action": "petition"}}]}
	var word: Dictionary = {"kind": "card", "priority": 96, "tone": SP.TONE_CAUTION, "title": "Word", "lines": ["It rained."], "buttons": []}
	var look: Dictionary = word.merged({"title": "Look", "buttons": [{"text": "See trade", "action": {"action": "show_tab"}}]}, true)
	var danger: Dictionary = look.merged({"title": "Danger", "tone": SP.TONE_ALERT}, true)
	var cards: Array[Dictionary] = [ask_card, word, look, danger]
	var titles: Callable = func(blocks: Array) -> Array: return blocks.map(func(b: Dictionary) -> String: return str(b.get("title", b.get("text", ""))))
	_check(titles.call(SidebarDecisions.get_blocks(cards)) == ["A question", "Danger"], "what can be answered, and a danger to act on: %s" % str(titles.call(SidebarDecisions.get_blocks(cards))))
	_check(titles.call(SidebarDecisions.get_news(cards)) == ["What happened", "Word", "Look"], "the rest is told apart: %s" % str(titles.call(SidebarDecisions.get_news(cards))))
	_check(SidebarDecisions.get_news([ask_card] as Array[Dictionary]).is_empty(), "and nothing is said when nothing happened")

func test_plain_asks_are_one_card() -> void:
	var ask_for: Callable = func(title: String, good: String, priority: int) -> Dictionary: return {"kind": "card", "priority": priority, "tone": SP.TONE_CAUTION, "title": title, "lines": ["Few make it.", "More of why."], "buttons": [{"text": "Ask families for " + good, "detail": "Costs nothing.", "action": {"action": "make_appeal", "good": good}}]}
	var choice: Dictionary = {"kind": "card", "priority": 70, "tone": SP.TONE_INFO, "title": "A real choice", "lines": [], "buttons": [{"text": "Yes", "action": {"action": "petition"}}]}
	var hunger: Dictionary = ask_for.call("Hunger", "food", 100)
	var cards: Array[Dictionary] = [hunger, ask_for.call("Tools are low", "tools", 75), choice, ask_for.call("No clothing", "clothing", 55), ask_for.call("Tools again", "tools", 52)]
	var joined: Array[Dictionary] = SidebarDecisions.join_asks(cards)
	_check(joined.map(func(card: Dictionary) -> String: return card["title"]) == ["Hunger", SidebarDecisions.ASKS_TITLE, "A real choice"], "three asks are one card where the first stood, and hunger stands alone: %s" % [joined])
	_check((joined[1]["buttons"] as Array).size() == 2, "each good is asked for once")
	_check(SidebarDecisions.count_words(SidebarDecisions.shape(joined[1])) <= SidebarDecisions.OPEN_WORDS, "and it can be read at a glance")
	var one: Array[Dictionary] = [hunger, choice, ask_for.call("Tools are low", "tools", 75)]
	_check(SidebarDecisions.join_asks(one) == one, "a single ask is left as it is")

func test_cards_are_short() -> void:
	var long: Dictionary = {"title": "A long matter", "lines": ["One two three four five six seven eight nine ten. " + "More words here. ".repeat(40), "Yes: it costs ten wood."], "buttons": [{"text": "Yes", "action": {"action": "petition"}}]}
	var shaped: Dictionary = SidebarDecisions.shape(long)
	_check(SidebarDecisions.count_words(shaped) <= SidebarDecisions.OPEN_WORDS, "at most %d words: %d" % [SidebarDecisions.OPEN_WORDS, SidebarDecisions.count_words(shaped)])
	_check(str(shaped["buttons"][0]["detail"]).contains("ten wood"), "a price is never behind more")
	_check(str(shaped["lines"][0]).begins_with("One two") and not (shaped["more"]["lines"] as Array).is_empty(), "its first sentence stands, the rest is kept")
	_check(shaped["lines"] == ["One two three four five six seven eight nine ten."], "and only its first: %s" % [shaped["lines"]])
	_check(SidebarDecisions.split_sentence("\"We are cold. Help us.\"") == ["\"We are cold.\"", "\"Help us.\""], "what is spoken stays in its quotes")
