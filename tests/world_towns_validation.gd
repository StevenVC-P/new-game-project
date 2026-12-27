extends SceneTree

# The world's other towns and peoples (WorldTowns, WorldPeoples; docs/LIVING_WORLD.md): the same world lives the same
# years, whether asked at once or year by year; nobody is made up; towns grow, starve, empty and are settled again;
# great cities can fall behind; and people carry their beliefs with them.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	check_world(FixedWorldDefinition.build(), "the drawn world")
	for seed_value: int in [50, 61]:
		check_world(WorldGenerator.build(seed_value), "world %d" % seed_value)
	check_a_town_in_it()
	print("world_towns_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# One of the player's towns, twelve years in such a world.
func check_a_town_in_it() -> void:
	var world: WorldMapData = WorldGenerator.build(61)
	var city: City = ConstructionTest.make_city()
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	WorldTowns.turn_on(city)
	city.defense.battles = true
	var home: WorldMapData.Settlement = world.settlements.filter(func(settlement: WorldMapData.Settlement) -> bool: return settlement.kingdom_id >= 0)[0]
	NationCoin.join(city, world.world_seed, world.get_kingdom(home.kingdom_id))
	NationTrade.meet_towns(city, world, home.position)
	var before: Array = NationTrade.get_towns(city).map(func(town: Dictionary) -> int: return int(town["people"]))
	var places: Array[Dictionary] = [{"city": city, "position": home.position, "region": home.region_id}]
	var heard: int = 0
	for year: int in 12:
		for month: int in range(1, 13):
			TownFront.advance_month(world, places, year, month)
			city.defense.front["siege"] = {}
			city.defense.front["envoy"] = {}
		heard += (city.defense.front["news"] as Array).size()
	check(NationTrade.get_towns(city).map(func(town: Dictionary) -> int: return int(town["people"])) != before, "the towns it trades with grow and shrink")
	check(heard > 3, "it hears of them (%d times; %s)" % [heard, " ".join(city.defense.front["news"])])
	var sources: Array = city.defense.front["sources"]
	check(not sources.is_empty() and not (sources[0]["counts"] as Dictionary).is_empty(), "it knows who may come")
	for index: int in 8:
		city.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(20 + index * 3, 30)))
	city.add_resource("food", 5000, "test")
	city.resources["regional_migrant_families"] = 6
	var there: int = city.households.size()
	var month: int = 0
	while city.households.size() == there and month < 200:
		month += 1
		HouseholdMigration.resolve_arrival(city, 0, month)
	var newcomer: Household = city.households[-1]
	check(city.households.size() > there and WorldTowns.get_origin(city, newcomer).begins_with("from "), "a newcomer has left a real place: %s%s" % [WorldTowns.get_origin(city, newcomer), HouseholdMigration.get_arrival_blocker(city, 3) if city.households.size() == there else ""])
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(var_to_str(restored.defense.front) == var_to_str(city.defense.front) and WorldTowns.is_on(restored), "it saves whole")
	print("  %s" % " | ".join(WorldTowns.get_map_lines(world, home)))

# Crowns have rulers with aims; houses marry and die out; and land they settle gets towns, which the map shows.
func check_crowns(world: WorldMapData, name: String, state: Dictionary, longer: Dictionary) -> void:
	var print_of_world: int = GameState.world_fingerprint(world)
	var kinds: Dictionary = {}
	var aims: Dictionary = {}
	var told: Dictionary = {}
	for entry: Dictionary in longer["log"]:
		kinds[entry["kind"]] = int(kinds.get(entry["kind"], 0)) + 1
		if entry.has("aim"):
			aims[entry["aim"]] = int(aims.get(entry["aim"], 0)) + 1
		if not told.has(entry["kind"]):
			told[entry["kind"]] = "  year %d: %s" % [entry["year"], WorldWars.describe(world, entry)]
	print("\n".join(told.values()))
	var held: Dictionary = {}
	for owner: int in longer["owners"]:
		held[owner] = int(held.get(owner, 0)) + 1
	var own: int = WorldTowns.get_founding_people(world).size()
	var new_ids: Array = (longer["towns"] as Dictionary).keys().filter(func(id: int) -> bool: return id >= own)
	var lived: int = new_ids.filter(func(id: int) -> bool: return int(longer["towns"][id]["empty"]) < 0).size()
	print("[CROWNS] %s, three centuries: %s; aims %s; regions held %s; %d towns founded, %d lived in still, the greatest %d" % [name, JSON.stringify(kinds), JSON.stringify(aims), JSON.stringify(held), new_ids.size(), lived, roundi(new_ids.reduce(func(most: float, id: int) -> float: return maxf(most, longer["towns"][id]["people"]), 0.0))])
	check(int(kinds.get(WorldCrowns.WEDDING, 0)) >= 2 and int(kinds.get(WorldCrowns.REIGN, 0)) >= world.kingdoms.size() * 6, "%s: rulers follow one another, and houses marry" % name)
	check(aims.size() >= 4, "%s: rulers want different things (%d aims)" % [name, aims.size()])
	check(world.kingdoms.all(func(kingdom: WorldMapData.Kingdom) -> bool: return int(held.get(kingdom.id, 0)) > 0), "%s: no crown is wiped out" % name)
	if int(kinds.get("settled", 0)) > 0:
		check(new_ids.size() >= 1 and lived * 2 >= new_ids.size(), "%s: settled land has towns, and most live on" % name)
	# The map shows the towns founded since, and an earlier history takes them off again.
	WorldTowns.draw(world, longer)
	check(world.settlements.size() == own + new_ids.size() and range(world.settlements.size()).all(func(id: int) -> bool: return world.settlements[id].id == id), "%s: the map shows them" % name)
	var names: Dictionary = {}
	for settlement: WorldMapData.Settlement in world.settlements:
		names[settlement.name] = true
	check(names.size() == world.settlements.size() and range(own, world.settlements.size()).all(func(id: int) -> bool: return world.is_land_at(world.settlements[id].position) and world.region_id_at(world.settlements[id].position) == world.settlements[id].region_id), "%s: each on its own land, with its own name" % name)
	check(GameState.world_fingerprint(world) == print_of_world, "%s: a save still knows its world" % name)
	WorldTowns.draw(world, {})
	check(world.settlements.size() == own, "%s: a new game on it starts without them" % name)

func check_world(world: WorldMapData, name: String) -> void:
	var facts: Dictionary = {"living": true}
	var peoples: Array = WorldPeoples.get_all(world)
	check(peoples.size() >= 4 and peoples.all(func(people: Dictionary) -> bool: return not (people["regions"] as Array).is_empty() and (people["values"] as Array).size() == EconomyBalance.PEOPLE_VALUES), "%s has %d peoples, each with a homeland" % [name, peoples.size()])
	for people: Dictionary in peoples.slice(0, 3):
		print("  %s" % WorldPeoples.describe(people))
	var began: int = Time.get_ticks_msec()
	var state: Dictionary = WorldWars.replay(world, 0, 100, facts)
	var took: int = Time.get_ticks_msec() - began
	WorldWars._told = {}
	for year: int in range(1, 101, 9):
		WorldWars.replay(world, 0, year, facts)
	var again: Dictionary = WorldWars.replay(world, 0, 100, facts)
	check(var_to_str(again["towns"]) == var_to_str(state["towns"]) and again["owners"] == state["owners"], "%s: a century asked at once or in parts comes out the same (%d ms)" % [name, took])
	var before: int = 0
	var after: int = 0
	var founding: Dictionary = WorldTowns.get_founding_people(world)
	var grew: int = 0
	var shrank: int = 0
	for id: int in state["towns"]:
		var people: float = state["towns"][id]["people"]
		before += int(founding.get(id, 0))
		after += roundi(people)
		grew += 1 if people > float(founding.get(id, INF)) * 1.25 else 0
		shrank += 1 if people < float(founding.get(id, 0.0)) * 0.75 else 0
	var kinds: Dictionary = {}
	for entry: Dictionary in state["town_log"]:
		kinds[entry["kind"]] = int(kinds.get(entry["kind"], 0)) + 1
	var changed: int = 0
	for region: int in state["owners"].size():
		changed += 1 if state["owners"][region] != WorldWars.get_founding_owners(world)[region] else 0
	print("[WORLD] %s: %d towns, %d people, then %d; %d grew by a quarter, %d shrank by one; %d of %d regions changed hands; %s" % [name, state["towns"].size(), before, after, grew, shrank, changed, state["owners"].size(), JSON.stringify(kinds)])
	check(grew >= 3 and shrank >= 3, "%s: some towns rise and some fall" % name)
	check(float(after) > float(before) * 0.8 and float(after) < float(before) * 1.8, "%s neither empties nor bursts in a century" % name)
	check(int(kinds.get(WorldTowns.HUNGER, 0)) > 10 and int(kinds.get(WorldTowns.FEVER, 0)) > 5, "%s has hungry years and fevers" % name)
	var mixed: int = (state["towns"] as Dictionary).values().reduce(func(sum: int, town: Dictionary) -> int: return sum + (1 if (town["folk"] as Dictionary).size() > 1 else 0), 0)
	check(mixed >= 3, "%s: peoples mix where they move (%d towns)" % [name, mixed])
	for town: Dictionary in (state["towns"] as Dictionary).values():
		var whole: float = (town["folk"] as Dictionary).values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
		if float(town["people"]) < 0.0 or whole > 1.001 or whole < 0.9:
			check(false, "%s: a town's people add up (%s)" % [name, town])
			break
	for entry: Dictionary in (state["town_log"] as Array).slice(0, 4) + (state["town_log"] as Array).slice(-6):
		print("  year %d: %s" % [entry["year"], WorldTowns.describe(world, entry)])
	var longer: Dictionary = WorldWars.replay(world, 0, 300, facts)
	var ends: Dictionary = {}
	for entry: Dictionary in longer["town_log"]:
		ends[entry["kind"]] = int(ends.get(entry["kind"], 0)) + 1
	var total: int = roundi((longer["towns"] as Dictionary).values().reduce(func(sum: float, town: Dictionary) -> float: return sum + float(town["people"]), 0.0))
	print("[WORLD] %s after three centuries: %d people; %s" % [name, total, JSON.stringify(ends)])
	check(int(ends.get(WorldTowns.EMPTIED, 0)) >= 1 and int(ends.get(WorldTowns.SETTLED, 0)) >= 1, "%s: in three centuries places empty and are settled again" % name)
	var ranks: Callable = func(people: Dictionary) -> Array:
		var ids: Array = people.keys()
		ids.sort_custom(func(a: int, b: int) -> bool: return float(people[a]) > float(people[b]))
		return ids.slice(0, 10)
	var now: Dictionary = {}
	for id: int in longer["towns"]:
		now[id] = longer["towns"][id]["people"]
	var stayed: int = (ranks.call(founding) as Array).filter(func(id: int) -> bool: return (ranks.call(now) as Array).has(id)).size()
	check(stayed < 10 and stayed >= 3, "%s: %d of its ten greatest cities are still so" % [name, stayed])
	check_crowns(world, name, state, longer)
	WorldTowns.draw(world, state)
	check(var_to_str(WorldWars.replay(world, 0, 100, facts)["towns"]) == var_to_str(state["towns"]), "%s: showing it on the map changes no history" % name)
	WorldWars._told = {}
	check(var_to_str(WorldWars.replay(world, 0, 100, facts)["towns"]) == var_to_str(state["towns"]), "%s: nor when it is worked out afresh" % name)
	var sources: Array[Dictionary] = WorldTowns.get_sources(world, state, world.settlements[0].position, 100)
	check(not sources.is_empty(), "%s: a town knows where strangers come from (%s)" % [name, ", ".join(sources.map(func(source: Dictionary) -> String: return "%s %s" % [source["name"], source["why"]]))])
