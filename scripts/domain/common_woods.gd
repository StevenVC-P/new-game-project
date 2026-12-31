class_name CommonWoods
extends RefCounted

# The town's woods as a commons (docs/MIDDLE_YEARS.md; the switch "common_woods", on by default).
# Why: grown towns fell apart in their seventh and eighth years because they had cut down the woods they
# lived on. Each cutter fells the tree nearest it and walks farther for the next, so a cutter brought in
# 118 wood a month in the first year and 43 in the eighth. No wood, no tools; no tools, no farms.
#
# The player sets the town's rule for its woods:
# - fell freely (as before): the most wood now, and the woods near the town are gone in a few years;
# - coppice: trees are cut above the root and grow again from the stool. Less wood a day, for good, and
#   the game keeps its cover;
# - coppice and plant: every family also gives some days each spring to planting open ground near the cutters.
#
# A rule is worth what families' keeping of it is worth. One that doesn't hold with the common good, or
# doesn't trust the leaders, cuts green wood to the root when no one is looking. The player may let it
# pass, and others take note; talk to it, if it will listen; or fine it, which it won't forget.
#
# Saved in City.common_woods: "rule", "since" (the day it was set), "slack" (how far others have seen it
# broken and let pass), "heeds" ({family id: the day until which it keeps the rule, once dealt with}),
# "caught" ({family, day}: a breaker waiting on the player), "quiet" (the day the woods may be raised again),
# "planted" (tiles, last spring) and "news" ({day, lines}). A coppiced tile carries "stool" on the town map.

const SWITCH: String = "common_woods"
const FREE: String = "free"
const COPPICE: String = "coppice"
const PLANT: String = "plant"
const RULES: Array[String] = [FREE, COPPICE, PLANT]
const RULE_NAMES: Dictionary = {FREE: "Fell freely", COPPICE: "Coppice the woods", PLANT: "Coppice and plant"}
const PASS: String = "pass"
const TALK: String = "talk"
const FINE: String = "fine"
const STOOL: String = "stool"
const CAUGHT_LINES: Array[String] = [
	"%s says the tree was already falling. It seems to have fallen into several neat lengths.",
	"%s was only seeing whether the axe was sharp. It was.",
	"%s had understood the rule to be for other people.",
	"%s says the wood was a gift from the forest. The forest has not confirmed it.",
]

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH) and city.influence.enabled and city.woodland.has_map()

static func get_rule(city: City) -> String:
	return str(city.common_woods.get("rule", FREE))

static func is_coppiced(city: City) -> bool:
	return get_rule(city) != FREE and is_on(city)

# --- Keeping the rule -------------------------------------------------------------------------------

# How far a family leans toward keeping the rule: its ways, its trust in the leaders, and what it has seen
# others get away with.
static func get_heed(city: City, household: Household) -> float:
	return EconomyBalance.WOODS_HEED + TownCompact.get_giving_lean(household) + LandWays.get_heed(city, household) - float(city.common_woods.get("slack", 0.0))

static func heeds(city: City, household: Household) -> bool:
	if household == null or city.construction.day < int((city.common_woods.get("heeds", {}) as Dictionary).get(household.id, -1)):
		return true
	return get_heed(city, household) >= 0.0

static func get_breakers(city: City) -> Array[Household]:
	var breakers: Array[Household] = []
	for building: Building in city.woodland.get_woodcutters():
		var household: Household = city.get_household_by_id(building.assigned_household_id)
		if household != null and not heeds(city, household) and not breakers.has(household):
			breakers.append(household)
	breakers.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	return breakers

# Whether the wood this workplace cuts is coppiced: by the town's rule, or by a family's own way with the land (LandWays).
static func spares(city: City, building: Building) -> bool:
	var household: Household = city.get_household_by_id(building.assigned_household_id)
	return heeds(city, household) if is_coppiced(city) else LandWays.spares(city, household)

# Cutting above the root is slower work.
static func get_pace(city: City, building: Building) -> float:
	return EconomyBalance.COPPICE_PACE if spares(city, building) else 1.0

# --- The woods --------------------------------------------------------------------------------------

# A stool is left alone until its shoots are worth cutting (TownWoodland.is_fellable), by those who keep
# the rule and those who don't: green shoots burn badly.
static func is_ready(tile: Dictionary) -> bool:
	return not tile.has(STOOL) or int(tile.get("timber", 0)) >= EconomyBalance.COPPICE_READY

# The first day of spring (TownWoodland.advance_day): shoots grow fast from old roots.
static func grow_stools(city: City) -> bool:
	var grown: bool = false
	for row: Array in city.local_map:
		for data: Dictionary in row:
			if data.has(STOOL) and data.get("has_trees", false) == true and int(data.get("timber", 0)) < EconomyBalance.COPPICE_FULL:
				data["timber"] = mini(EconomyBalance.COPPICE_FULL, int(data["timber"]) + EconomyBalance.COPPICE_GROWTH_PER_YEAR)
				grown = true
	return grown

# How long the woods within a cutter's day last at today's pace: {"years" (99 when they keep up),
# "timber", "a_year" (what the cutters take), "grows" (what comes back), "cutters"}.
static func get_outlook(city: City) -> Dictionary:
	var timber: int = 0
	var grows: int = 0
	var a_year: float = 0.0
	var seen: Dictionary = {}
	var reach: int = int(EconomyBalance.WOODCUTTER_FULL_DISTANCE) + 2
	var cutters: Array[Building] = city.woodland.get_woodcutters()
	for building: Building in cutters:
		a_year += city.get_base_building_output_amount(building.type) * float(Calendar.DAYS_PER_YEAR) * city.get_work_time_factor(building) * city.woodland.get_felling_factor(building)
		var middle: Vector2i = TownLogistics.center_tile(building.tile, building.size)
		for y in range(middle.y - reach, middle.y + reach + 1):
			for x in range(middle.x - reach, middle.x + reach + 1):
				var tile: Vector2i = Vector2i(x, y)
				if seen.has(tile) or not city.woodland.is_wooded(tile) or city.woodland.is_protected(tile):
					continue
				seen[tile] = true
				var data: Dictionary = city.woodland.tile_data(tile)
				timber += TownWoodland.get_timber(data)
				if data.has(STOOL) or is_coppiced(city):
					grows += EconomyBalance.COPPICE_GROWTH_PER_YEAR
	var net: float = a_year - float(grows)
	return {"years": 99.0 if net <= 0.0 else float(timber) / net, "timber": timber, "a_year": a_year, "grows": grows, "cutters": cutters.size()}

# --- Planting --------------------------------------------------------------------------------------

# Whether a family is out planting today and does no other work (City.skips_work_today).
static func is_planting(city: City, household: Household) -> bool:
	return get_rule(city) == PLANT and household != null and city.get_day_of_year() <= EconomyBalance.PLANTING_DAYS and is_on(city) and heeds(city, household)

# The day the planting is done: open ground nearest the cutters becomes young coppice, but not at anyone's door. A blind player
# who planned a street watched the families plant a wood in the middle of it.
static func plant(city: City) -> int:
	var hands: int = city.households.filter(func(h: Household) -> bool: return heeds(city, h)).size()
	var wanted: int = hands * EconomyBalance.PLANTED_PER_FAMILY
	var reach: int = int(EconomyBalance.WOODCUTTER_FULL_DISTANCE)
	var town: Array[Rect2i] = [Rect2i(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE).grow(EconomyBalance.PLANTING_CLEAR_TILES)]
	for building: Building in city.buildings:
		town.append(Rect2i(building.tile, building.size).grow(EconomyBalance.PLANTING_CLEAR_TILES))
	for project: ConstructionProject in city.construction.projects:
		town.append(Rect2i(project.tile, project.size).grow(EconomyBalance.PLANTING_CLEAR_TILES))
	var spots: Dictionary = {}
	for building: Building in city.woodland.get_woodcutters():
		var middle: Vector2i = TownLogistics.center_tile(building.tile, building.size)
		for y in range(middle.y - reach, middle.y + reach + 1):
			for x in range(middle.x - reach, middle.x + reach + 1):
				var tile: Vector2i = Vector2i(x, y)
				if city.woodland.is_inside(tile) and city.woodland.can_forest(tile) and not city.woodland.is_marked(tile) and not town.any(func(ground: Rect2i) -> bool: return ground.has_point(tile)):
					spots[tile] = mini(int(spots.get(tile, 1 << 30)), (tile - middle).length_squared())
	var order: Array = spots.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return TownWoodland.is_before(a, b) if int(spots[a]) == int(spots[b]) else int(spots[a]) < int(spots[b]))
	var planted: int = 0
	for tile: Vector2i in order.slice(0, wanted):
		city.woodland.plant(tile)
		city.woodland.tile_data(tile)[STOOL] = true
		planted += 1
	return planted

# --- Day by day -------------------------------------------------------------------------------------

# Returns whether the woods changed (TownWoodland.advance_day).
static func advance_day(city: City) -> bool:
	# Without a rule there may still be families who cut to let it grow again.
	if not is_on(city) or city.common_woods.is_empty() and not LandWays.is_on(city):
		return false
	var changed: bool = false
	if city.get_day_of_year() == 1:
		changed = grow_stools(city)
	if get_rule(city) == PLANT and city.get_day_of_year() == EconomyBalance.PLANTING_DAYS:
		city.common_woods["planted"] = plant(city)
		changed = changed or int(city.common_woods["planted"]) > 0
	# Once a season someone is caught, if anyone is breaking the rule.
	if is_coppiced(city) and not city.common_woods.has("caught") and city.construction.day % EconomyBalance.WOODS_WATCH_DAYS == 0:
		var breakers: Array[Household] = get_breakers(city)
		if not breakers.is_empty():
			city.common_woods["caught"] = {"family": breakers[0].id, "day": city.construction.day}
	# Left unanswered, it was let pass.
	if city.common_woods.has("caught") and city.construction.day - int(city.common_woods["caught"]["day"]) >= EconomyBalance.PETITION_EXPIRY_DAYS:
		answer(city, PASS)
	return changed

# --- What the player does ---------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"rule":
			set_rule(city, str(option["rule"]))
		"later":
			city.common_woods["quiet"] = city.construction.day + EconomyBalance.WOODS_QUIET_DAYS
		"caught":
			answer(city, str(option["answer"]))

static func set_rule(city: City, rule: String) -> void:
	if not RULES.has(rule) or rule == get_rule(city):
		return
	city.common_woods["rule"] = rule
	city.common_woods["since"] = city.construction.day
	city.common_woods.erase("caught")
	# Cutters look again at what they may cut.
	city.woodland.land_version += 1
	LandWays.on_woods_rule(city, rule != FREE)
	if rule != FREE:
		city.settlement.record("common_woods", "The town took up a rule for its woods")

static func will_listen(household: Household) -> bool:
	return household.trust >= 0

static func answer(city: City, how: String) -> void:
	if not city.common_woods.has("caught"):
		return
	var household: Household = city.get_household_by_id(int(city.common_woods["caught"]["family"]))
	city.common_woods.erase("caught")
	if household == null:
		return
	var name: String = city.get_household_label(household.id)
	var lines: Array[String] = []
	var kept: Dictionary = city.common_woods.get("heeds", {})
	YearTale.note_did(city, how if how == TALK or how == FINE else PASS)
	match how:
		TALK:
			if will_listen(household):
				kept[household.id] = city.construction.day + EconomyBalance.WOODS_TALK_DAYS
				lines.append("%s heard you out, and leaves the young stumps to grow back." % name)
			else:
				slacken(city)
				lines.append("%s heard you out, and went on cutting. The neighbours saw it." % name)
		FINE:
			var fine: int = mini(EconomyBalance.WOODS_FINE, TownLedger.get_share(household, "food"))
			TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") - fine)
			city.social.adjust_trust(household, -EconomyBalance.WOODS_FINE_GRUDGE, "the leaders fined it over the woods")
			kept[household.id] = city.construction.day + EconomyBalance.WOODS_FINE_DAYS
			city.common_woods["slack"] = maxf(0.0, float(city.common_woods.get("slack", 0.0)) - EconomyBalance.WOODS_SLACK_STEP)
			lines.append("%s paid %d food to the common store and has said very little since." % [name, fine] if fine > 0 else "%s had nothing to be fined, so the gathering said what it thought instead, one after another." % name)
		_:
			slacken(city)
			lines.append("Nothing was said to %s. Others have noticed that nothing was said." % name)
	city.common_woods["heeds"] = kept
	city.common_woods["news"] = {"day": city.construction.day, "lines": lines}

static func slacken(city: City) -> void:
	city.common_woods["slack"] = minf(EconomyBalance.WOODS_SLACK_MOST, float(city.common_woods.get("slack", 0.0)) + EconomyBalance.WOODS_SLACK_STEP)

# --- What the player reads ---------------------------------------------------------------------------

static func describe_outlook(outlook: Dictionary) -> String:
	if int(outlook["cutters"]) == 0:
		return "No one cuts wood now."
	if float(outlook["years"]) >= 20.0:
		return "The woods near the cutters keep up with the axe."
	return "At this pace the woods near the cutters last about %s." % ("another year" if float(outlook["years"]) < 1.5 else "%d years" % roundi(float(outlook["years"])))

static func get_rule_buttons(city: City) -> Array:
	return RULES.map(func(rule: String) -> Dictionary: return {"text": RULE_NAMES[rule], "toggle": true, "active": get_rule(city) == rule, "action": {"action": "common_woods", "do": "rule", "rule": rule}})

static func count_keepers(city: City) -> int:
	return city.households.filter(func(h: Household) -> bool: return heeds(city, h)).size()

static func get_rule_lines(city: City) -> Array:
	return [
		"Coppiced, trees are cut above the root and grow again: a tenth less wood a day, but it lasts.",
		"Planting takes every family %d days each spring." % EconomyBalance.PLANTING_DAYS,
		"%d of %d families would keep a rule; the rest cut green wood when no one is looking." % [count_keepers(city), city.households.size()]]

# The Planning page's card.
static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var lines: Array = [describe_outlook(get_outlook(city))] + get_rule_lines(city)
	if int(city.common_woods.get("planted", 0)) > 0:
		lines.append("Last spring's planting: %d plots." % int(city.common_woods["planted"]))
	return [{"kind": "card", "title": "The town's woods", "tag": RULE_NAMES[get_rule(city)].to_lower(), "lines": lines, "buttons": get_rule_buttons(city), "columns": 1}]

# Cards for Needs attention: {"title", "lines", "buttons", "alert"}.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var news: Dictionary = city.common_woods.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "In the woods", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	if city.common_woods.has("caught"):
		var household: Household = city.get_household_by_id(int(city.common_woods["caught"]["family"]))
		if household != null:
			var name: String = city.get_household_label(household.id)
			var others: int = get_breakers(city).size() - 1
			var fine: int = mini(EconomyBalance.WOODS_FINE, TownLedger.get_share(household, "food"))
			cards.append({"title": "%s was caught cutting green wood" % name, "lines": [
				CAUGHT_LINES[absi(hash([household.id, city.common_woods["caught"]["day"]])) % CAUGHT_LINES.size()] % name,
				"What it cuts to the root won't grow again.%s" % ("" if others <= 0 else " %d other cutter%s the same." % [others, " does" if others == 1 else "s do"]),
				"Talk: it %s." % ("would listen, for a season or two" if will_listen(household) else "doesn't trust the leaders, and won't listen"),
				"%s: it keeps the rule for a year, others think again, and it won't forget." % ("Fine it" if fine > 0 else "Shame it, having no food to fine"),
				"Let it pass: families begin to think the rule is for others."],
				"buttons": [
					{"text": "Talk to them", "action": {"action": "common_woods", "do": "caught", "answer": TALK}},
					{"text": "Fine them %d food" % fine if fine > 0 else "Shame them before the town", "action": {"action": "common_woods", "do": "caught", "answer": FINE}},
					{"text": "Let it pass", "action": {"action": "common_woods", "do": "caught", "answer": PASS}}], "alert": true})
	if get_rule(city) != FREE or city.construction.day < int(city.common_woods.get("quiet", 0)):
		return cards
	var outlook: Dictionary = get_outlook(city)
	# A founding camp hears it only when the end is near: the rule for the woods opens with the hamlet (GrowingMenus).
	var warns: float = EconomyBalance.WOODS_WARN_YEARS if GrowingMenus.is_open(city, GrowingMenus.WORKS) else 1.0
	if int(outlook["cutters"]) > 0 and float(outlook["years"]) < warns:
		cards.append({"title": "The town is cutting down its woods", "lines": [describe_outlook(outlook), "After that every log is a longer walk, and hearths, tools and homes all wait on wood."] + get_rule_lines(city), "buttons": [
			{"text": RULE_NAMES[COPPICE], "action": {"action": "common_woods", "do": "rule", "rule": COPPICE}},
			{"text": RULE_NAMES[PLANT], "action": {"action": "common_woods", "do": "rule", "rule": PLANT}},
			{"text": "Fell freely for now", "action": {"action": "common_woods", "do": "later"}}], "alert": float(outlook["years"]) < 2.0})
	return cards
