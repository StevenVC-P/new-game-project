class_name Realm
extends RefCounted

# The player's towns as one realm (docs/REALM.md, R3): what the realm asks of a town, what it does for it, and whether
# the town still thinks it worth belonging.
#
# - The first town is the seat. Every town founded from it has a bond to the realm, 0 to 100, that moves each month for
#   reasons the player can read: dues taken, carts sent when it was in need, hunger, how its people feel about whoever
#   keeps it and about the player, and its own size.
# - The player sets each town's dues: none, light or heavy, as a part of what its people eat in a month, paid in goods
#   the seat lacks, then coin. A keeper who isn't loyal pays only what the town can spare. A loyal one pays in full,
#   and its people go short.
# - It warns before it breaks. An uneasy town says so; one that has had enough stops paying; if nothing changes for
#   some months more it goes its own way, and is the player's no longer.
#
# Kept in City.realm, empty in a town founded from nowhere: "bond", "dues", "from", "terms" (the last month's), "given"
# (food's worth got from the realm this month), "paid" (dues since the last letter), "refusing" (the months it has), "news", "months" (as the player's town), and what
# was granted it (KeeperClaims).
# What holds all of them together: RealmTies. The seat keeps only "news" and "ties", and every town "towns", how many the realm has (TownQuarters.get_core_most), "in_person" and "can_hold" (stretch), and "people", all of them (OwnNation.count_people).

const NONE: String = "none"
const LIGHT: String = "light"
const HEAVY: String = "heavy"
const DUES: Array[String] = [NONE, LIGHT, HEAVY]
const DUES_NAMES: Dictionary = {NONE: "No dues", LIGHT: "Light dues", HEAVY: "Heavy dues"}
const WHY_DUES: String = "it pays you dues"
const WHY_HUNGER: String = "families went hungry under you"
const WHY_KEEPER: String = "they dislike the family keeping it"
const SELF_RULERS: Array[String] = ["self_governing", "free_spirited", "proud"]

static func is_on(city: City) -> bool:
	return DaughterTown.is_on(city)

static func is_held(city: City) -> bool:
	return city.realm.has("bond")

static func join(town: City, parent: City) -> void:
	town.realm = {"bond": EconomyBalance.REALM_BOND_START, "dues": NONE, "from": parent.name, "terms": [], "given": 0.0, "paid": 0.0, "refusing": 0, "months": 0, "news": ""}

static func get_bond(city: City) -> float:
	return float(city.realm.get("bond", 100.0))

static func is_refusing(city: City) -> bool:
	return int(city.realm.get("refusing", 0)) > 0

static func describe_bond(city: City) -> String:
	if is_refusing(city):
		return "refuses you"
	var bond: float = get_bond(city)
	if bond < EconomyBalance.REALM_UNEASY:
		return "uneasy"
	return "content to be yours" if bond < EconomyBalance.REALM_DEVOTED else "proud to be yours"

# --- The month -------------------------------------------------------------------------------------------------------

# places: the player's towns, the seat first ([{"city", "position"}], main.get_town_places). After SisterTowns, whose
# carts count as the realm's help. Returns the towns that went their own way.
static func advance_month(places: Array[Dictionary]) -> Array[City]:
	var gone: Array[City] = []
	DayRunner.run_all(get_month_parts(places, gone))
	return gone

# A town at a time, so that a great realm's month never holds up a frame (DayRunner). Those that go their own way are added
# to `gone`.
static func get_month_parts(places: Array[Dictionary], gone: Array[City]) -> Array:
	var people: int = places.reduce(func(sum: int, place: Dictionary) -> int: return sum + TownQuarters.get_town_people(place["city"]), 0)
	for place: Dictionary in places:
		if places.size() > 1 or (place["city"] as City).realm.has("towns"):
			(place["city"] as City).realm["towns"] = places.size()
			(place["city"] as City).realm["people"] = people
	if places.size() < 2:
		for place: Dictionary in places:
			(place["city"] as City).realm.erase("in_person")
			(place["city"] as City).realm.erase("can_hold")
		return []
	var seat: Dictionary = places[0]
	(seat["city"] as City).realm["news"] = ""
	RealmTies.prepare(places)
	Governors.prepare(places)
	stretch(places)
	var governors: Dictionary = {}
	for place: Dictionary in Governors.get_governors(places):
		governors[SisterTowns.get_key(place["city"])] = place["city"]
	var parts: Array = []
	for place: Dictionary in places.slice(1):
		parts.append(live_month.bind(place, seat, governors, gone))
	parts.append(func() -> void:
		RealmTies.judge(places)
		gone.append_array(Governors.judge(places)))
	return parts

# How many towns the player looks to in person, and how far that is past what one leader can. Governors are the way
# round it, so a realm that goes on growing needs them.
static func stretch(places: Array[Dictionary]) -> void:
	var held: Array = places.slice(1).map(func(place: Dictionary) -> City: return place["city"]).filter(is_held)
	var in_person: int = held.filter(func(town: City) -> bool: return not Governors.is_under(town)).size()
	var most: int = EconomyBalance.REALM_IN_PERSON + int(EconomyBalance.TIES_REACH[RealmTies.get_way(places[0]["city"])])
	for place: Dictionary in places:
		(place["city"] as City).realm["in_person"] = in_person
		(place["city"] as City).realm["can_hold"] = most

static func get_stretched(city: City) -> int:
	return maxi(0, int(city.realm.get("in_person", 0)) - int(city.realm.get("can_hold", EconomyBalance.REALM_IN_PERSON)))

static func describe_reach(city: City) -> String:
	var over: int = get_stretched(city)
	var said: String = "You look to %d of your towns yourself. One leader can look to %d" % [int(city.realm.get("in_person", 0)), int(city.realm.get("can_hold", EconomyBalance.REALM_IN_PERSON))]
	return said + (": past that all of them drift from you, a little more for each. A keeper made governor looks to those around it." if over > 0 else "; those under a governor don't count.")

static func live_month(place: Dictionary, seat: Dictionary, governors: Dictionary, gone: Array[City]) -> void:
	var town: City = place["city"]
	if not is_held(town) or town.households.is_empty():
		return
	town.realm["months"] = int(town.realm["months"]) + 1
	var paid: float = 0.0 if is_refusing(town) else pay(town, seat["city"], SisterTowns.get_days(place, seat), town if Governors.is_governor(town) else governors.get(str((town.realm.get(Governors.UNDER, {}) as Dictionary).get("key", ""))))
	town.realm["paid"] = float(town.realm.get("paid", 0.0)) + paid
	var bread: float = 0.0 if is_refusing(town) else CityBread.send(town, seat["city"], SisterTowns.get_days(place, seat))
	var terms: Array = weigh(town, paid)
	if bread > 0.0:
		FamilyInitiative.add(terms, -EconomyBalance.REALM_DUES_FELT * EconomyBalance.BREAD_FROM_TOWNS * bread, "its food goes to feed %s" % (seat["city"] as City).name)
	town.realm["terms"] = terms
	town.realm["given"] = 0.0
	town.realm["bond"] = clampf(get_bond(town) + FamilyInitiative.sum(terms), 0.0, 100.0)
	if judge(town, seat["city"]):
		gone.append(town)
	elif KeeperClaims.get_claimant(town) != null and str((seat["city"] as City).realm["news"]) == "":
		(seat["city"] as City).realm["news"] = "Families of %s want %s to keep their town. Go there to answer." % [town.name, FamilyNames.get_full(town, KeeperClaims.get_claimant(town))]

# What came from the realm's other towns, by cart (SisterTowns.advance_day).
static func on_cart(city: City, goods: Dictionary) -> void:
	if is_held(city):
		for good: String in goods:
			city.realm["given"] = float(city.realm["given"]) + float(goods[good]) * TownMarket.get_base_price(good)

# A month's food for the town, in food's worth.
static func get_month_food(city: City) -> float:
	return float(city.get_food_consumption_for_population(city.get_total_population()) * Calendar.DAYS_PER_MONTH)

static func get_due(city: City) -> float:
	return get_month_food(city) * float(EconomyBalance.REALM_DUES[city.realm.get("dues", NONE)]) * RealmTies.get_dues_part(city)

# The dues, as a cart to the seat: what the seat lacks first, then coin, then food. Returns their worth. governor: the town
# of the family set over this one, which keeps its part (Governors). What the realm's clerks eat (RealmTies) never leaves.
static func pay(city: City, seat: City, days: int, governor: City = null) -> float:
	var due: float = get_due(city)
	if due < 1.0:
		return 0.0
	var keeper: Household = TownSteward.get_keeper(city)
	var in_full: bool = keeper == null or RealmTies.get_tie(city) == RealmTies.OFFICES or float(TownSteward.get_loyalty(city, keeper)["score"]) >= 0.0
	var order: Array[String] = SisterTowns.list_lacks(seat)
	if SisterTowns.can_sell(city, seat):
		order.append(NationCoin.COIN)
	for good: String in SisterTowns.STAPLES:
		if not order.has(good):
			order.append(good)
	var goods: Dictionary = {}
	due *= RealmTies.get_arriving(city)
	var left: float = due
	# From what it can spare; then, from a keeper who pays in full, from what it can't.
	for spared: bool in [true, false]:
		if not spared and not in_full:
			break
		for good: String in order:
			var each: float = NationCoin.get_metal_worth(city) if good == NationCoin.COIN else TownMarket.get_base_price(good)
			var held: int = TownLedger.get_community(city, good)
			var most: int = held if good == NationCoin.COIN or not spared else SisterTowns.get_spare(city, good)
			var amount: int = mini(mini(most, held), floori(left / maxf(each, 0.01)))
			if amount <= 0 or (good != NationCoin.COIN and not SisterTowns.may_leave(city, good)):
				continue
			city.remove_resource(good, amount, "dues")
			goods[good] = int(goods.get(good, 0)) + amount
			left -= float(amount) * each
	if goods.is_empty():
		return 0.0
	if governor != null:
		Governors.take_cut(governor, goods)
	if not seat.trade.sisters.has("carts"):
		seat.trade.sisters["carts"] = []
	seat.trade.sisters["carts"].append({"from": city.name, "goods": goods, "arrives": seat.construction.day + days})
	return (due - left) / RealmTies.get_arriving(city)

# What the month did to the bond, by reason.
static func weigh(city: City, paid: float) -> Array:
	var terms: Array = []
	var month: float = maxf(1.0, get_month_food(city))
	if paid > 0.0:
		FamilyInitiative.add(terms, -EconomyBalance.REALM_DUES_FELT * paid / month, WHY_DUES)
	var given: float = float(city.realm["given"]) / month
	if given > 0.0:
		FamilyInitiative.add(terms, minf(EconomyBalance.REALM_HELP_MOST, EconomyBalance.REALM_HELP_FELT * given), "your other towns sent it carts")
	var families: float = float(city.households.size())
	var hungry: int = city.households.filter(func(h: Household) -> bool: return HouseholdMigration.get_short_days(city, h) > 0).size()
	if hungry > 0:
		FamilyInitiative.add(terms, -EconomyBalance.REALM_HUNGER_FELT * hungry / families, WHY_HUNGER)
	var trust: float = float(city.households.reduce(func(sum: int, h: Household) -> int: return sum + h.trust, 0)) / families
	if absf(trust) >= 0.1:
		FamilyInitiative.add(terms, EconomyBalance.REALM_TRUST_FELT * trust, "its people trust you" if trust > 0.0 else "its people don't trust you")
	var keeper: Household = TownSteward.get_keeper(city)
	if keeper != null:
		var opinion: Dictionary = TownSteward.count_opinion(city, keeper)
		var liking: float = float(int(opinion["for"]) - int(opinion["against"])) / families
		if absf(liking) >= 0.1:
			FamilyInitiative.add(terms, EconomyBalance.REALM_KEEPER_FELT * liking, "they are fond of the family keeping it" if liking > 0.0 else WHY_KEEPER)
		var own_rule: int = SELF_RULERS.reduce(func(sum: int, value: String) -> int: return sum + HouseholdCharacter.get_strength(keeper, value), 0)
		if own_rule > 0:
			FamilyInitiative.add(terms, -EconomyBalance.REALM_OWN_RULE_FELT * own_rule, "the family keeping it would answer to no one")
	if TownQuarters.get_town_people(city) >= EconomyBalance.REALM_STANDS_ALONE:
		FamilyInitiative.add(terms, -EconomyBalance.REALM_SIZE_FELT, "it has grown big enough to do without you")
	if get_stretched(city) > 0 and not Governors.is_under(city):
		FamilyInitiative.add(terms, -minf(EconomyBalance.REALM_STRETCHED_MOST, EconomyBalance.REALM_STRETCHED_FELT * get_stretched(city)), "you have more towns than you can look to yourself")
	KeeperClaims.add_bond(city, terms)
	RealmTies.add_bond(city, terms)
	# What was felt fades, either way.
	var fading: float = (EconomyBalance.REALM_BOND_START - get_bond(city)) * EconomyBalance.REALM_FADES
	if absf(fading) >= 0.05:
		FamilyInitiative.add(terms, fading, "old grudges fade" if fading > 0.0 else "old kindness fades")
	return terms

# Where the bond leaves it. True when the town goes its own way.
static func judge(city: City, seat: City) -> bool:
	var bond: float = get_bond(city)
	var why: Array[String] = FamilyInitiative.get_reasons(city.realm["terms"], false, 2)
	var because: String = "" if why.is_empty() else ": " + " and ".join(why)
	if is_refusing(city):
		if bond >= EconomyBalance.REALM_UNEASY:
			city.realm["refusing"] = 0
			city.realm["news"] = "It answers to you again."
			return false
		city.realm["refusing"] = int(city.realm["refusing"]) + 1
		if int(city.realm["refusing"]) > EconomyBalance.REALM_PATIENCE:
			go(city, seat, because)
			return true
		return false
	if bond < EconomyBalance.REALM_BREAKS:
		city.realm["refusing"] = 1
		city.realm["news"] = "It has had enough and will pay you nothing%s. If nothing changes in %d months it will go its own way." % [because, EconomyBalance.REALM_PATIENCE]
		seat.realm["news"] = "%s refuses you%s." % [city.name, because]
		city.settlement.record("realm_refused_%d" % city.construction.day, "The town would send no more to %s" % seat.name)
	elif bond < EconomyBalance.REALM_UNEASY:
		city.realm["news"] = "It is uneasy about belonging to you%s." % because
		seat.realm["news"] = "%s is uneasy%s." % [city.name, because]
	else:
		city.realm["news"] = ""
	return false

# The town is its own from now on. It stays where it is, as any town of someone else's does.
static func go(city: City, seat: City, because: String) -> void:
	city.settlement.record("realm_left", "The town went its own way")
	seat.settlement.record("realm_lost_%s" % city.name, "%s went its own way" % city.name)
	seat.realm["news"] = "%s has gone its own way%s." % [city.name, because]
	TownFront.hand_over(city, seat, true)
	TownSteward.vacate(city, "")
	SisterTowns.change_deal(seat, SisterTowns.get_key(city), {"how": SisterTowns.NONE})
	city.realm = {"left": true}
	city.set_role(City.ROLE_NEUTRAL)

# --- For the player --------------------------------------------------------------------------------------------------

# {"do": "dues", "dues": one of DUES} (main.apply_city_action).
# "towns": every town there is, for what changes in the others.
static func act(city: City, option: Dictionary, towns: Array[City] = []) -> void:
	if is_held(city) and str(option.get("do", "")) == "dues" and DUES.has(option.get("dues", "")):
		city.realm["dues"] = option["dues"]
	Governors.act(city, option, towns)
	RealmTies.act(city, option)

static func get_blocks(city: City) -> Array:
	if not is_held(city):
		var word: Array = ([] if str(city.realm.get("news", "")) == "" else [str(city.realm["news"])]) + (city.realm.get("governors", []) as Array)
		if int(city.realm.get("in_person", 0)) > 1:
			word.append(describe_reach(city))
		return ([] if word.is_empty() else [{"kind": "heading", "text": "Your realm"}] + word.map(func(line: String) -> Dictionary: return {"kind": "text", "text": line})) + RealmTies.get_blocks(city)
	var lines: Array = []
	if str(city.realm["news"]) != "":
		lines.append(str(city.realm["news"]))
	for kind: bool in [true, false]:
		var why: Array[String] = FamilyInitiative.get_reasons(city.realm["terms"], kind, 3)
		if not why.is_empty():
			lines.append("%s: %s." % ["Drawing it closer" if kind else "Pulling it away", "; ".join(why)])
	var due: float = get_due(city)
	lines.append("It pays nothing." if due < 1.0 else ("It owes %d food's worth a month, and refuses." if is_refusing(city) else "It pays about %d food's worth a month.") % roundi(due))
	var buttons: Array = []
	# A governor sets them for its towns.
	for dues: String in ([] if Governors.is_governor(city) or Governors.is_under(city) else DUES):
		buttons.append({"text": DUES_NAMES[dues], "toggle": true, "active": city.realm["dues"] == dues, "action": {"action": "realm", "do": "dues", "dues": dues}})
	return [{"kind": "heading", "text": "Your realm"}, {"kind": "card", "title": "Its bond to you: %d of 100" % roundi(get_bond(city)), "tag": describe_bond(city), "lines": lines, "buttons": buttons, "columns": 1,
		"muted": ["Dues are a part of what its people eat in a month: a twentieth, or an eighth. They go to %s." % city.realm["from"]]}] + Governors.get_blocks(city)

const UNEASY_LINE: String = "Uneasy about belonging to you"
const REFUSES_LINE: String = "Refuses you"

# The same in short lines, for the map's narrow panel.
static func get_state_lines(city: City) -> Array[String]:
	var lines: Array[String] = ["%d people, food for %d days" % [TownQuarters.get_town_people(city), floori(TownRule.get_food_days(city))]]
	var keeper: Household = TownSteward.get_keeper(city)
	if keeper != null:
		lines.append("Kept by " + FamilyNames.get_full(city, keeper))
	if is_refusing(city):
		lines.append(REFUSES_LINE)
	elif is_held(city) and get_bond(city) < EconomyBalance.REALM_UNEASY:
		lines.append(UNEASY_LINE)
	return lines

static func has_just_refused(city: City) -> bool:
	return int(city.realm.get("refusing", 0)) == 1

# For the first page (SidebarOverviewPage.get_attention): the seat hears of any town in trouble, the town of its own.
static func get_warnings(city: City) -> Array[Dictionary]:
	var news: String = str(city.realm.get("news", ""))
	var warnings: Array[Dictionary] = Governors.get_warnings(city)
	if news != "":
		warnings.append({"priority": 92 if is_refusing(city) or not is_held(city) else 70, "title": "Its bond to you is failing" if is_held(city) else "Word from your towns", "lines": [news], "buttons": []})
	return warnings

# One line for each town, for the regional map (main.gd): "Harrowstead: 34 people, food for 40 days, kept by Edda Harrow, uneasy".
static func describe_town(city: City) -> String:
	var parts: Array[String] = ["%d people" % TownQuarters.get_town_people(city), "food for %d days" % floori(TownRule.get_food_days(city))]
	var keeper: Household = TownSteward.get_keeper(city)
	if keeper != null:
		parts.append("kept by " + FamilyNames.get_full(city, keeper))
	if is_held(city):
		parts.append(describe_bond(city))
	# Only a name worth a look: most towns are neither shunned nor sought.
	if GoodName.is_on(city) and GoodName.get_said(city) < EconomyBalance.NAME_NOBODY_COMES:
		parts.append("people are warned off it")
	return "%s: %s" % [city.name, ", ".join(parts)]
