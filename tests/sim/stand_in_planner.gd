extends RefCounted

# Who plans the first town of a campaign (tests/sim/campaign.gd, --planner=...), for measuring docs/BUILD_THE_TOWN.md:
#   families   the families do
#   deals      the families do, and the player strikes a bargain for what they ask for (docs/BARGAINS.md), keeps their word, and
#              lends a hand to who builds
#   close      the player does, sensibly: homes staked in rows near the stores as families need them, and whoever asks about
#              its work gets the spot it asked for
#   each       the player does, and agrees to whatever is asked
#   silent     the player does, and never answers anything about ground
# Everything goes through the calls the strip under the map makes.

const HOWS: Array[String] = ["families", "deals", "close", "each", "silent"]
const NEAREST: float = 3.0
const FARTHEST: float = 14.0
# A stake the asker still won't take after this many days is given up for the spot it asked for.
const INSISTS_DAYS: int = 3

static func begin(city: City, how: String) -> void:
	WhoPlans.found(city, WhoPlans.FAMILIES if how in ["families", "deals"] else WhoPlans.PLAYER)

static func plan(city: City, how: String, note: Callable) -> void:
	if how == "deals":
		deal(city, note)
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
	return {"way": snappedf(WhoPlans.get_way(city), 0.01), "sites": founding.get("sites", {}), "asked": founding.get("asked", 0), "struck": Bargains.get_struck(city).map(func(one: Dictionary) -> String: return "%s:%s" % [one["good"], one["says"]]), "deals": city.get_meta("deals_struck", []), "broken": int(city.bargains.has("broken")), "settled": founding.get("settled", []), "poor": (founding.get("grounds", []) as Array).size(),
		"open": GroundQuarrels.get_open(city).get("kind", ""), "view": view, "beliefs": beliefs, "homes": city.buildings.filter(func(b: Building) -> bool: return b.is_house()).size(),
		"unhoused": city.households.filter(func(h: Household) -> bool: return h.housing_status != Household.RESIDENCE_HOUSED).size(), "food": int(city.resources["food"]), "people": city.get_total_population()}
