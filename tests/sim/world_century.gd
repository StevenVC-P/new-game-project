extends SceneTree

# A hundred years of a world with no player in it (line 8 of docs/DEFINITION_OF_DONE.md; the marks are in
# docs/LIVING_WORLD.md, set before it was first run). A line a world, then the marks. That a town the player takes keeps its
# people and goods exactly is checked in tests/taken_town_validation.gd.
#   --seeds=301-324  --years=100

const HARDSHIPS: Array[String] = [WorldTowns.HUNGER, WorldTowns.FEVER, WorldTowns.SACK]
# How far back a cause may lie, and what counts as growing, failing and living by trade.
const CAUSE_YEARS: int = 15
const MOVED: float = 0.25
const BY_TRADE: float = 0.1

var first: int = 301
var last: int = 324
var years: int = 100

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--seeds="):
			first = int(argument.trim_prefix("--seeds=").get_slice("-", 0))
			last = int(argument.trim_prefix("--seeds=").get_slice("-", 1))
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
	var worlds: Array[Dictionary] = []
	for world_seed: int in range(first, last + 1):
		worlds.append(live(world_seed))
		print("[CENTURY] %s" % JSON.stringify(worlds[-1]))
	judge(worlds)
	quit()

func live(world_seed: int) -> Dictionary:
	var world: WorldMapData = WorldGenerator.build(world_seed)
	var facts: Dictionary = {"living": true}
	var before: Dictionary = WorldTowns.get_founding_people(world)
	var began: int = Time.get_ticks_msec()
	var changed: Dictionary = {}
	var unexplained: int = 0
	var by_trade: float = 0.0
	var town_years: int = 0
	var owners: PackedInt32Array = WorldWars.get_founding_owners(world).duplicate()
	var state: Dictionary = {}
	for year: int in years:
		state = WorldWars.replay(world, 0, year + 1, facts)
		for region: int in owners.size():
			if state["owners"][region] != owners[region]:
				changed[region] = int(changed.get(region, 0)) + 1
				# Whoever holds it now, the world's own record must say how it came to them that year.
				if not (state["log"] as Array).any(func(entry: Dictionary) -> bool: return int(entry["year"]) == year):
					unexplained += 1
		owners = (state["owners"] as PackedInt32Array).duplicate()
		for id: int in state["towns"]:
			var town: Dictionary = state["towns"][id]
			if int(town["empty"]) < 0 and town.has("made"):
				town_years += 1
				by_trade += 1.0 if float(town["made"]) < float(town["people"]) * minf(1.0, float(town["food"])) * (1.0 - BY_TRADE) else 0.0
	var towns: Dictionary = state["towns"]
	var old: Array = before.keys().filter(func(id: int) -> bool: return towns.has(id))
	var log: Array = state["town_log"]
	var emptied: Array = log.filter(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.EMPTIED)
	var caused: Array = emptied.filter(func(gone: Dictionary) -> bool: return log.any(func(entry: Dictionary) -> bool: return entry["town"] == gone["town"] and HARDSHIPS.has(entry["kind"]) and int(entry["year"]) <= int(gone["year"]) and int(gone["year"]) - int(entry["year"]) <= CAUSE_YEARS))
	var held: Dictionary = {}
	for owner: int in owners:
		held[owner] = true
	return {
		"seed": world_seed, "ms": Time.get_ticks_msec() - began, "towns": old.size(),
		"people": [roundi(before.values().reduce(func(sum: float, people: int) -> float: return sum + people, 0.0)), roundi(towns.values().reduce(func(sum: float, town: Dictionary) -> float: return sum + float(town["people"]), 0.0))],
		"grew": old.filter(func(id: int) -> bool: return float(towns[id]["people"]) >= float(before[id]) * (1.0 + MOVED)).size(),
		"shrank": old.filter(func(id: int) -> bool: return float(towns[id]["people"]) <= float(before[id]) * (1.0 - MOVED)).size(),
		"emptied": emptied.size(), "caused": caused.size(),
		"settled_again": log.filter(func(entry: Dictionary) -> bool: return entry["kind"] == WorldTowns.SETTLED).size(),
		"founded": towns.size() - before.size(), "changed_hands": changed.values().reduce(func(sum: int, times: int) -> int: return sum + times, 0), "unexplained": unexplained,
		"by_trade": snappedf(by_trade / maxf(1.0, town_years), 0.001),
		"crowns": world.kingdoms.filter(func(kingdom: WorldMapData.Kingdom) -> bool: return held.has(kingdom.id)).size(), "of": world.kingdoms.size(),
	}

func judge(worlds: Array[Dictionary]) -> void:
	var count: Callable = func(passes: Callable) -> int: return worlds.filter(passes).size()
	var emptied: int = worlds.reduce(func(sum: int, world: Dictionary) -> int: return sum + int(world["emptied"]), 0)
	var caused: int = worlds.reduce(func(sum: int, world: Dictionary) -> int: return sum + int(world["caused"]), 0)
	print("[MARK] a tenth of the towns grew by a quarter and a tenth shrank by one: %d of %d worlds" % [count.call(func(w: Dictionary) -> bool: return int(w["grew"]) * 10 >= int(w["towns"]) and int(w["shrank"]) * 10 >= int(w["towns"])), worlds.size()])
	print("[MARK] towns were given up: %d of %d worlds; %d of %d with hunger, fever or war behind it" % [count.call(func(w: Dictionary) -> bool: return int(w["emptied"]) > 0), worlds.size(), caused, emptied])
	print("[MARK] land changed hands three times or more: %d of %d worlds; %d changes nobody recorded" % [count.call(func(w: Dictionary) -> bool: return int(w["changed_hands"]) >= 3), worlds.size(), worlds.reduce(func(sum: int, w: Dictionary) -> int: return sum + int(w["unexplained"]), 0)])
	print("[MARK] a tenth of the towns ate by trade in a year: %d of %d worlds" % [count.call(func(w: Dictionary) -> bool: return float(w["by_trade"]) >= 0.1), worlds.size()])
	print("[MARK] neither dying out nor bursting: %d of %d worlds; the most crowns lost in one %d" % [count.call(func(w: Dictionary) -> bool: return float(w["people"][1]) >= 0.5 * float(w["people"][0]) and float(w["people"][1]) <= 3.0 * float(w["people"][0])), worlds.size(), worlds.reduce(func(most: int, w: Dictionary) -> int: return maxi(most, int(w["of"]) - int(w["crowns"])), 0)])
