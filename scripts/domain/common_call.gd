class_name CommonCall
extends RefCounted

# A call on the families' stores (docs/MIDDLE_YEARS.md; the switch "common_call", on by default).
# Why: from the third year on, towns the player led grew to a hundred people and then fell apart with
# their sheds full. Families held hundreds of wood while the common store had none, so the toolmaker
# stood idle, the tools wore out, and the farms with them. Nothing told the player who held it.
#
# When the common store lacks an essential that families hold, the player may:
# - ask: families give of what they can spare, as their ways and their trust in the leaders lead them.
#   It costs nothing, and wears thin when it is done often;
# - buy: the community pays from its food. Nobody minds, but the food is gone;
# - levy: it takes a part of what every family holds, some of its own winter's keep with it. It is sure
#   and quick, and costs trust, more each time. Families that don't trust the leaders hide what they have;
# - leave it to the families.
# So the office is as strong as the families' faith in it. Every forecast shown is what then happens
# (get_forecast and answer read one plan). Untouched, a call changes nothing.
#
# Saved in City.common_calls: "log" (each call answered in the last year: day, good, how, units),
# "quiet" ({good: the day it may be raised again}) and "news" ({"day", "lines"}).

const SWITCH: String = "common_call"
const ASK: String = "ask"
const BUY: String = "buy"
const LEVY: String = "levy"
const LEAVE: String = "leave"
const HOWS: Array[String] = [ASK, BUY, LEVY]
const GOODS: Array[String] = ["wood", "tools", "food"]
const HIDING_LINES: Array[String] = [
	"%s swore the shed was empty. It was. The bed stood rather high.",
	"%s had nothing at all, and was very warm for a family with nothing at all.",
	"%s could not say where it had gone. The children could, and were sent outside.",
	"%s showed the collectors a barrel. It was a good barrel. It was not the only one.",
]
const REFUSAL_LINES: Array[String] = [
	"%s would think about it, and is still thinking.",
	"%s was sorry to hear it, and shut the door gently.",
	"%s asked what the leaders themselves had given.",
	"%s said there would be plenty, if others had worked as hard.",
]

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH) and city.influence.enabled and TownCompact.is_set(city)

# --- What the store lacks ---------------------------------------------------------------------------

# Units the common store lacks for what depends on it: wood for the hearths it warms and its
# toolmakers' work, tools for the workplaces' mending, food while families go hungry.
static func get_want(city: City, good: String) -> int:
	var need: float = 0.0
	match good:
		"wood":
			need = float(TownFuel.get_reserve(city, "wood")) + get_toolmakers_wood(city)
		"tools":
			need = float(int(city.influence.get_protected_reserve().get("tools", 0)))
		"food":
			if count_hungry(city) > 0:
				# For those who go hungry, where families otherwise supply themselves.
				var eating: float = get_eating(city) if not city.live_market else city.households.reduce(func(sum: float, h: Household) -> float: return sum + (HouseholdEconomy.get_daily_need(h) if h.short_days_this_month > 0 else 0.0), 0.0)
				need = eating * float(EconomyBalance.CALL_FOOD_DAYS)
	return maxi(0, int(ceil(need)) - TownLedger.get_community(city, good))

static func get_toolmakers_wood(city: City) -> float:
	var inputs: Dictionary = (EconomyBalance.PRODUCTION.get(Building.BUILDING_TOOLMAKER, {}) as Dictionary).get("inputs", {})
	var use: float = 0.0
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER and building.has_worker():
			use += city.get_base_building_output_amount(building.type) * float(inputs.get("wood", 0)) * float(EconomyBalance.CALL_WOOD_DAYS)
	return use

static func count_hungry(city: City) -> int:
	return city.households.filter(func(h: Household) -> bool: return h.short_days_this_month > 0).size()

static func get_eating(city: City) -> float:
	return float(city.get_food_consumption_for_population(city.get_total_population()))

# --- What families hold -----------------------------------------------------------------------------

static func get_held(city: City, good: String) -> int:
	return city.households.reduce(func(total: int, h: Household) -> int: return total + TownLedger.get_share(h, good), 0)

# What a family holds beyond what it keeps for itself.
static func get_spare(city: City, household: Household, good: String) -> int:
	return maxi(0, TownLedger.get_share(household, good) - get_keep(city, household, good))

static func get_keep(city: City, household: Household, good: String) -> int:
	var keep: int = TownCompact.get_keep(city, household, good)
	if good == "tools":
		keep += TownMarket.get_upkeep_tools_keep(city, household)
	return keep

static func count_calls(city: City, how: String) -> int:
	var count: int = 0
	for entry: Dictionary in city.common_calls.get("log", []):
		if str(entry["how"]) == how and city.construction.day - int(entry["day"]) < Calendar.DAYS_PER_YEAR:
			count += 1
	return count

# The part of its spare goods a family gives when asked, 0 for one that refuses.
static func get_giving(city: City, household: Household) -> float:
	var part: float = EconomyBalance.CALL_ASK_PART + EconomyBalance.CALL_ASK_LEAN * TownCompact.get_giving_lean(household) - EconomyBalance.CALL_ASK_WEARS * float(count_calls(city, ASK))
	return 0.0 if part < EconomyBalance.CALL_ASK_LEAST else minf(part, EconomyBalance.CALL_ASK_MOST)

# The part of what a levy would take that a family hides.
static func get_hiding(city: City, household: Household) -> float:
	return clampf(EconomyBalance.CALL_HIDE * (1.0 - float(household.trust) + float(count_calls(city, LEVY))), 0.0, EconomyBalance.CALL_HIDE_MOST)

# What the levy costs a family in trust: more each time within the year.
static func get_grudge(city: City, household: Household) -> float:
	return CommunityLevers.get_levy_grudge(household) * (1.0 + 0.5 * float(count_calls(city, LEVY)))

# The food a unit fetches: a little over the market's price.
static func get_price(city: City, good: String) -> float:
	return EconomyBalance.CALL_BUY_OVER * TownMarket.get_price(city, good) / maxf(0.01, TownMarket.get_price(city, "food"))

# The community's food beyond the days it keeps for the town.
static func get_purse(city: City) -> int:
	return maxi(0, TownLedger.get_community(city, "food") - int(ceil(get_eating(city) * float(EconomyBalance.CALL_BUY_KEEPS_DAYS))))

# --- The plan ---------------------------------------------------------------------------------------

# What an answer would bring: {"units", "by" ({family id: units}), "food" (what buying costs),
# "refuse" (families with goods to spare that give or sell nothing), "hide" ({family id: units hidden}),
# "cold" (families a levy leaves short of their own keep)}.
static func get_forecast(city: City, good: String, how: String) -> Dictionary:
	var offers: Dictionary = {}
	var refuse: Array[int] = []
	var hide: Dictionary = {}
	var ids: Array[int] = CommunityLevers.get_ids(city)
	for id: int in ids:
		var household: Household = city.get_household_by_id(id)
		var spare: int = get_spare(city, household, good)
		var units: int = 0
		match how:
			ASK:
				units = int(floor(float(spare) * get_giving(city, household)))
			BUY:
				units = int(floor(float(spare) * EconomyBalance.CALL_BUY_PART)) if household.trust > -2 else 0
			LEVY:
				var reach: float = maxf(0.0, float(TownLedger.get_share(household, good)) - 0.5 * float(get_keep(city, household, good)))
				var due: int = int(floor(reach * EconomyBalance.CALL_LEVY_PART))
				var hidden: int = int(round(float(due) * get_hiding(city, household)))
				if hidden > 0:
					hide[id] = hidden
				units = due - hidden
		if units > 0:
			offers[id] = units
		elif spare >= EconomyBalance.CALL_WORTH_ASKING:
			refuse.append(id)
	var offered: int = CommunityLevers.count(offers)
	var wanted: int = get_want(city, good)
	if how == BUY:
		# Food isn't bought with food.
		wanted = mini(wanted, int(floor(float(get_purse(city)) / get_price(city, good)))) if good != "food" else 0
	var units: int = mini(offered, wanted)
	var by: Dictionary = TownMarket.allocate_ids(offers, offered, units, ids) if units > 0 else {}
	var short: int = 0
	for id: int in by:
		var household: Household = city.get_household_by_id(id)
		if int(by[id]) > get_spare(city, household, good):
			short += 1
	return {"units": units, "by": by, "food": int(ceil(float(units) * get_price(city, good))) if how == BUY else 0, "refuse": refuse, "hide": hide, "cold": short}

# The good to raise a call about now, "" for none: the first the store has less than half of, that
# families hold, and that was not answered lately.
static func find(city: City) -> String:
	if not is_on(city) or city.households.size() < EconomyBalance.CALL_LEAST_FAMILIES:
		return ""
	for good: String in GOODS:
		if city.construction.day < int((city.common_calls.get("quiet", {}) as Dictionary).get(good, 0)):
			continue
		var want: int = get_want(city, good)
		if want >= maxi(EconomyBalance.CALL_WORTH_ASKING, TownLedger.get_community(city, good)) and get_held(city, good) >= maxi(want / 2, EconomyBalance.CALL_WORTH_ASKING):
			return good
	return ""

# --- The answer -------------------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	answer(city, str(option.get("good", "")), str(option.get("how", "")))

# Returns the units that came in.
static func answer(city: City, good: String, how: String) -> int:
	if not is_on(city) or not GOODS.has(good) or not (HOWS.has(how) or how == LEAVE):
		return 0
	var quiet: Dictionary = city.common_calls.get("quiet", {})
	if city.construction.day < int(quiet.get(good, 0)):
		return 0
	var plan: Dictionary = {} if how == LEAVE else get_forecast(city, good, how)
	if how != LEAVE and int(plan["units"]) <= 0 and how != ASK:
		return 0
	quiet[good] = city.construction.day + (EconomyBalance.CALL_LEAVE_DAYS if how == LEAVE else EconomyBalance.CALL_WAIT_DAYS)
	city.common_calls["quiet"] = quiet
	if how == LEAVE:
		return 0
	# Read before anything moves: the lines name what each family had.
	var lines: Array[String] = tell(city, good, how, plan)
	var paid: Dictionary = {}
	if how == BUY:
		var weights: Dictionary = {}
		for id: int in plan["by"]:
			if int(plan["by"][id]) > 0:
				weights[id] = float(plan["by"][id])
		paid = TownMarket.split_ids(int(plan["food"]), weights, CommunityLevers.get_ids(city))
	for id: int in plan["by"]:
		var units: int = int(plan["by"][id])
		if units <= 0:
			continue
		var household: Household = city.get_household_by_id(id)
		# The goods stay in the store; only whose they are changes (TownLedger).
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) - units)
		if how == BUY:
			TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + int(paid.get(id, 0)))
			city.social.adjust_trust(household, EconomyBalance.CALL_BUY_TRUST, "the community paid for its goods")
	if how == LEVY:
		for household: Household in city.households:
			if int((plan["by"] as Dictionary).get(household.id, 0)) > 0 or (plan["hide"] as Dictionary).has(household.id):
				city.social.adjust_trust(household, -get_grudge(city, household), "the community levied its goods")
	if how == ASK:
		var most: int = get_most(plan["by"])
		if most >= 0:
			city.social.adjust_standing(city.get_household_by_id(most), EconomyBalance.CALL_GIVER_STANDING)
		for id: int in plan["refuse"]:
			city.social.adjust_standing(city.get_household_by_id(id), -EconomyBalance.CALL_REFUSER_STANDING)
	var log: Array = (city.common_calls.get("log", []) as Array).filter(func(entry: Dictionary) -> bool: return city.construction.day - int(entry["day"]) < Calendar.DAYS_PER_YEAR)
	log.append({"day": city.construction.day, "good": good, "how": how, "units": int(plan["units"])})
	city.common_calls["log"] = log
	city.common_calls["news"] = {"day": city.construction.day, "lines": lines}
	YearTale.note_did(city, how)
	if how == LEVY:
		city.settlement.record("first_common_levy", "The leaders levied the families' own %s" % good)
	return int(plan["units"])

static func get_most(by: Dictionary) -> int:
	var most: int = -1
	for id: int in by:
		if int(by[id]) > 0 and (most < 0 or int(by[id]) > int(by[most]) or (int(by[id]) == int(by[most]) and id < most)):
			most = id
	return most

# --- What the player reads --------------------------------------------------------------------------

static func pick(lines: Array[String], city: City, id: int) -> String:
	return lines[absi(hash([city.tile, id, city.construction.day, "common call"])) % lines.size()]

static func tell(city: City, good: String, how: String, plan: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var gave: int = (plan["by"] as Dictionary).values().filter(func(units: int) -> bool: return units > 0).size()
	var from: String = "%d famil%s" % [gave, "y" if gave == 1 else "ies"]
	var most: int = get_most(plan["by"])
	match how:
		ASK:
			lines.append("%s gave %d %s to the common store." % [from, int(plan["units"]), good] if gave > 0 else "No family gave anything.")
			if most >= 0:
				lines.append("%s gave most, %d, and people noticed." % [city.get_household_label(most), int(plan["by"][most])])
		BUY:
			lines.append("%s sold the community %d %s for %d food." % [from, int(plan["units"]), good, int(plan["food"])])
		LEVY:
			lines.append("%d %s was taken from %s. They trust the leaders less." % [int(plan["units"]), good, from])
	var hidden: int = get_most(plan["hide"])
	if hidden >= 0:
		lines.append(pick(HIDING_LINES, city, hidden) % city.get_household_label(hidden))
	elif not (plan["refuse"] as Array).is_empty():
		var refuser: int = get_richest(city, plan["refuse"], good)
		lines.append((pick(REFUSAL_LINES, city, refuser) if how == ASK else "%s would not deal with the leaders at any price.") % city.get_household_label(refuser))
	return lines

static func get_richest(city: City, ids: Array, good: String) -> int:
	var richest: int = int(ids[0])
	for id: int in ids:
		if TownLedger.get_share(city.get_household_by_id(id), good) > TownLedger.get_share(city.get_household_by_id(richest), good):
			richest = id
	return richest

# What going without costs, in the town's own terms.
static func describe_stake(city: City, good: String) -> String:
	match good:
		"wood":
			for building: Building in city.buildings:
				if BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER and building.has_worker():
					var months: float = float(ToolOutlook.read(city)["cover_months"])
					return "%s makes the town's tools and can only use the common store's wood%s. When the tools go, the farms go with them." % [city.get_household_label(building.assigned_household_id), "; the tools in store last about %d month%s" % [floori(months), "" if floori(months) == 1 else "s"] if months < 36.0 else ""]
			return "Families without wood of their own warm their homes from the common store."
		"tools":
			return "The workplaces are mended from the common store. Unmended, they wear down and make less each month."
	var hungry: int = count_hungry(city)
	return "%d famil%s going hungry while others have food put by." % [hungry, "y is" if hungry == 1 else "ies are"]

static func describe_holders(city: City, good: String) -> String:
	var ids: Array[int] = CommunityLevers.get_ids(city)
	var first: int = get_richest(city, ids, good)
	return "Families hold %d %s in their own sheds; the common store has %d and needs about %d more. %s holds the most, %d." % [get_held(city, good), good, TownLedger.get_community(city, good), get_want(city, good), city.get_household_label(first), TownLedger.get_share(city.get_household_by_id(first), good)]

static func describe_forecast(city: City, good: String, how: String, plan: Dictionary) -> String:
	var givers: int = (plan["by"] as Dictionary).values().filter(func(units: int) -> bool: return units > 0).size()
	match how:
		ASK:
			var asked: int = count_calls(city, ASK)
			return "Asked, %d of %d families would give %d.%s" % [givers, city.households.size(), int(plan["units"]), " Asked %d time%s this year already, they give less." % [asked, "" if asked == 1 else "s"] if asked > 0 else ""]
		BUY:
			if int(plan["units"]) <= 0:
				return "The community has too little food of its own to buy any." if get_purse(city) < get_price(city, good) else "No family has any to sell."
			return "Bought, %d would cost %d of the community's %d food." % [int(plan["units"]), int(plan["food"]), TownLedger.get_community(city, "food")]
	var hiders: int = (plan["hide"] as Dictionary).size()
	return "Levied, %d would come in. It costs the trust of %d famil%s%s%s." % [int(plan["units"]), givers, "y" if givers == 1 else "ies", "; %d would hide some" % hiders if hiders > 0 else "", "; %d would go short themselves" % int(plan["cold"]) if int(plan["cold"]) > 0 else ""]

# Cards for Needs attention: {"title", "lines", "buttons", "alert"}; the call, or what the last one brought.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var news: Dictionary = city.common_calls.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "What the call brought in", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	var good: String = find(city)
	if good == "":
		return cards
	var lines: Array = [describe_holders(city, good), describe_stake(city, good)]
	var buttons: Array = []
	for how: String in HOWS:
		if how == BUY and good == "food":
			continue
		var plan: Dictionary = get_forecast(city, good, how)
		var forecast: String = describe_forecast(city, good, how, plan)
		if int(plan["units"]) > 0:
			buttons.append({"text": {ASK: "Ask for it", BUY: "Buy %d" % int(plan["units"]), LEVY: "Levy %d" % int(plan["units"])}[how], "action": {"action": "common_call", "good": good, "how": how}, "detail": forecast})
		else:
			lines.append(forecast)
	buttons.append({"text": "Leave it to the families", "detail": "Costs nothing. Not raised again for %d days." % EconomyBalance.CALL_LEAVE_DAYS, "action": {"action": "common_call", "good": good, "how": LEAVE}})
	cards.append({"title": {"wood": "The common store is %s; the families are not" % ("out of wood" if TownLedger.get_community(city, "wood") <= 0 else "short of wood"), "tools": "The common store is short of tools; the families are not", "food": "Some go hungry while others have food put by"}[good], "lines": lines, "buttons": buttons, "alert": good == "food"})
	return cards
