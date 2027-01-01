extends SceneTree

const ConstructionTest: GDScript = preload("res://tests/town_construction_validation.gd")

# What the opening's screens say against what the game does (docs/OPENING_PLAYTEST.md): the first morning's store, what a
# trade is worth, why a town can't stand somewhere, the first year's list, the charter's sheet, river names that stay
# where they are, and loops that hand over at one loudness.

class Sheet:
	extends Node2D
	var window: CharterWindow = CharterWindow.new()
	var city: City = null

	func _draw() -> void:
		window.draw(self, Rect2(0.0, 42.0, 1280.0, 678.0), city, Vector2.INF)

var failure_count: int = 0

func _init() -> void:
	test_first_store()
	test_trades()
	test_site_reasons()
	test_first_year()
	test_faces()
	test_promises_agree()
	test_wood_need()
	test_river_names()
	test_hand_over()
	call_deferred("run_sheet")

func make_town() -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "shared")
	TownCharter.turn_on(city)
	return city

# Every company with every load: the window's total is what the founded town has.
func test_first_store() -> void:
	var companies: Array = [{}]
	for kind: String in FoundingCompany.KINDS:
		companies.append({"kind": kind, "home": "Shaan", "kingdom": "Omidesh"})
	for company: Dictionary in companies:
		for load_id: String in FoundingLoad.ORDER:
			var city: City = City.new("Test", Vector2.ZERO, City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
			FoundingCompany.apply(city, company)
			FoundingLoad.apply(city, load_id)
			var told: Dictionary = FoundingLoad.get_first_store(load_id, company)
			for good: String in ["food", "wood", "tools"]:
				_check(int(told[good]) == int(city.resources[good]), "%s with %s: told %d %s, has %d" % [company.get("kind", "no company"), load_id, int(told[good]), good, int(city.resources[good])])

# What the trades screen says a prepared family starts at is what it starts at.
func test_trades() -> void:
	for trade: String in FoundingPreparation.TRADES:
		var city: City = make_town()
		var family: Household = city.households[0]
		var told: Dictionary = FoundingPreparation.get_outlook(family, trade, true)
		var alone: Dictionary = FoundingPreparation.get_outlook(family, trade, false)
		FoundingPreparation.apply(city, {family.id: trade})
		_check(is_equal_approx(float(family.proficiency[trade]), float(told["level"])), "%s: the skill told is the skill given" % trade)
		_check(is_equal_approx(float(told["first_output"]), 1.0) and float(alone["first_output"]) <= 1.0, "%s: prepared starts at a full day" % trade)
		_check(int(told["fit_percent"]) == int(alone["fit_percent"]), "%s: preparing doesn't change what a family is called to" % trade)

func test_site_reasons() -> void:
	for reason: String in [FoundingSiteHelper.REASON_RIVER, FoundingSiteHelper.REASON_WATER, FoundingSiteHelper.REASON_MOUNTAIN, FoundingSiteHelper.REASON_FOREST, FoundingSiteHelper.REASON_RESOURCE, FoundingSiteHelper.REASON_OCCUPIED, FoundingSiteHelper.REASON_TOO_CLOSE_NEUTRAL, FoundingSiteHelper.REASON_TOO_CLOSE_TOWN, FoundingSiteHelper.REASON_FROZEN, FoundingSiteHelper.REASON_OUTSIDE_REGION]:
		_check(FoundingSiteHelper.EXPLAINED.has(reason), "a reason is explained: " + reason)

func test_first_year() -> void:
	var city: City = make_town()
	WholeWorld.turn_on(city) if not WholeWorld.is_on(city) else null
	if not WholeWorld.is_on(city):
		_check(SidebarFirstYear.get_blocks(city).is_empty(), "no list without the whole world")
		return
	var blocks: Array = SidebarFirstYear.get_blocks(city)
	_check(blocks.size() == 2, "the first morning has the list")
	var ids: Array = (blocks[1]["items"] as Array).map(func(item: Dictionary) -> String: return str(item["id"]))
	for id: String in ["first_promises", "first_food", "first_homes", "first_winter"]:
		_check(ids.has(id), "from the first morning it names " + id)
	_check(SidebarFirstYear.count_unhoused(city) == city.households.size(), "founders have no houses yet")
	var laid: Dictionary = SidebarPainter.new().layout(blocks, 12.0, 60.0, 340.0, {"first_food": true, "first_promises": true})
	var hits: Array = (laid["prims"] as Array).filter(func(prim: Dictionary) -> bool: return str(prim["p"]) == "hit" and str((prim["action"] as Dictionary).get("action", "")) == "toggle_expand")
	_check(hits.size() == ids.size(), "each opens on a click")
	for prim: Dictionary in laid["prims"]:
		if prim.has("rect"):
			_check((prim["rect"] as Rect2).position.x >= 11.0 and (prim["rect"] as Rect2).end.x <= 353.0, "nothing hangs out of the panel")
	city.construction.day = Calendar.DAYS_PER_YEAR + 1
	_check(SidebarFirstYear.get_blocks(city).is_empty(), "it is gone after the first year")

func test_faces() -> void:
	var city: City = make_town()
	for household: Household in city.households:
		var face: String = FamilyFaces.get_town_face(city, household)
		_check(face == FamilyFaces.get_town_face(city, household), "a family keeps its face")
		_check(UiKit.get_art("face_" + face.trim_suffix(FamilyFaces.MIRRORED)) != null, "there is an engraving of " + face)
	# No two founders look alike in any charter: of an age, never; across ages, a borrowed face may meet its owner only
	# where five or more of the six are men, or women.
	var distinct: int = 0
	for seed_value: int in range(40):
		city.founding_seed = seed_value
		var dealt: Dictionary = {}
		for household: Household in city.households:
			var woman: bool = FamilyFaces.is_drawn_as_woman(FamilyNames.get_head(city, household))
			var kind: String = "%s %s" % ["woman" if woman else "man", FamilyFaces.get_age(household)]
			if not dealt.has(kind):
				dealt[kind] = []
			(dealt[kind] as Array).append(FamilyFaces.get_town_face(city, household))
		var all: Array = dealt.values().reduce(func(sum: Array, some: Array) -> Array: return sum + some, [])
		if all.size() == 6 and not range(6).any(func(at: int) -> bool: return all.count(all[at]) > 1):
			distinct += 1
		for kind: String in dealt:
			for face: String in dealt[kind]:
				_check((dealt[kind] as Array).count(face) == 1, "two founders share a face in world %d: %s" % [seed_value, dealt])
	_check(distinct >= 32, "and in most charters all six look different (%d of 40)" % distinct)

# Every page counts the promises the same way, and none calls one kept before the year is judged.
func test_promises_agree() -> void:
	var city: City = make_town()
	if not TownCharter.is_on(city):
		TownCharter.turn_on(city)
	for id: String in ["open_gate", "full_store", "own_roof"]:
		TownCharter.choose(city, id)
	city.construction.day = 30
	TownCharter.swear(city)
	city.resources["food"] = 0
	_check(TownCharter.get_states(city) == [TownCharter.HOLDING, TownCharter.WAITING, TownCharter.SLIPPING], "one holds, one waits for spring, one slips: %s" % [TownCharter.get_states(city)])
	var item: Dictionary = SidebarFirstYear.get_promises(city)
	_check(str(item["line"]) == "1 of 3 promises holding so far, 1 settled in spring", "the first page says so: %s" % [item["line"]])
	_check(TownCharter.describe_standing(city).contains(TownCharter.count_states(city)) and not TownCharter.describe_standing(city).contains("kept"), "and so does the charter's line: %s" % TownCharter.describe_standing(city))

# The wood a town needs is counted to this winter's end while it is winter, so it falls by the day and doesn't leap.
func test_wood_need() -> void:
	var city: City = ConstructionTest.make_city()
	WholeWorld.turn_on(city)
	city.construction.day = Calendar.DAYS_PER_YEAR * 3 / 4 - 2
	var before: Dictionary = SidebarOverviewPage.get_wood_ahead(city)
	city.construction.day += 3
	var after: Dictionary = SidebarOverviewPage.get_wood_ahead(city)
	_check(not bool(before["here"]) and bool(after["here"]), "winter has come between the two")
	_check(float(before["need"]) > 0.0 and float(after["need"]) <= float(before["need"]), "and the need has not leapt: %d, then %d" % [before["need"], after["need"]])
	_check(is_equal_approx(float(after["hearths"]) + float(after["building"]) + float(after["work"]), float(after["need"])), "its parts make the whole")
	_check(SidebarOverviewPage.describe_wood_need(after).begins_with("Needed to this winter's end: about "), SidebarOverviewPage.describe_wood_need(after))

# A name's place depends on the river alone, and a nearer view keeps the places of a farther one.
func test_river_names() -> void:
	var points: PackedVector2Array = []
	for step: int in range(400):
		points.append(Vector2(step, 12.0 * sin(step * 0.07)))
	var layer: RegionWorldLabelLayer = RegionWorldLabelLayer.new()
	var line: RegionalTerrain.Polyline = RegionalTerrain.Polyline.new()
	line.points = points
	var near: Array[Vector3] = layer.get_river_places(line, 2.0)
	var far: Array[Vector3] = layer.get_river_places(line, 0.5)
	_check(near.size() > far.size() and not far.is_empty(), "more names nearer in (%d, %d)" % [near.size(), far.size()])
	for place: Vector3 in far:
		_check(near.has(place), "a name stays put as the view closes")
	_check(near == layer.get_river_places(line, 2.0), "and on coming back")
	layer.free()

func test_hand_over() -> void:
	for step: int in range(21):
		var at: float = 3.0 * step / 20.0
		var going: float = TownSound.get_swell(57.0 + at, 60.0, 3.0, 3.0)
		var coming: float = TownSound.get_swell(at, 60.0, 3.0, 3.0)
		_check(absf(going * going + coming * coming - 1.0) < 0.001, "two loops cross at one loudness")

# --- The charter's sheet ----------------------------------------------------

func run_sheet() -> void:
	root.size = Vector2i(1280, 720)
	var sheet: Sheet = Sheet.new()
	sheet.city = make_town()
	root.add_child(sheet)
	await redraw(sheet)
	_check(sheet.window.action_options.is_empty(), "nothing to press while it is closed")
	sheet.window.open()
	await redraw(sheet)
	var offers: Array = TownCharter.get_offers(sheet.city)
	_check(pick(sheet, "choose").size() == offers.size() and offers.size() >= 4, "every promise can be taken")
	_check(pick(sheet, "swear").is_empty(), "nothing to seal yet")
	_check(sheet.window.rect.end.y <= 720.0 and sheet.window.rect.position.y >= 42.0, "it fits a low window")
	for index: int in range(EconomyBalance.CHARTER_LEAST):
		press(sheet, pick(sheet, "choose")[index])
		await redraw(sheet)
	_check(TownCharter.get_aims(sheet.city).size() == EconomyBalance.CHARTER_LEAST, "clicks take promises")
	press(sheet, pick(sheet, "choose")[EconomyBalance.CHARTER_LEAST])
	await redraw(sheet)
	_check(pick(sheet, "choose").size() == EconomyBalance.CHARTER_MOST_AT_FIRST, "with three taken, only those three answer a click")
	press(sheet, pick(sheet, "swear")[0])
	await redraw(sheet)
	_check(TownCharter.is_sworn(sheet.city), "the seal swears them")
	_check(pick(sheet, "choose").is_empty() and pick(sheet, "swear").is_empty() and sheet.window.is_open(), "sworn, it is only read")
	var voices: Dictionary = CharterWindow.get_voices(sheet.city, offers)
	for id: String in offers:
		_check(voices[id] == null or TownCharter.get_feeling(voices[id], id) > 0.0, "whoever speaks for a promise holds to it")
	sheet.free()
	if failure_count > 0:
		push_error("Opening validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Opening validation passed.")
	quit()

func redraw(sheet: Sheet) -> void:
	sheet.queue_redraw()
	await process_frame
	await process_frame

func pick(sheet: Sheet, what: String) -> Array:
	return sheet.window.action_options.filter(func(option: Dictionary) -> bool: return str(option.get("do", "")) == what and str(option["action"]) == "charter")

# As a click lands: at a point, not on an entry.
func press(sheet: Sheet, option: Dictionary) -> void:
	TownCharter.act(sheet.city, sheet.window.get_action_at((option["rect"] as Rect2).get_center()))

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
