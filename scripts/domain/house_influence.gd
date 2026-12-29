class_name HouseInfluence
extends RefCounted

# The houses a larger town reckons with, and what they move (docs/CITY_QUARTERS.md, Houses of influence; owner, 2026-12-29:
# "named families in larger towns/cities, that influence culture, military, economy. But those families can rise and fall").
#
# - The houses are the lines the town already knows: great families and those who speak for a quarter (GreatFamilies,
#   QuarterHouses). Each stands somewhere in three spheres, and only by what it really has: goods, a quarter that looks to
#   it and a right in trade; followers, a quarter and the Speaker's place in beliefs; skill at arms, posts kept and fights
#   won or lost in arms. Each is its share of what the town's named families have, so one rises as another falls.
# - Standing follows what a house has slowly (HOUSE_SETTLES), so a lost year shows and a lucky month doesn't.
# - One house leads each sphere, if any is strong enough, and it moves OTHER people. Its beliefs are taught by its example
#   (LivedBy). Its trade draws families and is learned faster by everyone at it. With its people in the line the town's
#   fighters hold longer and drill better. None of it helps the house itself: those it draws into its trade share its market.
# - It gets no protection. A house that hungers, dies out, loses its followers or a fight comes down, and is told of.
#
# Kept with the great families, in City.product_lines["great"]: "standing" ({line: {sphere: {part: points}}}), "past" (the same,
# each quarter of the last year), "leads" ({sphere: {"line", "since", "strength", "what"}}) and "renown" ({line: points}).
# What a house has is counted in every town that knows its lines; whether leading does anything is PART's to say.

const PART: String = "house_influence"
const BELIEFS: String = "beliefs"
const TRADE: String = "trade"
const ARMS: String = "arms"
const SPHERES: Array[String] = [BELIEFS, TRADE, ARMS]
const NAMES: Dictionary = {BELIEFS: "Beliefs", TRADE: "Trade", ARMS: "Arms"}
# Why a house stands higher or lower than it did, by what changed most.
const RISES: Dictionary = {
	"goods": "it holds more of what families own", "quarter": "more families in the quarters look to it", "right": "the town gave it the right to its trade",
	"following": "more neighbours think well of it", "office": "one of them speaks for the gathering",
	"skill": "more of them know how to fight", "watch": "they keep more of the watch", "renown": "a fight was won with them in the line",
}
const FALLS: Dictionary = {
	"goods": "it holds less of what families own", "quarter": "fewer families in the quarters look to it", "right": "it no longer has the right to its trade",
	"following": "fewer neighbours think well of it", "office": "none of them speaks for the gathering now",
	"skill": "others know more of fighting", "watch": "they keep less of the watch", "renown": "a fight won is forgotten, or one was lost with them in the line",
}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and GreatFamilies.is_on(city)

# A town large enough that its families are known by house and by number, and no longer one by one.
static func is_shown(city: City) -> bool:
	return GreatFamilies.is_on(city) and TownQuarters.get_town_families(city) >= EconomyBalance.HOUSES_FROM and not GreatFamilies.get_known(city).is_empty()

# --- What each has ------------------------------------------------------------------------------------------

# {line: {sphere: {part: points}}}, as things are today.
static func measure(city: City) -> Dictionary:
	var known: Array = GreatFamilies.get_known(city)
	var found: Dictionary = {}
	for line: int in known:
		found[line] = {BELIEFS: {}, TRADE: {}, ARMS: {}}
	if known.is_empty():
		return found
	var sums: Dictionary = {"goods": {}, "following": {}, "skill": {}}
	var all: Dictionary = {"goods": 0.0, "following": 0.0, "skill": 0.0}
	var following: Dictionary = {}
	for entry: Dictionary in TownRegard.get_ranked(city, city.households.size()) if city.social.enabled else []:
		following[(entry["household"] as Household).id] = maxf(0.0, float(entry["influence"]["regard"]) + float(entry["influence"]["following"]))
	var families: float = maxf(1.0, float(TownQuarters.get_town_families(city)))
	var speaker: Household = TownRegard.get_speaker(city)
	for household: Household in city.households:
		var line: int = city.get_lineage_origin_id(household)
		var has: Dictionary = {"goods": get_worth(household), "following": following.get(household.id, 0.0), "skill": get_fighting(household)}
		for part: String in has:
			all[part] += float(has[part])
			sums[part][line] = float(sums[part].get(line, 0.0)) + float(has[part])
		if not found.has(line):
			continue
		if household == speaker:
			found[line][BELIEFS]["office"] = EconomyBalance.HOUSE_OFFICE
		var quarter: Dictionary = QuarterHouses.get_spoken_for(city, household)
		if not quarter.is_empty():
			var heard: float = EconomyBalance.HOUSE_QUARTER * float(TownQuarters.count_quarter(quarter)["families"]) / families
			var rich: bool = str(QuarterHouses.get_table(city, "voices")[str(quarter["id"])]["how"]) == QuarterHouses.RICH
			# One grown rich counts first for its trade, one its neighbours trust for what it thinks.
			for side: Array in [[TRADE, rich], [BELIEFS, not rich]]:
				found[line][side[0]]["quarter"] = float(found[line][side[0]].get("quarter", 0.0)) + heard * (1.0 if side[1] else 0.5)
	var posts: Array[int] = city.defense.get_keepers()
	for line: int in known:
		for each: Array in [[TRADE, "goods", EconomyBalance.HOUSE_GOODS], [BELIEFS, "following", EconomyBalance.HOUSE_FOLLOWING], [ARMS, "skill", EconomyBalance.HOUSE_SKILL]]:
			if float(all[each[1]]) > 0.0:
				found[line][each[0]][each[1]] = float(each[2]) * float(sums[each[1]].get(line, 0.0)) / float(all[each[1]])
		if GreatFamilies.get_right(city, line) != "":
			found[line][TRADE]["right"] = EconomyBalance.HOUSE_RIGHT
		var kept: int = posts.filter(func(id: int) -> bool: return is_of(city, id, line)).size()
		if kept > 0:
			found[line][ARMS]["watch"] = EconomyBalance.HOUSE_WATCH * float(kept) / float(posts.size())
		var renown: float = float(GreatFamilies.get_table(city, "renown").get(str(line), 0.0))
		if renown != 0.0:
			found[line][ARMS]["renown"] = renown
	return found

static func is_of(city: City, id: int, line: int) -> bool:
	var household: Household = city.get_household_by_id(id)
	return household != null and city.get_lineage_origin_id(household) == line

# What a family holds of its own, in food's worth.
static func get_worth(household: Household) -> float:
	var worth: float = household.larder
	for good: String in household.stores_share:
		if good != "food":
			worth += float(TownLedger.get_share(household, good)) * TownMarket.get_base_price(good)
	return worth

static func get_fighting(household: Household) -> float:
	return household.military_proficiency.values().reduce(func(sum: float, level: float) -> float: return sum + level, 0.0) + (EconomyBalance.HOUSE_SHIELD if HouseholdCharacter.get_strength(household, "shield") > 0 else 0.0)

static func total(parts: Dictionary) -> float:
	return clampf(parts.values().reduce(func(sum: float, points: float) -> float: return sum + points, 0.0), 0.0, 100.0)

# --- The month ----------------------------------------------------------------------------------------------

# After the great families' own month, which says who they are.
static func advance_month(city: City) -> void:
	if not GreatFamilies.is_on(city):
		return
	var renown: Dictionary = GreatFamilies.get_table(city, "renown")
	for line: String in renown.keys():
		renown[line] = float(renown[line]) * EconomyBalance.HOUSE_FORGETS
		if absf(float(renown[line])) < 0.5 or not GreatFamilies.get_known(city).has(int(line)):
			renown.erase(line)
	if not is_shown(city):
		return
	var month: int = int(city.resources.get("migration_month_index", 0))
	var found: Dictionary = measure(city)
	var standing: Dictionary = GreatFamilies.own_table(city, "standing")
	for line: String in standing.keys():
		if not found.has(int(line)):
			standing.erase(line)
	for line: int in found:
		if not standing.has(str(line)):
			standing[str(line)] = found[line]
			continue
		for sphere: String in SPHERES:
			var parts: Dictionary = standing[str(line)][sphere]
			for part: String in found[line][sphere]:
				parts.get_or_add(part, 0.0)
			for part: String in parts.keys():
				parts[part] = lerpf(float(parts[part]), float((found[line][sphere] as Dictionary).get(part, 0.0)), EconomyBalance.HOUSE_SETTLES)
				if absf(float(parts[part])) < 0.05:
					parts.erase(part)
	if month % 3 == 0:
		var great: Dictionary = GreatFamilies.own_table(city, "standing")
		var past: Dictionary = GreatFamilies.own_table(city, "past")
		past[str(month)] = great.duplicate(true)
		for then: String in past.keys():
			if month - int(then) > 12:
				past.erase(then)
	choose_leads(city)

static func choose_leads(city: City) -> void:
	var leads: Dictionary = GreatFamilies.own_table(city, "leads")
	var standing: Dictionary = GreatFamilies.get_table(city, "standing")
	for sphere: String in SPHERES:
		var best: int = -1
		for line: String in standing:
			if best < 0 or get_points(city, int(line), sphere) > get_points(city, best, sphere) or (get_points(city, int(line), sphere) == get_points(city, best, sphere) and int(line) < best):
				best = int(line)
		var held: int = int((leads.get(sphere, {}) as Dictionary).get("line", -1))
		var holds: float = get_points(city, held, sphere) if standing.has(str(held)) else 0.0
		# Whoever leads goes on leading until another is clearly before it, so the two don't change places every month.
		if holds >= EconomyBalance.HOUSE_LEADS_FROM and get_points(city, best, sphere) < holds + EconomyBalance.HOUSE_OUSTS:
			best = held
		elif best < 0 or get_points(city, best, sphere) < EconomyBalance.HOUSE_LEADS_FROM:
			if held >= 0:
				tell(city, sphere, "%s no longer led the town in %s, and no other house did" % [TownHalls.capitalize(GreatFamilies.name_line(city, held)), NAMES[sphere].to_lower()])
			leads.erase(sphere)
			continue
		if best != held:
			leads[sphere] = {"line": best, "since": city.construction.day}
			tell(city, sphere, "%s came to lead the town in %s%s" % [TownHalls.capitalize(GreatFamilies.name_line(city, best)), NAMES[sphere].to_lower(), ", in place of %s" % GreatFamilies.name_line(city, held) if held >= 0 else ""])
		leads[sphere]["strength"] = clampf(get_points(city, best, sphere) / EconomyBalance.HOUSE_FULL, 0.0, 1.0)
		leads[sphere]["what"] = GreatFamilies.get_trade(city, best) if sphere == TRADE else (GreatFamilies.get_character(city, best)["holds"] as Array).filter(LivedBy.is_taught).slice(0, 2) if sphere == BELIEFS else ""

static func tell(city: City, sphere: String, text: String) -> void:
	city.settlement.record("house_%s_%d" % [sphere, city.construction.day], text)

static func get_points(city: City, line: int, sphere: String) -> float:
	return total((GreatFamilies.get_table(city, "standing").get(str(line), {}) as Dictionary).get(sphere, {}))

static func get_lead(city: City, sphere: String) -> Dictionary:
	return GreatFamilies.get_table(city, "leads").get(sphere, {})

# --- What leading does --------------------------------------------------------------------------------------

# The house that leads in beliefs, as one more thing the town lives by (LivedBy.get_institutions). {} for none.
static func get_institution(city: City) -> Dictionary:
	var lead: Dictionary = get_lead(city, BELIEFS)
	if lead.is_empty() or (lead["what"] as Array).is_empty() or not is_on(city):
		return {}
	var felt: Dictionary = {}
	for value: String in lead["what"]:
		felt[value] = 1.0
	return {"name": "the example of %s" % GreatFamilies.name_line(city, int(lead["line"])), "felt": felt, "weight": EconomyBalance.HOUSE_TEACHES * float(lead["strength"])}

# A family looking for work leans to the trade the leading house made its name in, while times are good (FamilyInitiative).
static func add_term(city: City, occupation: String, comfort: float, terms: Array) -> void:
	var lead: Dictionary = get_lead(city, TRADE)
	if lead.is_empty() or str(lead["what"]) != BuildingTiers.get_base_type(occupation) or comfort <= 0.0 or not is_on(city):
		return
	FamilyInitiative.add(terms, EconomyBalance.HOUSE_DRAWS * float(lead["strength"]) * comfort, "%s have made a name by it" % GreatFamilies.name_line(city, int(lead["line"])))

# How much faster a trade is learned here, by anyone: 1 but for the leading house's.
static func get_learning(city: City, trade: String) -> float:
	var lead: Dictionary = get_lead(city, TRADE)
	return 1.0 + EconomyBalance.HOUSE_LEARNS * float(lead["strength"]) if not lead.is_empty() and str(lead["what"]) == trade and is_on(city) else 1.0

# The same for a quarter's livelihood (QuarterLife.work).
static func get_quarter_learning(city: City, livelihood: String) -> float:
	var trade: String = str(get_lead(city, TRADE).get("what", ""))
	return get_learning(city, trade) if trade != "" and str(TownQuarters.WORKPLACES.get(trade, "crafts")) == livelihood else 1.0

# 0-1: how strongly the house that leads in arms stands in this line of fighters. 0 with none of its people there.
static func get_front(city: City, ids: Array) -> float:
	var lead: Dictionary = get_lead(city, ARMS)
	return float(lead["strength"]) if not lead.is_empty() and is_on(city) and ids.any(func(id: int) -> bool: return is_of(city, id, int(lead["line"]))) else 0.0

# A fight is remembered with the houses who were in it (TownBattle, TownMarch): the one that leads, or who sent the most.
static func after_fight(city: City, ids: Array, won: bool) -> void:
	if not is_shown(city):
		return
	var sent: Dictionary = {}
	for id: int in ids:
		var household: Household = city.get_household_by_id(id)
		if household != null and GreatFamilies.get_known(city).has(city.get_lineage_origin_id(household)):
			var line: int = city.get_lineage_origin_id(household)
			sent[line] = int(sent.get(line, 0)) + 1
	var head: int = int(get_lead(city, ARMS).get("line", -1))
	if not sent.has(head):
		head = -1
		for line: int in sent:
			if head < 0 or int(sent[line]) > int(sent[head]) or (int(sent[line]) == int(sent[head]) and line < head):
				head = line
	if head < 0:
		return
	var renown: Dictionary = GreatFamilies.own_table(city, "renown")
	renown[str(head)] = clampf(float(renown.get(str(head), 0.0)) + (EconomyBalance.HOUSE_WON if won else -EconomyBalance.HOUSE_LOST), -EconomyBalance.HOUSE_RENOWN_MOST, EconomyBalance.HOUSE_RENOWN_MOST)

# --- For the player -----------------------------------------------------------------------------------------

# How a house has moved in a year: {"by" (points), "why"}; {} while there is no year to look back on.
static func get_change(city: City, line: int, sphere: String) -> Dictionary:
	var past: Dictionary = GreatFamilies.get_table(city, "past")
	var then: int = -1
	for month: String in past:
		if (past[month] as Dictionary).has(str(line)) and (then < 0 or int(month) < then):
			then = int(month)
	var now: Dictionary = (GreatFamilies.get_table(city, "standing").get(str(line), {}) as Dictionary).get(sphere, {})
	if then < 0:
		return {}
	var before: Dictionary = past[str(then)][str(line)][sphere]
	var by: float = total(now) - total(before)
	var why: String = ""
	var most: float = 0.0
	for part: String in RISES:
		var moved: float = float(now.get(part, 0.0)) - float(before.get(part, 0.0))
		if moved * signf(by) > most:
			most = moved * signf(by)
			why = (RISES if by > 0.0 else FALLS)[part]
	return {"by": by, "why": why}

# 1 rising, -1 falling, 0 neither.
static func get_trend(city: City, line: int, sphere: String) -> int:
	var by: float = float(get_change(city, line, sphere).get("by", 0.0))
	return 0 if absf(by) < maxf(EconomyBalance.HOUSE_MOVES, 0.1 * get_points(city, line, sphere)) else signi(roundi(signf(by)))

# The houses, the strongest first.
static func get_ranked(city: City) -> Array:
	var lines: Array = GreatFamilies.get_table(city, "standing").keys().map(func(line: String) -> int: return int(line))
	var sums: Dictionary = {}
	for line: int in lines:
		sums[line] = SPHERES.reduce(func(sum: float, sphere: String) -> float: return sum + get_points(city, line, sphere) + (100.0 if int(get_lead(city, sphere).get("line", -1)) == line else 0.0), 0.0)
	lines.sort_custom(func(a: int, b: int) -> bool: return sums[a] > sums[b] or (sums[a] == sums[b] and a < b))
	return lines

static func get_blocks(city: City) -> Array:
	if not is_shown(city):
		return []
	var lines: Array = get_ranked(city)
	var blocks: Array = [{"kind": "heading", "text": "Houses of influence", "note": "%d" % lines.size() if not lines.is_empty() else ""}]
	if lines.is_empty():
		blocks.append({"kind": "text", "text": "The town is only beginning to reckon with its great families. By next month it will be plain who counts for what.", "muted": true})
		return blocks
	var led: Array[String] = []
	for sphere: String in SPHERES:
		if get_lead(city, sphere).is_empty():
			led.append(NAMES[sphere].to_lower())
	blocks.append({"kind": "text", "text": "They count for what they hold, who follows them and how they fight, and can lose it all." + (" No house leads in %s." % " or ".join(led) if not led.is_empty() else ""), "muted": true})
	if get_lead(city, BELIEFS).is_empty() and TownRegard.can_appoint(city) and TownRegard.get_speaker(city) == null:
		blocks.append({"kind": "text", "text": "The town has no Speaker. Whoever you name (Community page), their house will count for more in beliefs.", "muted": true})
	var others: Array = []
	for line: int in lines:
		if SPHERES.any(func(sphere: String) -> bool: return int(get_lead(city, sphere).get("line", -1)) == line):
			blocks.append(get_card(city, line))
		else:
			others.append({"kind": "expander", "id": "house_%d" % line, "title": "%s: %s" % [TownHalls.capitalize(GreatFamilies.name_line(city, line)), sum_up(city, line)], "blocks": [get_card(city, line)]})
	return blocks + others

# For a family's own page: "Of the Hales, who lead the town in arms." "" for one of no great house.
static func describe_family(city: City, household: Household) -> String:
	var line: int = city.get_lineage_origin_id(household)
	if not is_shown(city) or not GreatFamilies.get_known(city).has(line):
		return ""
	var led: Array = SPHERES.filter(func(sphere: String) -> bool: return int(get_lead(city, sphere).get("line", -1)) == line).map(func(sphere: String) -> String: return str(NAMES[sphere]).to_lower())
	return "Of %s, %s." % [GreatFamilies.name_line(city, line), "who lead the town in %s" % " and ".join(led) if not led.is_empty() else "one of the town's houses, %s" % sum_up(city, line)]

# "rising in trade", "falling in arms", "holding its place".
static func sum_up(city: City, line: int) -> String:
	var up: Array = SPHERES.filter(func(sphere: String) -> bool: return get_trend(city, line, sphere) > 0).map(func(sphere: String) -> String: return str(NAMES[sphere]).to_lower())
	var down: Array = SPHERES.filter(func(sphere: String) -> bool: return get_trend(city, line, sphere) < 0).map(func(sphere: String) -> String: return str(NAMES[sphere]).to_lower())
	var said: Array[String] = []
	if not up.is_empty():
		said.append("rising in " + " and ".join(up))
	if not down.is_empty():
		said.append("falling in " + " and ".join(down))
	return ", ".join(said) if not said.is_empty() else "holding its place"

# What a leading house moves, in the player's words. "" for one that doesn't lead there.
static func tell_effect(city: City, line: int, sphere: String) -> String:
	var lead: Dictionary = get_lead(city, sphere)
	if int(lead.get("line", -1)) != line or not is_on(city):
		return ""
	match sphere:
		BELIEFS:
			return "While homes do well, others come to believe as it does: %s. In hungry years they turn from it." % " and ".join((lead["what"] as Array).map(CultureValues.get_display_name)).to_lower() if not (lead["what"] as Array).is_empty() else "Its homes agree on too little for others to follow."
		TRADE:
			return "Families looking for work lean to %s, its trade, and all who work at it learn faster." % TownDemographics.name_trade(str(lead["what"])) if str(lead["what"]) != "" else "Its homes follow no one trade, so it draws no one to any."
	return "With its people in the line, the town's fighters stand longer and drill better."

static func get_card(city: City, line: int) -> Dictionary:
	var known: Dictionary = GreatFamilies.get_card(city, line)
	var shares: Array = []
	var lines: Array = []
	for sphere: String in SPHERES:
		var top: float = EconomyBalance.HOUSE_LEADS_FROM
		for other: String in GreatFamilies.get_table(city, "standing"):
			top = maxf(top, get_points(city, int(other), sphere))
		var trend: int = get_trend(city, line, sphere)
		var leads: bool = int(get_lead(city, sphere).get("line", -1)) == line
		var word: String = "rising" if trend > 0 else "falling" if trend < 0 else "steady" if get_points(city, line, sphere) >= 0.5 else "none"
		shares.append({"label": NAMES[sphere], "part": get_points(city, line, sphere) / top, "value": "leads, " + word if leads else word, "trend": trend})
		if leads:
			lines.append(tell_effect(city, line, sphere))
		var why: String = str(get_change(city, line, sphere).get("why", ""))
		if trend != 0 and why != "":
			lines.append("%s in %s: %s." % ["Rising" if trend > 0 else "Falling", str(NAMES[sphere]).to_lower(), why])
	known["shares"] = shares
	known["more"] = {"id": "house_more_%d" % line, "title": "Who they are", "lines": known["lines"]}
	known["lines"] = lines.filter(func(text: String) -> bool: return text != "")
	# What the right means goes with the button, once and not on every card.
	known["muted"] = []
	for button: Dictionary in known["buttons"]:
		if (button["action"] as Dictionary).has("give_right"):
			button["detail"] = "No other family could take it up, and the community is paid each month."
	return known
