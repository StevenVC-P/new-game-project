class_name OwnNation
extends RefCounted

# A nation of the player's own (docs/COINS_AND_NATIONS.md, A nation of your own). While a town belongs to
# another crown the player rules nothing beyond it. A town grown strong enough can found a nation: a free
# town simply declares it, and one under a crown must hold off that crown's garrison first (TownFront). From then on
# every law NationPolicy and NationArms describe is the player's to set, a month's notice like any other crown's.
#
# - Laws please and offend: families feel each change by their values.
# - Each year the nation keeps the peace, settles open land beside it, or makes war on a neighbour. A war is won
#   or lost by WorldWars at the year's end, and fighters sent to it weigh far more than in a great crown's.
# - Land it holds pays the chest. It must also be held: neighbours come for it, and for the town itself.
#
# Kept in TownDefense.front: "own" ({id, name, region, year, metal}), "founding" (the metal chosen, until the
# month turns), "plans" ({"year:id": a foe's id, or SETTLE}), "neighbours" ([{id, name, might}]: how it compares with the nation before any fighters go), "open" (whether open
# land lies beside it), "lands" (regions held beyond the first), "region_name", "joined" (the year it
# last changed crowns), "seat" (the one of the
# player's towns that sets the laws and is paid for the land). City.nation["own"] is true under it.

const KEY: String = "own:"
# TownFront's "fell", for a town that has won its own nation.
const FREE: int = -2
const SETTLE: int = -1
const LAWS: Dictionary = {
	"weight": ["full", "light"], "mint": ["scarce", "steady", "plentiful"], "payment": ["any", "coin"], "duty": NationPolicy.DUTIES,
	"traders": ["free", "licensed"], "foreign": NationPolicy.FOREIGN_LAWS,
	"doctrine": ["border_watch", "shieldwall", "skirmish_raid", "heavy_steel", "siegecraft", "caravan_escort"],
	"arming": ["self_armed", "town_standard", "crown_steel"], "conduct": ["protected_trade", "ransom_treaty", "plunder"],
}
const LAW_NAMES: Dictionary = {"weight": "Coin weight", "mint": "Coin struck", "payment": "Payment", "duty": "Duty", "traders": "Traders", "foreign": "Foreign coin", "doctrine": "Doctrine", "arming": "Arms", "conduct": "Conduct of war"}

static func is_ruled(city: City) -> bool:
	return bool(city.nation.get("own", false))

static func is_seat(city: City) -> bool:
	return is_ruled(city) and bool(city.defense.front.get("seat", false))

# Each month (TownFront): one town is the seat, the founding one while the nation holds it, and the player's other
# towns under the nation live by its laws. Days are each town's own count.
static func share_laws(places: Array[Dictionary]) -> void:
	var ruled: Array[City] = []
	for place: Dictionary in places:
		(place["city"] as City).defense.front.erase("seat")
		if is_ruled(place["city"]):
			ruled.append(place["city"])
	if ruled.is_empty():
		return
	var seat: City = ruled[0]
	for city: City in ruled:
		if city.defense.front.has("own"):
			seat = city
			break
	seat.defense.front["seat"] = true
	NationMint.share(seat, ruled)
	var coming: Dictionary = seat.nation.get("coming", {})
	for city: City in ruled:
		if city == seat:
			continue
		var laws: Dictionary = NationPolicy.get_policy(seat)
		if NationPolicy.get_policy(city) != laws:
			feel_change(city, NationPolicy.get_policy(city), laws)
			city.nation["policy"] = laws.duplicate()
		if seat.nation.has("open_to"):
			city.nation["open_to"] = (seat.nation["open_to"] as Array).duplicate()
		city.nation["coming"] = {} if coming.is_empty() else {"policy": (coming["policy"] as Dictionary).duplicate(), "day": city.construction.day + int(coming["day"]) - seat.construction.day}

# --- Founding one --------------------------------------------------------------------------------------------

# Why the town can't found a nation now, "" when it can.
static func get_bar(city: City) -> String:
	var front: Dictionary = city.defense.front
	if front.is_empty() or is_ruled(city) or front.has("fell") or city.defense.is_band_coming():
		return "Not now."
	if LostWar.is_quartered(city):
		return "The soldiers of %s are quartered here since the last rising." % front[LostWar.KEY]["by"]
	var people: int = count_people(city)
	if people < EconomyBalance.OWN_NATION_PEOPLE:
		return "A nation needs %d people, in all your towns together; there are %d." % [EconomyBalance.OWN_NATION_PEOPLE, people]
	return ""

# Those who would be its people: everyone in the player's towns, as last counted at the month's turn (Realm).
static func count_people(city: City) -> int:
	return maxi(TownQuarters.get_town_people(city), int(city.realm.get("people", 0)))

# Declares it, with a coin of this metal. A crown whose land this is sends its garrison.
static func declare(city: City, metal: String) -> bool:
	if get_bar(city) != "" or not NationCoin.METALS.has(metal):
		return false
	city.defense.front["founding"] = metal
	if NationCoin.has_crown(city):
		TownFront.besiege(city, int(city.nation["id"]), str(city.nation["name"]), str(city.nation["character"]), true)
		city.defense.front["siege"]["founding"] = true
	else:
		city.defense.front["fell"] = FREE
	return true

# The kingdom a town that won free belongs to: the player's own if there is one already, else a new one.
static func found(world: WorldMapData, places: Array[Dictionary], city: City, year: int) -> int:
	var front: Dictionary = city.defense.front
	var metal: String = str(front.get("founding", NationCoin.METALS[0]))
	front.erase("founding")
	var known: Array[Dictionary] = TownFront.get_own_nations(places)
	if not known.is_empty():
		return int(known[0]["id"])
	front["own"] = {"id": world.kingdoms.size(), "name": "Free %s" % str(front["region_name"]).trim_prefix("The "), "region": int(front["region"]), "year": year, "metal": metal}
	add_kingdom(world, front["own"])
	city.settlement.record("nation_%d" % city.construction.day, "The town founded a nation of its own: %s" % front["own"]["name"])
	return int(front["own"]["id"])

# The world is built without it each time it is loaded.
static func add_kingdom(world: WorldMapData, own: Dictionary) -> void:
	if world.get_kingdom(int(own["id"])) != null:
		return
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = world.kingdoms.size()
	kingdom.key = KEY + str(own["metal"])
	kingdom.name = own["name"]
	kingdom.color = Color(0.86, 0.66, 0.16)
	kingdom.label_position = world.get_region(int(own["region"])).centroid
	world.kingdoms.append(kingdom)

static func is_own(kingdom: WorldMapData.Kingdom) -> bool:
	return kingdom != null and kingdom.key.begins_with(KEY)

static func is_own_id(state: Dictionary, kingdom_id: int) -> bool:
	return (state["facts"].get("founded", []) as Array).any(func(own: Dictionary) -> bool: return int(own["id"]) == kingdom_id)

# Its weight in a war before the fighters it sends.
static func get_bare_strength(state: Dictionary, kingdom_id: int, year: int) -> float:
	var help: int = int((state["facts"].get("help", {}) as Dictionary).get("%d:%d" % [year, kingdom_id], 0))
	return WorldWars.get_strength(state, kingdom_id, year) / (1.0 + EconomyBalance.OWN_HELP * float(help))

# How a war on this neighbour looks with this many fighters sent: the range WorldWars' luck leaves.
static func describe_odds(neighbour: Dictionary, fighters: int) -> String:
	var odds: float = (1.0 + EconomyBalance.OWN_HELP * float(fighters)) / float(neighbour["might"])
	if odds * (1.0 + EconomyBalance.WAR_FORTUNE) < EconomyBalance.WAR_WON_FROM:
		return "can't be won"
	if odds >= EconomyBalance.WAR_WON_FROM:
		return "looks well"
	return "could go either way" if odds >= 1.0 else "would take luck"

# Under its own crown: it keeps the laws it lived by until the player changes them.
static func take_office(city: City, laws: Dictionary) -> void:
	var policy: Dictionary = NationPolicy.NEUTRAL.duplicate()
	policy.merge(NationArms.NEUTRAL)
	for part: String in laws:
		if LAWS.has(part):
			policy[part] = laws[part]
	policy["foreign"] = "free"
	city.nation["own"] = true
	city.nation["event"] = NationPolicy.PEACE
	city.nation["policy"] = policy
	city.nation["coming"] = {}
	city.nation[NationMint.KEY] = NationMint.begin(policy)

# --- Its laws ------------------------------------------------------------------------------------------------

# The next value of a law, announced now and in force in a month with whatever else was changed.
static func change_law(city: City, part: String, steps: int = 1) -> bool:
	if not is_seat(city) or not LAWS.has(part):
		return false
	var now: Dictionary = NationPolicy.get_policy(city)
	var coming: Dictionary = city.nation.get("coming", {})
	var policy: Dictionary = (coming["policy"] if not coming.is_empty() else now).duplicate()
	var values: Array = LAWS[part]
	policy[part] = values[posmod(values.find(policy[part]) + steps, values.size())]
	city.nation["coming"] = {} if policy == now else {"policy": policy, "day": city.construction.day + EconomyBalance.NATION_NOTICE_DAYS}
	return true

# As a law comes into force (NationPolicy.advance_day): how families take it.
static func feel_change(city: City, before: Dictionary, after: Dictionary) -> void:
	for household: Household in city.households:
		var felt: int = 0
		for part: String in LAWS:
			if before.get(part) == after.get(part):
				continue
			var key: String = "%s:%s" % [part, after[part]] if part != "duty" else ("duty:up" if float(after["duty"]) > float(before["duty"]) else "duty:down")
			var minds: Dictionary = EconomyBalance.OWN_LAWS_FELT.get(key, {})
			for value: String in minds:
				felt += int(minds[value]) if HouseholdCharacter.get_strength(household, value) > 0 else 0
		household.contentment = clampi(household.contentment + signi(felt), 0, EconomyBalance.MAX_CONTENTMENT)

# --- Its years ------------------------------------------------------------------------------------------------

static func get_key(city: City) -> String:
	return "%d:%d" % [int(city.defense.front.get("year", 0)), int(city.nation["id"])]

# The land counts as the nation's in the world's wars from the year after (WorldWars), so nothing it set out to do
# before then would happen.
static func is_new(city: City) -> bool:
	return int(city.defense.front.get("joined", -1)) == int(city.defense.front.get("year", 0))

# This year's plan: a foe's id, SETTLE, or null for peace.
static func get_plan(city: City) -> Variant:
	return (city.defense.front.get("plans", {}) as Dictionary).get(get_key(city), null)

static func plan(city: City, what: String) -> bool:
	if not is_ruled(city) or is_new(city) or (what != "fighters" and not is_seat(city)):
		return false
	var front: Dictionary = city.defense.front
	var plans: Dictionary = front.get("plans", {})
	var now: Variant = get_plan(city)
	if now != null and int(now) == SETTLE:
		return false
	if what == "peace":
		plans.erase(get_key(city))
		if now != null:
			city.nation["foe"] = {}
	elif what == "settle":
		if not bool(front.get("open", false)) or not can_pay_settlers(city):
			return false
		for good: String in EconomyBalance.OWN_SETTLE_COST:
			city.remove_resource(good, int(EconomyBalance.OWN_SETTLE_COST[good]), "settled_land")
		plans[get_key(city)] = SETTLE
	elif what.begins_with("war:"):
		var foe: int = int(what.trim_prefix("war:"))
		# Not on a crown the nation has given its word to: that is broken first (ForeignAffairs.break_word).
		if ForeignAffairs.has_treaty(city, foe, ForeignAffairs.PEACE):
			return false
		if not (front.get("neighbours", []) as Array).any(func(one: Dictionary) -> bool: return int(one["id"]) == foe):
			return false
		if now == null:
			for household: Household in city.households:
				var felt: int = 0
				for value: String in EconomyBalance.OWN_WAR_FELT:
					felt += int(EconomyBalance.OWN_WAR_FELT[value]) if HouseholdCharacter.get_strength(household, value) > 0 else 0
				household.contentment = clampi(household.contentment + signi(felt), 0, EconomyBalance.MAX_CONTENTMENT)
		plans[get_key(city)] = foe
		for one: Dictionary in front["neighbours"]:
			if int(one["id"]) == foe:
				city.nation["foe"] = {"id": foe, "name": one["name"]}
	elif what == "fighters":
		return send_fighters(city)
	else:
		return false
	front["plans"] = plans
	return true

static func can_pay_settlers(city: City) -> bool:
	return EconomyBalance.OWN_SETTLE_COST.keys().all(func(good: String) -> bool: return TownLedger.get_community(city, good) >= int(EconomyBalance.OWN_SETTLE_COST[good]))

static func is_at_war(city: City) -> bool:
	var now: Variant = get_plan(city)
	return (now != null and int(now) >= 0) or not (city.nation.get("foe", {}) as Dictionary).is_empty()

# To the nation's own war, as a crown's summons would send them (NationArms).
static func send_fighters(city: City) -> bool:
	if not is_at_war(city) or not (city.nation.get("serving", []) as Array).is_empty():
		return false
	city.nation["summons"] = {"men": get_fighters(city), "day": city.construction.day}
	var sent: bool = NationArms.answer(city, NationArms.SEND)
	city.nation["summons"] = {}
	return sent

static func get_fighters(city: City) -> int:
	return clampi(roundi(float(city.households.size()) / 5.0), 1, EconomyBalance.NATION_LEVY_MOST)

# Each month (NationPolicy.advance_month): what its lands and its duty bring the chest, and the state it is in.
static func advance_month(city: City) -> void:
	var event: String = NationPolicy.get_event(city.nation, int(city.resources.get("migration_month_index", 0)) / 12)
	city.nation["event"] = NationPolicy.WAR if is_at_war(city) else (event if event != NationPolicy.WAR else NationPolicy.PEACE)
	var worth: float = get_income(city)
	if worth > 0.0:
		city.add_resource(NationCoin.COIN, NationCoin.to_coins(city, worth), "crown_income")
	NationMint.advance_month(city)

# A month's income, in food's worth: from each land held, and from duty on the trade passing through.
static func get_income(city: City) -> float:
	var policy: Dictionary = NationPolicy.get_policy(city)
	return EconomyBalance.OWN_LAND_INCOME * (float(city.defense.front.get("lands", 0)) if is_seat(city) else 0.0) + float(policy["duty"]) * EconomyBalance.OWN_DUTY_INCOME * float(city.get_total_population()) * (0.6 if policy["traders"] == "licensed" else 1.0) * pow(EconomyBalance.TREATY_INCOME, float((city.nation.get("open_to", []) as Array).size()))

# --- For the player -------------------------------------------------------------------------------------------

static func answer(city: City, change: Dictionary) -> void:
	if change.has("declare"):
		declare(city, str(change["declare"]))
	if change.has("law"):
		change_law(city, str(change["law"]), int(change.get("steps", 1)))
	if change.has("plan"):
		plan(city, str(change["plan"]))
	if change.has("recall"):
		NationMint.recall(city)

# The Community page's card, for a town that has a nation of its own or could.
static func get_card(city: City) -> Dictionary:
	var front: Dictionary = city.defense.front
	if front.is_empty() or not TownBattle.is_on(city):
		return {}
	if not is_ruled(city):
		var bar: String = get_bar(city)
		var lines: Array = ["A strong people may found a nation of their own, strike their own coin, set their own laws, and answer for their own wars.", "Under a crown, that means holding off its garrison first. Whatever comes of it, the crown will not forget." if NationCoin.has_crown(city) else "This land has no crown. No one can forbid it."]
		if bar != "":
			return {"kind": "card", "title": "A nation of your own", "lines": lines + [bar]}
		if NationCoin.has_crown(city):
			lines.append(TownFront.describe_rising(city))
		return {"kind": "card", "title": "A nation of your own", "lines": lines + ["Which metal will its coin be?"], "buttons": NationCoin.METALS.map(func(metal: String) -> Dictionary: return {"text": metal.capitalize(), "action": {"action": "train", "declare": metal}}), "columns": 3}
	var now: Variant = get_plan(city)
	var lands: int = int(front.get("lands", 0))
	var words: Array = ["It holds %s. The chest takes in about %s a month." % ["this land alone" if lands == 0 else "this land and %d more" % lands, NationCoin.name_amount(city, NationCoin.to_coins(city, get_income(city)) if get_income(city) > 0.0 else 0)]]
	var foe: Dictionary = city.nation.get("foe", {})
	words.append("This year it is at peace." if now == null and foe.is_empty() else ("This year its people are settling open land." if now != null and int(now) == SETTLE else "This year it is at war with %s. The year's end decides it." % foe.get("name", "its neighbour")))
	var buttons: Array = []
	if is_new(city):
		words.append("Its first year goes to setting itself up. From the next it can settle open land or go to war.")
	elif not is_seat(city):
		if is_at_war(city) and (city.nation.get("serving", []) as Array).is_empty():
			buttons.append({"text": "Send %d fighters" % get_fighters(city), "action": {"action": "train", "plan": "fighters"}})
	elif now == null or int(now) != SETTLE:
		for one: Dictionary in front.get("neighbours", []):
			if ForeignAffairs.has_treaty(city, int(one["id"]), ForeignAffairs.PEACE):
				words.append("You have given %s your word: no war." % one["name"])
				continue
			words.append("War on %s: with %d fighters sent it %s; without them it %s." % [one["name"], get_fighters(city), describe_odds(one, get_fighters(city)), describe_odds(one, 0)])
			buttons.append({"text": "War on %s" % one["name"], "toggle": true, "active": now != null and int(now) == int(one["id"]), "action": {"action": "train", "plan": "war:%d" % int(one["id"])}})
		if now != null:
			buttons.append({"text": "Call off the war", "action": {"action": "train", "plan": "peace"}})
		if bool(front.get("open", false)):
			if can_pay_settlers(city):
				buttons.append({"text": "Settle open land", "action": {"action": "train", "plan": "settle"}})
			else:
				words.append("Settling the open land beside it would take %s from the community." % TownDefense.list_loot(EconomyBalance.OWN_SETTLE_COST))
		if is_at_war(city) and (city.nation.get("serving", []) as Array).is_empty():
			buttons.append({"text": "Send %d fighters" % get_fighters(city), "action": {"action": "train", "plan": "fighters"}})
	return {"kind": "card", "title": str(city.nation["name"]), "tag": "your nation", "lines": words, "buttons": buttons, "columns": 1, "muted": ["Its laws are on the Trade page." if is_seat(city) else "Its laws and wars are decided in the town that is its seat."]}

# The Trade page's laws card, when they are the player's: a button steps each law on.
static func get_law_card(city: City) -> Dictionary:
	var coming: Dictionary = city.nation.get("coming", {})
	var policy: Dictionary = coming["policy"] if not coming.is_empty() else NationPolicy.get_policy(city)
	var steppers: Array = LAWS.keys().map(func(part: String) -> Dictionary: return {"label": LAW_NAMES[part], "value": "%d%%" % roundi(float(policy[part]) * 100.0) if part == "duty" else str(policy[part]).replace("_", " "), "choice": true, "less": {"action": "train", "law": part, "steps": -1}, "more": {"action": "train", "law": part, "steps": 1}})
	return {"kind": "card", "title": "Your nation's laws", "tag": "yours to set", "lines": NationPolicy.get_lines(NationPolicy.get_policy(city)), "steppers": steppers, "muted": ["Changes are announced, and hold from %d days after the last one." % EconomyBalance.NATION_NOTICE_DAYS, "Families welcome or resent each change by their values."]}
