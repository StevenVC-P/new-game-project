class_name LandWays
extends RefCounted

# How families see the land they live by, and what that does to it (owner, 2026-12-30; docs/LAND_WAYS.md). Four questions:
#
# - Where a way comes from. A family is born nearer to one by its beliefs (BORN), and its life moves it: a full winter off
#   the lake, a hungry one, woods seen shrinking. Children take most of what their parents had come to (inherit).
# - How they meet. Families who hold a place holy, or would keep it, ask the player to leave it alone, against those who
#   work there. One that is kept is asked for again when the others run short.
# - What they do to the world. The holy and the keepers take less and waste less; those who use land to last cut it to grow
#   again once it thins; those who take and move on bring home the most, leave the least, and go when it is spent. Kept
#   places, lost ones and the town's own signs stand on the map (TownSignPainter).
# - What is left. The town's record says each year what still stands, and how the founders' homes and their grandchildren's
#   see it.
#
# No way is scored. Kept in City.product_lines["land_ways"]: {"homes": {family id: {"way", "lean": {way: float}}}, "began"
# {"day", "woods", "fish", "game"}, "left" {kind: share}, "places" [{"kind", "why", "at", "tiles", "family", "name", "day",
# "lost" (day, -1 standing)}], "ask" {"kind", "family", "day", ...}, "quiet" (the day the next may come), "signs" [what, ...],
# "sign_since", "years" [{"year", "woods", "fish", "game", "ways"}], "news" {"day", "lines"}}.

const PART: String = "land_ways"
const KEY: String = "land_ways"

const HOLY: String = "holy"
const KEEP: String = "keep"
const LAST: String = "last"
const TAKE: String = "take"
const WAYS: Array[String] = [HOLY, KEEP, LAST, TAKE]
const NAMES: Dictionary = {HOLY: "hold the land holy", KEEP: "keep it for those to come", LAST: "use it, and mean it to last", TAKE: "take what it gives and move on"}
const ONE: Dictionary = {HOLY: "holds the land holy", KEEP: "keeps it for those to come", LAST: "uses it, and means it to last", TAKE: "takes what it gives and moves on"}
const MEANS: Dictionary = {
	HOLY: "They take less than they could, and ask that some places be left alone.",
	KEEP: "They leave the young and cut so that it grows again.",
	LAST: "They take a full day's worth, and look after it once it thins.",
	TAKE: "They bring home the most and waste the most, and go when it is spent.",
}
# What a family is born nearer to, by each belief it holds.
const BORN: Dictionary = {
	HOLY: {"ancestral": 1.0, "omen_watchers": 1.0, "devout": 0.6, "old_ways": 0.4, "forest": 0.4, "water": 0.4, "elder_reverence": 0.3, "worldly": -1.2, "coin_minded": -0.5},
	KEEP: {"stewardship": 1.0, "rooted": 0.7, "forest": 0.5, "water": 0.5, "open_country": 0.5, "simple_living": 0.4, "elder_reverence": 0.3, "wanderlust": -0.6, "expedient": -0.6, "acquisitive": -0.4},
	LAST: {"thrifty": 0.7, "coin_minded": 0.7, "landholding": 0.7, "private_holdings": 0.4, "industrious": 0.4, "hard_money": 0.3, "lavish": -0.5, "free_spirited": -0.3},
	TAKE: {"acquisitive": 0.9, "expedient": 0.8, "wanderlust": 0.6, "daring": 0.5, "lavish": 0.4, "surging": 0.2, "rooted": -0.7, "stewardship": -0.9, "cautious": -0.4},
}
const FAITHS: Array[String] = ["ancestral", "omen_watchers", "devout"]
# Who learns from a good year that there is more to be had, and who that it is worth making last.
const GRASPING: Array[String] = ["acquisitive", "expedient", "wanderlust", "lavish"]
const THRIFTY: Array[String] = ["thrifty", "coin_minded", "landholding", "private_holdings"]

const WOODS: String = "woods"
const FISH: String = "fish"
const GAME: String = "game"
# What each work on the wild draws on.
const DRAWS_ON: Dictionary = {"fisher": FISH, "hunter": GAME, "woodcutter": WOODS, "collier": WOODS}
const TILLS: Array[String] = ["farm", "herder"]
const DIGS: Array[String] = ["quarry", "mine", "coal_mine", "brickworks"]

const GROVE: String = "grove"
const SHORE: String = "shore"
const ASK_KEEP: String = "keep"
const ASK_OPEN: String = "open"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city) and not city.local_map.is_empty()

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

# --- A family's way ----------------------------------------------------------------------------------------------

static func get_home(city: City, household: Household) -> Dictionary:
	return (get_state(city).get("homes", {}) as Dictionary).get(household.id, {})

# "" while it has no strong view of it, as most haven't.
static func get_way(city: City, household: Household) -> String:
	return "" if household == null else str(get_home(city, household).get("way", ""))

static func get_born(household: Household, way: String) -> float:
	var sum: float = 0.0
	for value: String in BORN[way]:
		sum += float(BORN[way][value]) * (0.5 + 0.5 * HouseholdCharacter.get_strength(household, value)) if HouseholdCharacter.get_strength(household, value) > 0 else 0.0
	return sum

# Its own beliefs and what its life has shown it. It changes its mind only for a way it leans to clearly more.
static func settle(household: Household, home: Dictionary) -> String:
	var held: String = str(home.get("way", ""))
	var best: String = ""
	var most: float = EconomyBalance.LAND_WAY_LEAST
	for way: String in WAYS:
		var pull: float = get_born(household, way) + float((home["lean"] as Dictionary).get(way, 0.0)) + (EconomyBalance.LAND_WAY_HOLDS if way == held else 0.0)
		if pull > most:
			most = pull
			best = way
	home["way"] = best
	return best

static func get_work(city: City, household: Household) -> String:
	return str(get_works(city).get(household.id, ""))

# {family id: its work}, once for all of them.
static func get_works(city: City) -> Dictionary:
	var works: Dictionary = {}
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and building.is_production_building() and not works.has(building.assigned_household_id):
			works[building.assigned_household_id] = BuildingTiers.get_base_type(building.type)
	return works

static func holds_any(household: Household, values: Array) -> bool:
	return values.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0)

# What a month taught a family: {way: how much}. Its work, its table, and what has become of the land it draws on.
static func get_lessons(city: City, household: Household, work: String, fortune: float) -> Dictionary:
	var found: Dictionary = {HOLY: 0.0, KEEP: 0.0, LAST: 0.0, TAKE: 0.0}
	var way: String = get_way(city, household)
	var kind: String = DRAWS_ON.get(work, "")
	var works_land: bool = kind != "" or TILLS.has(work) or DIGS.has(work)
	if fortune > 0.0 and works_land and holds_any(household, GRASPING):
		found[TAKE] += 1.0
	elif fortune > 0.0 and works_land and holds_any(household, THRIFTY):
		found[LAST] += 1.0
	elif fortune > 0.0:
		if kind in [FISH, GAME]:
			# It feeds them. Those with a faith thank it; the rest learn to want it there next year.
			found[HOLY] += 1.0 if holds_any(household, FAITHS) else 0.2
			found[KEEP] += 0.8
		elif kind == WOODS or DIGS.has(work):
			found[LAST] += 0.6
			found[TAKE] += 0.4
		elif TILLS.has(work):
			found[KEEP] += 0.4
			found[LAST] += 0.4
	elif fortune < 0.0 and (kind != "" or TILLS.has(work)):
		found[TAKE] += 1.6
		found[HOLY] -= 0.8
		found[KEEP] -= 0.8
	if kind == "":
		return found
	var left: float = get_left(city, kind)
	if left < EconomyBalance.LAND_THIN:
		# It is going, and they see it every day. What that means to them is their own.
		if way in [HOLY, KEEP]:
			found[way] += 0.8
		elif holds_any(household, ["rooted", "stewardship", "elder_reverence"]):
			found[KEEP] += 0.8
		elif way != TAKE:
			found[LAST] += 0.6
	elif left > EconomyBalance.LAND_PLENTY:
		found[TAKE] += 0.3
	return found

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var state: Dictionary = ProductLines.get_table(city, KEY)
	begin(city, state)
	state["left"] = measure(city, state["began"])
	var homes: Dictionary = state["homes"]
	var living: Dictionary = {}
	var at_work: Dictionary = get_works(city)
	for household: Household in city.households:
		living[household.id] = true
		var home: Dictionary = homes.get_or_add(household.id, {"way": "", "lean": {}})
		var lessons: Dictionary = get_lessons(city, household, str(at_work.get(household.id, "")), LivedBy.get_fortune(household))
		for way: String in lessons:
			learn(home, way, float(lessons[way]) * EconomyBalance.LAND_EVIDENCE)
		settle(household, home)
	for id: Variant in homes.keys():
		if not living.has(id):
			homes.erase(id)
	if city.construction.day % Calendar.DAYS_PER_YEAR < Calendar.DAYS_PER_MONTH and city.construction.day >= Calendar.DAYS_PER_YEAR:
		close_year(city, state)
	if (state["signs"] as Array).is_empty() or city.construction.day % Calendar.DAYS_PER_YEAR < Calendar.DAYS_PER_MONTH:
		choose_signs(city, state)
	check_places(city, state)
	bring(city, state)

static func learn(home: Dictionary, way: String, amount: float) -> void:
	home["lean"][way] = snappedf(clampf(float((home["lean"] as Dictionary).get(way, 0.0)) * EconomyBalance.LAND_FADES + amount, -EconomyBalance.LAND_LEAN_MOST, EconomyBalance.LAND_LEAN_MOST), 0.0001)

# As the town stood when this began: at its founding, or when an older save is first lived on.
static func begin(city: City, state: Dictionary) -> void:
	if state.has("began"):
		return
	state.merge({"homes": {}, "places": [], "signs": [], "years": [], "sign_since": city.construction.day})
	state["began"] = {"day": city.construction.day, WOODS: count_timber(city), FISH: city.land.get_capacity(FISH), GAME: city.land.get_capacity(GAME)}
	for household: Household in city.households:
		var home: Dictionary = {"way": "", "lean": {}}
		state["homes"][household.id] = home
		settle(household, home)

# A new home takes most of what its parents had come to, and how they were at the last more than how they began.
static func inherit(city: City, child: Household, parents: Array) -> void:
	if not is_on(city) or get_state(city).is_empty():
		return
	var lean: Dictionary = {}
	for way: String in WAYS:
		var sum: float = 0.0
		for parent: Household in parents:
			var home: Dictionary = get_home(city, parent)
			sum += float((home.get("lean", {}) as Dictionary).get(way, 0.0)) + (EconomyBalance.LAND_TAUGHT if str(home.get("way", "")) == way else 0.0)
		lean[way] = snappedf(EconomyBalance.LAND_INHERITED * sum / maxf(1.0, float(parents.size())), 0.0001)
	var own: Dictionary = {"way": "", "lean": lean}
	get_state(city)["homes"][child.id] = own
	settle(child, own)

# {way: how many families}, those who have no strong view under "".
static func count_ways(city: City, keep: Callable = Callable()) -> Dictionary:
	var counts: Dictionary = {"": 0}
	for household: Household in city.households:
		if keep.is_null() or keep.call(household):
			var way: String = get_way(city, household)
			counts[way] = int(counts.get(way, 0)) + 1
	return counts

static func get_holders(city: City, ways: Array) -> Array[Household]:
	return city.households.filter(func(household: Household) -> bool: return ways.has(get_way(city, household)))

# --- The land ----------------------------------------------------------------------------------------------------

# Timber standing by the heart, where the town cuts: far woods it never reaches would hide what it does to the near.
# With `open`, only what may be felled.
static func count_timber(city: City, open: bool = false) -> int:
	var middle: Vector2 = Vector2(city.logistics.map_size()) * 0.5
	var reach: float = SiteSurvey.NEAR_HEART_TILES
	var sum: int = 0
	for y: int in range(maxi(0, int(middle.y - reach)), mini(city.local_map.size(), int(middle.y + reach) + 1)):
		for x: int in range(maxi(0, int(middle.x - reach)), mini(city.local_map[y].size(), int(middle.x + reach) + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_to(middle) <= reach and not (open and city.woodland.is_protected(Vector2i(x, y))):
				sum += TownWoodland.get_timber(city.local_map[y][x])
	return sum

# The share of each still there, against the beginning. Game goes with its woods.
static func measure(city: City, began: Dictionary) -> Dictionary:
	var left: Dictionary = {WOODS: 1.0 if int(began[WOODS]) <= 0 else float(count_timber(city)) / float(began[WOODS])}
	for kind: String in [FISH, GAME]:
		left[kind] = 1.0 if float(began[kind]) <= 0.0 else city.land.get_stock(kind) * city.land.get_capacity(kind) / float(began[kind])
	for kind: String in left:
		left[kind] = snappedf(left[kind], 0.001)
	return left

static func get_left(city: City, kind: String) -> float:
	return float((get_state(city).get("left", {}) as Dictionary).get(kind, 1.0))

static func get_worker(city: City, building: Building) -> Household:
	return city.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null

# How much of a day's catch or cut a family brings home (TownLand.get_output_factor).
static func get_pace(city: City, building: Building) -> float:
	var kind: String = DRAWS_ON.get(BuildingTiers.get_base_type(building.type), "")
	if kind == "" or get_state(city).is_empty() or not is_on(city):
		return 1.0
	var pace: float = float(EconomyBalance.LAND_PACE.get(get_way(city, get_worker(city, building)), 1.0))
	# No one fishes a kept shore, so each fisher rows farther.
	return pace * (pow(EconomyBalance.LAND_SHORE_ROW, get_standing(city, SHORE).size()) if kind == FISH else 1.0)

# How much comes out of the stock for each unit brought home (TownLand.note_catch).
static func get_waste(city: City, building: Building) -> float:
	return float(EconomyBalance.LAND_WASTE.get(get_way(city, get_worker(city, building)), 1.0)) if not get_state(city).is_empty() and is_on(city) else 1.0

# A family that cuts above the root of its own accord, where the town has no rule for its woods (CommonWoods.spares).
static func spares(city: City, household: Household) -> bool:
	if get_state(city).is_empty() or not is_on(city):
		return false
	var way: String = get_way(city, household)
	return way in [HOLY, KEEP] or way == LAST and get_left(city, WOODS) < EconomyBalance.LAND_THIN

# How a family's way weighs on keeping the town's rule for the woods (CommonWoods.get_heed).
static func get_heed(city: City, household: Household) -> float:
	return float(EconomyBalance.LAND_HEED.get(get_way(city, household), 0.0))

# Fish breed in a shore no one works (TownLand.advance_day).
static func get_fish_growth(city: City) -> float:
	return 1.0 if get_state(city).is_empty() or not is_on(city) else 1.0 + EconomyBalance.LAND_SHORE_BREEDS * get_standing(city, SHORE).size()

# A family that takes and moves on, once what it lives by is spent. One a year, and never from a small town
# (HouseholdMigration.resolve_departure).
static func get_mover(city: City) -> Household:
	if get_state(city).is_empty() or not is_on(city) or city.households.size() < EconomyBalance.LAND_MOVES_FROM or city.construction.day < int(get_state(city).get("moved", -Calendar.DAYS_PER_YEAR)) + Calendar.DAYS_PER_YEAR:
		return null
	for household: Household in get_holders(city, [TAKE]):
		var kind: String = DRAWS_ON.get(get_work(city, household), "")
		if kind != "" and get_left(city, kind) < EconomyBalance.LAND_SPENT:
			get_state(city)["moved"] = city.construction.day
			city.settlement.record("moved_on_%d" % household.id, "%s took what the %s had to give, and moved on" % [city.get_household_label(household.id), kind])
			return household
	return null

# --- Places left alone -------------------------------------------------------------------------------------------

static func get_places(city: City) -> Array:
	return get_state(city).get("places", [])

static func get_standing(city: City, kind: String = "") -> Array:
	return get_places(city).filter(func(place: Dictionary) -> bool: return int(place["lost"]) < 0 and (kind == "" or place["kind"] == kind))

# What the map shows of all this, to know when to draw it again.
static func get_look(city: City) -> Array:
	return [get_signs(city), get_places(city).map(func(place: Dictionary) -> Array: return [place["at"], place["lost"]]), get_state(city).get("ask", {}).get("at", null), LandCompanies.get_scars(city).map(func(scar: Dictionary) -> Array: return [scar["until"], (scar["stumps"] as Array).size()]), KeptCatch.get_racks(city).size()]

static func is_loud(city: City) -> bool:
	return not (get_state(city).get("ask", {}) as Dictionary).is_empty()

# Once in a while the families who would leave a place alone ask for it, or those who work there ask for one back.
static func bring(city: City, state: Dictionary) -> void:
	var today: int = city.construction.day
	if not (state.get("ask", {}) as Dictionary).is_empty():
		if today - int(state["ask"]["day"]) >= EconomyBalance.PETITION_EXPIRY_DAYS * 2 or city.get_household_by_id(int(state["ask"]["family"])) == null:
			state.erase("ask")
			state["quiet"] = today + EconomyBalance.LAND_ASKS_EVERY
		return
	if today < maxi(int(state.get("quiet", 0)), EconomyBalance.LAND_ASKS_FROM):
		return
	var ask: Dictionary = find_reopening(city)
	if ask.is_empty():
		ask = find_place(city)
	if not ask.is_empty():
		ask["day"] = today
		state["ask"] = ask

static func find_place(city: City) -> Dictionary:
	var askers: Array[Household] = get_holders(city, [HOLY, KEEP])
	if askers.size() < EconomyBalance.LAND_ASKERS or get_standing(city).size() >= mini(EconomyBalance.LAND_PLACES_MOST, 1 + city.households.size() / EconomyBalance.LAND_PLACES_PER):
		return {}
	# The holy ask first, then whoever has been here longest.
	askers.sort_custom(func(a: Household, b: Household) -> bool:
		var first: bool = get_way(city, a) == HOLY
		return first if first != (get_way(city, b) == HOLY) else a.id < b.id)
	for asker: Household in askers.slice(0, 3):
		var from: Vector2i = city.logistics.map_size() / 2
		for building: Building in city.buildings:
			if building.id == asker.residence_building_id:
				from = building.tile
		var kinds: Array = [SHORE, GROVE] if get_work(city, asker) == "fisher" else [GROVE, SHORE]
		for kind: String in kinds:
			var at: Vector2i = find_block(city, kind, from)
			if at.x >= 0:
				return {"kind": ASK_KEEP, "place": kind, "at": at, "family": asker.id, "why": get_way(city, asker)}
	return {}

# The trees, or water, that hang together round a tile, no farther than two from it.
static func gather(city: City, at: Vector2i, kind: String) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = [at]
	var next: int = 0
	while next < tiles.size():
		for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var tile: Vector2i = tiles[next] + side
			if maxi(absi(tile.x - at.x), absi(tile.y - at.y)) <= 2 and not tiles.has(tile) and is_in_block(city, tile, kind):
				tiles.append(tile)
		next += 1
	return tiles

static func is_in_block(city: City, tile: Vector2i, kind: String) -> bool:
	if not city.woodland.is_inside(tile):
		return false
	return city.woodland.is_wooded(tile) and not city.woodland.is_protected(tile) if kind == GROVE else city.woodland.tile_data(tile)["type"] == "water"

# The nearest stand of trees, or stretch of water, that is enough of one to be a place.
static func find_block(city: City, kind: String, from: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var nearest: int = EconomyBalance.LAND_PLACE_REACH * EconomyBalance.LAND_PLACE_REACH + 1
	for y: int in range(from.y - EconomyBalance.LAND_PLACE_REACH, from.y + EconomyBalance.LAND_PLACE_REACH + 1):
		for x: int in range(from.x - EconomyBalance.LAND_PLACE_REACH, from.x + EconomyBalance.LAND_PLACE_REACH + 1):
			var at: Vector2i = Vector2i(x, y)
			var far: int = (at - from).length_squared()
			if far >= nearest or not is_in_block(city, at, kind) or get_places(city).any(func(place: Dictionary) -> bool: return ((place["at"] as Vector2i) - at).length_squared() < EconomyBalance.LAND_PLACES_APART * EconomyBalance.LAND_PLACES_APART):
				continue
			if gather(city, at, kind).size() >= (EconomyBalance.LAND_GROVE_TILES if kind == GROVE else EconomyBalance.LAND_SHORE_TILES):
				nearest = far
				best = at
	return best

# Those who work what a place would keep from them, and don't hold with leaving it.
static func get_against(city: City, kind: String) -> Array[Household]:
	var works: Array = ["fisher"] if kind == SHORE else ["woodcutter", "collier"]
	var at_work: Dictionary = get_works(city)
	return city.households.filter(func(household: Household) -> bool: return works.has(at_work.get(household.id, "")) and not get_way(city, household) in [HOLY, KEEP])

static func find_reopening(city: City) -> Dictionary:
	for place: Dictionary in get_standing(city):
		if city.construction.day - int(place["day"]) < EconomyBalance.LAND_ASKS_EVERY:
			continue
		var short: bool = count_timber(city, true) < EconomyBalance.LAND_THIN * float(get_state(city)["began"][WOODS]) if place["kind"] == GROVE else get_left(city, FISH) < EconomyBalance.LAND_THIN
		var against: Array[Household] = get_against(city, place["kind"])
		if short and not against.is_empty():
			against.sort_custom(func(a: Household, b: Household) -> bool:
				var first: bool = get_way(city, a) == TAKE
				return first if first != (get_way(city, b) == TAKE) else a.id < b.id)
			return {"kind": ASK_OPEN, "place": place["kind"], "at": place["at"], "family": against[0].id, "why": get_way(city, against[0])}
	return {}

# Whether what is asked has more families for it than against.
static func is_wanted(city: City) -> bool:
	var ask: Dictionary = get_state(city)["ask"]
	var with: int = get_holders(city, [HOLY, KEEP]).size()
	var against: int = get_against(city, ask["place"]).size()
	return with >= against if ask["kind"] == ASK_KEEP else against > with

# {"action": "land_ways", "yes": bool} (main).
static func act(city: City, option: Dictionary) -> void:
	var state: Dictionary = get_state(city)
	if not is_on(city) or not is_loud(city):
		return
	var ask: Dictionary = state["ask"]
	var yes: bool = bool(option.get("yes", false))
	state.erase("ask")
	state["quiet"] = city.construction.day + EconomyBalance.LAND_ASKS_EVERY
	var name: String = city.get_household_label(int(ask["family"]))
	var where: String = "The wood" if ask["place"] == GROVE else "The shore"
	# Either way it is the same two sides: those who would leave the place alone, and those who would work it.
	var left_alone: bool = yes == (ask["kind"] == ASK_KEEP)
	var line: String = ""
	if ask["kind"] == ASK_KEEP and yes:
		keep_place(city, ask, name)
		line = "%s is left alone. No one %s there." % [where, "cuts" if ask["place"] == GROVE else "casts a net"]
	elif ask["kind"] == ASK_KEEP:
		line = "%s stays open to whoever works it. %s said it understood, and did not say what." % [where, name]
	elif yes:
		lose_place(city, ask["at"])
		line = "%s is open again. Some went to watch the first %s, and some would not." % [where, "tree fall" if ask["place"] == GROVE else "net go out"]
	else:
		line = "%s stands. %s went back to work farther off." % [where, name]
	for household: Household in get_holders(city, [HOLY, KEEP]):
		var weight: float = EconomyBalance.LAND_ANSWER_TRUST * (2.0 if ask["kind"] == ASK_OPEN and yes else 1.0)
		city.social.adjust_trust(household, weight if left_alone else -weight, "what the town left alone" if left_alone else "what the town would not leave alone")
		learn(get_home(city, household), get_way(city, household), EconomyBalance.LAND_ANSWER_TEACHES)
	for household: Household in get_against(city, ask["place"]):
		city.social.adjust_trust(household, -EconomyBalance.LAND_ANSWER_TRUST if left_alone else EconomyBalance.LAND_ANSWER_TRUST, "the ground it may not work" if left_alone else "the ground it may work")
	state["news"] = {"day": city.construction.day, "lines": [line]}
	city.woodland.land_version += 1

static func keep_place(city: City, ask: Dictionary, name: String) -> void:
	var tiles: Array[Vector2i] = gather(city, ask["at"], ask["place"])
	if ask["place"] == GROVE:
		for tile: Vector2i in tiles:
			city.woodland.protected[tile] = true
			city.woodland.marked.erase(tile)
			city.woodland.cutting.erase(tile)
	(get_state(city)["places"] as Array).append({"kind": ask["place"], "why": ask["why"], "at": ask["at"], "tiles": tiles, "family": int(ask["family"]), "name": name, "day": city.construction.day, "lost": -1})
	city.settlement.record("kept_place_%d" % city.construction.day, "%s was left alone, at the asking of %s" % ["A wood" if ask["place"] == GROVE else "A stretch of shore", name])

static func lose_place(city: City, at: Vector2i) -> void:
	for place: Dictionary in get_standing(city):
		if place["at"] != at:
			continue
		place["lost"] = city.construction.day
		for tile: Vector2i in place["tiles"]:
			city.woodland.protected.erase(tile)
		city.settlement.record("lost_place_%d" % city.construction.day, "The %s left alone since year %d was opened again" % ["wood" if place["kind"] == GROVE else "shore", int(place["day"]) / Calendar.DAYS_PER_YEAR + 1])

# A kept wood the player has cleared, built on or lifted the keeping from is as lost as one opened by asking.
static func check_places(city: City, state: Dictionary) -> void:
	for place: Dictionary in get_standing(city, GROVE):
		var still: int = (place["tiles"] as Array).filter(func(tile: Vector2i) -> bool: return city.woodland.is_wooded(tile) and city.woodland.is_protected(tile)).size()
		if still * 2 >= (place["tiles"] as Array).size():
			continue
		lose_place(city, place["at"])
		if (state.get("ask", {}) as Dictionary).get("at", Vector2i(-1, -1)) == place["at"]:
			state.erase("ask")
		for household: Household in get_holders(city, [HOLY, KEEP]):
			city.social.adjust_trust(household, -EconomyBalance.LAND_ANSWER_TRUST * 2.0, "what the town would not leave alone")
		state["news"] = {"day": city.construction.day, "lines": ["The wood kept for %s is not kept any more. No one was asked." % place["name"]]}

# The player has set a rule for the woods (CommonWoods.set_rule): each way takes it as its own.
static func on_woods_rule(city: City, spared: bool) -> void:
	if get_state(city).is_empty() or not is_on(city):
		return
	for household: Household in city.households:
		var felt: float = float({HOLY: 0.5, KEEP: 1.0, LAST: 0.3, TAKE: -0.8}.get(get_way(city, household), 0.0)) * EconomyBalance.LAND_ANSWER_TRUST
		if felt != 0.0:
			city.social.adjust_trust(household, felt if spared else -felt, "the town's rule for its woods")

# --- The town's signs --------------------------------------------------------------------------------------------

# What a place lives by gets carved on it: fish on every gable of a lake town, the north's beasts over its hunters' doors.
const SIGN_OF: Dictionary = {"fisher": "fish", "farm": "sheaf", "herder": "ram", "woodcutter": "tree", "collier": "tree", "quarry": "pick", "mine": "pick", "coal_mine": "pick", "stoneworks": "pick", "toolmaker": "hammer", "bloomery": "hammer", "weaver": "shuttle", "potter": "pot"}
const SIGN_OF_LIVELIHOOD: Dictionary = {"water": "fish", "fields": "sheaf", "herds": "ram", "woods": "tree", "stone": "pick", "tools": "hammer", "cloth": "shuttle"}
const SIGN_NAMES: Dictionary = {"fish": "fish", "sheaf": "sheaves", "ram": "rams' heads", "tree": "trees", "pick": "picks", "hammer": "hammers", "shuttle": "shuttles", "pot": "pots", "stag": "stags", "elk": "elk", "bear": "bears", "boar": "boars", "heron": "herons"}

# The beast of the country round the town, the same for good: by how cold it is, and one place from the next.
static func get_beast(city: City) -> String:
	var warmth: float = float((city.site_profile.climate if city.site_profile != null else {}).get("temperature", 0.55))
	var beasts: Array = ["elk", "bear"] if warmth < 0.4 else ["stag", "boar", "bear"] if warmth < 0.65 else ["boar", "heron"]
	return beasts[absi(hash([city.founding_seed, city.tile, "beast"])) % beasts.size()]

static func get_sign_of(city: City, work: String) -> String:
	return get_beast(city) if work == "hunter" else str(SIGN_OF.get(work, ""))

static func choose_signs(city: City, state: Dictionary) -> void:
	var scores: Dictionary = {}
	var at_work: Dictionary = get_works(city)
	for household: Household in city.households:
		var work: String = str(at_work.get(household.id, ""))
		var sign: String = get_sign_of(city, work)
		if sign != "":
			# What is wild is told of more than what is ploughed, and most by those who hold it holy.
			scores[sign] = float(scores.get(sign, 0.0)) + (EconomyBalance.LAND_SIGN_WILD if work in ["fisher", "hunter"] else 1.0) + (0.5 if get_way(city, household) == HOLY else 0.0)
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			if SIGN_OF_LIVELIHOOD.has(livelihood):
				scores[SIGN_OF_LIVELIHOOD[livelihood]] = float(scores.get(SIGN_OF_LIVELIHOOD[livelihood], 0.0)) + float(TownQuarters.count_families(quarter["cohorts"][livelihood]))
	var signs: Array = state["signs"]
	# What the town already goes by isn't changed for a trade that is only a little bigger.
	if not signs.is_empty() and scores.has(signs[0]):
		scores[signs[0]] = float(scores[signs[0]]) * EconomyBalance.LAND_SIGN_KEPT
	var order: Array = scores.keys().filter(func(sign: String) -> bool: return float(scores[sign]) >= EconomyBalance.LAND_SIGN_LEAST)
	order.sort_custom(func(a: String, b: String) -> bool: return float(scores[a]) > float(scores[b]) or float(scores[a]) == float(scores[b]) and a < b)
	if order.is_empty():
		return
	# Nor is what was carved a few years ago cut away, while anyone still lives by it.
	if not signs.is_empty() and scores.has(signs[0]) and city.construction.day - int(state["sign_since"]) < EconomyBalance.LAND_SIGN_YEARS * Calendar.DAYS_PER_YEAR:
		order.erase(signs[0])
		order.push_front(signs[0])
	if not signs.is_empty() and signs[0] != order[0]:
		state["sign_since"] = city.construction.day
		city.settlement.record("sign_%s_%d" % [order[0], city.construction.day], "Where there had been %s over the doors, people began to carve %s" % [SIGN_NAMES[signs[0]], SIGN_NAMES[order[0]]])
	state["signs"] = order.slice(0, 2)

static func get_signs(city: City) -> Array:
	return get_state(city).get("signs", [])

# What a home has over its door: its own work's sign, or the town's once that is old. "" for none.
static func get_door_sign(city: City, household: Household, work: String) -> String:
	if household == null or get_signs(city).is_empty():
		return ""
	var own: String = get_sign_of(city, work)
	if own != "" and (get_signs(city).has(own) or get_way(city, household) in [HOLY, KEEP]):
		return own
	var years: int = (city.construction.day - int(get_state(city)["sign_since"])) / Calendar.DAYS_PER_YEAR
	return str(get_signs(city)[0]) if absi(hash([household.id, "door"])) % 10 < years else ""

# --- What is left ------------------------------------------------------------------------------------------------

static func close_year(city: City, state: Dictionary) -> void:
	var year: int = city.construction.day / Calendar.DAYS_PER_YEAR
	var years: Array = state["years"]
	if not years.is_empty() and int(years.back()["year"]) >= year:
		return
	var entry: Dictionary = {"year": year, "ways": count_ways(city)}
	entry.merge(state["left"])
	years.append(entry)
	# Every year of the last generation, then one in ten.
	if years.size() > EconomyBalance.LAND_YEARS_KEPT:
		state["years"] = years.filter(func(old: Dictionary) -> bool: return year - int(old["year"]) < EconomyBalance.LAND_GENERATION or int(old["year"]) % 10 == 0)

static func describe_left(left: Dictionary, began: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in [WOODS, FISH, GAME]:
		if float(began.get(kind, 0.0)) > 0.0:
			parts.append("%d%% of the %s" % [roundi(100.0 * float(left.get(kind, 1.0))), "timber by the heart" if kind == WOODS else kind])
	return ", ".join(parts)

static func describe_ways(counts: Dictionary) -> String:
	var parts: Array[String] = []
	for way: String in WAYS:
		if int(counts.get(way, 0)) > 0:
			parts.append("%d %s" % [int(counts[way]), ONE[way] if int(counts[way]) == 1 else NAMES[way]])
	return "; ".join(parts)

static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_state(city).is_empty() or not get_state(city).has("left"):
		return []
	var state: Dictionary = get_state(city)
	var counts: Dictionary = count_ways(city)
	var lines: Array = []
	var held: String = describe_ways(counts)
	lines.append("Of %d families, %s." % [city.households.size(), held + ("" if int(counts[""]) == 0 else "; %d have no strong view" % int(counts[""]))] if held != "" else "No family here has a strong view of the land yet.")
	if not get_signs(city).is_empty():
		lines.append("Over its doors the town carves %s." % " and ".join(get_signs(city).map(func(sign: String) -> String: return str(SIGN_NAMES[sign]))))
	lines.append("Still here, of what there was %s: %s." % ["at the founding" if int(state["began"]["day"]) <= Calendar.DAYS_PER_YEAR else "in year %d" % (int(state["began"]["day"]) / Calendar.DAYS_PER_YEAR + 1), describe_left(state["left"], state["began"])])
	for place: Dictionary in get_places(city):
		var what: String = "A wood" if place["kind"] == GROVE else "A stretch of shore"
		var since: int = int(place["day"]) / Calendar.DAYS_PER_YEAR + 1
		lines.append("%s has been left alone since year %d, for %s." % [what, since, place["name"]] if int(place["lost"]) < 0 else "%s was left alone from year %d to year %d." % [what, since, int(place["lost"]) / Calendar.DAYS_PER_YEAR + 1])
	var after: Dictionary = count_ways(city, func(household: Household) -> bool: return household.generation > 0)
	var children: String = describe_ways(after)
	if children != "":
		lines.append("Among homes founded by the children of this town: %s." % children)
	var muted: Array = WAYS.filter(func(way: String) -> bool: return int(counts.get(way, 0)) > 0).map(func(way: String) -> String: return "Those who %s: %s" % [NAMES[way], str(MEANS[way]).left(1).to_lower() + str(MEANS[way]).substr(1)])
	return [{"kind": "card", "title": "How families see the land", "lines": lines, "muted": muted, "columns": 1}]

static func describe_home(city: City, household: Household) -> String:
	var way: String = get_way(city, household)
	return "" if way == "" else "The land: it %s" % ONE[way]

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var state: Dictionary = get_state(city)
	if state.is_empty() or not is_on(city):
		return cards
	var news: Dictionary = state.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "What was left alone", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	if not is_loud(city):
		return cards
	var ask: Dictionary = state["ask"]
	var name: String = city.get_household_label(int(ask["family"]))
	var with: Array[Household] = get_holders(city, [HOLY, KEEP])
	var against: Array[Household] = get_against(city, ask["place"])
	var is_grove: bool = ask["place"] == GROVE
	var yes: Dictionary = {"action": "land_ways", "yes": true}
	var no: Dictionary = {"action": "land_ways", "yes": false}
	var sides: String = "%d %s with leaving it alone. %s" % [with.size(), "family holds" if with.size() == 1 else "families hold", "No one works there who would mind." if against.is_empty() else "Against: %s." % ", ".join(against.slice(0, 3).map(func(household: Household) -> String: return city.get_household_label(household.id)))]
	if ask["kind"] == ASK_KEEP:
		var why: String = ("\"Our dead know that %s. Let no one %s there.\"" if ask["why"] == HOLY else "\"There will be children here who never met us. Leave them that %s, and let no one %s there.\"") % (["wood", "cut"] if is_grove else ["water", "cast a net"])
		var tiles: Array[Vector2i] = gather(city, ask["at"], ask["place"])
		var cost: String = "No fisher works it, so all of them bring in %d%% less. Fish breed there, and the rest of the water fills faster." % roundi(100.0 * (1.0 - EconomyBalance.LAND_SHORE_ROW))
		if is_grove:
			var timber: int = 0
			for tile: Vector2i in tiles:
				timber += TownWoodland.get_timber(city.woodland.tile_data(tile))
			cost = "The town could not use the %d wood standing in it, nor open that ground for homes or fields." % timber
		cards.append({"title": "%s asks for a place to be left alone" % name, "at": ask["at"], "lines": [why, cost, sides, "If you refuse, those families trust you less and hold to it all the harder."], "buttons": [{"text": "Leave the wood alone" if is_grove else "Leave the shore alone", "action": yes}, {"text": "The town needs it", "action": no}], "alert": true})
	else:
		cards.append({"title": "%s wants the %s opened" % [name, "kept wood" if is_grove else "kept shore"], "at": ask["at"], "lines": ["\"%s, and we walk past it every morning.\"" % ("The near woods are going" if is_grove else "The nets come up light"), "It has been left alone since year %d. Opened, it can't be made what it was." % (int(get_standing(city).filter(func(place: Dictionary) -> bool: return place["at"] == ask["at"])[0]["day"]) / Calendar.DAYS_PER_YEAR + 1), sides], "buttons": [{"text": "Open it", "action": yes}, {"text": "It stands", "action": no}], "alert": true})
	return cards
