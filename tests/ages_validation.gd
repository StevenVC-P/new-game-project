extends SceneTree

# How far crowns and the player's towns have come, and by whom (WorldAges, TownAges; docs/AGES.md): crowns go different ways
# by the houses that lead their towns; the same world tells the same history; an older game keeps its own; a free town begins
# at the bottom and climbs by its families; one under a crown is drawn up by it; and what a family of the player's does
# reaches the towns they trade with, and their crown.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0
var world: WorldMapData

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	world = WorldGenerator.build(61)
	check_crowns()
	check_houses()
	check_older_games()
	check_shown()
	check_free_town()
	check_carrier()
	check_under_a_crown()
	check_effects()
	check_a_town_in_it()
	print("ages_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

static func tell(on: WorldMapData, until: int, facts: Dictionary, since_told: bool = false) -> Dictionary:
	if not since_told:
		WorldWars.forget()
	return WorldWars.replay(on, 0, until, {"living": true}.merged(facts))

func check_crowns() -> void:
	var state: Dictionary = tell(world, 200, {WorldAges.SINCE: 0})
	for year: int in [50, 120, 199, 200]:
		tell(world, year, {WorldAges.SINCE: 0}, year > 50)
	var stepped: Dictionary = tell(world, 200, {WorldAges.SINCE: 0}, true)
	check(var_to_str(stepped["ages"]) == var_to_str(state["ages"]) and var_to_str(stepped["log"]) == var_to_str(state["log"]), "the same history, asked at once or year by year")
	var ways: Dictionary = {}
	var named: int = 0
	for crown: int in state["ages"]:
		var age: Dictionary = state["ages"][crown]
		ways[age["way"]] = true
		if age["way"] != "" and (age["by"] as Dictionary).has(age["way"]):
			var by: Dictionary = age["by"][age["way"]]
			named += 1 if (state["towns"] as Dictionary).values().any(func(town: Dictionary) -> bool: return town["name"] == by["town"] and town["house"]["name"] == by["house"]) else 0
	check(ways.size() >= 3, "crowns go different ways (%s)" % ", ".join(ways.keys()))
	check(named >= 4, "through a house and a town that are there (%d)" % named)
	var turns: Array = (state["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["kind"] in [WorldAges.ENTERED, WorldAges.LEFT])
	check(turns.size() >= 4 and turns.size() <= 40, "an age turns now and then, not every year (%d in 200 years)" % turns.size())
	check(WorldAges.describe(world, turns[0]).contains("the age of") and WorldAges.get_lines(state, state["ages"].keys()[0]).size() > 0, "and is told: %s" % WorldAges.describe(world, turns[0]))

# The house does it: a town with one comes on, and slips when it is gone.
func check_houses() -> void:
	var with: float = WorldAges.get_target(5000.0, 0.5, 0.8, 0.0)
	var without: float = WorldAges.get_target(5000.0, 0.5, 0.0, 0.0)
	check(with > without * 1.8, "a leading house counts for more than the trade itself (%.2f, %.2f without)" % [with, without])
	check(WorldAges.get_target(200.0, 1.0, 1.0, 0.0) < WorldAges.get_target(20000.0, 1.0, 1.0, 0.0) * 0.5, "a village can't come as far as a city")
	var far: float = WorldAges.move(0.0, 1.0, 1.0)
	check(far > 1.0 - WorldAges.move(1.0, 0.0, 1.0), "it is learned faster than it is lost")
	check(WorldAges.get_rung(0.8) == 0 and WorldAges.get_rung(0.8, 1) == 1 and WorldAges.get_rung(0.5, 1) == 0, "one bad year doesn't end an age")
	var state: Dictionary = {"log": []}
	var age: Dictionary = {"knows": {"making": 1.0, "trading": 1.0, "arms": 0.0, "learning": 0.0}, "rungs": {"making": 1, "trading": 1, "arms": 0, "learning": 0}, "way": "making", "rung": 1, "since": 0, "by": {}}
	WorldAges.turn_age(state, 1, age, 5, false)
	check(age["way"] == "making" and state["log"].is_empty(), "it keeps its name beside a way as far on")
	age["knows"]["trading"] = 1.5
	WorldAges.turn_age(state, 1, age, 6, false)
	check(age["way"] == "trading" and state["log"].size() == 1, "and takes another's when that is well ahead")

# A game begun before there were ages is told the same past.
func check_older_games() -> void:
	var plain: Dictionary = tell(world, 90, {})
	var later: Dictionary = tell(world, 90, {WorldAges.SINCE: 90})
	check(not plain.has("ages") and later.has("ages"), "ages are there from the year they began")
	check(get_people(plain) == get_people(later) and var_to_str(plain["owners"]) == var_to_str(later["owners"]) and var_to_str(plain["log"]) == var_to_str(later["log"]), "and the years before are the same")
	check(get_people(tell(world, 90, {WorldAges.SINCE: 0})) != get_people(plain), "afterwards they move the world")

static func get_people(state: Dictionary) -> Array:
	return (state["towns"] as Dictionary).values().map(func(town: Dictionary) -> int: return roundi(float(town["people"])))

# What a small town of the player's knows goes to those it trades with, on to others, and on their crown.
func check_shown() -> void:
	var plain: Dictionary = tell(world, 60, {WorldAges.SINCE: 0})
	var met: int = -1
	var links: Dictionary = WorldTowns.get_all_links(world, plain)
	for id: int in plain["towns"]:
		if int(plain["towns"][id]["empty"]) < 0 and not (links[id] as Dictionary).is_empty() and (met < 0 or float(plain["towns"][id]["people"]) > float(plain["towns"][met]["people"])):
			met = id
	var taught: Dictionary = {}
	for year: int in 60:
		taught["%d:-1:Oakton" % year] = {"people": 400, "knows": {"making": 3.0, "trading": 0.1, "arms": 0.0, "learning": 0.0}, "houses": {"making": "Harrow"}, "met": [met]}
	var shown: Dictionary = tell(world, 60, {WorldAges.SINCE: 0, WorldAges.TAUGHT: taught})
	var told: Callable = func(state: Dictionary, id: int) -> float: return float(state["towns"][id]["knows"]["making"])
	check(told.call(shown, met) > told.call(plain, met) + 0.2, "a town learns from the player's town it trades with (%.2f, %.2f)" % [told.call(shown, met), told.call(plain, met)])
	var further: int = (links[met] as Dictionary).keys().filter(func(id: int) -> bool: return shown["towns"].has(id) and plain["towns"].has(id) and shown["towns"][id].has("knows") and told.call(shown, id) > told.call(plain, id) + 0.001).size()
	check(further > 0, "and its neighbours from it (%d)" % further)
	var credited: Array = (shown["ages"] as Dictionary).values().filter(func(age: Dictionary) -> bool: return (age["by"].get("making", {}) as Dictionary).get("town", "") == "Oakton")
	check(credited.size() == 1 and credited[0]["by"]["making"]["house"] == "Harrow", "the player's family is named for what its crown makes")
	check(var_to_str(tell(world, 60, {WorldAges.SINCE: 0, WorldAges.TAUGHT: taught})["ages"]) == var_to_str(shown["ages"]), "told again the same")

# --- The player's town ------------------------------------------------------------------------------------------------

static func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	city.set_meta(TownAges.PART, true)
	return city

static func years_on(city: City, years: int) -> void:
	for month: int in years * 12:
		TownAges.advance_month(city)

static func make_skilled(city: City, level: float) -> void:
	for household: Household in city.households:
		household.proficiency[TownMasters.CRAFTS[0]] = level

func check_free_town() -> void:
	var city: City = town()
	check(TownAges.get_knows(city, WorldAges.MAKING) == 0.0, "a town of no crown begins at the bottom")
	make_skilled(city, 0.0)
	years_on(city, 40)
	var idle: float = TownAges.get_knows(city, WorldAges.MAKING)
	var skilled: City = town()
	make_skilled(skilled, 0.9)
	years_on(skilled, 40)
	var far: float = TownAges.get_knows(skilled, WorldAges.MAKING)
	check(far > idle + 0.2 and far > TownAges.get_knows(skilled, WorldAges.LEARNING) + 0.2, "it climbs by what its families do, in that alone (%.2f, %.2f idle, learning %.2f)" % [far, idle, TownAges.get_knows(skilled, WorldAges.LEARNING)])

func check_carrier() -> void:
	var city: City = town()
	make_skilled(city, 0.0)
	var maker: Household = city.households[0]
	maker.proficiency[TownMasters.CRAFTS[0]] = 1.0
	years_on(city, 30)
	var by: Dictionary = TownAges.get_state(city)["by"][WorldAges.MAKING]
	var far: float = TownAges.get_knows(city, WorldAges.MAKING)
	check(int(by["id"]) == maker.id and TownAges.describe_way(city, WorldAges.MAKING).contains(str(by["name"])), "one family carries it: %s" % TownAges.describe_way(city, WorldAges.MAKING))
	maker.proficiency.clear()
	years_on(city, 15)
	check((TownAges.get_state(city)["by"][WorldAges.MAKING] as Dictionary).is_empty() and TownAges.get_knows(city, WorldAges.MAKING) < far, "and it slips when they no longer do (%.2f to %.2f)" % [far, TownAges.get_knows(city, WorldAges.MAKING)])

func check_under_a_crown() -> void:
	var climbed: Array[float] = []
	for near: float in [0.0, 0.4, 1.0]:
		var city: City = town()
		years_on(city, 1)
		if near > 0.0:
			TownAges.get_state(city)["crown"] = {"id": 1, "own": true, "name": "Alderland", "knows": {"making": 1.5, "trading": 1.5, "arms": 1.5, "learning": 1.5}, "age": "the age of guilds", "by": "", "near": near}
		years_on(city, 25)
		climbed.append(TownAges.get_knows(city, WorldAges.LEARNING))
	check(climbed[0] < climbed[1] and climbed[1] < climbed[2], "a crown draws its towns up, those near the capital soonest (free %.2f, far %.2f, near %.2f)" % climbed)

	var free: City = town()
	years_on(free, 1)
	var crown: Dictionary = {"id": 1, "own": false, "name": "Alderland", "knows": {"making": 0.1}, "age": WorldAges.FIRST, "by": "", "near": 1.0}
	TownAges.get_state(free)["crown"] = crown
	var little: String = TownAges.get_card(free)["lines"][0]
	crown["knows"]["making"] = 2.0
	check(little.contains("nothing to teach") and str(TownAges.get_card(free)["lines"][0]).contains("dues and soldiers"), "a free town reads what a crown would give and ask")

func check_effects() -> void:
	var city: City = town()
	years_on(city, 1)
	for way: String in WorldAges.WAYS:
		TownAges.get_state(city)["knows"][way] = 1.6
	check(TownAges.get_output_factor(city, TownMasters.CRAFTS[0]) > 1.0 and TownAges.get_output_factor(city, TownMasters.CRAFTS[0]) < 1.2 and TownAges.get_output_factor(city, Building.BUILDING_HOUSE) == 1.0, "making helps crafts a little")
	check(TownAges.get_learning(city) > 1.0 and TownAges.get_trader_wait(city) < 1.0 and TownAges.get_steadiness(city) > 0.0, "and the others what they are for")
	city.remove_meta(TownAges.PART)
	check(TownAges.get_output_factor(city, TownMasters.CRAFTS[0]) == 1.0 and TownAges.get_learning(city) == 1.0 and TownAges.get_trader_wait(city) == 1.0 and TownAges.get_steadiness(city) == 0.0 and TownAges.get_blocks(city).is_empty(), "nothing with the part left out")

# Twelve years under a crown, played by the month.
func check_a_town_in_it() -> void:
	WorldWars.forget()
	var city: City = town()
	WorldTowns.turn_on(city)
	city.defense.battles = true
	make_skilled(city, 0.9)
	var home: WorldMapData.Settlement = world.settlements.filter(func(settlement: WorldMapData.Settlement) -> bool: return settlement.kingdom_id >= 0)[0]
	NationCoin.join(city, world.world_seed, world.get_kingdom(home.kingdom_id))
	NationTrade.meet_towns(city, world, home.position)
	var places: Array[Dictionary] = [{"city": city, "position": home.position, "region": home.region_id}]
	for year: int in 12:
		for month: int in range(1, 13):
			TownFront.advance_month(world, places, year, month)
			TownAges.advance_month(city)
			city.defense.front["siege"] = {}
			city.defense.front["envoy"] = {}
	var front: Dictionary = city.defense.front
	check(front.has(WorldAges.SINCE) and (front[WorldAges.TAUGHT] as Dictionary).size() >= 10, "what it knows is written down each year (%d)" % (front.get(WorldAges.TAUGHT, {}) as Dictionary).size())
	var crown: Dictionary = TownAges.get_state(city)["crown"]
	check(not crown.is_empty() and bool(crown["own"]) and crown["name"] == world.get_kingdom(home.kingdom_id).name, "it hears how its crown stands: %s" % " / ".join(TownAges.get_card(city)["lines"]))
	check_later_start(city)
	check_namesakes(city)
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(var_to_str(TownAges.get_state(restored)) == var_to_str(TownAges.get_state(city)) and var_to_str(restored.defense.front) == var_to_str(city.defense.front), "it saves whole")
	# Played on from the save, with nothing kept of the world's told years.
	restored.set_meta(TownAges.PART, true)
	WorldTowns.turn_on(restored)
	restored.defense.battles = true
	var ends: Array[String] = []
	for one: City in [city, restored]:
		WorldWars.forget()
		var place: Array[Dictionary] = [{"city": one, "position": home.position, "region": home.region_id}]
		for month: int in range(1, 25):
			TownFront.advance_month(world, place, 12 + (month - 1) / 12, (month - 1) % 12 + 1)
			TownAges.advance_month(one)
			one.defense.front["siege"] = {}
			one.defense.front["envoy"] = {}
		ends.append(var_to_str([TownAges.get_state(one), one.defense.front[WorldAges.TAUGHT], TownFront.get_owners(world, place, 14)["ages"]]))
	check(ends[0] == ends[1], "and goes on the same from the save")

# A game that first meets ages in the middle of a year has already fought some of its wars without them.
func check_later_start(city: City) -> void:
	var front: Dictionary = city.defense.front.duplicate(true)
	for month: int in [1, 8]:
		city.defense.front.erase(WorldAges.SINCE)
		TownAges.note(city, 40, month)
		check(int(city.defense.front[WorldAges.SINCE]) == (40 if month == 1 else 41), "met in month %d, ages count from year %d" % [month, city.defense.front[WorldAges.SINCE]])
	city.defense.front = front

# Two towns the player has given one name both count.
func check_namesakes(city: City) -> void:
	var other: City = town()
	other.name = city.name
	other.nation = city.nation
	other.global_site = city.global_site + Vector2i(5, 0)
	years_on(other, 1)
	other.defense.front = {"year": 60, "region": 1, "from": 0}
	var front: Dictionary = city.defense.front.duplicate(true)
	var facts: Dictionary = {}
	for one: City in [city, other]:
		TownAges.note(one, 60, 1)
		TownAges.add_taught(facts, one.defense.front)
	check((facts[WorldAges.TAUGHT] as Dictionary).keys().filter(func(key: String) -> bool: return key.begins_with("60:")).size() == 2, "two towns of one name both count")
	other.remove_meta(TownAges.PART)
	check(not TownFront.get_part(other).has(WorldAges.TAUGHT), "and a town with the part left out tells nothing")
	city.defense.front = front
