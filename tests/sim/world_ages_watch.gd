extends SceneTree

# How a world's crowns come into their ages with no player in it (WorldAges): each crown's four ways every 25 years, what
# was told of, and how long a history takes to work out with ages and without.
#   scripts/dev/godot_run.ps1 tests/sim/world_ages_watch.gd -Filter AGES -ScriptArgs "[--seeds=61,286] [--years=200] [--told=25]"

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var seeds: PackedStringArray = ["61", "286"]
	var years: int = 200
	var told: int = 25
	var step: int = 50
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--seeds="):
			seeds = argument.trim_prefix("--seeds=").split(",")
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
		elif argument.begins_with("--told="):
			told = int(argument.trim_prefix("--told="))
	for seed_value: String in seeds:
		var world: WorldMapData = WorldGenerator.build(int(seed_value))
		var began: int = Time.get_ticks_msec()
		var plain: Dictionary = WorldWars.replay(world, 0, years, {"living": true})
		var without: int = Time.get_ticks_msec() - began
		WorldWars.forget()
		began = Time.get_ticks_msec()
		WorldWars.replay(world, 0, years, {"living": true, WorldAges.SINCE: 0})
		var with: int = Time.get_ticks_msec() - began
		WorldWars.forget()
		var state: Dictionary = {}
		for year: int in range(0, years + 1, step):
			state = WorldWars.replay(world, 0, maxi(1, year), {"living": true, WorldAges.SINCE: 0})
			for kingdom: WorldMapData.Kingdom in world.kingdoms:
				var age: Dictionary = WorldAges.get_age(state, kingdom.id)
				if not age.is_empty():
					print("[AGES] %s y%d %-16s %-28s %s" % [seed_value, year, kingdom.name, WorldAges.name_of(age), " ".join(WorldAges.WAYS.map(func(way: String) -> String: return "%s %.2f" % [way.left(5), float(age["knows"][way])]))])
		var turned: Array = (state["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["kind"] in [WorldAges.ENTERED, WorldAges.LEFT])
		print("[AGES] %s: %d crowns, %d turns of an age in %d years (%d over); %d ms with, %d without" % [seed_value, world.kingdoms.size(), turned.size(), years, turned.filter(func(entry: Dictionary) -> bool: return entry["kind"] == WorldAges.LEFT).size(), with, without])
		for entry: Dictionary in turned.slice(0, told):
			print("[AGES]   y%d %s" % [int(entry["year"]) + 1, WorldAges.describe(world, entry)])
		var sum: Callable = func(from: Dictionary) -> int: return roundi((from["towns"] as Dictionary).values().reduce(func(all: float, town: Dictionary) -> float: return all + float(town["people"]), 0.0))
		print("[AGES] %s people with %d, without %d; land changed hands %d times with, %d without" % [seed_value, sum.call(state), sum.call(plain), count_wars(state), count_wars(plain)])
	quit()

static func count_wars(state: Dictionary) -> int:
	return (state["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["kind"] == "war").size()
