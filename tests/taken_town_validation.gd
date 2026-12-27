extends SceneTree

# A town of the wide world taken under the player's hand (TakenTown, docs/LIVING_WORLD.md): every person the record
# counted is there and no one else, they believe what their people believe, the old town has homes and work, it lives,
# the world's own record follows it, and it saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0
var world: WorldMapData = null
var terrain: RegionalTerrain = null

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	world = WorldGenerator.build(61)
	terrain = RegionalTerrain.new(world)
	for people: int in [230, 3417, 46003]:
		check_people(people)
	check_it_lives()
	check_the_record()
	check_what_is_left_behind()
	print("taken_town_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

func make_seat() -> City:
	var seat: City = ConstructionTest.make_city()
	WholeWorld.turn_on(seat)
	seat.social.set_enabled(true)
	seat.influence.enabled = true
	TownCompact.set_preset(seat, EconomyBalance.DEFAULT_COMPACT_PRESET)
	seat.nation = {"id": 0, "name": "Testland"}
	return seat

func get_place(people: int, folk: Dictionary = {}) -> Dictionary:
	var home: WorldMapData.Settlement = world.settlements[3]
	if folk.is_empty():
		folk = {WorldPeoples.get_of_region(world, home.region_id): 1.0}
	return {"id": home.id, "name": home.name, "people": people, "food": 1.02, "craft": 0.3, "folk": folk, "counts": WorldPeoples.mix(world, folk), "port": home.is_port, "how": TakenTown.WON}

# As main.take_town finds its ground.
func get_site() -> Dictionary:
	var site: Vector2i = terrain.settlement_tile(world.settlements[3])
	var profile: SettlementSiteProfile = SettlementSiteProfile.analyze(Vector2(7, 7), terrain.extract_window(site - Vector2i(7, 7), Vector2i(15, 15)), 7)
	profile.climate = terrain.climate_at(site)
	return {"map": LocalCityMapGenerator.new(80, 60).generate_from_terrain(terrain, site, profile.climate), "profile": profile, "global": site}

func check_people(people: int) -> void:
	var place: Dictionary = get_place(people)
	var began: int = Time.get_ticks_msec()
	var town: City = TakenTown.make(make_seat(), place, Vector2(5, 5), 77, get_site(), 4)
	var took: int = Time.get_ticks_msec() - began
	check(TownQuarters.get_town_people(town) == people, "%d people: all of them, and no one else (%d; %d families in the old town, %d quarters, %d ms)" % [people, TownQuarters.get_town_people(town), town.households.size(), TownQuarters.get_list(town).size(), took])
	var housed: int = town.households.filter(func(h: Household) -> bool: return h.housing_status == Household.RESIDENCE_HOUSED).size()
	var working: int = town.buildings.filter(func(b: Building) -> bool: return b.is_production_building() and b.assigned_household_id >= 0).size()
	check(town.households.size() >= mini(EconomyBalance.QUARTER_CORE, people / 10) and housed * 10 >= town.households.size() * 9 and working * 3 >= town.households.size() * 2, "%d people: the old town has homes and work (%d families, %d housed, %d at work)" % [people, town.households.size(), housed, working])
	check(town.households.all(func(h: Household) -> bool: return h.total_population == 2 - (2 - h.working_adults) + h.get_total_child_count() or h.total_population == 2 + h.get_total_child_count()), "%d people: each family adds up" % people)
	var known: Array = WorldPeoples.get_people(world, (place["folk"] as Dictionary).keys()[0])["values"]
	var counts: Dictionary = {}
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		for value: String in cohort["values"]:
			counts[value] = int(counts.get(value, 0)) + int(cohort["values"][value])
	var share: float = float(counts.get(known[0], 0)) / float(maxi(1, TownQuarters.get_families(town)))
	check(share > 0.3, "%d people: many hold what their people are known for (%s, %d in a hundred)" % [people, known[0], roundi(share * 100.0)])
	check(TownSteward.is_kept(town) and Realm.get_bond(town) < 40.0, "%d people: someone keeps it, and it hasn't forgiven the war" % people)
	check(TownCharter.is_sworn(town) and TownCharter.get_aims(town).size() == EconomyBalance.CHARTER_LEAST, "%d people: it already knows what it is for" % people)
	check(town.get_food_days_stored() < 400.0, "%d people: its food is counted against all who eat it (%d days)" % [people, town.get_food_days_stored()])
	check(town.settlement.stage == {230: SettlementStage.VILLAGE, 3417: SettlementStage.TOWN, 46003: SettlementStage.CITY}[people], "%d people: it is called %s" % [people, SettlementStage.NAMES[town.settlement.stage]])

func check_it_lives() -> void:
	var town: City = TakenTown.make(make_seat(), get_place(3417), Vector2(5, 5), 77, get_site(), 4)
	var saved: PackedByteArray = var_to_bytes(GameState.capture_city(town))
	var ends: Array[String] = []
	for index: int in 2:
		var one: City = town if index == 0 else GameState.restore_city(bytes_to_var(saved))
		if index == 1:
			one.local_map = get_site()["map"]
		live(one, 360 if index == 0 else 5)
		ends.append("%d families, %d people, %d food" % [one.households.size(), TownQuarters.get_town_people(one), int(one.resources["food"])])
	check(TownQuarters.get_town_people(town) > 3417 * 0.85 and TownQuarters.get_town_people(town) < 3417 * 1.2, "a year on it is still a town (%s)" % ends[0])
	check(town.households.size() >= 16, "and so is its old town")
	var kept: City = GameState.restore_city(bytes_to_var(saved))
	check(TownQuarters.get_town_people(kept) == 3417 and TakenTown.get_id(kept) == 3, "saved, it is the same town")
	print("  loaded: %s" % ends[1])

func live(town: City, days: int) -> void:
	for day: int in days:
		town.tick()
		if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
			town.advance_household_lifecycle_month(0)

# A town that founded the nation, or married into a crown, and then left: a loaded game still knows both.
func check_what_is_left_behind() -> void:
	var home: WorldMapData = WorldGenerator.build(61)
	var places: Array[Dictionary] = []
	for index: int in 2:
		var city: City = make_seat()
		city.defense.front = {"since": 0, "from": index * 3, "year": 12, "region": home.settlements[index + 3].region_id, "region_name": "Here", "fates": {}, "help": {}, "kin": {"%d:1" % home.kingdoms.size(): 9 - index * 5}}
		places.append({"city": city, "position": Vector2.ZERO, "region": home.settlements[index + 3].region_id})
	var id: int = OwnNation.found(home, places, places[1]["city"], 6)
	var before: Dictionary = WorldWars.replay(home, 0, 11, TownFront.gather(places))
	check(int(TownFront.gather(places)["kin"].values()[0]) == 4, "a claim runs from the first of two weddings")
	TownFront.hand_over(places[1]["city"], places[0]["city"], true)
	var left: Array[Dictionary] = [places[0]]
	WorldWars._told = {}
	check(var_to_str(WorldWars.replay(home, 0, 11, TownFront.gather(left))["owners"]) == var_to_str(before["owners"]), "its leaving undoes nothing before that year")
	var loaded: WorldMapData = WorldGenerator.build(61)
	WorldWars._told = {}
	TownFront.redraw(loaded, left, 12)
	check(loaded.get_kingdom(id) != null and OwnNation.is_own(loaded.get_kingdom(id)), "a loaded world has the nation it founded")
	check(OwnNation.found(loaded, left, left[0]["city"], 12) == id, "and there is still only the one")

func check_the_record() -> void:
	var facts: Dictionary = {"living": true, "lived": {3: {4: 5000, 9: 7000}}}
	WorldWars._told = {}
	var alone: Dictionary = WorldWars.replay(world, 0, 4, {"living": true})
	var state: Dictionary = WorldWars.replay(world, 0, 4, facts)
	check(var_to_str(alone["towns"]) == var_to_str(state["towns"]), "before it was taken, history is as it was")
	WorldWars._told = {}
	check(roundi(WorldWars.replay(world, 0, 8, facts)["towns"][3]["people"]) >= 5000 and roundi(WorldWars.replay(world, 0, 12, facts)["towns"][3]["people"]) >= 7000, "after, the record follows the town")
	# Let go, its people go on from where they were.
	var let: Dictionary = {"living": true, "lived": {3: {4: 5000, 9: 7000}}, "let_go": {3: [9]}}
	WorldWars._told = {}
	check(var_to_str(WorldWars.replay(world, 0, 9, facts)["towns"]) == var_to_str(WorldWars.replay(world, 0, 9, let)["towns"]), "letting it go changes nothing before that year")
	var after: Dictionary = WorldWars.replay(world, 0, 14, let)["towns"][3]
	check(not after.has("lived") and roundi(after["people"]) != 7000 and float(after["people"]) > 4000.0 and float(after["people"]) < 11000.0, "afterwards it lives by its own land again (%d people five years on)" % roundi(after["people"]))
	var seat: City = make_seat()
	var held: Dictionary = WorldWars.replay(world, 0, 12, facts)
	held["owners"][int(held["towns"][5]["region"])] = 0
	held["owners"][int(held["towns"][3]["region"])] = 0
	TakenTown.note_held(seat, world, held, [3] as Array[int])
	var ids: Array = TakenTown.get_held(seat).map(func(place: Dictionary) -> int: return int(place["id"]))
	check(ids.has(5) and not ids.has(3), "the nation's page lists the towns it doesn't live in")
	var first: Array[Dictionary] = TakenTown.get_cards(seat)
	check(first.size() == 1 and int(first[0]["buttons"][0]["action"]["id"]) == ids[0], "and the biggest is offered on the first page")
	TakenTown.note_held(seat, world, held, [3] as Array[int])
	var next: Array[Dictionary] = TakenTown.get_cards(seat)
	check(next.is_empty() if ids.size() == 1 else int(next[0]["buttons"][0]["action"]["id"]) == ids[1], "the year after it isn't the same one again")
