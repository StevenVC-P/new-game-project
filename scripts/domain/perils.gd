class_name Perils
extends RefCounted

# When trouble comes to a town, and why (docs/PERILS.md; owner, 2026-12-31: "lets build the systems that would determine when
# and why they occur. bandits should be triggered by wealth and weather or natural events from how the world is generated").
#
# On in every new game (main.gd, turn_on), where the town feels it ("felt"): TownWeather's seasons, TownDefense's raids and TownShocks' quakes
# are those worked out here, and the older dice of each are not asked. Games saved before it keep their dice. Without "felt" it only
# watches and keeps its log, and a town with it lives exactly as one without.
#
# One thing leads to another:
#   the land and the run of the years (TroubledCountry) -> a bad season -> hunger in the country round about -> an honest living pays
#   less, so more will rob; and they go where robbing pays best for the risk (Robbery): whoever has the most worth taking for the least
#   guard and law, this town or its neighbours -> enough of them about a town make a band, which one day comes.
# So a band has a history a player could have followed, riches draw them and security turns them away to someone else.
#
# On City.perils, {} when off, plain values: "felt", "seed", "land" (TroubledCountry.read), "season" (count since the start), "now" and
# "next" ({"kind", "why"}), "want" (the country's hunger), "blame" [{"season", "kind"}] (what made it), "about" (the robbers
# living off this town), "draws" (as many as it would come to hold), "rate" (what robbing pays, in honest livings), "best" (the place
# near by that holds the most), "needs" (the guard that would put a band off; -1 none near would), "came" (the day one last came),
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
static func turn_on(city: City, world_seed: int, land: Dictionary, felt: bool = false) -> void:
	if not is_on(city):
		city.perils = {"felt": felt, "seed": world_seed, "land": land.duplicate(true), "season": NOT_BEGUN, "now": {"kind": TroubledCountry.FAIR, "why": []}, "next": {"kind": TroubledCountry.FAIR, "why": []},
			"want": 0.0, "blame": [], "about": 0.0, "draws": 0.0, "rate": 0.0, "best": "", "needs": 0, "came": -EconomyBalance.PERIL_RESTS, "band": {}, "log": []}

static func is_felt(city: City) -> bool:
	return bool(city.perils.get("felt", false))

# A town founded from another lives under the same sky, among the same robbers.
static func carry_on(parent: City, town: City) -> void:
	if is_on(parent):
		town.perils = parent.perils.duplicate(true)
		town.perils.merge({"about": 0.0, "draws": 0.0, "best": "", "band": {}, "log": [], "shock": {}, "came": -EconomyBalance.PERIL_RESTS}, true)

# The land a town really stands on, for one founded or taken far from the first; and read on, when the years told of it run short.
# Its seasons go on being counted as before. `least`: how many years it must cover.
static func read_land(city: City, world: WorldMapData, position: Vector2, least: int = 0) -> void:
	if not is_felt(city) or world == null:
		return
	var years: int = EconomyBalance.PERIL_YEARS
	while years < least:
		years += EconomyBalance.PERIL_YEARS
	city.perils["land"] = TroubledCountry.read(world, position, city.site_profile.climate if city.site_profile != null else {}, city.global_site, years)

# The season numbered `count`, for TownWeather.
static func get_kind(city: City, count: int) -> String:
	return foresee(city, count)["kind"]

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
		if burns and is_felt(city):
			TownShocks.strike(city, TownShocks.WILDFIRE, 1.0, "the woods were dry after the drought")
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
		if is_felt(city):
			TownShocks.strike(city, kind, float(shock["felt"]), shock["why"])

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

# --- The robbers and the bands ---------------------------------------------------------------------------------------

static func live_month(city: City) -> void:
	reckon(city)
	var about: float = float(city.perils["about"])
	var draws: float = float(city.perils["draws"])
	# Nobody lives rough through a winter: a band waits it out, and none gathers.
	if city.get_season_index() == TownWeather.WINTER and draws > about:
		return
	about += (draws - about) * (EconomyBalance.ROB_COME if draws > about else EconomyBalance.ROB_LEAVE)
	city.perils["about"] = about
	if city.get_season_index() == TownWeather.WINTER:
		return
	var band: Dictionary = city.perils["band"]
	if band.is_empty():
		if about >= EconomyBalance.PERIL_BAND_LEAST:
			gather(city)
		return
	if int(band["strikes"]) >= 0:
		return
	band["men"] = mini(floori(about), EconomyBalance.PERIL_BAND_MOST)
	if int(band["men"]) < EconomyBalance.PERIL_BAND_LEAST:
		note(city, "scatters", band["kind"], explain_leaving(city), {"draws": snappedf(draws, 0.1)})
		city.perils["band"] = {}
	elif city.construction.day - int(band["day"]) >= EconomyBalance.PERIL_HEARD_DAYS:
		choose_day(city)

# What robbing pays this month, here and in the places near by, and so how many this town would come to hold.
static func reckon(city: City) -> void:
	var place: Dictionary = get_place(city)
	var places: Array = city.perils["land"].get("places", [])
	var honest: float = get_honest(city)
	var settled: Dictionary = Robbery.settle([place] + places, honest)
	city.perils["draws"] = settled["men"][0]
	city.perils["rate"] = snappedf(settled["rate"], 0.001)
	var most: float = 0.0
	city.perils["best"] = ""
	for index: int in range(1, (settled["men"] as Array).size()):
		if float(settled["men"][index]) > most:
			most = settled["men"][index]
			city.perils["best"] = city.perils["land"]["places"][index - 1]["name"]
	# The guard that would put a band off, for the player. Sought once a month: each try settles the whole country again.
	if is_felt(city):
		city.perils["needs"] = -1
		for guard: int in range(EconomyBalance.ROB_GUARD_SOUGHT):
			place["guard"] = guard
			if float(Robbery.settle([place] + places, honest)["men"][0]) < EconomyBalance.PERIL_BAND_LEAST:
				city.perils["needs"] = guard
				break

# This town as a robber sees it (Robbery).
static func get_place(city: City) -> Dictionary:
	# A town known to pay, or with a camp by it, looks the better; one that burned a camp, the worse.
	var tempts: float = TownMarch.get_pull(city) * (EconomyBalance.TRIBUTE_TEMPTS if city.defense.tribute_day >= 0 and city.construction.day - city.defense.tribute_day < EconomyBalance.TRIBUTE_DAYS else 1.0)
	return {"worth": get_worth(city) * get_way(city) * tempts, "guard": get_guard(city), "law": 1.0 - get_lawless(city)}

# "guard" on the land: more men than the town keeps, for asking what they would have changed.
static func get_guard(city: City) -> int:
	return city.defense.get_guard() + int(city.perils["land"].get("guard", 0))

static func is_at_war(city: City) -> bool:
	return str(city.nation.get("event", "")) == NationPolicy.WAR

# The part of the towns near by who are in trouble: by the world's weather, or without a world by what is known of where people come from.
static func get_failing(city: City) -> float:
	var failed: Dictionary = get_failed_near(city)
	if not failed.is_empty():
		return float((failed["failed"] as Array).size()) / maxf(1.0, float(failed["of"]))
	var whole: float = 0.0
	var troubled: float = 0.0
	for source: Dictionary in city.defense.front.get("sources", []):
		whole += float(source["part"])
		troubled += float(source["part"]) if str(source["why"]) != "" else 0.0
	return troubled / whole if whole > 0.0 else 0.0

static func get_honest(city: City) -> float:
	return Robbery.get_honest(float(city.perils["want"]), get_failing(city), is_at_war(city))

# The towns near by whose fields failed in the last harvest: {"of" (how many are near), "failed" [{"town", "why"}]}, {} without a world.
static func get_failed_near(city: City) -> Dictionary:
	var years: Dictionary = city.perils["land"].get("years", {})
	var count: int = maxi(0, int(city.perils["season"]))
	var at: int = (count / 4 if count % 4 >= TownWeather.AUTUMN else count / 4 - 1) - int(years.get("from", 0))
	return years["near"][at] if not years.is_empty() and at >= 0 and at < (years["near"] as Array).size() else {}

static func get_lawless(city: City) -> float:
	return float(city.perils["land"]["lawless"]) * maxf(0.0, 1.0 - EconomyBalance.PERIL_WATCH * city.defense.get_watch_posts_kept())

static func gather(city: City) -> void:
	var hunger: float = EconomyBalance.ROB_WANT * float(city.perils["want"]) + EconomyBalance.ROB_FAILING * get_failing(city)
	var kind: String = OUTLAWS
	if is_at_war(city) and EconomyBalance.ROB_WAR > hunger:
		kind = DESERTERS
	elif hunger >= EconomyBalance.ROB_HUNGRY:
		kind = HUNGRY
	var made: Array[String] = explain_making(city)
	var men: int = floori(float(city.perils["about"]))
	city.perils["band"] = {"men": men, "kind": kind, "day": city.construction.day, "hides": city.perils["land"]["hides"], "made": made, "strikes": -1, "drawn": []}
	note(city, "gathers", kind, made, {"men": men, "want": snappedf(float(city.perils["want"]), 0.01), "rate": city.perils["rate"]})

# Why there is a band at all: what there is to take, the risk of it, and what drives people to it.
static func explain_making(city: City) -> Array[String]:
	var made: Array[String] = ["stores worth %d of grain" % roundi(get_worth(city))]
	var guard: int = get_guard(city)
	made.append("no one on guard" if guard <= 0 else "a guard of %d, too few for that much" % guard)
	if get_lawless(city) >= EconomyBalance.ROB_LAWLESS and not (city.perils["land"]["law"] as Array).is_empty():
		made.append("; ".join(city.perils["land"]["law"]))
	if float(city.perils["want"]) > 0.0:
		var named: Array = (city.perils["blame"] as Array).map(func(one: Dictionary) -> String: return "%s of year %d" % [name_season(one["kind"]) if one["kind"] == TownWeather.HARD_WINTER else "%s in the %s" % [name_season(one["kind"]), SEASONS[int(one["season"]) % 4]], int(one["season"]) / 4 + 1])
		made.append("hunger in the country: %s" % ", ".join(named) if not named.is_empty() else "hunger in the country")
	if get_failing(city) > 0.0:
		var failed: Dictionary = get_failed_near(city)
		if not failed.is_empty():
			made.append("people leaving %s, where %s" % [failed["failed"][0]["town"], failed["failed"][0]["why"]])
		else:
			var from: Array = (city.defense.front["sources"] as Array).filter(func(source: Dictionary) -> bool: return str(source["why"]) != "")
			made.append("people leaving %s %s" % [from[0]["name"], from[0]["why"]])
	if is_at_war(city):
		made.append("men who have left the nation's war")
	return made

# Why robbers leave this town alone.
static func explain_leaving(city: City) -> Array[String]:
	var place: Dictionary = get_place(city)
	place["guard"] = 0
	var unguarded: Array = Robbery.settle([place] + city.perils["land"].get("places", []), get_honest(city))["men"]
	var why: Array[String] = ["it is too well guarded for what there is to take" if get_guard(city) > 0 and float(unguarded[0]) >= EconomyBalance.PERIL_BAND_LEAST else "there is too little here for the risk"]
	if str(city.perils["best"]) != "":
		why.append("%s pays better" % city.perils["best"])
	return why

static func get_way(city: City) -> float:
	return float(EconomyBalance.PERIL_WAY.get(city.trade.get_link(), EconomyBalance.PERIL_NO_WAY))

# The stores' worth in grain, as TownDefense.get_temptation counts it but with no ceiling.
static func get_worth(city: City) -> float:
	var worth: float = 0.0
	for good: String in EconomyBalance.VALUE_IN_GRAIN.keys():
		worth += float(city.resources.get(good, 0)) * TownTrade.get_value(good)
	return worth

# A band that lives off this town comes for its stores one month or another, unless it has left by then.
static func choose_day(city: City) -> void:
	var band: Dictionary = city.perils["band"]
	if posmod(hash([int(city.perils["seed"]), city.founding_seed, city.construction.day, "prey"]), 1000) >= EconomyBalance.PERIL_COMES * 10:
		return
	# Those who robbed it last live on what they took for a while, and keep others off.
	if city.construction.day - int(city.perils["came"]) < EconomyBalance.PERIL_RESTS:
		return
	if city.construction.day < EconomyBalance.BANDITS_FROM_DAY or (is_felt(city) and not city.defense.send_band(int(band["men"]), band["kind"])):
		return
	var link: String = city.trade.get_link()
	band["strikes"] = city.construction.day + EconomyBalance.BANDIT_WARNING_DAYS
	band["drawn"] = ["by " + str({"crossroads": "the roads that cross there", "road": "the road to its door", "river": "the river past it"}.get(link, "a path they know"))]
	note(city, "chooses", band["kind"], (explain_making(city).slice(0, 2) as Array) + (band["drawn"] as Array), {"men": band["men"]})

# The day it comes, and TownDefense fights it. It may have been paid to go, or met on the way.
static func strike(city: City) -> void:
	var band: Dictionary = city.perils["band"]
	if is_felt(city) and not city.defense.is_band_coming():
		note(city, "scatters", band["kind"], ["they were paid, or sent off, before they came"])
		city.perils["band"] = {}
		city.perils["about"] = 0.0
		return
	note(city, "comes", band["kind"], (band["made"] as Array) + (band["drawn"] as Array), {"men": band["men"], "worth": roundi(get_worth(city)), "guard": get_guard(city)})
	city.perils["came"] = city.construction.day
	city.perils["band"] = {}
	city.perils["about"] = 0.0

# --- Told --------------------------------------------------------------------------------------------------------------

static func note(city: City, what: String, kind: String, why: Array, more: Dictionary = {}) -> void:
	var log: Array = city.perils["log"]
	if is_felt(city) and log.size() >= EconomyBalance.PERIL_LOG_KEPT:
		log.pop_front()
	log.append({"day": city.construction.day, "season": int(city.perils["season"]), "what": what, "kind": kind, "why": why.duplicate()}.merged(more))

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

# --- What the player reads ------------------------------------------------------------------------------------------------

# How many more on guard would make the town not worth robbing, 0 when it isn't now; -1 when no number near would.
static func get_guard_wanted(city: City) -> int:
	var needs: int = int(city.perils["needs"])
	return needs if needs < 0 else maxi(0, needs - get_guard(city))

# What the town is worth to a robber against the risk of it, as a price is told.
static func describe_risk(city: City) -> Array[String]:
	var wanted: int = get_guard_wanted(city)
	var guard: int = get_guard(city)
	var lines: Array[String] = ["Robbers weigh stores worth %d of grain against a guard of %d." % [roundi(get_worth(city)), guard]]
	if wanted == 0:
		lines.append("As it stands the town isn't worth the risk to a band.")
	elif wanted < 0:
		lines.append("It is worth a great risk to them: no guard this town could keep would put them off. Less in store would.")
	else:
		lines.append("%d more on guard would send them elsewhere (a kept watch post counts %d), and so would less in store." % [wanted, EconomyBalance.WATCH_POST_GUARD])
	if get_honest(city) < EconomyBalance.ROB_HARD_TIMES:
		lines.append("Times are hard in the country round about, and more turn to robbing.")
	return lines

# As TownWeather.get_cards: a band that lives off the town and hasn't come yet, and what travellers said at the year's end.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_felt(city):
		return cards
	var band: Dictionary = city.perils["band"]
	if not band.is_empty() and int(band["strikes"]) < 0:
		cards.append({"title": "A band has gathered", "lines": ["%d %s are living off the country round the town%s: %s." % [int(band["men"]), NAMES[band["kind"]], ", out of %s" % band["hides"] if str(band["hides"]) != "" else "", "; ".join(band["made"])]] + describe_risk(city), "buttons": [{"text": "See the town's guard", "action": {"action": "show_tab", "tab": "community"}}], "alert": false})
	var heard: Array = (city.perils["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["what"] == "heard" and int(entry["season"]) == int(city.perils["season"]))
	if not heard.is_empty():
		cards.append({"title": "Travellers' news", "lines": heard.map(func(entry: Dictionary) -> String: return tell(entry)), "buttons": [], "alert": false})
	return cards
