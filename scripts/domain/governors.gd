class_name Governors
extends RefCounted

# Governors (docs/REALM.md, R7): a family that already keeps one of the player's towns, set over the towns around it.
#
# - It spares the player the small choices of many towns. It sets their dues by what the player asks of it, and names
#   a keeper where a town has none: whoever there holds most of what it holds itself. So a province comes to think as
#   its governor does.
# - It takes a part of what passes through its hands, and its house grows rich on it.
# - Its following is how far its towns look to it before the player: years in the post, keepers who owe it theirs, towns
#   worn out by the player, a name with many homes behind it.
# - A loyal governor never asks for more. One who isn't, with a following, asks for its house to hold the land for good.
#   Refused, or once it holds it, it may lead out every town that looks to it before the player. There are months of
#   warning, and what stops it is what the card says: its loyalty, or its towns' bond to the player.
#
# Kept in City.realm of the governor's town, "governs": {"id" (its family), "since" (day), "ask", "terms" (its following),
# "bond" (its towns' own, on average), "names" (its towns), "named" ({town key: true}), "asked" (the day a demand ends),
# "refused" (the day), "breaking" (months left), "news"}. In each town under one, "under": {"key", "name", "following"}. "near" is who
# would be under a keeper who isn't a governor. In the seat's, "governors": a line for each.

const KEY: String = "governs"
const UNDER: String = "under"
const FAIR: String = "fair"
const FULL: String = "full"
const GENTLE: String = "gentle"
const ASKS: Array[String] = [FAIR, FULL, GENTLE]
const ASK_NAMES: Dictionary = {FAIR: "Take what each can bear", FULL: "Take all you can", GENTLE: "Keep them content"}
# What one who won't be told does instead, by what it holds to.
const GRASPING: Array[String] = ["coin_minded", "hagglers", "conquerors", "lavish"]
const KINDLY: Array[String] = ["common_stores", "fair_dealers", "peaceable", "egalitarian"]

static func is_governor(city: City) -> bool:
	return city.realm.has(KEY)

static func is_under(city: City) -> bool:
	return city.realm.has(UNDER)

static func get_family(city: City) -> Household:
	return city.get_household_by_id(int(city.realm[KEY]["id"])) if is_governor(city) else null

static func get_loyalty(city: City) -> float:
	var family: Household = get_family(city)
	return float(TownSteward.get_loyalty(city, family)["score"]) if family != null else 0.0

static func get_following(city: City) -> float:
	return clampf(FamilyInitiative.sum(city.realm[KEY]["terms"]), 0.0, 100.0)

static func count_strength(household: Household, values: Array[String]) -> int:
	return values.reduce(func(sum: int, value: String) -> int: return sum + HouseholdCharacter.get_strength(household, value), 0)

# How it really goes about its towns: the player's way, or its own when it takes no orders and has one.
static func get_way(city: City) -> String:
	var family: Household = get_family(city)
	if family != null and get_loyalty(city) < 0.0:
		var pull: int = count_strength(family, GRASPING) - count_strength(family, KINDLY)
		if pull != 0:
			return FULL if pull > 0 else GENTLE
	return str(city.realm[KEY]["ask"])

static func choose_dues(way: String, bond: float) -> String:
	match way:
		FULL:
			return Realm.HEAVY
		GENTLE:
			return Realm.LIGHT if bond >= EconomyBalance.REALM_BOND_START else Realm.NONE
	if bond < EconomyBalance.GOVERNOR_SPARES:
		return Realm.NONE
	return Realm.LIGHT if bond < EconomyBalance.GOVERNOR_PRESSES else Realm.HEAVY

# The part of the dues it keeps.
static func get_cut(city: City) -> float:
	var cut: float = EconomyBalance.GOVERNOR_CUT if get_loyalty(city) >= 0.0 else EconomyBalance.GOVERNOR_CUT_OWN_WAY
	return cut + (EconomyBalance.GOVERNOR_CUT_HOUSE if KeeperClaims.get_grant(city) == KeeperClaims.HOUSE else 0.0)

# --- Choosing one ----------------------------------------------------------------------------------------------------

static func can_govern(city: City) -> bool:
	return Realm.is_held(city) and TownSteward.is_kept(city) and not is_governor(city) and not is_under(city) and not Realm.is_refusing(city) and not (city.realm.get("near", []) as Array).is_empty()

static func appoint(city: City) -> bool:
	if not can_govern(city):
		return false
	var family: Household = TownSteward.get_keeper(city)
	city.realm[KEY] = {"id": family.id, "since": city.construction.day, "ask": FAIR, "terms": [], "bond": Realm.get_bond(city), "names": (city.realm["near"] as Array).duplicate(), "named": {}, "breaking": 0, "news": ""}
	city.realm.erase("recalled")
	city.social.adjust_trust(family, EconomyBalance.GOVERNOR_HONOURED, "you set it over the towns around")
	city.settlement.record("governor_%d" % city.construction.day, "%s was set over the towns around" % FamilyNames.get_full(city, family))
	return true

# The towns just given to it are offered to no one else this month, nor their keepers set over others: two named in one
# month would find themselves with the same towns, or none.
static func settle_offers(governor: City, towns: Array[City]) -> void:
	var given: Array = governor.realm[KEY]["names"]
	for town: City in towns:
		if town.realm.has("near"):
			town.realm["near"] = [] if given.has(town.name) else (town.realm["near"] as Array).filter(func(name: String) -> bool: return name != governor.name and not given.has(name))

# The player takes the towns back in hand. The family goes on keeping its own.
static func recall(city: City) -> bool:
	if not is_governor(city):
		return false
	var family: Household = get_family(city)
	if family != null:
		city.social.adjust_trust(family, -EconomyBalance.GOVERNOR_RECALLED, "you took its towns away from it")
	city.realm["recalled"] = get_following(city)
	city.realm.erase(KEY)
	return true

# --- The month -------------------------------------------------------------------------------------------------------

static func get_governors(places: Array[Dictionary]) -> Array[Dictionary]:
	return places.slice(1).filter(func(place: Dictionary) -> bool: return is_governor(place["city"]))

# Before the dues (Realm.advance_month): who governs whom, what they pay, and who keeps them.
static func prepare(places: Array[Dictionary]) -> void:
	for place: Dictionary in places.slice(1):
		keep_post(place["city"])
	var governors: Array[Dictionary] = get_governors(places)
	var provinces: Dictionary = share_out(places, governors)
	for place: Dictionary in places.slice(1):
		var city: City = place["city"]
		if not Realm.is_held(city):
			continue
		city.realm["near"] = find_near(places, place, provinces) if TownSteward.is_kept(city) and not is_governor(city) else []
	for governor: Dictionary in governors:
		var seat: City = governor["city"]
		var state: Dictionary = seat.realm[KEY]
		var towns: Array = provinces[SisterTowns.get_key(seat)]
		if towns.is_empty():
			seat.realm.erase(KEY)
			seat.realm["news"] = "There are no towns left for its keeper to govern."
			continue
		var way: String = get_way(seat)
		state["names"] = towns.map(func(town: City) -> String: return town.name)
		for town: City in [seat] + towns:
			if not Realm.is_refusing(town):
				town.realm["dues"] = choose_dues(way, Realm.get_bond(town))
			if town != seat and not TownSteward.is_kept(town) and str(town.steward.get("news", "")) != "":
				name_keeper(seat, town)
		weigh(seat, towns)
		for town: City in towns:
			town.realm[UNDER] = {"key": SisterTowns.get_key(seat), "name": FamilyNames.get_full(seat, get_family(seat)), "following": get_following(seat)}

# The post goes with the family that keeps the town; its house has it after it only where the player gave it that.
static func keep_post(city: City) -> void:
	if not is_governor(city):
		return
	var keeper: Household = TownSteward.get_keeper(city)
	var state: Dictionary = city.realm[KEY]
	if keeper != null and keeper.id == int(state["id"]) and Realm.is_held(city):
		return
	if keeper != null and KeeperClaims.get_grant(city) == KeeperClaims.HOUSE:
		state["id"] = keeper.id
		state["news"] = "%s governs after its elders." % FamilyNames.get_full(city, keeper)
		return
	city.realm.erase(KEY)
	city.realm["news"] = "Its governor is gone, and the towns around answer to you again."
	city.decisions_opened += 1

# {governor's town key: [its towns]}: each town goes to the nearest governor who has room, the nearest pairs first. A town
# stays with the governor it has: a new one gets only those nobody governs.
static func share_out(places: Array[Dictionary], governors: Array[Dictionary]) -> Dictionary:
	var provinces: Dictionary = {}
	var pairs: Array = []
	for governor: Dictionary in governors:
		provinces[SisterTowns.get_key(governor["city"])] = []
	for index in range(1, places.size()):
		var city: City = places[index]["city"]
		var before: Dictionary = city.realm.get(UNDER, {})
		if Realm.is_held(city):
			city.realm.erase(UNDER)
		if not Realm.is_held(city) or is_governor(city):
			continue
		for governor: Dictionary in governors:
			pairs.append([0 if str(before.get("key", "")) == SisterTowns.get_key(governor["city"]) else 1, (places[index]["position"] as Vector2).distance_to(governor["position"]), index, SisterTowns.get_key(governor["city"])])
		if not before.is_empty():
			feel_recall(places, city, before)
	pairs.sort()
	var taken: Dictionary = {}
	for pair: Array in pairs:
		if not taken.has(pair[2]) and (provinces[pair[3]] as Array).size() < EconomyBalance.GOVERNOR_TOWNS:
			taken[pair[2]] = true
			provinces[pair[3]].append(places[pair[2]]["city"])
	for place: Dictionary in places.slice(1):
		(place["city"] as City).realm.erase("recalled")
	return provinces

# Towns that looked to a governor feel it taken from them.
static func feel_recall(places: Array[Dictionary], city: City, before: Dictionary) -> void:
	for place: Dictionary in places:
		var governor: City = place["city"]
		if SisterTowns.get_key(governor) == str(before["key"]) and governor.realm.has("recalled"):
			city.realm["bond"] = maxf(0.0, Realm.get_bond(city) - EconomyBalance.GOVERNOR_RECALL_FELT * float(governor.realm["recalled"]) / 100.0)

# The towns a keeper would have if it were set over them: those no one governs, the nearest first.
static func find_near(places: Array[Dictionary], place: Dictionary, provinces: Dictionary) -> Array:
	var near: Array = []
	for index in range(1, places.size()):
		var town: City = places[index]["city"]
		if town != place["city"] and Realm.is_held(town) and not is_governor(town) and not provinces.values().any(func(towns: Array) -> bool: return towns.has(town)):
			near.append([(places[index]["position"] as Vector2).distance_to(place["position"]), index])
	near.sort()
	return near.slice(0, EconomyBalance.GOVERNOR_TOWNS).map(func(pair: Array) -> String: return (places[pair[1]]["city"] as City).name)

# A town with no one to keep it gets the family there that holds most of what the governor holds.
static func name_keeper(seat: City, town: City) -> void:
	var family: Household = get_family(seat)
	var best: Household = null
	var most: int = -1
	for candidate: Household in TownSteward.get_candidates(town):
		var shared: int = HouseholdCharacter.get_held_values(family).reduce(func(sum: int, value: String) -> int: return sum + mini(HouseholdCharacter.get_strength(family, value), HouseholdCharacter.get_strength(candidate, value)), 0)
		if shared > most:
			best = candidate
			most = shared
	if best != null and TownSteward.appoint(town, best, TownSteward.FREE):
		seat.realm[KEY]["named"][SisterTowns.get_key(town)] = true
		town.steward["news"] = "%s, who governs these towns, chose %s to keep it." % [FamilyNames.get_full(seat, family), FamilyNames.get_full(town, best)]

# How far its towns look to it before the player, by reason; and their own bond to the player.
static func weigh(city: City, towns: Array) -> void:
	var state: Dictionary = city.realm[KEY]
	var family: Household = get_family(city)
	var all: Array = [city] + towns
	var bond: float = float(all.reduce(func(sum: float, town: City) -> float: return sum + Realm.get_bond(town), 0.0)) / float(all.size())
	var terms: Array = []
	var years: float = float(city.construction.day - int(state["since"])) / Calendar.DAYS_PER_YEAR
	FamilyInitiative.add(terms, minf(EconomyBalance.GOVERNOR_YEARS_MOST, EconomyBalance.GOVERNOR_YEARS_FELT * years), "it has long been over them")
	var named: int = towns.filter(func(town: City) -> bool: return (state["named"] as Dictionary).has(SisterTowns.get_key(town)) and TownSteward.is_kept(town)).size()
	if named > 0:
		FamilyInitiative.add(terms, EconomyBalance.GOVERNOR_NAMED_FELT * float(named) / float(towns.size()), "their keepers owe it their posts")
	FamilyInitiative.add(terms, (EconomyBalance.REALM_BOND_START - bond) * EconomyBalance.GOVERNOR_BOND_FELT, "its towns are tired of you" if bond < EconomyBalance.REALM_BOND_START else "its towns are fond of you")
	var opinion: Dictionary = TownSteward.count_opinion(city, family)
	var liking: float = float(int(opinion["for"]) - int(opinion["against"])) / float(city.households.size())
	if absf(liking) >= 0.05:
		FamilyInitiative.add(terms, EconomyBalance.GOVERNOR_LIKED_FELT * liking, "it is liked at home" if liking > 0.0 else "it is disliked at home")
	var homes: int = city.get_lineage_household_count(city.get_lineage_origin_id(family))
	if homes >= 2:
		FamilyInitiative.add(terms, minf(EconomyBalance.GOVERNOR_HOMES_MOST, EconomyBalance.GOVERNOR_HOMES_FELT * homes), "%d homes bear its name" % homes)
	RealmTies.add_following(city, terms)
	state["terms"] = terms
	state["bond"] = bond

# From a cart of dues on its way to the seat (Realm.pay): the governor's part, to its family's own store.
# Coin is the paying town's, and is what it is worth where the family lives.
static func take_cut(governor: City, goods: Dictionary, payer: City) -> void:
	var family: Household = get_family(governor)
	if family == null:
		return
	var cut: float = get_cut(governor)
	for good: String in goods.keys():
		var units: int = floori(float(goods[good]) * cut)
		var kept: Dictionary = NationCoin.carry(payer, governor, good, units)
		if int(kept["amount"]) > 0:
			goods[good] = int(goods[good]) - units
			TownLedger.credit(governor, family, kept["good"], int(kept["amount"]), "governor")

# --- Ambition --------------------------------------------------------------------------------------------------------

# After the dues: what each governor asks for or threatens. Returns the towns that left with one.
static func judge(places: Array[Dictionary]) -> Array[City]:
	var gone: Array[City] = []
	if places.is_empty():
		return gone
	var seat: City = places[0]["city"]
	var lines: Array = []
	for place: Dictionary in get_governors(places):
		var city: City = place["city"]
		var towns: Array = places.slice(1).map(func(other: Dictionary) -> City: return other["city"]).filter(func(town: City) -> bool: return str((town.realm.get(UNDER, {}) as Dictionary).get("key", "")) == SisterTowns.get_key(city))
		gone.append_array(press(seat, city, towns))
		if is_governor(city):
			lines.append("%s, in %s, governs %s. %s" % [FamilyNames.get_full(city, get_family(city)), city.name, TownPetitions.plural(towns.size(), "town", "towns"), describe_standing(city)])
	if lines.is_empty():
		seat.realm.erase("governors")
	else:
		seat.realm["governors"] = lines
	return gone

static func press(seat: City, city: City, towns: Array) -> Array[City]:
	var state: Dictionary = city.realm[KEY]
	var name: String = FamilyNames.get_full(city, get_family(city))
	var following: float = get_following(city)
	var loyal: bool = get_loyalty(city) >= 0.0
	var today: int = city.construction.day
	if int(state["breaking"]) > 0:
		if loyal or following < float(state["bond"]):
			state["breaking"] = 0
			state["refused"] = today
			state["news"] = "%s has thought better of leaving you%s." % [name, "" if loyal else ": its towns wouldn't follow"]
			return [] as Array[City]
		state["breaking"] = int(state["breaking"]) - 1
		if int(state["breaking"]) == 0:
			return lead_out(seat, city, towns, name, following)
		warn(seat, city, "%s means to leave you with its towns, in %s." % [name, TownPetitions.plural(int(state["breaking"]), "month", "months")])
		return [] as Array[City]
	if state.has("asked"):
		if loyal:
			state.erase("asked")
			state["news"] = "%s no longer asks for its towns." % name
		elif today >= int(state["asked"]):
			refuse(city)
		return [] as Array[City]
	if loyal or following < EconomyBalance.GOVERNOR_ASKS_AT or today - int(state.get("refused", -EconomyBalance.GOVERNOR_QUIET_DAYS)) < EconomyBalance.GOVERNOR_QUIET_DAYS:
		return [] as Array[City]
	if KeeperClaims.can_grant(city):
		state["asked"] = today + EconomyBalance.GOVERNOR_ASK_DAYS
		city.decisions_opened += 1
		warn(seat, city, "%s asks to hold its towns for good, and its children after it." % name)
	elif following > float(state["bond"]):
		begin_to_leave(city)
		warn(seat, city, "%s means to leave you with its towns, in %s." % [name, TownPetitions.plural(EconomyBalance.GOVERNOR_BREAKS_MONTHS, "month", "months")])
	return [] as Array[City]

static func warn(seat: City, city: City, line: String) -> void:
	city.realm[KEY]["news"] = line
	seat.realm["news"] = "%s Go to %s to answer." % [line, city.name]

static func begin_to_leave(city: City) -> void:
	city.realm[KEY]["breaking"] = EconomyBalance.GOVERNOR_BREAKS_MONTHS
	city.decisions_opened += 1

static func give_house(city: City) -> bool:
	if not is_governor(city) or not (city.realm[KEY] as Dictionary).has("asked") or not KeeperClaims.grant(city, KeeperClaims.HOUSE):
		return false
	var state: Dictionary = city.realm[KEY]
	state.erase("asked")
	state["refused"] = city.construction.day
	state["news"] = "Its house holds these towns for good."
	return true

# It remembers; and if its towns look to it before the player, it doesn't stop there.
static func refuse(city: City) -> void:
	if not is_governor(city) or not (city.realm[KEY] as Dictionary).has("asked"):
		return
	var state: Dictionary = city.realm[KEY]
	var name: String = FamilyNames.get_full(city, get_family(city))
	state.erase("asked")
	state["refused"] = city.construction.day
	city.social.adjust_trust(get_family(city), -EconomyBalance.CLAIM_FELT, "you wouldn't give its house the towns it governs")
	if get_following(city) > float(state["bond"]):
		begin_to_leave(city)
		state["news"] = "Refused, %s means to leave you with its towns, in %s." % [name, TownPetitions.plural(EconomyBalance.GOVERNOR_BREAKS_MONTHS, "month", "months")]
	else:
		state["news"] = "Refused, %s hasn't the following to do more about it." % name

# Every town that looks to it before the player goes with it.
static func lead_out(seat: City, city: City, towns: Array, name: String, following: float) -> Array[City]:
	var gone: Array[City] = [city]
	for town: City in towns:
		if Realm.get_bond(town) < following:
			gone.append(town)
	var stayed: int = towns.size() + 1 - gone.size()
	for town: City in gone:
		Realm.go(town, seat, ": %s led it out" % name)
	seat.settlement.record("governor_broke_%d" % seat.construction.day, "%s led %s out of the realm" % [name, TownPetitions.plural(gone.size(), "town", "towns")])
	seat.realm["news"] = "%s has left you, with %s.%s" % [name, TownPetitions.plural(gone.size(), "town", "towns"), "" if stayed == 0 else " %s stayed with you." % TownPetitions.plural(stayed, "town", "towns").capitalize()]
	return gone

# --- For the player --------------------------------------------------------------------------------------------------

# {"do": "govern", "govern_ask" ("ask"), "govern_end", "govern_yes" or "govern_no"} (Realm.act).
static func act(city: City, option: Dictionary, towns: Array[City]) -> void:
	match str(option.get("do", "")):
		"govern":
			if appoint(city):
				settle_offers(city, towns)
		"govern_ask":
			if is_governor(city) and ASKS.has(option.get("ask", "")):
				city.realm[KEY]["ask"] = option["ask"]
		"govern_end":
			recall(city)
		"govern_yes":
			give_house(city)
		"govern_no":
			refuse(city)

static func button(text: String, what: Dictionary) -> Dictionary:
	return {"text": text, "action": {"action": "realm"}.merged(what)}

static func describe_standing(city: City) -> String:
	var state: Dictionary = city.realm[KEY]
	if int(state["breaking"]) > 0:
		return "It means to leave you."
	if state.has("asked"):
		return "It asks to hold them for good."
	var before: bool = get_following(city) > float(state["bond"])
	if get_loyalty(city) >= 0.0:
		return "It is loyal, though its towns look to it before you." if before else "It is loyal."
	return "It takes no orders, and its towns look to it before you." if before else "It takes no orders, but its towns still look to you first."

static func get_blocks(city: City) -> Array:
	if is_governor(city):
		return [get_card(city)]
	if is_under(city):
		return [{"kind": "text", "text": "%s governs it: its dues are set there, and a keeper named when it has none." % str(city.realm[UNDER]["name"]), "muted": true}]
	if not can_govern(city):
		return []
	var family: Household = TownSteward.get_keeper(city)
	var near: Array = city.realm["near"]
	return [{"kind": "card", "title": "Set %s over the towns around" % FamilyNames.get_full(city, family), "columns": 1,
		"lines": ["It would govern %s." % ", ".join(near), "It sets their dues by what you ask, and names their keepers when they have none. It keeps a part of the dues.", "Over the years they may come to look to it before you. It is %s." % ("loyal to you" if float(TownSteward.get_loyalty(city, family)["score"]) >= 0.0 else "not one to take orders")],
		"buttons": [button("Make it their governor", {"do": "govern"})]}]

static func get_card(city: City) -> Dictionary:
	var state: Dictionary = city.realm[KEY]
	var name: String = FamilyNames.get_full(city, get_family(city)) if get_family(city) != null else "No one"
	var lines: Array = []
	if str(state["news"]) != "":
		lines.append(str(state["news"]))
	lines.append("It governs %s." % (", ".join(state["names"]) if not (state["names"] as Array).is_empty() else "no town yet"))
	var loyalty: Dictionary = TownSteward.get_loyalty(city, get_family(city)) if get_family(city) != null else {"score": 0.0, "terms": []}
	var loyal: bool = float(loyalty["score"]) >= 0.0
	var why: Array = FamilyInitiative.get_reasons(loyalty["terms"], loyal, 2)
	lines.append("%s%s." % ["It does as you ask" if loyal else ("It goes its own way" if get_way(city) != str(state["ask"]) else "It takes no orders"), "" if why.is_empty() else ": " + "; ".join(why)])
	lines.append("Its towns' bond to you is %d. Its own following is %d%s." % [roundi(float(state["bond"])), roundi(get_following(city)), "" if (state["terms"] as Array).is_empty() else ": " + "; ".join(FamilyInitiative.get_reasons(state["terms"], true, 3))])
	var buttons: Array = []
	if state.has("asked"):
		buttons = [button("Give it to the house for good", {"do": "govern_yes"}), button("Refuse", {"do": "govern_no"})]
	for ask: String in ASKS:
		buttons.append({"text": ASK_NAMES[ask], "toggle": true, "active": str(state["ask"]) == ask, "action": {"action": "realm", "do": "govern_ask", "ask": ask}})
	buttons.append(button("Take the towns back in hand", {"do": "govern_end"}))
	return {"kind": "card", "title": "%s governs the towns around" % name, "tag": "loyal" if loyal else "its own master", "tone": "caution" if int(state["breaking"]) > 0 or state.has("asked") else "", "lines": lines, "buttons": buttons, "columns": 1,
		"muted": ["It keeps %d in every 100 of their dues. If it leaves you, every town whose bond to you is below its following goes with it." % roundi(get_cut(city) * 100.0)]}

# For the first page of the governor's own town.
static func get_warnings(city: City) -> Array[Dictionary]:
	if not is_governor(city):
		return []
	var state: Dictionary = city.realm[KEY]
	if state.has("asked"):
		return [{"priority": 86, "title": "Its governor asks for more", "lines": [str(state["news"]), "Given, it will do as you ask more readily for some years, and keep more of the dues. Refused, it will remember. No answer in %s is a refusal." % TownPetitions.plural(maxi(1, int(state["asked"]) - city.construction.day), "day", "days")], "buttons": [button("Give it to the house for good", {"do": "govern_yes"}), button("Refuse", {"do": "govern_no"})]}]
	if int(state["breaking"]) > 0:
		return [{"priority": 93, "title": "Its governor means to leave you", "lines": [str(state["news"]), "It stays if it comes to trust you, or if its towns' bond to you (%d) passes its own following (%d)." % [roundi(float(state["bond"])), roundi(get_following(city))]], "buttons": [{"text": "See what you can do", "action": {"action": "show_tab", "tab": "community"}}]}]
	return []
