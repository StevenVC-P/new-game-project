extends SceneTree

# Land bought and sold (LandCompanies, FarLand; docs/LAND_WAYS.md, LW2): a company at the gate strips a town's woods or cuts
# them to last; turned away it goes to a neighbour, whose land goes instead; a town's own family does it abroad; people come from
# a place left bare; a world where no one did is as it was; and a saved game keeps all of it.

const WaysTest = preload("res://tests/land_ways_validation.gd")

var failures: int = 0
var ways: SceneTree = null

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	if not passed:
		push_error("FAILED: " + what)
		failures += 1

func run() -> void:
	var world: WorldMapData = WorldGenerator.build(61)
	check_far_years(world)
	check_signs(world)
	check_here()
	check_abroad(world)
	print("land_companies_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

func live(world: WorldMapData, felled: Dictionary, until: int = 12) -> Dictionary:
	var facts: Dictionary = {"guarded": {}, "fates": {}, "help": {}, "plans": {}, "founded": [], "pacts": {}, "grudges": {}, "kin": {}, "lived": {}, "let_go": {}, "living": true}
	if not felled.is_empty():
		facts[FarLand.FELLED] = felled
	return WorldWars.replay(world, 0, until, facts)

func check_far_years(world: WorldMapData) -> void:
	var still: Dictionary = live(world, {})
	var id: int = -1
	for one: int in still["towns"]:
		var town: Dictionary = still["towns"][one]
		if id < 0 and float(town["woods"]) > 0.5 and not FarLand.is_city(town) and int(town["empty"]) < 0:
			id = one
	check(id >= 0, "some town has woods")
	var ways_seen: Dictionary = {}
	for town: Dictionary in still["towns"].values():
		ways_seen[town["sees"]] = int(ways_seen.get(town["sees"], 0)) + 1
	print("  how the world's towns see their land: %s" % str(ways_seen))
	check(ways_seen.size() >= 3, "the world's peoples see their land in different ways")
	check((still["town_log"] as Array).all(func(entry: Dictionary) -> bool: return entry["kind"] != FarLand.STRIPPED), "no place is stripped that no one bought")
	var felled: Dictionary = {}
	for year: int in 4:
		felled["%d:%d" % [year, id]] = {"woods": 220, "by": "the Test Company", "own": false}
	var taken: Dictionary = live(world, felled)
	check(float(taken["towns"][id]["woods"]) < float(still["towns"][id]["woods"]) - 0.4, "its woods go: %.2f, not %.2f" % [taken["towns"][id]["woods"], still["towns"][id]["woods"]])
	check(float(taken["towns"][id]["people"]) < float(still["towns"][id]["people"]) and float(taken["towns"][id]["land"]) < float(still["towns"][id]["land"]), "and years later it is smaller, and its land feeds fewer")
	check((taken["town_log"] as Array).any(func(entry: Dictionary) -> bool: return entry["kind"] == FarLand.STRIPPED and int(entry["town"]) == id and WorldTowns.describe(world, entry).contains("the Test Company")), "it is told, and by whose hand")
	check(var_to_str(live(world, {})["towns"]) == var_to_str(still["towns"]), "a world without it isn't mistaken for it")
	check(var_to_str(live(world, felled)["towns"]) == var_to_str(taken["towns"]), "and the same felling makes the same world")
	var gentle: Dictionary = {}
	for year: int in 10:
		gentle["%d:%d" % [year, id]] = {"woods": 12, "by": "the Test Company", "own": false}
	check(not (live(world, gentle)["town_log"] as Array).any(func(entry: Dictionary) -> bool: return entry["kind"] == FarLand.STRIPPED), "one that means to last strips no one")

func check_signs(world: WorldMapData) -> void:
	var seen: Dictionary = {}
	for settlement: WorldMapData.Settlement in world.settlements:
		var sign: String = FarLand.get_sign(world, settlement)
		seen[sign] = int(seen.get(sign, 0)) + 1
		check(LandWays.SIGN_NAMES.has(sign), "%s has a drawing" % sign)
	print("  signs over the world's doors: %s" % str(seen))
	check(seen.size() >= 5, "towns of different lands carve different things")

func town() -> City:
	ways = WaysTest.new() if ways == null else ways
	var city: City = ways.town()
	city.set_meta(LandCompanies.PART, true)
	city.set_meta(LandWays.PART, true)
	for y: int in range(4, 24):
		for x: int in range(40, 60):
			city.local_map[y][x].merge({"has_trees": true, "type": "ground"}, true)
	city.logistics.mark_layout_changed()
	city.woodland.forget_frontier()
	city.defense.front = {"year": 1}
	city.nation["towns"] = [{"id": 7, "name": "Orsk", "people": 900, "days": 4, "stocks": {}, "far": {"woods": 0.8, "fish": 0.9, "sees": "holy", "city": false}}, {"id": 8, "name": "Walea", "people": 900, "days": 6, "stocks": {}, "far": {"woods": 0.7, "fish": 0.9, "sees": "take", "city": false}}]
	LandWays.advance_month(city)
	return city

func month(city: City, times: int = 1) -> void:
	for _month: int in times:
		city.construction.day += Calendar.DAYS_PER_MONTH
		LandCompanies.advance_month(city)

func offered(kind: String, what: String = "woods") -> City:
	var city: City = town()
	month(city)
	var state: Dictionary = LandCompanies.get_state(city)
	state["quiet"] = 1 << 30
	var timber: int = LandCompanies.count_open_timber(city)
	state["offer"] = {"kind": kind, "what": what, "name": "the Holt Company", "from": "", "pay": 600, "day": city.construction.day, "to": LandCompanies.find_neighbour(city, what, kind), "left": roundi(float(timber) * (0.5 if kind == "take" else 0.04))}
	return city

func check_here() -> void:
	var city: City = town()
	var asked: bool = false
	for _month: int in 60:
		month(city)
		asked = asked or LandCompanies.get_state(city).has("offer")
	check(asked, "in five years a company comes")
	city = offered("take")
	LandWays.get_home(city, city.households[0])["way"] = LandWays.KEEP
	LandWays.get_home(city, city.households[1])["way"] = LandWays.TAKE
	check(LandCompanies.get_state(city)["offer"]["to"]["name"] == "Walea", "those who hold their land holy let no one in, so it would go to Walea")
	var card: Dictionary = LandCompanies.get_cards(city)[0]
	check("\n".join(card["lines"]).contains("If you refuse, it goes to Walea") and (card["buttons"] as Array).size() == 2, "the card says where a no would send it")
	var before: int = LandCompanies.count_open_timber(city)
	var food: int = int(city.resources["food"])
	var trust: Array = [felt(city, 0), felt(city, 1)]
	LandCompanies.act(city, {"part": "offer", "say": "yes"})
	check(int(city.resources["food"]) == food + 600, "it pays the town at once")
	check(felt(city, 0) < trust[0] and felt(city, 1) > trust[1], "those who would keep the land mind, and a taker doesn't")
	month(city, 26)
	var after: int = LandCompanies.count_open_timber(city)
	check(not LandCompanies.get_state(city).has("here") and float(after) < float(before) * 0.62, "in two years it takes about half, and goes: %d of %d left" % [after, before])
	check((LandCompanies.get_scars(city)[0]["stumps"] as Array).size() > 20 and int(LandCompanies.get_scars(city)[0]["until"]) > 0, "its stumps stay")
	city = offered("last")
	LandCompanies.act(city, {"part": "offer", "say": "yes"})
	food = int(city.resources["food"])
	month(city, 25)
	check(int(city.resources["food"]) == food + 1200, "the other pays each year")
	check((LandCompanies.get_scars(city)[0]["stumps"] as Array).is_empty(), "and leaves no stumps, for it cuts above the root")
	city = offered("take", "fish")
	city.land.fish_stock = 0.9
	LandCompanies.act(city, {"part": "offer", "say": "yes"})
	month(city, 12)
	check(city.land.fish_stock < 0.2, "a fishing company empties the water")
	city = offered("take")
	LandCompanies.act(city, {"part": "offer", "say": "no"})
	check(int(city.defense.front[FarLand.FELLED]["1:8"]["woods"]) == 220 and not bool(city.defense.front[FarLand.FELLED]["1:8"]["own"]), "turned away, it fells at Walea")
	city = offered("take")
	month(city, 3)
	check(not LandCompanies.get_state(city).has("offer") and (LandCompanies.get_state(city)["elsewhere"] as Array).size() == 1, "and it doesn't wait for ever")

func felt(city: City, index: int) -> float:
	return float(city.households[index].trust) * 1000.0 + city.households[index].trust_progress

func check_abroad(world: WorldMapData) -> void:
	var city: City = town()
	while city.households.size() < EconomyBalance.VENTURE_FROM_FAMILIES:
		city.households.append(Household.new(500 + city.households.size()))
	month(city)
	var state: Dictionary = LandCompanies.get_state(city)
	LandWays.advance_month(city)
	LandWays.get_home(city, city.households[2])["way"] = LandWays.TAKE
	city.households[2].larder = 500.0
	state["ask"] = LandCompanies.find_venture(city, state)
	check(not (state["ask"] as Dictionary).is_empty() and int(state["ask"]["family"]) == city.households[2].id and state["ask"]["town"] == "Walea", "a family of means that takes asks to go to Walea")
	if (state["ask"] as Dictionary).is_empty():
		return
	check((LandCompanies.get_cards(city)[0]["buttons"] as Array).size() == 3, "it can be let go, held to leaving enough, or refused")
	var twin: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	twin.set_meta(LandCompanies.PART, true)
	LandCompanies.act(twin, {"part": "ask", "say": "last"})
	check(LandCompanies.get_ventures(twin)[0]["kind"] == "last" and int(twin.defense.front[FarLand.FELLED]["1:8"][LandCompanies.get_ventures(twin)[0]["what"]]) == 12, "held to it, it takes little")
	LandCompanies.act(city, {"part": "ask", "say": "yes"})
	var good: String = "wood" if LandCompanies.get_ventures(city)[0]["what"] == "woods" else "food"
	var own: int = TownLedger.get_share(city.households[2], good)
	var all: int = int(city.resources[good])
	month(city, 2)
	check(int(city.resources[good]) == all + 90 and TownLedger.get_share(city.households[2], good) == own + 60, "loads come home, a third of each to the town")
	# The place is left bare, and those who lived by it come.
	state = LandCompanies.get_state(city)
	var what: String = LandCompanies.get_ventures(city)[0]["what"]
	var there: Dictionary = {"woods": 0.1, "fish": 0.1, "sees": "take", "people": 800.0, "empty": -1, "folk": {0: 1.0}, "name": "Walea"}
	city.defense.front["year"] = 2
	FarLand.hear(city, world, {"towns": {8: there}, "stripped": [{"year": 1, "town": 8, "what": what, "by": "them", "own": true, "people": 70.0}]}, 2)
	check(LandCompanies.get_ventures(city)[0].has("over"), "with nothing left there its men come home")
	check((city.defense.front[TradeWake.COMING] as Array).size() == EconomyBalance.FAR_COME, "and families from there are on the road")
	var comer: Dictionary = TradeWake.take_next(city)
	check(str(TradeWake.get_source(comer)["why"]).contains("took the last of its"), "who say why")
	var newcomer: Household = Household.new(900)
	city.households.append(newcomer)
	TradeWake.settle_in(city, newcomer, comer)
	check(city.settlement.chronicle.any(func(entry: Dictionary) -> bool: return str(entry).contains("A family from Walea came to the gate")), "and the town remembers it")
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	again.set_meta(LandCompanies.PART, true)
	month(city, 8)
	month(again, 8)
	check(var_to_str(LandCompanies.get_state(again)) == var_to_str(LandCompanies.get_state(city)) and var_to_str(again.defense.front.get(FarLand.FELLED)) == var_to_str(city.defense.front.get(FarLand.FELLED)), "a saved game goes on the same")
	# A town found as its woods were left.
	var bare: City = town()
	var trees: int = bare.woodland.get_standing_timber()
	FarLand.thin(bare, 0.5)
	check(absf(float(bare.woodland.get_standing_timber()) / float(trees) - 0.5) < 0.05, "a taken town is found with the woods it has left")
	var without: City = ways.town()
	month(without, 40)
	check(LandCompanies.get_state(without).is_empty() and LandCompanies.get_cards(without).is_empty(), "without the part nothing happens")
