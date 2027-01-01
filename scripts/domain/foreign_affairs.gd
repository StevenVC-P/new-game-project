class_name ForeignAffairs
extends RefCounted

# What other nations think of the player's own, and the word given between them (docs/REALM.md, R4). Once a town has
# founded a nation (OwnNation), the crowns beside it and those it trades with each hold it in some regard, 0 to 100,
# moved every month for reasons the page lists: its laws, its trade, its wars, and whether it keeps its word.
#
# - An envoy is a family, away from its work for the journey. A crown listens to people it understands: a trading
#   nation to a worldly family, a grasping one to a proud one. The card says beforehand how it looks.
# - Three treaties, five years each. Trade: half the duty both ways, and their crown's own goods opened. Peace:
#   neither makes war on the other. Alliance, on top of peace: each comes to the other's defence, and calls for it.
# - Crowns ask things of the player too: grain in a bad year, fighters for a common war, coin from the weak, a lower
#   duty. Silence is a refusal.
# - A word broken is remembered by every crown, and by families who care for honour.
# - A crown that thinks badly enough of the nation makes its next war there.
#
# Kept in the seat's TownDefense.front as plain values: "crowns" ({id: the nation as NationCoin.describe has it, with
# "regard", "terms", "treaties" ({kind: its last year}), "days" to it, "ask", "asked" (the year), "fights"}),
# "broken" (the years a word was broken), "abroad" (the envoy away), "draft" (what the player is putting together),
# "foreign_news" (the last few, newest first); and for WorldWars "pacts" ({"year:own:other": PEACE or ALLIANCE}) and "grudges" ({"year:crown": the
# nation it means to fight}), written as each year begins, so the years behind always replay the same.
# City.nation["open_to"]: the crowns whose towns trade under a treaty, in every town the nation rules.

const KEY: String = "foreign_affairs"
const TRADE: String = "trade"
const PEACE: String = "peace"
const ALLIANCE: String = "alliance"
const GIFT: String = "gift"
# A child of a family here in its ruling house (CrownMarriage), where the world's crowns have rulers.
const MARRIAGE: String = "marriage"
const KINDS: Array[String] = [TRADE, PEACE, ALLIANCE, MARRIAGE]
const NAMES: Dictionary = {TRADE: "Trading treaty", PEACE: "Peace", ALLIANCE: "Alliance", MARRIAGE: "Marriage"}
const OFFERS: Dictionary = {TRADE: "Offer a trading treaty", PEACE: "Offer five years' peace", ALLIANCE: "Offer an alliance", MARRIAGE: "Offer a marriage", GIFT: "Send greetings"}
const TERMS: Dictionary = {
	TRADE: "Half the duty both ways, and what their crown keeps to itself is opened to you. Your chest takes less at the border.",
	PEACE: "Neither makes war on the other.",
	ALLIANCE: "Each comes to the other's defence. They will call for your fighters when they are at war.",
	MARRIAGE: "A grown child of the envoy's family marries into the ruling house, and doesn't come back. There is peace while this ruler lives. After, your blood is at that court, and if the house ever dies out you may inherit.",
	GIFT: "Nothing is asked. They will think better of you.",
}
const FOOD: String = "food"
const FIGHTERS: String = "fighters"
const TRIBUTE: String = "tribute"
const DUTY: String = "duty"

# What each kind of crown likes and dislikes in the nation's laws, a month, and how it says so.
const TASTES: Dictionary = {
	"trading": {"duty:low": 0.6, "duty:high": -1.0, "traders:licensed": -0.5, "foreign:barred": -1.0, "conduct:protected_trade": 0.4, "conduct:plunder": -0.6},
	"hard_money": {"weight:full": 0.6, "weight:light": -1.2, "mint:plentiful": -0.5, "foreign:barred": -0.4, "duty:high": -0.4},
	"grasping": {"arming:crown_steel": 0.4, "doctrine:heavy_steel": 0.4, "duty:high": -0.6, "conduct:ransom_treaty": 0.3},
	"guarded": {"doctrine:border_watch": 0.6, "doctrine:siegecraft": -0.8, "conduct:plunder": -1.0, "conduct:protected_trade": 0.3, "duty:high": -0.3},
}
const TASTE_WORDS: Dictionary = {
	"duty:low": "your duty is low", "duty:high": "your duty is high", "traders:licensed": "you make their traders buy licences", "foreign:barred": "you bar their coin",
	"conduct:protected_trade": "you leave traders alone in war", "conduct:plunder": "you plunder in war", "conduct:ransom_treaty": "you ransom prisoners",
	"weight:full": "your coin is honest", "weight:light": "your coin is light", "mint:plentiful": "you strike too much coin",
	"arming:crown_steel": "you arm your people well", "doctrine:heavy_steel": "they respect your heavy arms", "doctrine:border_watch": "you watch your own border and no one else's", "doctrine:siegecraft": "you train to take towns",
}
# Whom each kind of crown listens to, by what the envoy holds dear.
const LISTENS_TO: Dictionary = {
	"trading": {"cosmopolitan": 3, "fair_dealers": 3, "negotiation": 3, "coin_minded": 2, "insular": -4, "honesty": 1},
	"hard_money": {"hard_money": 4, "honesty": 3, "thrifty": 2, "negotiation": 1, "lavish": -4},
	"grasping": {"proud": 3, "martial": 3, "conquerors": 3, "hierarchical": 2, "peaceable": -4},
	"guarded": {"honor_bound": 4, "peaceable": 3, "honesty": 2, "lawful": 2, "conquerors": -5},
}

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and bool(city.product_lines.get(KEY, false)) and OwnNation.is_seat(city) and NationCoin.is_on(city)

static func get_crowns(city: City) -> Dictionary:
	return city.defense.front.get("crowns", {})

static func get_crown(city: City, id: int) -> Dictionary:
	return get_crowns(city).get(str(id), {})

static func get_year(city: City) -> int:
	return int(city.defense.front.get("year", 0))

static func get_regard(crown: Dictionary) -> float:
	return float(crown.get("regard", 0.0))

static func describe_regard(crown: Dictionary) -> String:
	var regard: float = get_regard(crown)
	if regard >= EconomyBalance.CROWN_FRIENDLY:
		return "friendly"
	if regard >= 45.0:
		return "civil"
	return "cool" if regard >= EconomyBalance.CROWN_COLD else ("cold" if regard >= EconomyBalance.CROWN_GRUDGE else "hostile")

static func change_regard(crown: Dictionary, by: float) -> void:
	crown["regard"] = clampf(get_regard(crown) + by, 0.0, 100.0)

static func has_treaty(city: City, id: int, kind: String) -> bool:
	return int((get_crown(city, id).get("treaties", {}) as Dictionary).get(kind, -1)) >= get_year(city)

static func has_any_treaty(city: City, id: int) -> bool:
	return KINDS.any(func(kind: String) -> bool: return has_treaty(city, id, kind))

static func is_fighting(city: City, id: int) -> bool:
	var plan: Variant = OwnNation.get_plan(city)
	return (plan != null and int(plan) == id) or int((city.nation.get("foe", {}) as Dictionary).get("id", -1)) == id

static func get_broken(city: City) -> int:
	var today: int = get_year(city)
	return (city.defense.front.get("broken", []) as Array).filter(func(year: Variant) -> bool: return today - int(year) < EconomyBalance.TREATY_YEARS * 2).size()

# The last few things heard, newest first.
static func tell(city: City, news: String) -> void:
	city.defense.front["foreign_news"] = ([news] + (city.defense.front.get("foreign_news", []) as Array)).slice(0, EconomyBalance.FOREIGN_NEWS_KEPT)

# --- The year ----------------------------------------------------------------------------------------------------------

# As a year begins, before its wars are worked out (TownFront.advance_month): the treaties that hold in it and the
# grudges carried into it are written down for WorldWars. A crown that has come to hate the nation ends its treaties.
static func open_year(city: City, year: int) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	var own: int = int(city.nation["id"])
	if not front.has("pacts"):
		front["pacts"] = {}
		front["grudges"] = {}
	for key: String in get_crowns(city):
		var crown: Dictionary = get_crowns(city)[key]
		var ended: Array[String] = []
		# A marriage ends with the ruler, before the new one chooses whom to fight.
		if CrownMarriage.is_married(crown) and int(crown["treaties"][MARRIAGE]) <= year:
			CrownMarriage.end(city, crown)
		for kind: String in KINDS:
			if not crown["treaties"].has(kind):
				continue
			if get_regard(crown) < EconomyBalance.CROWN_GRUDGE or int(crown["treaties"][kind]) < year:
				crown["treaties"].erase(kind)
				ended.append(str(NAMES[kind]).to_lower())
		if not ended.is_empty():
			tell(city, "%s has ended its treaty with you (%s): it thinks too badly of you." % [crown["name"], ", ".join(ended)] if get_regard(crown) < EconomyBalance.CROWN_GRUDGE else "Your treaty with %s has run out (%s). An envoy could renew it." % [crown["name"], ", ".join(ended)])
		if crown["treaties"].has(ALLIANCE):
			front["pacts"]["%d:%d:%d" % [year, own, int(crown["id"])]] = ALLIANCE
		elif crown["treaties"].has(PEACE):
			front["pacts"]["%d:%d:%d" % [year, own, int(crown["id"])]] = PEACE
		elif get_regard(crown) < EconomyBalance.CROWN_GRUDGE:
			front["grudges"]["%d:%d" % [year, int(crown["id"])]] = own
	open_trade(city)

# Once the year's map and wars are known (TownFront.turn): the crowns it touches or trades with, and whom each fights.
static func meet(city: City, world: WorldMapData, foes: Dictionary, state: Dictionary = {}) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	if not front.has("crowns"):
		front["crowns"] = {}
	var ids: Array[int] = []
	for known: Dictionary in (front.get("neighbours", []) as Array) + ForeignCoin.get_nations(city):
		if not ids.has(int(known["id"])) and int(known["id"]) != int(city.nation["id"]):
			ids.append(int(known["id"]))
	for id: int in ids:
		var kingdom: WorldMapData.Kingdom = world.get_kingdom(id)
		if kingdom != null and get_crown(city, id).is_empty():
			var crown: Dictionary = NationCoin.describe(world.world_seed, kingdom)
			crown["character"] = NationPolicy.get_character(crown)
			crown["regard"] = float(EconomyBalance.CROWN_REGARD_START[crown["character"]])
			crown.merge({"terms": [], "treaties": {}, "days": EconomyBalance.ENVOY_DAYS_UNKNOWN, "ask": {}, "asked": -1, "fights": ""})
			front["crowns"][str(id)] = crown
	# In one order, met or loaded.
	(front["crowns"] as Dictionary).sort()
	for key: String in get_crowns(city):
		var crown: Dictionary = get_crowns(city)[key]
		var foe: WorldMapData.Kingdom = world.get_kingdom(int(foes.get(int(crown["id"]), -1)))
		crown["fights"] = "" if foe == null else foe.name
		crown["borders"] = (front.get("neighbours", []) as Array).any(func(one: Dictionary) -> bool: return int(one["id"]) == int(crown["id"]))
		CrownMarriage.note_ruler(city, crown, world, state)
		for town: Dictionary in NationTrade.get_towns(city):
			if str(town.get("coin", "")) == ForeignCoin.PREFIX + key:
				crown["days"] = mini(EconomyBalance.ENVOY_DAYS_UNKNOWN, int(town["days"]))

# Which crowns' towns trade under a treaty, told to every town of the nation (OwnNation.share_laws does the others).
static func open_trade(city: City) -> void:
	var open: Array = []
	for key: String in get_crowns(city):
		if has_treaty(city, int(key), TRADE):
			open.append(int(key))
	city.nation["open_to"] = open

# A trading treaty opens the crown's own great market, its capital, however far (TownFront, each month). It stays on
# the list when the treaty ends, shut (NationTrade.get_ban): carts and offers point to towns by their place in it.
static func open_markets(city: City, world: WorldMapData, position: Vector2) -> void:
	if not is_on(city) or world == null or not city.nation.has("towns"):
		return
	for id: Variant in city.nation.get("open_to", []):
		var kingdom: WorldMapData.Kingdom = world.get_kingdom(int(id))
		var capital: WorldMapData.Settlement = null if kingdom == null else world.get_settlement(kingdom.capital_settlement_id)
		if capital == null or NationTrade.get_towns(city).any(func(town: Dictionary) -> bool: return int(town["id"]) == capital.id):
			continue
		var good: String = ForeignCoin.PREFIX + str(int(id))
		if ForeignCoin.get_nation(city, good).is_empty():
			var nation: Dictionary = ForeignCoin.describe_nation(world, kingdom)
			city.nation["abroad"].append(nation)
			city.market_prices[good] = nation["value"]
		var town: Dictionary = NationTrade.describe_town(capital, world.wrapped_distance(position, capital.position))
		town["coin"] = good
		town["market"] = true
		city.nation["towns"].append(town)
		TradeLands.mark(city, world)
		PeopleWants.mark(city, world)
		tell(city, "%s, the great market of %s, is open to your carts." % [capital.name, kingdom.name])

static func is_open_to(city: City, town: Dictionary) -> bool:
	return city.nation.has("open_to") and town.has("coin") and (city.nation["open_to"] as Array).has(int(str(town["coin"]).trim_prefix(ForeignCoin.PREFIX)))

# --- The month ---------------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var month: int = int(city.resources.get("migration_month_index", 0))
	for key: String in get_crowns(city):
		var crown: Dictionary = get_crowns(city)[key]
		crown["terms"] = weigh(city, crown)
		change_regard(crown, FamilyInitiative.sum(crown["terms"]))
		if month % 12 == NationPolicy.roll(crown, "asks", 12) and int(crown["asked"]) < get_year(city):
			ask(city, crown)

static func get_duty_word(duty: float) -> String:
	return "duty:low" if duty <= 0.05 else ("duty:high" if duty >= 0.2 else "")

# What a month does to a crown's regard, by reason.
static func weigh(city: City, crown: Dictionary) -> Array:
	var terms: Array = []
	var id: int = int(crown["id"])
	var laws: Dictionary = NationPolicy.get_policy(city)
	var tastes: Dictionary = TASTES[crown["character"]]
	# In the order of the tastes: a loaded game holds its laws in another order than one played on.
	for word: String in tastes:
		var part: String = word.get_slice(":", 0)
		if word == (get_duty_word(float(laws["duty"])) if part == "duty" else "%s:%s" % [part, laws.get(part, "")]):
			FamilyInitiative.add(terms, float(tastes[word]), TASTE_WORDS[word])
	var dealt: int = int(ForeignCoin.get_nation(city, ForeignCoin.PREFIX + str(id)).get("dealt", -1))
	if dealt >= 0 and city.construction.day - dealt < Calendar.DAYS_PER_YEAR:
		FamilyInitiative.add(terms, EconomyBalance.CROWN_TRADE_FELT, "your carts come and go")
	if has_any_treaty(city, id):
		FamilyInitiative.add(terms, EconomyBalance.CROWN_TREATY_FELT, "you have kept your word to it")
	if crown.has("blood"):
		FamilyInitiative.add(terms, EconomyBalance.MATCH_BLOOD_FELT, "%s blood is at its court" % crown["blood"])
	if not (crown.get("wants", []) as Array).is_empty():
		FamilyInitiative.add(terms, -EconomyBalance.CROWN_WANTS_FELT, "you hold %s, which it wants" % crown["wants"][0])
	var broken: int = get_broken(city)
	if broken > 0:
		FamilyInitiative.add(terms, -EconomyBalance.CROWN_BROKEN_FELT * float(broken), "you have broken your word before")
	var plan: Variant = OwnNation.get_plan(city)
	if is_fighting(city, id):
		FamilyInitiative.add(terms, -EconomyBalance.CROWN_WAR_FELT, "you are at war with it")
	elif plan != null and int(plan) >= 0 and crown["character"] in [NationPolicy.GUARDED, NationPolicy.TRADING]:
		FamilyInitiative.add(terms, -1.0, "you make war on your neighbours")
	var lands: int = int(city.defense.front.get("lands", 0))
	if lands > 0:
		FamilyInitiative.add(terms, -minf(EconomyBalance.CROWN_LANDS_MOST, EconomyBalance.CROWN_LANDS_FELT * float(lands)), "your borders keep growing")
	if crown["character"] == NationPolicy.GRASPING:
		var might: float = get_might(city, id)
		if might > 0.0 and might < 0.9:
			FamilyInitiative.add(terms, 0.6, "it fears you")
		elif might > 1.4:
			FamilyInitiative.add(terms, -0.6, "you look easy to beat")
	var fading: float = (float(EconomyBalance.CROWN_REGARD_START[crown["character"]]) - get_regard(crown)) * EconomyBalance.CROWN_FADES
	if absf(fading) >= 0.05:
		FamilyInitiative.add(terms, fading, "old quarrels fade" if fading > 0.0 else "old kindness fades")
	return terms

# How strong it is beside the nation, 0 when they share no border (TownFront.turn).
static func get_might(city: City, id: int) -> float:
	for one: Dictionary in city.defense.front.get("neighbours", []):
		if int(one["id"]) == id:
			return float(one["might"])
	return 0.0

# --- An envoy ----------------------------------------------------------------------------------------------------------

# How well a crown takes to this family, about -12 to 12.
static func get_fit(household: Household, character: String) -> float:
	var fit: float = 1.5 * float(HouseholdCharacter.get_axis(household, HouseholdCharacter.SOCIABILITY))
	for value: String in LISTENS_TO[character]:
		fit += 0.5 * float(LISTENS_TO[character][value]) * float(HouseholdCharacter.get_strength(household, value))
	return clampf(fit, -EconomyBalance.ENVOY_FIT_MOST, EconomyBalance.ENVOY_FIT_MOST)

# Families that can spare someone, those it would listen to first.
static func get_candidates(city: City, crown: Dictionary, what: String = GIFT) -> Array[Household]:
	var weddings: bool = what == MARRIAGE
	var able: Array[Household] = city.households.filter(func(h: Household) -> bool: return (not weddings or CrownMarriage.can_send(h)) and h.get_fit_adults() + h.adult_children >= 2 and not WarWounds.is_away(h) and h.id != int(city.steward.get("id", -1)) and not city.defense.called_household_ids.has(h.id))
	able.sort_custom(func(a: Household, b: Household) -> bool:
		var fit_a: float = get_fit(a, crown["character"]) + (CrownMarriage.get_standing(city, a) if weddings else 0.0)
		var fit_b: float = get_fit(b, crown["character"]) + (CrownMarriage.get_standing(city, b) if weddings else 0.0)
		return a.id < b.id if is_equal_approx(fit_a, fit_b) else fit_a > fit_b)
	return able.slice(0, EconomyBalance.ENVOY_CANDIDATES)

static func get_gift_worth(city: City, size: int) -> int:
	return NationCoin.to_coins(city, float(EconomyBalance.ENVOY_GIFTS[size])) if size > 0 else 0

# How far over the line an offer stands: above 0 it is taken, but for luck.
static func get_margin(city: City, crown: Dictionary, what: String, household: Household, gift: int) -> float:
	return get_regard(crown) + get_fit(household, crown["character"]) + float(EconomyBalance.ENVOY_GIFT_FELT[gift]) + float((EconomyBalance.CROWN_LEANS[crown["character"]] as Dictionary).get(what, 0.0)) + (CrownMarriage.get_standing(city, household) if what == MARRIAGE else 0.0) - float(EconomyBalance.TREATY_NEEDS[what])

static func describe_margin(margin: float) -> String:
	if margin >= EconomyBalance.ENVOY_LUCK:
		return "They will agree."
	if margin <= -EconomyBalance.ENVOY_LUCK:
		return "They won't agree%s." % (", by a long way" if margin <= -20.0 else " as things stand")
	return "It could go either way."

# Why this can't be asked of a crown now, "" when it can.
static func get_bar(city: City, id: int, what: String) -> String:
	if not (city.defense.front.get("abroad", {}) as Dictionary).is_empty():
		return "Your envoy is away."
	if is_fighting(city, id):
		return "You are at war. The year's end decides that first."
	if what != GIFT and has_treaty(city, id, what) and int(get_crown(city, id)["treaties"][what]) > get_year(city):
		return "It stands already."
	if what == ALLIANCE and not has_treaty(city, id, PEACE):
		return "Peace comes first."
	if what == MARRIAGE:
		if not CrownMarriage.is_known(get_crown(city, id)):
			return "No one knows who rules there."
		if get_candidates(city, get_crown(city, id), what).is_empty():
			return "No family has a grown child to send."
	return ""

static func send(city: City, id: int, what: String, family: int, gift: int) -> bool:
	var crown: Dictionary = get_crown(city, id)
	var household: Household = city.get_household_by_id(family)
	if not is_on(city) or crown.is_empty() or household == null or not OFFERS.has(what) or get_bar(city, id, what) != "" or WarWounds.is_away(household) or (what == MARRIAGE and not CrownMarriage.can_send(household)):
		return false
	var coins: int = get_gift_worth(city, gift)
	if TownLedger.get_community(city, NationCoin.COIN) < coins:
		return false
	if coins > 0:
		city.remove_resource(NationCoin.COIN, coins, "envoy_gift")
	var days: int = get_days(crown)
	WarWounds.send_away(household, days)
	city.update_worker_counts()
	city.defense.front["abroad"] = {"family": family, "to": id, "what": what, "gift": gift, "back": city.construction.day + days}
	city.defense.front["draft"] = {}
	return true

static func get_days(crown: Dictionary) -> int:
	return 2 * int(crown["days"]) + EconomyBalance.ENVOY_STAYS

static func advance_day(city: City) -> void:
	if not city.defense.front.has("crowns") or not is_on(city):
		return
	var today: int = city.construction.day
	var away: Dictionary = city.defense.front.get("abroad", {})
	if not away.is_empty() and today >= int(away["back"]):
		city.defense.front["abroad"] = {}
		come_home(city, away)
	for key: String in get_crowns(city):
		var asked: Dictionary = get_crowns(city)[key]["ask"]
		if not asked.is_empty() and today >= int(asked["day"]):
			answer_ask(city, int(key), false)

# Back with an answer.
static func come_home(city: City, away: Dictionary) -> void:
	var crown: Dictionary = get_crown(city, int(away["to"]))
	var household: Household = city.get_household_by_id(int(away["family"]))
	if crown.is_empty() or household == null:
		tell(city, "Your envoy never came home.")
		return
	var what: String = away["what"]
	var label: String = FamilyNames.get_full(city, household)
	var margin: float = 0.0 if what == GIFT else get_margin(city, crown, what, household, int(away["gift"]))
	change_regard(crown, EconomyBalance.ENVOY_VISIT_FELT + float(EconomyBalance.ENVOY_GIFT_FELT[int(away["gift"])]) * 0.5)
	if what == GIFT:
		tell(city, "%s is home from %s, where you are thought of a little better." % [label, crown["name"]])
		return
	if is_fighting(city, int(crown["id"])):
		tell(city, "%s is home from %s. War came first, and no one would hear of a treaty." % [label, crown["name"]])
		return
	var luck: float = (float(NationPolicy.roll(crown, ["envoy", int(away["back"]), int(away["family"])], 201)) / 100.0 - 1.0) * EconomyBalance.ENVOY_LUCK
	if margin + luck < 0.0:
		var why: Array[String] = FamilyInitiative.get_reasons(crown["terms"], false, 2)
		tell(city, "%s is home from %s without a treaty. %s" % [label, crown["name"], "It holds against you that " + " and that ".join(why) + "." if not why.is_empty() else "It doesn't know you well enough yet."])
		return
	if what == MARRIAGE:
		CrownMarriage.wed(city, crown, household)
		return
	crown["treaties"][what] = get_year(city) + EconomyBalance.TREATY_YEARS
	if what == ALLIANCE:
		crown["treaties"][PEACE] = maxi(int(crown["treaties"].get(PEACE, 0)), int(crown["treaties"][what]))
	open_trade(city)
	household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
	city.settlement.record("treaty_%s_%d" % [what, city.construction.day], "%s brought home a treaty with %s: %s" % [label, crown["name"], str(NAMES[what]).to_lower()])
	tell(city, "%s brought home a treaty with %s: %s%s." % [label, crown["name"], str(NAMES[what]).to_lower(), ", from the turn of the year" if what != TRADE else ""])

# The player's own word broken: every treaty with that crown at once.
static func break_word(city: City, id: int) -> bool:
	if not is_on(city) or not has_any_treaty(city, id):
		return false
	var crown: Dictionary = get_crown(city, id)
	crown["treaties"] = {}
	if not city.defense.front.has("broken"):
		city.defense.front["broken"] = []
	city.defense.front["broken"].append(get_year(city))
	for key: String in get_crowns(city):
		change_regard(get_crowns(city)[key], -(EconomyBalance.BROKEN_TO_THEM if key == str(id) else EconomyBalance.BROKEN_TO_OTHERS))
	for household: Household in city.households:
		if EconomyBalance.BROKEN_WORD_FELT.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0):
			household.contentment = maxi(0, household.contentment - 1)
	open_trade(city)
	for key: String in get_crowns(city):
		get_crowns(city)[key]["terms"] = weigh(city, get_crowns(city)[key])
	city.settlement.record("broke_word_%d" % city.construction.day, "The nation broke its word to %s" % crown["name"])
	tell(city, "You have broken your word to %s. Every crown has heard of it." % crown["name"])
	return true

# --- What they ask -----------------------------------------------------------------------------------------------------

# Once a year at most, in its own month: the first of these that applies.
static func ask(city: City, crown: Dictionary) -> void:
	var id: int = int(crown["id"])
	if is_fighting(city, id):
		return
	var event: String = NationPolicy.get_event(crown, get_year(city))
	var month_food: float = float(city.get_food_consumption_for_population(city.get_total_population()) * Calendar.DAYS_PER_MONTH)
	var wanted: Dictionary = {}
	if has_treaty(city, id, ALLIANCE) and str(crown["fights"]) != "" and not choose_fighters(city, 1).is_empty():
		wanted = {"kind": FIGHTERS, "amount": OwnNation.get_fighters(city)}
	elif event == NationPolicy.POOR_HARVEST:
		wanted = {"kind": FOOD, "amount": roundi(month_food * EconomyBalance.CROWN_ASKS_FOOD)}
	elif crown["character"] == NationPolicy.GRASPING and get_might(city, id) > 1.0 and not has_any_treaty(city, id):
		wanted = {"kind": TRIBUTE, "amount": NationCoin.to_coins(city, month_food * EconomyBalance.CROWN_ASKS_TRIBUTE)}
	elif crown["character"] == NationPolicy.TRADING and float(NationPolicy.get_policy(city)["duty"]) >= 0.2:
		wanted = {"kind": DUTY, "amount": 0}
	if wanted.is_empty():
		return
	wanted["day"] = city.construction.day + EconomyBalance.NATION_NOTICE_DAYS
	crown["ask"] = wanted
	crown["asked"] = get_year(city)
	city.decisions_opened += 1

static func describe_ask(city: City, crown: Dictionary) -> Array[String]:
	var wanted: Dictionary = crown["ask"]
	var lines: Array[String] = []
	match wanted["kind"]:
		FOOD:
			lines.append("%s has had a poor harvest and asks for %d food. The community holds %d." % [crown["name"], int(wanted["amount"]), TownLedger.get_community(city, "food")])
			lines.append("Hunger is remembered, and so is help.")
		FIGHTERS:
			lines.append("%s, your ally, is at war with %s and calls for %d fighters, for %d days." % [crown["name"], crown["fights"], int(wanted["amount"]), EconomyBalance.NATION_SERVICE_DAYS])
			lines.append("To refuse is to break the alliance.")
		TRIBUTE:
			lines.append("%s wants %s, and hints at what may happen without it." % [crown["name"], NationCoin.name_amount(city, int(wanted["amount"]))])
			lines.append("It is stronger than you. A crown that has been paid once may ask again.")
		DUTY:
			lines.append("%s complains of your duty of %d%%, and asks you to bring it to 5%%." % [crown["name"], roundi(100.0 * float(NationPolicy.get_policy(city)["duty"]))])
	lines.append("It wants an answer within %d days." % maxi(0, int(wanted["day"]) - city.construction.day))
	return lines

# Who would go to an ally's war, as a crown's summons would choose them (NationArms); no one while others are away.
static func choose_fighters(city: City, men: int) -> Array[int]:
	var none: Array[int] = []
	if not (city.nation.get("serving", []) as Array).is_empty():
		return none
	var summons: Dictionary = city.nation.get("summons", {})
	city.nation["summons"] = {"men": men}
	var ids: Array[int] = NationArms.choose(city)
	city.nation["summons"] = summons
	return ids

static func can_grant(city: City, crown: Dictionary) -> bool:
	var wanted: Dictionary = crown["ask"]
	match wanted.get("kind", ""):
		FOOD:
			return TownLedger.get_community(city, "food") >= int(wanted["amount"])
		TRIBUTE:
			return TownLedger.get_community(city, NationCoin.COIN) >= int(wanted["amount"])
		FIGHTERS:
			return not choose_fighters(city, int(wanted["amount"])).is_empty()
	return wanted.has("kind")

static func answer_ask(city: City, id: int, yes: bool) -> bool:
	var crown: Dictionary = get_crown(city, id)
	var wanted: Dictionary = crown.get("ask", {})
	if wanted.is_empty() or (yes and not can_grant(city, crown)):
		return false
	var kind: String = wanted["kind"]
	crown["ask"] = {}
	if not yes:
		if kind == FIGHTERS:
			break_word(city, id)
			return true
		change_regard(crown, -float(EconomyBalance.CROWN_REFUSED_FELT[kind]))
		tell(city, ("%s has had its answer: no." if city.construction.day < int(wanted["day"]) else "%s waited for an answer, and took your silence for a no.") % crown["name"])
		return true
	match kind:
		FOOD:
			city.remove_resource("food", int(wanted["amount"]), "sent_abroad")
		TRIBUTE:
			city.remove_resource(NationCoin.COIN, int(wanted["amount"]), "tribute")
		DUTY:
			lower_duty(city)
		FIGHTERS:
			var ids: Array[int] = choose_fighters(city, int(wanted["amount"]))
			NationArms.send(city, ids)
			var key: String = "%d:%d" % [get_year(city), id]
			city.defense.front["help"][key] = int((city.defense.front["help"] as Dictionary).get(key, 0)) + ids.size()
	change_regard(crown, float(EconomyBalance.CROWN_GRANTED_FELT[kind]))
	tell(city, {FOOD: "Your grain is on its way to %s.", TRIBUTE: "%s has its coin.", DUTY: "%s is pleased. Your duty comes down in a month.", FIGHTERS: "Your fighters have gone to stand beside %s."}[kind] % crown["name"])
	return true

static func lower_duty(city: City) -> void:
	var coming: Dictionary = city.nation.get("coming", {})
	var policy: Dictionary = (coming["policy"] if not coming.is_empty() else NationPolicy.get_policy(city)).duplicate()
	policy["duty"] = 0.05
	city.nation["coming"] = {"policy": policy, "day": city.construction.day + EconomyBalance.NATION_NOTICE_DAYS}

# --- For the player ----------------------------------------------------------------------------------------------------

static func button(text: String, what: Dictionary) -> Dictionary:
	what["action"] = "foreign"
	return {"text": text, "action": what}

# {"do": "draft", "to", "what"} opens an offer; {"do": "family", "id"} and {"do": "gift", "size"} fill it in;
# {"do": "send"}, {"do": "drop"}; {"do": "ask", "to", "yes"}; {"do": "break", "to"} (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	var draft: Dictionary = front.get("draft", {})
	match str(option.get("do", "")):
		"draft":
			var id: int = int(option["to"])
			var able: Array[Household] = get_candidates(city, get_crown(city, id), option["what"]) if not get_crown(city, id).is_empty() else []
			if not able.is_empty() and OFFERS.has(option["what"]) and get_bar(city, id, option["what"]) == "":
				front["draft"] = {"to": id, "what": option["what"], "family": able[0].id, "gift": 0}
		"family":
			if not draft.is_empty():
				draft["family"] = int(option["id"])
		"gift":
			if not draft.is_empty():
				draft["gift"] = clampi(int(option["size"]), 0, EconomyBalance.ENVOY_GIFTS.size() - 1)
		"send":
			if not draft.is_empty():
				send(city, int(draft["to"]), draft["what"], int(draft["family"]), int(draft["gift"]))
		"drop":
			front["draft"] = {}
		"ask":
			answer_ask(city, int(option["to"]), bool(option["yes"]))
		"break":
			break_word(city, int(option["to"]))

static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_crowns(city).is_empty():
		return []
	var blocks: Array = [{"kind": "heading", "text": "Other nations"}]
	var front: Dictionary = city.defense.front
	var away: Dictionary = front.get("abroad", {})
	var news: Array = (front.get("foreign_news", []) as Array).duplicate()
	if not away.is_empty():
		news.push_front("%s is on the way to %s and back, home in %d days." % [city.get_household_label(int(away["family"])), get_crown(city, int(away["to"])).get("name", "a crown"), maxi(0, int(away["back"]) - city.construction.day)])
	if not news.is_empty():
		blocks.append({"kind": "card", "title": "News from abroad", "lines": news})
	if not (front.get("draft", {}) as Dictionary).is_empty():
		blocks.append(get_draft_card(city))
	for key: String in get_crowns(city):
		blocks.append(get_crown_card(city, get_crowns(city)[key]))
	return blocks

static func get_crown_card(city: City, crown: Dictionary) -> Dictionary:
	var id: int = int(crown["id"])
	var lines: Array = [str(NationPolicy.CHARACTER_NAMES[crown["character"]]) + (", at war with %s." % crown["fights"] if str(crown["fights"]) != "" else ".")]
	lines.append_array(crown.get("rule", []))
	if CrownMarriage.is_married(crown):
		lines.append("A child of the %s family is married there. Peace holds while this ruler lives." % crown["blood"])
	for kind: String in KINDS:
		if kind == MARRIAGE or (kind == PEACE and CrownMarriage.is_married(crown)):
			continue
		if has_treaty(city, id, kind):
			var left: int = int(crown["treaties"][kind]) - get_year(city)
			lines.append("%s, for %s." % [NAMES[kind], "%d more year%s" % [left, "" if left == 1 else "s"] if left > 0 else "this year only"])
	for good: bool in [true, false]:
		var why: Array[String] = FamilyInitiative.get_reasons(crown["terms"], good, 3)
		if not why.is_empty():
			lines.append("%s: %s." % ["In your favour" if good else "Against you", "; ".join(why)])
	if get_regard(crown) < EconomyBalance.CROWN_GRUDGE and bool(crown.get("borders", false)):
		lines.append("If it goes to war next year, it will be with you.")
	var buttons: Array = []
	if not (crown["ask"] as Dictionary).is_empty():
		lines.append_array(describe_ask(city, crown))
		buttons.append_array(get_ask_buttons(city, crown))
	if (city.defense.front.get("abroad", {}) as Dictionary).is_empty() and not is_fighting(city, id):
		for what: String in OFFERS:
			if get_bar(city, id, what) == "":
				buttons.append(button(OFFERS[what], {"do": "draft", "to": id, "what": what}))
	if has_any_treaty(city, id):
		buttons.append(button("Break your word to it", {"do": "break", "to": id}))
	return {"kind": "card", "title": crown["name"], "tag": "%s, %d of 100" % [describe_regard(crown), roundi(get_regard(crown))], "lines": lines, "buttons": buttons, "columns": 1}

static func get_ask_buttons(city: City, crown: Dictionary) -> Array:
	var buttons: Array = []
	if can_grant(city, crown):
		buttons.append(button({FOOD: "Send the grain", FIGHTERS: "Send fighters", TRIBUTE: "Pay", DUTY: "Lower the duty"}[crown["ask"]["kind"]], {"do": "ask", "to": int(crown["id"]), "yes": true}))
	buttons.append(button("Refuse", {"do": "ask", "to": int(crown["id"]), "yes": false}))
	return buttons

static func get_draft_card(city: City) -> Dictionary:
	var draft: Dictionary = city.defense.front["draft"]
	var crown: Dictionary = get_crown(city, int(draft["to"]))
	var household: Household = city.get_household_by_id(int(draft["family"]))
	var what: String = draft["what"]
	var lines: Array = [TERMS[what], "The envoy is away %d days, and the family is short a pair of hands." % get_days(crown)]
	var buttons: Array = []
	for one: Household in get_candidates(city, crown, what):
		var fit: float = get_fit(one, crown["character"]) + (CrownMarriage.get_standing(city, one) if what == MARRIAGE else 0.0)
		lines.append("%s: %s" % [FamilyNames.get_full(city, one), "they would like this envoy." if fit >= 4.0 else ("they would hear this envoy out." if fit > -3.0 else "they would take against this envoy.")] + (" " + CrownMarriage.describe_standing(city, one) if what == MARRIAGE else ""))
		buttons.append(button(FamilyNames.get_full(city, one), {"do": "family", "id": one.id}).merged({"toggle": true, "active": one.id == int(draft["family"])}))
	for size in range(EconomyBalance.ENVOY_GIFTS.size()):
		var coins: int = get_gift_worth(city, size)
		if TownLedger.get_community(city, NationCoin.COIN) >= coins:
			buttons.append(button("No gift" if size == 0 else "A gift of %s" % NationCoin.name_amount(city, coins), {"do": "gift", "size": size}).merged({"toggle": true, "active": size == int(draft["gift"])}))
	if household != null and what != GIFT:
		lines.append(describe_margin(get_margin(city, crown, what, household, int(draft["gift"]))))
	buttons.append(button("Send them", {"do": "send"}))
	buttons.append(button("Not now", {"do": "drop"}))
	if what == MARRIAGE:
		lines[1] += " If they agree, a grown child stays there."
	return {"kind": "card", "title": "To %s: %s" % [crown["name"], str(NAMES.get(what, "greetings")).to_lower()], "lines": lines, "buttons": buttons, "columns": 1}

# For the first page: what is asked, and what has just been heard from a crown that has had enough.
static func get_warnings(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	for key: String in get_crowns(city):
		var crown: Dictionary = get_crowns(city)[key]
		if not (crown["ask"] as Dictionary).is_empty():
			cards.append({"priority": 91, "title": "%s asks something of you" % crown["name"], "lines": describe_ask(city, crown), "buttons": get_ask_buttons(city, crown)})
		elif get_regard(crown) < EconomyBalance.CROWN_GRUDGE and bool(crown.get("borders", false)) and not is_fighting(city, int(crown["id"])):
			cards.append({"priority": 72, "title": "%s means you harm" % crown["name"], "lines": ["If it goes to war next year, it will be with you."] + FamilyInitiative.get_reasons(crown["terms"], false, 3).map(func(why: String) -> String: return why.substr(0, 1).to_upper() + why.substr(1) + "."), "buttons": []})
	return cards

static func count_allies(city: City) -> int:
	return get_crowns(city).keys().filter(func(key: String) -> bool: return has_treaty(city, int(key), ALLIANCE)).size() if is_on(city) else 0
