class_name NationPolicy
extends RefCounted

# A nation's own policies on currency and trade (owner, 2026-12-24; docs/COINS_AND_NATIONS.md, The
# nation's policies). The nation sets them, by its character and by what is happening to it; the player,
# a member of the nation, sees them, is told a month before they change, and works around them. Nothing
# here answers to the player.
#
# Currency: "weight" (full, or light: less metal in each coin), "mint" (how much coin the nation's towns
# hold: scarce, steady, plentiful) and "payment" (any, or coin: deals between towns must be in coin on
# one side). Trade: "duty" (the nation's part of every deal between towns), "traders" (free, or licensed:
# fewer come), "crown_good" (a good only the crown may trade between towns, "" for none) and "sought"
# (a good the nation is buying up, dearer in all its towns, "" for none).
#
# Foreign money: "foreign" (free, changed: only through an exchange the crown takes a part of, or barred;
# ForeignCoin).
#
# They hold between towns. Inside the town, families trade as they like; there only a coin's weight and
# the law on foreign money are felt.
#
# Kept in City.nation as plain values: "character", "event" (this year's), "policy" (in force) and
# "coming" ({policy, day}, announced; empty when nothing is). A town that joined before nations had
# policies takes its nation's on the next month.

const TRADING: String = "trading"
const HARD_MONEY: String = "hard_money"
const GRASPING: String = "grasping"
const GUARDED: String = "guarded"
const CHARACTERS: Array[String] = [TRADING, HARD_MONEY, GRASPING, GUARDED]
const CHARACTER_NAMES: Dictionary = {TRADING: "A trading nation", HARD_MONEY: "A hard-money nation", GRASPING: "A grasping crown", GUARDED: "A guarded nation"}

const PEACE: String = "peace"
const WAR: String = "war"
const POOR_HARVEST: String = "poor_harvest"
const GOOD_YEARS: String = "good_years"
# In ten: how often each kind of year comes.
const EVENT_ODDS: Array[String] = [PEACE, PEACE, PEACE, PEACE, WAR, WAR, POOR_HARVEST, POOR_HARVEST, GOOD_YEARS, GOOD_YEARS]
const EVENT_LINES: Dictionary = {
	PEACE: "The nation is at peace.", WAR: "The nation is at war: it needs coin, tools and arms.",
	POOR_HARVEST: "Harvests failed across the nation: it eases duties and buys up food.", GOOD_YEARS: "Good years: the nation's trade is thriving.",
}

const DUTIES: Array[float] = [0.0, 0.05, 0.1, 0.2, 0.3]
const NEUTRAL: Dictionary = {"weight": "full", "mint": "steady", "payment": "any", "duty": 0.0, "traders": "free", "crown_good": "", "sought": "", "foreign": "free"}
# What each character does in a quiet year, over NEUTRAL.
const BY_CHARACTER: Dictionary = {
	TRADING: {"mint": "plentiful", "duty": 0.05},
	HARD_MONEY: {"mint": "scarce", "payment": "coin", "duty": 0.05, "foreign": "changed"},
	GRASPING: {"weight": "light", "duty": 0.2, "crown_good": "carved_goods", "foreign": "changed"},
	GUARDED: {"duty": 0.1, "traders": "licensed", "foreign": "barred"},
}

# --- What is in force --------------------------------------------------------------------------------

static func get_policy(city: City) -> Dictionary:
	var policy: Dictionary = city.nation.get("policy", NEUTRAL)
	if not policy.has("foreign"):
		# A town saved before nations had laws on foreign money.
		policy = policy.duplicate()
		policy["foreign"] = NEUTRAL["foreign"]
	return policy

static func get_duty(city: City) -> float:
	var duty: float = float(get_policy(city)["duty"])
	return maxf(0.0, duty - float(NationArms.get_standing(city)) * EconomyBalance.NATION_STANDING_DUTY)

# The metal in a coin against a full one.
static func get_weight(city: City) -> float:
	return NationMint.get_weight(city) if NationMint.is_ours(city) else get_weight_of(get_policy(city))

static func get_weight_of(policy: Dictionary) -> float:
	return EconomyBalance.NATION_LIGHT_COIN if str(policy["weight"]) == "light" else 1.0

static func get_trader_wait(city: City) -> float:
	return EconomyBalance.NATION_LICENCE_WAIT if NationCoin.is_on(city) and str(get_policy(city)["traders"]) == "licensed" else 1.0

# What a nation at war seeks: tools, and arms of every kind with them.
const ARMING: String = "tools"

static func get_eagerness(policy: Dictionary, good: String) -> float:
	return EconomyBalance.NATION_SOUGHT_PRICE if good != "" and (good == str(policy["sought"]) or (policy["sought"] == ARMING and TownArms.is_arms(good))) else NationArms.get_eagerness(policy, good)

static func is_crown_good(city: City, good: String) -> bool:
	return good != "" and (good == str(get_policy(city)["crown_good"]) or NationArms.is_crown_steel(get_policy(city), good))

# Why the law forbids a deal between towns, "" when it doesn't.
static func get_ban(city: City, give: String, wanted: String) -> String:
	for good: String in [give, wanted]:
		if is_crown_good(city, good):
			return "Only the crown may trade %s." % name_good(good)
	if str(get_policy(city)["payment"]) == "coin" and not ForeignCoin.is_coin(give) and not ForeignCoin.is_coin(wanted):
		return "The nation's law: one side must be paid in coin."
	return ""

# --- The nation decides --------------------------------------------------------------------------------

# The nation's own rolls: the same nation decides the same way whatever town is asking.
static func roll(nation: Dictionary, salt: Variant, count: int) -> int:
	return posmod(hash([str(nation["name"]), int(nation["id"]), str(nation["metal"]), salt]), count)

static func get_character(nation: Dictionary) -> String:
	return CHARACTERS[roll(nation, "character", CHARACTERS.size())]

static func get_event(nation: Dictionary, year: int) -> String:
	var event: String = PEACE if year <= 0 else EVENT_ODDS[roll(nation, ["year", year], EVENT_ODDS.size())]
	# Where the world has its own weather, harvests are what that made them (WorldWeather.give_harvests). Wars are still the crown's.
	var harvests: Array = nation.get("harvests", [])
	return str(harvests[year]) if event != WAR and year > 0 and year < harvests.size() else event

# What a nation of this character does in such a year.
static func decide(character: String, event: String) -> Dictionary:
	var policy: Dictionary = NEUTRAL.duplicate()
	policy.merge(BY_CHARACTER[character], true)
	match event:
		WAR:
			# Only a hard-money nation keeps its coin whole when it has a war to pay for.
			if character != HARD_MONEY:
				policy["weight"] = "light"
				policy["mint"] = "plentiful"
			policy["duty"] = step_duty(policy["duty"], 1)
			policy["sought"] = "tools"
			policy["foreign"] = step_foreign(policy["foreign"], 1)
		POOR_HARVEST:
			policy["duty"] = step_duty(policy["duty"], -1)
			policy["payment"] = "any"
			policy["sought"] = "food"
			policy["foreign"] = step_foreign(policy["foreign"], -1)
		GOOD_YEARS:
			policy["duty"] = step_duty(policy["duty"], -1)
			policy["traders"] = "free"
			policy["foreign"] = step_foreign(policy["foreign"], -1)
	return policy

const FOREIGN_LAWS: Array[String] = ["free", "changed", "barred"]

# War tightens the law on foreign money a step; hunger and good years ease it one.
static func step_foreign(law: String, steps: int) -> String:
	return FOREIGN_LAWS[clampi(FOREIGN_LAWS.find(law) + steps, 0, FOREIGN_LAWS.size() - 1)]

static func step_duty(duty: float, steps: int) -> float:
	return DUTIES[clampi(DUTIES.find(duty) + steps, 0, DUTIES.size() - 1)]

# On joining: the nation's policies as they stand in a quiet year.
static func adopt(city: City) -> void:
	city.nation["character"] = get_character(city.nation)
	city.nation["event"] = PEACE
	city.nation["policy"] = decide(city.nation["character"], PEACE)
	city.nation["coming"] = {}

# Once a year, in the nation's own month, it looks at how things stand and announces what will change.
static func advance_month(city: City) -> void:
	if not NationCoin.is_on(city):
		return
	if FreeCoin.is_on(city):
		FreeCoin.advance_month(city)
		return
	if not city.nation.has("policy"):
		adopt(city)
		clear_unlawful(city)
	if OwnNation.is_ruled(city):
		OwnNation.advance_month(city)
		return
	var month: int = int(city.resources.get("migration_month_index", 0))
	if month % 12 != roll(city.nation, "month", 12):
		return
	var event: String = get_event(city.nation, month / 12)
	city.nation["event"] = event
	var policy: Dictionary = decide(city.nation["character"], event)
	if NationArms.is_on(city):
		policy.merge(NationArms.decide(city.nation["character"], event))
		NationArms.inspect(city)
	city.nation["coming"] = {} if policy == get_policy(city) else {"policy": policy, "day": city.construction.day + EconomyBalance.NATION_NOTICE_DAYS}

static func advance_day(city: City) -> void:
	if FreeCoin.is_on(city):
		FreeCoin.advance_day(city)
		return
	if not NationCoin.is_on(city) or (city.nation.get("coming", {}) as Dictionary).is_empty():
		return
	if city.construction.day >= int(city.nation["coming"]["day"]):
		if OwnNation.is_ruled(city):
			OwnNation.feel_change(city, get_policy(city), city.nation["coming"]["policy"])
		city.nation["policy"] = city.nation["coming"]["policy"]
		city.nation["coming"] = {}
		clear_unlawful(city)

# Offers the new law forbids are withdrawn. Carts already on the road finish what was agreed.
static func clear_unlawful(city: City) -> void:
	city.nation["draft"] = {}
	if city.nation.has("offers"):
		city.nation["offers"] = (city.nation["offers"] as Array).filter(func(offer: Dictionary) -> bool: return NationTrade.get_ban(city, NationTrade.get_towns(city)[int(offer["town"])], offer["give"], offer["get"]) == "")

# --- Words -----------------------------------------------------------------------------------------------

static func name_good(good: String) -> String:
	return GoodsNeedBucketHelper.get_good_display_name(good).to_lower()

# One line for each policy, and what it means for the town.
static func describe_part(part: String, policy: Dictionary) -> String:
	var value: Variant = policy.get(part, NEUTRAL[part])
	match part:
		"weight":
			return "Light coin: each holds less metal and is worth less." if value == "light" else "Full-weight coin."
		"mint":
			return {"scarce": "Little coin struck: other towns pay fewer coins.", "steady": "Coin struck steadily.", "plentiful": "Much coin struck: other towns pay more coins."}[value]
		"payment":
			return "Towns must deal in coin, not goods for goods." if value == "coin" else "Towns may pay in coin or goods."
		"duty":
			return "Duty: %d%% of every deal with other towns." % roundi(float(value) * 100.0) if float(value) > 0.0 else "No duty on trade."
		"traders":
			return "Traders need a licence: fewer come." if value == "licensed" else "Traders come freely."
		"crown_good":
			return "Only the crown may trade %s." % name_good(value) if value != "" else "No good is kept to the crown."
		"foreign":
			return {"free": "Any nation's coin may be spent.", "changed": "Foreign coin must be changed first: the crown keeps %d%%." % roundi(EconomyBalance.FOREIGN_CHANGE_FEE * 100.0), "barred": "No foreign coin may come in."}[value]
		"sought":
			return "The nation is buying up %s: towns pay more for it." % ("tools and arms" if value == ARMING else name_good(value)) if value != "" else "The nation seeks no good above others."
	return ""

static func get_lines(policy: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for part: String in NEUTRAL:
		# The two that are usually "none" are only worth a line when they aren't.
		if not (part in ["crown_good", "sought"] and policy[part] == ""):
			lines.append(describe_part(part, policy))
	lines.append_array(NationArms.get_lines(policy))
	return lines

# Only what will change.
static func get_changes(from: Dictionary, to: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for part: String in NEUTRAL:
		if from.get(part, NEUTRAL[part]) != to.get(part, NEUTRAL[part]):
			lines.append(describe_part(part, to))
	lines.append_array(NationArms.get_changes(from, to))
	return lines

# For the founding window: the nation's character and duty, before the player commits to its land.
static func describe_nation(nation: Dictionary) -> String:
	var character: String = get_character(nation)
	return "%s: duty %d%%" % [CHARACTER_NAMES[character], roundi(float(decide(character, PEACE)["duty"]) * 100.0)]
