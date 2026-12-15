extends SceneTree

# Commissioned commons, C2a (TownCommissions; docs/COMMISSIONING_BRIEF.md): with the switch off a town
# plays and saves exactly as before, and nothing the player sees changes it; on, the player names the
# storehouse and an area, never a tile; the next day a family sites it inside the area, the same tile
# and family for the same town, on clear ground only; the project is the town's, paid from the stores
# and raised by the existing crews; a save made while it waits or while it is built plays on as the
# original and never re-picks the site; an area with no clear ground keeps the commission open and
# says so; at most two are open; an old save with a player-placed storehouse loads and finishes it;
# and the one card says who sited it, where, why, the cost, the helpers and the days.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const STOREHOUSE: String = Building.BUILDING_STOREHOUSE
const HOMES_AT: Array[Vector2i] = [Vector2i(24, 26), Vector2i(26, 26), Vector2i(24, 28), Vector2i(26, 28)]
const FARM_AT: Vector2i = Vector2i(24, 4)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_changes_nothing()
	test_on_but_unused_plays_as_off()
	test_a_commission_is_sited_inside_its_area()
	test_the_same_town_sites_it_the_same_way()
	test_families_build_it_through_the_pipeline()
	test_a_save_mid_build_keeps_the_site()
	test_a_save_before_siting_plays_on()
	test_no_clear_ground_keeps_it_open()
	test_at_most_two_open()
	test_the_card()
	test_the_planning_page_and_the_lens()
	test_an_old_save_finishes_its_storehouse()
	if failure_count > 0:
		push_error("Town commissions validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town commissions validation passed.")
	quit()

# A families-lead town with four homes and a farm, the switch on or off.
func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta("economy_no_proficiency_effects", true)
	if on:
		city.set_meta(TownCommissions.META, true)
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	city.logistics.ensure_ready()
	for index in range(HOMES_AT.size()):
		place(city, Building.new(-1, Building.BUILDING_HOUSE, HOMES_AT[index], Vector2i.ONE), city.households[index])
	place(city, Building.new(-1, Building.BUILDING_FARM, FARM_AT, city.construction.get_size(Building.BUILDING_FARM)), city.households[0])
	city.logistics.ensure_ready()
	return city

func place(city: City, building: Building, household: Household) -> void:
	city.add_building(building, household)
	city.construction.set_occupied(TownLogistics.footprint(building.tile, building.size), true)

func days(city: City, count: int) -> void:
	for _day in range(count):
		city.tick()
		if city.construction.day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()

# Days until the commission is sited (or -1 within `limit`).
func until_sited(city: City, record: Dictionary, limit: int = 3) -> int:
	for day in range(1, limit + 1):
		days(city, 1)
		if str(record["state"]) != TownCommissions.WAITING:
			return day
	return -1

func capture(city: City) -> Dictionary:
	city.logistics.ensure_ready()
	return GameState.capture_city(city)

# --- Tests ---------------------------------------------------------------------------------------

# Off: nothing can be commissioned, the pages and the day's call leave the town as it was, and the
# Planning page offers nothing new.
func test_off_changes_nothing() -> void:
	var city: City = town(false)
	days(city, 10)
	var before: Dictionary = capture(city)
	var planning: Array = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	SidebarOverviewPage.build({"city": city})
	TownCommissions.advance_day(city)
	var refused: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	var after: Dictionary = capture(city)
	_check(refused.is_empty() and city.commissions.is_empty() and not TownCommissions.is_on(city), "off, nothing can be commissioned: %s" % str(city.commissions))
	_check(before == after, "off, the pages and the day's call change nothing in the saved town")
	_check(not has_heading(planning, "Commission a common work"), "off, the Planning page offers no commission")
	_check(not city.commissions_enabled, "and the switch stays off")
	var council: Array[Dictionary] = council_cards(city)
	_check(not council.is_empty() and not has_button(council[0]["buttons"], "Commission a common work"), "off, the council card offers no commission")

# On, with nothing commissioned: the town plays field for field as one with the switch off, pages built
# on the way included.
func test_on_but_unused_plays_as_off() -> void:
	var with: City = town(true)
	var without: City = town(false)
	for day in range(1, 151):
		for city: City in [with, without]:
			days(city, 1)
		if day % 25 == 0:
			SidebarPlanningPage.build({"city": with, "tool": "", "placing": false})
			SidebarOverviewPage.build({"city": with})
	_check(with.commissions_enabled and not without.commissions_enabled, "the switch is noted in the town that has it")
	var a: Dictionary = capture(with)
	(a["fields"] as Dictionary).erase("commissions_enabled")
	var b: Dictionary = capture(without)
	(b["fields"] as Dictionary).erase("commissions_enabled")
	_check(a == b, "and both play exactly the same")

func test_a_commission_is_sited_inside_its_area() -> void:
	var city: City = town()
	days(city, 2)
	var wood: int = int(city.resources["wood"])
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	_check(not record.is_empty() and str(record["state"]) == TownCommissions.WAITING and str(record["source"]) == TownCommissions.SOURCE_PLAYER, "a commission is recorded, waiting: %s" % str(record))
	_check(int(city.resources["wood"]) == wood and city.construction.projects.all(func(p: ConstructionProject) -> bool: return p.building_type != STOREHOUSE), "nothing is taken or planned at commissioning")
	_check(until_sited(city, record) == 1, "a family sites it the next day: %s" % str(record))
	var site: Vector2i = record["site"]
	var area: PackedByteArray = TownCommissions.get_area(city, TownCommissions.HOMES)
	_check(TownCommissions.in_area(city, area, site), "inside its area: %s" % str(site))
	var nearest_home: float = INF
	for home: Vector2i in HOMES_AT:
		nearest_home = minf(nearest_home, Vector2(site).distance_to(Vector2(home)))
	_check(nearest_home <= EconomyBalance.COMMISSION_HOMES_RADIUS + 0.01, "within reach of a home: %.1f" % nearest_home)
	for tile: Vector2i in TownLogistics.footprint(site, city.construction.get_size(STOREHOUSE)):
		var data: Dictionary = city.local_map[tile.y][tile.x]
		_check(data["type"] == "ground" and data["has_trees"] != true and data.get("has_road", false) != true, "on open ground, never water, rock, trees or road: %s" % str(tile))
	var siter: Household = city.get_household_by_id(int(record["siter"]))
	_check(siter != null and siter.residence_building_id >= 0 and TownCommissions.in_area(city, area, city.logistics.get_home_tile(siter)), "sited by a family with a home in the area")
	_check(siter != null and siter.initiative_note.contains("storehouse"), "which notes its choice: %s" % (siter.initiative_note if siter != null else ""))
	_check(str(record["note"]).contains("tiles from the stockpile") and str(record["note"]).contains("beside"), "with its reasons: %s" % str(record["note"]))

func test_the_same_town_sites_it_the_same_way() -> void:
	var picks: Array = []
	for run in range(2):
		var city: City = town()
		days(city, 5)
		var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
		until_sited(city, record)
		picks.append([record["site"], record["siter"], record["note"]])
	_check(picks[0] == picks[1], "the same town twice sites it on the same tile, by the same family, for the same reasons: %s" % str(picks))
	_check((picks[0][0] as Vector2i).x >= 0, "and does site it")

func test_families_build_it_through_the_pipeline() -> void:
	var city: City = town()
	days(city, 2)
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	until_sited(city, record)
	var project: ConstructionProject = city.construction.get_project(int(record["project"]))
	_check(project != null, "the siting is a project")
	if project == null:
		return
	var siter: Household = city.get_household_by_id(int(record["siter"]))
	var standing: float = siter.standing + siter.standing_progress
	var acts: int = siter.civic_acts
	_check(project.requested_by == ConstructionProject.REQUESTED_BY_TOWN and project.requester_household_id == siter.id and project.funded_by == ConstructionProject.FUNDED_BY_TOWN_STORES, "requested by the town, the siting family named, paid from the stores")
	_check(project.commission_id == int(record["id"]) and project.site_note == str(record["note"]) and project.tile == record["site"], "and it carries its commission and the siting family's reasons")
	_check(project.materials_needed == EconomyBalance.get_build_cost(STOREHOUSE, str(record["material"])) and project.work_required == EconomyBalance.get_build_work_days(STOREHOUSE, str(record["material"])), "at the existing cost and work")
	_check(ConstructionDisplayHelper.get_requester_text(city, project).contains("sited by " + city.get_household_label(siter.id)), "the site's card says who asked and who sited it: %s" % ConstructionDisplayHelper.get_requester_text(city, project))
	var built: int = ConstructionTest.run_until_built(city, project, 300)
	_check(built > 0, "families build it")
	var standing_here: Array = city.buildings.filter(func(b: Building) -> bool: return b.type == STOREHOUSE and b.tile == record["site"])
	_check(standing_here.size() == 1, "and it stands where the family sited it")
	_check(not standing_here.is_empty() and (standing_here[0] as Building).funded.has("wood"), "its timber came from the stores: %s" % str((standing_here[0] as Building).funded if not standing_here.is_empty() else {}))
	_check(str(record["state"]) == TownCommissions.DONE and int(record["closed_day"]) == city.construction.day, "the commission closes the day it is finished: %s" % str(record))
	_check(not (record["helpers"] as Array).is_empty(), "with the families who helped: %s" % str(record["helpers"]))
	_check(siter.standing + siter.standing_progress > standing and siter.civic_acts == acts + 1, "the siting family is honoured for it")
	_check(TownCommissions.get_notices(city).size() == 1, "and the Overview gives notice of it")

func test_a_save_mid_build_keeps_the_site() -> void:
	var original: City = town()
	days(original, 2)
	var record: Dictionary = TownCommissions.commission(original, STOREHOUSE, TownCommissions.HOMES)
	until_sited(original, record)
	days(original, 2)
	var project: ConstructionProject = original.construction.get_project(int(record["project"]))
	_check(project != null and project.get_stage() != ConstructionProject.STAGE_DONE, "saved while it is built")
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.commissions_enabled and TownCommissions.is_on(loaded), "commissions come back on with the save")
	var loaded_record: Dictionary = TownCommissions.get_record(loaded, int(record["id"]))
	var loaded_project: ConstructionProject = loaded.construction.get_project(int(record["project"]))
	_check(loaded_record == record, "the commission comes back as it was")
	_check(loaded_project != null and loaded_project.tile == record["site"] and loaded_project.commission_id == int(record["id"]) and loaded_project.site_note == str(record["note"]), "its project keeps the site and the reasons")
	for city: City in [original, loaded]:
		days(city, 120)
	_check(str(TownCommissions.get_record(loaded, int(record["id"]))["site"]) == str(record["site"]) and loaded.buildings.filter(func(b: Building) -> bool: return b.type == STOREHOUSE).size() == 1, "nothing is sited again after the load")
	_check(capture(loaded) == capture(original), "and the loaded town plays on exactly as the original")

func test_a_save_before_siting_plays_on() -> void:
	var original: City = town()
	days(original, 3)
	TownCommissions.commission(original, STOREHOUSE, TownCommissions.EDGE)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	for city: City in [original, loaded]:
		days(city, 40)
	var a: Dictionary = original.commissions[0]
	var b: Dictionary = loaded.commissions[0]
	_check(str(a["state"]) != TownCommissions.WAITING and a["site"] == b["site"] and a["siter"] == b["siter"], "sited the same after a load: %s, %s" % [str(a["site"]), str(b["site"])])
	_check(capture(loaded) == capture(original), "and plays on exactly as the original")

func test_no_clear_ground_keeps_it_open() -> void:
	var city: City = town()
	days(city, 2)
	var area: PackedByteArray = TownCommissions.get_area(city, TownCommissions.HEART)
	var taken: Array[Vector2i] = []
	var width: int = city.logistics.map_size().x
	for index in range(area.size()):
		var tile: Vector2i = Vector2i(index % width, index / width)
		if area[index] == 1 and (city.local_map[tile.y][tile.x] as Dictionary)["occupied"] != true:
			taken.append(tile)
	city.construction.set_occupied(taken, true)
	_check(TownCommissions.get_sites(city, STOREHOUSE, area).is_empty(), "the heart holds no clear ground")
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
	var projects: int = city.construction.projects.size()
	days(city, 1)
	_check(str(record["state"]) == TownCommissions.WAITING and str(record["obstacle"]) == "no clear ground at the heart", "it stays open and says why: %s" % str(record))
	_check(city.construction.projects.size() == projects or city.construction.projects.all(func(p: ConstructionProject) -> bool: return p.commission_id < 0), "and nothing is planned")
	_check(TownCommissions.get_card(city, record)["lines"][2].begins_with("No clear ground at the heart"), "the card says so: %s" % str(TownCommissions.get_card(city, record)["lines"]))
	_check(TownCommissions.get_notices(city).size() == 1 and bool(TownCommissions.get_notices(city)[0]["waiting"]), "and the Overview gives notice")
	city.construction.set_occupied(taken, false)
	var sited: int = until_sited(city, record, EconomyBalance.COMMISSION_RETRY_DAYS + 1)
	_check(sited > 0 and sited <= EconomyBalance.COMMISSION_RETRY_DAYS, "once ground is clear a family sites it at its next look: %d" % sited)

func test_at_most_two_open() -> void:
	var city: City = town()
	days(city, 2)
	var first: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	var second: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.ANYWHERE)
	var third: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
	_check(not first.is_empty() and not second.is_empty() and third.is_empty(), "two open, the third refused")
	_check(TownCommissions.commission(city, "farm", TownCommissions.HOMES).is_empty() and TownCommissions.commission(city, STOREHOUSE, "nowhere").is_empty(), "only a common work, only a named area")
	_check(TownCommissions.withdraw(city, int(first["id"])) and str(first["state"]) == TownCommissions.WITHDRAWN, "one not yet sited can be withdrawn")
	_check(not TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART).is_empty(), "and then another can be made")
	until_sited(city, second)
	_check(not TownCommissions.withdraw(city, int(second["id"])), "a sited one is a project, not withdrawn")

func test_the_card() -> void:
	var city: City = town()
	days(city, 2)
	city.council_season = 0
	city.council_day = city.construction.day
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	_check(str(record["source"]) == TownCommissions.SOURCE_COUNCIL, "commissioned while the council sits, it is the council's")
	var waiting: String = TownCommissions.describe(city, record)
	_check(waiting.begins_with("Storehouse (commissioned by you at the spring council; area: among the homes).") and waiting.contains("Costs 8 wood, 8 family-days of building") and waiting.ends_with("Waiting for a family to site it."), "waiting: %s" % waiting)
	var council: Array[Dictionary] = council_cards(city)
	_check(not council.is_empty() and has_button(council[0]["buttons"], "Commission a common work"), "the council card offers a commission")
	_check(" ".join(council[0]["lines"]).contains("Commissioned: storehouse waiting to be sited."), "and lists what is commissioned: %s" % str(council[0]["lines"]))
	until_sited(city, record)
	var siter: String = city.get_household_label(int(record["siter"]))
	var building: String = TownCommissions.describe(city, record)
	_check(building.contains("Sited by %s, %s (8 wood, 8 family-days of building)." % [siter, record["note"]]), "sited: %s" % building)
	var project: ConstructionProject = city.construction.get_project(int(record["project"]))
	ConstructionTest.run_until_built(city, project, 300)
	var done: String = TownCommissions.describe(city, record)
	var helpers: int = (record["helpers"] as Array).size()
	var took: int = int(record["closed_day"]) - int(record["day"])
	_check(done.ends_with("%s helped. Done in %s (day %d)." % [TownPetitions.plural(helpers, "family", "families"), TownPetitions.plural(took, "day", "days"), int(record["closed_day"])]), "done: %s" % done)
	print("[C2A] card: " + done)

func test_the_planning_page_and_the_lens() -> void:
	var city: City = town()
	days(city, 2)
	var started: int = Time.get_ticks_usec()
	var blocks: Array = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	var first_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	var again_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	var chosen: Dictionary = TownCommissions.choose_site(city, STOREHOUSE, TownCommissions.get_area(city, TownCommissions.ANYWHERE), TownCommissions.ANYWHERE)
	print("[C2A] Planning page %.0f ms (counts read), %.0f ms (remembered); siting anywhere %.0f ms -> %s" % [first_ms, again_ms, (Time.get_ticks_usec() - started) / 1000.0, str(chosen["tile"])])
	_check(has_heading(blocks, "Commission a common work"), "on, the Planning page offers a commission")
	var card: Dictionary = find_card(blocks, "Storehouse", "commission")
	_check(not card.is_empty() and (card["buttons"] as Array).size() == TownCommissions.AREAS.size(), "the storehouse, with a button for each area: %s" % str(card.get("buttons", [])))
	for button: Dictionary in card.get("buttons", []):
		var action: Dictionary = button["action"]
		var count: int = TownCommissions.get_known_sites(city, STOREHOUSE, str(action["area"])).size()
		_check(str(action["action"]) == "commission" and str(button["text"]).ends_with("(%d)" % count) and bool(button["enabled"]) == (count > 0), "each says its clear sites and lights its area: %s" % str(button))
		var tiles: Dictionary = TownLenses.get_tiles(city, str(action["lens"]))
		var sites: int = tiles.values().filter(func(t: Dictionary) -> bool: return t["kind"] == "site").size()
		_check(not tiles.is_empty() and (count == 0) == (sites == 0), "the lens shows the area and its clear ground: %s" % str(action["lens"]))
	_check(TownLenses.get_summary(city, TownCommissions.get_lens(STOREHOUSE, TownCommissions.ANYWHERE)).contains("clear sites for a storehouse anywhere in the town"), "the lens's summary names the area")
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
	blocks = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	_check(not find_card(blocks, "Storehouse", "waiting").is_empty(), "a commission waiting to be sited is listed under it")
	until_sited(city, record)
	blocks = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	_check(not find_card(blocks, "Storehouse", "commissioned").is_empty(), "and, sited, its one card is in Underway")
	_check(has_heading(blocks, "Shared works"), "direct placement stays in C2a")

# A save from before commissions: the fields missing, a player-placed storehouse half built. It loads
# with commissions off and the storehouse is finished as before.
func test_an_old_save_finishes_its_storehouse() -> void:
	var city: City = town(false)
	days(city, 2)
	var site: Vector2i = TownPetitions.find_site(city, STOREHOUSE)
	var project: ConstructionProject = city.construction.request_building(STOREHOUSE, site)
	_check(project != null, "a player places a storehouse")
	days(city, 3)
	var data: Dictionary = GameState.capture_city(city)
	for field: String in ["commissions", "next_commission_id", "commissions_enabled"]:
		(data["fields"] as Dictionary).erase(field)
	for project_data: Dictionary in data["projects"]:
		project_data.erase("commission_id")
		project_data.erase("site_note")
	var loaded: City = GameState.restore_city(data)
	loaded.set_meta("economy_no_proficiency_effects", true)
	var again: ConstructionProject = loaded.construction.get_project(project.id)
	_check(not loaded.commissions_enabled and loaded.commissions.is_empty() and again != null and again.commission_id == -1 and again.requested_by == ConstructionProject.REQUESTED_BY_PLAYER, "it loads with commissions off and the player's storehouse as it was")
	_check(ConstructionTest.run_until_built(loaded, again, 300) > 0 and loaded.buildings.any(func(b: Building) -> bool: return b.type == STOREHOUSE and b.tile == site), "and the storehouse is finished")

# --- Helpers -------------------------------------------------------------------------------------

func council_cards(city: City) -> Array[Dictionary]:
	if city.council_day < 0:
		city.council_season = 0
		city.council_day = city.construction.day
	return TownPetitions.get_cards(city).filter(func(card: Dictionary) -> bool: return str(card["title"]).ends_with("council"))

func has_heading(blocks: Array, text: String) -> bool:
	return blocks.any(func(block: Dictionary) -> bool: return str(block.get("kind", "")) == "heading" and str(block.get("text", "")) == text)

func has_button(buttons: Array, text: String) -> bool:
	return buttons.any(func(button: Dictionary) -> bool: return str(button["text"]) == text)

func find_card(blocks: Array, title: String, tag: String) -> Dictionary:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander":
			var inner: Dictionary = find_card(block["blocks"], title, tag)
			if not inner.is_empty():
				return inner
		if str(block.get("kind", "")) == "card" and str(block.get("title", "")) == title and str(block.get("tag", "")) == tag:
			return block
	return {}

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
