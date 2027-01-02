extends RefCounted

# Who plans the first town of a campaign (tests/sim/campaign.gd, --planner=...), for measuring docs/BUILD_THE_TOWN.md:
#   families   the families do
#   deals      the families do, and the player strikes a bargain for what they ask for (docs/BARGAINS.md), keeps their word, and
#              lends a hand to who builds
#   close      the player does, sensibly: homes staked in rows near the stores as families need them, and whoever asks about
#              its work gets the spot it asked for
#   each       the player does, and agrees to whatever is asked
#   silent     the player does, and never answers anything about ground
#   build, build_month, build_season   the player builds it (FounderBuilds): looks at the town each week, each month or once a
#              season, answers who asks for a place, and places what the town is short of: food, wood, tools, then a house for
#              newcomers, as the store allows
#   build_answers   builds only what families ask for
#   build_silent    builds nothing and answers nothing
#   build_bold      as build, and keeps houses and fields standing ready for settlers while the town can feed them
#   build_bold_month   the same, once a month
#   build_free, build_heavy, build_buy   as build_bold, on those terms instead of the usual part
#   build_friends, build_foes   as build, and each family without a house is built one by name (FamilyFavours), beside those it
#              would get on with, or beside those it would not, on ground it will still take (docs/FAMILIES_IN_PLAY.md)
# Everything goes through the calls the strip under the map makes.

const HOWS: Array[String] = ["families", "deals", "close", "each", "silent", "build", "build_month", "build_season", "build_answers", "build_silent", "build_bold", "build_bold_month", "build_friends", "build_foes", "build_sends", "build_free", "build_heavy", "build_buy"]
const EVERY: Dictionary = {"build_month": 30, "build_bold_month": 30, "build_season": 90}
const BESIDE: Dictionary = {"build_friends": 1, "build_foes": -1}
# What the builder leaves in the store when it isn't answering a pressing want, and the houses it keeps empty for newcomers.
const WOOD_KEPT: int = 10
# What a bold builder keeps standing ready for settlers, and the days of food it wants in hand first.
const READY: int = 3
const FED_DAYS: float = 20.0
const BOLD: Array[String] = ["build_bold", "build_bold_month", "build_free", "build_heavy", "build_buy"]
const NEAREST: float = 3.0
const SPOTS_TRIED: int = 20
const FARTHEST: float = 14.0
# A stake the asker still won't take after this many days is given up for the spot it asked for.
const INSISTS_DAYS: int = 3

static func begin(city: City, how: String) -> void:
	WhoPlans.found(city, WhoPlans.FAMILIES if how in ["families", "deals"] else WhoPlans.BUILDER if how.begins_with("build") else WhoPlans.PLAYER)
	for terms: String in FounderBuilds.TERMS:
		if how == "build_" + terms:
			FounderBuilds.set_terms(city, terms)

static func plan(city: City, how: String, note: Callable) -> void:
	if how == "deals":
		deal(city, note)
	if how.begins_with("build"):
		if how != "build_silent" and FounderBuilds.is_on(city) and (city.construction.day - 1) % int(EVERY.get(how, 7)) == 0:
			build(city, how, note)
		return
	if not WhoPlans.is_planned(city) or how == "silent" or city.households.is_empty():
		return
	if how == "close":
		var needing: int = city.households.filter(func(h: Household) -> bool: return h.housing_status != Household.RESIDENCE_HOUSED and city.construction.get_home_project_for(h.id) == null).size()
		while city.construction.get_open_plots().size() < needing:
			var tile: Vector2i = find_close(city)
			if tile.x < 0 or not FoundingStakes.put(city, FoundingStakes.HOME, tile):
				break
			note.call("stake_home")
	for asked: Dictionary in FoundingStakes.get_list(city, "asks").duplicate():
		if how == "close" and asked["home"] and city.construction.day - int(asked["day"]) < INSISTS_DAYS:
			continue
		FoundingStakes.agree(city, int(asked["household"]), asked["home"])
		note.call("agree_home" if asked["home"] else "agree_work")
	for record: Dictionary in TownCommissions.get_open(city):
		FoundingStakes.agree_work(city, int(record["id"]))

# One look at the town, and what a sensible builder does about it.
static func build(city: City, how: String, note: Callable) -> void:
	var tell: Callable = func(what: String) -> void:
		note.call(what)
		city.set_meta("builder_acts", int(city.get_meta("builder_acts", 0)) + 1)
	for asked: Dictionary in FoundingStakes.get_list(city, "asks").duplicate():
		if not FoundingStakes.get_list(city, "asks").has(asked):
			continue
		if asked["home"] and BESIDE.has(how) and house_beside(city, city.get_household_by_id(int(asked["household"])), BESIDE[how]):
			tell.call("build_house_for")
		elif asked["home"]:
			FoundingStakes.agree(city, int(asked["household"]), true)
			tell.call("build_agree_home")
		elif FounderBuilds.build_for(city, asked):
			tell.call("build_for")
	for record: Dictionary in TownCommissions.get_open(city):
		if record.has("asked"):
			FoundingStakes.agree_work(city, int(record["id"]))
			tell.call("build_agree_common")
	# Pays for hands while sites stand still for want of them and the store can spare the food.
	var paid: bool = bool(city.founding.get("paid", false))
	var spares: bool = city.get_food_days_stored() >= (EconomyBalance.BUILDER_PAY_KEEPS if paid else FED_DAYS)
	if paid != (spares and (paid or not FounderBuilds.get_still(city).is_empty())):
		FoundingStakes.act(city, {"do": "pay"})
		tell.call("build_pay")
	if how == "build_answers":
		return
	if BESIDE.has(how):
		for household: Household in city.households:
			if house_beside(city, household, BESIDE[how]):
				tell.call("build_house_for")
	# One place at a time for no one in particular: more would stand empty.
	if FounderBuilds.get_open(city).filter(func(open: Dictionary) -> bool: return not BuildingTiers.is_tier0(open["type"])).is_empty():
		var want: String = find_want(city)
		if want != "" and place(city, want):
			tell.call("build_" + want)
	if FounderBuilds.count_empty_houses(city) == 0 and FamilyInitiative.get_food_ratio(city) >= 0.9 and city.construction.can_supply(EconomyBalance.get_build_cost("house"), {"wood": WOOD_KEPT}) and place(city, FounderBuilds.HOME):
		tell.call("build_house")
	if BOLD.has(how):
		build_ahead(city, tell)
	if (how == "build_sends" or BESIDE.has(how)) and send_for_one(city, int(BESIDE.get(how, 1))):
		tell.call("build_send_for")

# Sends for the one of those offered who would get on best (`side` 1) or worst (-1) with its neighbours, then with the town, when
# the store can spare twice the price.
static func send_for_one(city: City, side: int) -> bool:
	var offers: Array = SentFor.get_offers(city)
	if offers.is_empty() or TownLedger.get_community(city, "food") < 2 * SentFor.get_price(city):
		return false
	var best: int = 0
	var most: int = -100000
	for place: int in range(offers.size()):
		var fits: Dictionary = SentFor.get_fits(city, offers[place])
		var family: Household = SentFor.make(offers[place], -1)
		var house: int = SentFor.choose_house(city, family)
		var sum: int = side * (fits["good"].size() - fits["bad"].size() + (0 if house < 0 else 100 * NextDoor.sum_sides(city, family, TownLogistics.center_tile(city.buildings[house].tile, city.buildings[house].size))))
		if sum > most:
			most = sum
			best = place
	return SentFor.send(city, best)

# A house and a field for settlers who are not here yet, up to READY of each, from what the store can spare.
static func build_ahead(city: City, tell: Callable) -> void:
	if HouseholdMigration.count_short_families(city) > 0 or HouseholdMigration.get_food_held(city) < FED_DAYS * city.get_food_consumption_for_population(city.get_total_population()):
		return
	var open: int = FounderBuilds.get_open(city).filter(func(one: Dictionary) -> bool: return not BuildingTiers.is_tier0(one["type"])).size()
	if FounderBuilds.count_empty_houses(city) < READY and city.construction.can_supply(EconomyBalance.get_build_cost("house"), {"wood": WOOD_KEPT}) and place(city, FounderBuilds.HOME):
		tell.call("build_house")
	if open < FounderBuilds.count_empty_houses(city) and city.construction.can_supply(EconomyBalance.get_build_cost("farm"), {"wood": WOOD_KEPT}) and place(city, "farm"):
		tell.call("build_farm_ahead")

# A house for this family where most of its neighbours would be to its liking (`side` 1), or fewest (-1), close in by choice.
static func house_beside(city: City, household: Household, side: int) -> bool:
	if household == null or not FamilyFavours.can_house(city, household) or not city.construction.can_supply(EconomyBalance.get_build_cost("house"), {"wood": WOOD_KEPT}):
		return false
	var sides: Array = NextDoor.get_sides(city, household)
	var middle: Vector2i = TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)
	var spots: Array = []
	for y in range(middle.y - int(FARTHEST), middle.y + int(FARTHEST) + 1):
		for x in range(middle.x - int(FARTHEST), middle.x + int(FARTHEST) + 1):
			var tile: Vector2i = Vector2i(x, y)
			var far: float = Vector2(tile).distance_to(Vector2(middle))
			if posmod(y, 3) == 0 or far < NEAREST or far > FARTHEST or FoundingStakes.check(city, FoundingStakes.HOME, tile)["is_valid"] != true:
				continue
			var beside: int = 0
			for one: Array in sides:
				var off: Vector2i = ((one[0] as Vector2i) - tile).abs()
				beside += int(one[1]) if maxi(off.x, off.y) <= EconomyBalance.NEXT_DOOR_TILES else 0
			spots.append([side * beside - 0.1 * far, tile])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and a[1] < b[1]))
	var favourite: Dictionary = HomeSites.choose(city, household, FounderBuilds.HOME)
	for spot: Array in spots.slice(0, SPOTS_TRIED):
		if FoundingStakes.suits(household, FamilyFavours.judge_ground(city, household, spot[1], favourite)):
			return FamilyFavours.put_house(city, household, spot[1]) != null
	return false

# The proper place the town misses most, "" for none: it has none of the kind, or grows less than it eats.
static func find_want(city: City) -> String:
	for kind: String in ["woodcutter", "toolmaker"]:
		if not city.buildings.any(func(b: Building) -> bool: return b.type == kind) and city.construction.count_planned(kind) == 0 and city.construction.can_supply(EconomyBalance.get_build_cost(kind)):
			return kind
	if FamilyInitiative.get_food_ratio(city) < 1.2 and city.construction.can_supply(EconomyBalance.get_build_cost("farm")):
		return "farm"
	return ""

# On the ground a family living by the stores would choose.
static func place(city: City, kind: String) -> bool:
	if kind == FounderBuilds.HOME:
		var tile: Vector2i = find_close(city)
		return tile.x >= 0 and FoundingStakes.put(city, kind, tile)
	var site: Vector2i = FamilyInitiative.search_site(city, BuildingTiers.get_hand_work_type(kind), city.logistics.stockpile_tile, 0.0)
	return site.x >= 0 and FoundingStakes.put(city, kind, site)

# What was asked for in the last week and no one has bargained over yet.
static func deal(city: City, note: Callable) -> void:
	for bargain: Dictionary in Bargains.get_struck(city).duplicate():
		if int(bargain["due"]) >= 0 and Bargains.keep_word(city, int(bargain["household"])):
			note.call("bargain_paid")
	for good: String in city.influence.appeals:
		var appeal: Dictionary = city.influence.appeals[good]
		if not FocusedAppeal.is_by_player(appeal) or city.construction.day - int(appeal["day"]) != 1:
			continue
		Bargains.ask(city, good)
		for offer: Dictionary in Bargains.get_table(city).get("offers", []):
			note.call("offer_" + str(offer["says"]))
		for offer: Dictionary in Bargains.get_table(city).get("offers", []).duplicate():
			var household: Household = city.get_household_by_id(int(offer["household"]))
			var left: Building = FamilyInitiative.get_holding(city, household) if household != null else null
			var was: String = left.type if left != null else ""
			var food: Array = [snappedf(FamilyInitiative.get_food_ratio(city), 0.01), int(TownRule.get_food_days(city))]
			if Bargains.can_strike(city, offer) and Bargains.strike(city, int(offer["household"])):
				city.set_meta("deals_struck", city.get_meta("deals_struck", []) + [{"day": city.construction.day, "good": good, "says": offer["says"], "left": was, "food": food}])
				note.call("struck_%s_%s" % [good, offer["says"]])
				break
	var mark: Dictionary = GroundMarks.get_spoken(city)
	if not mark.is_empty() and GroundMarks.can_help(city, mark) and TownRule.get_food_days(city) > 20.0:
		GroundMarks.help(city, mark)
		note.call("mark_help")

# The free ground nearest the stores, in rows with a street between every two.
static func find_close(city: City) -> Vector2i:
	var middle: Vector2i = TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)
	var best: Vector2i = Vector2i(-1, -1)
	var least: float = FARTHEST
	for y in range(middle.y - int(FARTHEST), middle.y + int(FARTHEST) + 1):
		if posmod(y, 3) == 0:
			continue
		for x in range(middle.x - int(FARTHEST), middle.x + int(FARTHEST) + 1):
			var tile: Vector2i = Vector2i(x, y)
			var far: float = Vector2(tile).distance_to(Vector2(middle))
			if far >= NEAREST and far < least and FoundingStakes.check(city, FoundingStakes.HOME, tile)["is_valid"] == true:
				least = far
				best = tile
	return best

static func report(city: City) -> Dictionary:
	var founding: Dictionary = city.founding
	var view: Dictionary = {"planned": 0, "own": 0, "families": city.households.size()}
	var beliefs: Dictionary = {}
	for household: Household in city.households:
		var side: int = WhoPlans.get_view(household)
		if side != 0:
			view["planned" if side > 0 else "own"] += 1
		for value: String in household.value_strengths:
			if int(household.value_strengths[value]) > 0:
				beliefs[value] = int(beliefs.get(value, 0)) + 1
	var works: Array = city.buildings.filter(func(b: Building) -> bool: return b.is_production_building() and FamilyInitiative.get_activity(b.type) != "")
	var built: Dictionary = {"builder_acts": int(city.get_meta("builder_acts", 0)), "places": FounderBuilds.count(city), "paid_out": int(city.founding.get("paid_out", 0)),
		"proper": works.filter(func(b: Building) -> bool: return not b.is_tier0() and b.assigned_workers > 0).size(), "by_hand": works.filter(func(b: Building) -> bool: return b.is_tier0() and b.assigned_workers > 0).size(),
		"vacant": works.filter(func(b: Building) -> bool: return b.assigned_workers <= 0).size(), "idle": FounderBuilds.get_idle(city).size(), "wood": TownLedger.get_community(city, "wood"), "tools": int(city.resources["tools"]),
		"store_food": TownLedger.get_community(city, "food"), "trust": snappedf(city.households.reduce(func(sum: float, h: Household) -> float: return sum + float(h.trust), 0.0) / maxi(1, city.households.size()), 0.01)}
	# Who is close to whom, and at odds with whom; what they gave each other.
	for feeling: Array in [["close", 1], ["odds", -1]]:
		built[feeling[0]] = city.households.reduce(func(sum: int, h: Household) -> int: return sum + h.ties.filter(func(tie: Dictionary) -> bool: return int(tie["disposition"]) * int(feeling[1]) > 0).size(), 0)
	for side: Array in [["beside_good", NextDoor.GOOD], ["beside_bad", NextDoor.BAD]]:
		built[side[0]] = city.households.reduce(func(sum: int, h: Household) -> int: return sum + (NextDoor.get_beside(city, h, city.logistics.get_home_tile(h)).filter(func(other: Household) -> bool: return int(NextDoor.judge(city, h, other)["side"]) == int(side[1])).size() if h.housing_status == Household.RESIDENCE_HOUSED else 0), 0)
	built["helped"] = city.households.reduce(func(sum: int, h: Household) -> int: return sum + h.help_given, 0)
	return built.merged({"way": snappedf(WhoPlans.get_way(city), 0.01), "sites": founding.get("sites", {}), "asked": founding.get("asked", 0), "struck": Bargains.get_struck(city).map(func(one: Dictionary) -> String: return "%s:%s" % [one["good"], one["says"]]), "deals": city.get_meta("deals_struck", []), "broken": int(city.bargains.has("broken")), "settled": founding.get("settled", []), "poor": (founding.get("grounds", []) as Array).size(),
		"open": GroundQuarrels.get_open(city).get("kind", ""), "view": view, "beliefs": beliefs, "homes": city.buildings.filter(func(b: Building) -> bool: return b.is_house()).size(),
		"unhoused": city.households.filter(func(h: Household) -> bool: return h.housing_status != Household.RESIDENCE_HOUSED).size(), "food": int(city.resources["food"]), "people": city.get_total_population()})
