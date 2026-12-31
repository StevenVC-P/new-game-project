class_name GreatQuarrels
extends RefCounted

# What two great families fall out over (docs/CULTURE_AND_VALUES_MODEL.md, Great families). Paths keep off the fields and
# land is plentiful, so until 2026-12-28 nothing made bad blood between them and a feud came to 6 games in 187.
#
# - Between each two there are causes, which anyone can read in their homes: one trade with one market for it, beliefs
#   that can't both be right, food lent and not paid back, a right to a trade the others hold against, and one name
#   speaking for a town in which the other counts for as much.
# - And there are bonds: a wedding between them, and beliefs they share.
# - Where the causes outweigh the bonds they are at odds, and the player is shown it. Sooner or later at-odds families
#   quarrel, over the heaviest cause, and every home of either name that isn't peaceable takes its own side. One such
#   quarrel cools a friendship; a second, or one between families who were never friends, is a feud (GreatFamilies).
#
# Kept in the great families' own table: "quarrels" ({"a,b": the day of the last, or of the feast that put it off}) and "over"
# ({"a,b": what the last was over}).

const PART: String = "great_quarrels"

# What two families of opposite beliefs fall out over, by the first belief of each pair in CultureValues.EXCLUSIVE_GROUPS.
# A pair that isn't here is a difference of taste, and no one quarrels over it.
const SUBJECTS: Dictionary = {
	"industrious": "how hard a family should work", "perfectionist": "good work and quick work", "communal_labor": "who owes whom a hand",
	"fathers_line": "whose line a child belongs to", "many_children": "how many mouths the land can feed", "elder_reverence": "whether the old should be heeded",
	"thrifty": "how much a family should show of what it has", "sharing": "what a family owes its neighbours", "common_stores": "whose the stores are",
	"old_ways": "coin and the old ways", "hagglers": "honest prices", "insular": "strangers in the town", "traditionalist": "what should change and what should not",
	"deferential": "who should decide for the town", "lawful": "the town's laws", "hierarchical": "rank", "cautious": "how much to risk",
	"keepers_of_craft": "the secrets of the craft", "martial": "bearing arms", "honor_bound": "a word given and not kept",
	"defenders": "marching on others", "devout": "the rites", "festive": "feasting", "welcoming": "who may settle here",
	"charitable": "what the poor are owed", "open_country": "how big the town should grow",
}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and GreatFamilies.is_on(city)

# {"causes": [{"weight", "over", "text"}] heaviest first, "bonds": [{"weight", "text"}], "strain": causes less bonds}
static func weigh(city: City, first: int, second: int) -> Dictionary:
	var causes: Array = []
	var names: Array = [GreatFamilies.name_line(city, first), GreatFamilies.name_line(city, second)]
	var trade: String = GreatFamilies.get_trade(city, first, true)
	if trade != "" and trade == GreatFamilies.get_trade(city, second, true):
		var craft: String = FamilyInitiative.describe_type(trade, false)
		causes.append({"weight": EconomyBalance.QUARREL_TRADE, "over": "the %s's trade" % craft, "text": "Both live by the %s's trade, and there is one market for it." % craft})
	var held: Array = [get_held(city, first), get_held(city, second)]
	for group: Array in CultureValues.EXCLUSIVE_GROUPS:
		if not SUBJECTS.has(group[0]):
			continue
		var one: Array = group.filter(func(value: String) -> bool: return (held[0] as Array).has(value))
		var other: Array = group.filter(func(value: String) -> bool: return (held[1] as Array).has(value))
		if one.size() == 1 and other.size() == 1 and one[0] != other[0]:
			causes.append({"weight": EconomyBalance.QUARREL_BELIEF, "over": SUBJECTS[group[0]], "text": "They don't agree on %s: most of %s hold with \"%s\", most of %s with \"%s\"." % [SUBJECTS[group[0]], names[0], name_value(one[0]), names[1], name_value(other[0])]})
	var owed: Array = [get_owed(city, first, second), get_owed(city, second, first)]
	for side in range(2):
		if float(owed[side]) >= EconomyBalance.QUARREL_DEBT_FROM:
			causes.append({"weight": EconomyBalance.QUARREL_DEBT, "over": "food lent and not paid back", "text": "%s owe %s %d food." % [TownHalls.capitalize(names[1 - side]), names[side], roundi(owed[side])]})
	for side in range(2):
		var line: int = [first, second][side]
		var others: Array = GreatFamilies.get_homes(city, [second, first][side])
		var right: String = GreatFamilies.get_right(city, line)
		if right != "" and others.filter(func(h: Household) -> bool: return GreatFamilies.get_view(h) < 0).size() * 2 > others.size():
			causes.append({"weight": EconomyBalance.QUARREL_RIGHT, "over": "the right to a trade", "text": "%s alone may take up the %s's trade, and %s hold that wrong." % [TownHalls.capitalize(names[side]), FamilyInitiative.describe_type(right, false), names[1 - side]]})
		var speaker: Household = TownRegard.get_speaker(city)
		if speaker != null and city.get_lineage_origin_id(speaker) == line and others.size() >= GreatFamilies.get_homes(city, line).size() and others.filter(func(h: Household) -> bool: return HouseholdCharacter.get_strength(h, "deferential") > 0).size() * 2 <= others.size():
			causes.append({"weight": EconomyBalance.QUARREL_OFFICE, "over": "who speaks for the town", "text": "%s speak for the town, and %s have as many homes in it." % [TownHalls.capitalize(names[side]), names[1 - side]]})
	var ground: String = GroundQuarrels.get_bad_ground(city, first, second)
	if ground != "":
		causes.append({"weight": EconomyBalance.QUARREL_GROUND, "over": ground, "text": "Their founders fell out over %s, and it was never put right." % ground})
	causes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["weight"]) > float(b["weight"]) or (float(a["weight"]) == float(b["weight"]) and str(a["over"]) < str(b["over"])))
	var bonds: Array = []
	var weddings: int = count_weddings(city, first, second)
	if weddings > 0:
		bonds.append({"weight": minf(EconomyBalance.QUARREL_WEDDING * float(weddings), EconomyBalance.QUARREL_WEDDINGS_MOST), "text": "A wedding joins them." if weddings == 1 else "%d weddings join them." % weddings})
	var shared: Array = (held[0] as Array).filter(func(value: String) -> bool: return (held[1] as Array).has(value))
	if not shared.is_empty():
		bonds.append({"weight": minf(EconomyBalance.QUARREL_SHARED * float(shared.size()), EconomyBalance.QUARREL_SHARED_MOST), "text": "Both hold with %s." % " and ".join(shared.slice(0, 3).map(func(value: String) -> String: return "\"%s\"" % name_value(value)))})
	var add: Callable = func(sum: float, each: Dictionary) -> float: return sum + float(each["weight"])
	return {"causes": causes, "bonds": bonds, "strain": float(causes.reduce(add, 0.0)) - float(bonds.reduce(add, 0.0))}

static func name_value(value: String) -> String:
	return CultureValues.get_display_name(value).to_lower()

# The beliefs more than half of a family's homes hold.
static func get_held(city: City, line: int) -> Array:
	var homes: Array = GreatFamilies.get_homes(city, line)
	var counts: Dictionary = {}
	for household: Household in homes:
		for category: String in household.values:
			for value: String in household.values[category]:
				if HouseholdCharacter.get_strength(household, value) > 0:
					counts[value] = int(counts.get(value, 0)) + 1
	var held: Array = counts.keys().filter(func(value: String) -> bool: return int(counts[value]) * 2 > homes.size())
	held.sort()
	return held

# What homes of the second line owe homes of the first, in food.
static func get_owed(city: City, lenders: int, borrowers: int) -> float:
	var total: float = 0.0
	for debt: Dictionary in FamilyDebts.get_debts(city):
		var lender: Household = city.get_household_by_id(int(debt["lender"]))
		var borrower: Household = city.get_household_by_id(int(debt["borrower"]))
		if lender != null and borrower != null and city.get_lineage_origin_id(lender) == lenders and city.get_lineage_origin_id(borrower) == borrowers:
			total += float(debt["owed"])
	return total

static func count_weddings(city: City, first: int, second: int) -> int:
	var others: Array = GreatFamilies.get_homes(city, second)
	var joined: Dictionary = {}
	for household: Household in GreatFamilies.get_homes(city, first):
		for other: Household in others:
			if HouseholdMemory.is_kin(household, other):
				# The younger home is the wedding; its parents may stand on the other side more than once.
				joined[household.id if household.is_child_of(other.id) else other.id] = true
	return joined.size()

# Every pair of great families at odds and not yet at feud: {"a,b": weigh()}.
static func get_at_odds(city: City) -> Dictionary:
	var found: Dictionary = {}
	if not is_on(city):
		return found
	var known: Array = GreatFamilies.get_known(city)
	known.sort()
	for i in range(known.size()):
		for j in range(i + 1, known.size()):
			var key: String = "%d,%d" % [known[i], known[j]]
			if GreatFamilies.get_table(city, "feuds").has(key):
				continue
			var weighed: Dictionary = weigh(city, known[i], known[j])
			if float(weighed["strain"]) >= EconomyBalance.QUARREL_FROM:
				found[key] = weighed
	return found

# --- The month ----------------------------------------------------------------------------------------------

static func advance_month(city: City, month: int) -> void:
	var at_odds: Dictionary = get_at_odds(city)
	for key: String in at_odds:
		var last: int = int(GreatFamilies.get_table(city, "quarrels").get(key, -EconomyBalance.QUARREL_REST_DAYS))
		if city.construction.day - last < EconomyBalance.QUARREL_REST_DAYS:
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([city.founding_seed, key, month, "quarrel"])
		if rng.randf() < EconomyBalance.QUARREL_MONTHLY * float(at_odds[key]["strain"]):
			break_out(city, key, at_odds[key])

# Every home that isn't peaceable takes its family's side. With none on one side there is no quarrel.
static func break_out(city: City, key: String, weighed: Dictionary) -> bool:
	var sides: Array = GreatFamilies.get_sides(key)
	var first: Array = GreatFamilies.get_homes(city, sides[0]).filter(GreatFamilies.is_quarrelsome)
	var second: Array = GreatFamilies.get_homes(city, sides[1]).filter(GreatFamilies.is_quarrelsome)
	if first.is_empty() or second.is_empty() or (weighed["causes"] as Array).is_empty():
		return false
	GreatFamilies.own_table(city, "quarrels")[key] = city.construction.day
	var over: String = str(weighed["causes"][0]["over"])
	GreatFamilies.own_table(city, "over")[key] = over
	for one: Household in first:
		for other: Household in second:
			for pair: Array in [[one, other], [other, one]]:
				# Near kin are left out of it.
				if not HouseholdMemory.is_kin(one, other) and HouseholdMemory.get_disposition(pair[0], pair[1].id) > EconomyBalance.FEUD_WORST:
					HouseholdMemory.touch_tie(city, pair[0], pair[1], -EconomyBalance.QUARREL_DEPTH, "The quarrel over %s" % over, 0, "the quarrel over %s" % over)
	city.settlement.record("quarrel_%s_%d" % [key, city.construction.day], "%s and %s quarrelled over %s" % [TownHalls.capitalize(GreatFamilies.name_line(city, sides[0])), GreatFamilies.name_line(city, sides[1]), over])
	return true

# ", over the potter's trade", or nothing where the bad blood came from elsewhere.
static func tell_over(city: City, key: String) -> String:
	var over: String = str(GreatFamilies.get_table(city, "over").get(key, ""))
	return "" if over == "" else ", over %s" % over

# --- For the player -----------------------------------------------------------------------------------------

static func get_blocks(city: City) -> Array:
	var blocks: Array = []
	var at_odds: Dictionary = get_at_odds(city)
	for key: String in at_odds:
		var sides: Array = GreatFamilies.get_sides(key)
		var lines: Array = (at_odds[key]["causes"] as Array).map(func(cause: Dictionary) -> String: return str(cause["text"]))
		var bonds: Array = (at_odds[key]["bonds"] as Array).map(func(bond: Dictionary) -> String: return str(bond["text"]))
		var buttons: Array = []
		if GreatFamilies.can_feast(city, key):
			buttons.append({"text": "Pay for a feast of peace (%d food)" % GreatFamilies.get_feast_cost(city, key), "action": {"action": "train", "feud": key, "feast": true}})
		blocks.append({"kind": "card", "title": "%s and %s are at odds" % [TownHalls.capitalize(GreatFamilies.name_line(city, sides[0])), GreatFamilies.name_line(city, sides[1])], "lines": lines, "buttons": buttons, "columns": 1,
			"muted": ["Between them: " + " ".join(bonds)] if not bonds.is_empty() else ["Nothing binds them. Left alone, it may come to a quarrel. A feast puts it off for a year; a wedding would bind them."]})
	return blocks
