extends SceneTree

# Families hungry beside a store the player keeps shut (KeptFoodCard): the card says it is the player's rule, offers to
# open it, opening it feeds them that day, and it stays away when the store is bare, open, or no one is hungry.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TITLE: String = "Hungry beside a full store"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_it_says_so", "test_opening_feeds", "test_the_release", "test_when_it_stays_away"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Kept food validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Kept food validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A town whose families have nothing of their own, and whose store holds 40 days of food behind a 60-day rule.
func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	TownCompact.set_preset(city, "shared")
	TownCommons.set_reserve_days(city, 60)
	for household: Household in city.households:
		household.larder = 0.0
		household.short_days_this_month = 0
		for good: String in household.stores_share.keys():
			TownLedger.set_share(household, good, 0)
	city.resources["food"] = 40 * city.get_food_consumption_for_population(city.get_total_population())
	return city

func find_card(city: City, title: String = TITLE) -> Dictionary:
	for card: Dictionary in SidebarOverviewPage.get_attention(city):
		if str(card["title"]) == title:
			return card
	return {}

func count_short(city: City) -> int:
	return city.households.filter(func(family: Household) -> bool: return family.short_today).size()

func test_it_says_so() -> bool:
	var city: City = town()
	city.consume_food()
	_check(count_short(city) == city.households.size(), "behind the rule every family goes short: %d of %d" % [count_short(city), city.households.size()])
	var card: Dictionary = find_card(city)
	_check(not card.is_empty() and find_card(city, "Food has run out").is_empty(), "the card says the store is full and kept shut, not that food has run out")
	if card.is_empty():
		return true
	var text: String = " | ".join(card["lines"])
	print("[KEPT] " + text)
	_check(text.contains("your rules keep back") and text.contains("after %d hungry days" % EconomyBalance.DANGER_SHORT_DAYS) and text.contains("about 40 days"), "it says whose rule it is, when it opens and what it would feed: " + text)
	var offered: Array = []
	for button: Dictionary in card["buttons"]:
		if str(button["action"]["action"]) == "set_commons_reserve":
			offered.append(int(button["action"]["days"]))
	_check(offered == [30, 0], "it offers to keep less, or nothing: %s" % str(offered))
	return true

func test_opening_feeds() -> bool:
	var city: City = town()
	city.consume_food()
	TownCommons.set_reserve_days(city, 0)
	city.consume_food()
	_check(count_short(city) == 0, "opened, the store feeds them that day: %d short" % count_short(city))
	_check(find_card(city).is_empty(), "and the card is gone")
	# Left shut, it opens to those it has kept waiting long enough.
	var shut: City = town()
	for day in range(EconomyBalance.DANGER_SHORT_DAYS + 1):
		shut.consume_food()
	_check(count_short(shut) == 0 and shut.households[0].short_days_this_month == EconomyBalance.DANGER_SHORT_DAYS, "shut, it opens after the days the card names (%d)" % shut.households[0].short_days_this_month)
	return true

func test_the_release() -> bool:
	var city: City = town()
	TownCommons.set_reserve_days(city, 0)
	city.release = 0.0
	city.consume_food()
	var card: Dictionary = find_card(city)
	_check(not card.is_empty() and card["buttons"].size() == 1 and str(card["buttons"][0]["action"]["action"]) == "change_release", "held by the release alone, it offers the release: %s" % str(card.get("buttons", [])))
	return true

func test_when_it_stays_away() -> bool:
	var bare: City = town()
	bare.resources["food"] = 0
	bare.consume_food()
	_check(find_card(bare).is_empty() and not find_card(bare, "Food has run out").is_empty(), "with a bare store the card is the old one")
	var fed: City = town()
	for household: Household in fed.households:
		household.larder = 500.0
	fed.consume_food()
	_check(find_card(fed).is_empty(), "no one hungry, no card")
	return true
