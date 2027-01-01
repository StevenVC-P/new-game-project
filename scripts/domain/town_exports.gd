class_name TownExports
extends RefCounted

# What a town sells to the world, who makes it, and why it came to be that (docs/FAMILY_TO_WORLD.md, FW4). The land says
# what is possible; what a town becomes known for is the doing of its families: what they were called to, what suits
# their ways, what their company knew before it came, what a master taught them. This only watches and tells.
#
# Kept in City.product_lines["exports"]: {"year", "this" and "last": {good: units gone to others less units bought of
# them}}. Written by City.record_flow as goods change hands; off in a comparison with the meta "no_town_exports".

const PART: String = "town_exports"
const KEY: String = "exports"
# The causes under which goods leave for other towns and their traders (City.record_flow).
const CAUSES: Array[String] = ["traded", "sent_off"]

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and WholeWorld.has_part(city, PART)

static func note(city: City, good: String, cause: String, amount: int) -> void:
	if not CAUSES.has(cause) or good == NationCoin.COIN or ForeignCoin.is_coin(good) or not is_on(city):
		return
	var sold: Dictionary = get_state(city)["this"]
	sold[good] = int(sold.get(good, 0)) - amount

static func get_state(city: City) -> Dictionary:
	if not city.product_lines.has(KEY):
		city.product_lines[KEY] = {"year": get_year(city), "this": {}, "last": {}}
	return city.product_lines[KEY]

static func get_year(city: City) -> int:
	return city.construction.day / Calendar.DAYS_PER_YEAR

static func advance_month(city: City) -> void:
	if not is_on(city) or not city.product_lines.has(KEY):
		return
	var state: Dictionary = get_state(city)
	if int(state["year"]) == get_year(city):
		return
	var before: Array[Dictionary] = get_top({"sold": state["last"]})
	state["year"] = get_year(city)
	state["last"] = state["this"]
	state["this"] = {}
	var now: Array[Dictionary] = get_top({"sold": state["last"]})
	if not now.is_empty() and not before.is_empty() and now[0]["good"] == before[0]["good"] and float(now[0]["part"]) >= EconomyBalance.EXPORTS_KNOWN_PART:
		var makers: Array[Household] = get_makers(city, now[0]["good"])
		city.settlement.record("exports_known_" + str(now[0]["good"]), "By now other towns knew this one for its %s%s." % [ProductLines.name_good(now[0]["good"]), "" if makers.is_empty() else ", and the %s family for making it" % FamilyNames.get_lineage(city, makers[0])])

# What was sold, dearest first by what it is worth: [{"good", "units", "part"}]. `from`: {"sold": {good: units}}.
static func get_top(from: Dictionary) -> Array[Dictionary]:
	var top: Array[Dictionary] = []
	var whole: float = 0.0
	for good: String in from["sold"]:
		var units: int = int(from["sold"][good])
		if units > 0:
			top.append({"good": good, "units": units, "part": float(units) * TownCompact.get_value(good)})
			whole += float(top[-1]["part"])
	for one: Dictionary in top:
		one["part"] = float(one["part"]) / whole
	top.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["part"]) > float(b["part"]) or (is_equal_approx(a["part"], b["part"]) and str(a["good"]) < str(b["good"])))
	return top

# --- Who makes it, and why them ---------------------------------------------------------------------------

# The families that have given a good their days, the most practised first.
static func get_makers(city: City, good: String) -> Array[Household]:
	var makers: Array[Household] = []
	for household: Household in TownPetitions.get_ordered(city):
		if ProductLines.get_craft(city, household.id, good) >= EconomyBalance.EXPORTS_MAKER_CRAFT:
			makers.append(household)
	makers.sort_custom(func(a: Household, b: Household) -> bool:
		var one: float = ProductLines.get_craft(city, a.id, good)
		var other: float = ProductLines.get_craft(city, b.id, good)
		return one > other or (one == other and a.id < b.id))
	return makers

# The trades here that make a good: of the workplaces its makers work.
static func get_trade(city: City, good: String, makers: Array[Household]) -> String:
	for household: Household in makers:
		for building: Building in city.buildings:
			if building.assigned_household_id == household.id:
				var base: String = BuildingTiers.get_base_type(building.type)
				if TownOrders.makes(base, good):
					return str(EconomyBalance.LINE_STANDS_FOR.get(base, base))
	return ""

# Why this town sells it, the strongest reasons first, each following "It sells it because".
static func get_reasons(city: City, good: String, makers: Array[Household]) -> Array[String]:
	var reasons: Array[String] = []
	var trade: String = get_trade(city, good, makers)
	if trade == "" or makers.is_empty():
		return reasons
	var way: Dictionary = CraftWays.get_way(city, trade)
	if not way.is_empty():
		reasons.append("%s brought a way of working it that few know" % way["name"])
	var called: int = makers.filter(func(one: Household) -> bool: return one.get_match_quality(trade) == CultureEffects.MATCH_GOOD).size()
	if called > 0:
		reasons.append("it is the calling of %s" % count_of(called, makers.size()))
	var suits: Dictionary = get_suiting(trade, good, makers)
	if not suits.is_empty():
		reasons.append("it suits %s families, as %s" % [CultureValues.get_display_name(suits["value"]).to_lower(), "they are" if makers.size() == int(suits["of"]) else "%s are" % count_of(suits["of"], makers.size())])
	var company: Dictionary = FoundingCompany.KINDS.get(city.founding_company.get("kind", ""), {})
	if (company.get("knows", []) as Array).has(trade):
		reasons.append("the founders knew the trade before they came")
	return reasons

# The value most of the makers hold, of those their speciality suits.
static func get_suiting(trade: String, good: String, makers: Array[Household]) -> Dictionary:
	var best: Dictionary = {}
	for entry: Dictionary in LineSpecialties.get_all(trade).values():
		if not (entry["goods"] as Array).has(good):
			continue
		for value: String in entry["values"]:
			var of: int = makers.filter(func(one: Household) -> bool: return HouseholdCharacter.get_strength(one, value) > 0).size()
			if of > int(best.get("of", 0)):
				best = {"value": value, "of": of}
	return best

static func count_of(some: int, all: int) -> String:
	if some == all:
		return "the family that makes it" if all == 1 else "all who make it"
	return "one of them" if some == 1 else "%d of them" % some

# --- For the player ---------------------------------------------------------------------------------------

static func get_card(city: City) -> Dictionary:
	if not is_on(city) or not city.product_lines.has(KEY):
		return {}
	var state: Dictionary = get_state(city)
	var last: Array[Dictionary] = get_top({"sold": state["last"]})
	var top: Array[Dictionary] = last if not last.is_empty() else get_top({"sold": state["this"]})
	if top.is_empty():
		return {}
	var lines: Array = []
	for one: Dictionary in top.slice(0, EconomyBalance.EXPORTS_TOLD):
		lines.append(describe(city, one))
	return {"kind": "card", "title": "What the town sells", "tag": "last year" if not last.is_empty() else "so far this year", "lines": lines, "muted": ["The land says what can be made here. Which of it the town sells is its families' doing."]}

# "Potash, 35% of what it sold. The Cooper family makes it, and 2 more. It suits thrifty families, as all who make it are."
static func describe(city: City, one: Dictionary) -> String:
	var makers: Array[Household] = get_makers(city, one["good"])
	var line: String = "%s, %d%% of what it sold." % [ProductLines.name_good(one["good"]).capitalize(), roundi(100.0 * float(one["part"]))]
	if makers.is_empty():
		return line
	line += " The %s family makes it%s." % [FamilyNames.get_lineage(city, makers[0]), "" if makers.size() == 1 else ", and %s" % ("one more" if makers.size() == 2 else "%d more" % (makers.size() - 1))]
	var reasons: Array[String] = get_reasons(city, one["good"], makers)
	if reasons.is_empty():
		return line
	var why: String = Partings.join(reasons.slice(0, EconomyBalance.EXPORTS_REASONS))
	return "%s %s%s." % [line, why.left(1).to_upper(), why.substr(1)]
