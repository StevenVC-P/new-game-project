class_name SelfCheck
extends Node

# Plays the finished build by itself, to prove an export works where no test script can run (tests/ isn't in it):
#
#   Hearthlines.exe -- --self-check=<folder> [--days=360]
#
# It starts a world, founds a town, plays some days on the real clock at the fastest speed and the rest at once, saves,
# loads, checks that both play on alike, and quits. The folder gets a picture of each screen and report.json: frame and
# day times, and "ok". Exit code 0 when all held. The player's saves and autosave are never touched.
# scripts/dev/export_build.ps1 runs it after each export.
#
#   Hearthlines.exe -- --self-check=<folder> --speed-from=<save> [--seconds=30] [--abreast=4,6,8,12]
#
# Only times a saved game instead: at each of the faster speeds, how long the frames took and whether the days kept up
# (docs/DEFINITION_OF_DONE.md, line 9), then what a day costs with its towns abreast
# (so many at once, for each number given) and one after another.

const ARGUMENT: String = "--self-check="
const SAVES: String = "user://self_check"
const SLOT: String = "Self check"
const CLOCK_SECONDS: float = 20.0
const DAYS_AFTER_LOAD: int = 10
const LOAD_LIMIT_MSEC: int = 120000

var app: Node = null
var folder: String = ""
var days: int = 360
var speed_from: String = ""
var seconds: float = CLOCK_SECONDS
var abreast: PackedStringArray = PackedStringArray()
var report: Dictionary = {"ok": false, "failed": [], "shots": []}

static func is_asked() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(argument: String) -> bool: return argument.begins_with(ARGUMENT))

func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARGUMENT):
			folder = argument.trim_prefix(ARGUMENT)
		elif argument.begins_with("--days="):
			days = int(argument.trim_prefix("--days="))
		elif argument.begins_with("--speed-from="):
			speed_from = argument.trim_prefix("--speed-from=")
		elif argument.begins_with("--seconds="):
			seconds = float(argument.trim_prefix("--seconds="))
		elif argument.begins_with("--abreast="):
			abreast = argument.trim_prefix("--abreast=").split(",")
	DirAccess.make_dir_recursive_absolute(folder)
	# A season's autosave goes here too, not over the player's.
	app.store = SaveStore.new(SAVES)
	run()

func run() -> void:
	report["version"] = str(ProjectSettings.get_setting("application/config/version"))
	report["debug_build"] = OS.is_debug_build()
	report["screen"] = str(DisplayServer.window_get_size())
	await get_tree().create_timer(0.5).timeout
	if speed_from != "":
		await time_a_save()
		finish()
		return
	await shot("1_title")
	var started: int = Time.get_ticks_msec()
	await app.start_game({})
	await get_tree().process_frame
	report["world_ms"] = Time.get_ticks_msec() - started
	await shot("2_world")
	if not await found_a_town():
		finish()
		return
	await shot("4_town")
	var game: Node = app.game
	var town: City = game.cities[game.selected_city_index]
	report["town"] = town.name
	await play_on_the_clock(game)
	await play_at_once(game, town)
	await shot("5_later")
	expect(not town.households.is_empty(), "someone still lives in the town")
	report["people"] = town.get_total_population()
	report["families"] = town.households.size()
	report["date"] = game.world_calendar.get_formatted_date()
	await save_and_load(game)
	finish()

# The open land nearest the middle of the first region that has any.
func found_a_town() -> bool:
	var game: Node = app.game
	for region: WorldMapData.Region in game.world_map_data.regions:
		game.on_world_region_entry_requested(region.id)
		var deadline: int = Time.get_ticks_msec() + LOAD_LIMIT_MSEC
		while game.is_neighbourhood_pending() and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		await get_tree().process_frame
		if game.region_founding_sites.is_empty():
			continue
		await shot("3_region")
		var middle: Vector2 = Vector2(game.region_map_size) * 0.5
		var sites: Array = game.region_founding_sites.duplicate()
		sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(middle) < Vector2(b).distance_to(middle))
		for site: Vector2i in sites.slice(0, 20):
			if game.set_pending_founding_tile(site) and game.found_player_city_at_pending_site():
				report["region"] = region.name
				return true
	expect(false, "a town can be founded somewhere")
	return false

func time_a_save() -> void:
	var state: Dictionary = SaveStore.new(SAVES).read_state(speed_from) if speed_from.ends_with(".save") else bytes_to_var(FileAccess.get_file_as_bytes(speed_from))
	expect(not state.is_empty(), "the save can be read")
	if state.is_empty():
		return
	var started: int = Time.get_ticks_msec()
	await app.start_game(state)
	for _frame in range(3):
		await get_tree().process_frame
	var game: Node = app.game
	report["load_ms"] = Time.get_ticks_msec() - started
	var towns: Array = game.cities.filter(func(city: City) -> bool: return city.is_player_city() and not city.households.is_empty())
	report["towns"] = towns.size()
	report["families"] = towns.reduce(func(sum: int, city: City) -> int: return sum + city.households.size(), 0)
	report["speeds"] = {}
	DayRunner.watching = true
	for index: int in range(1, game.simulation_clock.speed_options.size()):
		await play_on_the_clock(game, index)
		var speed: Dictionary = game.simulation_clock.speed_options[index]
		report["speeds"][speed["label"]] = {"days": report["fastest_days"], "due": int(seconds * float(speed["multiplier"]) / game.simulation_clock.day_seconds_at_1x), "frame_ms": report["frame_ms"]}
	DayRunner.watching = false
	report["long_parts"] = DayRunner.long
	report["town_days"] = {}
	var usual: int = DayRunner.most_abreast
	for count: String in abreast:
		DayRunner.most_abreast = int(count)
		await play_at_once(game, towns[0], 30)
		report["town_days"][count + " abreast"] = report["day_ms"]
	DayRunner.most_abreast = usual
	for in_turn: bool in [false, true]:
		DayRunner.in_turn = in_turn
		await play_at_once(game, towns[0], 40)
		report["town_days"]["in_turn" if in_turn else "abreast"] = report["day_ms"]
	DayRunner.in_turn = false

# What a player sees: the clock at its fastest (or at a speed of its own), frames counted.
func play_on_the_clock(game: Node, speed: int = -1) -> void:
	game.auto_pause_decisions = false
	game.simulation_clock.is_paused = false
	game.simulation_clock.set_speed_by_index(speed if speed >= 0 else game.simulation_clock.speed_options.size() - 1)
	var day: int = game.world_calendar.total_days_elapsed
	var frames: Array[float] = []
	var began: int = Time.get_ticks_usec()
	var last: int = began
	while Time.get_ticks_usec() - began < seconds * 1000000.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	game.simulation_clock.is_paused = true
	frames.sort()
	report["fastest_days"] = game.world_calendar.total_days_elapsed - day
	report["frame_ms"] = {"middle": snappedf(frames[frames.size() / 2], 0.1), "worst_in_100": snappedf(frames[int(frames.size() * 0.99)], 0.1), "worst": snappedf(frames[-1], 0.1), "over_50": frames.filter(func(ms: float) -> bool: return ms > 50.0).size(), "frames": frames.size()}
	expect(int(report["fastest_days"]) > 0, "time passes on the clock")

func play_at_once(game: Node, town: City, count: int = -1) -> void:
	var costs: Array[float] = []
	for day in range(count if count >= 0 else maxi(0, days - int(report["fastest_days"]))):
		var began: int = Time.get_ticks_usec()
		game.run_simulation_day()
		costs.append((Time.get_ticks_usec() - began) / 1000.0)
		if day % 10 == 0:
			await get_tree().process_frame
		if town.households.is_empty():
			break
	if costs.is_empty():
		return
	costs.sort()
	report["day_ms"] = {"middle": snappedf(costs[costs.size() / 2], 0.1), "worst": snappedf(costs[-1], 0.1), "days": costs.size()}

func save_and_load(game: Node) -> void:
	var store: SaveStore = SaveStore.new(SAVES)
	expect(store.write(SLOT, GameState.describe(game, SLOT), GameState.capture(game)) == OK, "the game saves")
	var index: int = game.selected_city_index
	for _day in range(DAYS_AFTER_LOAD):
		game.run_simulation_day()
	var played: Dictionary = GameState.capture_city(game.cities[index])
	var state: Dictionary = store.read_state(store.slot_path(SLOT))
	var started: int = Time.get_ticks_msec()
	await app.start_game(state)
	for _frame in range(3):
		await get_tree().process_frame
	report["load_ms"] = Time.get_ticks_msec() - started
	app.game.simulation_clock.is_paused = true
	await shot("6_loaded")
	for _day in range(DAYS_AFTER_LOAD):
		app.game.run_simulation_day()
	expect(GameState.capture_city(app.game.cities[index]) == played, "a loaded game plays on exactly as the one it was saved from")

func shot(title: String) -> void:
	for _frame in range(4):
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(title + ".png"))
	report["shots"].append(title)

func expect(held: bool, what: String) -> void:
	if not held:
		report["failed"].append(what)

func finish() -> void:
	report["ok"] = report["failed"].is_empty()
	var file: FileAccess = FileAccess.open(folder.path_join("report.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	CrashRecord.end()
	get_tree().quit(0 if report["ok"] else 1)
