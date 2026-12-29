class_name NationArms
extends RefCounted

# The nation at arms (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M4): four military laws beside those of
# NationPolicy, set and announced the same way, only where raids are fought out (TownBattle.is_on).
#
# - "levy": whom a war calls. Militia only: no one leaves home. Shield families: the best trained. House quotas:
#   so many from every town. Paid companies: volunteers, for wages.
# - "doctrine": how the nation fights. Its arms are dearer in all its towns, and drill in its skill goes faster.
# - "arming": each arms itself; a town standard (the crown inspects once a year: an arm for every defender); or
#   crown steel (only the crown may trade steel and heavy armour).
# - "conduct": plunder (fighters bring home loot), protected trade, or ransom (fewer of the taken die).
#
# The laws are the nation's; the answer is the player's. In a war year the crown summons fighters from the town,
# and the town sends them, pays instead, or refuses. Those sent are gone a season, with the arms they took, and
# come back with skill, wounds, loot, or not at all. Each answer moves the town's standing with the crown, and
# standing moves the duty it pays.
#
# Kept in City.nation as plain values: the laws in "policy"; "summons" ({men, day}), "summons_year", "serving"
# ([{household_id, back, role, gear, armour, grown_child}]), "standing" and "war_news".

const NEUTRAL: Dictionary = {"levy": "militia_only", "doctrine": "border_watch", "arming": "self_armed", "conduct": "protected_trade"}
const BY_CHARACTER: Dictionary = {
	NationPolicy.TRADING: {"levy": "paid_companies", "doctrine": "caravan_escort", "arming": "self_armed", "conduct": "protected_trade"},
	NationPolicy.HARD_MONEY: {"levy": "shield_families", "doctrine": "heavy_steel", "arming": "town_standard", "conduct": "ransom_treaty"},
	NationPolicy.GRASPING: {"levy": "house_quotas", "doctrine": "siegecraft", "arming": "crown_steel", "conduct": "plunder"},
	NationPolicy.GUARDED: {"levy": "militia_only", "doctrine": "shieldwall", "arming": "town_standard", "conduct": "protected_trade"},
}
const SEND: String = "send"
const PAY: String = "pay"
const REFUSE: String = "refuse"
# Who is glad of a summons, or of refusing one, and who hates to be sent.
const GLAD: Array[String] = ["martial", "shield", "conquerors", "deferential", "lawful"]
const LOATH: Array[String] = ["peaceable", "self_governing", "free_spirited", "defenders", "close_knit"]

static func is_on(city: City) -> bool:
	return NationCoin.has_crown(city) and TownBattle.is_on(city) and city.defense.has_map()

# --- The laws -----------------------------------------------------------------------------------------------

static func decide(character: String, event: String) -> Dictionary:
	var laws: Dictionary = (BY_CHARACTER[character] as Dictionary).duplicate()
	if event == NationPolicy.WAR and laws["levy"] == "militia_only":
		laws["levy"] = "shield_families"
	elif event == NationPolicy.POOR_HARVEST:
		laws["levy"] = "militia_only"
	return laws

static func get_law(city: City, part: String) -> String:
	return str(NationPolicy.get_policy(city).get(part, NEUTRAL[part])) if is_on(city) else str(NEUTRAL[part])

# How much more towns under these laws pay for an arm.
static func get_eagerness(policy: Dictionary, good: String) -> float:
	return EconomyBalance.NATION_DOCTRINE_PRICE if policy.has("doctrine") and (EconomyBalance.NATION_DOCTRINES[policy["doctrine"]]["goods"] as Array).has(good) else 1.0

static func get_drill_pace(city: City, skill: String) -> float:
	return EconomyBalance.NATION_DOCTRINE_DRILL if is_on(city) and EconomyBalance.NATION_DOCTRINES[get_law(city, "doctrine")]["skill"] == skill else 1.0

static func is_crown_steel(policy: Dictionary, good: String) -> bool:
	return policy.get("arming", "") == "crown_steel" and EconomyBalance.NATION_CROWN_STEEL.has(good)

static func get_standing(city: City) -> int:
	return int(city.nation.get("standing", 0))

static func change_standing(city: City, by: int) -> void:
	city.nation["standing"] = clampi(get_standing(city) + by, -EconomyBalance.NATION_STANDING_MOST, EconomyBalance.NATION_STANDING_MOST)

# The neighbour it is at war with, {} in peace or where none is known: the same all that year. The world's wars
# say who (TownFront), where there is a world.
static func get_enemy(city: City) -> Dictionary:
	if city.nation.has("foe"):
		return city.nation["foe"]
	var abroad: Array = city.nation.get("abroad", [])
	if abroad.is_empty() or str(city.nation.get("event", "")) != NationPolicy.WAR:
		return {}
	return abroad[NationPolicy.roll(city.nation, "enemy", abroad.size())]

# --- The day (TownDefense.advance_day) ---------------------------------------------------------------------

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	if not city.nation.has("policy"):
		return
	if not NationPolicy.get_policy(city).has("levy"):
		# Battles began under this nation: its laws of a quiet year are in force, and what it had announced keeps
		# them.
		for policy: Dictionary in [city.nation["policy"]] + ([city.nation["coming"]["policy"]] if not (city.nation.get("coming", {}) as Dictionary).is_empty() else []):
			policy.merge(decide(city.nation["character"], NationPolicy.PEACE))
	bring_back(city)
	var summons: Dictionary = city.nation.get("summons", {})
	if not summons.is_empty() and city.construction.day >= int(summons["day"]):
		# No answer is an answer: the crown takes its money, or its offence.
		if not answer(city, PAY):
			answer(city, REFUSE)
	elif summons.is_empty() and not OwnNation.is_ruled(city):
		call_for_men(city)

# Once in a war year, when its laws are in force.
static func call_for_men(city: City) -> void:
	var year: int = int(city.resources.get("migration_month_index", 0)) / 12
	if str(city.nation.get("event", "")) != NationPolicy.WAR or int(city.nation.get("summons_year", -1)) == year or not (city.nation.get("coming", {}) as Dictionary).is_empty() or not (city.nation.get("serving", []) as Array).is_empty():
		return
	city.nation["summons_year"] = year
	var every: int = int(EconomyBalance.NATION_LEVY_FAMILIES[get_law(city, "levy")])
	if every > 0 and city.households.size() >= EconomyBalance.NATION_LEVY_FROM:
		city.nation["summons"] = {"men": clampi(roundi(float(city.households.size()) / float(every)), 1, EconomyBalance.NATION_LEVY_MOST), "day": city.construction.day + EconomyBalance.NATION_NOTICE_DAYS}

# The crown's yearly look at the town's arms, in its own month (NationPolicy.advance_month).
static func inspect(city: City) -> void:
	if not is_on(city) or get_law(city, "arming") != "town_standard" or TownArms.get_defenders(city) <= 0:
		return
	var armed: int = 0
	for kind: String in ["weapon", "bow"]:
		for good: String in TownArms.get_kind(kind):
			armed += ProductLines.get_stock(city, good) if ProductLines.is_on(city) else 0
	var wanted: int = TownArms.get_defenders(city)
	change_standing(city, 1 if armed >= wanted else -1)
	city.nation["war_news"] = "The crown's inspectors found %d arms for %d defenders, and were %s." % [armed, wanted, "content" if armed >= wanted else "not content"]

# --- The answer --------------------------------------------------------------------------------------------

# Who would go: families who can spare an adult, never the watch's. Shield families' law takes the best trained;
# the others take whoever minds least.
static func choose(city: City) -> Array[int]:
	var keepers: Array[int] = city.defense.get_keepers()
	var ranks: Dictionary = {}
	for household: Household in city.households:
		if keepers.has(household.id) or city.defense.called_household_ids.has(household.id) or WarWounds.is_away(household) or household.get_fit_adults() + household.adult_children < 2:
			continue
		var skill: float = 0.0
		for level: float in household.military_proficiency.values():
			skill = maxf(skill, level)
		ranks[household.id] = [-skill if get_law(city, "levy") == "shield_families" else 0.0, -get_mood(household), household.id]
	var ids: Array[int] = []
	ids.assign(ranks.keys())
	ids.sort_custom(func(a: int, b: int) -> bool: return ranks[a] < ranks[b])
	return ids.slice(0, int((city.nation.get("summons", {}) as Dictionary).get("men", 0)))

static func get_mood(household: Household) -> int:
	return GLAD.filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0).size() - LOATH.filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0).size()

static func get_scutage(city: City, men: int) -> int:
	return NationCoin.to_coins(city, EconomyBalance.NATION_SCUTAGE * float(men))

# The town's answer to the summons. Whether it could be given.
static func answer(city: City, how: String) -> bool:
	var summons: Dictionary = city.nation.get("summons", {})
	if summons.is_empty():
		return false
	var men: int = int(summons["men"])
	match how:
		SEND:
			var ids: Array[int] = choose(city)
			if ids.is_empty():
				return false
			send(city, ids)
			if city.defense.front.has("year"):
				var key: String = "%d:%d" % [int(city.defense.front["year"]), int(city.nation["id"])]
				city.defense.front["help"][key] = int(city.defense.front["help"].get(key, 0)) + ids.size()
			var missing: int = men - ids.size()
			change_standing(city, 1 if missing <= 0 else 0)
			city.nation["war_news"] = "%d went to the nation's war%s." % [ids.size(), "" if missing <= 0 else ", %d fewer than the crown asked" % missing]
		PAY:
			var coins: int = get_scutage(city, men)
			if TownLedger.get_community(city, NationCoin.COIN) < coins:
				return false
			city.remove_resource(NationCoin.COIN, coins, "scutage")
			city.nation["war_news"] = "The town paid %s and sent no one to the war." % NationCoin.name_amount(city, coins)
		REFUSE:
			change_standing(city, -2)
			for household: Household in city.households:
				if get_mood(household) != 0:
					household.contentment = clampi(household.contentment - signi(get_mood(household)), 0, EconomyBalance.MAX_CONTENTMENT)
			city.nation["war_news"] = "The town refused the crown's summons. It will be remembered."
			city.settlement.record("refused_summons_%d" % city.construction.day, "The town refused its nation's summons to war")
		_:
			return false
	city.nation["summons"] = {}
	return true

# They leave with the best arms the town has for them.
static func send(city: City, ids: Array[int]) -> void:
	var serving: Array = city.nation.get("serving", [])
	var names: Array[String] = []
	for fighter: Dictionary in TownBattle.assign(city, [], ids):
		var household: Household = city.get_household_by_id(fighter["household_id"])
		var gear: Array[String] = []
		for good: String in fighter["gear"]:
			if ProductLines.get_stock(city, good) > 0:
				TownLedger.lose(city, good, 1, "went_to_war")
				gear.append(good)
		var grown_child: bool = WarWounds.sends_grown_child(household)
		WarWounds.send_away(household, EconomyBalance.NATION_SERVICE_DAYS)
		if get_mood(household) < 0:
			household.contentment = maxi(0, household.contentment - 1)
		serving.append({"household_id": household.id, "back": city.construction.day + EconomyBalance.NATION_SERVICE_DAYS, "role": fighter["role"], "gear": gear, "armour": fighter["armour"], "grown_child": grown_child})
		names.append(city.get_household_label(household.id))
	city.nation["serving"] = serving
	city.settlement.record("sent_to_war_%d" % city.construction.day, "%s sent fighters to the nation's war" % ", ".join(names))
	city.update_worker_counts()

# --- Home from the war --------------------------------------------------------------------------------------

static func bring_back(city: City) -> void:
	var today: int = city.construction.day
	var home: Array = (city.nation.get("serving", []) as Array).filter(func(one: Dictionary) -> bool: return today >= int(one["back"]))
	if home.is_empty():
		return
	city.nation["serving"] = (city.nation["serving"] as Array).filter(func(one: Dictionary) -> bool: return today < int(one["back"]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), today, "campaign"])
	var won: bool = rng.randf() < EconomyBalance.NATION_WAR_WON
	var tales: Array[String] = []
	for one: Dictionary in home:
		var household: Household = city.get_household_by_id(int(one["household_id"]))
		var roll: float = rng.randf()
		for good: String in one["gear"]:
			if rng.randf() < EconomyBalance.NATION_WAR_ARMS_HOME:
				city.add_resource(good, 1, "home_from_war")
		if household != null:
			tales.append(welcome(city, household, one, won, roll))
	city.nation["war_news"] = "The nation's war was %s. %s" % ["won" if won else "lost", " ".join(tales)]
	city.update_worker_counts()

# What became of one of them, and what it brings its family.
static func welcome(city: City, household: Household, one: Dictionary, won: bool, roll: float) -> String:
	var label: String = city.get_household_label(household.id)
	var killed: float = EconomyBalance.NATION_WAR_KILLED * (1.0 - float(one["armour"])) * (EconomyBalance.NATION_WAR_RANSOM if get_law(city, "conduct") == "ransom_treaty" else 1.0)
	var fate: String = ""
	if roll < killed:
		fate = "killed"
	elif roll < killed + EconomyBalance.NATION_WAR_SEVERE:
		fate = "severe"
	elif roll < killed + EconomyBalance.NATION_WAR_SEVERE + EconomyBalance.NATION_WAR_LIGHT:
		fate = "light"
	WarWounds.remember(city, household, won, fate, "the nation's enemies", false)
	if fate == "killed":
		WarWounds.kill(city, household, bool(one["grown_child"]), "killed in the nation's war")
		return "%s lost %s." % [label, WarWounds.name_fighter(bool(one["grown_child"]))]
	for _fight in range(EconomyBalance.NATION_WAR_FIGHTS):
		MilitarySkill.learn_fighting(city, household, one["role"])
	var worth: float = (EconomyBalance.NATION_WAR_WAGES if get_law(city, "levy") == "paid_companies" else 0.0) + (EconomyBalance.NATION_WAR_PLUNDER if won and get_law(city, "conduct") == "plunder" else 0.0)
	var purse: String = ""
	if worth > 0.0:
		var coins: int = NationCoin.to_coins(city, worth)
		TownLedger.credit(city, household, NationCoin.COIN, coins, "home_from_war")
		purse = " with %s" % NationCoin.name_amount(city, coins)
	if fate != "":
		household.wounds.append({"days": EconomyBalance.WOUND_SEVERE_DAYS if fate == "severe" else EconomyBalance.WOUND_LIGHT_DAYS, "severe": fate == "severe", "grown_child": bool(one["grown_child"])})
		city.defense.wounded += 1
	return "%s's fighter came home %s%s." % [label, "sound" if fate == "" else ("badly hurt" if fate == "severe" else "hurt"), purse]

# --- For the player ----------------------------------------------------------------------------------------

static func describe_part(part: String, policy: Dictionary) -> String:
	match part:
		"levy":
			return {"militia_only": "Levy: towns guard themselves, and no one is called away.", "shield_families": "Levy: in war, the best trained are called.", "house_quotas": "Levy: in war, every town owes the crown fighters.", "paid_companies": "Levy: in war, the crown asks for fighters and pays them."}[policy[part]]
		"doctrine":
			return "It fights by %s, and buys up %s." % [EconomyBalance.NATION_DOCTRINES[policy[part]]["name"], ", ".join((EconomyBalance.NATION_DOCTRINES[policy[part]]["goods"] as Array).map(func(good: String) -> String: return ProductLines.name_good(good)))]
		"arming":
			return {"self_armed": "Arms: each finds its own.", "town_standard": "Arms: the crown looks each year for an arm for every defender.", "crown_steel": "Arms: only the crown may trade steel, mail and plate."}[policy[part]]
		"conduct":
			return {"plunder": "War: its fighters keep what they take.", "protected_trade": "War: traders and stores are left alone.", "ransom_treaty": "War: captives are ransomed, not killed."}[policy[part]]
	return ""

static func get_lines(policy: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for part: String in NEUTRAL:
		if policy.has(part):
			lines.append(describe_part(part, policy))
	return lines

static func get_changes(from: Dictionary, to: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for part: String in NEUTRAL:
		if to.has(part) and from.get(part, "") != to[part]:
			lines.append(describe_part(part, to))
	return lines

static func describe_standing(city: City) -> String:
	if OwnNation.is_ruled(city):
		return "The town answers to no crown but its own."
	var standing: int = get_standing(city)
	if standing == 0:
		return "The crown thinks no better or worse of this town than another."
	return "The crown thinks %s of this town: its duty is %d%% %s." % ["well" if standing > 0 else "poorly", roundi(absf(float(standing)) * EconomyBalance.NATION_STANDING_DUTY * 100.0), "lower" if standing > 0 else "higher"]

# The summons as a card's {"lines", "buttons"}; {} when there is none.
static func get_summons(city: City) -> Dictionary:
	var summons: Dictionary = city.nation.get("summons", {}) if is_on(city) else {}
	if summons.is_empty():
		return {}
	var men: int = int(summons["men"])
	var enemy: Dictionary = get_enemy(city)
	var going: Array[int] = choose(city)
	var lines: Array = ["%s is at war%s and asks for %d fighter%s, within %d days." % [city.nation["name"], "" if enemy.is_empty() else " with %s" % enemy["name"], men, "" if men == 1 else "s", maxi(0, int(summons["day"]) - city.construction.day)]]
	var buttons: Array = []
	if going.is_empty():
		lines.append("No family can spare anyone.")
	else:
		lines.append("%s would go for %d days, with the best arms in the store. Some may be hurt or killed; the rest come back better fighters." % [", ".join(going.map(func(id: int) -> String: return city.get_household_label(id))), EconomyBalance.NATION_SERVICE_DAYS])
		buttons.append({"text": "Send them", "action": {"action": "train", "summons": SEND}})
	var coins: int = get_scutage(city, men)
	if TownLedger.get_community(city, NationCoin.COIN) >= coins:
		buttons.append({"text": "Pay %s instead" % NationCoin.name_amount(city, coins), "action": {"action": "train", "summons": PAY}})
	else:
		lines.append("Paying instead would cost %s, more than the community has." % NationCoin.name_amount(city, coins))
	buttons.append({"text": "Refuse", "action": {"action": "train", "summons": REFUSE}})
	lines.append("Refusing costs the crown's goodwill, and goodwill sets the duty on the town's trade. Without an answer, the crown takes the coin if it can.")
	return {"lines": lines, "buttons": buttons}
