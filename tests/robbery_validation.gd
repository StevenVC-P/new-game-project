extends SceneTree

# Robbery as a trade with a going rate (Robbery), docs/PERILS.md: riches draw robbers, guards and law turn them away to someone
# else, hunger makes more of them, and the rate rises and falls between the two as a price does.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_reward()
	test_risk()
	test_it_takes_a_band()
	test_guarding_one_sends_them_to_the_next()
	test_the_going_rate()
	test_in_a_world()
	if failures > 0:
		push_error("Robbery validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Robbery validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make(worth: float, guard: int = 0, law: float = 0.5) -> Dictionary:
	return {"worth": worth, "guard": guard, "law": law}

func men(places: Array, honest: float = 1.0) -> Array:
	return Robbery.settle(places, honest)["men"]

func test_reward() -> void:
	var last: float = -1.0
	for worth: float in [500.0, 4000.0, 8000.0, 16000.0, 32000.0]:
		var here: float = men([make(worth)])[0]
		_check(here > last, "more to take, more robbers: %.0f holds %.2f" % [worth, here])
		last = here
	_check(men([make(500.0)])[0] < 1.0, "and hardly any for next to nothing")

func test_risk() -> void:
	for law: float in [0.1, 0.5, 0.9]:
		var last: float = INF
		for guard: int in [0, 1, 2, 4, 8, 16]:
			var here: float = men([make(24000.0, guard, law)])[0]
			_check(here <= last, "more guard, fewer robbers")
			last = here
		_check(last == 0.0, "and enough guard, none")
	_check(men([make(24000.0, 0, 0.1)])[0] > men([make(24000.0, 0, 0.9)])[0], "more law, fewer robbers")

# One man gets nothing past a guard: there it is a band or nobody.
func test_it_takes_a_band() -> void:
	var guarded: Dictionary = make(40000.0, 3)
	_check(Robbery.get_pay(guarded, 1.0) < Robbery.get_pay(guarded, 6.0) and Robbery.get_pay(guarded, 30.0) < Robbery.get_pay(guarded, 6.0), "a band gets past a guard, and too many share too little")
	for worth: int in range(4000, 60000, 4000):
		var here: float = men([make(worth, 3)])[0]
		_check(here == 0.0 or here >= 2.0, "nobody robs a guarded place alone: %.2f" % here)

func test_guarding_one_sends_them_to_the_next() -> void:
	var before: Array = men([make(16000.0), make(16000.0), make(12000.0)])
	var after: Array = men([make(16000.0, 8), make(16000.0), make(12000.0)])
	_check(after[0] < before[0] and after[1] > before[1] and after[2] >= before[2], "guard one town and its robbers go to the next: %s, %s" % [before, after])
	_check(after[0] + after[1] + after[2] < before[0] + before[1] + before[2], "though not all of them")
	var beside: Array = men([make(8000.0), make(60000.0)])
	_check(beside[1] > 2.0 * beside[0], "a rich neighbour with no guard draws most of them")

func test_the_going_rate() -> void:
	var places: Array = [make(12000.0), make(8000.0, 1), make(20000.0, 3)]
	var fair: Dictionary = Robbery.settle(places, Robbery.get_honest(0.0, 0.0, false))
	var hungry: Dictionary = Robbery.settle(places, Robbery.get_honest(1.5, 0.5, false))
	_check(hungry["rate"] < fair["rate"] and hungry["men"][0] > fair["men"][0], "in hungry years more rob, for less")
	_check(Robbery.get_honest(0.0, 0.0, false) == 1.0 and Robbery.get_honest(0.0, 0.0, true) < 1.0 and Robbery.get_honest(0.0, 1.0, false) < 1.0 and Robbery.get_honest(9.0, 1.0, true) == EconomyBalance.ROB_HONEST_LEAST, "hunger, failing neighbours and war each cut an honest living")
	_check(float(fair["rate"]) > 1.0, "no one robs for less than honest work pays")

func test_in_a_world() -> void:
	var world: WorldMapData = WorldMaker.build(61)
	var held: int = 0
	for index: int in range(0, world.settlements.size(), 12):
		var places: Array = Robbery.get_places(world, world.settlements[index].position)
		_check(places.size() <= WorldWeather.TOWNS_NEAR and places[0]["name"] == world.settlements[index].name, "the nearest first")
		for place: Dictionary in places:
			_check(float(place["worth"]) > 0.0 and int(place["guard"]) > 0 and float(place["law"]) >= 0.0 and float(place["law"]) <= 1.0, "each a place")
		held += 1 if men(places, 0.5)[0] > 0.0 else 0
	_check(held > 0, "in hungry years some of the world's towns have robbers")
