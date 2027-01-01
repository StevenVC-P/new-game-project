class_name TownFront
extends RefCounted

# A town where the borders move (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M5b). WorldWars works out who wins
# what each year; a region with a player's town in it never changes hands over the town's head. Instead the
# war comes to its gates:
#
# - A foreign crown that has won the ground sends an army. The town fights it (TownBattle, as a raid of kind
#   "army", with what help its own crown sends), pays it to go, or opens its gates.
# - To a town of no nation, a neighbour in good years sends an envoy: join, or stay free. One refused
#   by a grasping crown is followed by an army.
# - A town that falls belongs to the new crown: its coin, its laws, its trade. The families keep their old
#   money, which is foreign now. How the crown wages war decides what its soldiers take.
# - Taken by force, the town is restless. While its old crown is near, the player may raise it, and
#   must then hold it against the garrison.
#
# Kept in TownDefense.front as plain values: "since" and "from" (world years: when this town's wars began, and
# when it came), "year", "region", "fates" and "help" (WorldWars), "siege" ({by, name, relief, rising}),
# "envoy" ({by, name}), "fell" (a kingdom's id, until the month turns), "was" ({id, name}: the crown it was
# taken from), "unrest" (0-100), "can_rise", "refused" and "news".

const ARMY: String = "army"
# The parts of towns that are no longer the player's, on the seat (hand_over).
const LEFT: String = "left"
const FOREVER: int = 1 << 30
const GIVEN: Array[String] = ["fates", "plans", "pacts", "grudges", "kin"]
const SORE: Array[String] = ["proud", "honor_bound", "defenders", "traditionalist", "self_governing", "clannish"]

# --- The month (main.on_calendar_month_changed) --------------------------------------------------------------

# `places` is [{city, position, region}] for the player's towns; `year` counts from 0 and `month` from 1.
static func advance_month(world: WorldMapData, places: Array[Dictionary], year: int, month: int) -> void:
	DayRunner.run_all(get_month_parts(world, places, year, month))

# In parts (DayRunner): the turn of a year works out a world's wars and harvests, and draws its borders.
static func get_month_parts(world: WorldMapData, places: Array[Dictionary], year: int, month: int) -> Array:
	var on: Array[Dictionary] = []
	for place: Dictionary in places:
		var city: City = place["city"]
		# A town from before towns of no nation had money.
		FreeCoin.begin(city, world, place["position"])
		if world == null or int(place["region"]) < 0 or not TownBattle.is_on(city):
			continue
		var front: Dictionary = city.defense.front
		var is_new: bool = front.is_empty()
		if is_new:
			front.merge({"unrest": EconomyBalance.WAR_UNREST_TAKEN if str((city.product_lines.get(TakenTown.KEY, {}) as Dictionary).get("won", "")) == TakenTown.WON else 0.0})
			# One of the world's towns was the player's from the year it was taken, though its first month came later.
			front.merge({"from": ((city.product_lines[TakenTown.KEY]["people"] as Dictionary).keys().min() as int) if TakenTown.is_lived(city) else year})
			front.merge({"since": year, "region": place["region"], "fates": {}, "help": {}, "siege": {}, "envoy": {}, "was": {}, "unrest": 0.0, "can_rise": false, "refused": 0, "news": []})
		front["year"] = year
		front["region_name"] = world.get_region(int(place["region"])).name
		front["towns_lived"] = places.size()
		on.append(place)
	if on.is_empty():
		return []
	var fallen: Array[Dictionary] = on.filter(func(place: Dictionary) -> bool: return (place["city"] as City).defense.front.has("fell"))
	for place: Dictionary in fallen:
		if int((place["city"] as City).defense.front["fell"]) == OwnNation.FREE:
			(place["city"] as City).defense.front["fell"] = OwnNation.found(world, on, place["city"], year)
	# The land goes with it, and any other of the player's towns on it.
	for place: Dictionary in on:
		for lost: Dictionary in fallen.duplicate():
			var front: Dictionary = (place["city"] as City).defense.front
			if not front.has("fell") and front["region"] == lost["region"]:
				front["fell"] = (lost["city"] as City).defense.front["fell"]
				fallen.append(place)
	for place: Dictionary in fallen:
		var front: Dictionary = (place["city"] as City).defense.front
		front["fates"]["%d:%d" % [year, int(front["region"])]] = int(front["fell"])
		front["joined"] = year
	var opening: bool = on.any(func(place: Dictionary) -> bool: return not (place["city"] as City).defense.front.has("met"))
	if month == 1:
		for place: Dictionary in on:
			ForeignAffairs.open_year(place["city"], year)
	var parts: Array = []
	if month == 1 or opening or not fallen.is_empty():
		parts.append_array(get_turn_parts(world, on, fallen, year, month))
	parts.append_array(DayRunner.each(on, WorldWeather.follow_crowns.bind(world)))
	parts.append(OwnNation.share_laws.bind(on))
	parts.append_array(DayRunner.each(on, deal_with_crowns.bind(world)))
	if month == EconomyBalance.WAR_CAMPAIGN_MONTH:
		parts.append(march_out.bind(world, on, year))
	parts.append_array(on.map(func(place: Dictionary) -> Callable: return calm.bind(place["city"])))
	return parts

static func deal_with_crowns(place: Dictionary, world: WorldMapData) -> void:
	# A nation just founded meets its neighbours at once.
	if not (place["city"] as City).defense.front.has("crowns"):
		ForeignAffairs.meet(place["city"], world, {})
	WorldWeather.follow_crowns(place, world)
	ForeignAffairs.advance_month(place["city"])
	ForeignAffairs.open_markets(place["city"], world, place["position"])

static func march_out(world: WorldMapData, on: Array[Dictionary], year: int) -> void:
	var threats: Dictionary = WorldWars.replay(world, get_since(on), year + 1, gather(on))["threats"]
	for place: Dictionary in on:
		threaten(place["city"], world, threats.get(int(place["region"]), {}))

static func get_since(places: Array[Dictionary]) -> int:
	return places.reduce(func(first: int, place: Dictionary) -> int: return mini(first, int((place["city"] as City).defense.front["since"])), 1 << 30)

# What all the player's towns know and did, for WorldWars.
static func gather(places: Array[Dictionary]) -> Dictionary:
	var facts: Dictionary = {"guarded": {}, "fates": {}, "help": {}, "plans": {}, "founded": [], "pacts": {}, "grudges": {}, "kin": {}, "lived": {}, "let_go": {}}
	# The world's towns live beside its wars where the first town began with them (WorldTowns).
	facts["living"] = places.any(func(place: Dictionary) -> bool: return WorldTowns.is_on(place["city"]))
	if places.any(func(place: Dictionary) -> bool: return Perils.is_felt(place["city"])):
		facts[WorldWeather.SHARED] = true
	for place: Dictionary in places:
		add_part(facts, get_part(place["city"]))
		for part: Dictionary in (place["city"] as City).defense.front.get(LEFT, []):
			add_part(facts, part)
	facts["founded"] = get_own_nations(places)
	return facts

# Every nation the player's towns founded, in the order they did, those of towns since gone among them.
static func get_own_nations(places: Array[Dictionary]) -> Array[Dictionary]:
	var nations: Array[Dictionary] = []
	for place: Dictionary in places:
		var front: Dictionary = (place["city"] as City).defense.front
		for part: Dictionary in [front] + front.get(LEFT, []):
			if part.has("own"):
				nations.append(part["own"])
	nations.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return nations

# One town's part in them.
static func get_part(city: City) -> Dictionary:
	var front: Dictionary = city.defense.front
	var part: Dictionary = {"region": int(front["region"]), "from": int(front["from"]), "until": FOREVER}
	for given: String in GIVEN + ["help", "own", TradeWake.DEALT, FarLand.FELLED] + ([WorldAges.SINCE, WorldAges.TAUGHT] if TownAges.is_on(city) else []):
		if front.has(given):
			part[given] = front[given]
	if TakenTown.is_lived(city):
		part["id"] = TakenTown.get_id(city)
		part["people"] = city.product_lines[TakenTown.KEY]["people"]
	return part

static func add_part(facts: Dictionary, part: Dictionary) -> void:
	(facts["guarded"].get_or_add(int(part["region"]), []) as Array).append([int(part["from"]), int(part["until"])])
	for given: String in GIVEN:
		facts[given].merge(part.get(given, {}))
	# Two towns may each have married into one house, years apart: the claim runs from the first.
	for pair: String in part.get(CrownMarriage.KIN, {}):
		facts[CrownMarriage.KIN][pair] = mini(int(facts[CrownMarriage.KIN][pair]), int(part[CrownMarriage.KIN][pair]))
	TradeWake.add_dealt(facts, part)
	FarLand.add_felled(facts, part)
	TownAges.add_taught(facts, part)
	for key: String in part.get("help", {}):
		facts["help"][key] = int(facts["help"].get(key, 0)) + int(part["help"][key])
	if part.has("id"):
		(facts["lived"].get_or_add(int(part["id"]), {}) as Dictionary).merge(part["people"], true)
		if int(part["until"]) < FOREVER:
			(facts["let_go"].get_or_add(int(part["id"]), []) as Array).append(int(part["until"]))

# A town stops being the player's. What it did still happened, so the seat keeps its part.
static func hand_over(city: City, seat: City, broke_away: bool) -> void:
	if city.defense.front.is_empty() or seat.defense.front.is_empty():
		return
	var year: int = int(seat.defense.front["year"])
	TakenTown.note_people(city, year)
	var part: Dictionary = get_part(city).duplicate(true)
	part["until"] = year
	part["broke_away"] = broke_away
	var left: Array = seat.defense.front.get_or_add(LEFT, [])
	left.append(part)
	left.append_array(city.defense.front.get(LEFT, []))
	seat.defense.front["since"] = mini(int(seat.defense.front["since"]), int(city.defense.front["since"]))

# The borders as they stand: every year done, and what has already changed hands in this one.
static func get_owners(world: WorldMapData, places: Array[Dictionary], year: int) -> Dictionary:
	var state: Dictionary = WorldWars.replay(world, get_since(places), year, gather(places))
	WorldWars.apply_fates(state, year)
	return state

# A loaded game's map, before its first month (GameState.restore).
static func redraw(world: WorldMapData, places: Array[Dictionary], year: int) -> void:
	var on: Array[Dictionary] = places.filter(func(place: Dictionary) -> bool: return not (place["city"] as City).defense.front.is_empty())
	for own: Dictionary in get_own_nations(on):
		OwnNation.add_kingdom(world, own)
	var state: Dictionary = {"owners": WorldWars.get_founding_owners(world)} if on.is_empty() else get_owners(world, on, year)
	WorldWars.draw(world, state["owners"])
	WorldTowns.draw(world, state)

# The year turns, or a town has fallen: the map, the news, and whom each nation fights this year. A part each.
static func get_turn_parts(world: WorldMapData, on: Array[Dictionary], fallen: Array[Dictionary], year: int, month: int) -> Array:
	# What the parts hand on: "state", the world as the year opens, and "foes", whom each nation fights in it.
	var known: Dictionary = {}
	var parts: Array = [
		func() -> void:
			for place: Dictionary in on:
				TakenTown.note_people(place["city"], year)
				TownAges.note(place["city"], year, month)
			known["state"] = get_owners(world, on, year),
		func() -> void: WorldWars.draw(world, known["state"]["owners"]),
		func() -> void: WorldTowns.draw(world, known["state"]),
		func() -> void:
			for place: Dictionary in fallen:
				change_crown(place["city"], world, world.get_kingdom(int((place["city"] as City).defense.front["fell"])), place["position"]),
		func() -> void: known["foes"] = WorldWars.replay(world, get_since(on), year + 1, gather(on))["foes"]]
	parts.append_array(DayRunner.each(on, func(place: Dictionary) -> void: hear_of_the_year(world, on, place, known["state"], known["foes"], year)))
	return parts

static func hear_of_the_year(world: WorldMapData, on: Array[Dictionary], place: Dictionary, state: Dictionary, foes: Dictionary, year: int) -> void:
	var city: City = place["city"]
	var front: Dictionary = city.defense.front
	front["met"] = true
	var own: int = int(city.nation.get("id", -1))
	var news: Array[String] = []
	for entry: Dictionary in state["log"]:
		if int(entry["year"]) == year - 1:
			# The town's own nation first.
			if own >= 0 and (int(entry["by"]) == own or int(entry["from"]) == own):
				news.push_front(WorldWars.describe(world, entry))
			else:
				news.append(WorldWars.describe(world, entry))
	if state.has("towns"):
		TownAges.hear(city, world, state, place["position"])
		news = news.slice(0, 2) + WorldTowns.reach(city, world, state, place["position"], year, on)
	front["news"] = news.slice(0, 5)
	if own >= 0:
		var foe: WorldMapData.Kingdom = world.get_kingdom(int(foes.get(own, -1)))
		city.nation["foe"] = {} if foe == null else {"id": foe.id, "name": foe.name}
	var was: int = int((front["was"] as Dictionary).get("id", -1))
	front["can_rise"] = was >= 0 and (OwnNation.is_own(world.get_kingdom(was)) or WorldWars.get_border(world, state["owners"], was, own).has(int(front["region"])))
	if OwnNation.is_ruled(city) and OwnNation.is_seat(city) and state.has("towns"):
		var lived: Array[int] = []
		for other: Dictionary in on:
			lived.append(TakenTown.get_id(other["city"]))
		TakenTown.note_held(city, world, state, lived)
	if OwnNation.is_ruled(city):
		front["neighbours"] = world.kingdoms.filter(func(other: WorldMapData.Kingdom) -> bool: return other.id != own and not WorldWars.get_border(world, state["owners"], own, other.id).is_empty()).map(func(other: WorldMapData.Kingdom) -> Dictionary: return {"id": other.id, "name": other.name, "might": WorldWars.get_strength(state, other.id, year) * EconomyBalance.WAR_HOME_GROUND / OwnNation.get_bare_strength(state, own, year)})
		front["open"] = not WorldWars.get_open_land(world, state["owners"], own).is_empty()
		front["lands"] = (state["owners"] as PackedInt32Array).count(own) - 1
	NationTrade.redraw_towns(city, world)
	front["rule"] = WorldCrowns.get_lines(world, state, own)
	ForeignAffairs.meet(city, world, foes, state)

# --- The front reaches the town ------------------------------------------------------------------------------

static func threaten(city: City, world: WorldMapData, threat: Dictionary) -> void:
	var front: Dictionary = city.defense.front
	if threat.is_empty() or not (front["siege"] as Dictionary).is_empty() or front.has("fell"):
		return
	var by: WorldMapData.Kingdom = world.get_kingdom(int(threat["by"]))
	if by.id == int(city.nation.get("id", -1)):
		return
	var character: String = NationPolicy.get_character(NationCoin.describe(world.world_seed, by))
	if threat["kind"] == "settled" and not (character == NationPolicy.GRASPING and int(front["refused"]) > 0):
		front["envoy"] = {"by": by.id, "name": by.name}
		return
	if city.households.size() < EconomyBalance.NATION_LEVY_FROM:
		# No one besieges a hamlet: the land is taken, and it with the land.
		front["fell"] = by.id
		city.settlement.record("passed_to_%d_%d" % [by.id, city.construction.day], "Soldiers of %s rode in, and no one could stop them" % by.name)
		return
	besiege(city, by.id, by.name, character, false)

static func besiege(city: City, by: int, by_name: String, character: String, rising: bool) -> void:
	var defense: TownDefense = city.defense
	var families: int = city.households.size()
	# Its own crown sends men, more to a town it thinks well of. A rising has what its friends can slip in, and the
	# player's own nation a man from each land it holds.
	var relief: int = 0
	if rising:
		relief = EconomyBalance.WAR_RISING_FRIENDS
	elif OwnNation.is_ruled(city):
		relief = mini(int(defense.front.get("lands", 0)) + ForeignAffairs.count_allies(city) * EconomyBalance.ALLY_MEN, EconomyBalance.WAR_RELIEF_MOST)
	elif NationCoin.has_crown(city):
		relief = clampi(1 + ceili(float(families) / 8.0) + NationArms.get_standing(city), 0, EconomyBalance.WAR_RELIEF_MOST)
	defense.front["siege"] = {"by": by, "name": by_name, "relief": relief, "rising": rising, "conduct": NationArms.BY_CHARACTER[character]["conduct"]}
	defense.end_raid()
	defense.raid_kind = ARMY
	defense.raid_strength = get_army_size(families)
	defense.raid_day = city.construction.day + EconomyBalance.WAR_ARMY_DAYS

static func get_army_size(families: int) -> int:
	return clampi(EconomyBalance.WAR_ARMY_LEAST + ceili(float(families) * EconomyBalance.WAR_ARMY_FAMILIES), EconomyBalance.WAR_ARMY_LEAST, EconomyBalance.WAR_ARMY_MOST)

# How often the town would hold, 0-1, if it rose against its crown today and called up everyone it could.
static func get_rising_odds(city: City) -> float:
	var called: Array[int] = city.defense.choose_militia(EconomyBalance.MILITIA_FAMILIES * 2)
	return TownBattle.count_wins(city, TownBattle.make_guard(city, called, false, false, make_men(EconomyBalance.WAR_RISING_FRIENDS)), get_army_size(city.households.size()), ARMY)

# What the player is told before it does.
static func describe_rising(city: City) -> String:
	return "Its garrison would come with about %d soldiers. With the militia called, the town %s. %s" % [get_army_size(city.households.size()), TownBattle.describe_forecast(get_rising_odds(city)), LostWar.describe_price(city)]

static func get_siege(city: City) -> Dictionary:
	return city.defense.front.get("siege", {})

static func is_besieged(city: City) -> bool:
	return city.defense.raid_kind == ARMY and not get_siege(city).is_empty()

# The part of the stores a victorious army carries off.
static func get_plunder(city: City) -> float:
	return EconomyBalance.WAR_PLUNDER if get_siege(city).get("conduct", "") == "plunder" else 0.0

# Its own crown's men, fighting beside the town.
static func get_relief(city: City) -> Array[Dictionary]:
	return make_men(int(get_siege(city)["relief"]) if is_besieged(city) else 0)

static func make_men(number: int) -> Array[Dictionary]:
	var men: Array[Dictionary] = []
	for _one in range(number):
		var fighter: Dictionary = TownBattle.make_fighter("footmen", ["shields", "padded_armour"], -1, EconomyBalance.WAR_RELIEF_SKILL)
		# Their arms are the crown's, not the town's to lose.
		fighter["gear"] = [] as Array[String]
		men.append(fighter)
	return men

# How it ended: held, or not. A town that paid the army to go has held.
static func end_siege(city: City, held: bool, fought: bool) -> void:
	var front: Dictionary = city.defense.front
	var siege: Dictionary = front["siege"]
	front["siege"] = {}
	if bool(siege.get("founding", false)):
		if held:
			front["fell"] = OwnNation.FREE
		else:
			front.erase("founding")
			front["unrest"] = EconomyBalance.WAR_UNREST_CRUSHED
			LostWar.begin(city, str(siege["name"]))
			NationArms.change_standing(city, -EconomyBalance.NATION_STANDING_MOST)
			city.settlement.record("nation_crushed_%d" % city.construction.day, "The town declared itself free of %s, and was beaten down" % siege["name"])
	elif bool(siege["rising"]):
		if held:
			front["fell"] = int(front["was"]["id"])
			city.settlement.record("rose_%d" % city.construction.day, "The town rose against %s, and won its old crown back" % siege["name"])
		else:
			front["unrest"] = EconomyBalance.WAR_UNREST_CRUSHED
			LostWar.begin(city, str(siege["name"]))
			NationArms.change_standing(city, -EconomyBalance.NATION_STANDING_MOST)
			city.settlement.record("rising_crushed_%d" % city.construction.day, "The town rose against %s, and was beaten down" % siege["name"])
	elif held:
		if fought:
			if NationCoin.has_crown(city):
				NationArms.change_standing(city, 2)
			for household: Household in city.households:
				household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
			city.settlement.record("held_%d" % city.construction.day, "The town held against the army of %s" % siege["name"])
	else:
		front["fell"] = int(siege["by"])
		city.settlement.record("fell_%d" % city.construction.day, "The town %s the army of %s" % ["fell to" if fought else "opened its gates to", siege["name"]])

# --- The player's answers (TownDefense.set_training) ---------------------------------------------------------

static func answer(city: City, how: String) -> bool:
	var front: Dictionary = city.defense.front
	var envoy: Dictionary = front.get("envoy", {})
	match how:
		"surrender":
			if not is_besieged(city) or bool(get_siege(city)["rising"]):
				return false
			front["gates_opened"] = true
			end_siege(city, false, false)
			city.defense.end_raid()
		"join":
			if envoy.is_empty():
				return false
			front["fell"] = int(envoy["by"])
			front["gates_opened"] = true
			front["envoy"] = {}
			city.settlement.record("joined_%d" % city.construction.day, "The town chose to join %s" % envoy["name"])
		"decline":
			if envoy.is_empty():
				return false
			front["refused"] = int(front["refused"]) + 1
			front["envoy"] = {}
		"rise":
			if not may_rise(city):
				return false
			besiege(city, int(city.nation["id"]), str(city.nation["name"]), str(city.nation["character"]), true)
		_:
			return false
	return true

static func may_rise(city: City) -> bool:
	var front: Dictionary = city.defense.front
	return bool(front.get("can_rise", false)) and get_siege(city).is_empty() and not front.has("fell") and not LostWar.is_quartered(city) and float(front["unrest"]) >= EconomyBalance.WAR_UNREST_RISES and city.households.size() >= EconomyBalance.NATION_LEVY_FROM

# --- Under a new crown ----------------------------------------------------------------------------------------

static func change_crown(city: City, world: WorldMapData, kingdom: WorldMapData.Kingdom, position: Vector2) -> void:
	var front: Dictionary = city.defense.front
	front.erase("fell")
	var willing: bool = bool(front.get("gates_opened", false))
	front.erase("gates_opened")
	var before: Dictionary = {} if not NationCoin.has_crown(city) else {"id": int(city.nation["id"]), "name": str(city.nation["name"])}
	if before.get("id", -1) == kingdom.id:
		return
	LostWar.leave(city)
	var home_again: bool = int((front["was"] as Dictionary).get("id", -1)) == kingdom.id
	NationCoin.change_nation(city, world, kingdom, position)
	front["envoy"] = {}
	var ruled: bool = OwnNation.is_ruled(city)
	front["was"] = {} if home_again or ruled else before
	front["unrest"] = 0.0 if home_again or ruled or before.is_empty() and willing else (EconomyBalance.WAR_UNREST_OPENED if willing else EconomyBalance.WAR_UNREST_TAKEN)
	for household: Household in city.households:
		if home_again:
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
		elif not willing and not ruled and is_sore(household):
			household.contentment = maxi(0, household.contentment - 1)

static func is_sore(household: Household) -> bool:
	return SORE.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0)

# Each month a taken town grows used to its crown, sooner to one that treats it well. While it is restless, the
# proud are unhappy at each season's turn.
static func calm(city: City) -> void:
	LostWar.advance_month(city)
	var front: Dictionary = city.defense.front
	if float(front["unrest"]) <= 0.0:
		return
	front["unrest"] = maxf(0.0, float(front["unrest"]) - EconomyBalance.WAR_UNREST_FADES * (1.0 + 0.25 * float(NationArms.get_standing(city))))
	if float(front["unrest"]) >= EconomyBalance.WAR_UNREST_RISES and int(city.resources.get("migration_month_index", 0)) % 3 == 0:
		for household: Household in city.households:
			if is_sore(household):
				household.contentment = maxi(0, household.contentment - 1)

# --- For the player ------------------------------------------------------------------------------------------

# Cards for the Overview: [{priority, tone "alert" or "caution", title, lines, buttons}].
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var front: Dictionary = city.defense.front
	if front.is_empty() or not TownBattle.is_on(city):
		return cards
	var envoy: Dictionary = front["envoy"]
	if not envoy.is_empty():
		cards.append({"priority": 91, "title": "An envoy from %s" % envoy["name"], "lines": ["%s has settled the land around and offers the town a place in it: its coin, its trade and its soldiers, and its laws and wars with them." % envoy["name"], "Staying free costs nothing today. Not every crown asks twice."], "buttons": [{"text": "Join %s" % envoy["name"], "action": {"action": "train", "front": "join"}}, {"text": "Stay free", "action": {"action": "train", "front": "decline"}}]})
	if may_rise(city):
		cards.append({"priority": 45, "title": "The town remembers %s" % front["was"]["name"], "lines": ["%s took this town, and its families have not settled to it. %s is still over the border." % [city.nation["name"], front["was"]["name"]], "Raise the town, and the garrison will come within %d days. Hold, and it is %s again. Fail, and the crown will not forget." % [EconomyBalance.WAR_ARMY_DAYS, front["was"]["name"]], describe_rising(city), describe_unrest(city)], "buttons": [{"text": "Rise against %s" % city.nation["name"], "action": {"action": "train", "front": "rise"}}]})
	return cards

# What the band's card says when the band is an army.
static func get_siege_lines(city: City) -> Array[String]:
	var siege: Dictionary = get_siege(city)
	var lines: Array[String] = []
	if bool(siege["rising"]):
		lines.append("The garrison of %s is coming to put the town down." % siege["name"])
	else:
		lines.append("If the town falls, or opens its gates, it will belong to %s. %s" % [siege["name"], "Its soldiers keep what they take." if siege["conduct"] == "plunder" else "Its soldiers leave stores alone."])
	if int(siege["relief"]) > 0:
		lines.append("%d soldiers have come to help." % int(siege["relief"]))
	elif NationCoin.has_crown(city):
		lines.append("The crown has sent no one.")
	return lines

static func describe_unrest(city: City) -> String:
	var unrest: float = float(city.defense.front.get("unrest", 0.0))
	if unrest <= 0.0:
		return ""
	return "The town is %s under its new crown." % ("seething" if unrest >= 50.0 else ("restless" if unrest >= EconomyBalance.WAR_UNREST_RISES else "growing used to life"))

# Word of the wars, for the Community page.
static func get_lines(city: City) -> Array[String]:
	var lines: Array[String] = []
	var foe: Dictionary = city.nation.get("foe", {})
	if not foe.is_empty():
		lines.append("%s is fighting %s this year." % [city.nation["name"], foe["name"]])
	for line: String in city.defense.front.get("rule", []):
		lines.append("%s: %s" % [city.nation.get("name", "The crown"), line])
	for line: String in city.defense.front.get("news", []):
		lines.append("Last year: %s" % line)
	if describe_unrest(city) != "":
		lines.append(describe_unrest(city))
	return lines
