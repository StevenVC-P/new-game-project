extends SceneTree

# The world's moving weather and its plates (WorldWeather, RestlessGround), docs/PERILS.md: the same world has the same years however
# they are asked for, neighbours share them, they go with the wind, what is heard of upwind comes truer than chance, the ground
# shakes only by the edges of the plates, waves reach only coasts, and a great eruption chills everyone.

const YEARS: int = 40

var failures: int = 0
var world: WorldMapData

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	world = WorldMaker.build(61)
	test_the_same_however_asked()
	test_neighbours_share()
	test_goes_with_the_wind()
	test_mountains_weaken()
	test_hearing_is_worth_something()
	test_turnings()
	test_shakes_only_by_edges()
	test_waves_reach_coasts()
	test_ash_and_veil()
	test_a_town_is_told()
	if failures > 0:
		push_error("World weather validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("World weather validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func get_places() -> Array:
	return world.regions.filter(func(region: WorldMapData.Region) -> bool: return region.id % 10 == 0).map(func(region: WorldMapData.Region) -> Vector2: return region.centroid)

func test_the_same_however_asked() -> void:
	var again: WorldMapData = WorldMaker.build(61)
	_check(again.faults == world.faults and not world.faults.is_empty(), "the same world has the same edges")
	var at: Vector2 = get_places()[3]
	# Late years first in one, early ones first in the other.
	WorldWeather.get_run(again, at, WorldWeather.RAIN, 35)
	_check(WorldWeather.get_years(again, at, -1, YEARS) == WorldWeather.get_years(world, at, -1, YEARS), "and the same years, in whatever order they are asked for")
	_check(RestlessGround.get_shocks(again, at, 1.0, 1, YEARS) == RestlessGround.get_shocks(world, at, 1.0, 1, YEARS), "and the same shocks")
	var some: Array = RestlessGround.get_shocks(world, at, 1.0, 1, 400).filter(func(shock: Dictionary) -> bool: return int(shock["year"]) <= 100)
	_check(some == RestlessGround.get_shocks(world, at, 1.0, 1, 100), "and no others when more years are read")
	var other: WorldMapData = WorldMaker.build(62)
	_check(WorldWeather.get_years(other, at, -1, YEARS) != WorldWeather.get_years(world, at, -1, YEARS), "another world has its own")

func test_neighbours_share() -> void:
	var near: float = 0.0
	var far: float = 0.0
	for at: Vector2 in get_places():
		for year: int in range(1, 20):
			var here: float = WorldWeather.get_run(world, at, WorldWeather.RAIN, year)
			_check(here >= -1.0 and here <= 1.0, "between the driest and the wettest")
			near += absf(here - WorldWeather.get_run(world, world.wrap_position(at + Vector2(120.0, 0.0)), WorldWeather.RAIN, year))
			far += absf(here - WorldWeather.get_run(world, world.wrap_position(at + Vector2(world.world_size.x * 0.5, 0.0)), WorldWeather.RAIN, year))
	_check(near * 3.0 < far, "neighbours have the same years, and far countries their own: %.1f, %.1f" % [near, far])

func test_goes_with_the_wind() -> void:
	_check(WorldWeather.get_wind(48.0) > 0.9 and WorldWeather.get_wind(-48.0) > 0.9 and WorldWeather.get_wind(12.0) < -0.9, "westerlies in the middle latitudes, trades by the equator")
	var went: int = 0
	for year: int in range(1, 60):
		for spell: Dictionary in WorldWeather.get_born(world, year):
			var from: Vector2 = spell["at"][0]
			var wind: float = WorldWeather.get_wind(world.latitude_at(from.y))
			_check((spell["at"] as Array).size() >= 2, "a spell lives a year or two at least")
			if absf(wind) > 0.95 and absf(WorldWeather.get_wind(world.latitude_at(spell["at"][1].y))) > 0.95 and wind * WorldWeather.get_wind(world.latitude_at(spell["at"][1].y)) > 0.0:
				went += 1
				_check(world.wrapped_delta_x(from.x, spell["at"][1].x) * wind > 0.0, "it goes the way the wind blows")
	_check(went > 50, "and there were some to see: %d" % went)

func test_mountains_weaken() -> void:
	var weaker: int = 0
	var whole: int = 0
	for year: int in range(1, 60):
		for spell: Dictionary in WorldWeather.get_born(world, year):
			var last: int = (spell["at"] as Array).size() - 1
			if float(spell["left"][last]) < EconomyBalance.SPELL_AGES[last] - 0.01:
				weaker += 1
			else:
				whole += 1
	_check(weaker > 0 and whole > weaker, "some spells break on the mountains, and most meet none: %d, %d" % [weaker, whole])

func test_hearing_is_worth_something() -> void:
	var ever: Vector2 = Vector2.ZERO
	var warned: Vector2 = Vector2.ZERO
	for at: Vector2 in get_places():
		var years: Dictionary = WorldWeather.get_years(world, at, 0, YEARS)
		for year: int in range(1, YEARS):
			var dry: float = 1.0 if float(years["rain"][year]) < -0.4 else 0.0
			ever += Vector2(dry, 1.0)
			for word: Dictionary in years["heard"][year - 1]:
				if word["of"] == WorldWeather.RAIN and float(word["strength"]) < 0.0:
					_check(str(word["town"]) != "", "it is heard from somewhere")
					warned += Vector2(dry, 1.0)
	_check(warned.y > 20 and warned.x / warned.y > 1.5 * ever.x / ever.y and warned.x < warned.y, "a drought heard of upwind comes oftener than chance, and not always: %s against %s" % [warned, ever])

func test_turnings() -> void:
	var turned: Array = range(-5, 60).filter(func(year: int) -> bool: return WorldWeather.is_turning(world, year))
	_check(turned.size() >= 3 and turned.all(func(year: int) -> bool: return year > 0), "turnings come round, and none before the first year: %s" % [turned])
	var dry: Array = get_places().filter(func(at: Vector2) -> bool: return world.terrain_at(at).g < 0.3)
	var wetter: float = 0.0
	for at: Vector2 in dry:
		for year: int in turned:
			wetter += WorldWeather.get_run(world, at, WorldWeather.RAIN, year) - WorldWeather.get_run(world, at, WorldWeather.RAIN, year - 1)
	_check(not dry.is_empty() and wetter > 0.0, "dry country is wet in them")

func test_shakes_only_by_edges() -> void:
	var quakes: int = 0
	var quiet: int = 0
	for region: WorldMapData.Region in world.regions:
		var nearest: float = INF
		for fault: Dictionary in world.faults:
			nearest = minf(nearest, world.wrapped_distance(region.centroid, fault["at"]))
		var shocks: Array = RestlessGround.get_shocks(world, region.centroid, 0.0, 1, 100)
		var felt: int = shocks.filter(func(shock: Dictionary) -> bool: return shock["kind"] == RestlessGround.QUAKE).size()
		quakes += felt
		quiet += 1 if felt == 0 else 0
		_check(felt == 0 or nearest < EconomyBalance.QUAKE_REACH * 3.0, "no quake far from an edge")
		for index: int in range(1, shocks.size()):
			_check(int(shocks[index]["year"]) >= int(shocks[index - 1]["year"]), "in order")
		_check(shocks.all(func(shock: Dictionary) -> bool: return str(shock["why"]) != "" and int(shock["year"]) >= 1 and int(shock["year"]) <= 100), "each in its years and with a cause")
	_check(quakes > 0 and quiet * 2 > world.regions.size(), "some places shake, and most never do: %d quakes, %d of %d quiet" % [quakes, quiet, world.regions.size()])
	var flat: WorldMapData = WorldMapData.new()
	flat.world_size = world.world_size
	_check(RestlessGround.get_mountains(flat).is_empty() and RestlessGround.get_shocks(flat, Vector2(500.0, 500.0), 1.0, 1, 100).is_empty(), "a world made without plates never shakes")

func test_waves_reach_coasts() -> void:
	var waves: int = 0
	for region: WorldMapData.Region in world.regions:
		var is_wave: Callable = func(shock: Dictionary) -> bool: return shock["kind"] == RestlessGround.WAVE
		waves += RestlessGround.get_shocks(world, region.centroid, 1.0, 1, 200).filter(is_wave).size()
		_check(not RestlessGround.get_shocks(world, region.centroid, 0.3, 1, 200).any(is_wave), "no wave inland")
	_check(waves > 0, "and some on the coasts")

func test_ash_and_veil() -> void:
	var mountains: Array = RestlessGround.get_mountains(world)
	_check(mountains.size() >= 3, "there are fire mountains")
	var names: Dictionary = {}
	for mountain: Dictionary in mountains:
		names[mountain["name"]] = true
		_check(world.terrain_at(mountain["at"]).r > 0.0, "on land")
	_check(names.size() == mountains.size(), "each with its own name")
	var from: Vector2 = Vector2(1000.0, world.world_size.y * 0.5)
	for y: int in range(0, int(world.world_size.y), 20):
		if WorldWeather.get_wind(world.latitude_at(y)) > 0.95:
			from.y = y
			break
	_check(RestlessGround.get_ash(world, from + Vector2(300.0, 0.0), from, 2.0) > 0.5 and RestlessGround.get_ash(world, from - Vector2(300.0, 0.0), from, 2.0) == 0.0, "ash falls down the wind and not up it")
	var veiled: int = -1
	for year: int in range(1, 600):
		if RestlessGround.get_veil(world, year) >= EconomyBalance.VEIL:
			veiled = year
			break
	_check(veiled > 0, "a great eruption comes in some hundreds of years")
	var bare: WorldMapData = WorldMaker.build(61)
	bare.faults.clear()
	bare.fires.clear()
	var chilled: float = 0.0
	for at: Vector2 in get_places():
		chilled += WorldWeather.get_run(world, at, WorldWeather.COLD, veiled) - WorldWeather.get_run(bare, at, WorldWeather.COLD, veiled)
	_check(chilled / get_places().size() > 0.2, "and the year after is colder everywhere: %.2f" % (chilled / get_places().size()))

# What a town's log says of it, and what it does to the country round about.
func test_a_town_is_told() -> void:
	var land: Dictionary = TroubledCountry.read(world, get_places()[3], {}, Vector2i.ONE, YEARS)
	_check((land["years"]["rain"] as Array).size() == YEARS + 1 and int(land["years"]["from"]) == -1, "a town founded in a world is told its years")
	land["shocks"] = [{"year": 2, "season": 1, "kind": RestlessGround.QUAKE, "felt": 2.0, "why": "two lands grind together here", "name": ""}]
	land["years"]["heard"][3] = [{"of": WorldWeather.RAIN, "strength": -0.8, "town": "Farholm"}]
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	Perils.turn_on(city, 61, land)
	for _day: int in range(Calendar.DAYS_PER_YEAR * 3):
		city.construction.day += 1
		city.day_of_year = posmod(city.construction.day - 1, Calendar.DAYS_PER_YEAR) + 1
		Perils.advance_day(city)
	var told: Array = (city.perils["log"] as Array).map(func(entry: Dictionary) -> String: return Perils.tell(entry))
	_check(told.any(func(line: String) -> bool: return line.begins_with("An earthquake") and line.contains("two lands grind together")), "the quake is told of, with its cause: %s" % [told])
	_check(told.any(func(line: String) -> bool: return line.contains("rains are failing round Farholm")), "and so is what the travellers say: %s" % [told])
