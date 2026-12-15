extends SceneTree

# Winter wood (FUEL1; docs/sprint/briefs/BOOM1_boom_bust.md, fixes 0, 1, 3 and 4), each behind its own
# city meta, off by default:
# - fix 0 (test-only harness, tests/sim/growth_pressure_check.gd): stores read the wood by owner, and
#   the "cold_hearths" limit holds when hearths were short on 20 or more days of a month while families'
#   own wood exceeds the community's; the readings change nothing;
# - "fuel_card_shows_holders": the fuel card counts the wood that can warm the hearths (the community's
#   and what families hold for their own hearths), names who holds the town's wood, and offers the
#   compact's wood rate and the release;
# - "hearths_warm_in_part": a day short of wood warms the hearths it covers, in a fixed order (danger,
#   largest need, family id), instead of none;
# - "fuel_reserve_ahead": from autumn the hearths' reserve that workshops leave is the coming winter's
#   expected shortfall, capped at FUEL_RESERVE_AHEAD_CAP_DAYS of the hearths' winter need.
# With every meta off, FUEL1's reference town (an autumn and a winter, tests/winter_wood_reference_town.gd)
# and TOOLR's play exactly as before (field for field).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/winter_wood_reference_town.gd")
const ToolReference = preload("res://tests/tool_reserve_reference_town.gd")
const Growth = preload("res://tests/sim/growth_pressure_check.gd")

const CARD: String = SidebarOverviewPage.FUEL_CARD_SHOWS_HOLDERS
const IN_PART: String = TownFuel.HEARTHS_WARM_IN_PART
const AHEAD: String = TownFuel.FUEL_RESERVE_AHEAD
const AUTUMN_DAY: int = 200
const SPRING_DAY: int = 30
const WINTER_DAY: int = 271

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_harness_reads_wood_by_owner()
	test_card_names_holders()
	test_warm_in_part()
	test_warm_in_part_rotates()
	test_cold_hearth_first_in_line()
	test_warm_in_part_without_compact()
	test_reserve_ahead()
	test_reserve_ahead_with_tool_reserve()
	test_off_is_unchanged()
	test_save_round_trip()
	if failure_count > 0:
		push_error("Winter wood validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Winter wood validation passed.")
	quit()

# A shared-compact town in winter (the test town's first day), release fully open, no draw stances,
# with `community` wood the community's and a woodcutting family (household 1) holding `cut` of its own.
func town(community: int, cut: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = community
	city.resources["tools"] = 0
	TownCompact.set_preset(city, "shared")
	city.release = 1.0
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), city.households[1])
	if cut > 0:
		TownLedger.credit(city, city.households[1], "wood", cut, "made")
	return city

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func count_cold(city: City) -> int:
	return city.households.filter(func(h: Household) -> bool: return h.cold_today).size()

# --- Fix 0: the harness ----------------------------------------------------------------------------

func test_harness_reads_wood_by_owner() -> void:
	var city: City = town(6, 700)
	var before: String = Reference.fingerprint(city)
	var stores: Dictionary = Growth.measure_stores(city)
	_check(int(stores["wood"]) == 706 and int(stores["wood_community"]) == 6 and int(stores["wood_families"]) == 700 and int(stores["wood_woodcutters"]) == 700,
		"stores give the wood by owner: %s" % str(stores))
	var need: float = TownFuel.get_daily_need(city)
	_check(need > 0.0 and is_equal_approx(float(stores["fuel_days_community"]), snappedf(6.0 / need, 0.1)) and float(stores["fuel_days"]) > float(stores["fuel_days_community"]) * 50.0,
		"fuel days by owner: the community's %.1f against the store's %.1f" % [float(stores["fuel_days_community"]), float(stores["fuel_days"])])
	# A month with 25 short days, families' wood above the community's: the wood wall.
	var state: Dictionary = {"fuel_samples": [[0, 0]], "month_cold_family_days": 60, "month_family_days": 150}
	city.fuel_short_days = 25
	(state["fuel_samples"] as Array).append([30, 25])
	var found: Dictionary = Growth.detect_cold_hearths(city, state)
	_check(not found.is_empty() and int(found["short_days_month"]) == 25 and is_equal_approx(float(found["cold_share_month"]), 0.4), "cold_hearths holds: %s" % str(found))
	_check(int(state["month_cold_family_days"]) == 0 and int(state["month_family_days"]) == 0, "and the month's tallies start again")
	# Short fewer days, or the community holding more than families: no wood wall.
	city.fuel_short_days = 44
	(state["fuel_samples"] as Array).append([60, 44])
	_check(Growth.detect_cold_hearths(city, state).is_empty(), "19 short days in a month is under the limit")
	var bare: City = town(800, 700)
	bare.fuel_short_days = 25
	_check(Growth.detect_cold_hearths(bare, {"fuel_samples": [[0, 0], [30, 25]], "month_cold_family_days": 0, "month_family_days": 1}).is_empty(), "families' wood under the community's is not the wood wall")
	city.fuel_short_days = 0
	_check(Reference.fingerprint(city) == before, "the readings change nothing in the town")

# --- Fix 1: the card -------------------------------------------------------------------------------

# A boom town at winter's start (BOOM1, forested_1 at d659): 706 wood in store, 700 of it a woodcutter's
# own, and more mouths than one woodcutter warms.
func boom_town(community: int, cut: int) -> City:
	var city: City = town(community, cut)
	city.day_of_year = WINTER_DAY
	city.release = 0.5
	for household: Household in city.households:
		household.total_population = 12
	return city

func test_card_names_holders() -> void:
	# The woodcutter holds a season's wood for the whole town, the community almost none.
	var cut: int = int(ceil(TownFuel.get_need_over(boom_town(0, 0), FamilyInitiative.FUEL_RISK_DAYS))) + 20
	var off: City = boom_town(6, cut)
	_check(SidebarOverviewPage.get_fuel_card(off).is_empty(), "off: the card counts the woodcutter's %d as the hearths' and stays silent (the blind spot)" % cut)
	var on: City = boom_town(6, cut)
	on.set_meta(CARD, true)
	var card: Dictionary = SidebarOverviewPage.get_fuel_card(on)
	_check(not card.is_empty(), "on: the card shows, since only the community's wood and families' own hearths' wood can warm the hearths")
	var text: String = " ".join(PackedStringArray(card.get("lines", [])))
	_check(text.contains("woodcutters' families hold %d of the town's %d wood; the community holds 6" % [cut, cut + 6]), "it names who holds the wood: " + text)
	var actions: Array = []
	for button: Dictionary in card.get("buttons", []):
		actions.append(str((button["action"] as Dictionary).get("action", "")))
	_check(actions.has("change_compact_rate") and actions.has("change_release"), "it offers the compact's wood rate and the release: %s" % str(actions))
	for button: Dictionary in card.get("buttons", []):
		if str((button["action"] as Dictionary)["action"]) == "change_compact_rate":
			_check(str((button["action"] as Dictionary)["category"]) == TownCompact.WOOD, "the rate it offers is wood's")
	# The community holding a winter's wood: nothing to say.
	var warm: City = boom_town(int(ceil(TownFuel.get_need_over(on, FamilyInitiative.FUEL_RISK_DAYS))) + 10, 0)
	warm.set_meta(CARD, true)
	_check(SidebarOverviewPage.get_fuel_card(warm).is_empty(), "on: silent while the community holds the coming season's wood")
	# The card is UI only: the town plays the same with it.
	var plain: City = Reference.make()
	plain.set_meta(CARD, true)
	Reference.play(plain)
	_check(Reference.fingerprint(plain) == Reference.REFERENCE_MD5, "the card's meta changes nothing in play")

# --- Fix 3: warm in part ---------------------------------------------------------------------------

func test_warm_in_part() -> void:
	var probe: City = town(0)
	var need: float = TownFuel.get_daily_need(probe)
	_check(need > 2.0, "the test town burns wood on its first day (%.2f)" % need)
	var half: int = int(floor(need * 0.5))
	var results: Dictionary = {}
	for on: bool in [false, true]:
		var city: City = town(half)
		if on:
			city.set_meta(IN_PART, true)
		# The smallest family in danger: it is warmed first.
		var danger: Household = city.households[city.households.size() - 1]
		danger.severe_cold_months = 1
		TownFuel.burn(city)
		results[on] = {"cold": count_cold(city), "wood": int(city.resources["wood"]), "short": city.fuel_short_days, "danger_cold": danger.cold_today}
	var off_r: Dictionary = results[false]
	var on_r: Dictionary = results[true]
	_check(int(off_r["cold"]) == probe.households.size() and int(off_r["short"]) == 1, "off: every hearth goes cold on a short day (%d of %d)" % [int(off_r["cold"]), probe.households.size()])
	_check(int(on_r["cold"]) > 0 and int(on_r["cold"]) < int(off_r["cold"]) and int(on_r["short"]) == 1, "on: the wood warms some hearths, the rest go cold (%d cold)" % int(on_r["cold"]))
	_check(int(on_r["wood"]) >= int(off_r["wood"]) and int(on_r["wood"]) - int(off_r["wood"]) <= 1, "no more wood is burned, and what warmed no one stays in store (%d against %d)" % [int(on_r["wood"]), int(off_r["wood"])])
	_check(not bool(on_r["danger_cold"]), "a hearth in danger is warmed first")
	# The cold days fall on the families left unwarmed.
	var city: City = town(half)
	city.set_meta(IN_PART, true)
	TownFuel.burn(city)
	for household: Household in city.households:
		_check(household.cold_days_this_month == (1 if household.cold_today else 0), "a family's cold day is counted only when its hearth went cold")
	# A fixed order: the same state warms the same hearths.
	var again: City = town(half)
	again.set_meta(IN_PART, true)
	TownFuel.burn(again)
	for i in range(city.households.size()):
		_check(city.households[i].cold_today == again.households[i].cold_today, "the same hearths are warmed from the same state")
	# No wood: all cold either way; enough wood: none.
	var none: City = town(0)
	none.set_meta(IN_PART, true)
	TownFuel.burn(none)
	_check(count_cold(none) == none.households.size(), "with no wood every hearth is cold")
	var full: City = town(int(ceil(need)) + 5)
	full.set_meta(IN_PART, true)
	TownFuel.burn(full)
	_check(count_cold(full) == 0 and full.fuel_short_days == 0, "with enough wood none is")
	# A woodcutting family's own wood warms its own hearth, on or off.
	var own: City = town(0, 50)
	own.set_meta(IN_PART, true)
	TownFuel.burn(own)
	_check(not own.households[1].cold_today, "a family burning its own wood stays warm")

# Twenty short days at half the wood: the cold rotates among the families (most cold days first), so no
# family is cold every day, the large one included.
func test_warm_in_part_rotates() -> void:
	var city: City = town(0)
	city.set_meta(IN_PART, true)
	var large: Household = city.households[0]
	large.total_population = 8
	var half: int = int(floor(TownFuel.get_daily_need(city) * 0.5))
	for day in range(20):
		city.resources["wood"] = half
		TownFuel.burn(city)
	var most: int = 0
	var least: int = 1000
	for household: Household in city.households:
		most = maxi(most, household.cold_days_this_month)
		least = mini(least, household.cold_days_this_month)
	_check(city.fuel_short_days == 20, "twenty short days (%d)" % city.fuel_short_days)
	_check(most - least <= 3, "the cold rotates: cold days run from %d to %d across families" % [least, most])
	_check(large.cold_days_this_month < 20 and large.cold_days_this_month > 0, "the large family is cold on some days, not every day (%d)" % large.cold_days_this_month)
	var off: City = town(0)
	off.households[0].total_population = 8
	for day in range(20):
		off.resources["wood"] = half
		TownFuel.burn(off)
	_check(off.households.all(func(h: Household) -> bool: return h.cold_days_this_month == 20), "off: every family is cold all twenty days")

# A hearth cold more than HARDSHIP_COLD_DAYS this month that the wood can't cover stops the warming:
# no smaller hearth after it is warmed, and the wood stays for it.
func test_cold_hearth_first_in_line() -> void:
	var city: City = town(0)
	var big: Household = city.households[0]
	var small_a: Household = city.households[1]
	var small_b: Household = city.households[2]
	var needy: Array[Household] = [big, small_a, small_b]
	var needs: Array[float] = [5.0, 1.0, 1.0]
	var none: Array[Household] = []
	# 3 of the 7 needed: the big hearth doesn't fit.
	var fed: float = 3.0 / 7.0
	var fresh: Dictionary = TownFuel.warm_in_part(needy, needs, none, fed)
	_check((fresh["cold"] as Array).size() == 1 and (fresh["cold"] as Array)[0] == big and is_equal_approx(float(fresh["left"]), 1.0), "a big hearth not long cold is passed over for the small ones")
	big.cold_days_this_month = EconomyBalance.HARDSHIP_COLD_DAYS + 1
	var long_cold: Dictionary = TownFuel.warm_in_part(needy, needs, none, fed)
	_check((long_cold["cold"] as Array).size() == 3 and is_equal_approx(float(long_cold["left"]), 3.0), "one cold more than %d days stops the warming, and the wood stays for it" % EconomyBalance.HARDSHIP_COLD_DAYS)
	# In burn: the wood stays in store, so tomorrow it covers the long-cold hearth.
	var town_city: City = town(0)
	town_city.set_meta(IN_PART, true)
	var first: Household = town_city.households[0]
	first.total_population = 40
	first.cold_days_this_month = EconomyBalance.HARDSHIP_COLD_DAYS + 1
	var need_first: float = TownFuel.get_household_need(town_city, first, town_city.get_season_index())
	town_city.resources["wood"] = int(floor(need_first)) - 1
	TownFuel.burn(town_city)
	_check(first.cold_today and int(town_city.resources["wood"]) > 0, "a day short for the long-cold hearth: it stays cold and the wood stays in store (%d)" % int(town_city.resources["wood"]))
	town_city.resources["wood"] = int(ceil(need_first)) + 1
	_check(float(town_city.resources["wood"]) < TownFuel.get_daily_need(town_city), "the next day is short too")
	TownFuel.burn(town_city)
	_check(not first.cold_today and town_city.fuel_short_days == 2, "the next short day it is warmed first")

func test_warm_in_part_without_compact() -> void:
	var probe: City = ConstructionTest.make_city()
	probe.resources["wood"] = 0
	var need: float = TownFuel.get_daily_need(probe)
	for on: bool in [false, true]:
		var city: City = ConstructionTest.make_city()
		city.resources["wood"] = int(floor(need * 0.5))
		if on:
			city.set_meta(IN_PART, true)
		TownFuel.burn(city)
		var cold: int = count_cold(city)
		if on:
			_check(cold > 0 and cold < city.households.size(), "without a compact, on: the store's wood warms some hearths (%d cold)" % cold)
		else:
			_check(cold == city.households.size(), "without a compact, off: every hearth goes cold")

# --- Fix 4: the reserve ahead ----------------------------------------------------------------------

func winter_need(city: City) -> float:
	var total: float = 0.0
	for household: Household in city.households:
		total += TownFuel.get_household_need(city, household, 3)
	return total

func test_reserve_ahead() -> void:
	var city: City = town(0)
	FamilyInitiative.get_holding(city, city.households[1]).unassign_worker()
	city.day_of_year = AUTUMN_DAY
	var off_reserve: int = TownFuel.get_reserve(city, "wood")
	_check(off_reserve == int(ceil(TownFuel.get_daily_need(city) * EconomyBalance.FUEL_RESERVE_DAYS)), "off: five days at today's need (%d)" % off_reserve)
	city.set_meta(AHEAD, true)
	var need: float = TownFuel.get_need_over(city, Calendar.DAYS_PER_YEAR - (AUTUMN_DAY - 1))
	var expected: int = int(ceil(minf(need, winter_need(city) * EconomyBalance.FUEL_RESERVE_AHEAD_CAP_DAYS)))
	var reserve: int = TownFuel.get_reserve(city, "wood")
	_check(reserve == expected and reserve > off_reserve, "on, in autumn, with no wood work: the hearths' need to winter's end, capped (%d, expected %d)" % [reserve, expected])
	# Families' own wood warms their own hearths: less held back.
	TownLedger.credit(city, city.households[0], "wood", 20, "made")
	_check(absi(TownFuel.get_reserve(city, "wood") - (expected - 20)) <= 1, "a family's own wood comes off it (%d)" % TownFuel.get_reserve(city, "wood"))
	# Wood work coming in: less held back.
	var working: City = town(0)
	working.day_of_year = AUTUMN_DAY
	working.set_meta(AHEAD, true)
	var with_work: int = TownFuel.get_reserve(working, "wood")
	_check(with_work < reserve, "a woodcutter at work brings the community wood meanwhile: %d held back against %d" % [with_work, reserve])
	# Spring: today's rule.
	city.day_of_year = SPRING_DAY
	_check(TownFuel.get_reserve(city, "wood") == int(ceil(TownFuel.get_daily_need(city) * EconomyBalance.FUEL_RESERVE_DAYS)), "on, in spring: five days at today's need, as off")
	# Workshops leave it: a toolmaker in autumn with less community wood than the reserve.
	for on: bool in [false, true]:
		var shop: City = town(60)
		shop.day_of_year = AUTUMN_DAY
		FamilyInitiative.get_holding(shop, shop.households[1]).unassign_worker()
		var toolmaker: Building = place(shop, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), shop.households[0])
		if on:
			shop.set_meta(AHEAD, true)
		var made: int = shop.apply_input_output_production("tools", 1, {"wood": EconomyBalance.TOOLMAKER_WOOD_PER_TOOL}, toolmaker)
		_check(made == (0 if on else 1), "%s: the toolmaker in autumn %s (made %d)" % ["on" if on else "off", "leaves the winter's wood" if on else "uses the wood, as before", made])

func test_reserve_ahead_with_tool_reserve() -> void:
	# Paired with TOOLR's tool reserve: both hold, each on its own good.
	var city: City = Reference.make()
	city.set_meta(AHEAD, true)
	city.set_meta(City.TOOL_RESERVE, true)
	city.tick()
	_check(TownFuel.get_reserve(city, "wood") > int(ceil(TownFuel.get_daily_need(city) * EconomyBalance.FUEL_RESERVE_DAYS)) and city.get_tool_reserve() > 0 and TownFuel.get_reserve(city, "tools") == 0,
		"the wood reserve ahead and the tool reserve both hold, each on its own good (wood %d, tools %d)" % [TownFuel.get_reserve(city, "wood"), city.get_tool_reserve()])
	var alone: City = Reference.make()
	alone.set_meta(City.TOOL_RESERVE, true)
	alone.tick()
	Reference.play(alone, Reference.DAYS - 1)
	Reference.play(city, Reference.DAYS - 1)
	_check(Reference.fingerprint(city) != Reference.fingerprint(alone), "the reference town plays differently with the wood reserve ahead added to the tool reserve")
	_check(city.fuel_short_days < alone.fuel_short_days, "with the winter's wood banked, fewer days go short (%d against %d)" % [city.fuel_short_days, alone.fuel_short_days])

# --- Off, and saves --------------------------------------------------------------------------------

func test_off_is_unchanged() -> void:
	var off: City = Reference.make()
	Reference.play(off)
	var md5: String = Reference.fingerprint(off)
	_check(md5 == Reference.REFERENCE_MD5, "with every meta off FUEL1's reference town plays exactly as before: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	var tool_town: City = ToolReference.make()
	ToolReference.play(tool_town)
	_check(ToolReference.fingerprint(tool_town) == ToolReference.REFERENCE_MD5, "and TOOLR's reference town too")
	for meta: String in [IN_PART, AHEAD]:
		var on: City = Reference.make()
		on.set_meta(meta, true)
		Reference.play(on)
		_check(Reference.fingerprint(on) != md5, "with %s on the same town plays differently, so the reference meets what it changes" % meta)

# No new state is saved; a loaded game, its metas set again (metas are comparison switches, not saved),
# plays on as the original does.
func test_save_round_trip() -> void:
	var original: City = Reference.make()
	for meta: String in [IN_PART, AHEAD, CARD]:
		original.set_meta(meta, true)
	Reference.play(original, 150)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	for meta: String in [IN_PART, AHEAD, CARD]:
		loaded.set_meta(meta, true)
	# And the reference town's off switches for the sprint defaults (Reference.make sets them).
	SprintDefaults.turn_all_off(loaded)
	Reference.play(original, 90)
	Reference.play(loaded, 90)
	_check(Reference.fingerprint(loaded) == Reference.fingerprint(original), "a loaded town plays on as the original")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
