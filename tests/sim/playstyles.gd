extends "res://scripts/domain/town_rule.gd"

# Players who hold a view of how people should live (docs/PLAYSTYLES.md; owner, 2026-12-25: tests that drive
# direction must cover a wide range of players, and players should be able to test their world views here).
# The older stand-ins answer cards and plug whatever is short, alike on every map, so what they showed was
# true of one kind of player.
#
# A player is two separate choices, --policies=style_<view>[@<living>]:
# - the view: an answer to each of five questions (QUESTIONS). A named one (VIEWS), or "middle" on every
#   question but those given: style_own=common, style_own=common+belong=ours. So one belief can be tested alone.
# - the living: what the town is built on (LIVING's keys, or "land" for whatever the site is richest in).
#   Left out, the player plugs what is short and leans to no trade.
# And three that may follow, each after a dot (style_guild@land.bold.from-levellers.then-march-5):
# - the temper (TEMPERS): cautious, bold, careless or grasping;
# - from-<company>: which founding company it leads (FoundingCompany.KINDS), or from-any for one the site's seed
#   picks; left out, founders drawn at random;
# - no-<lever> (WITHOUT): the same player without one of its levers, to find which of them helps or hurts;
# - then-<view>-<year>: it changes its mind, and rules by another view from that year on.
# All act once a week, only through controls the game gives the player, and all in the same town: commissions
# on, as a real founding has, and in a nation with neighbours to trade with (set_the_world). What each does in its
# week is TownRule's, which a town's own leaders rule by too.

const PREFIX: String = "style_"
const HANDS_OFF: String = "hands_off"

# What a temper changes in any view's levers.
const TEMPERS: Dictionary = {
	"cautious": {"load": "grain", "priority": "food", "food_days": 240, "buy_below": 120, "settlers": "", "reserve": 60},
	"bold": {"load": "tools", "priority": "investment", "food_days": 25, "buy_below": 10, "settlers": "eager", "welcome": "all", "heeds": false},
	# Looks in once in five weeks, and lets the woods, the fields and the weather see to themselves.
	"careless": {"every": 5, "woods": "", "failing": "leave", "wagons": false, "call": "", "food_call": "", "heeds": false},
	# Looks in every week and takes: all work into the common store, little let out of it, a levy whenever one brings
	# anything, and no to whoever asks. Careless is not looking; this is leading badly.
	"grasping": {"compact": "communal", "grants": "none", "relief": false, "give": "", "callings": "", "call": "levy", "food_call": "levy", "restrained": false, "hold": 0.0, "reserve": 60, "toll": 0.1,
		"breakers": "fine", "failing": "leave", "demands": "refuse", "heeds": false},
}

const WITHOUT: Dictionary = {
	"levy": {"call": "", "food_call": ""}, "carts": {"trade": "", "wagons": false}, "asks": {"ask": false}, "keeping": {"keep": false},
	"works": {"works": []}, "wisdoms": {"wisdoms": []}, "hold": {"hold": 1.0}, "toll": {"toll": 0.0}, "refusals": {"give": "spare", "callings": "covered"},
	"compact": {"compact": "shared"}, "load": {"load": "mixed"},
	"rules": {"woods": "", "failing": "leave"}, "haste": {"every": 5}, "caution": {"welcome": "all"},
	# Founded as led and then left to itself; and led, with half the founders set to trades (what every led town had
	# until docs/M1_BALANCE.md, section 8).
	"rule": {"every": 1000000}, "heed": {"heeds": false}, "free_founders": {"set_trades": true},
	# Never answers a family's request, or answers every one with no (docs/DECISION_CARDS.md, fix 1).
	"answers": {"answers": "silent"}, "yes": {"answers": "no"},
}

const LAND_GIVES: Dictionary = {"farmland": "grain", "woods": "timber", "stone": "stone"}
# The share of the pool's 240 sites a site must beat in something to be rich in it; else it is grazed.
const RICH_ABOVE: float = 0.6
# The pool's sites at each tenth, poorest first (divergence_check --survey, 2026-12-25).
const SITES_AT: Dictionary = {"farmland": [0.0036, 0.0415, 0.0543, 0.0724, 0.104, 0.1364, 0.1715, 0.2006, 0.2351, 0.299], "woods": [0.0004, 0.0234, 0.0302, 0.0384, 0.0561, 0.0792, 0.1168, 0.1751, 0.2585, 0.5025], "stone": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0028, 0.0227, 0.06]}
const NEIGHBOURS: Array[Array] = [["Ashford", 900, 45.0], ["Millbridge", 2400, 80.0], ["Corran", 600, 100.0], ["Highmarket", 5200, 170.0]]

static func is_style(policy: String) -> bool:
	return policy.begins_with(PREFIX)

# The player's levers, {} for one who keeps hands off; "main" is the living it builds on, if any.
static func get_style(policy: String, land: String, day: int = 0) -> Dictionary:
	var asides: PackedStringArray = policy.trim_prefix(PREFIX).split(".")
	var name: String = asides[0]
	if name == HANDS_OFF:
		return {}
	var view: String = name.get_slice("@", 0)
	var temper: Dictionary = {}
	var company: String = ""
	for aside: String in asides.slice(1):
		if TEMPERS.has(aside):
			temper = TEMPERS[aside]
		elif aside.begins_with("no-"):
			temper = temper.merged(WITHOUT[aside.trim_prefix("no-")], true)
		elif aside.begins_with("from-"):
			company = aside.trim_prefix("from-")
		elif aside.begins_with("then-") and day >= int(aside.get_slice("-", 2)) * Calendar.DAYS_PER_YEAR:
			view = aside.get_slice("-", 1)
	var answers: Dictionary = {}
	if view.contains("="):
		for part: String in view.split("+"):
			answers[part.get_slice("=", 0)] = part.get_slice("=", 1)
	elif view != LEANS_NO_WAY:
		answers = VIEWS[view]
	var living: String = ""
	if name.contains("@"):
		living = name.get_slice("@", 1)
	var style: Dictionary = build_style(answers, land if living == "land" else living)
	style.merge(temper, true)
	if asides.has("no-asks"):
		style.erase("main")
	if company != "":
		style["company"] = company
	return style

# What a site is richest in, against the pool's sites: a key of LIVING.
static func read_land(land: Dictionary) -> String:
	var best: String = "herds"
	var most: float = RICH_ABOVE
	for kind: String in LAND_GIVES:
		var beats: float = get_rank(SITES_AT[kind], float(land.get(kind, 0.0)))
		if beats > most:
			most = beats
			best = LAND_GIVES[kind]
	return best

static func get_rank(tenths: Array, value: float) -> float:
	for index in range(tenths.size() - 1, -1, -1):
		if value > float(tenths[index]):
			var above: float = float(tenths[index + 1]) if index + 1 < tenths.size() else maxf(value, 1.0)
			return (float(index) + clampf((value - float(tenths[index])) / maxf(0.0001, above - float(tenths[index])), 0.0, 1.0)) / float(tenths.size())
	return 0.0

# --- Before the first day ---------------------------------------------------------------------------------

# The same for every style: what a real founding turns on, and the nation's nearest towns, which the harness
# has no world map to find. The site's seed sets what each has plenty of and lacks.
static func set_the_world(city: City, site_seed: int) -> void:
	city.commissions_enabled = true
	if not NationCoin.is_on(city):
		return
	var towns: Array[Dictionary] = []
	for index in range(NEIGHBOURS.size()):
		var town: WorldMapData.Settlement = WorldMapData.Settlement.new()
		town.id = absi(hash([site_seed, index])) % 1000000
		town.name = NEIGHBOURS[index][0]
		town.population = NEIGHBOURS[index][1]
		towns.append(NationTrade.describe_town(town, float(NEIGHBOURS[index][2]) * RegionalTerrain.TILE_WORLD_UNITS))
	city.nation["towns"] = towns
	city.nation["offers"] = []
	city.nation["journeys"] = []
	city.nation["news"] = ""

static func found(city: City, style: Dictionary) -> void:
	if style.has("company"):
		var kinds: Array = FoundingCompany.KINDS.keys()
		FoundingCompany.apply(city, {"kind": kinds[posmod(hash([city.founding_seed, "led"]), kinds.size())] if style["company"] == "any" else style["company"]})
	FoundingLoad.apply(city, str(style.get("load", FoundingLoad.DEFAULT)))
	TownCompact.set_preset(city, str(style.get("compact", EconomyBalance.DEFAULT_COMPACT_PRESET)))
	if style.has("reserve"):
		TownCommons.set_reserve_days(city, int(style["reserve"]))
	if style.has("grants"):
		TownCommons.set_grants(city, str(style["grants"]))
	if style.has("priority"):
		city.influence.set_priority(str(style["priority"]))
	FoundingPreparation.apply(city, choose_trades(city, style))

# The founders' trades: a toolmaker, a woodcutter and farmers, with one more at the main work where founders can
# take it up; the family each suits best goes first. Only with "set_trades": the founding window warns against it.
static func choose_trades(city: City, style: Dictionary) -> Dictionary:
	var choices: Dictionary = {}
	if not style.get("set_trades", false):
		return choices
	var slots: Array[String] = ["toolmaker", "woodcutter"]
	var trade: String = str(LIVING[style["main"]]["trade"]) if style.has("main") else "farm"
	if trade != "farm" and FoundingPreparation.TRADES.has(trade):
		slots.append(trade)
	while slots.size() < city.households.size():
		slots.append("farm")
	var free: Array[Household] = city.households.duplicate()
	for slot: String in slots:
		if free.is_empty():
			break
		var best: Household = free[0]
		for household: Household in free:
			if get_fit(household, slot) > get_fit(best, slot):
				best = household
		choices[best.id] = slot
		free.erase(best)
	return choices

static func get_fit(household: Household, trade: String) -> int:
	var quality: String = household.get_match_quality(trade)
	return 1 if quality == CultureEffects.MATCH_GOOD else (-1 if quality == CultureEffects.MATCH_POOR else 0)
