extends SceneTree

# The Winter stores card (WIN1c; docs/sprint/briefs/WIN1_winter_options.md, sections 1-2, and WOOD2's slice 3)
# in the Community page's Shared resources, in both modes: each option's row state (locked, off, on, paused),
# what it does and costs now and whether it is working or misfiring, its switches and the actions they send,
# the unlock notice and the fuel card's pointer, a family's warmth and wood-plan lines, and the Give firewood
# button. Pages are built straight from a test town (no window); the real click path is in
# tests/town_sidebar_validation.gd.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_states_in_both_modes()
	test_working_and_misfiring()
	test_actions()
	test_notice_and_pointer()
	test_family_lines()
	test_wood_reckoning_lines()
	test_page_changes_nothing()
	test_pages_leave_saved_state()
	if failure_count > 0:
		push_error("Winter stores sidebar validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Winter stores sidebar validation passed.")
	quit()

func town(families_lead: bool, compact: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = families_lead
	if compact:
		TownCompact.set_preset(city, "shared")
	city.resources["wood"] = 0
	city.winter_short_mark = 0
	return city

# Every block of a page, expanders opened.
func flatten(blocks: Array) -> Array:
	var flat: Array = []
	for block: Dictionary in blocks:
		flat.append(block)
		if str(block.get("kind", "")) == "expander":
			flat.append_array(flatten(block["blocks"]))
	return flat

func find_card(city: City, title: String) -> Dictionary:
	for block: Dictionary in flatten(SidebarCommunityPage.build({"city": city})):
		if str(block.get("title", "")).begins_with(title):
			return block
	return {}

func text_of(card: Dictionary) -> String:
	return " | ".join(PackedStringArray(card.get("lines", []) + card.get("muted", [])))

func test_states_in_both_modes() -> void:
	for families_lead: bool in [true, false]:
		var mode: String = "families lead" if families_lead else "builder town"
		var city: City = town(families_lead)
		_check(not find_card(city, "Winter stores").is_empty(), "%s: the Winter stores card shows in Shared resources" % mode)
		for id: String in WinterOptions.IDS:
			var card: Dictionary = find_card(city, WinterOptions.NAMES[id])
			_check(str(card.get("tag", "")) == "locked", "%s: %s starts locked" % [mode, id])
			_check("Opens" in text_of(card) and WinterOptions.get_does_line(city, id).left(20) in text_of(card), "%s: a locked %s says what it does and what opens it" % [mode, id])
			_check(not card.has("buttons"), "%s: a locked option has no switch" % mode)
	var city: City = town(true)
	WinterOptions.unlock(city, WinterOptions.W2, "cold_while_families_hold", {"days": 12, "own": 300, "community": 20})
	var card: Dictionary = find_card(city, WinterOptions.NAMES[WinterOptions.W2])
	_check(str(card["tag"]) == "off" and "Would spend" in text_of(card), "an unlocked option is off and says what it would cost now: %s" % text_of(card))
	_check("Why it opened: Hearths went cold on 12 days" in text_of(card), "and why it opened")
	city.winter_buys_wood = true
	card = find_card(city, WinterOptions.NAMES[WinterOptions.W2])
	_check(str(card["tag"]) == "on" and "Spends" in text_of(card), "turned on it reads on and says what it spends: %s" % text_of(card))
	var pooled: City = town(true, false)
	WinterOptions.unlock(pooled, WinterOptions.W2, "meta", {})
	pooled.winter_buys_wood = true
	card = find_card(pooled, WinterOptions.NAMES[WinterOptions.W2])
	_check(str(card["tag"]) == "paused" and "Paused" in text_of(card), "without a compact the market's options pause and say why: %s" % text_of(card))

func test_working_and_misfiring() -> void:
	var city: City = town(true)
	WinterOptions.unlock(city, WinterOptions.W4, "cold_while_toolmaker", {"days": 14})
	city.winter_bank_wood = true
	var card: Dictionary = find_card(city, WinterOptions.NAMES[WinterOptions.W4])
	_check("Working: Banked" in text_of(card) and str(card.get("tone", "")) == SP.TONE_GOOD, "W4 working says what it banked: %s" % text_of(card))
	WinterOptions.note(city, "toolmaker_waited", 6)
	card = find_card(city, WinterOptions.NAMES[WinterOptions.W4])
	_check("Misfiring: The toolmaker waited for wood 6 days" in text_of(card) and str(card.get("tone", "")) == SP.TONE_CAUTION, "W4 misfiring says what it costs: %s" % text_of(card))
	# Selling while hearths are cold is the sell row's misfire.
	WinterOptions.unlock(city, WinterOptions.SELL, "spare_while_families_want", {"spare": 90, "want": 40, "price": 200})
	city.winter_sells_wood = true
	WinterOptions.note(city, "wood_sold", 30)
	WinterOptions.note(city, "food_for_sold", 60)
	card = find_card(city, WinterOptions.NAMES[WinterOptions.SELL])
	_check("Working: Sold 30 wood for 60 food" in text_of(card), "sell working says what it sold: %s" % text_of(card))
	city.households[0].cold_today = true
	card = find_card(city, WinterOptions.NAMES[WinterOptions.SELL])
	_check("Misfiring: 1 hearth is cold now; the store sold 30 wood" in text_of(card), "sell misfiring names the cold hearths: %s" % text_of(card))
	_check("hearth is cold" in text_of(find_card(city, "Winter stores")), "the lead card counts the cold hearths")
	var offered: Dictionary = find_card(city, "Offered to families")
	_check(offered.has("buttons") and (offered["buttons"] as Array).size() == 2, "offering freely mirrors the release's two buttons")

func test_actions() -> void:
	var city: City = town(true)
	WinterOptions.unlock(city, WinterOptions.W1, "food_by_hand_while_carving", {"household": 0})
	WinterOptions.unlock(city, WinterOptions.BARTER, "waits_for_good_families_offer", {"good": "tools", "held": 20, "need": 10, "spare": 50})
	var w1: Dictionary = find_card(city, WinterOptions.NAMES[WinterOptions.W1])
	var buttons: Array = w1["buttons"]
	_check(buttons.size() == 2 and buttons[0]["action"] == {"action": "set_winter_option", "id": WinterOptions.W1, "value": true} and buttons[1]["action"]["value"] == false, "an option's On and Off send set_winter_option")
	_check(bool(buttons[1]["active"]) and not bool(buttons[0]["active"]), "Off is the lit switch while it is off")
	WinterOptions.set_option(city, str(buttons[0]["action"]["id"]), buttons[0]["action"]["value"])
	w1 = find_card(city, WinterOptions.NAMES[WinterOptions.W1])
	_check(str(w1["tag"]) == "on" and bool(w1["buttons"][0]["active"]), "the action turns it on")
	var barter: Dictionary = find_card(city, WinterOptions.NAMES[WinterOptions.BARTER])
	_check((barter["buttons"] as Array).size() == WinterOptions.BARTER_GOODS.size() + 1, "barter offers off and each good")
	_check("Would trade" in text_of(barter) and "tools" in text_of(barter), "barter off says what it would trade for: %s" % text_of(barter))
	WinterOptions.set_option(city, WinterOptions.BARTER, "wool")
	barter = find_card(city, WinterOptions.NAMES[WinterOptions.BARTER])
	_check(str(barter["tag"]) == "on" and "wool" in text_of(barter), "choosing a good turns barter on for it")
	# Give firewood sits on a family's card.
	var household: Household = city.households[0]
	var gift: Dictionary = {}
	for button: Dictionary in SidebarFamiliesPage.get_detail_buttons(city, household):
		if str(button["text"]).begins_with("Give firewood"):
			gift = button
	_check(not gift.is_empty() and gift["action"] == {"action": "give_wood", "household": household.id}, "a family's card has Give firewood sending give_wood")
	_check(not bool(gift.get("enabled", true)), "and it is dimmed while the community holds no wood")
	city.resources["wood"] = 400
	TownLedger.credit(city, household, "wood", 0, "made")
	TownLedger.set_share(household, "wood", 0)
	city.resources["wood"] = 400
	var pooled: City = town(true, false)
	var pooled_buttons: Array = SidebarFamiliesPage.get_detail_buttons(pooled, pooled.households[0])
	_check(pooled_buttons.all(func(b: Dictionary) -> bool: return not str(b["text"]).begins_with("Give firewood")), "a pooled town has no Give firewood")
	var card: Dictionary = find_card(city, "Give firewood")
	_check("holds" in text_of(card) and "No gifts since last season." in text_of(card), "the gift row says what the store holds and that none were given: %s" % text_of(card))

func test_notice_and_pointer() -> void:
	var city: City = town(true)
	WinterOptions.unlock(city, WinterOptions.W2, "cold_while_families_hold", {"days": 12, "own": 300, "community": 20})
	var notices: Array = SidebarWinterStores.get_notice_cards(city)
	_check(notices.size() == 1 and str(notices[0]["lines"][0]).ends_with("Community, Winter stores"), "an unlock notice names the problem and where to act")
	_check(notices[0]["buttons"][0]["action"] == {"action": "show_winter_stores"}, "and its button is show_winter_stores")
	city.construction.day += WinterOptions.NOTICE_DAYS + 1
	_check(SidebarWinterStores.get_notice_cards(city).is_empty(), "the notice is shown near when it opened, not forever")
	city.construction.day -= WinterOptions.NOTICE_DAYS + 1
	_check(WinterOptions.get_pointer(city).is_empty(), "no pointer while no hearth is cold and nothing is costing")
	city.households[0].cold_today = true
	var pointer: Dictionary = WinterOptions.get_pointer(city)
	_check(str(pointer.get("id", "")) == WinterOptions.W2 and "cold" in str(pointer["text"]), "a cold hearth with an option open points at it: %s" % str(pointer))
	var fuel_lines: Array = []
	var fuel_buttons: Array = []
	SidebarOverviewPage.add_winter_lines(city, fuel_lines, fuel_buttons)
	_check(fuel_buttons.size() == 1 and fuel_buttons[0]["action"]["action"] == "show_winter_stores", "the fuel card carries the pointer and its Winter stores button")
	city.winter_buys_wood = true
	_check(WinterOptions.get_pointer(city).is_empty() or "costing" in str(WinterOptions.get_pointer(city)["text"]), "an option that is on points only when it is costing")

func test_family_lines() -> void:
	var city: City = town(true)
	var household: Household = city.households[0]
	var lines: Array[String] = WinterOptions.get_home_lines(city, household)
	_check(not lines.is_empty() and "Woods near home:" in lines[0] and "Side work:" in lines[0], "a family's card says woods near home and side work: %s" % str(lines))
	# A cold home's reason is visible: last month's tally and today's.
	household.cold_days_this_month = 3
	WinterOptions.advance_month(city)
	lines = WinterOptions.get_home_lines(city, household)
	var joined: String = " ".join(PackedStringArray(lines))
	_check("Went cold last month" in joined, "a home that went cold names it after the month: %s" % joined)
	var reason: String = WinterOptions.get_cold_reason(city, household)
	_check(str(WinterOptions.COLD_ANSWERS[reason]).left(20) in joined, "with its reason (%s) and what answers it" % reason)
	var summary: Array[String] = WinterOptions.get_town_warmth_lines(city)
	_check(summary.size() >= 1 and "Last month homes burned" in summary[0], "the town's lines say where homes' wood came from")
	_check(summary.size() == 2 and "went cold" in summary[1], "and a single cold home is named: %s" % str(summary))

func test_wood_reckoning_lines() -> void:
	var city: City = town(true)
	var household: Household = city.households[0]
	household.wood_plan = FamilyWood.MAKE
	household.wood_gap = 40
	household.wood_plan_reason = "Short 40 wood for the next 3 months; gathering (its work goes to the community, so gathering costs it nothing of its own)."
	_check(FamilyWood.get_plan_line(city) == "" and FamilyWood.get_family_line(city, household) == "", "with wood_reckoning off the plan lines stay silent")
	_check(not "Short 40" in text_of(SidebarFamiliesPage.get_card(city, household, false)), "and the Families page shows no plan")
	city.set_meta(FamilyWood.META, true)
	if not FamilyWood.is_on(city):
		_check(false, "wood_reckoning should be on in a compact town with fuel and the family economy")
		return
	_check("Short 40 wood" in text_of(SidebarFamiliesPage.get_card(city, household, true)), "with it on an opened family's card shows its plan and why")
	household.wood_plan = FamilyWood.HAVE
	household.wood_plan_reason = "Has the wood it plans for."
	var detail: Array = SidebarFamiliesPage.get_detail_lines(city, household)
	_check(detail.any(func(l: String) -> bool: return l == "Has the wood it plans for."), "a family with its wood says so in its detail")
	var plan_line: String = FamilyWood.get_plan_line(city)
	_check(plan_line.begins_with("For winter: ") and "gather" in plan_line and "count on the store" in plan_line and "short" in plan_line, "the fuel card counts families by plan: %s" % plan_line)
	var lead: Dictionary = find_card(city, "Winter stores")
	_check(plan_line in text_of(lead), "the Winter stores card carries it too")
	city.market_last["wood"] = {"price": 2.0, "units": 5}
	_check("families want wood" in text_of(SidebarCommunityPage.get_market_card(city)), "the market card tags the wood line with families wanting wood")

func test_page_changes_nothing() -> void:
	var city: City = town(true)
	WinterOptions.unlock(city, WinterOptions.W4, "cold_while_toolmaker", {"days": 14})
	city.winter_bank_wood = true
	var before: String = JSON.stringify([city.resources, city.winter_unlocked, city.winter_bank_wood, city.fuel_short_days, city.households.map(func(h: Household) -> Array: return [h.cold_days_this_month, h.wood_plan, h.warmth_own_month])])
	for _i in range(3):
		SidebarCommunityPage.build({"city": city})
		SidebarOverviewPage.get_fuel_card(city)
		for household: Household in city.households:
			SidebarFamiliesPage.get_card(city, household, true)
	var after: String = JSON.stringify([city.resources, city.winter_unlocked, city.winter_bank_wood, city.fuel_short_days, city.households.map(func(h: Household) -> Array: return [h.cold_days_this_month, h.wood_plan, h.warmth_own_month])])
	_check(before == after, "building the pages changes nothing in the town")

func test_pages_leave_saved_state() -> void:
	# Opening the sidebar must not change what a save holds: no tally made, no season rolled.
	for options_on: bool in [false, true]:
		var city: City = town(true)
		city.set_meta(FamilyWood.META, true)
		if options_on:
			for id: String in [WinterOptions.W1, WinterOptions.W2, WinterOptions.W4, WinterOptions.SELL]:
				WinterOptions.unlock(city, id, "cold_while_families_hold", {"days": 12, "own": 300, "community": 20, "household": 0, "spare": 50, "want": 20})
			city.winter_buys_wood = true
			city.winter_bank_wood = true
			city.winter_sells_wood = true
			WinterOptions.set_option(city, WinterOptions.W1, true)
			city.households[0].cold_today = true
		# A tally from an earlier season, so a rolling reader would show.
		city.winter_tally = {"season": (city.get_season_index() + 1) % 4, "this": {"wood_sold": 5}, "last": {}, "homes": {}} if options_on else {}
		var steps: Array[Callable] = [
			func() -> void: SidebarCommunityPage.build({"city": city}),
			func() -> void: SidebarOverviewPage.get_fuel_card(city),
			func() -> void: SidebarWinterStores.get_notice_cards(city),
			func() -> void: WinterOptions.get_pointer(city),
			func() -> void:
				for household: Household in city.households:
					SidebarFamiliesPage.get_card(city, household, true),
		]
		# The town's logistics layout is made on first use by any reader (the stockpile marks map tiles
		# occupied: the fuel card's existing readers do it), so one pass runs first. The tally is
		# what this change must leave alone: it is checked on its own below.
		var tally_before: String = JSON.stringify(city.winter_tally)
		for step: Callable in steps:
			step.call()
		_check(JSON.stringify(city.winter_tally) == tally_before, "reading the cards neither makes nor rolls the tally (options %s)" % ("on" if options_on else "off"))
		var before: String = JSON.stringify(GameState.capture_city(city))
		var culprit: String = ""
		for index in range(steps.size()):
			steps[index].call()
			if culprit == "" and JSON.stringify(GameState.capture_city(city)) != before:
				culprit = "step %d" % index
		var after: String = JSON.stringify(GameState.capture_city(city))
		_check(before == after, "building every page leaves the saved town identical (options %s; changed by %s)" % ["on" if options_on else "off", culprit if culprit != "" else "nothing"])

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAILED: " + message)
