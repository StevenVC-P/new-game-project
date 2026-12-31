class_name TownTenure
extends RefCounted

# Who owns the workshops (docs/TOWN_TRADES_PROPOSAL.md, T3; numbers in EconomyBalance, Tenure). Every proper workshop
# has an owner on record, whoever works it that year, and the town has a way of holding them:
#
# - Each family its own: the family that builds one keeps it, and still owns it after it has turned to other work.
#   Whoever works it then pays it a part of what they make. Hungry owners sell, and those with food to spare buy, so
#   good years and bad ones gather workshops into fewer hands unless the town forbids it.
# - The town's: what the community paid for is the community's. It mends them and takes a part of what is made there.
# - Neighbours together: up to three families who get on hold one. The partners share its upkeep and its goods, and one
#   of them can take over the work. A feud between two of them breaks it up.
#
# A new way takes nothing from anyone. It holds for workshops built from then on, and for old ones as they change hands.
# No one's rent is set by the player. What families believe decides who minds, who joins with whom and who buys.
#
# On City.tenure, {} when off: {"way", "month" (of the last change), "limit" (none may hold one it doesn't work),
# "holds": {building id: {"owners": [family ids, [] for the town], "carry", "turn" (whose the next unit is)}}, "asked" (month the landlords' card was
# last answered), "sales", "forced"}.

const FAMILIES: String = "families"
const TOWN: String = "town"
const NEIGHBOURS: String = "neighbours"
const WAYS: Array[String] = [FAMILIES, TOWN, NEIGHBOURS]
const WAY_NAMES: Dictionary = {FAMILIES: "Each family its own", TOWN: "The town's", NEIGHBOURS: "Neighbours together"}
const WAY_NOTES: Dictionary = {
	FAMILIES: "A family keeps the workshop it builds, mends it, and may let it to another for a part of what they make. Hungry families sell; fed ones buy.",
	TOWN: "Workshops the community pays for stay the community's. It mends them and takes a part of what is made in them.",
	NEIGHBOURS: "Up to three families who get on hold a workshop, mend it and share what it makes. One of them can carry on the work. A feud breaks it up.",
}

static func is_on(city: City) -> bool:
	return not city.tenure.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.tenure = {"way": FAMILIES, "month": -EconomyBalance.TENURE_SETTLED_MONTHS, "limit": false, "holds": {}, "asked": -EconomyBalance.TENURE_ASK_MONTHS, "sales": 0, "forced": 0}

static func get_way(city: City) -> String:
	return str(city.tenure.get("way", ""))

# A workshop, not a field and not a place worked by hand, which costs little and is no one's to let.
static func is_workshop(building: Building) -> bool:
	return building != null and building.needs_maintenance() and BuildingTiers.get_base_type(building.type) != Building.BUILDING_FARM

static func get_hold(city: City, building: Building) -> Dictionary:
	return (city.tenure.get("holds", {}) as Dictionary).get(building.id, {}) if building != null else {}

# The families that hold it, [] for the town's and for what isn't on record.
static func get_owners(city: City, building: Building) -> Array:
	return get_hold(city, building).get("owners", [])

# The family that lets this workshop to the one working it, null when there is none.
static func get_landlord(city: City, building: Building) -> Household:
	var owners: Array = get_owners(city, building)
	if building == null or building.assigned_household_id < 0 or owners.is_empty() or owners.has(building.assigned_household_id):
		return null
	return city.get_household_by_id(int(owners[0]))

# --- What it costs and what it pays ---------------------------------------------------------------------------

# Who mends it: the owner, the partners by turns, null for the community.
static func get_upkeep_payer(city: City, building: Building) -> Household:
	var owners: Array = get_owners(city, building)
	return null if owners.is_empty() else city.get_household_by_id(int(owners[(city.construction.day / Calendar.DAYS_PER_MONTH) % owners.size()]))

# What the working family owes from its own part of what it made, paid in the goods themselves. Returns the units taken.
static func take_dues(city: City, building: Building, household: Household, good: String, units: int) -> int:
	var hold: Dictionary = get_hold(city, building)
	if hold.is_empty() or units <= 0:
		return 0
	var owners: Array = hold["owners"]
	var part: float = 0.0
	if owners.is_empty():
		# A place the player built has its own terms, already taken (FounderBuilds.get_rate).
		part = EconomyBalance.TENURE_TOWN_PART if FounderBuilds.get_place(city, building).is_empty() else 0.0
	elif not owners.has(household.id):
		part = EconomyBalance.TENURE_RENT
	else:
		part = EconomyBalance.TENURE_PARTNER_PART * float(owners.size() - 1)
	if part <= 0.0:
		return 0
	var due: float = float(units) * part + float(hold["carry"])
	var whole: int = mini(units, int(floor(due)))
	hold["carry"] = due - float(whole)
	if whole <= 0:
		return 0
	if owners.is_empty():
		city.add_resource(good, whole, "made")
		return whole
	var takers: Array = owners.filter(func(id: int) -> bool: return id != household.id)
	for _index: int in range(whole):
		# One unit at a time, by turns.
		var taker: Household = city.get_household_by_id(int(takers[int(hold["turn"]) % takers.size()]))
		hold["turn"] = int(hold["turn"]) + 1
		if taker != null:
			TownLedger.credit(city, taker, good, 1, "made")
		else:
			city.add_resource(good, 1, "made")
	return whole

# --- The month --------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	Inheritance.advance_month(city)
	FamilyDebts.advance_month(city)
	var holds: Dictionary = city.tenure["holds"]
	var standing: Dictionary = {}
	for building: Building in city.buildings:
		if not is_workshop(building):
			continue
		standing[building.id] = true
		if not holds.has(building.id):
			holds[building.id] = {"owners": get_first_owners(city, building), "carry": 0.0, "turn": 0}
		pass_on(city, building)
		match get_way(city):
			NEIGHBOURS:
				join_hands(city, building)
			FAMILIES:
				sell_the_towns(city, building)
		sell_in_need(city, building)
	for id: int in holds.keys():
		if not standing.has(id):
			holds.erase(id)

# Whose a workshop is when it is new to the record: by the town's way, and by who paid for it.
static func get_first_owners(city: City, building: Building) -> Array:
	if not FounderBuilds.get_place(city, building).is_empty():
		return []
	for household: Household in city.households:
		if TownLedger.get_funded_share(building.funded, household.id) > 0.5:
			return [household.id]
	var worker: Household = city.get_household_by_id(building.assigned_household_id)
	return [] if worker == null or get_way(city) == TOWN else [worker.id]

# Owners who have died or gone: to their children here, then their partners, then as the town's way has it.
static func pass_on(city: City, building: Building) -> void:
	var hold: Dictionary = get_hold(city, building)
	var owners: Array = hold["owners"]
	var gone: Array = owners.filter(func(id: int) -> bool: return city.get_household_by_id(id) == null)
	for id: int in gone:
		var at: int = owners.find(id)
		var heir: Household = get_heir(city, id, owners)
		if heir != null:
			owners[at] = heir.id
			city.social.note(heir, "Inherited the family's part in the %s" % name_shop(building))
		else:
			owners.remove_at(at)

# The eldest household its children founded that is still here.
static func get_heir(city: City, gone_id: int, owners: Array) -> Household:
	var heir: Household = null
	for household: Household in city.households:
		if (household.parent_household_id == gone_id or household.second_parent_household_id == gone_id) and not owners.has(household.id) and (heir == null or household.id < heir.id):
			heir = household
	return heir

# --- Sales ----------------------------------------------------------------------------------------------------------

# In food, by the worth of what went into it.
static func get_price(building: Building) -> int:
	var worth: float = 0.0
	var cost: Dictionary = EconomyBalance.get_build_cost(building.type, building.material)
	for good: String in cost:
		worth += float(cost[good]) * TownCompact.get_value(good)
	return maxi(EconomyBalance.TENURE_LEAST_PRICE, roundi(worth / maxf(0.01, TownCompact.get_value("food")) * EconomyBalance.TENURE_PRICE))

static func get_lean(household: Household, leans: Dictionary) -> float:
	var lean: float = 0.0
	for value: String in leans:
		lean += float(leans[value]) * HouseholdCharacter.get_strength(household, value)
	return lean

static func get_spare_food(city: City, household: Household) -> int:
	return TownLedger.get_share(household, "food") - ceili(HouseholdEconomy.get_daily_need(household) * EconomyBalance.TENURE_BUYER_KEEPS_DAYS)

# Who would buy it and can pay: the family at the bench first, then those who like to own, then the best supplied.
static func find_buyer(city: City, building: Building, price: int, owners: Array) -> Household:
	var best: Household = null
	var best_score: float = 0.0
	for household: Household in city.households:
		var spare: int = get_spare_food(city, household)
		if owners.has(household.id) or spare < price:
			continue
		var at_bench: bool = building.assigned_household_id == household.id
		if not at_bench and bool(city.tenure["limit"]):
			continue
		var score: float = (EconomyBalance.TENURE_BENCH_WANTS if at_bench else 0.0) + get_lean(household, EconomyBalance.TENURE_BUYS) + minf(1.0, 0.1 * float(spare) / float(price))
		if score > best_score or (best != null and is_equal_approx(score, best_score) and household.id < best.id):
			best = household
			best_score = score
	return best if best_score >= EconomyBalance.TENURE_BUYS_ABOVE else null

# Food changes hands, not stores. `seller` null for the community.
static func sell(city: City, building: Building, seller: Household, buyer: Household, price: int) -> void:
	TownLedger.set_share(buyer, "food", TownLedger.get_share(buyer, "food") - price)
	if seller != null:
		TownLedger.set_share(seller, "food", TownLedger.get_share(seller, "food") + price)
		HouseholdMemory.touch_tie(city, seller, buyer, 0, "bought our workshop")
		city.social.note(seller, "Sold its %s to %s for %d food" % [name_shop(building), city.get_household_label(buyer.id), price])
	city.social.note(buyer, "Bought %s for %d food" % [name_shop(building, true), price])
	get_hold(city, building)["owners"] = [buyer.id]
	city.tenure["sales"] = int(city.tenure["sales"]) + 1

# Where each family is to have its own, the community sells what it holds to whoever will have it.
static func sell_the_towns(city: City, building: Building) -> void:
	if not get_owners(city, building).is_empty() or building.assigned_household_id < 0 or not FounderBuilds.get_place(city, building).is_empty():
		return
	var price: int = get_price(building)
	var buyer: Household = find_buyer(city, building, price, [])
	if buyer != null:
		sell(city, building, null, buyer, price)

# A hungry owner sells for what it can get. One that may not hold what it doesn't work sells at the full price, and to
# the community if no family will have it.
static func sell_in_need(city: City, building: Building) -> void:
	var owners: Array = get_owners(city, building)
	if owners.size() != 1:
		return
	var owner: Household = city.get_household_by_id(int(owners[0]))
	if owner == null:
		return
	var barred: bool = bool(city.tenure["limit"]) and building.assigned_household_id >= 0 and building.assigned_household_id != owner.id
	var hungry: bool = owner.short_days_this_month >= EconomyBalance.TENURE_HUNGRY_DAYS and TownLedger.get_share(owner, "food") <= 0
	if not barred and not hungry:
		return
	var price: int = get_price(building) if not hungry else maxi(1, roundi(get_price(building) * EconomyBalance.TENURE_HUNGRY_PRICE))
	var buyer: Household = find_buyer(city, building, price, owners)
	if buyer != null:
		sell(city, building, owner, buyer, price)
		if hungry:
			city.tenure["forced"] = int(city.tenure["forced"]) + 1
	elif get_way(city) == TOWN or barred:
		var paid: int = mini(price, maxi(0, TownLedger.get_community(city, "food") - ceili(TownRule.get_eating(city) * EconomyBalance.TENURE_TOWN_KEEPS_DAYS)))
		if paid < price and not barred:
			return
		TownLedger.set_share(owner, "food", TownLedger.get_share(owner, "food") + paid)
		get_hold(city, building)["owners"] = []
		if paid < price:
			city.social.adjust_trust(owner, -EconomyBalance.TENURE_TAKEN, "the town took its workshop for less than its worth")

# --- Neighbours together -----------------------------------------------------------------------------------------------

# Partners who have come to hate each other part; then one neighbour a month may come in.
static func join_hands(city: City, building: Building) -> void:
	if not FounderBuilds.get_place(city, building).is_empty():
		return
	var owners: Array = get_owners(city, building)
	if owners.is_empty():
		var worker: Household = city.get_household_by_id(building.assigned_household_id)
		if worker != null and get_lean(worker, EconomyBalance.TENURE_JOINS) >= 0.0:
			owners.append(worker.id)
		return
	var first: Household = city.get_household_by_id(int(owners[0]))
	for id: int in owners.duplicate():
		var partner: Household = city.get_household_by_id(id)
		if partner != first and mini(HouseholdMemory.get_disposition(first, id), HouseholdMemory.get_disposition(partner, first.id)) <= -2:
			# The one at the bench stays; where neither is, the first holder does.
			var out: Household = first if building.assigned_household_id == partner.id else partner
			owners.erase(out.id)
			HouseholdMemory.touch_tie(city, out, partner if out == first else first, -1, "put us out of the workshop we shared")
			city.settlement.record("parted_%d_%d" % [building.id, city.construction.day], "%s and %s fell out, and broke up the %s they shared" % [city.get_household_label(first.id), city.get_household_label(partner.id), name_shop(building)])
			return
	if owners.size() >= EconomyBalance.TENURE_MOST_PARTNERS or get_lean(first, EconomyBalance.TENURE_JOINS) < 0.0:
		return
	var best: Household = null
	var best_score: float = EconomyBalance.TENURE_JOINS_ABOVE
	for household: Household in city.households:
		if owners.has(household.id) or count_holdings(city, household) > 0:
			continue
		var score: float = get_lean(household, EconomyBalance.TENURE_JOINS) + 0.5 * float(mini(HouseholdMemory.get_disposition(first, household.id), HouseholdMemory.get_disposition(household, first.id)))
		if building.assigned_household_id == household.id:
			score += EconomyBalance.TENURE_BENCH_WANTS
		if score > best_score or (best != null and is_equal_approx(score, best_score) and household.id < best.id):
			best = household
			best_score = score
	if best != null:
		owners.append(best.id)
		city.social.note(best, "Took a share in the %s with %s" % [name_shop(building), city.get_household_label(first.id)])

# --- Families' own choices ---------------------------------------------------------------------------------------------

static func count_holdings(city: City, household: Household) -> int:
	var count: int = 0
	for id: int in city.tenure.get("holds", {}):
		count += 1 if (city.tenure["holds"][id]["owners"] as Array).has(household.id) else 0
	return count

# A family's own workshop draws it to that trade; working in another's wears on those who prize standing alone.
static func add_term(city: City, household: Household, occupation: String, own: Building, terms: Array) -> void:
	if not is_on(city):
		return
	var base: String = BuildingTiers.get_base_type(occupation)
	if own != null and BuildingTiers.get_base_type(own.type) == base:
		if get_landlord(city, own) != null:
			var wears: float = maxf(0.0, EconomyBalance.TENURE_TENANT_WEARS + get_lean(household, EconomyBalance.TENURE_TENANT_LEANS))
			if wears > 0.0:
				FamilyInitiative.add(terms, -wears, "it works in another family's workshop")
		return
	for id: int in city.tenure["holds"]:
		if (city.tenure["holds"][id]["owners"] as Array).has(household.id) and BuildingTiers.get_base_type(city.buildings[id].type) == base and city.buildings[id].assigned_household_id < 0:
			FamilyInitiative.add(terms, EconomyBalance.TENURE_OWN_DRAWS, "its own workshop stands empty")
			return

# --- The town's way ---------------------------------------------------------------------------------------------------

# How a family takes a way: above 0 it welcomes it.
static func get_welcome(household: Household, way: String) -> float:
	return get_lean(household, EconomyBalance.TENURE_FELT[way])

static func can_change(city: City) -> bool:
	return is_on(city) and TownMood.get_month(city) - int(city.tenure["month"]) >= EconomyBalance.TENURE_SETTLED_MONTHS

static func set_way(city: City, way: String) -> void:
	if not can_change(city) or not WAYS.has(way) or way == get_way(city):
		return
	for household: Household in city.households:
		var by: float = clampf(get_welcome(household, way) - get_welcome(household, get_way(city)), -EconomyBalance.TENURE_FELT_MOST, EconomyBalance.TENURE_FELT_MOST)
		if by != 0.0:
			city.social.adjust_trust(household, by, "how the town holds its workshops")
	city.tenure["way"] = way
	city.tenure["month"] = TownMood.get_month(city)
	city.settlement.record("tenure_%d" % TownMood.get_month(city), "The town settled who owns its workshops: %s" % WAY_NAMES[way].to_lower())

static func set_limit(city: City, limit: bool) -> void:
	if not is_on(city) or bool(city.tenure["limit"]) == limit:
		return
	city.tenure["limit"] = limit
	for household: Household in city.households:
		var by: float = get_lean(household, EconomyBalance.TENURE_LIMIT_FELT) * (1.0 if limit else -1.0)
		if limit and count_let(city, household) > 0:
			by -= EconomyBalance.TENURE_TAKEN
		if by != 0.0:
			city.social.adjust_trust(household, clampf(by, -EconomyBalance.TENURE_FELT_MOST, EconomyBalance.TENURE_FELT_MOST), "the rule on letting workshops")
	city.settlement.record("tenure_limit_%d" % city.construction.day, "The town ruled that no family may hold a workshop it doesn't work" if limit else "The town let families hold as many workshops as they can")

static func act(city: City, option: Dictionary) -> void:
	if str(option.get("do", "")) == "estate":
		Inheritance.act(city, option)
		return
	if str(option.get("do", "")) == "debt":
		FamilyDebts.act(city, option)
		return
	match str(option.get("do", "")):
		"way": set_way(city, str(option.get("way", "")))
		"limit": set_limit(city, bool(option.get("limit", false)))
	if is_on(city):
		city.tenure["asked"] = TownMood.get_month(city)

# Workshops a family lets to others.
static func count_let(city: City, household: Household) -> int:
	return city.buildings.filter(func(building: Building) -> bool: return get_landlord(city, building) == household).size()

# The family that lets most, {} when none lets enough to be talked of.
static func get_great_landlord(city: City) -> Dictionary:
	var let: Dictionary = {}
	for building: Building in city.buildings:
		var landlord: Household = get_landlord(city, building)
		if landlord != null:
			let[landlord.id] = int(let.get(landlord.id, 0)) + 1
	var most: int = -1
	for id: int in let:
		if most < 0 or int(let[id]) > int(let[most]) or (int(let[id]) == int(let[most]) and id < most):
			most = id
	return {"id": most, "lets": let[most]} if most >= 0 and int(let[most]) >= EconomyBalance.TENURE_LANDLORD_LETS else {}

# --- What the player reads ------------------------------------------------------------------------------------------------

static func name_shop(building: Building, with_article: bool = false) -> String:
	var name: String = BuildingTiers.get_display_name(building.type).to_lower()
	return ("an " if name.left(1) in ["a", "e", "i", "o", "u"] else "a ") + name if with_article else name

# {"working" (held by the family at work in it), "let", "town", "shared", "all"}.
static func count(city: City) -> Dictionary:
	var counts: Dictionary = {"working": 0, "let": 0, "town": 0, "shared": 0, "all": 0}
	for building: Building in city.buildings:
		var hold: Dictionary = get_hold(city, building)
		if hold.is_empty():
			continue
		counts["all"] += 1
		var owners: Array = hold["owners"]
		counts["town" if owners.is_empty() else ("shared" if owners.size() > 1 else ("let" if get_landlord(city, building) != null else "working"))] += 1
	return counts

static func describe_opinion(city: City, way: String) -> String:
	var gladder: int = 0
	var sorer: int = 0
	for household: Household in city.households:
		var by: float = get_welcome(household, way) - get_welcome(household, get_way(city))
		gladder += 1 if by > 0.0 else 0
		sorer += 1 if by < 0.0 else 0
	return "%s would welcome it, %d would mind." % [TownPetitions.plural(gladder, "family", "families"), sorer]

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var counts: Dictionary = count(city)
	var lines: Array = ["%s. %s" % [WAY_NAMES[get_way(city)], WAY_NOTES[get_way(city)]]]
	if int(counts["all"]) == 0:
		lines.append("The town has no proper workshops yet.")
	else:
		var parts: Array[String] = []
		for kind: Array in [["working", "held by the family working there"], ["let", "let to another family"], ["shared", "shared by neighbours"], ["town", "the town's"]]:
			if int(counts[kind[0]]) > 0:
				parts.append("%d %s" % [counts[kind[0]], kind[1]])
		lines.append("%s: %s." % [TownPetitions.plural(int(counts["all"]), "workshop", "workshops"), ", ".join(parts)])
	if bool(city.tenure["limit"]):
		lines.append("No family may hold a workshop it doesn't work.")
	var buttons: Array = []
	if can_change(city):
		for way: String in WAYS:
			if way != get_way(city):
				lines.append("%s: %s" % [WAY_NAMES[way], describe_opinion(city, way)])
				buttons.append({"text": WAY_NAMES[way], "action": {"action": "tenure", "do": "way", "way": way}})
	else:
		lines.append("The town settled this lately. It can be raised again in %d months." % (EconomyBalance.TENURE_SETTLED_MONTHS - TownMood.get_month(city) + int(city.tenure["month"])))
	if bool(city.tenure["limit"]):
		buttons.append({"text": "Let families hold any number", "action": {"action": "tenure", "do": "limit", "limit": false}})
	return [{"kind": "heading", "text": "Who owns the workshops"}, {"kind": "card", "title": WAY_NAMES[get_way(city)], "lines": lines, "buttons": buttons, "muted": ["A new way takes nothing from anyone. It holds for workshops built from now on, and for old ones as they change hands."]}]

# Raised when one family has come to own much of the town's work.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city) or bool(city.tenure["limit"]) or TownMood.get_month(city) - int(city.tenure["asked"]) < EconomyBalance.TENURE_ASK_MONTHS:
		return cards
	var great: Dictionary = get_great_landlord(city)
	if great.is_empty():
		return cards
	var label: String = city.get_household_label(int(great["id"]))
	var minding: int = city.households.filter(func(h: Household) -> bool: return get_lean(h, EconomyBalance.TENURE_LIMIT_FELT) > 0.0).size()
	cards.append({"title": "%s lets %d workshops to other families" % [label, int(great["lets"])], "lines": [
		"Of the town's %d, and takes a part of what is made in each." % int(count(city)["all"]),
		"Forbid it: families would have to sell the workshops they don't work. %s would be glad, and those who let them would hold it against you." % TownPetitions.plural(minding, "family", "families"),
		"Let it be: costs nothing now. %s goes on taking a part of what is made in %d workshops." % [label, int(great["lets"])],
		"A family with stores behind it keeps workshops going that hungry ones would lose."],
		"buttons": [{"text": "Forbid it", "action": {"action": "tenure", "do": "limit", "limit": true}}, {"text": "Let it be", "action": {"action": "tenure", "do": "leave"}}]})
	return cards
