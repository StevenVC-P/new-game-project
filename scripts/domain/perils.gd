class_name Perils
extends RefCounted

# When trouble comes to a town, and why (docs/PERILS.md; owner, 2026-12-31: "lets build the systems that would determine when
# and why they occur. bandits should be triggered by wealth and weather or natural events from how the world is generated").
#
# It only watches. It works out the seasons and the bands that would come and keeps a log with their causes, and nothing in the
# town reads it: a town with it on lives exactly as one without. It is off in every game (turn_on), and TownWeather and
# TownDefense go on deciding what really happens.
#
# One thing leads to another:
#   the land and the run of the years (TroubledCountry) -> a bad season -> hunger in the country round about -> people on the
#   roads, more where there is little law, a war, or a town known to be rich -> a band, with somewhere to hide -> prey: whoever has the most worth taking,
#   the easiest to reach and the worst guarded -> perhaps this town.
# So a band has a history a player could have followed, a rich town is chosen before a poor one, and good years empty the roads.
#
# On City.perils, {} when off, plain values: "seed", "land" (TroubledCountry.read), "season" (count since the start), "now" and
# "next" ({"kind", "why"}), "want" (the country's hunger), "blame" [{"season", "kind"}] (what made it), "roads" (people on them),
# "band" {} or {"men", "kind", "day", "hides", "made" [why], "strikes" (the day it comes, -1 while it hasn't chosen), "drawn" [why]},
# "log" [{"day", "what" ("season", "shock", "heard", "gathers", "chooses", "comes", "scatters"), "kind", "why", ...}].

const NOT_BEGUN: int = -1
const HUNGRY: String = "hungry"
const DESERTERS: String = "deserters"
const OUTLAWS: String = "outlaws"
const NAMES: Dictionary = {HUNGRY: "hungry folk", DESERTERS: "deserters", OUTLAWS: "outlaws"}
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const BLAMED: int = 3
const SHOCKS: Dictionary = {"tremor": "a tremor", "quake": "an earthquake", "wave": "a great wave", "eruption": "fire from the mountain", "ash": "a fall of ash"}

static func is_on(city: City) -> bool:
	return not city.perils.is_empty()

# `land`: TroubledCountry.read for the ground it stands on.
static func turn_on(city: City, world_seed: int, land: Dictionary) -> void:
	if not is_on(city):
		city.perils = {"seed": world_seed, "land": land.duplicate(true), "season": NOT_BEGUN, "now": {"kind": TroubledCountry.FAIR, "why": []}, "next": {"kind": TroubledCountry.FAIR, "why": []},
			"want": 0.0, "blame": [],
			# The country was there before the town: as many are on its roads as its want of law keeps there.
			"roads": EconomyBalance.PERIL_ROADS["law"] * float(land["lawless"]) / EconomyBalance.PERIL_GO_HOME, "band": {}, "log": []}

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var season: int = city.get_season_index()
	if int(city.perils["season"]) == NOT_BEGUN:
		city.perils["season"] = season
		city.perils["next"] = foresee(city, season + 1)
	elif season != int(city.perils["season"]) % 4:
		begin_season(city)
	var band: Dictionary = city.perils["band"]
	if not band.is_empty() and int(band["strikes"]) >= 0 and city.construction.day >= int(band["strikes"]):
		strike(city)
	if city.construction.day % Calendar.DAYS_PER_MONTH == 0:
		live_month(city)

# --- The seasons ---------------------------------------------------------------------------------------------------

# Settled a season ahead, so that there is something to see coming.
static func foresee(city: City, count: int) -> Dictionary:
	var harvest: String = TownWeather.get_nation_harvest(city) if count % 4 == TownWeather.SUMMER and NationCoin.has_crown(city) else NationPolicy.PEACE
	return TroubledCountry.get_season(int(city.perils["seed"]), city.perils["land"], count, harvest)

static func begin_season(city: City) -> void:
	var count: int = int(city.perils["season"]) + 1
	var now: Dictionary = city.perils["next"]
	city.perils["season"] = count
	city.perils["now"] = now
	city.perils["next"] = foresee(city, count + 1)
	var kind: String = now["kind"]
	var burns: bool = bool(now.get("fire", false))
	var adds: float = float(EconomyBalance.PERIL_WANT[kind]) + (EconomyBalance.PERIL_FIRE_WANT if burns else 0.0)
	city.perils["want"] = clampf(float(city.perils["want"]) + adds, 0.0, EconomyBalance.PERIL_WANT_MOST)
	var blame: Array = city.perils["blame"]
	if adds > 0.0:
		blame.append({"season": count, "kind": kind})
		while blame.size() > BLAMED:
			blame.pop_front()
		note(city, "season", kind, now["why"], {"fire": burns})
	elif float(city.perils["want"]) <= 0.0:
		blame.clear()
	feel_the_ground(city, count)
	if count % 4 == TownWeather.WINTER:
		hear(city, count / 4)

# What the plates do here this season (RestlessGround). The first year is spared, as by the weather.
static func feel_the_ground(city: City, count: int) -> void:
	for shock: Dictionary in city.perils["land"].get("shocks", []):
		if int(shock["year"]) * 4 + int(shock["season"]) != count:
			continue
		var kind: String = shock["kind"]
		city.perils["want"] = clampf(float(city.perils["want"]) + float(EconomyBalance.PERIL_SHOCKS[kind]) * float(shock["felt"]), 0.0, EconomyBalance.PERIL_WANT_MOST)
		if float(EconomyBalance.PERIL_SHOCKS[kind]) > 0.0:
			(city.perils["blame"] as Array).append({"season": count, "kind": kind})
		note(city, "shock", kind, [shock["why"]], {"felt": shock["felt"]})

# What the year's travellers say of the weather elsewhere, and of the way the wind blows.
static func hear(city: City, year: int) -> void:
	var years: Dictionary = city.perils["land"].get("years", {})
	var at: int = year - int(years.get("from", 0))
	if years.is_empty() or at >= (years["heard"] as Array).size():
		return
	for word: Dictionary in years["heard"][at]:
		var strong: float = float(word["strength"])
		var says: String = {WorldWeather.RAIN: "it has rained without end round %s" if strong > 0.0 else "the rains are failing round %s", WorldWeather.COLD: "the cold is bitter round %s" if strong > 0.0 else "it is strangely warm round %s", WorldWeather.WIND: "great storms are over %s"}[word["of"]]
		note(city, "heard", word["of"], [says % word["town"]], {"strength": strong})

# --- The roads and the bands ----------------------------------------------------------------------------------------

static func live_month(city: City) -> void:
	var roads: float = float(city.perils["roads"]) * (1.0 - EconomyBalance.PERIL_GO_HOME)
	var drives: Dictionary = get_drives(city)
	for drive: String in drives:
		roads += float(drives[drive])
	city.perils["roads"] = roads
	# Nobody lives rough through a winter: a band waits it out, and none gathers.
	if city.get_season_index() == TownWeather.WINTER:
		return
	if (city.perils["band"] as Dictionary).is_empty():
		if roads >= EconomyBalance.PERIL_GATHERS:
			gather(city, drives)
		return
	join(city)
	if int(city.perils["band"]["strikes"]) < 0 and city.construction.day - int(city.perils["band"]["day"]) >= EconomyBalance.PERIL_HEARD_DAYS:
		choose_prey(city)

# A band takes in those on the roads for as long as it holds together, so a long hunger makes a large one.
static func join(city: City) -> void:
	var band: Dictionary = city.perils["band"]
	var joining: int = mini(roundi(float(city.perils["roads"]) * EconomyBalance.PERIL_JOINS), EconomyBalance.PERIL_BAND_MOST - int(band["men"]))
	band["men"] = int(band["men"]) + maxi(0, joining)
	city.perils["roads"] = float(city.perils["roads"]) - maxi(0, joining)

# What puts people on the roads each month: {"law", "want", "near", "war", "riches"}.
static func get_drives(city: City) -> Dictionary:
	var sources: Array = city.defense.front.get("sources", [])
	var whole: float = 0.0
	var troubled: float = 0.0
	for source: Dictionary in sources:
		whole += float(source["part"])
		troubled += float(source["part"]) if str(source["why"]) != "" else 0.0
	var failed: Dictionary = get_failed_near(city)
	# Where there is law, most who are hungry or tempted still don't rob.
	var turns: float = lerpf(EconomyBalance.PERIL_LAW_HOLDS.x, EconomyBalance.PERIL_LAW_HOLDS.y, get_lawless(city))
	return {
		"law": EconomyBalance.PERIL_ROADS["law"] * get_lawless(city),
		"want": turns * EconomyBalance.PERIL_ROADS["want"] * float(city.perils["want"]),
		"near": turns * EconomyBalance.PERIL_ROADS["near"] * (float((failed["failed"] as Array).size()) / maxf(1.0, float(failed["of"])) if not failed.is_empty() else troubled / whole if whole > 0.0 else 0.0),
		"war": EconomyBalance.PERIL_ROADS["war"] if str(city.nation.get("event", "")) == NationPolicy.WAR else 0.0,
		"riches": turns * EconomyBalance.PERIL_ROADS["riches"] * minf(EconomyBalance.PERIL_RICHES_MOST, get_worth(city) / EconomyBalance.PERIL_STORE * get_way(city)),
	}

# The towns near by whose fields failed in the last harvest: {"of" (how many are near), "failed" [{"town", "why"}]}, {} without a world.
static func get_failed_near(city: City) -> Dictionary:
	var years: Dictionary = city.perils["land"].get("years", {})
	var count: int = maxi(0, int(city.perils["season"]))
	var at: int = (count / 4 if count % 4 >= TownWeather.AUTUMN else count / 4 - 1) - int(years.get("from", 0))
	return years["near"][at] if not years.is_empty() and at >= 0 and at < (years["near"] as Array).size() else {}

static func get_lawless(city: City) -> float:
	return float(city.perils["land"]["lawless"]) * maxf(0.0, 1.0 - EconomyBalance.PERIL_WATCH * city.defense.get_watch_posts_kept())

static func gather(city: City, drives: Dictionary) -> void:
	var men: int = roundi(float(city.perils["roads"]) * EconomyBalance.PERIL_TAKES)
	city.perils["roads"] = float(city.perils["roads"]) - men
	var kind: String = OUTLAWS
	var robbers: float = float(drives["law"]) + float(drives["riches"])
	if float(drives["war"]) > maxf(robbers, float(drives["want"]) + float(drives["near"])):
		kind = DESERTERS
	elif float(drives["want"]) + float(drives["near"]) > robbers:
		kind = HUNGRY
	var made: Array[String] = explain_making(city, drives)
	city.perils["band"] = {"men": men, "kind": kind, "day": city.construction.day, "hides": city.perils["land"]["hides"], "made": made, "strikes": -1, "drawn": []}
	note(city, "gathers", kind, made, {"men": men, "want": snappedf(float(city.perils["want"]), 0.01)})

# Why there is a band at all, the weightiest first.
static func explain_making(city: City, drives: Dictionary) -> Array[String]:
	var order: Array = drives.keys().filter(func(drive: String) -> bool: return float(drives[drive]) >= 0.1)
	order.sort_custom(func(a: String, b: String) -> bool: return float(drives[a]) > float(drives[b]))
	var made: Array[String] = []
	for drive: String in order:
		match drive:
			"want":
				var named: Array = (city.perils["blame"] as Array).map(func(one: Dictionary) -> String: return "%s of year %d" % [name_season(one["kind"]) if one["kind"] == TownWeather.HARD_WINTER else "%s in the %s" % [name_season(one["kind"]), SEASONS[int(one["season"]) % 4]], int(one["season"]) / 4 + 1])
				made.append("hunger in the country: %s" % ", ".join(named) if not named.is_empty() else "hunger in the country")
			"near":
				var failed: Dictionary = get_failed_near(city)
				if not failed.is_empty():
					made.append("people leaving %s, where %s" % [failed["failed"][0]["town"], failed["failed"][0]["why"]])
					continue
				var from: Array = (city.defense.front["sources"] as Array).filter(func(source: Dictionary) -> bool: return str(source["why"]) != "")
				made.append("people leaving %s %s" % [from[0]["name"], from[0]["why"]])
			"war": made.append("men who have left the nation's war")
			"riches": made.append("word of what this town has in store")
			"law": made.append("; ".join(city.perils["land"]["law"]) if not (city.perils["land"]["law"] as Array).is_empty() else "the few who always live by robbing")
	return made

# What the town's stores draw, by how open the way to them is, less what its guard puts them off.
static func get_lure(city: City, men: int) -> float:
	var worth: float = get_worth(city)
	return worth / EconomyBalance.PERIL_STORE * get_way(city) / (1.0 + float(city.defense.get_guard()) / maxf(1.0, float(men)) * 2.0)

static func get_way(city: City) -> float:
	return float(EconomyBalance.PERIL_WAY.get(city.trade.get_link(), EconomyBalance.PERIL_NO_WAY))

# The stores' worth in grain, as TownDefense.get_temptation counts it but with no ceiling.
static func get_worth(city: City) -> float:
	var worth: float = 0.0
	for good: String in EconomyBalance.VALUE_IN_GRAIN.keys():
		worth += float(city.resources.get(good, 0)) * TownTrade.get_value(good)
	return worth

# The band goes where the most is to be had. One that finds nothing here robs elsewhere, and loses a few who have had enough.
static func choose_prey(city: City) -> void:
	var band: Dictionary = city.perils["band"]
	var lure: float = get_lure(city, int(band["men"]))
	var elsewhere: float = EconomyBalance.PERIL_ELSEWHERE + EconomyBalance.PERIL_ELSEWHERE_TOWN * float(city.perils["land"]["others"])
	var die: float = float(posmod(hash([int(city.perils["seed"]), city.founding_seed, city.construction.day, "prey"]), 1000)) / 1000.0
	if lure >= EconomyBalance.PERIL_LURE_LEAST and die < lure / (lure + elsewhere):
		var drawn: Array[String] = ["stores worth %d of grain" % roundi(get_worth(city))]
		var link: String = city.trade.get_link()
		drawn.append({"crossroads": "the roads that cross there", "road": "the road to its door", "river": "the river past it"}.get(link, "a path they know"))
		if city.defense.get_guard() <= 0:
			drawn.append("no one on guard")
		band["strikes"] = city.construction.day + EconomyBalance.BANDIT_WARNING_DAYS
		band["drawn"] = drawn
		note(city, "chooses", band["kind"], drawn, {"men": band["men"], "lure": snappedf(lure, 0.01)})
		return
	band["men"] = int(floorf(float(band["men"]) * (1.0 - EconomyBalance.PERIL_BAND_FADES)))
	if int(band["men"]) < EconomyBalance.PERIL_BAND_LEAST:
		note(city, "scatters", band["kind"], ["better prey elsewhere"] if lure >= EconomyBalance.PERIL_LURE_LEAST else ["nothing here worth the taking"], {"lure": snappedf(lure, 0.01)})
		city.perils["band"] = {}

# The day it would come. Nothing is taken: this is where the raid itself will be joined on (docs/PERILS.md, What comes next).
static func strike(city: City) -> void:
	var band: Dictionary = city.perils["band"]
	note(city, "comes", band["kind"], (band["made"] as Array) + (band["drawn"] as Array), {"men": band["men"], "worth": roundi(get_worth(city)), "guard": city.defense.get_guard()})
	city.perils["band"] = {}

# --- Told --------------------------------------------------------------------------------------------------------------

static func note(city: City, what: String, kind: String, why: Array, more: Dictionary = {}) -> void:
	(city.perils["log"] as Array).append({"day": city.construction.day, "season": int(city.perils["season"]), "what": what, "kind": kind, "why": why.duplicate()}.merged(more))

static func name_season(kind: String) -> String:
	return SHOCKS[kind] if SHOCKS.has(kind) else "floods" if kind == TroubledCountry.FLOOD else str(TownWeather.NAMES.get(kind, kind)).to_lower()

# One line of the log in plain words.
static func tell(entry: Dictionary) -> String:
	var why: String = "; ".join(entry["why"])
	match str(entry["what"]):
		"season": return "%s%s: %s" % [open_with(name_season(entry["kind"])), ", and the woods burn" if bool(entry.get("fire", false)) else "", why]
		"shock": return "%s: %s" % [open_with(name_season(entry["kind"])), why]
		"heard": return "Travellers say %s, and the wind may bring it here." % why
		"gathers": return "A band gathers, %d %s: %s" % [int(entry["men"]), NAMES[entry["kind"]], why]
		"chooses": return "They choose this town: %s" % why
		"comes": return "%d %s come: %s" % [int(entry["men"]), NAMES[entry["kind"]], why]
		"scatters": return "The band breaks up: %s" % why
	return why

# As a sentence begins: capitalize() would raise every word.
static func open_with(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)
