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
const WOODCUTTER_AT: Vector2i = Vector2i(36, 34)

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
	test_every_commons_kind_where_it_applies()
	test_a_watch_post_goes_out_toward_the_edge()
	test_builders_go_to_the_commission_first()
	test_direct_placement_retires_with_the_switch()
	test_opening_land_clears_woods_for_the_work()
	test_opening_land_leaves_what_it_must()
	test_a_save_mid_opening_plays_on()
	test_a_plan_button_becomes_an_ask()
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
	# C2b: a family may ask for a commons at a council (food lies in the open here); unanswered, it
	# lapses and changes nothing but the petitions' own records.
	_check(int(with.petition_counts.get("commons:lapsed", 0)) >= 1 and without.petition_counts.get("commons:lapsed", 0) == 0, "the town with commissions was asked for a commons, which lapsed: %s" % str(with.petition_counts))
	var a: Dictionary = capture(with)
	var b: Dictionary = capture(without)
	for data: Dictionary in [a, b]:
		for field: String in ["commissions_enabled", "petitions", "petition_next_id", "petition_counts", "petition_recent", "decisions_opened"]:
			(data["fields"] as Dictionary).erase(field)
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
		_check(str(action["action"]) == "commission" and str(button["text"]).ends_with("(%s)" % TownPetitions.plural(count, "site", "sites")) and bool(button["enabled"]) == (count > 0), "each says its clear sites and lights its area: %s" % str(button))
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

# --- C2b -----------------------------------------------------------------------------------------

# The storehouse and the watch post anywhere commissions are on; the well only where water costs time
# (urb1_water), the meeting hall only under standing policies. Each has its card on the Planning page.
func test_every_commons_kind_where_it_applies() -> void:
	var plain: City = town()
	days(plain, 2)
	var plain_works: Array[String] = [STOREHOUSE, Building.BUILDING_WATCH_POST]
	_check(TownCommissions.get_works(plain) == plain_works, "a plain town commissions the storehouse and the watch post: %s" % str(TownCommissions.get_works(plain)))
	_check(TownCommissions.commission(plain, Building.BUILDING_WELL, TownCommissions.HOMES).is_empty() and TownCommissions.commission(plain, Building.BUILDING_MEETING_HALL, TownCommissions.HOMES).is_empty(), "no well without urb1_water, no hall without policies")
	var full: City = town()
	full.set_meta(TownWater.META, true)
	full.set_meta("pol1a_policies", true)
	days(full, 2)
	_check(TownCommissions.get_works(full) == TownCommissions.WORKS, "with water and policies, all four: %s" % str(TownCommissions.get_works(full)))
	var blocks: Array = SidebarPlanningPage.build({"city": full, "tool": "", "placing": false})
	for title: String in ["Storehouse", "Well", "Watch Post", "Meeting Hall"]:
		var card: Dictionary = find_card(blocks, title, "commission")
		_check(not card.is_empty() and (card["buttons"] as Array).size() == TownCommissions.AREAS.size(), "a commission card for the %s" % title)
	var hall: Dictionary = TownCommissions.commission(full, Building.BUILDING_MEETING_HALL, TownCommissions.HEART)
	_check(not hall.is_empty() and until_sited(full, hall) == 1, "a hall is sited the next day: %s" % str(hall))
	_check(str(hall["note"]).contains("from the stockpile") and str(hall["note"]).contains("a mean"), "with the hall's reasons: %s" % str(hall["note"]))
	var project: ConstructionProject = full.construction.get_project(int(hall["project"]))
	_check(project != null and project.claimant_household_id < 0 and project.requested_by == ConstructionProject.REQUESTED_BY_TOWN, "nobody claims the hall; it is the town's")

func test_a_watch_post_goes_out_toward_the_edge() -> void:
	var city: City = town()
	days(city, 2)
	var record: Dictionary = TownCommissions.commission(city, Building.BUILDING_WATCH_POST, TownCommissions.ANYWHERE)
	_check(until_sited(city, record) == 1, "a watch post is sited the next day: %s" % str(record))
	var heart: Vector2i = TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)
	var out: float = Vector2(record["site"]).distance_to(Vector2(heart))
	_check(out >= EconomyBalance.COMMISSION_EDGE_NEAR, "out toward the edge, away from the stockpile: %.1f tiles" % out)
	_check(str(record["note"]).contains("out from the stockpile"), "and says so: %s" % str(record["note"]))
	var context: Dictionary = TownCommissions.get_context(city, Building.BUILDING_WATCH_POST)
	var sight: int = TownCommissions.count_homes_near(record["site"], context, EconomyBalance.WATCH_SITE_SIGHT)
	_check(sight > 0 and str(record["note"]).contains("in sight of"), "within sight of the homes: %d" % sight)
	var again: Dictionary = TownCommissions.choose_site(city, Building.BUILDING_WATCH_POST, TownCommissions.get_area(city, TownCommissions.ANYWHERE), TownCommissions.ANYWHERE)
	_check((again["tile"] as Vector2i) != (record["site"] as Vector2i), "a second one would go elsewhere (the first is taken)")

# Director, after C2a's measure: a commissioned commons gets the free builders before a family's own
# project when both wait, and what the family's project gave up is on the record. With the switch off
# the queue keeps its order.
func test_builders_go_to_the_commission_first() -> void:
	for on: bool in [true, false]:
		var city: City = town(on)
		days(city, 2)
		var free: Array[Household] = city.construction.get_free_families()
		_check(not free.is_empty(), "a family with no holding to build")
		if free.is_empty():
			return
		var builder: Household = free[0]
		var family_site: Vector2i = TownPetitions.find_site(city, "farm")
		var own: ConstructionProject = city.construction.request_building("farm", family_site, ConstructionProject.REQUESTED_BY_HOUSEHOLD, builder.id, builder.id)
		_check(own != null, "a family plans its own farm")
		var commons: ConstructionProject = null
		var record: Dictionary = {}
		if on:
			record = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HOMES)
			until_sited(city, record)
			commons = city.construction.get_project(int(record["project"]))
		else:
			# Off, the same storehouse planned by the town after the farm.
			commons = city.construction.request_building(STOREHOUSE, TownPetitions.find_site(city, STOREHOUSE), ConstructionProject.REQUESTED_BY_TOWN)
			days(city, 1)
		if own == null or commons == null:
			return
		_check(city.construction.projects.find(own) < city.construction.projects.find(commons), "the family's farm is first in the queue")
		# One free builder today, and no spare time: the family whose farm it is.
		for household: Household in city.households:
			if household != builder:
				household.labor_capacity = 0
		city.construction.advance_day()
		if on:
			_check(commons.crew_household_ids == [builder.id] and own.crew_household_ids.is_empty() and own.blocked_reason == "no builders free", "on, the commission takes the one builder and the farm waits: %s / %s" % [str(commons.crew_household_ids), str(own.crew_household_ids)])
			_check(int(record["first_days"]) == 1 and int(record["first_builders"]) == 1 and int(record["families_waited"]) == 1 and int(record["others_waited"]) == 0, "and the record says what the family's building gave up: %s" % str(record))
		else:
			_check(own.crew_household_ids == [builder.id] and commons.crew_household_ids.is_empty(), "off, the queue's order holds: the farm gets its builder: %s %s / %s %s; builder %d aw %d; queue %s" % [str(own.crew_household_ids), own.blocked_reason, str(commons.crew_household_ids), commons.blocked_reason, builder.id, builder.assigned_workers, str(city.construction.projects.map(func(p: ConstructionProject) -> String: return "%s:%d" % [p.building_type, p.claimant_household_id]))])

# Brief C2, "What happens to direct placement": with the switch on the Planning page has no rows for the
# storehouse, watch post, well and hall and no "Commission a building" expander; roads stay. Off, or with
# the comparison meta c2_direct_placement, they are as before.
func test_direct_placement_retires_with_the_switch() -> void:
	for arm: String in ["on", "off", "direct"]:
		var city: City = town(arm != "off")
		city.set_meta(TownWater.META, true)
		city.set_meta("pol1a_policies", true)
		if arm == "direct":
			city.set_meta(TownCommissions.DIRECT_PLACEMENT_META, true)
		days(city, 2)
		var blocks: Array = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
		var retired: bool = arm == "on"
		for tool: String in TownCommissions.RETIRED_TOOLS:
			_check(has_tool(blocks, tool) != retired and TownCommissions.is_retired_tool(city, tool) == retired, "%s: the %s row is %s" % [arm, tool, "gone" if retired else "there"])
		_check(has_tool(blocks, TownConstruction.ROAD), "%s: roads stay the player's" % arm)
		_check(has_expander(blocks, "planning_commission") != retired, "%s: the optional commission expander is %s" % [arm, "gone" if retired else "there"])
		_check(not TownCommissions.is_retired_tool(city, TownConstruction.ROAD) and not TownCommissions.is_retired_tool(city, TownConstruction.PLOT) and not TownCommissions.is_retired_tool(city, TownWoodland.CLEAR), "%s: roads, plots and the woods stay the player's" % arm)
		for tool: String in [Building.BUILDING_FARM, Building.BUILDING_HOUSE, "forager_garden", Building.BUILDING_HERDER]:
			_check(TownCommissions.is_retired_tool(city, tool) == retired, "%s: a family's %s is %s" % [arm, tool, "the family's to build" if retired else "still placed by a tool"])
		_check(BuildMenuHelper.get_tools(city).any(func(entry: Dictionary) -> bool: return str(entry["id"]) == Building.BUILDING_FARM) != retired, "%s: the catalog %s a farm" % [arm, "drops" if retired else "lists"])
		# The domain API is untouched: petitions, families and tests still request these.
		_check(city.construction.request_building(STOREHOUSE, TownPetitions.find_site(city, STOREHOUSE)) != null, "%s: TownConstruction still takes a storehouse request" % arm)

# C2c. The heart all woods but for what stands there, with a woodcutter to fell them.
func wooded_heart(city: City) -> PackedByteArray:
	var area: PackedByteArray = TownCommissions.get_area(city, TownCommissions.HEART)
	var width: int = city.logistics.map_size().x
	for index in range(area.size()):
		var data: Dictionary = city.local_map[index / width][index % width]
		if area[index] == 1 and data["occupied"] != true and data["type"] == "ground" and data.get("has_road", false) != true:
			data["has_trees"] = true
	city.woodland.forget_frontier()
	city.woodland.land_version += 1
	city.logistics.mark_layout_changed()
	city.logistics.ensure_ready()
	return area

func test_opening_land_clears_woods_for_the_work() -> void:
	var city: City = town()
	place(city, Building.new(-1, Building.BUILDING_WOODCUTTER, WOODCUTTER_AT, city.construction.get_size(Building.BUILDING_WOODCUTTER)), city.households[1])
	days(city, 2)
	var area: PackedByteArray = wooded_heart(city)
	_check(TownCommissions.get_sites(city, STOREHOUSE, area).is_empty(), "setup: the heart is all woods")
	var to_fell: int = TownLandOpening.count_offer(city, STOREHOUSE, TownCommissions.HEART)
	_check(to_fell > 0, "its land can be opened: %d" % to_fell)
	var page: Array = SidebarPlanningPage.build({"city": city, "tool": "", "placing": false})
	var row: Dictionary = find_card(page, "Storehouse", "commission")
	_check((row["buttons"] as Array).any(func(b: Dictionary) -> bool: return str(b["text"]) == "At the heart (fell %d)" % to_fell and bool(b["enabled"]) and bool(b["action"]["open"])), "the Planning page offers it: %s" % str(row["buttons"]))
	var marks: int = city.woodland.marked.size()
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
	days(city, 1)
	_check(str(record["state"]) == TownCommissions.WAITING and TownLandOpening.can_open(city, record), "commissioned without opening, it waits and can be opened: %s" % str(record))
	_check((TownCommissions.get_notices(city)[0]["buttons"] as Array).size() == 1, "the Overview's notice has the button")
	_check(TownLandOpening.open(city, int(record["id"])) == to_fell and city.woodland.marked.size() == marks + to_fell, "opening marks just that footprint's trees")
	_check(TownLandOpening.open(city, int(record["id"])) == 0 and not TownLandOpening.can_open(city, record), "and only once")
	_check(str(TownCommissions.get_card(city, record)["lines"][2]).begins_with("Opening the land: 0 of %d" % to_fell), "the card tells how it goes: %s" % str(TownCommissions.get_card(city, record)["lines"]))
	var sited: int = until_sited(city, record, 120)
	_check(sited > 0 and str(record["state"]) == TownCommissions.BUILDING, "once the trees are down a family sites it: day %d, %s" % [sited, str(record)])
	_check(TownCommissions.in_area(city, area, record["site"]) and not TownLandOpening.is_opening(record), "inside the area, and the opening is over")

func test_opening_land_leaves_what_it_must() -> void:
	var city: City = town()
	days(city, 2)
	var area: PackedByteArray = wooded_heart(city)
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
	days(city, 1)
	var marks: Dictionary = city.woodland.marked.duplicate()
	_check(TownLandOpening.open(city, int(record["id"])) > 0, "setup: opened")
	_check(str(TownCommissions.get_card(city, record)["lines"][2]).contains("needs a working woodcutter"), "with no woodcutter the card says what it waits for: %s" % str(TownCommissions.get_card(city, record)["lines"]))
	TownCommissions.withdraw(city, int(record["id"]))
	_check(city.woodland.marked == marks, "withdrawn, the marks it made come off")
	# Woods the player keeps are never opened; nor water, nor ground built on.
	var width: int = city.logistics.map_size().x
	for index in range(area.size()):
		var tile: Vector2i = Vector2i(index % width, index / width)
		if city.woodland.is_wooded(tile):
			city.woodland.protected[tile] = true
	_check(TownLandOpening.find(city, STOREHOUSE, area, Vector2i(20, 20)).is_empty() and TownLandOpening.count_offer(city, STOREHOUSE, TownCommissions.HEART) == 0, "kept woods are never opened")
	city.woodland.protected.clear()
	for index in range(area.size()):
		(city.local_map[index / width][index % width] as Dictionary)["type"] = "rough"
	_check(TownLandOpening.find(city, STOREHOUSE, area, Vector2i(20, 20)).is_empty(), "nor hill ground")

func test_a_save_mid_opening_plays_on() -> void:
	var city: City = town()
	place(city, Building.new(-1, Building.BUILDING_WOODCUTTER, WOODCUTTER_AT, city.construction.get_size(Building.BUILDING_WOODCUTTER)), city.households[1])
	days(city, 2)
	wooded_heart(city)
	var record: Dictionary = TownCommissions.commission(city, STOREHOUSE, TownCommissions.HEART)
	days(city, 1)
	_check(TownLandOpening.open(city, int(record["id"])) > 0, "setup: opened")
	days(city, 1)
	_check(TownLandOpening.is_opening(record), "setup: still clearing when saved")
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(capture(city))))
	loaded.set_meta("economy_no_proficiency_effects", true)
	days(city, 90)
	days(loaded, 90)
	_check(str(record["state"]) != TownCommissions.WAITING, "the original was sited: %s" % str(record))
	_check(capture(loaded) == capture(city), "saved while the trees come down, it plays on as the original")

func test_a_plan_button_becomes_an_ask() -> void:
	for on: bool in [true, false]:
		var city: City = town(on)
		days(city, 1)
		var blocks: Array = [{"kind": "card", "buttons": [{"text": "Plan a farm (2)", "action": {"action": "select_tool", "tool": Building.BUILDING_FARM}}, {"text": "Keep woods (V)", "action": {"action": "select_tool", "tool": TownWoodland.PROTECT}}]}]
		if TownCommissions.retires_placement(city):
			SidebarOverviewPage.ask_instead_of_placing(city, blocks)
		var buttons: Array = blocks[0]["buttons"]
		_check(buttons.size() == 2 and str(buttons[0]["action"]["action"]) == ("make_appeal" if on else "select_tool") and str(buttons[1]["action"]["tool"]) == TownWoodland.PROTECT, "%s: planning a farm is %s, and the woods stay: %s" % ["on" if on else "off", "asking for food" if on else "as before", str(buttons)])

# --- Helpers -------------------------------------------------------------------------------------

func has_tool(blocks: Array, tool: String) -> bool:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander" and has_tool(block["blocks"], tool):
			return true
		var action: Dictionary = block.get("action", {})
		if str(action.get("action", "")) == "select_tool" and str(action.get("tool", "")) == tool:
			return true
	return false

func has_expander(blocks: Array, id: String) -> bool:
	return blocks.any(func(block: Dictionary) -> bool: return str(block.get("kind", "")) == "expander" and str(block.get("id", "")) == id)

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
