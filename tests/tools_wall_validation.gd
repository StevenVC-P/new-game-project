extends SceneTree

# The tools wall's surfaces and answer (TOOLW slices 2 and 3; docs/sprint/briefs/TOOLW_tools_wall.md):
# with the city meta `tools_outlook`, a town whose toolmakers fall short of the workplaces' use shows
# "Tools will run short" on the Overview and in the status bar, tells newcomer and settler cards how
# long the tools hold, and gives the newcomer and settler by-laws a "tools" reading; with
# `tools_deficit_work`, the work petition names a family for tools while three families already make
# them. With either meta off nothing is shown or asked, and the surfaces are readers: after a warm-up
# read they leave saved state unchanged. Every meta off, the pinned reference town keeps its md5.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")
const Div = preload("res://tests/sim/divergence_check.gd")
const SUMMER_COUNCIL_DAY: int = 3 * 30 + 1

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_card_and_chip_show_only_with_the_meta()
	test_a_town_that_keeps_up_shows_nothing()
	test_arrival_cards_and_the_reading()
	test_the_policy_reading()
	test_work_petition_needs_the_meta()
	test_work_petition_at_a_council()
	test_surfaces_leave_state_unchanged()
	test_a_backed_family_can_take_up_tools()
	test_the_winter_card()
	test_work_pacing()
	test_deficit_misfires_and_steps()
	test_the_players_answer_is_not_undone()
	test_winter_share_and_nits()
	test_the_calling_card_shows_the_tools_cost()
	test_reference_town_with_metas_off_unchanged()
	if failure_count > 0:
		push_error("Tools wall validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Tools wall validation passed.")
	quit()

# A town of `toolmakers` worked toolmaking workplaces, one worked farm for each family left, and
# `idle_farms` more that stand unworked but still draw upkeep tools: a deficit when there are many.
func town(toolmakers: int, idle_farms: int, tools: int, metas: Array = [], free: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	SprintDefaults.turn_all_off(city)
	for meta: String in metas:
		city.set_meta(meta, true)
	city.resources["tools"] = tools
	city.resources["wood"] = 5000
	city.resources["food"] = 5000
	TownCompact.set_preset(city, "shared")
	var next_household: int = 0
	for i in range(toolmakers):
		place(city, Building.BUILDING_TOOLMAKER, Vector2i(12 + 5 * i, 12), city.households[next_household])
		next_household += 1
	var farms: int = 0
	while next_household < city.households.size() - free:
		place(city, Building.BUILDING_FARM, Vector2i(10 + 4 * (farms % 12), 30 + 4 * (farms / 12)), city.households[next_household])
		next_household += 1
		farms += 1
	for i in range(idle_farms):
		place(city, Building.BUILDING_FARM, Vector2i(10 + 4 * ((farms + i) % 12), 30 + 4 * ((farms + i) / 12)), null)
	return city

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

# Three makers and a store that lasts months, not years, against the workplaces' use.
func deficit_town(metas: Array, free: int = 0) -> City:
	var city: City = town(3, 70, 60, metas, free)
	ToolOutlook.clear_cache()
	var out: Dictionary = ToolOutlook.read(city)
	_check(int(out["makers"]) == 3 and float(out["balance"]) < 0.0 and float(out["cover_months"]) < EconomyBalance.TOOL_WORK_PETITION_MONTHS, "the fixture is a three-maker deficit under a year's cover: %s" % str({"makers": out["makers"], "balance": out["balance"], "cover": out["cover_months"], "use": out["use"], "making": out["making"]}))
	return city

func titles(city: City) -> Array:
	return SidebarOverviewPage.get_attention(city).map(func(card: Dictionary) -> String: return str(card["title"]))

func chip_icons(city: City) -> Array:
	return TownStatusBar.get_chips(city).map(func(chip: Dictionary) -> String: return str(chip["icon"]))

func test_the_card_and_chip_show_only_with_the_meta() -> void:
	var off: City = deficit_town([])
	_check(not titles(off).has("Tools will run short") and not chip_icons(off).has("tools"), "with the meta off there is no card and no chip: %s" % str(titles(off)))
	var on: City = deficit_town([ToolOutlook.OUTLOOK_META])
	var card: Dictionary = {}
	for each: Dictionary in SidebarOverviewPage.get_attention(on):
		if each["title"] == "Tools will run short":
			card = each
	_check(not card.is_empty(), "with it on the town shows the card: %s" % str(titles(on)))
	if card.is_empty():
		return
	print("CARD: %s | %s | buttons %s" % [card["title"], " ".join((card["lines"] as Array).map(func(l: Variant) -> String: return str(l))), str((card["buttons"] as Array).map(func(b: Dictionary) -> String: return str(b["text"])))])
	_check((card["lines"] as Array).any(func(l: Variant) -> bool: return str(l).begins_with("Workplaces use about") and str(l).contains("last about")), "the card gives the use, the making and the months the store lasts")
	_check((card["lines"] as Array).any(func(l: Variant) -> bool: return str(l).begins_with("One toolmaker keeps about")), "and what one toolmaker keeps")
	_check(not (card["buttons"] as Array).is_empty(), "and the answers, while some families make tools too")
	var chips: Array[Dictionary] = TownStatusBar.get_chips(on)
	var chip: Dictionary = {}
	for each: Dictionary in chips:
		if each["icon"] == "tools":
			chip = each
	_check(not chip.is_empty() and str(chip["text"]).begins_with("Tools ") and str(chip["text"]).ends_with(" mo"), "the status bar shows a chip")
	if not chip.is_empty():
		print("CHIP: %s | %s" % [chip["text"], str(chip["tooltip"])])
		_check((chip["tooltip"] as Array).size() >= 3, "with the same lines in its tooltip")
	# Tools at nothing is the danger card's: no second card for the same wall.
	on.resources["tools"] = 0
	ToolOutlook.clear_cache()
	_check(titles(on).has("Tools are running out") and not titles(on).has("Tools will run short") and not chip_icons(on).has("tools"), "an empty store is the danger card alone: %s" % str(titles(on)))

func test_a_town_that_keeps_up_shows_nothing() -> void:
	var city: City = town(4, 0, 30, [ToolOutlook.OUTLOOK_META])
	ToolOutlook.clear_cache()
	var out: Dictionary = ToolOutlook.read(city)
	_check(float(out["balance"]) >= 0.0, "the fixture keeps up: %.1f" % out["balance"])
	_check(not titles(city).has("Tools will run short") and not chip_icons(city).has("tools"), "a town that keeps up shows no card and no chip")

func test_arrival_cards_and_the_reading() -> void:
	var on: City = deficit_town([ToolOutlook.OUTLOOK_META])
	var newcomer: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": on.households.back().id}
	var reading: Dictionary = TownPetitions.get_reading(on, newcomer)
	_check(reading.has("tools_months") and not bool(reading["tools_keeps_up"]) and float(reading["tools_months"]) < 12.0, "a newcomer's reading has the months the tools hold: %s" % str(reading.get("tools_months")))
	var lines: Array = TownPetitions.describe(on, newcomer, on.households.back())["lines"]
	var line: String = ""
	for each: Variant in lines:
		if str(each).begins_with("Tools hold about"):
			line = str(each)
	_check(line != "" and line.contains("months") and line.contains("a month to upkeep"), "the newcomer card says how long the tools hold: %s" % str(lines))
	print("NEWCOMER LINE: %s" % line)
	var settler: Dictionary = {"kind": TownPetitions.SETTLER, "household": TownPetitions.NO_HOUSEHOLD}
	var settler_lines: Array = TownPetitions.describe(on, settler, null)["lines"]
	_check(settler_lines.any(func(l: Variant) -> bool: return str(l).begins_with("Tools hold about")), "so does the settler card: %s" % str(settler_lines))
	var off: City = deficit_town([])
	_check(not TownPetitions.get_reading(off, newcomer).has("tools_months") and not (TownPetitions.describe(off, newcomer, off.households.back())["lines"] as Array).any(func(l: Variant) -> bool: return str(l).contains("Tools hold")), "with the meta off, readings and cards are as before")
	# A town that keeps up says so, once.
	var keeps: City = town(4, 0, 30, [ToolOutlook.OUTLOOK_META])
	var kept: Array = TownPetitions.describe(keeps, newcomer, keeps.households.back())["lines"]
	_check(kept.any(func(l: Variant) -> bool: return str(l).begins_with("The toolmakers keep up")), "a town that keeps up says so: %s" % str(kept))

func test_the_policy_reading() -> void:
	var city: City = deficit_town(["pol1a_policies", ToolOutlook.OUTLOOK_META])
	city.policy_unlocked[TownPolicies.HAMLET] = 1
	city.settlement.stage = SettlementStage.VILLAGE
	city.policy_unlocked[TownPolicies.VILLAGE] = 2
	var hall: Building = Building.new(-1, Building.BUILDING_MEETING_HALL, TownPetitions.find_site(city, Building.BUILDING_MEETING_HALL), city.construction.get_size(Building.BUILDING_MEETING_HALL))
	city.add_building(hall)
	_check(TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"}), "a welcome rule is set")
	_check(TownPolicies.get_readings(TownPetitions.NEWCOMER, city).has("tools") and TownPolicies.get_readings(TownPetitions.SETTLER, city).has("tools"), "newcomer and settler rules may read the tools")
	_check(not TownPolicies.get_readings(TownPetitions.WORK, city).has("tools") and not TownPolicies.get_readings(TownPetitions.NEWCOMER).has("tools"), "no other rule does, nor without a town")
	_check(TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "add", "reading": "tools"}) and TownPolicies.get_value(city, TownPetitions.NEWCOMER, "tools") == 12, "it is added at 12 months")
	_check(TownPolicies.describe_rule(city, TownPetitions.NEWCOMER).contains("tools hold 12 months or more"), "and described: %s" % TownPolicies.describe_rule(city, TownPetitions.NEWCOMER))
	var record: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": city.households.back().id}
	var reading: Dictionary = TownPetitions.get_reading(city, record)
	var why: String = TownPolicies.get_why_not(city, TownPetitions.NEWCOMER, reading)
	_check(why.contains("the tools would hold about") and why.contains("your rule asks for 12"), "short cover fails the rule, saying why: %s" % why)
	city.resources["tools"] = 100000
	ToolOutlook.clear_cache()
	_check(TownPolicies.get_why_not(city, TownPetitions.NEWCOMER, TownPetitions.get_reading(city, record)) == "", "a deep store passes it")
	# A rule that doesn't use the reading is unchanged by it: the same answer with the meta on or off.
	var plain_on: City = deficit_town(["pol1a_policies", ToolOutlook.OUTLOOK_META])
	var plain_off: City = deficit_town(["pol1a_policies"])
	for each: City in [plain_on, plain_off]:
		TownPolicies.change(each, {"kind": TownPetitions.NEWCOMER, "change": "set"})
	var why_on: String = TownPolicies.get_why_not(plain_on, TownPetitions.NEWCOMER, TownPetitions.get_reading(plain_on, record))
	var why_off: String = TownPolicies.get_why_not(plain_off, TownPetitions.NEWCOMER, TownPetitions.get_reading(plain_off, record))
	_check(why_on == why_off, "a rule without the reading decides the same: '%s' vs '%s'" % [why_on, why_off])
	_check(TownPolicies.describe_rule(plain_on, TownPetitions.NEWCOMER) == TownPolicies.describe_rule(plain_off, TownPetitions.NEWCOMER), "and reads the same")

func test_work_petition_needs_the_meta() -> void:
	var off: City = deficit_town([])
	_check(TownPetitions.find_work(off, 100).is_empty(), "three families make tools: with the meta off the work petition is silent: %s" % str(TownPetitions.find_work(off, 100)))
	var outlook_only: City = deficit_town([ToolOutlook.OUTLOOK_META])
	_check(TownPetitions.find_work(outlook_only, 100).is_empty(), "the outlook meta alone doesn't bring it")
	var on: City = deficit_town([ToolOutlook.WORK_META])
	var work: Dictionary = TownPetitions.find_work(on, 100)
	_check(not work.is_empty() and str(work["activity"]) == TownInfluence.ACTIVITY_TOOLS, "with the meta on, a tools petition is found: %s" % str(work))
	_check(FamilyInitiative.get_shortage(on, TownInfluence.ACTIVITY_TOOLS) == 0.0, "get_shortage is unchanged: the owner's narrow rule stands")
	if work.is_empty():
		return
	var backer: Household = on.get_household_by_id(int(work["household"]))
	var own: Building = FamilyInitiative.get_holding(on, backer)
	_check(own != null and FamilyInitiative.get_activity(own.type) != TownInfluence.ACTIVITY_TOOLS, "the family asked doesn't make tools now")
	var record: Dictionary = work.duplicate()
	record["id"] = 1
	var reading: Dictionary = TownPetitions.get_reading(on, record)
	_check(bool(reading.get("deficit", false)) and float(reading["shortage"]) > 0.0 and float(reading["shortage"]) <= 1.0, "its reading is the deficit share: %s" % str(reading))
	var lines: Array = TownPetitions.describe(on, record, backer)["lines"]
	_check(str(lines[0]).begins_with("3 families make tools, but the workplaces use about") and str(lines[0]).contains("the store lasts about"), "the card says why: %s" % str(lines[0]))
	print("WORK CARD: %s | %s" % [TownPetitions.describe(on, record, backer)["title"], " ".join(lines.map(func(l: Variant) -> String: return str(l)))])
	# A store that lasts years is not a petition; one backing at a time.
	on.resources["tools"] = 100000
	ToolOutlook.clear_cache()
	_check(TownPetitions.find_work(on, 100).is_empty(), "a deep store brings no petition")
	on.resources["tools"] = 60
	backer.backed_activity = TownInfluence.ACTIVITY_TOOLS
	_check(TownPetitions.find_work(on, 100).is_empty(), "while one family is backed, another isn't asked")
	# The by-law's shortage reading for tools is the deficit share (backing by-law at a Village).
	var ruled: City = deficit_town([ToolOutlook.WORK_META, "pol1a_policies"])
	ruled.social.set_enabled(true)
	ruled.policy_unlocked[TownPolicies.HAMLET] = 1
	ruled.settlement.stage = SettlementStage.VILLAGE
	ruled.policy_unlocked[TownPolicies.VILLAGE] = 2
	ruled.add_building(Building.new(-1, Building.BUILDING_MEETING_HALL, TownPetitions.find_site(ruled, Building.BUILDING_MEETING_HALL), ruled.construction.get_size(Building.BUILDING_MEETING_HALL)))
	TownPolicies.change(ruled, {"kind": TownPetitions.WORK, "change": "set"})
	var found: Dictionary = TownPetitions.find_work(ruled, 100)
	print("BYLAW: found %s state %s why %s" % [str(found), TownPolicies.get_state(ruled, TownPetitions.WORK), TownPolicies.get_why_not(ruled, TownPetitions.WORK, TownPetitions.get_reading(ruled, found)) if not found.is_empty() else "-"])
	_check(not found.is_empty() and TownPolicies.decide(ruled, found, 100) and int(ruled.petition_counts.get("work:back:policy", 0)) == 1, "the backing by-law answers it by its deficit share: %s" % str(ruled.petition_counts))

func test_work_petition_at_a_council() -> void:
	var city: City = deficit_town([ToolOutlook.WORK_META])
	city.construction.day = SUMMER_COUNCIL_DAY - 1
	city.council_season = city.get_season_index()
	city.construction.day = SUMMER_COUNCIL_DAY
	TownPetitions.advance_day(city)
	var work: Array = city.petitions.filter(func(r: Dictionary) -> bool: return str(r["kind"]) == TownPetitions.WORK)
	_check(work.size() == 1 and str(work[0]["activity"]) == TownInfluence.ACTIVITY_TOOLS, "the season's council brings one tools petition: %s" % str(city.petitions))
	var again: City = deficit_town([])
	again.construction.day = SUMMER_COUNCIL_DAY - 1
	again.council_season = again.get_season_index()
	again.construction.day = SUMMER_COUNCIL_DAY
	TownPetitions.advance_day(again)
	_check(again.petitions.filter(func(r: Dictionary) -> bool: return str(r["kind"]) == TownPetitions.WORK).is_empty(), "and with the meta off the same council brings none")

func snapshot(city: City) -> String:
	return JSON.stringify(GameState.capture_city(city))

func test_surfaces_leave_state_unchanged() -> void:
	var city: City = deficit_town([ToolOutlook.OUTLOOK_META, ToolOutlook.WORK_META])
	city.settlement.stage = SettlementStage.VILLAGE
	# The first read makes the town's logistics layout (a known side effect of every reader); what must
	# not change is anything read after it.
	titles(city)
	chip_icons(city)
	var record: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": city.households.back().id}
	TownPetitions.describe(city, record, city.households.back())
	var before: String = snapshot(city)
	for _i in range(3):
		titles(city)
		chip_icons(city)
		TownPetitions.describe(city, record, city.households.back())
		TownPetitions.describe(city, {"kind": TownPetitions.WORK, "household": city.households[3].id, "activity": TownInfluence.ACTIVITY_TOOLS, "id": 1}, city.households[3])
		TownPetitions.get_reading(city, {"kind": TownPetitions.SETTLER, "household": TownPetitions.NO_HOUSEHOLD})
		TownPetitions.find_work(city, 100)
		ToolOutlook.get_reading_fields(city)
	_check(snapshot(city) == before, "the cards, chip, readings and work scan change no saved state")

func test_reference_town_with_metas_off_unchanged() -> void:
	var read_daily: City = Reference.make()
	for day in range(1, Reference.DAYS + 1):
		read_daily.tick()
		titles(read_daily)
		chip_icons(read_daily)
		TownPetitions.find_work(read_daily, day)
		if day % Calendar.DAYS_PER_MONTH == 0:
			read_daily.advance_household_lifecycle_month()
	_check(Reference.fingerprint(read_daily) == Reference.REFERENCE_MD5, "with every meta off, the surfaces and scan leave the pinned reference town's md5 as it was: %s" % Reference.fingerprint(read_daily))

# Fix 1: a family the town backs in tools must be able to take it up; the backing used to lapse because
# the makers already there pulled tools to -4.5 against staying at 4.9.
func farmers(city: City) -> Array:
	return city.households.filter(func(h: Household) -> bool:
		var holding: Building = FamilyInitiative.get_holding(city, h)
		return holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD)

func test_a_backed_family_can_take_up_tools() -> void:
	var on: City = deficit_town([ToolOutlook.WORK_META])
	# A family with no work (auto-assignment gave the spare one a farm; release it).
	var spare: Household = on.households.back()
	for building: Building in on.buildings:
		if building.assigned_household_id == spare.id:
			on.unassign_building_worker(on.buildings.find(building))
			break
	_check(FamilyInitiative.get_holding(on, spare) == null, "the spare family has no work")
	var work: Dictionary = TownPetitions.find_work(on, 100)
	_check(not work.is_empty(), "the deficit fixture brings a petition")
	if not work.is_empty():
		var backer: Household = on.get_household_by_id(int(work["household"]))
		_check(FamilyInitiative.get_holding(on, backer) == null, "with a free family in town, it is the one asked, not a farmer on a built farm")
	var farmer: Household = farmers(on)[0]
	farmer.backed_activity = TownInfluence.ACTIVITY_TOOLS
	farmer.backed_until = on.construction.day + EconomyBalance.BACKED_DAYS
	var decision: Dictionary = OccupationReview.weigh(on, farmer, FamilyInitiative.get_holding(on, farmer))
	print("BACKED FARMER (meta on): margin %.2f to %s" % [float(decision["margin"]), decision["activity"]])
	_check(float(decision["margin"]) >= OccupationReview.CHANGE_MARGIN and bool(decision["change"]) and FamilyInitiative.get_activity(str(decision["activity"])) == TownInfluence.ACTIVITY_TOOLS, "a backed farmer reaches CHANGE_MARGIN for tools: %s" % str(decision["margin"]))
	var off: City = deficit_town([], 1)
	var farmer_off: Household = farmers(off)[0]
	farmer_off.backed_activity = TownInfluence.ACTIVITY_TOOLS
	farmer_off.backed_until = off.construction.day + EconomyBalance.BACKED_DAYS
	var control: Dictionary = OccupationReview.weigh(off, farmer_off, FamilyInitiative.get_holding(off, farmer_off))
	_check(not bool(control["change"]), "with the meta off the same backing doesn't take (margin %.2f)" % float(control["margin"]))
	# Only the backed family: an unbacked farmer still weighs the makers already there.
	var other: Household = farmers(on)[1]
	_check(not bool(OccupationReview.weigh(on, other, FamilyInitiative.get_holding(on, other))["change"]), "an unbacked farmer does not move: families' own response is slice 4's arm")

# Fix 2: a town that keeps up over the year can still enter winter short.
func test_the_winter_card() -> void:
	var city: City = town(4, 0, 2, [ToolOutlook.OUTLOOK_META])
	# No wood in store or coming: the toolmakers make nothing in winter.
	city.resources["wood"] = 0
	city.construction.day = 200
	ToolOutlook.clear_cache()
	_check(city.get_season_index() == 2, "day 200 is autumn")
	var out: Dictionary = ToolOutlook.read(city)
	_check(float(out["balance"]) >= 0.0 and not ToolOutlook.is_short(out) and ToolOutlook.is_winter_short(city, out), "it keeps up on the year but its store won't last the winter: tools %d, use %.1f, share %.2f" % [out["tools"], out["use"], out["winter_share"]])
	var card: Dictionary = {}
	for each: Dictionary in SidebarOverviewPage.get_attention(city):
		if each["title"] == "Tools will run short":
			card = each
	_check(not card.is_empty(), "the card shows: %s" % str(titles(city)))
	if not card.is_empty():
		print("WINTER CARD: %s" % str(card["lines"][0]))
		_check(str(card["lines"][0]).contains("won't see the winter"), "and says it is the winter")
	var chip: Dictionary = {}
	for each: Dictionary in TownStatusBar.get_chips(city):
		if each["icon"] == "tools":
			chip = each
	_check(not chip.is_empty() and chip["text"] == "Tools: winter", "with a winter chip")
	city.construction.day = 100
	ToolOutlook.clear_cache()
	_check(not titles(city).has("Tools will run short"), "not before autumn")
	city.construction.day = 200
	city.resources["tools"] = 1000
	ToolOutlook.clear_cache()
	_check(not titles(city).has("Tools will run short"), "and not with a store that sees the winter through")

# Fix 3: a tools backing blocks a new tools petition only while it is pending.
func test_work_pacing() -> void:
	var city: City = deficit_town([ToolOutlook.WORK_META])
	_check(not TownPetitions.find_work(city, 100).is_empty(), "the deficit brings a petition")
	var farmer: Household = farmers(city)[0]
	farmer.backed_activity = TownInfluence.ACTIVITY_TOOLS
	_check(TownPetitions.is_backing_pending(city, TownInfluence.ACTIVITY_TOOLS) and TownPetitions.find_work(city, 100).is_empty(), "a family backed and not yet at toolmaking holds the next petition back")
	farmer.backed_activity = ""
	var maker: Household = city.households[0]
	_check(FamilyInitiative.get_activity(FamilyInitiative.get_holding(city, maker).type) == TownInfluence.ACTIVITY_TOOLS, "the fixture's first family makes tools")
	maker.backed_activity = TownInfluence.ACTIVITY_TOOLS
	_check(not TownPetitions.is_backing_pending(city, TownInfluence.ACTIVITY_TOOLS) and not TownPetitions.find_work(city, 100).is_empty(), "one that has taken tools up no longer does")
	var off: City = deficit_town([])
	farmers(off)[0].backed_activity = TownInfluence.ACTIVITY_TOOLS
	_check(TownPetitions.is_backing_pending(off, TownInfluence.ACTIVITY_TOOLS), "with the meta off any backing is pending, as before")
	farmers(off)[0].backed_activity = ""
	off.households[0].backed_activity = TownInfluence.ACTIVITY_TOOLS
	_check(TownPetitions.is_backing_pending(off, TownInfluence.ACTIVITY_TOOLS), "even one that makes tools")

# Fix 4: a rule that declines through a wall comes up for review; the deficit has its own steps.
func test_deficit_misfires_and_steps() -> void:
	var city: City = deficit_town([ToolOutlook.WORK_META, ToolOutlook.OUTLOOK_META])
	_check(TownPolicies.get_readings(TownPetitions.WORK, city).has("deficit") and not TownPolicies.get_readings(TownPetitions.WORK).has("deficit"), "the backing by-law gets a deficit reading under the meta only")
	_check(TownPolicies.get_steps("deficit") == [10, 20, 30, 50], "with its own steps")
	var declined: Dictionary = {"days": 30, "name": "A farm family", "kind": TownPetitions.WORK, "answer": TownPetitions.DECLINE, "reading": {"deficit": true, "shortage": 0.4}, "detail": TownInfluence.ACTIVITY_TOOLS, "household": 4}
	var why: String = TownPolicies.find_misfire(city, declined)
	_check(why.contains("tools fell to about") and why.contains("declined to back"), "declining a deficit while cover is under half of 12 months is a misfire: %s" % why)
	var ordinary: Dictionary = declined.duplicate(true)
	ordinary["reading"] = {"shortage": 0.4}
	_check(TownPolicies.find_misfire(city, ordinary) == "", "an ordinary decline is read as before")
	city.resources["tools"] = 100000
	_check(TownPolicies.find_misfire(city, declined) == "", "a deep store is no misfire")
	city.resources["tools"] = 0
	_check(TownPolicies.find_misfire(city, declined) != "", "tools at nothing is")
	# The newcomer rule with the tools reading.
	var rule_city: City = deficit_town([ToolOutlook.OUTLOOK_META])
	rule_city.policies[TownPetitions.NEWCOMER] = {"answer": TownPetitions.WELCOME, "conditions": {"days": 0, "tools": 24}, "otherwise": TownPolicies.ASK, "set_day": 0, "suspended": false, "review": "", "reviewing": false}
	var welcomed: Dictionary = {"days": 0, "name": "A newcomer", "kind": TownPetitions.NEWCOMER, "answer": TownPetitions.WELCOME, "reading": {"leaving": 0}, "household": 4}
	var rule_why: String = TownPolicies.find_misfire(rule_city, welcomed)
	_check(rule_why.contains("under half the 24"), "a welcome after which the tools fall under half the rule's months is a misfire: %s" % rule_why)
	rule_city.resources["tools"] = 100000
	_check(TownPolicies.find_misfire(rule_city, welcomed) == "", "not with a deep store")
	# A deficit petition read by a rule with the deficit reading.
	var ruled: City = deficit_town([ToolOutlook.WORK_META])
	ruled.policies[TownPetitions.WORK] = {"answer": TownPetitions.BACK, "conditions": {"shortage": 30, "deficit": 50}, "otherwise": TownPolicies.ASK, "set_day": 0, "suspended": false, "review": "", "reviewing": false}
	var record: Dictionary = TownPetitions.find_work(ruled, 100)
	var reading: Dictionary = TownPetitions.get_reading(ruled, record)
	var why_not: String = TownPolicies.get_why_not(ruled, TownPetitions.WORK, reading)
	_check(why_not.contains("fall short of the workplaces' use of tools") and why_not.contains("your rule asks for 50%"), "its deficit reading says why: %s" % why_not)
	ruled.policies[TownPetitions.WORK]["conditions"] = {"shortage": 70}
	_check(TownPolicies.get_why_not(ruled, TownPetitions.WORK, reading).contains("workplaces' use of tools"), "the shortage reading's wording for a deficit says so: %s" % TownPolicies.get_why_not(ruled, TownPetitions.WORK, reading))

# Fix 5: the player's answer isn't undone, and the card and the stand-in count the food it costs.
func test_the_players_answer_is_not_undone() -> void:
	var on: City = deficit_town([ToolOutlook.WORK_META])
	var off: City = deficit_town([])
	var maker_on: Building = on.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_TOOLMAKER)[0]
	var maker_off: Building = off.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_TOOLMAKER)[0]
	_check(not OccupationReview.is_oversupplied(on, maker_on), "with a deficit a toolmaker is not oversupplied, whoever else makes tools")
	_check(OccupationReview.is_oversupplied(off, maker_off), "with the meta off three makers are, as before")
	var farmer: Household = farmers(on)[0]
	var record: Dictionary = {"kind": TownPetitions.WORK, "household": farmer.id, "activity": TownInfluence.ACTIVITY_TOOLS, "id": 1}
	var lines: Array = TownPetitions.describe(on, record, farmer)["lines"]
	_check(lines.any(func(l: Variant) -> bool: return str(l).begins_with("They would leave their")), "the card shows the food cost when the backer farms: %s" % str(lines))
	var cost: Dictionary = TownPetitions.get_calling_cost(on, record)
	var expected: String = TownPetitions.DECLINE if str(cost["good"]) == TownInfluence.ACTIVITY_FOOD and float(cost["after"]) < 1.1 else TownPetitions.BACK
	_check(Div.choose_wisely(on, record, true) == expected, "under the gate the stand-in applies the 110%% food test (after %.2f): %s" % [float(cost["after"]), Div.choose_wisely(on, record, true)])
	_check(Div.choose_wisely(on, record, false) == TownPetitions.BACK, "and without it backs, as before")

# LEAD3 (meta calling_tools_cost): the calling card says what the new work would draw in tools and how long
# the town's tools would last after it, from ToolOutlook; the petition's reading carries the same numbers;
# off, the cost, the card and the reading are exactly as before.
func test_the_calling_card_shows_the_tools_cost() -> void:
	var on: City = deficit_town([ToolOutlook.CALLING_COST_META])
	var off: City = deficit_town([])
	var family_on: Household = farmers(on)[0]
	var family_off: Household = farmers(off)[0]
	var record_on: Dictionary = {"id": 7, "kind": TownPetitions.CALLING, "household": family_on.id, "building": "carver", "day": 100}
	var record_off: Dictionary = {"id": 7, "kind": TownPetitions.CALLING, "household": family_off.id, "building": "carver", "day": 100}
	var cost: Dictionary = TownPetitions.get_calling_cost(on, record_on)
	var outlook: Dictionary = ToolOutlook.read(on)
	print("CALLING TOOLS: draw %.1f a year, months now %.2f after %.2f (outlook cover %.2f)" % [float(cost["tools_draw_year"]), float(cost["tools_months_now"]), float(cost["tools_months"]), float(outlook["cover_months"])])
	_check(float(cost["tools_draw_year"]) > 0.0, "a carver's shop draws tools")
	_check(is_equal_approx(float(cost["tools_months_now"]), minf(float(outlook["cover_months"]), EconomyBalance.TOOL_OUTLOOK_READING_CAP)), "the months now are the outlook's cover, not a new formula")
	_check(float(cost["tools_months"]) < float(cost["tools_months_now"]) and not bool(cost["tools_keeps_up"]), "in a deficit the new work shortens the tools' months")
	var reading: Dictionary = TownPetitions.get_reading(on, record_on)
	_check(float(reading["tools_months"]) == float(cost["tools_months"]) and float(reading["tools_draw_year"]) == float(cost["tools_draw_year"]), "the petition's reading carries the card's numbers")
	var line: String = TownPetitions.describe_calling_tools(cost)
	_check(line.begins_with("Their new work would wear out about") and line.contains("the town's tools would last about"), "the card's line: %s" % line)
	_check(TownPetitions.describe(on, record_on, family_on)["lines"].has(line), "and it is on the card")
	var off_cost: Dictionary = TownPetitions.get_calling_cost(off, record_off)
	_check(not off_cost.has("tools_draw_year") and not off_cost.has("tools_months"), "with the meta off the cost has no tools fields")
	_check(TownPetitions.describe_calling_tools(off_cost) == "" and not TownPetitions.describe(off, record_off, family_off)["lines"].any(func(l: Variant) -> bool: return str(l).begins_with("Their new work")), "and the card has no tools line")
	_check(TownPolicies.get_readings(TownPetitions.CALLING, on).has("tools") and not TownPolicies.get_readings(TownPetitions.CALLING, off).has("tools"), "the callings by-law may read the tools only with the meta")
	var calm: City = town(3, 0, 500, [ToolOutlook.CALLING_COST_META])
	var calm_cost: Dictionary = TownPetitions.get_calling_cost(calm, {"id": 8, "kind": TownPetitions.CALLING, "household": farmers(calm)[0].id, "building": "carver", "day": 100})
	print("CALLING TOOLS calm: draw %.1f a year, keeps up %s then %s" % [float(calm_cost["tools_draw_year"]), str(calm_cost["tools_keeps_up_now"]), str(calm_cost["tools_keeps_up"])])
	_check(bool(calm_cost["tools_keeps_up_now"]), "a town whose makers keep up reads so now")
	# Work petitions carry no new work.
	var work: Dictionary = TownPetitions.get_calling_cost(on, {"kind": TownPetitions.WORK, "household": family_on.id, "activity": TownInfluence.ACTIVITY_TOOLS, "id": 1})
	_check(not work.has("tools_draw_year"), "a work petition has no new work to price")

# Fixes 6 and 8: the winter share reads the wood coming; a tools condition is harmless with the meta off;
# the UI's day cache notices wood.
func test_winter_share_and_nits() -> void:
	var dry: City = town(2, 10, 100, [], 1)
	dry.resources["wood"] = 0
	var logs: Building = place(dry, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), dry.households.back())
	var plain: City = town(2, 10, 100, [], 1)
	plain.resources["wood"] = 0
	var with_wood: float = float(ToolOutlook.read(dry)["winter_share"])
	var without: float = float(ToolOutlook.read(plain)["winter_share"])
	print("WINTER SHARE: woodcutter %.2f, none %.2f (coming %.1f)" % [with_wood, without, TownFuel.get_coming_wood(dry)])
	_check(with_wood >= without and logs != null, "wood coming to winter's end counts toward the share")
	var cached: City = town(3, 70, 60, [ToolOutlook.OUTLOOK_META])
	cached.resources["wood"] = 0
	ToolOutlook.clear_cache()
	var first: float = float(ToolOutlook.read_cached(cached)["winter_share"])
	cached.resources["wood"] = 1000000
	_check(float(ToolOutlook.read_cached(cached)["winter_share"]) > first, "the day's cache notices wood")
	var hamlet: City = town(3, 0, 60, [])
	hamlet.policies[TownPetitions.NEWCOMER] = {"answer": TownPetitions.WELCOME, "conditions": {"days": 30, "tools": 12}, "otherwise": TownPolicies.ASK, "set_day": 0, "suspended": false, "review": "", "reviewing": false}
	_check(not TownPolicies.is_bylaw(hamlet, TownPetitions.NEWCOMER), "a tools condition with the meta off is ignored, so it is not a by-law")
	hamlet.set_meta(ToolOutlook.OUTLOOK_META, true)
	_check(TownPolicies.is_bylaw(hamlet, TownPetitions.NEWCOMER), "with it on it is")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAIL: " + message)
