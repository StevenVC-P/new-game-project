class_name FoundingCompany
extends RefCounted

# Who the player leads (docs/DEFINITION_OF_DONE.md, "No two games alike"; replaces the rule that founders are
# fully random, 2026-12-26). The world offers three companies: one that left for what it believes, one for its
# work, one for land or war. Each has a homeland, a reason for leaving and a shared way of seeing things, and each
# has a few families who joined on the road and don't share it.
#
# No company has a bonus. What it is works only through what every family already has: the values it holds (its
# choices of work, laws and neighbours), what it knows how to do, and what is in its wagons. Every company knows
# KNOWN_SKILLS things equally well, and its wagons differ from the ordinary load by goods of equal worth.
#
# The offers belong to the world (its seed), so a start can be played again with the same three. Applied only to
# towns founded through the game: a bare City keeps fully random founders. The choice is kept on
# City.founding_company: {"kind", "home", "kingdom", "apart": ids of the families who don't share its ways}.

const NONE: String = ""
const OFFERS: int = 3
# One family in this many joined on the road.
const APART_ONE_IN: int = 3
# How likely a family of the company holds each value it leans to; all hold its creed.
const LEAN_CHANCE: int = 75
const KNOWN_SKILLS: int = 3
# How well a family of the company knows what it did at home: a fair hand, short of the mastery of a family
# prepared for its trade (HouseholdEconomy.ESTABLISHED).
const KNOWN_LEVEL: float = 0.5
# What the goods in a wagon are worth against each other, from the wagon loads (EconomyBalance.FOUNDING_LOADS).
const WORTH: Dictionary = {"food": 1, "wood": 5, "tools": 13}

const BELIEF: String = "belief"
const WORK: String = "work"
const LAND_AND_WAR: String = "land"
const ROOTS: Array[String] = [BELIEF, WORK, LAND_AND_WAR]

# "creed": what every family of it holds, strongly. "leans": what most hold. "callings": dealt out in turn, the
# first always. "knows": one family each. "carries": goods against the ordinary wagons, of equal worth.
const KINDS: Dictionary = {
	"dissenters": {
		"root": BELIEF, "name": "Dissenters", "why": "They were fined, then jailed, for praying in their own way, and left before it came to worse.",
		"creed": "devout", "leans": ["self_governing", "lettered", "austere", "peaceable", "clannish"],
		"callings": ["soil", "loom", "word", "hearth"], "knows": ["farm", "farm", "toolmaker"], "carries": {},
	},
	"pilgrims": {
		"root": BELIEF, "name": "Pilgrims", "why": "They set out for a shrine that had burned by the time they reached it, and would not go home.",
		"creed": "charitable", "leans": ["devout", "welcoming", "sharing", "hopeful", "simple_living"],
		"callings": ["soil", "hearth", "road", "water"], "knows": ["farm", "fisher", "herder"], "carries": {"food": 65, "tools": -5},
	},
	"old_rites": {
		"root": BELIEF, "name": "Keepers of the old rites", "why": "A new lord pulled down the standing stones their grandparents are buried under.",
		"creed": "ancestral", "leans": ["traditionalist", "elder_reverence", "old_ways", "insular", "keepers_of_craft"],
		"callings": ["soil", "forest", "stone", "hearth"], "knows": ["farm", "woodcutter", "hunter"], "carries": {"food": -50, "wood": 10},
	},
	"levellers": {
		"root": BELIEF, "name": "Levellers", "why": "They broke the fences on the common, held it for a summer, and lost.",
		"creed": "egalitarian", "leans": ["common_stores", "reformist", "communal_labor", "sharing", "welcoming"],
		"callings": ["soil", "forge_bench", "word", "forest"], "knows": ["farm", "woodcutter", "toolmaker"], "carries": {"wood": -13, "tools": 5},
	},
	"broken_guild": {
		"root": WORK, "name": "A broken guild", "why": "The city opened their craft to anyone who could pay, and the guild's own members could no longer live by it.",
		"creed": "keepers_of_craft", "leans": ["perfectionist", "proud", "lawful", "fair_dealers", "private_holdings"],
		"callings": ["soil", "forge_bench", "loom", "stone"], "knows": ["toolmaker", "toolmaker", "woodcutter"], "carries": {"food": -65, "tools": 5},
	},
	"drowned_pit": {
		"root": WORK, "name": "Miners of a drowned pit", "why": "The water came in, forty did not come out, and the owners would not pay for pumps.",
		"creed": "communal_labor", "leans": ["close_knit", "hands_on", "daring", "fatalistic", "festive"],
		"callings": ["soil", "deep_earth", "stone", "forge_bench"], "knows": ["farm", "toolmaker", "woodcutter"], "carries": {"food": -115, "wood": 10, "tools": 5},
	},
	"ruined_merchants": {
		"root": WORK, "name": "Ruined merchants", "why": "A war closed the road they lived by. They sold the warehouse and kept the wagons.",
		"creed": "coin_minded", "leans": ["cosmopolitan", "acquisitive", "pragmatic", "worldly", "private_holdings"],
		"callings": ["soil", "road", "water", "loom"], "knows": ["herder", "toolmaker", "fisher"], "carries": {"food": 100, "wood": -20},
	},
	"silted_harbour": {
		"root": WORK, "name": "Fisherfolk of a silted harbour", "why": "The river moved. The boats sat in mud for three years before they burned them for warmth.",
		"creed": "omen_watchers", "leans": ["close_knit", "steady", "thrifty", "adaptable", "mothers_line"],
		"callings": ["soil", "water", "loom", "road"], "knows": ["fisher", "fisher", "woodcutter"], "carries": {"food": -25, "wood": 5},
	},
	"evicted_tenants": {
		"root": LAND_AND_WAR, "name": "Tenants turned off their land", "why": "Their landlord found that sheep paid better than people.",
		"creed": "landholding", "leans": ["private_holdings", "industrious", "thrifty", "rooted", "many_children"],
		"callings": ["soil", "soil", "forest", "hearth"], "knows": ["farm", "farm", "herder"], "carries": {"food": 50, "wood": -10},
	},
	"disbanded_soldiers": {
		"root": LAND_AND_WAR, "name": "Disbanded soldiers", "why": "The war ended, the pay stopped, and no village on the way home would have them.",
		"creed": "martial", "leans": ["honor_bound", "hierarchical", "festive", "surging", "defenders"],
		"callings": ["soil", "shield", "forge_bench", "road"], "knows": ["farm", MilitarySkill.SPEAR, MilitarySkill.FORMATION], "carries": {"food": -65, "tools": 5},
	},
	"younger_children": {
		"root": LAND_AND_WAR, "name": "Younger children without land", "why": "The eldest took the farm, as eldest children do. The rest were given a wagon and good wishes.",
		"creed": "youth_ascendant", "leans": ["daring", "leave_the_nest", "acquisitive", "free_spirited", "hopeful"],
		"callings": ["soil", "road", "forest", "muse"], "knows": ["farm", "hunter", "woodcutter"], "carries": {"wood": 13, "tools": -5},
	},
	"burned_valley": {
		"root": LAND_AND_WAR, "name": "Refugees of a burned valley", "why": "Two armies crossed their valley in one summer. Neither was theirs.",
		"creed": "defenders", "leans": ["peaceable", "sharing", "cautious", "close_knit", "clannish"],
		"callings": ["soil", "hearth", "shield", "forest"], "knows": ["farm", "hunter", MilitarySkill.ARCHERY], "carries": {"food": -50, "wood": 10},
	},
}

# --- The offer ---------------------------------------------------------------------------------------------

# The three companies ready to leave, one of each root, each from a different place where the world has enough.
static func get_offers(world: WorldMapData) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed if world != null else 0, "companies"])
	var homes: Array = world.settlements.duplicate() if world != null else []
	for root: String in ROOTS:
		var kinds: Array = KINDS.keys().filter(func(kind: String) -> bool: return KINDS[kind]["root"] == root)
		var offer: Dictionary = {"kind": kinds[rng.randi_range(0, kinds.size() - 1)], "home": "", "kingdom": ""}
		if not homes.is_empty():
			var home: WorldMapData.Settlement = homes.pop_at(rng.randi_range(0, homes.size() - 1))
			var kingdom: WorldMapData.Kingdom = world.get_kingdom(home.kingdom_id)
			offer["home"] = home.name
			offer["kingdom"] = kingdom.name if kingdom != null else ""
		offers.append(offer)
	return offers

# --- The families ------------------------------------------------------------------------------------------

# Makes freshly drawn founders into this company. Deterministic from the town's founding seed, so the families the
# founding window shows are the families who come. Returns the ids of those who don't share its ways.
static func shape(households: Array[Household], offer: Dictionary, founding_seed: int) -> Array[int]:
	var apart: Array[int] = []
	if not KINDS.has(offer.get("kind", NONE)) or households.is_empty():
		return apart
	var kind: Dictionary = KINDS[offer["kind"]]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([founding_seed, offer["kind"], "company"])
	var order: Array[Household] = households.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Household = order[i]
		order[i] = order[j]
		order[j] = swap
	var joined: int = order.size() / APART_ONE_IN
	var own: Array[Household] = order.slice(joined)
	for i in range(joined):
		apart.append(order[i].id)
		# The first of them holds the creed's opposite where there is one: the company's first quarrel.
		var opposite: String = HouseholdCharacter.get_opposite(kind["creed"]) if i == 0 else ""
		if opposite != "":
			give(order[i], opposite, [])
		elif CultureValues.has_value(order[i].values, kind["creed"]):
			set_aside(order[i], kind["creed"], rng)
	for i in range(own.size()):
		var household: Household = own[i]
		var shared: Array = [kind["creed"]] + kind["leans"]
		give(household, kind["callings"][i % kind["callings"].size()], [])
		for lean: String in kind["leans"]:
			if rng.randi_range(0, 99) < LEAN_CHANCE:
				give(household, lean, shared)
		# Last, so no leaning of the same sort can push it out.
		give(household, kind["creed"], shared)
		household.value_strengths[kind["creed"]] = 2
		if i < KNOWN_SKILLS:
			teach(household, kind["knows"][i])
	for household: Household in households:
		household.family_trade = HouseholdMigration.get_family_trade_for_calling(household.values)
	apart.sort()
	return apart

# The family comes to hold `value_id`, giving up what it can't hold beside it. It holds as many values of that sort
# as before, unless both are the company's (`shared`).
static func give(household: Household, value_id: String, shared: Array) -> void:
	var category: String = CultureValues.get_category_of(value_id)
	var before: Array = household.values.get(category, [])
	if before.has(value_id):
		return
	var held: Array[String] = [value_id]
	for other: String in before:
		if CultureValues.values_conflict(other, value_id) or held.size() >= CultureValues.MAX_VALUES_PER_CATEGORY:
			continue
		if shared.has(other) or before.size() > 1:
			held.append(other)
	var profile: Dictionary = household.values.duplicate(true)
	profile[category] = held
	household.set_values(profile)

# The family stops holding `value_id`, taking another of the same sort if that leaves it none.
static func set_aside(household: Household, value_id: String, rng: RandomNumberGenerator) -> void:
	var category: String = CultureValues.get_category_of(value_id)
	var held: Array = (household.values[category] as Array).filter(func(other: String) -> bool: return other != value_id)
	if held.is_empty():
		var others: Array = (CultureValues.CATEGORY_VALUES[category] as Array).filter(func(other: String) -> bool: return other != value_id)
		held = [others[rng.randi_range(0, others.size() - 1)]]
	var profile: Dictionary = household.values.duplicate(true)
	profile[category] = held
	household.set_values(profile)

static func teach(household: Household, skill: String) -> void:
	var known: Dictionary = household.military_proficiency if MilitarySkill.NAMES.has(skill) else household.proficiency
	known[skill] = maxf(float(known.get(skill, 0.0)), KNOWN_LEVEL)

# --- The town ---------------------------------------------------------------------------------------------

static func apply(city: City, offer: Dictionary) -> void:
	if not KINDS.has(offer.get("kind", NONE)):
		return
	var apart: Array[int] = shape(city.households, offer, city.founding_seed)
	city.founding_company = {"kind": offer["kind"], "home": offer.get("home", ""), "kingdom": offer.get("kingdom", ""), "apart": apart}
	var carries: Dictionary = KINDS[offer["kind"]]["carries"]
	for good: String in carries:
		city.resources[good] = maxi(0, int(city.resources.get(good, 0)) + int(carries[good]))

static func get_carries(offer: Dictionary) -> Dictionary:
	return KINDS[offer["kind"]]["carries"] if KINDS.has(offer.get("kind", NONE)) else {}

# --- In words ---------------------------------------------------------------------------------------------

static func get_company_name(offer: Dictionary) -> String:
	return str(KINDS[offer["kind"]]["name"]) if KINDS.has(offer.get("kind", NONE)) else ""

# "Levellers from Harrow, in Torhed. They broke the fences ..."
static func describe_story(offer: Dictionary) -> String:
	if not KINDS.has(offer.get("kind", NONE)):
		return ""
	var from: String = " from %s" % offer["home"] if str(offer.get("home", "")) != "" else ""
	if from != "" and str(offer.get("kingdom", "")) != "":
		from += " in %s" % offer["kingdom"]
	return "%s%s. %s" % [get_company_name(offer), from, KINDS[offer["kind"]]["why"]]

# What it is, for the founding window: beliefs, skills, wagons, and that not everyone agrees.
static func describe_ways(offer: Dictionary) -> Array[String]:
	if not KINDS.has(offer.get("kind", NONE)):
		return [] as Array[String]
	var kind: Dictionary = KINDS[offer["kind"]]
	var leans: Array = kind["leans"].map(func(value: String) -> String: return CultureValues.get_display_name(value))
	var counts: Dictionary = {}
	for skill: String in kind["knows"]:
		counts[skill] = int(counts.get(skill, 0)) + 1
	var knows: Array[String] = []
	for skill: String in counts:
		knows.append("%s (%s)" % [get_skill_name(skill), "one family" if counts[skill] == 1 else "two families"])
	return [
		"All hold to: %s. Most: %s." % [CultureValues.get_display_name(kind["creed"]), ", ".join(leans)],
		"They know %s. %s" % [", ".join(knows), describe_wagons(offer)],
		"One family in three joined on the road and does not share their ways.",
	] as Array[String]

static func describe_wagons(offer: Dictionary) -> String:
	var more: Array[String] = []
	var less: Array[String] = []
	var carries: Dictionary = KINDS[offer["kind"]]["carries"]
	for good: String in carries:
		(more if int(carries[good]) > 0 else less).append("%d %s %s" % [absi(int(carries[good])), "more" if int(carries[good]) > 0 else "less" if good != "tools" else "fewer", good])
	if more.is_empty():
		return "Their wagons carry the ordinary stores."
	return "Their wagons carry %s and %s than most." % [" and ".join(more), " and ".join(less)]

static func get_skill_name(skill: String) -> String:
	return str(MilitarySkill.NAMES.get(skill, FoundingPreparation.TRADE_NAMES.get(skill, skill)))

# One line for a family's own page: whether it came as one of the company ("" for later families).
static func describe_family(city: City, household: Household) -> String:
	if city.founding_company.is_empty() or household.generation > 0 or household.id >= EconomyBalance.FOUNDING_FAMILIES:
		return ""
	var name: String = get_company_name(city.founding_company).to_lower()
	if (city.founding_company["apart"] as Array).has(household.id):
		return "Joined the founders on the road; it never shared their ways (%s)." % name
	return "Came with the founders: %s." % name
