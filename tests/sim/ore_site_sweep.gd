extends SceneTree

# Finds ore towns for the harness (docs/TOOLS_LINE_BRIEF.md, Measures: 8+ iron tiles and 40+ woods
# tiles within 6 of them, on the generated town map). The divergence pool draws 4 random sites in 60
# regions and only 1 of 222 qualifies, so this looks where iron is: in every frontier region it takes the
# valid founding tiles, counts the regional iron around each (a prefilter), builds the town maps of the
# best-placed ones and counts iron and woods on them exactly as divergence_check.gd does.
#
#   <godot> --headless --path . --script res://tests/sim/ore_site_sweep.gd -- [--per-region=N] [--min-proxy=N] [--gap=N]
# Output: "[ORE] CAND region <id> <name> | x y | seed S | iron I | woods W | proxy P | global gx gy" per built site.
# Write it to a file; tests/sim/ore_sites.json is chosen from it (see ore_sites_run.txt).

const MainScript = preload("res://scripts/main.gd")
const Divergence = preload("res://tests/sim/divergence_check.gd")
const OreSites = preload("res://tests/sim/ore_sites.gd")

# Regional tiles each way the town map reads (LocalCityMapGenerator.regional_reach for 64x44).
const REACH: Vector2i = Vector2i(12, 9)

var per_region: int = 40
var min_proxy: int = 2
var gap: int = 6

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--per-region="):
			per_region = int(argument.trim_prefix("--per-region="))
		elif argument.begins_with("--min-proxy="):
			min_proxy = int(argument.trim_prefix("--min-proxy="))
		elif argument.begins_with("--gap="):
			gap = int(argument.trim_prefix("--gap="))
	var started: int = Time.get_ticks_msec()
	var context: Dictionary = OreSites.open()
	var terrain: RegionalTerrain = context["terrain"]
	var size: Vector2i = MainScript.NEIGHBOURHOOD_SIZE
	var built: int = 0
	var qualifying: int = 0
	_report("frontier regions %d, per region %d, min proxy %d, gap %d" % [(context["frontier"] as Array).size(), per_region, min_proxy, gap])
	for region: WorldMapData.Region in context["frontier"]:
		var window: Dictionary = OreSites.window_of(context, region)
		var tiles: Array = window["tiles"]
		# Summed-area table of regional iron in the window.
		var stride: int = size.x + 1
		var sums: PackedInt32Array = PackedInt32Array()
		sums.resize(stride * (size.y + 1))
		for y in range(size.y):
			for x in range(size.x):
				var iron: int = 1 if str((tiles[y][x] as Dictionary).get("resource", "none")) == "iron" else 0
				sums[(y + 1) * stride + x + 1] = iron + sums[y * stride + x + 1] + sums[(y + 1) * stride + x] - sums[y * stride + x]
		var no_cities: Array[City] = []
		var scored: Array = []
		for y in range(size.y):
			for x in range(size.x):
				if not FoundingSiteHelper.is_valid_founding_tile(tiles, no_cities, Vector2i(x, y), MainScript.MIN_CITY_DISTANCE):
					continue
				var x0: int = maxi(0, x - REACH.x)
				var y0: int = maxi(0, y - REACH.y)
				var x1: int = mini(size.x, x + REACH.x + 1)
				var y1: int = mini(size.y, y + REACH.y + 1)
				var proxy: int = sums[y1 * stride + x1] - sums[y0 * stride + x1] - sums[y1 * stride + x0] + sums[y0 * stride + x0]
				if proxy >= min_proxy:
					scored.append({"x": x, "y": y, "proxy": proxy})
		# Best proxy first, ties by position; spaced so the built maps are not near copies.
		scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["proxy"] != b["proxy"]:
				return a["proxy"] > b["proxy"]
			return a["y"] < b["y"] or (a["y"] == b["y"] and a["x"] < b["x"]))
		var picked: Array = []
		for candidate: Dictionary in scored:
			if picked.size() >= per_region:
				break
			var apart: bool = true
			for other: Dictionary in picked:
				if maxi(absi(int(candidate["x"]) - int(other["x"])), absi(int(candidate["y"]) - int(other["y"]))) < gap:
					apart = false
					break
			if apart:
				picked.append(candidate)
		for candidate: Dictionary in picked:
			var site_tile: Vector2i = Vector2i(int(candidate["x"]), int(candidate["y"]))
			var seed_value: int = absi(hash([region.id, site_tile.x, site_tile.y, "ore"])) % 4294967295
			var site: Dictionary = OreSites.make_site(context, region, window, site_tile, seed_value)
			var counted: Array = Divergence.count_iron_and_woods(site["map"])
			built += 1
			if int(counted[0]) >= Divergence.ORE_MIN_IRON_TILES and int(counted[1]) >= Divergence.ORE_MIN_WOODS:
				qualifying += 1
			var global_site: Vector2i = site["global"]
			_report("CAND region %d %s | %d %d | seed %d | iron %d | woods %d | proxy %d | global %d %d" % [region.id, region.name, site_tile.x, site_tile.y, seed_value, int(counted[0]), int(counted[1]), int(candidate["proxy"]), global_site.x, global_site.y])
	terrain.wait_for_tasks()
	_report("DONE built %d maps, %d qualify, %.0f s" % [built, qualifying, (Time.get_ticks_msec() - started) / 1000.0])
	quit()

func _report(text: String) -> void:
	print("[ORE] " + text)
