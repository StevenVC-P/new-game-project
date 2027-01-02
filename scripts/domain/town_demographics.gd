class_name TownDemographics
extends RefCounted

# A town's people as demographics (master roadmap Phase 1, Stage C; GAME_VISION.md, Families At
# Scale): households grouped by labour (industry, then occupation, by the primary holding they work)
# and by life stage. It reads the town and changes nothing. group() covers the named families of the
# old town; read() counts everyone, the quarters' cohorts too, and get_card() is what the player sees.

const NONE: String = "none"

# Occupation (a holding's tier 1 type) -> industry. A production holding not listed is a craft.
const INDUSTRY_OF: Dictionary = {
	"farm": "agriculture",
	"herder": "agriculture",
	"woodcutter": "forestry",
	"fisher": "fishing_and_hunting",
	"hunter": "fishing_and_hunting",
	"quarry": "extraction",
	"brickworks": "extraction",
	"mine": "extraction",
}
const INDUSTRY_CRAFTS: String = "crafts"

# What a family knows, as a trade and not as the building it is worked in.
const TRADE_WORDS: Dictionary = {
	"farm": "farming", "fisher": "fishing", "hunter": "hunting", "herder": "herding", "woodcutter": "woodcutting",
	"toolmaker": "toolmaking", "quarry": "quarrying", "stonecutter": "stonecutting", "brickworks": "brickmaking",
	"carver": "carving", "weaver": "weaving", "potter": "pottery", "collier": "charcoal burning", "mine": "mining",
	"bloomery": "smelting", "joiner": "joinery", "tannery": "tanning", "miller": "milling",
}

static func name_trade(trade: String) -> String:
	return str(TRADE_WORDS.get(trade, FamilyInitiative.describe_type(trade, false) + "'s work"))

# The household's occupation: the tier 1 type of the holding it works, or NONE.
static func occupation_of(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return BuildingTiers.get_base_type(holding.type) if holding != null else NONE

static func industry_of(occupation: String) -> String:
	if occupation == NONE:
		return NONE
	return str(INDUSTRY_OF.get(occupation, INDUSTRY_CRAFTS))

# The households of a town grouped by "industry", "occupation" or "life_stage": key -> households,
# in household order.
static func group(city: City, by: String) -> Dictionary:
	var groups: Dictionary = {}
	for household: Household in city.households:
		var key: String = key_of(city, household, by)
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(household)
	return groups

static func key_of(city: City, household: Household, by: String) -> String:
	match by:
		"industry":
			return industry_of(occupation_of(city, household))
		"occupation":
			return occupation_of(city, household)
		"life_stage":
			return household.lifecycle_stage
	return NONE

# The labour table: industry -> occupation -> {"households", "people", "workers"}.
static func labour_table(city: City) -> Dictionary:
	var table: Dictionary = {}
	for household: Household in city.households:
		var occupation: String = occupation_of(city, household)
		var industry: String = industry_of(occupation)
		if not table.has(industry):
			table[industry] = {}
		var row: Dictionary = (table[industry] as Dictionary).get(occupation, {"households": 0, "people": 0, "workers": 0})
		row["households"] = int(row["households"]) + 1
		row["people"] = int(row["people"]) + household.total_population
		row["workers"] = int(row["workers"]) + household.working_adults
		table[industry][occupation] = row
	return table

# Life stages: stage -> {"households", "people"}.
static func life_stages(city: City) -> Dictionary:
	var stages: Dictionary = {}
	for household: Household in city.households:
		var row: Dictionary = stages.get(household.lifecycle_stage, {"households": 0, "people": 0})
		row["households"] = int(row["households"]) + 1
		row["people"] = int(row["people"]) + household.total_population
		stages[household.lifecycle_stage] = row
	return stages

# --- The whole town, old town and quarters together ------------------------------------------------------------

# Everyone in one count, from the first day (owner's suggestion, 2026-12-26): the named families and the quarters'
# cohorts read into the same shape, so what a player learns to read with eight families still reads the same in a city.
# {"families", "people", "work" {livelihood: families}, "idle" (families with no workplace), "ages" [couples and lone
# adults, small children, older children, grown children], "standing" [families on each rung], "values" {value: families}}
static func read(city: City) -> Dictionary:
	var count: Dictionary = {"families": city.households.size(), "people": TownQuarters.get_town_people(city), "work": {}, "idle": 0, "ages": [0, 0, 0, 0], "standing": [0.0, 0.0, 0.0], "values": {}}
	for household: Household in city.households:
		if FamilyInitiative.get_holding(city, household) == null:
			count["idle"] += 1
		else:
			add(count["work"], TownQuarters.get_livelihood(city, household), 1)
		count["ages"][1] += household.young_children
		count["ages"][2] += household.older_children
		count["ages"][3] += household.adult_children
		count["standing"][clampi(household.ladder_rung, 0, 2)] += 1.0
		for category: String in household.values:
			for value: String in household.values[category]:
				if HouseholdCharacter.still_holds(household, value):
					add(count["values"], value, 1)
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var families: int = TownQuarters.count_families(cohort)
			if families == 0:
				continue
			count["families"] += families
			add(count["work"], livelihood, families)
			for stage: Array in cohort["stages"]:
				count["ages"][1] += int(stage[TownQuarters.YOUNG])
				count["ages"][2] += int(stage[TownQuarters.OLDER])
				count["ages"][3] += int(stage[TownQuarters.GROWN])
			# A cohort knows only how its families stand together: shared out between the two rungs that lies between.
			var stands: float = clampf(float(cohort["rung"]) / float(families), 0.0, 2.0)
			var below: int = mini(1, floori(stands))
			count["standing"][below] += float(families) * (1.0 - (stands - below))
			count["standing"][below + 1] += float(families) * (stands - below)
			for value: String in cohort["values"]:
				add(count["values"], value, int(cohort["values"][value]))
	count["ages"][0] = int(count["people"]) - int(count["ages"][1]) - int(count["ages"][2]) - int(count["ages"][3])
	return count

static func add(table: Dictionary, key: String, amount: int) -> void:
	table[key] = int(table.get(key, 0)) + amount

# So many families as a player best reads them: counted while they can be, and as a share once they can't.
static func tell(amount: float, families: int) -> String:
	return str(roundi(amount)) if families < 100 else ("under 1%" if amount * 100.0 < float(families) else "%d%%" % roundi(100.0 * amount / float(families)))

static func get_card(city: City) -> Dictionary:
	var count: Dictionary = read(city)
	var families: int = int(count["families"])
	if families == 0:
		return {}
	var work: Array = rank(count["work"]).map(func(row: Array) -> String: return "%s %s" % [TownQuarters.NAMES.get(row[0], row[0]), tell(row[1], families)])
	if int(count["idle"]) > 0:
		work.append("no workplace of their own %s" % tell(int(count["idle"]), families))
	var lines: Array = ["Work: %s." % ", ".join(work)]
	var ages: Array = []
	for age: int in range(4):
		if int(count["ages"][age]) > 0:
			ages.append("%d %s" % [count["ages"][age], [["head of a home", "heads of a home"], ["small child", "small children"], ["older child", "older children"], ["grown and still at home", "grown and still at home"]][age][0 if int(count["ages"][age]) == 1 else 1]])
	lines.append("Ages: %s." % ", ".join(ages))
	if HomeLadder.is_on(city):
		var stands: Array = []
		for rung: int in 3:
			if float(count["standing"][rung]) >= 0.5:
				stands.append("%s %s" % [HomeLadder.NAMES[rung].to_lower(), tell(count["standing"][rung], families)])
		lines.append("Homes: %s." % ", ".join(stands))
	var held: Array = rank(count["values"]).slice(0, 4).map(func(row: Array) -> String: return "%s %s" % [CultureValues.get_display_name(row[0]).to_lower(), tell(row[1], families)])
	if not held.is_empty():
		lines.append("Held to most: %s." % ", ".join(held))
	var great: Array = get_leading(city)
	if not great.is_empty():
		lines.append("Families of note: %s." % ", ".join(great))
	return {"kind": "card", "title": "Who lives here", "tag": "%d families · %d people" % [families, int(count["people"])], "lines": lines}

# The most of anything first, ties by name.
static func rank(table: Dictionary) -> Array:
	var rows: Array = table.keys().map(func(key: String) -> Array: return [key, int(table[key])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] or a[1] == b[1] and str(a[0]) < str(b[0]))
	return rows

# Who a town reckons with by name: the lines with most homes, wherever they live.
static func get_leading(city: City) -> Array:
	var homes: Dictionary = {}
	for line: int in GreatFamilies.get_known(city):
		homes[str(line)] = city.get_lineage_household_count(line) + QuarterHouses.count_kin(city, line)
	return rank(homes).slice(0, 4).map(func(row: Array) -> String: return "%s (%d %s)" % [GreatFamilies.name_line(city, int(row[0])), row[1], "home" if row[1] == 1 else "homes"])

# --- A large town's people, table by table --------------------------------------------------------------------

const STAGE_NAMES: Array[String] = ["Newly wed", "Small children", "Growing children", "Grown children", "Old couples"]
const TRUST_NAMES: Array[String] = ["Trust you", "Not made up its mind", "Resent you"]
# Beliefs that bear on a fight, and how those who hold them take one.
const FIGHTING: Dictionary = {"shield": "Called to the shield", "martial": "Hold with arms", "peaceable": "Would rather have peace"}

# What read() leaves out: {"stages" [families in each stage of life], "skill" {livelihood: the sum of its families' skill}, "trust"
# [trusting, undecided, resentful families], "hungry", "cold" (families last month), "trained", "posts", "hurt" (the old town's
# families)}. A cohort has one mood and one hunger, so all its families are counted by it.
static func look(city: City) -> Dictionary:
	var seen: Dictionary = {"stages": [0, 0, 0, 0, 0], "skill": {}, "trust": [0, 0, 0], "hungry": 0, "cold": 0, "trained": 0, "posts": city.defense.get_keepers().size(), "hurt": 0}
	for household: Household in city.households:
		seen["stages"][maxi(0, TownQuarters.STAGES.find(household.lifecycle_stage))] += 1
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null:
			var livelihood: String = TownQuarters.get_livelihood(city, household)
			seen["skill"][livelihood] = float(seen["skill"].get(livelihood, 0.0)) + HouseholdEconomy.get_level(household, holding.type)
		seen["trust"][1 - signi(household.trust)] += 1
		seen["hungry"] += 1 if household.short_days_this_month > 0 or household.short_today else 0
		seen["cold"] += 1 if household.cold_days_this_month > 0 or household.cold_today else 0
		seen["trained"] += 1 if MilitarySkill.is_trained(household) else 0
		seen["hurt"] += 0 if household.wounds.is_empty() else 1
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var families: int = TownQuarters.count_families(cohort)
			if families == 0:
				continue
			for index: int in TownQuarters.STAGES.size():
				seen["stages"][index] += int(cohort["stages"][index][TownQuarters.FAMILIES])
			seen["skill"][livelihood] = float(seen["skill"].get(livelihood, 0.0)) + float(cohort["skill"])
			var trust: float = float(cohort["trust"]) / float(families)
			seen["trust"][0 if trust >= 0.5 else 2 if trust <= -0.5 else 1] += families
			seen["hungry"] += families if int(cohort["hungry"]) > 0 else 0
			seen["cold"] += families if int(cohort["cold"]) > 0 else 0
	return seen

static func make_share(label: String, amount: float, whole: float, value: String = "") -> Dictionary:
	return {"label": label, "part": amount / maxf(1.0, whole), "value": value if value != "" else tell(amount, roundi(whole))}

# Everyone, table by table: where their homes come from, their work and how well they know it, their ages, how they live,
# what they believe and who would fight. [{"id", "title", "blocks"}], the title saying the chief thing in each.
static func get_tables(city: City) -> Array:
	var count: Dictionary = read(city)
	var seen: Dictionary = look(city)
	var families: float = float(count["families"])
	if families == 0.0:
		return []
	var tables: Array = []
	var come: Dictionary = TownOrigins.read_town(city)
	var places: Array = rank(come["homes"])
	var origin_rows: Array = places.slice(0, 7).map(func(row: Array) -> Dictionary: return make_share(TownOrigins.name_place(row[0]), row[1], families))
	var others: Array = places.slice(7)
	if not others.is_empty():
		origin_rows.append(make_share("From elsewhere" if others.size() == 1 else "From %d other places" % others.size(), others.reduce(func(sum: int, row: Array) -> int: return sum + int(row[1]), 0), families))
	var raised: String = "%d%% of its people" % roundi(100.0 * float(come["raised"]) / maxf(1.0, float(count["people"])))
	tables.append({"id": "people_origins", "title": "Born or raised here: %s" % raised, "blocks": [{"kind": "shares", "items": origin_rows}, {"kind": "text", "text": "Counted by the home, from whoever set it up. Children at home are growing up here, wherever their parents came from.", "muted": true}]})
	var work_rows: Array = []
	var knows: float = 0.0
	var at_work: int = 0
	for row: Array in rank(count["work"]):
		var skill: float = float(seen["skill"].get(row[0], 0.0)) / maxf(1.0, float(row[1]))
		knows += float(seen["skill"].get(row[0], 0.0))
		at_work += int(row[1])
		work_rows.append(make_share(TownHalls.capitalize(TownQuarters.NAMES.get(row[0], row[0])), row[1], families, "%s, %s" % [tell(row[1], roundi(families)), HouseholdEconomy.describe_level(skill)]))
	if int(count["idle"]) > 0:
		work_rows.append(make_share("No workplace", count["idle"], families))
	var usual: String = HouseholdEconomy.describe_level(knows / maxf(1.0, float(at_work)))
	tables.append({"id": "people_work", "title": "Work and skill: most are %s" % {"learning": "still learning", "master": "masters"}.get(usual, usual), "blocks": [{"kind": "shares", "items": work_rows}, {"kind": "text", "text": "The word is how well a family at that work usually knows it: learning, practised, established, master.", "muted": true}]})
	var ages: Array = count["ages"]
	var people: float = float(count["people"])
	var children: int = int(ages[1]) + int(ages[2])
	var age_rows: Array = [make_share("Heads of homes", ages[0], people), make_share("Small children", ages[1], people), make_share("Older children", ages[2], people), make_share("Grown, at home", ages[3], people)]
	var stage_rows: Array = []
	for index: int in STAGE_NAMES.size():
		stage_rows.append(make_share(STAGE_NAMES[index], seen["stages"][index], families))
	tables.append({"id": "people_ages", "title": "Ages: %d%% are children" % roundi(100.0 * float(children) / maxf(1.0, people)), "blocks": [{"kind": "shares", "items": age_rows}, {"kind": "text", "text": "Families, by where they are in life:"}, {"kind": "shares", "items": stage_rows}]})
	var home_rows: Array = []
	if HomeLadder.is_on(city):
		for rung: int in 3:
			home_rows.append(make_share(HomeLadder.NAMES[rung], count["standing"][rung], families))
	home_rows.append(make_share("Went hungry", seen["hungry"], families))
	home_rows.append(make_share("Went cold", seen["cold"], families))
	tables.append({"id": "people_homes", "title": "How they live: %s" % ("none hungry" if int(seen["hungry"]) == 0 else "%s went hungry" % tell(seen["hungry"], roundi(families))), "tone": "" if int(seen["hungry"]) == 0 else "caution", "blocks": [{"kind": "shares", "items": home_rows}]})
	var belief_rows: Array = rank(count["values"]).slice(0, 8).map(func(row: Array) -> Dictionary: return make_share(CultureValues.get_display_name(row[0]), row[1], families))
	var trust_rows: Array = []
	for index: int in 3:
		trust_rows.append(make_share(TRUST_NAMES[index], seen["trust"][index], families))
	tables.append({"id": "people_beliefs", "title": "Beliefs, and what they make of you", "blocks": [{"kind": "shares", "items": belief_rows}, {"kind": "text", "text": "What families make of you:"}, {"kind": "shares", "items": trust_rows}]})
	var fight_rows: Array = []
	for value: String in FIGHTING:
		fight_rows.append(make_share(FIGHTING[value], int(count["values"].get(value, 0)), families))
	var old_town: float = float(city.households.size())
	fight_rows.append(make_share("Drilled or fought", seen["trained"], old_town, str(seen["trained"])))
	fight_rows.append(make_share("Keep the watch", seen["posts"], old_town, str(seen["posts"])))
	fight_rows.append(make_share("Wounded", seen["hurt"], old_town, str(seen["hurt"])))
	tables.append({"id": "people_arms", "title": "Who would fight: %d know how" % int(seen["trained"]), "blocks": [{"kind": "shares", "items": fight_rows}] + ([{"kind": "text", "text": "The militia and the watch are called from the old town's families, so the last three are counted among those.", "muted": true}] if TownQuarters.get_families(city) > 0 else [])})
	return tables
