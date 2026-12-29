extends SceneTree

# The evening before a player's first town (EveningWindow, FirstEvening; docs/TOWN_UI.md): it opens for someone new and
# not for someone who has seen it, every scene can be played by clicks alone and left at any moment, the days wait for it,
# it changes nothing in the town, and what it says of the founders is what the town's own rules then do.

const MainScript = preload("res://scripts/main.gd")
const FOUNDING_SEED: int = 20261101

var failure_count: int = 0
var over: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	root.size = Vector2i(1366, 768)
	var main: Node2D = MainScript.new()
	main.use_authored_world = true
	main.teaches = true
	main.evening_over.connect(func() -> void: over += 1)
	root.add_child(main)
	main.rng.seed = FOUNDING_SEED
	await _settle()
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.world_map_view.request_region_entry(region.id)
	main.wait_for_neighbourhood_job()
	await _settle()
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	_check(main.found_player_city_at_pending_site(), "founding should open the town")
	await _settle()
	var city: City = main.cities[main.selected_city_index]
	await test_playing_it(main, city)
	await test_again(main, city)
	test_sending(city)
	test_views(city)
	test_the_wood(city)
	main.regional_terrain.wait_for_tasks()
	print("First evening validation: %s" % ("ok" if failure_count == 0 else "%d failures" % failure_count))
	quit(0 if failure_count == 0 else 1)

func test_playing_it(main: Node2D, city: City) -> void:
	var window: EveningWindow = main.evening_window
	_check(main.is_evening_open(), "a new player's first town opens on the evening before")
	_check(main.simulation_clock.is_paused, "and the days wait")
	var before: int = hash(var_to_str(GameState.capture_city(city)))
	_key(KEY_SPACE)
	await _settle()
	_check(main.simulation_clock.is_paused and main.is_evening_open(), "Space does not start the clock behind it")
	await _click(main, "do", "send")
	_check(window.last_sent >= 0, "a founder can be sent")
	await _click(main, "work", Building.BUILDING_TOOLMAKER)
	_check(window.work == Building.BUILDING_TOOLMAKER, "to another job too")
	await _click(main, "do", "next")
	for priority: String in FirstEvening.LEADS:
		await _click(main, "priority", priority)
		_check(window.priority == priority, "%s can be put first" % priority)
	await _click(main, "do", "back")
	_check(window.get_scene() == "send", "there is a way back")
	await _click(main, "do", "next")
	await _click(main, "do", "next")
	for how: String in FirstEvening.HOWS:
		await _click(main, "how", how)
		_check(window.how == how, "the wood can be come by: %s" % how)
	await _click(main, "do", "next")
	_check(window.get_scene() == "yours", "and it ends on what the player decides")
	await _click(main, "do", "next")
	_check(not main.is_evening_open() and over == 1, "then the morning comes, and it is remembered as seen")
	_check(city.influence.priority == CommunityPriority.NONE and hash(var_to_str(GameState.capture_city(city))) == before, "the town is exactly as it was")
	_check(not main.teaches, "it does not open twice")

func test_again(main: Node2D, city: City) -> void:
	_check((FirstYearGuide.get_card(city)["buttons"] as Array).any(func(b: Dictionary) -> bool: return b["action"]["action"] == "open_evening"), "the first word on the Overview leads to it")
	main.answer_town({"action": "open_evening"}, "")
	await _settle()
	_check(main.is_evening_open() and main.evening_window.scene == 0, "it can be played again from the start")
	_key(KEY_RIGHT)
	_key(KEY_ESCAPE)
	await _settle()
	_check(not main.is_evening_open(), "and left by Escape at any moment")
	city.construction.day += 400
	_check(not FirstEvening.get_intro(city, "send").begins_with("Tomorrow"), "years on it does not say the town begins tomorrow")
	city.construction.day -= 400

# Every founder has an answer to every job, and it is the one their calling gives.
func test_sending(city: City) -> void:
	for household: Household in city.households:
		for work: String in FirstEvening.WORKS:
			var said: Dictionary = FirstEvening.answer_sending(household, work)
			var fit: String = CultureEffects.get_calling_match(household.values, work)
			_check(not str(said["text"]).contains("%"), "whole words: %s" % said["text"])
			_check(said["tone"] == {CultureEffects.MATCH_GOOD: "good", CultureEffects.MATCH_POOR: "poor"}.get(fit, ""), "a %s at %s says so" % [fit, work])
	_check(CultureEffects.CALLING_POOR_MATCH_PERCENT == -25, "'three where another brings four' is still what a poor match costs")
	for calls: Array in CultureEffects.BUILDING_CALLINGS.values():
		for calling: String in calls:
			_check(FirstEvening.CALLED.has(calling), "%s has words" % calling)

func test_views(city: City) -> void:
	for priority: String in FirstEvening.LEADS:
		for household: Household in city.households:
			var view: Dictionary = CommunityPriority.get_view(city, household, priority)
			var tone: String = FirstEvening.get_view(city, household, priority)["tone"]
			_check((tone == "good") == (view["stance"] == CommunityPriority.SUPPORTS) and (tone == "poor") == (view["stance"] == CommunityPriority.OPPOSES), "a family's view is its own")

# With as much wood really in hand, the common store's call brings from each family what the evening said it would.
func test_the_wood(city: City) -> void:
	for household: Household in city.households:
		var keep: int = CommonCall.get_keep(city, household, "wood")
		TownLedger.set_share(household, "wood", keep + 40)
	for how: String in FirstEvening.HOWS:
		var plan: Dictionary = CommonCall.get_forecast(city, "wood", how)
		for household: Household in city.households:
			var keep: int = CommonCall.get_keep(city, household, "wood")
			var told: Dictionary = FirstEvening.get_outcome(city, household, how, keep + 40, keep)
			_check(int(told["hides"]) == int((plan["hide"] as Dictionary).get(household.id, 0)), "%s: what a family hides" % how)
			_check(int(told["units"]) >= int((plan["by"] as Dictionary).get(household.id, 0)), "%s: no family gives more than was said" % how)
			_check((int(told["units"]) == 0) == (plan["refuse"] as Array).has(household.id), "%s: who refuses" % how)
		var offered: int = city.households.reduce(func(sum: int, h: Household) -> int: return sum + int(FirstEvening.get_outcome(city, h, how, CommonCall.get_keep(city, h, "wood") + 40, CommonCall.get_keep(city, h, "wood"))["units"]), 0)
		var wanted: int = CommonCall.get_want(city, "wood")
		if how == CommonCall.BUY:
			wanted = mini(wanted, int(floor(float(CommonCall.get_purse(city)) / CommonCall.get_price(city, "wood"))))
		_check(int(plan["units"]) == mini(offered, wanted), "%s: %d in all of %d offered, %d wanted" % [how, int(plan["units"]), offered, wanted])

func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)

func _click(main: Node2D, what: String, value: String) -> void:
	main.queue_redraw()
	await _settle()
	for option: Dictionary in main.evening_window.action_options:
		if str(option.get(what, "")) == value:
			var event: InputEventMouseButton = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = true
			event.position = (option["rect"] as Rect2).get_center()
			_check(root.get_visible_rect().encloses(option["rect"]), "%s fits the window" % value)
			root.push_input(event)
			await _settle()
			return
	_check(false, "nothing to click for %s %s" % [what, value])

func _settle() -> void:
	for _frame in range(4):
		await process_frame

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("Failed: " + message)
