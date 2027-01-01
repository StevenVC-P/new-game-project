extends SceneTree

# The perils where a town feels them (Perils with "felt", TownShocks), docs/PERILS.md: its seasons and its raids are theirs and the
# older dice aren't asked, a band that is paid doesn't come, the ground breaks what it breaks and the town may mend it, ash
# smothers and then feeds, and the far towns and the crowns live under the same sky. A game begun without it is as it was.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_its_seasons_are_the_worlds()
	test_a_band_comes()
	test_paid_to_go()
	test_a_quake()
	test_ash()
	test_wildfire()
	test_saved()
	test_saved_with_a_band_near()
	test_old_games_stay_old()
	test_daughter()
	test_the_risk_is_told()
	test_one_sky()
	test_together()
	if failures > 0:
		push_error("Perils felt validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Perils felt validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town(more: Dictionary = {}) -> City:
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	TownWeather.turn_on(city, 5)
	Perils.turn_on(city, 5, {"wet": 0.3, "warm": 0.5, "river": 1.0, "coast": 0.0, "woods": 0.2, "hills": 1.0, "country": [1, 1], "lawless": 0.8, "law": ["no crown holds this land"], "hides": "the hills", "others": 0}.merged(more, true), true)
	return city

# The town's days for its weather, its perils and its defence alone.
func pass_days(city: City, days: int, each_day: Callable = Callable()) -> void:
	for _day: int in range(days):
		city.construction.day += 1
		city.day_of_year = posmod(city.construction.day - 1, Calendar.DAYS_PER_YEAR) + 1
		if each_day.is_valid():
			each_day.call()
		TownWeather.advance_day(city)
		Perils.advance_day(city)
		city.defense.advance_day()

func get_all(city: City, what: String) -> Array:
	return (city.perils["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["what"] == what)

func test_its_seasons_are_the_worlds() -> void:
	var city: City = make_town()
	var seen: Dictionary = {}
	pass_days(city, Calendar.DAYS_PER_YEAR * 12, func() -> void: city.resources["food"] = 0)
	var twin: City = make_town()
	pass_days(twin, 1)
	for _season: int in range(47):
		pass_days(twin, Calendar.DAYS_PER_YEAR / 4)
		_check(TownWeather.get_now(twin) == twin.perils["now"]["kind"], "the season the town has is the one the world sends")
		seen[TownWeather.get_now(twin)] = true
	_check(seen.size() >= 4, "and they differ: %s" % [seen.keys()])
	_check(city.weather["now"] == city.perils["now"]["kind"], "whatever else goes on")
	twin.weather["now"] = TownWeather.FLOOD
	_check(TownWeather.get_crop_factor(twin, true) < TownWeather.get_crop_factor(twin, false) and TownWeather.get_crop_factor(twin, false) < 1.0, "a flood drowns the fields by the water")
	_check(TownWeather.get_cards(twin)[0]["title"] == TownWeather.NAMES[TownWeather.FLOOD] and TownWeather.can_answer(twin), "and the town is told, and may answer")

func test_a_band_comes() -> void:
	var city: City = make_town()
	var warned: Array[int] = [0]
	pass_days(city, Calendar.DAYS_PER_YEAR * 4, func() -> void:
		city.resources["food"] = 20000
		warned[0] += 1 if city.defense.is_band_coming() else 0)
	_check(city.defense.raids > 0 and city.defense.raids == get_all(city, "comes").size(), "the bands that come are those of the log: %d, %d" % [city.defense.raids, get_all(city, "comes").size()])
	var days: Array = get_all(city, "comes").map(func(entry: Dictionary) -> int: return int(entry["day"]))
	_check(range(1, days.size()).all(func(index: int) -> bool: return days[index] - days[index - 1] >= EconomyBalance.PERIL_RESTS), "with half a year between them: %s" % [days])
	_check(warned[0] >= city.defense.raids * (EconomyBalance.BANDIT_WARNING_DAYS - 1), "each seen on the road first")
	_check(get_all(city, "comes").all(func(entry: Dictionary) -> bool: return int(entry["day"]) >= EconomyBalance.BANDITS_FROM_DAY), "and none in the first year")
	var poor: City = make_town()
	pass_days(poor, Calendar.DAYS_PER_YEAR * 4, func() -> void:
		for good: String in EconomyBalance.VALUE_IN_GRAIN:
			poor.resources[good] = 0
		poor.resources["food"] = 300)
	_check(poor.defense.raids == 0, "a poor town has none, and the older dice aren't asked")

func test_paid_to_go() -> void:
	var city: City = make_town()
	pass_days(city, Calendar.DAYS_PER_YEAR * 2, func() -> void:
		city.resources["food"] = 20000
		if city.defense.is_band_coming():
			city.defense.end_raid())
	_check(city.defense.raids == 0 and get_all(city, "comes").is_empty() and not get_all(city, "scatters").is_empty(), "a band paid or sent off doesn't come")

func test_a_quake() -> void:
	var city: City = make_town({"shocks": [{"year": 1, "season": 1, "kind": RestlessGround.QUAKE, "felt": 3.0, "why": "two lands grind together here", "name": ""}]})
	for index: int in range(20):
		city.buildings.append(Building.new(900 + index, Building.BUILDING_HOUSE if index % 2 == 0 else Building.BUILDING_FARM, Vector2i(2 + index, 2)))
	city.resources["food"] = 500
	city.resources["food_consumption_rate"] = 15
	city.resources["wood"] = 1000
	pass_days(city, Calendar.DAYS_PER_YEAR + Calendar.DAYS_PER_YEAR / 4 + 2)
	var shock: Dictionary = TownShocks.get_shock(city)
	_check(shock.get("kind", "") == RestlessGround.QUAKE and not (shock["works"] as Array).is_empty() and int(shock["homes"]) > 0, "a quake breaks workplaces and homes: %s" % shock)
	_check(int(city.resources["food"]) >= 450, "and leaves the town its next month's food")
	var broken: Array = city.buildings.filter(func(building: Building) -> bool: return (shock["works"] as Array).has(building.id))
	_check(broken.all(func(building: Building) -> bool: return building.maintenance_level <= 100 - EconomyBalance.SHOCK_WEAR), "broken is broken")
	var cards: Array[Dictionary] = TownShocks.get_cards(city)
	_check(cards.size() == 1 and cards[0]["buttons"].size() == 2, "the town may mend it or not: %s" % [cards])
	var wood: int = int(city.resources["wood"])
	var cost: int = TownShocks.get_cost(city)
	TownShocks.act(city, {"do": TownShocks.MEND})
	_check(int(city.resources["wood"]) == wood - cost and cost > 0 and broken.all(func(building: Building) -> bool: return building.maintenance_level == 100), "mended for the wood it said")
	TownShocks.act(city, {"do": TownShocks.MEND})
	_check(int(city.resources["wood"]) == wood - cost and not TownShocks.can_answer(city), "and once only")

func test_ash() -> void:
	var city: City = make_town({"shocks": [{"year": 1, "season": 1, "kind": RestlessGround.ASH, "felt": 1.5, "why": "the mountain woke", "name": "Mount Ember"}]})
	pass_days(city, Calendar.DAYS_PER_YEAR + Calendar.DAYS_PER_YEAR / 4 + 2)
	_check(TownShocks.get_crop(city) < 0.8 and TownShocks.get_cards(city)[0]["buttons"].is_empty(), "ash smothers the crops")
	pass_days(city, Calendar.DAYS_PER_YEAR)
	_check(TownShocks.get_crop(city) > 1.0, "and feeds them after")
	pass_days(city, Calendar.DAYS_PER_YEAR * 2)
	_check(TownShocks.get_crop(city) == 1.0, "for a while")

func test_wildfire() -> void:
	var city: City = make_town()
	for y: int in range(4, 12):
		for x: int in range(4, 12):
			city.local_map[y][x]["has_trees"] = true
	var stood: int = city.woodland.get_wooded_in_rect(Rect2i(4, 4, 8, 8)).size()
	var versions: Array = [city.woodland.land_version, city.logistics.layout_version]
	TownShocks.strike(city, TownShocks.WILDFIRE, 1.0, "the woods were dry")
	_check(city.woodland.land_version > versions[0] and city.logistics.layout_version > versions[1], "and routes and hunting know it")
	_check(stood > 0 and int(TownShocks.get_shock(city).get("burnt", 0)) > 0, "a fire burns a stretch of the woods: %d" % stood)

func test_saved() -> void:
	var city: City = make_town({"shocks": [{"year": 1, "season": 1, "kind": RestlessGround.QUAKE, "felt": 3.0, "why": "two lands grind together here", "name": ""}]})
	for index: int in range(10):
		city.buildings.append(Building.new(900 + index, Building.BUILDING_FARM, Vector2i(2 + index, 2)))
	var rich: Callable = func(town: City) -> void: town.resources["food"] = 20000
	pass_days(city, 460, rich.bind(city))
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(copy.perils == city.perils and not TownShocks.get_shock(copy).is_empty(), "a shock not yet answered is saved")
	pass_days(city, 700, rich.bind(city))
	pass_days(copy, 700, rich.bind(copy))
	_check(copy.perils == city.perils and copy.defense.raids == city.defense.raids and copy.resources["tools"] == city.resources["tools"], "and it all goes on the same after a load")

# Saved on the day a band is first seen on the road, in a game as it is saved on disk: it comes on its day, as strong, and takes the same.
func test_saved_with_a_band_near() -> void:
	var city: City = make_town()
	var rich: Callable = func(town: City) -> void: town.resources["food"] = 20000
	for _day: int in range(Calendar.DAYS_PER_YEAR * 4):
		if city.defense.is_band_coming():
			break
		pass_days(city, 1, rich.bind(city))
	_check(city.defense.is_band_coming() and not city.perils["band"].is_empty(), "a band is on the road")
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(copy.defense.raid_day == city.defense.raid_day and copy.defense.raid_strength == city.defense.raid_strength and copy.perils == city.perils, "and is saved there")
	for _day: int in range(EconomyBalance.BANDIT_WARNING_DAYS + 200):
		pass_days(city, 1, rich.bind(city))
		pass_days(copy, 1, rich.bind(copy))
	_check(city.defense.raids == 1 and copy.defense.raids == 1, "it comes, once: %d, %d" % [city.defense.raids, copy.defense.raids])
	_check(copy.perils == city.perils and copy.resources == city.resources, "and takes the same")

# A game begun before the perils keeps its dice, and so does every town it founds or takes.
func test_old_games_stay_old() -> void:
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	TownWeather.turn_on(city, 5)
	var state: Dictionary = GameState.capture_city(city)
	_check((state["fields"] as Dictionary).erase("perils"), "the perils are saved with the town")
	var old: City = GameState.restore_city(bytes_to_var(var_to_bytes(state)))
	_check(old.perils.is_empty() and not Perils.is_felt(old), "a save without them has none")
	var town: City = City.new("Daughter", Vector2(9, 9), City.ROLE_PLAYER, 3, 8)
	Perils.carry_on(old, town)
	var world: WorldMapData = WorldMaker.build(61)
	Perils.read_land(town, world, world.regions[3].centroid, 70)
	_check(town.perils.is_empty(), "nor has a town it founds")
	pass_days(old, Calendar.DAYS_PER_YEAR * 2, func() -> void: old.resources["food"] = 20000)
	_check(old.perils.is_empty() and TownShocks.get_cards(old).is_empty(), "and it stays so")

func test_daughter() -> void:
	var city: City = make_town()
	pass_days(city, 500, func() -> void: city.resources["food"] = 20000)
	var town: City = City.new("Daughter", Vector2(9, 9), City.ROLE_PLAYER, 3, 8)
	Perils.carry_on(city, town)
	_check(Perils.is_felt(town) and town.perils["season"] == city.perils["season"] and town.perils["band"].is_empty() and town.perils["log"].is_empty(), "a town founded from another has its years, and not its robbers")
	town.perils["land"]["lawless"] = 0.0
	_check(float(city.perils["land"]["lawless"]) == 0.8, "and its own record")

func test_the_risk_is_told() -> void:
	var city: City = make_town()
	city.resources["food"] = 20000
	Perils.reckon(city)
	var wanted: int = Perils.get_guard_wanted(city)
	_check(wanted > 0, "a rich town with no guard is told how many would do: %d" % wanted)
	city.perils["land"]["guard"] = wanted
	Perils.reckon(city)
	_check(float(city.perils["draws"]) < EconomyBalance.PERIL_BAND_LEAST, "and with so many no band lives off it: %.1f" % float(city.perils["draws"]))
	_check(Perils.get_guard_wanted(city) == 0 and Perils.describe_risk(city).size() >= 2, "in words")
	var started: int = Time.get_ticks_usec()
	city.perils["land"]["places"] = range(6).map(func(index: int) -> Dictionary: return {"name": "Near", "worth": 9000.0 + 5000.0 * index, "guard": 3 + index, "law": 0.6})
	Perils.reckon(city)
	print("  a month's reckoning with six towns near: %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))

func test_one_sky() -> void:
	var world: WorldMapData = WorldMaker.build(61)
	var kingdom: WorldMapData.Kingdom = world.kingdoms[0]
	var nation: Dictionary = NationCoin.describe(world.world_seed, kingdom)
	var before: Array = range(40).map(func(year: int) -> String: return NationPolicy.get_event(nation, year))
	WorldWeather.give_harvests(world, nation)
	var after: Array = range(40).map(func(year: int) -> String: return NationPolicy.get_event(nation, year))
	_check((nation["harvests"] as Array).size() == EconomyBalance.PERIL_YEARS and range(40).all(func(year: int) -> bool: return (before[year] == NationPolicy.WAR) == (after[year] == NationPolicy.WAR)), "a crown's wars are its own")
	var counted: Dictionary = {}
	for each: WorldMapData.Kingdom in world.kingdoms:
		var one: Dictionary = NationCoin.describe(world.world_seed, each)
		WorldWeather.give_harvests(world, one)
		for kind: String in one["harvests"]:
			counted[kind] = int(counted.get(kind, 0)) + 1
	print("  crowns' harvests over %d years: %s" % [EconomyBalance.PERIL_YEARS, counted])
	_check(int(counted.get(NationPolicy.POOR_HARVEST, 0)) > 0 and int(counted.get(NationPolicy.GOOD_YEARS, 0)) > 0, "its harvests are the weather's")
	# A far region's crop, on the whole fair, and the same two ways; and a game without it has the old one.
	var whole: float = 0.0
	var many: int = 0
	for region: WorldMapData.Region in world.regions:
		if region.id % 9 == 0:
			for year: int in range(1, 40):
				var crop: float = WorldWeather.get_crop(world, region.centroid, year)
				_check(crop > 0.3 and crop < 1.6, "within reason")
				whole += crop
				many += 1
	print("  a far region's crop, on the whole: %.3f" % (whole / many))
	_check(absf(whole / many - 1.0) < 0.05, "and fair on the whole: %.3f" % (whole / many))
	var old: Dictionary = {"nations": {}, "facts": {}}
	var new: Dictionary = {"nations": {}, "facts": {WorldWeather.SHARED: true}}
	_check(WorldTowns.get_harvest(world, old, -1, 3, 7) != WorldTowns.get_harvest(world, new, -1, 3, 7), "only games begun with it have it")
	# Years told of a place are the same however many are read, and a crown's whoever holds its towns now.
	var at: Vector2 = world.regions[3].centroid
	var few: Dictionary = TroubledCountry.read(world, at, {}, Vector2i.ONE, 60)
	var more: Dictionary = TroubledCountry.read(world, at, {}, Vector2i.ONE, 120)
	_check((more["years"]["rain"] as Array).slice(0, 61) == few["years"]["rain"] and (more["years"]["heard"] as Array).slice(0, 61) == few["years"]["heard"] and (more["shocks"] as Array).slice(0, (few["shocks"] as Array).size()) == few["shocks"], "reading on changes nothing read before")
	var fresh: WorldMapData = WorldMaker.build(61)
	WorldWars.get_founding_owners(fresh)
	for town: WorldMapData.Settlement in fresh.settlements:
		town.kingdom_id = -1
	var late: Dictionary = NationCoin.describe(fresh.world_seed, fresh.kingdoms[0])
	WorldWeather.give_harvests(fresh, late, 70)
	_check((late["harvests"] as Array).size() == 120 and (late["harvests"] as Array).slice(0, 60) == nation["harvests"], "and a crown's harvests are the same when its land has changed hands")
	# A nation the player founds: one sky for all its towns, and read on past the first years told.
	var own: Dictionary = {"id": world.kingdoms.size(), "name": "Free Testland", "region": world.regions[3].id, "year": 4, "metal": NationCoin.METALS[0]}
	OwnNation.add_kingdom(world, own)
	var ruled: Array[City] = [make_town(), make_town()]
	for index: int in range(2):
		ruled[index].nation = NationCoin.describe(world.world_seed, world.get_kingdom(own["id"]))
		ruled[index].resources["migration_month_index"] = 50
		WorldWeather.follow_crowns({"city": ruled[index], "position": world.regions[5 + index].centroid}, world)
	var early: Array = ruled[0].nation["harvests"]
	_check(early.size() == 60 and ruled[1].nation["harvests"] == early, "two towns of one nation have the same harvests")
	ruled[0].resources["migration_month_index"] = 12 * 70
	WorldWeather.follow_crowns({"city": ruled[0], "position": world.regions[5].centroid}, world)
	_check((ruled[0].nation["harvests"] as Array).size() == 120 and (ruled[0].nation["harvests"] as Array).slice(0, 60) == early, "and they go on past sixty years")
	# A town taken far off lives on its own land, and goes on counting its seasons as before.
	var taken: City = make_town()
	pass_days(taken, 500)
	var season: int = taken.perils["season"]
	Perils.read_land(taken, world, at, 70)
	_check(taken.perils["season"] == season and (taken.perils["land"]["years"]["rain"] as Array).size() == 121 and taken.perils["land"]["places"] == few["places"], "a town far off has its own sky")

# A quake under the sea and its wave are one trouble, and a fire is known to all who read the woods.
func test_together() -> void:
	var city: City = make_town({"shocks": [{"year": 1, "season": 1, "kind": RestlessGround.QUAKE, "felt": 2.0, "why": "the sea floor slides under this coast", "name": ""}, {"year": 1, "season": 1, "kind": RestlessGround.WAVE, "felt": 3.0, "why": "the sea floor shook far out", "name": ""}]})
	for index: int in range(30):
		city.buildings.append(Building.new(900 + index, Building.BUILDING_FARM, Vector2i(2 + index, 2)))
	city.resources["wood"] = 2000
	pass_days(city, Calendar.DAYS_PER_YEAR + Calendar.DAYS_PER_YEAR / 4 + 2)
	var shock: Dictionary = TownShocks.get_shock(city)
	var harmed: Array = city.buildings.filter(func(building: Building) -> bool: return building.maintenance_level < 100).map(func(building: Building) -> int: return building.id)
	_check(not harmed.is_empty() and harmed.all(func(id: int) -> bool: return (shock["works"] as Array).has(id)) and shock["kind"] == RestlessGround.WAVE, "all that both broke is on one card: %s, %s" % [harmed, shock])
	TownShocks.act(city, {"do": TownShocks.MEND})
	_check(city.buildings.all(func(building: Building) -> bool: return building.maintenance_level == 100), "and mending makes all of it whole")
