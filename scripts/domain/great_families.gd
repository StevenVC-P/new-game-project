class_name GreatFamilies
extends RefCounted

# Family lines grown great (docs/CULTURE_AND_VALUES_MODEL.md, Great families): a founder's children and their
# children keep its name, and once several homes share one, the town has to reckon with them together.
#
# - A great family gets no help and no protection for being one. It is a name, a character (the values most of its
#   homes hold, and those that divide it), a trade, and how it stands with the others.
# - Two that have come to bad blood are at feud. A feud drags in homes that had no quarrel of their own, month by
#   month, until enough is mended: by a wedding between them, by the shrine, or by the player.
# - The player may judge a feud for one side, or pay for a feast of peace; and may give a great family the right to
#   its trade: no one else may take it up, and the family pays the community for it. Some hold with that, some don't.
#
# - What they fall out over is in GreatQuarrels.
#
# Kept in City.product_lines["great"]: "known" ({line: day}), "feuds" ({"a,b": {"since", "feast" (day), "left"}}) and
# "rights" ({trade: {"line", "since"}}), so a town without the lines keeps nothing. A line is its founder's id.

const KEY: String = "great"

static func is_on(city: City) -> bool:
	return TownHalls.is_on(city)

static func get_table(city: City, part: String) -> Dictionary:
	return (city.product_lines.get(KEY, {}) as Dictionary).get(part, {})

static func own_table(city: City, part: String) -> Dictionary:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	if not state.has(part):
		state[part] = {}
	return state[part]

# {line: its homes}
static func get_lines(city: City) -> Dictionary:
	var lines: Dictionary = {}
	for household: Household in city.households:
		var line: int = city.get_lineage_origin_id(household)
		if not lines.has(line):
			lines[line] = []
		lines[line].append(household)
	return lines

static func get_homes(city: City, line: int) -> Array:
	return city.households.filter(func(h: Household) -> bool: return city.get_lineage_origin_id(h) == line)

static func get_known(city: City) -> Array:
	return get_table(city, "known").keys().map(func(line: Variant) -> int: return int(line))

# "the Harrows"; "the Oakes family" where an s would not do.
static func name_line(city: City, line: int) -> String:
	var name: String = FamilyNames.pick(FamilyNames.LINEAGES, city, line, "lineage")
	return "the %s family" % name if name.ends_with("s") or name.ends_with("sh") or name.ends_with("ch") or name.ends_with("x") else "the %ss" % name

# --- What a great family is like ----------------------------------------------------------------------------

# {"holds": [values most homes hold], "divides": [[a, b]] (opposites both held)}
static func get_character(city: City, line: int) -> Dictionary:
	var homes: Array = get_homes(city, line)
	var counts: Dictionary = {}
	for household: Household in homes:
		for category: String in household.values:
			for value: String in household.values[category]:
				if HouseholdCharacter.get_strength(household, value) > 0:
					counts[value] = int(counts.get(value, 0)) + 1
	var shared: Array = counts.keys().filter(func(value: String) -> bool: return int(counts[value]) * 2 > homes.size())
	shared.sort_custom(func(a: String, b: String) -> bool: return int(counts[a]) > int(counts[b]) or (int(counts[a]) == int(counts[b]) and a < b))
	var divides: Array = []
	for group: Array in CultureValues.EXCLUSIVE_GROUPS:
		var held: Array = group.filter(func(value: String) -> bool: return int(counts.get(value, 0)) > 0)
		if held.size() >= 2:
			divides.append(held.slice(0, 2))
	return {"holds": shared.slice(0, 3), "divides": divides.slice(0, 1)}

# The trade most of its homes work at; "" for none.
static func get_trade(city: City, line: int, for_right: bool = false) -> String:
	var counts: Dictionary = {}
	for household: Household in get_homes(city, line):
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null:
			var trade: String = BuildingTiers.get_base_type(holding.type)
			# Nor is keeping the watch a trade to be shut out of.
			if for_right and (is_staple(trade) or trade == TownDefense.WATCH_POST):
				continue
			counts[trade] = int(counts.get(trade, 0)) + 1
	var best: String = ""
	for trade: String in counts:
		if best == "" or int(counts[trade]) > int(counts[best]) or (int(counts[trade]) == int(counts[best]) and trade < best):
			best = trade
	return best

# No one family may hold what everyone eats and burns.
static func is_staple(trade: String) -> bool:
	return str((EconomyBalance.PRODUCTION.get(trade, {}) as Dictionary).get("output", "")) in ["food", "wood"]

# How two lines stand: {"feeling" (the mean of every tie between their homes), "sore" (how many are bad)}.
static func get_between(city: City, first: int, second: int) -> Dictionary:
	var total: int = 0
	var ties: int = 0
	var sore: int = 0
	for pair: Array in [[first, second], [second, first]]:
		for household: Household in get_homes(city, pair[0]):
			for tie: Dictionary in household.ties:
				var other: Household = city.get_household_by_id(int(tie["with"]))
				if other == null or city.get_lineage_origin_id(other) != int(pair[1]):
					continue
				total += int(tie["disposition"])
				ties += 1
				sore += 1 if int(tie["disposition"]) < 0 else 0
	return {"feeling": float(total) / float(maxi(1, ties)), "sore": sore}

# --- The month ----------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var month: int = int(city.resources.get("migration_month_index", 0))
	var lines: Dictionary = get_lines(city)
	watch_lines(city, lines)
	if get_known(city).size() >= 2:
		if GreatQuarrels.is_on(city):
			GreatQuarrels.advance_month(city, month)
		watch_feuds(city)
	for key: String in get_table(city, "feuds").keys():
		spread(city, key, month)
	take_dues(city)

static func watch_lines(city: City, lines: Dictionary) -> void:
	for line: int in lines:
		var homes: int = (lines[line] as Array).size() + QuarterHouses.count_kin(city, line)
		if get_known(city).has(line):
			continue
		if QuarterHouses.is_voice_line(city, line):
			own_table(city, "known")[str(line)] = city.construction.day
		elif homes >= EconomyBalance.GREAT_HOMES:
			own_table(city, "known")[str(line)] = city.construction.day
			city.settlement.record("great_%d" % line, "There were now %d homes of %s, and the town began to reckon with them as one" % [homes, name_line(city, line)])
	for line: int in get_known(city):
		# A great family is remembered as one until it is down to a single home, or has none left in the old town.
		var here: int = (lines.get(line, []) as Array).size()
		if here >= 2 or here == 1 and (QuarterHouses.count_kin(city, line) > 0 or QuarterHouses.is_voice_line(city, line)):
			continue
		own_table(city, "known").erase(str(line))
		for key: String in get_table(city, "feuds").keys():
			if get_sides(key).has(line):
				own_table(city, "feuds").erase(key)
		for trade: String in get_table(city, "rights").keys():
			if int(get_table(city, "rights")[trade]["line"]) == line:
				own_table(city, "rights").erase(trade)
		city.settlement.record("great_end_%d_%d" % [line, city.construction.day], "%s were no longer the family they had been" % TownHalls.capitalize(name_line(city, line)))

static func get_sides(key: String) -> Array:
	return [int(key.get_slice(",", 0)), int(key.get_slice(",", 1))]

static func watch_feuds(city: City) -> void:
	var known: Array = get_known(city)
	known.sort()
	for i in range(known.size()):
		for j in range(i + 1, known.size()):
			var key: String = "%d,%d" % [known[i], known[j]]
			var between: Dictionary = get_between(city, known[i], known[j])
			var at_feud: bool = get_table(city, "feuds").has(key)
			if not at_feud and int(between["sore"]) >= EconomyBalance.FEUD_SORE and float(between["feeling"]) < 0.0:
				own_table(city, "feuds")[key] = {"since": city.construction.day, "feast": -1}
				city.settlement.record("feud_%s_%d" % [key, city.construction.day], "Bad blood between %s and %s became a feud%s" % [name_line(city, known[i]), name_line(city, known[j]), GreatQuarrels.tell_over(city, key)])
				# The player is asked at once what the town will do about it (get_cards).
				if GreatQuarrels.is_on(city):
					city.decisions_opened += 1
			elif at_feud and (int(between["sore"]) == 0 or float(between["feeling"]) >= EconomyBalance.FEUD_MENDED):
				end_feud(city, key, "made their peace")

static func end_feud(city: City, key: String, how: String) -> void:
	own_table(city, "feuds").erase(key)
	var sides: Array = get_sides(key)
	city.settlement.record("feud_over_%s_%d" % [key, city.construction.day], "%s and %s %s" % [TownHalls.capitalize(name_line(city, sides[0])), name_line(city, sides[1]), how])

# A feud drags in others of both names, whoever is peaceable last.
static func spread(city: City, key: String, month: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, key, month, "feud"])
	if rng.randf() >= EconomyBalance.FEUD_SPREADS:
		return
	var sides: Array = get_sides(key)
	var first: Array = get_homes(city, sides[0]).filter(is_quarrelsome)
	var second: Array = get_homes(city, sides[1]).filter(is_quarrelsome)
	if first.is_empty() or second.is_empty():
		return
	var one: Household = first[rng.randi_range(0, first.size() - 1)]
	var other: Household = second[rng.randi_range(0, second.size() - 1)]
	for pair: Array in [[one, other], [other, one]]:
		if HouseholdMemory.get_disposition(pair[0], pair[1].id) > EconomyBalance.FEUD_WORST:
			HouseholdMemory.touch_tie(city, pair[0], pair[1], -1, "The feud between their families", 0, "the feud")

static func is_quarrelsome(household: Household) -> bool:
	return HouseholdCharacter.get_strength(household, "peaceable") <= 0

# A wedding between two families at feud warms both (City.form_family_by_marriage).
static func on_wedding(city: City, first: Household, second: Household) -> void:
	if not is_on(city) or second == null:
		return
	var a: int = city.get_lineage_origin_id(first)
	var b: int = city.get_lineage_origin_id(second)
	if a == b:
		return
	mend(city, a, b, "A wedding joined their families")
	if get_table(city, "feuds").has("%d,%d" % [mini(a, b), maxi(a, b)]):
		city.settlement.record("feud_wedding_%d" % city.construction.day, "%s and %s were joined by a wedding in spite of the feud" % [TownHalls.capitalize(name_line(city, a)), name_line(city, b)])

# Every quarrel between two lines a step nearer to mended.
static func mend(city: City, first: int, second: int, why: String) -> void:
	for pair: Array in [[first, second], [second, first]]:
		for household: Household in get_homes(city, pair[0]):
			for other: Household in get_homes(city, pair[1]):
				if HouseholdMemory.get_disposition(household, other.id) < 0:
					HouseholdMemory.touch_tie(city, household, other, 1, why, 0, "-")

# --- What the player may do ---------------------------------------------------------------------------------

# The town rules for one side. The feud is over; the other side holds it against the town, and against them.
static func judge_for(city: City, key: String, line: int) -> bool:
	if not get_table(city, "feuds").has(key) or not get_sides(key).has(line):
		return false
	var sides: Array = get_sides(key)
	var loser: int = sides[1] if int(sides[0]) == line else sides[0]
	for household: Household in get_homes(city, line):
		household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
		for other: Household in get_homes(city, loser):
			if HouseholdMemory.get_disposition(household, other.id) < 0:
				HouseholdMemory.touch_tie(city, household, other, 1, "The town judged for them", 0, "-")
	for household: Household in get_homes(city, loser):
		# Those who hold with law and rank take it better.
		if HouseholdCharacter.get_strength(household, "lawful") > 0 or HouseholdCharacter.get_strength(household, "deferential") > 0:
			continue
		household.contentment = maxi(0, household.contentment - 1)
		city.social.adjust_trust(household, -EconomyBalance.FEUD_JUDGED_TRUST, "a judgement against its family")
	end_feud(city, key, "were judged between: the town found for %s" % name_line(city, line))
	return true

static func get_feast_cost(city: City, key: String) -> int:
	var people: int = 0
	for line: int in get_sides(key):
		for household: Household in get_homes(city, line):
			people += household.total_population
	return city.get_food_consumption_for_population(people) * EconomyBalance.FEUD_FEAST_MEALS

static func can_feast(city: City, key: String) -> bool:
	var feud: Dictionary = get_table(city, "feuds").get(key, {})
	if feud.is_empty():
		# Families only at odds: a feast puts their quarrel off.
		var last: int = int(get_table(city, "quarrels").get(key, -EconomyBalance.QUARREL_REST_DAYS))
		return city.construction.day - last >= EconomyBalance.FEUD_FEAST_DAYS and GreatQuarrels.get_at_odds(city).has(key) and TownLedger.get_community(city, "food") >= get_feast_cost(city, key)
	return (int(feud["feast"]) < 0 or city.construction.day - int(feud["feast"]) >= EconomyBalance.FEUD_FEAST_DAYS) and TownLedger.get_community(city, "food") >= get_feast_cost(city, key)

static func feast(city: City, key: String) -> bool:
	if not can_feast(city, key):
		return false
	city.remove_resource("food", get_feast_cost(city, key), "feast")
	if get_table(city, "feuds").has(key):
		get_table(city, "feuds")[key]["feast"] = city.construction.day
	else:
		own_table(city, "quarrels")[key] = city.construction.day
	var sides: Array = get_sides(key)
	mend(city, sides[0], sides[1], "They ate at one table for the town's sake")
	return true

# The right to a trade. How a family takes one being given: 1 holds with it, -1 against.
static func get_view(household: Household) -> int:
	var view: int = 0
	for value: String in EconomyBalance.RIGHTS_LIKED:
		view += HouseholdCharacter.get_strength(household, value)
	for value: String in EconomyBalance.RIGHTS_DISLIKED:
		view -= HouseholdCharacter.get_strength(household, value)
	return signi(view)

static func get_right(city: City, line: int) -> String:
	for trade: String in get_table(city, "rights"):
		if int(get_table(city, "rights")[trade]["line"]) == line:
			return trade
	return ""

static func give_right(city: City, line: int) -> bool:
	var trade: String = get_trade(city, line, true)
	if not is_on(city) or not get_known(city).has(line) or trade == "" or get_right(city, line) != "" or get_table(city, "rights").has(trade):
		return false
	own_table(city, "rights")[trade] = {"line": line, "since": city.construction.day}
	for household: Household in city.households:
		var change: int = 1 if city.get_lineage_origin_id(household) == line else mini(0, get_view(household))
		household.contentment = clampi(household.contentment + change, 0, EconomyBalance.MAX_CONTENTMENT)
	city.settlement.record("right_%s_%d" % [trade, city.construction.day], "The town gave %s the right to the %s's trade" % [name_line(city, line), FamilyInitiative.describe_type(trade, false)])
	return true

static func take_right(city: City, line: int) -> bool:
	var trade: String = get_right(city, line)
	if trade == "":
		return false
	own_table(city, "rights").erase(trade)
	for household: Household in get_homes(city, line):
		household.contentment = maxi(0, household.contentment - 1)
		city.social.adjust_trust(household, -EconomyBalance.FEUD_JUDGED_TRUST, "a right taken back")
	city.settlement.record("right_over_%s_%d" % [trade, city.construction.day], "The town took back the right to the %s's trade" % FamilyInitiative.describe_type(trade, false))
	return true

# Whether another family holds the right to a trade (FamilyInitiative.is_vetoed). Those already at it keep it.
static func is_barred(city: City, household: Household, trade: String) -> bool:
	var rights: Dictionary = get_table(city, "rights")
	if rights.is_empty():
		return false
	var right: Dictionary = rights.get(BuildingTiers.get_base_type(trade), {})
	return not right.is_empty() and int(right["line"]) != city.get_lineage_origin_id(household)

# What a right is worth to the community each month: each home at the trade gives up goods of its own.
static func take_dues(city: City) -> void:
	for trade: String in get_table(city, "rights"):
		for household: Household in get_homes(city, int(get_table(city, "rights")[trade]["line"])):
			var holding: Building = FamilyInitiative.get_holding(city, household)
			if holding == null or BuildingTiers.get_base_type(holding.type) != trade:
				continue
			var owed: float = EconomyBalance.RIGHTS_DUES
			var goods: Array = household.stores_share.keys()
			goods.sort()
			for good: String in goods:
				# Not the food it eats or the wood it burns.
				var each: float = TownMarket.get_base_price(good)
				if owed <= 0.0 or good == "food" or good == "wood" or each <= 0.0:
					continue
				var given: int = mini(TownLedger.get_share(household, good), ceili(owed / each))
				TownLedger.set_share(household, good, TownLedger.get_share(household, good) - given)
				owed -= float(given) * each

# --- For the player -----------------------------------------------------------------------------------------

# {"feud": key, "judge": line}, {"feud": key, "feast": true}, {"give_right": line} or {"take_right": line}
# (TownDefense.set_training).
static func answer(city: City, change: Dictionary) -> void:
	if change.has("feud") and change.has("judge"):
		judge_for(city, str(change["feud"]), int(change["judge"]))
	elif change.has("feud") and change.has("feast"):
		feast(city, str(change["feud"]))
	elif change.has("feud") and change.has("leave") and get_table(city, "feuds").has(str(change["feud"])):
		get_table(city, "feuds")[str(change["feud"])]["left"] = true
	elif change.has("give_right"):
		give_right(city, int(change["give_right"]))
	elif change.has("take_right"):
		take_right(city, int(change["take_right"]))

static func get_blocks(city: City) -> Array:
	if not is_on(city) or get_known(city).is_empty():
		return []
	var blocks: Array = [{"kind": "heading", "text": "Great families"}]
	for key: String in get_table(city, "feuds"):
		blocks.append(get_feud_card(city, key))
	blocks.append_array(GreatQuarrels.get_blocks(city))
	var known: Array = get_known(city)
	known.sort_custom(func(a: int, b: int) -> bool: return get_homes(city, a).size() > get_homes(city, b).size() or (get_homes(city, a).size() == get_homes(city, b).size() and a < b))
	for line: int in known:
		blocks.append(get_card(city, line))
	return blocks

# A feud no one has answered yet, for the Overview (overview_page.gd). Judging, feasting or leaving it be puts it away; it
# stays on the Community page.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not GreatQuarrels.is_on(city):
		return cards
	for key: String in get_table(city, "feuds"):
		var feud: Dictionary = get_table(city, "feuds")[key]
		if feud.has("left") or int(feud["feast"]) >= 0:
			continue
		var card: Dictionary = get_feud_card(city, key)
		var sides: Array = get_sides(key)
		var lines: Array = (GreatQuarrels.weigh(city, sides[0], sides[1])["causes"] as Array).map(func(cause: Dictionary) -> String: return str(cause["text"]))
		cards.append({"title": card["title"], "alert": false, "lines": lines + card["lines"] + card["muted"], "buttons": card["buttons"] + [{"text": "Leave them to it", "action": {"action": "train", "feud": key, "leave": true}}]})
	return cards

static func get_feud_card(city: City, key: String) -> Dictionary:
	var sides: Array = get_sides(key)
	var buttons: Array = []
	for line: int in sides:
		buttons.append({"text": "Judge for %s" % name_line(city, line), "action": {"action": "train", "feud": key, "judge": line}})
	if can_feast(city, key):
		buttons.append({"text": "Pay for a feast of peace (%d food)" % get_feast_cost(city, key), "action": {"action": "train", "feud": key, "feast": true}})
	return {"kind": "card", "title": "%s and %s are at feud" % [TownHalls.capitalize(name_line(city, sides[0])), name_line(city, sides[1])], "lines": ["%d bad feelings between their homes, and the feud draws in more. Families at odds are slow to help one another." % int(get_between(city, sides[0], sides[1])["sore"])], "buttons": buttons, "columns": 1, "muted": ["A judgement ends it at once, and the losing side resents it. A feast mends each quarrel a little. A wedding or a shrine does too."]}

static func get_card(city: City, line: int) -> Dictionary:
	var homes: Array = get_homes(city, line)
	var people: int = homes.reduce(func(sum: int, h: Household) -> int: return sum + h.total_population, 0)
	var character: Dictionary = get_character(city, line)
	var trade: String = get_trade(city, line)
	var lines: Array = ["Homes: %s." % ", ".join(homes.slice(0, 6).map(func(h: Household) -> String: return FamilyNames.get_head(city, h)))]
	for household: Household in homes:
		var speaks: String = QuarterHouses.describe(city, household)
		if speaks != "":
			lines.append("%s: %s" % [FamilyNames.get_head(city, household), speaks])
	if trade != "":
		lines.append("Trade: mostly %s." % FamilyInitiative.describe_type(trade, false))
	if not (character["holds"] as Array).is_empty():
		lines.append("Known for: %s." % ", ".join((character["holds"] as Array).map(CultureValues.get_display_name)).to_lower())
	for pair: Array in character["divides"]:
		lines.append("Divided: some %s, some %s." % [CultureValues.get_display_name(pair[0]).to_lower(), CultureValues.get_display_name(pair[1]).to_lower()])
	var buttons: Array = []
	var may: String = get_trade(city, line, true)
	var right: String = get_right(city, line)
	if right != "":
		lines.append("Holds the right to the %s's trade, and pays the community for it." % FamilyInitiative.describe_type(right, false))
		buttons.append({"text": "Take back the right", "action": {"action": "train", "take_right": line}})
	elif may != "" and not get_table(city, "rights").has(may):
		var others: Array = city.households.filter(func(h: Household) -> bool: return city.get_lineage_origin_id(h) != line)
		buttons.append({"text": "Right to the %s: %d for, %d against" % [FamilyInitiative.describe_type(may, false), others.filter(func(h: Household) -> bool: return get_view(h) > 0).size(), others.filter(func(h: Household) -> bool: return get_view(h) < 0).size()], "action": {"action": "train", "give_right": line}})
	var kin: int = QuarterHouses.count_kin(city, line)
	var tag: String = "%d %s, %d people" % [homes.size(), "home" if homes.size() == 1 else "homes", people]
	if kin > 0:
		# A small place's further homes are counted as a quarter too, but nobody there would call them one.
		tag = "%d homes" % (homes.size() + kin) + (", %d of them in the quarters" % kin if city.settlement.stage >= SettlementStage.TOWN else "")
	return {"kind": "card", "title": TownHalls.capitalize(name_line(city, line)), "tag": tag, "lines": lines, "buttons": buttons, "columns": 1, "muted": [] if buttons.is_empty() or right != "" else ["With the right, no other family may take the trade up; the community is paid each month. If they fall short, so does the town."]}
