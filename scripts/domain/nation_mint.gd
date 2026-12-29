class_name NationMint
extends RefCounted

# The mint of a nation of the player's own, and the trust people put in its coin (docs/COINS_AND_NATIONS.md, Your
# own mint). Under another crown none of this runs: that crown strikes its coin and its weight is its worth.
#
# - Coin is struck from metal the community holds, once a month, at the seat. The law on coin struck says how much,
#   and the law on its weight how many coins each unit of metal makes: light coin makes a third more.
# - At home a light coin passes for a whole one as far as people trust it. Abroad it goes by its metal. So striking
#   light coin pays at once and is paid for later, as families find out.
# - Trust is slow to win and quick to lose. Light coin, more coin than anyone wants and war wear it away; whole coin
#   and time build it. A town of families who weigh their coin finds out sooner.
# - Each family takes it by its beliefs. Where trust is low, hard-money and old-ways families go back to goods for goods.
# - Light coin can be called in and struck again whole, for the metal it lacks.
#
# A town of no nation that strikes its own coin (FreeCoin) has all of this for itself alone, and a smith to strike it.
#
# Kept in City.nation["coinage"]: "trust" (0 to 1), "light" (the part of the coin about that is light), "struck" and
# "metal" (last month's coins and the metal they took), "elsewhere" (coin in the nation's other towns), "low" (whether
# people have been told to have lost faith), "famed". One for the whole nation: the seat's, copied to the others with its laws.

const KEY: String = "coinage"

# Whether the usual coin is the player's own to strike: their nation's, or a free town's.
static func is_ours(city: City) -> bool:
	return OwnNation.is_ruled(city) or FreeCoin.is_struck_here(city)

# Whether it is struck in this town.
static func is_here(city: City) -> bool:
	return OwnNation.is_seat(city) or FreeCoin.is_struck_here(city)

static func name_us(city: City) -> String:
	return "town" if FreeCoin.is_on(city) else "nation"

static func get_state(city: City) -> Dictionary:
	if city.nation.has(KEY):
		return city.nation[KEY]
	return begin(NationPolicy.get_policy(city))

# A new nation's coin has no name yet, and a crown's light coin goes on being light.
static func begin(policy: Dictionary) -> Dictionary:
	return {"trust": EconomyBalance.MINT_TRUST_AT_FIRST, "light": 1.0 if str(policy["weight"]) == "light" else 0.0, "struck": 0, "metal": 0, "elsewhere": 0}

static func get_trust(city: City) -> float:
	return float(get_state(city)["trust"]) if is_ours(city) else 1.0

# The metal in the nation's coin as it is found in purses, against a whole one: old coins and new together.
static func get_weight(city: City) -> float:
	return 1.0 - (1.0 - EconomyBalance.NATION_LIGHT_COIN) * float(get_state(city)["light"])

# What it passes for at home: what it lacks in metal is made up as far as it is trusted.
static func get_passing_weight(city: City) -> float:
	var weight: float = get_weight(city)
	return weight + (1.0 - weight) * get_trust(city)

# How readily a family takes and keeps the coin: 1 where nothing is in doubt.
static func get_faith(city: City, household: Household) -> float:
	if not is_ours(city):
		return 1.0
	var doubt: float = 1.0 - get_trust(city)
	var leaning: int = 0
	for value: String in EconomyBalance.MINT_DOUBTERS:
		leaning += int(EconomyBalance.MINT_DOUBTERS[value]) * HouseholdCharacter.get_strength(household, value)
	return clampf(1.0 - doubt * EconomyBalance.MINT_DOUBT_PULL * maxf(0.0, 1.0 + EconomyBalance.MINT_DOUBT_PER_POINT * float(leaning)), EconomyBalance.MINT_FAITH_LEAST, 1.0)

# --- Each month ----------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not city.nation.has(KEY):
		city.nation[KEY] = begin(NationPolicy.get_policy(city))
	if not is_here(city):
		return
	strike(city)
	move_trust(city)

static func get_metal(city: City) -> String:
	return str(city.nation["metal"])

# The coin about in the whole nation, families' and communities'.
static func get_coin_about(city: City) -> int:
	return int(city.resources.get(NationCoin.COIN, 0)) + int(get_state(city)["elsewhere"])

static func get_coins_per_metal(city: City) -> float:
	return float(EconomyBalance.COINS_PER_METAL) / NationPolicy.get_weight_of(NationPolicy.get_policy(city))

# The metal a month's striking takes: what the law allows against the coin families want, and never more than its
# part of what the community holds.
static func get_metal_to_strike(city: City) -> int:
	if FreeCoin.is_on(city) and FreeCoin.get_smith(city) == null:
		return 0
	var coins: float = float(city.nation.get("wanted", 0)) * float(EconomyBalance.MINT_STRUCK[NationPolicy.get_policy(city)["mint"]])
	var spare: int = int(float(TownLedger.get_community(city, get_metal(city))) * EconomyBalance.MINT_METAL_SHARE)
	return clampi(ceili(coins / get_coins_per_metal(city)), 0, spare)

static func strike(city: City) -> void:
	var state: Dictionary = city.nation[KEY]
	var metal: int = get_metal_to_strike(city)
	var coins: int = int(float(metal) * get_coins_per_metal(city))
	state["metal"] = metal
	state["struck"] = coins
	if coins <= 0:
		return
	var before: float = float(get_coin_about(city))
	var light: float = float(coins) if str(NationPolicy.get_policy(city)["weight"]) == "light" else 0.0
	state["light"] = (float(state["light"]) * before + light) / (before + float(coins))
	city.remove_resource(get_metal(city), metal, "minted")
	city.add_resource(NationCoin.COIN, coins, "minted")
	if FreeCoin.is_on(city):
		FreeCoin.pay_smith(city, coins)
	city.settlement.record("coin_first", "The %s struck its first coin: %s from its own mint." % [name_us(city), NationCoin.name_amount(city, coins)])

# Where trust is heading, and why: {"goal", "reasons"}.
static func read_trust(city: City) -> Dictionary:
	var state: Dictionary = get_state(city)
	var reasons: Array[String] = []
	var goal: float = 1.0
	if float(state["light"]) > 0.05:
		goal -= EconomyBalance.MINT_TRUST_LIGHT * float(state["light"])
		reasons.append("light coin is about")
	var over: float = float(city.nation.get("held", 0)) / maxf(1.0, float(city.nation.get("wanted", 0))) - EconomyBalance.MINT_GLUT_FROM
	if over > 0.0:
		goal -= minf(over * EconomyBalance.MINT_TRUST_GLUT, EconomyBalance.MINT_TRUST_GLUT_MOST)
		reasons.append("there is more of it than families want")
	if OwnNation.is_at_war(city):
		goal -= EconomyBalance.MINT_TRUST_WAR
		reasons.append("the nation is at war")
	return {"goal": clampf(goal, 0.0, 1.0), "reasons": reasons}

# The part of the town's families who weigh what they are paid in.
static func get_weighers(city: City) -> float:
	var weighers: int = 0
	for household: Household in city.households:
		if EconomyBalance.MINT_WEIGHERS.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0):
			weighers += 1
	return float(weighers) / maxf(1.0, float(city.households.size()))

static func move_trust(city: City) -> void:
	var state: Dictionary = city.nation[KEY]
	var trust: float = float(state["trust"])
	var goal: float = float(read_trust(city)["goal"])
	if goal < trust:
		trust = maxf(goal, trust - EconomyBalance.MINT_TRUST_LOST * (1.0 + get_weighers(city)))
	else:
		trust = minf(goal, trust + EconomyBalance.MINT_TRUST_WON)
	state["trust"] = trust
	tell(city, state)

# What the chronicle keeps: the coin losing its name, winning it back, and becoming one people ask for.
static func tell(city: City, state: Dictionary) -> void:
	var trust: float = float(state["trust"])
	var day: int = city.construction.day
	if trust < EconomyBalance.MINT_TRUST_POOR and not bool(state.get("low", false)):
		state["low"] = true
		city.settlement.record("coin_doubted_%d" % day, "Families began to weigh the %s's coin before they took it." % name_us(city))
	elif trust >= EconomyBalance.MINT_TRUST_AT_FIRST and bool(state.get("low", false)):
		state["low"] = false
		city.settlement.record("coin_trusted_%d" % day, "The %s's coin was taken without a second look again." % name_us(city))
	if trust >= EconomyBalance.MINT_TRUST_FAMED and not bool(state.get("famed", false)):
		state["famed"] = true
		city.settlement.record("coin_famed", "The %s became a coin people asked for by name." % city.nation["one"])

# --- Calling light coin in -----------------------------------------------------------------------------------

# The metal it takes to make every light coin whole.
static func get_recall_metal(city: City) -> int:
	return ceili(float(get_coin_about(city)) * float(get_state(city)["light"]) * (1.0 - EconomyBalance.NATION_LIGHT_COIN) / float(EconomyBalance.COINS_PER_METAL))

# Why light coin can't be called in now, "" when it can.
static func get_recall_bar(city: City) -> String:
	if str(NationPolicy.get_policy(city)["weight"]) == "light":
		return "The law still asks for light coin. Set it to full weight first."
	var metal: int = get_recall_metal(city)
	if TownLedger.get_community(city, get_metal(city)) < metal:
		return "Calling the light coin in takes %d %s; the community holds %d." % [metal, name_metal(city), TownLedger.get_community(city, get_metal(city))]
	return ""

static func is_light(city: City) -> bool:
	return float(get_state(city)["light"]) > 0.005

static func recall(city: City) -> bool:
	if not is_here(city) or not is_light(city) or get_recall_bar(city) != "":
		return false
	if not city.nation.has(KEY):
		city.nation[KEY] = begin(NationPolicy.get_policy(city))
	var state: Dictionary = city.nation[KEY]
	city.remove_resource(get_metal(city), get_recall_metal(city), "minted")
	state["trust"] = minf(1.0, float(state["trust"]) + EconomyBalance.MINT_TRUST_RECALL * float(state["light"]))
	state["light"] = 0.0
	for household: Household in city.households:
		if EconomyBalance.MINT_WEIGHERS.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0):
			household.contentment = clampi(household.contentment + 1, 0, EconomyBalance.MAX_CONTENTMENT)
	city.settlement.record("coin_recalled_%d" % city.construction.day, "The light coin was called in and struck again whole.")
	return true

# The seat's mint is the whole nation's (OwnNation.share_laws).
static func share(seat: City, ruled: Array[City]) -> void:
	if not NationCoin.is_on(seat):
		return
	var state: Dictionary = get_state(seat).duplicate()
	state["elsewhere"] = 0
	for city: City in ruled:
		if city != seat:
			state["elsewhere"] += int(city.resources.get(NationCoin.COIN, 0))
	seat.nation[KEY] = state
	for city: City in ruled:
		if city != seat and NationCoin.is_on(city):
			city.nation[KEY] = state.duplicate()

# --- For the player ------------------------------------------------------------------------------------------

static func name_metal(city: City) -> String:
	return NationPolicy.name_good(get_metal(city))

static func describe_trust(trust: float) -> String:
	for step: Array in [[EconomyBalance.MINT_TRUST_FAMED, "asked for by name"], [0.75, "trusted"], [EconomyBalance.MINT_TRUST_POOR, "taken with care"], [0.25, "doubted"]]:
		if trust >= float(step[0]):
			return step[1]
	return "shunned"

static func get_card(city: City) -> Dictionary:
	var state: Dictionary = get_state(city)
	var trust: float = float(state["trust"])
	var held: int = TownLedger.get_community(city, get_metal(city))
	var next: int = get_metal_to_strike(city)
	var lines: Array = []
	if int(state["struck"]) > 0:
		lines.append("Last month it struck %s from %d %s." % [NationCoin.name_amount(city, int(state["struck"])), int(state["metal"]), name_metal(city)])
	if next > 0:
		lines.append("The community holds %d %s. The next striking takes %d and makes %d coins." % [held, name_metal(city), next, int(float(next) * get_coins_per_metal(city))])
	elif FreeCoin.is_on(city) and FreeCoin.get_smith(city) == null:
		lines.append("The mint stands idle: no family has a toolmaker's shop at work.")
	else:
		lines.append("The mint stands idle: the community holds %s." % ("no %s" % name_metal(city) if held == 0 else "too little %s to spare" % name_metal(city)))
	var read: Dictionary = read_trust(city)
	var goal: float = float(read["goal"])
	var course: String = "Trust is steady." if absf(goal - trust) < 0.01 else ("Trust is growing, a little each month." if goal > trust else "Trust is falling.")
	if not (read["reasons"] as Array).is_empty():
		course += " Against it: %s." % ", and ".join(read["reasons"])
	lines.append(course)
	var buttons: Array = []
	if is_light(city):
		lines.append("%d in every 100 coins about are light. At home they pass for whole ones as far as people trust them; abroad they go by their metal." % maxi(1, roundi(float(state["light"]) * 100.0)))
		var bar: String = get_recall_bar(city)
		if is_here(city):
			if bar == "":
				buttons.append({"text": "Call the light coin in (%d %s)" % [get_recall_metal(city), name_metal(city)], "action": {"action": "train", "recall": true}})
			else:
				lines.append(bar)
	return {"kind": "card", "title": "The mint", "tag": describe_trust(trust), "tone": "caution" if trust < EconomyBalance.MINT_TRUST_POOR else "", "lines": lines, "buttons": buttons, "columns": 1,
		"muted": ["Coin struck goes to the community's chest, to spend. Light coin makes a third more from the same metal, until people find out." if is_here(city) else "Coin is struck in the town that is the nation's seat."]}
