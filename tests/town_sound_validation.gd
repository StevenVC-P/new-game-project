extends SceneTree

# What the game sounds like (TownSound): every sound is there, loops loop, and what is heard follows the town.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_every_sound_is_there()
	test_the_mix()
	test_what_is_worth_a_sound()
	if failures > 0:
		push_error("Town sound validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Town sound validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func test_every_sound_is_there() -> void:
	var sound: TownSound = TownSound.new()
	root.add_child(sound)
	for name: String in TownSound.EFFECTS:
		_check(sound.get_stream("fx_" + name) != null, "the sound for %s" % name)
	for name: String in TownSound.SEASON_TUNES:
		var tune: AudioStream = sound.get_stream("music_" + name)
		_check(tune != null and tune.get_length() > 40.0, "a tune for %s" % name)
	for name: String in TownSound.LOOPS:
		var loop: AudioStreamWAV = sound.get_stream("loop_" + name)
		_check(loop != null and loop.loop_mode == AudioStreamWAV.LOOP_DISABLED and loop.get_length() > 20.0 and loop.get_length() > 3.0 * TownSound.OVERLAP, "%s is long enough to be handed over, and never jumps back to its start" % name)
		sound.keep_going(sound.players[name], 1.0)
		_check((sound.players[name] as Array).filter(func(player: AudioStreamPlayer) -> bool: return player.playing).size() == 1, "%s starts on one player, the other waiting" % name)
	for setting: String in TownSound.BUSES:
		_check(AudioServer.get_bus_index(TownSound.BUSES[setting]) >= 0, "a bus for %s" % setting)
	TownSound.set_volume("volume_music", 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Country")), "music can be silenced alone")
	sound.free()

func make_town() -> City:
	return City.new("Loud Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)

func test_the_mix() -> void:
	_check(TownSound.get_mix(null, 0.0, false) == {"wind": 0.35}, "only wind over the maps")
	var city: City = make_town()
	city.day_of_year = 10
	var spring: Dictionary = TownSound.get_mix(city, 0.0, false)
	_check(spring.has("birds") and not spring.has("winter_wind"), "birds in spring")
	_check(float(TownSound.get_mix(city, 1.0, false)["town"]) > float(spring["town"]), "a town is louder close by")
	_check(float(TownSound.get_mix(city, 0.0, true)["town"]) < float(spring["town"]), "and hushed while the days stand still")
	city.day_of_year = 300
	var winter: Dictionary = TownSound.get_mix(city, 0.0, false)
	_check(winter.has("winter_wind") and not winter.has("birds") and not winter.has("crickets"), "only wind in winter")
	city.weather = {"now": TownWeather.HARD_WINTER}
	_check(float(TownSound.get_mix(city, 0.0, false)["winter_wind"]) > float(winter["winter_wind"]), "more of it in a hard one")
	city.day_of_year = 100
	city.weather = {"now": TownWeather.WET_SUMMER}
	_check(TownSound.get_mix(city, 0.0, false).has("rain"), "rain in a wet summer")

func test_what_is_worth_a_sound() -> void:
	var city: City = make_town()
	var was: Dictionary = TownSound.take_down(city)
	_check(TownSound.hear(was, was).is_empty() and TownSound.hear({}, was).is_empty(), "a quiet day is quiet, and so is a first look")
	city.decisions_opened += 1
	_check(TownSound.hear(was, TownSound.take_down(city)) == ["petition"], "a family asking")
	city.defense.raid_day = 5
	_check(TownSound.hear(was, TownSound.take_down(city)).has("alarm"), "raiders on the road")
	city.households.pop_back()
	_check(TownSound.hear(was, TownSound.take_down(city)).has("loss"), "a family gone")
