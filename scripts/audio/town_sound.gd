class_name TownSound
extends Node

# What the game sounds like (docs/ARCHITECTURE.md). The country under everything, by season and weather; the town over
# it, louder the bigger it is and the closer one looks; a tune now and then, with silence between; and a sound for each
# thing worth looking up for. It only listens: it reads the game each frame and the game knows nothing of it.
#
# The files are made by scripts/dev/play_tunes.py (the tunes), record_sounds.py and, for the plain signals, make_sounds.py.

const FOLDER: String = "res://assets/audio/"
const LOOPS: Array[String] = ["wind", "winter_wind", "birds", "crickets", "rain", "town"]
const SEASON_TUNES: Array[String] = ["spring", "summer", "autumn", "winter"]
const EFFECTS: Array[String] = ["click", "page", "answer", "petition", "council", "built", "family", "loss", "alarm", "coin"]
# The player's settings, 0 to 1 (GameSettings.load_value), and the bus each one moves.
const VOLUMES: Dictionary = {"volume_all": 0.8, "volume_music": 0.6, "volume_country": 0.7, "volume_events": 0.8}
const BUSES: Dictionary = {"volume_all": "Master", "volume_music": "Music", "volume_country": "Country", "volume_events": "Events"}

# Seconds: a loop's way from silence to full, the quiet between tunes, and how soon the same sound may come again.
const FADE: float = 3.0
const QUIET_LEAST: float = 70.0
const QUIET_MOST: float = 190.0
const FIRST_TUNE: float = 6.0
const AGAIN: float = 4.0
# People at which a town sounds as busy as it can.
const FULL_TOWN: float = 250.0
# At one time at most this many events sound; at ten times speed a dozen things happen in a second.
const VOICES: int = 4

var game: Node = null
# {loop: its two players}. A loop is never joined end to start: before one player runs out the other comes up under
# it from another place in the recording, so there is no seam to hear and no bird that sings every half minute.
var players: Dictionary = {}
var levels: Dictionary = {}
const OVERLAP: float = 6.0
# A tune comes up and goes out rather than starting and stopping.
const TUNE_IN: float = 1.5
const TUNE_OUT: float = 4.0
var music: AudioStreamPlayer = null
var voices: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var until_tune: float = FIRST_TUNE
var last_played: Dictionary = {}
var clock: float = 0.0
var heard_city: City = null
var before: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "Country", "Events"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for name: String in LOOPS:
		players[name] = [add_player("Country"), add_player("Country")]
		levels[name] = 0.0
		for player: AudioStreamPlayer in players[name]:
			player.stream = get_stream("loop_" + name)
			player.volume_linear = 0.0
	music = add_player("Music")
	music.finished.connect(func() -> void: until_tune = randf_range(QUIET_LEAST, QUIET_MOST))
	for _i in range(VOICES):
		voices.append(add_player("Events"))

func add_player(bus: String) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func get_stream(name: String) -> AudioStream:
	if not streams.has(name):
		# Tunes are mp3 for their size.
		var stream: AudioStream = load(FOLDER + name + (".mp3" if name.begins_with("music_") else ".wav"))
		streams[name] = stream
	return streams[name]

static func set_volume(setting: String, value: float) -> void:
	var bus: int = AudioServer.get_bus_index(BUSES[setting])
	if bus >= 0:
		AudioServer.set_bus_volume_linear(bus, clampf(value, 0.0, 1.0))
		AudioServer.set_bus_mute(bus, value <= 0.001)

func _process(delta: float) -> void:
	clock += delta
	var city: City = get_city()
	var mix: Dictionary = get_mix(city, get_closeness(), is_still()) if game != null else {}
	for name: String in LOOPS:
		levels[name] = move_toward(float(levels[name]), float(mix.get(name, 0.0)), delta / FADE)
		keep_going(players[name], float(levels[name]))
	if not music.playing:
		until_tune -= delta
		if until_tune <= 0.0:
			play_tune(city)
	else:
		music.volume_linear = get_swell(music.get_playback_position(), music.stream.get_length(), TUNE_IN, TUNE_OUT)
	listen(city)

# One loop at `level`, handed from one player to the other before either runs out.
func keep_going(pair: Array, level: float) -> void:
	if level <= 0.0:
		for player: AudioStreamPlayer in pair:
			player.stop()
		return
	var length: float = (pair[0] as AudioStreamPlayer).stream.get_length()
	var sounding: Array = pair.filter(func(player: AudioStreamPlayer) -> bool: return player.playing)
	if sounding.is_empty() or (sounding.size() == 1 and (sounding[0] as AudioStreamPlayer).get_playback_position() > length - OVERLAP):
		var next: AudioStreamPlayer = pair[1] if not sounding.is_empty() and sounding[0] == pair[0] else pair[0]
		next.set_meta("from", randf() * length * 0.5)
		next.play(float(next.get_meta("from")))
	for player: AudioStreamPlayer in pair:
		if player.playing:
			var from: float = float(player.get_meta("from", 0.0))
			player.volume_linear = level * get_swell(player.get_playback_position() - from, length - from, OVERLAP, OVERLAP)

# How far up a sound is, `at` seconds into `length`: two that cross this way keep one loudness between them.
static func get_swell(at: float, length: float, rise: float, fall: float) -> float:
	return sin(clampf(minf(at / rise, (length - at) / fall), 0.0, 1.0) * PI * 0.5)

# The town on screen, or none on the maps and in the menu.
func get_city() -> City:
	if game == null or not is_instance_valid(game) or game.current_view != game.VIEW_CITY:
		return null
	var index: int = game.selected_city_index
	return game.cities[index] if index >= 0 and index < game.cities.size() else null

# 0 with the whole town in view, 1 at a doorstep.
func get_closeness() -> float:
	if game == null or not is_instance_valid(game) or game.town_map_view == null:
		return 0.0
	var least: float = game.town_map_view.min_zoom()
	return clampf((game.town_map_view.zoom / maxf(least, 0.01) - 1.0) / 4.0, 0.0, 1.0)

func is_still() -> bool:
	return game != null and is_instance_valid(game) and game.simulation_clock.is_paused

func play_tune(city: City) -> void:
	var season: int = city.get_season_index() if city != null else 0
	music.stream = get_stream("music_" + SEASON_TUNES[season])
	music.volume_linear = 0.0
	music.play()

func play(name: String) -> void:
	if clock - float(last_played.get(name, -AGAIN)) < (0.05 if name in ["click", "page", "answer"] else AGAIN):
		return
	for voice: AudioStreamPlayer in voices:
		if not voice.playing:
			last_played[name] = clock
			voice.stream = get_stream("fx_" + name)
			voice.play()
			return

# The player did something: a page turned, or a matter answered. Answers given one on another are a run of small
# choices, and only the first is rung; the rest are a soft tap.
const ANSWER_AGAIN: float = 2.5

func note_action(action: String) -> void:
	if action in ["", "show_tab", "toggle_expand", "focus_household", "select_household", "open_charter", "close_charter"]:
		play("page")
	else:
		play("click" if clock - float(last_played.get("answer", -AGAIN)) < ANSWER_AGAIN else "answer")

func listen(city: City) -> void:
	var now: Dictionary = take_down(city) if city != null else {}
	if city != heard_city:
		# A town come back to says nothing of what happened meanwhile.
		heard_city = city
	else:
		for name: String in hear(before, now):
			play(name)
	before = now

# --- What is heard (pure, tested) ------------------------------------------------------------------

# How loud each loop is, 0 to 1. No town: the maps, with only wind.
static func get_mix(city: City, closeness: float, still: bool) -> Dictionary:
	if city == null:
		return {"wind": 0.35}
	var season: int = city.get_season_index()
	var weather: String = TownWeather.get_now(city)
	var mix: Dictionary = {}
	if season == 3:
		mix["winter_wind"] = 0.75 if weather == TownWeather.HARD_WINTER else 0.45
	else:
		mix["wind"] = 0.25 if season == 1 else 0.4 if season == 2 else 0.3
	if weather == TownWeather.WET_SUMMER and season == 1:
		mix["rain"] = 0.55
	elif season < 2:
		mix["birds"] = 0.5 if season == 0 else 0.35
	if season == 2 or (season == 1 and not mix.has("rain")):
		mix["crickets"] = 0.14 if season == 1 else 0.1
	var people: float = clampf(sqrt(TownQuarters.get_town_people(city) / FULL_TOWN), 0.0, 1.0)
	mix["town"] = people * lerpf(0.35, 1.0, closeness) * (0.4 if still else 1.0)
	return mix

static func take_down(city: City) -> Dictionary:
	return {
		"asked": city.decisions_opened, "council": TownPetitions.is_council_open(city), "buildings": city.buildings.size(),
		"families": city.households.size(), "danger": city.defense.raid_day >= 0, "trader": city.trade.is_trader_here(),
	}

# What is worth a sound between one look and the next.
static func hear(was: Dictionary, now: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if was.is_empty() or now.is_empty():
		return out
	if now["danger"] and not was["danger"]:
		out.append("alarm")
	if now["council"] and not was["council"]:
		out.append("council")
	elif int(now["asked"]) > int(was["asked"]):
		out.append("petition")
	if int(now["families"]) < int(was["families"]):
		out.append("loss")
	elif int(now["families"]) > int(was["families"]):
		out.append("family")
	if now["trader"] and not was["trader"]:
		out.append("coin")
	if int(now["buildings"]) > int(was["buildings"]):
		out.append("built")
	return out
