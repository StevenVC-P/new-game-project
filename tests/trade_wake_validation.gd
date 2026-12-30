extends SceneTree

# What the player's trade does to far towns, and what comes back (TradeWake; docs/FAMILY_TO_WORLD.md, FW1): the same world
# with and without the sales; a world never sold to is as it was; the ways of a people settle what becomes of a maker; one
# comes to the gate by name; the makers' plea and what holding back costs; and a saved game keeps all of it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const YEARS: int = 12

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
		failures += 1

func run() -> void:
	var world: WorldMapData = WorldGenerator.build(61)
	check_far_years(world)
	check_ways(world)
	check_goods()
	check_out_and_back(world)
	print("trade_wake_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

func live(world: WorldMapData, dealt: Dictionary, until: int = YEARS) -> Dictionary:
	var facts: Dictionary = {"guarded": {}, "fates": {}, "help": {}, "plans": {}, "founded": [], "pacts": {}, "grudges": {}, "kin": {}, "lived": {}, "let_go": {}, "living": true}
	if not dealt.is_empty():
		facts[TradeWake.DEALT] = dealt
	return WorldWars.replay(world, 0, until, facts)

# A village whose people settle a maker's fate in this way.
func find_place(world: WorldMapData, fate: String, crowned: bool = false) -> int:
	var towns: Dictionary = live(world, {}, 1)["towns"]
	for id: int in towns:
		if float(towns[id]["people"]) < 2400.0 and int(towns[id]["empty"]) < 0 and (not crowned or world.get_settlement(id).kingdom_id >= 0) and TradeWake.get_fate(world, towns[id]["folk"]) == fate:
			return id
	return -1

func check_far_years(world: WorldMapData) -> void:
	var still: Dictionary = live(world, {})
	var id: int = find_place(world, TradeWake.LEFT)
	check(id >= 0, "some people here hand their trades down")
	var dealt: Dictionary = {}
	for year: int in 4:
		dealt["%d:%d" % [year, id]] = {"smith": 300}
	var sold: Dictionary = live(world, dealt)
	var name: String = still["towns"][id]["name"]
	var makers: Dictionary = sold["towns"][id]["makers"]["smith"]
	print("  %s: %d people without the sales, %d with; craft %.3f and %.3f; makers %s" % [name, still["towns"][id]["people"], sold["towns"][id]["people"], still["towns"][id]["craft"], sold["towns"][id]["craft"], makers])
	check(sold["town_log"].any(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.UNDONE and int(entry["town"]) == id), "makers in %s give up, and it is told" % name)
	check(float(sold["towns"][id]["people"]) < float(still["towns"][id]["people"]) and float(sold["towns"][id]["craft"]) < float(still["towns"][id]["craft"]), "eight years after the last sale %s is still smaller and lives less by its trades" % name)
	check(not still["towns"].values().any(func(town: Dictionary) -> bool: return town.has("makers")), "a world never sold to keeps no such record")
	check(var_to_str(live(world, dealt)["towns"]) == var_to_str(sold["towns"]), "the same sales make the same world")
	WorldWars.replay(world, 0, 3, {"living": true, "guarded": {}, TradeWake.DEALT: dealt})
	check(var_to_str(live(world, {})["towns"]) == var_to_str(still["towns"]), "and a world without them isn't mistaken for it")
	var few: Dictionary = live(world, {"0:%d" % id: {"smith": 45}})
	check(not few["town_log"].any(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.UNDONE), "four tools end no one's trade")
	# A city's makers are many, and share the loss.
	var city: int = -1
	for other: int in still["towns"]:
		if float(still["towns"][other]["people"]) > 12000.0 and (city < 0 or other < city):
			city = other
	var great: Dictionary = live(world, {"0:%d" % city: {"smith": 300}}, 1)
	check(not great["town_log"].any(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.UNDONE), "what ends a trade in a village is nothing to %s" % still["towns"][city]["name"])
	var fed: Dictionary = live(world, {"0:%d" % id: {"food": 20000}}, 1)
	check(float(fed["towns"][id]["food"]) > float(live(world, {}, 1)["towns"][id]["food"]), "food sent there is eaten there")

# Every good with a price is some trade's or is known not to be.
func check_goods() -> void:
	var loose: Array[String] = []
	for values: Dictionary in [EconomyBalance.VALUE_IN_GRAIN, EconomyBalance.LINE_VALUE_IN_GRAIN]:
		for good: String in values:
			if TradeWake.get_trade(good) == "":
				loose.append(good)
	print("  of no trade: %s" % ", ".join(loose))
	check(TradeWake.get_trade("planks") == "joiner" and TradeWake.get_trade("bark") == "wood" and TradeWake.get_trade("tools") == "smith" and TradeWake.get_trade("stone_blocks") == "stone" and TradeWake.get_trade("food") == "", "goods are known by the trade that makes them")

func check_ways(world: WorldMapData) -> void:
	for fate: String in [TradeWake.LEFT, TradeWake.KEPT, TradeWake.TURNED]:
		var id: int = find_place(world, fate)
		if id < 0:
			print("  no one in this world whose ways say: %s" % fate)
			continue
		var state: Dictionary = live(world, {"0:%d" % id: {"smith": 300}}, 1)
		var undone: Array = (state["undone"] as Array).filter(func(one: Dictionary) -> bool: return int(one["town"]) == id)
		check(undone.size() == 1 and undone[0]["fate"] == fate, "%s: %s" % [fate, WorldTowns.describe(world, (state["town_log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.UNDONE)[0])])

# A town of the player's that sells to a neighbour.
func make_town(world: WorldMapData, places: Array[Dictionary], near: int) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	WholeWorld.turn_on(city)
	city.add_building(Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(30, 16), city.construction.get_size(Building.BUILDING_TOOLMAKER)), city.households[0])
	var home: WorldMapData.Settlement = world.get_settlement(near)
	NationCoin.join(city, world.world_seed, world.get_kingdom(home.kingdom_id))
	NationTrade.meet_towns(city, world, home.position)
	places.append({"city": city, "position": home.position, "region": home.region_id})
	return city

func turn(world: WorldMapData, places: Array[Dictionary], year: int) -> void:
	for month: int in range(1, 13):
		TownFront.advance_month(world, places, year, month)
		for place: Dictionary in places:
			place["city"].defense.front["siege"] = {}
			place["city"].defense.front["envoy"] = {}

func check_out_and_back(world: WorldMapData) -> void:
	var places: Array[Dictionary] = []
	var near: int = find_place(world, TradeWake.LEFT, true)
	check(near >= 0, "a village under a crown hands its trades down")
	if near < 0:
		return
	var city: City = make_town(world, places, near)
	turn(world, places, 0)
	turn(world, places, 1)
	var town: Dictionary = {}
	for one: Dictionary in NationTrade.get_towns(city):
		if int(one["id"]) == near:
			town = one
	check(not town.is_empty(), "it trades with that village")
	if town.is_empty():
		return
	print("  " + " / ".join(TradeWake.get_lines(city, town)))
	# What a place goes short of has no makers there to undo.
	var short: String = ""
	for good: String in NationTrade.get_goods(city):
		if short == "" and TradeWake.get_trade(good) != "" and NationTrade.get_lean(town, good) == NationTrade.SCARCE:
			short = good
	NationTrade.change_stock(city, town, short, 500)
	check(short != "" and not city.defense.front.has(TradeWake.DEALT), "%s is short of %s, so selling it there undoes no one" % [town["name"], short])
	town["land"] = (town.get("land", []) as Array).filter(func(part: String) -> bool: return part != "village")
	var before: float = NationTrade.get_settled(city, town, "tools")
	# A first year of sales: they ask.
	print("  %s | %s" % [TradeWake.foretell(city, town, "tools", 8), TradeWake.foretell(city, town, "tools", 30)])
	check(not TradeWake.foretell(city, town, "tools", 8).contains("give up") and TradeWake.foretell(city, town, "tools", 30).contains("give up") and TradeWake.foretell(city, town, short, 30).contains("undersells no one"), "a deal says beforehand whom it undersells")
	NationTrade.change_stock(city, town, "tools", 8)
	TownFront.advance_month(world, places, 2, 1)
	var cards: Array[Dictionary] = TradeWake.get_cards(city)
	check(cards.size() == 1, "after a year of 8 tools its smiths ask the player to hold back")
	if cards.size() == 1:
		print("  %s | %s" % [cards[0]["title"], " ".join(cards[0]["lines"])])
	# Another of the player's towns is founded in the spring, and the year is opened again.
	city.defense.front.erase("met")
	TownFront.advance_month(world, places, 2, 3)
	check(TradeWake.get_cards(city).size() == 1, "a town founded that year doesn't take back the asking")
	var maker: Household = TradeWake.get_maker(city, "smith")
	var other: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(var_to_str(other.defense.front) == var_to_str(city.defense.front), "the asking is saved")
	TradeWake.act(other, {"hold": true})
	check(TradeWake.get_promise(other, town, "tools") != "" and NationTrade.get_ban(other, town, "tools", "food") == TradeWake.get_promise(other, town, "tools") and TradeWake.get_promise(city, town, "tools") == "", "held back, no tools may go there: %s" % NationTrade.get_ban(other, town, "tools", "food"))
	check(float(other.social.trust_by_source.get("far makers", 0.0)) < 0.0, "and the family that makes them holds it against the player")
	other.defense.front["year"] = 3
	check(TradeWake.get_promise(other, town, "tools") == "", "for that year and no longer")
	TradeWake.act(city, {"hold": false})
	check(TradeWake.get_cards(city).is_empty() and float(city.social.trust_by_source.get("far makers", 0.0)) > 0.0, "let the carts go, and that family is glad of it")
	# A second: one gives up, and comes.
	var twin: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	NationTrade.change_stock(city, town, "tools", 21)
	turn(world, places, 2)
	turn(world, places, 3)
	# The same game, saved and loaded before the sale and played on.
	var twins: Array[Dictionary] = [places[0].duplicate()]
	twins[0]["city"] = twin
	WorldWars.forget()
	NationTrade.change_stock(twin, NationTrade.get_towns(twin).filter(func(one: Dictionary) -> bool: return int(one["id"]) == near)[0], "tools", 21)
	turn(world, twins, 2)
	turn(world, twins, 3)
	check(var_to_str(twin.defense.front) == var_to_str(city.defense.front) and var_to_str(twin.nation["towns"]) == var_to_str(city.nation["towns"]), "a game loaded and played on is the same game")
	var undone: Dictionary = {"year": 2, "town": near, "trade": "smith"}
	check(TradeWake.is_most(city, places + twins, undone) and not TradeWake.is_most(twin, places + twins, undone), "of two towns that sold alike one hears of it")
	var coming: int = (city.defense.front[TradeWake.COMING] as Array).size()
	city.defense.front.erase("met")
	TownFront.advance_month(world, places, 3, 3)
	check((city.defense.front[TradeWake.COMING] as Array).size() == coming, "and a year opened again sends no one twice (%d)" % coming)
	check(TradeWake.is_anyone_coming(city), "after 21 more one gives up and is on its way")
	check(NationTrade.get_settled(city, town, "tools") < before, "the town keeps fewer tools of its own making (%.0f, it kept %.0f)" % [NationTrade.get_settled(city, town, "tools"), before])
	WorldTowns.draw(world, TownFront.get_owners(world, places, 4))
	check(TradeWake.get_marked(world).has(int(town["id"])), "the world map marks it: %s" % " ".join(WorldTowns.get_map_lines(world, world.get_settlement(int(town["id"])))))
	for index: int in 8:
		city.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(20 + index * 3, 30)))
	city.add_resource("food", 5000, "test")
	city.resources["regional_migrant_families"] = 6
	var there: int = city.households.size()
	for month: int in range(1, 200):
		if city.households.size() == there:
			HouseholdMigration.resolve_arrival(city, 0, month)
	var comer: Household = city.households[-1]
	check(city.households.size() > there and WorldTowns.get_origin(city, comer).contains(str(town["name"])), "it is at the gate: %s" % WorldTowns.get_origin(city, comer))
	check(HouseholdEconomy.get_level(comer, "toolmaker") >= EconomyBalance.WAKE_COMER_SKILL, "it knows its trade")
	var tie: Dictionary = HouseholdMemory.get_tie(comer, maker.id)
	check(int(tie.get("disposition", 0)) < 0, "and whose tools ended it: %s" % [tie.get("reasons", [])])
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(var_to_str(restored.defense.front) == var_to_str(city.defense.front) and var_to_str(restored.nation) == var_to_str(city.nation), "it saves whole")
	# Without the part nothing is noted.
	var plain: City = make_town(world, [] as Array[Dictionary], near)
	plain.set_meta("no_trade_wake", true)
	plain.defense.front["year"] = 1
	NationTrade.change_stock(plain, NationTrade.get_towns(plain)[0], "tools", 21)
	check(TakenTown.get_held(city) == [], "and what the town holds by war is another record")
	check(not plain.defense.front.has(TradeWake.DEALT), "turned off, no sale is noted")
