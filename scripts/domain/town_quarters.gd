class_name TownQuarters
extends RefCounted

# The quarters a town opens beyond the ground it was founded on (docs/CITY_QUARTERS.md). The core stays family by
# family. A quarter keeps its families by livelihood: how many are at each stage of life, their children, goods, purse,
# skill, trust, hardship and values. A household folds in and out without anyone or anything appearing or vanishing.
# How a quarter lives from month to month is QuarterLife's.
#
# City.quarters: {"list": [quarter], "prices": {good: food}, "waiting": months this year when someone found no home ("waited": the last of them),
# "chest": {good: amount}, "last": the last whole month's tale, "month": the one being lived (QuarterLife)}. Empty until the town has the quarters on.
# A quarter: {"id", "name", "side", "opened", "homes", "cohorts": {livelihood: cohort}}.
# A cohort: {"stages": [[families, young, older, grown] for each of STAGES], "lost": adults missing from couples,
# "goods": {good: amount}, "purse", "skill", "trust", "hardship", "rung" (each the sum over its families),
# "hungry" and "cold" (bad months running), "income" (food a family a month), "callings": {workplace: families},
# "values": {value: families}}.

const STAGES: Array[String] = [Household.LIFECYCLE_NEWLYWED, Household.LIFECYCLE_YOUNG_FAMILY, Household.LIFECYCLE_ESTABLISHED_FAMILY, Household.LIFECYCLE_MATURE_FAMILY, Household.LIFECYCLE_OLD_COUPLE]
const FAMILIES: int = 0
const YOUNG: int = 1
const OLDER: int = 2
const GROWN: int = 3
const SUMS: Array[String] = ["skill", "trust", "hardship", "rung"]
const LIVELIHOODS: Array[String] = ["fields", "water", "herds", "woods", "tools", "cloth", "stone", "crafts"]
const NAMES: Dictionary = {"fields": "farming", "water": "fishing", "herds": "herding and hunting", "woods": "woodcutting", "tools": "toolmaking and metal", "cloth": "cloth and leather", "stone": "stone and building", "crafts": "crafts and trade"}
const LATER_NAMES: Array[String] = ["New", "Upper", "Lower", "Far", "Little", "Great", "Outer"]
const SIDES: Array[String] = ["n", "e", "s", "w"]
const SIDE_NAMES: Dictionary = {"n": "north", "e": "east", "s": "south", "w": "west"}
const WORKPLACES: Dictionary = {
	"farm": "fields", "forager_garden": "fields", "fisher": "water", "fish_weir": "water", "hunter": "herds", "herder": "herds",
	"grazing_pen": "herds", "snare_line": "herds", "gatherer_camp": "herds", "woodcutter": "woods", "collier": "woods",
	"toolmaker": "tools", "tool_mender": "tools", "bloomery": "tools", "mine": "tools", "coal_mine": "tools", "bronze_foundry": "tools",
	"weaver": "cloth", "hand_loom": "cloth", "tannery": "cloth", "hide_rack": "cloth",
	"quarry": "stone", "stonecutter": "stone", "stoneworks": "stone", "stone_pit": "stone", "brickworks": "stone", "lime_kiln": "stone",
	"limeworks": "stone", "lime_clamp": "stone", "mortar_yard": "stone", "mason_yard": "stone", "paver_yard": "stone", "tileworks": "stone",
}
const FAMILY_TRADES: Dictionary = {"farming": "fields", "food_processing": "fields", "woodcraft": "woods", "toolmaking": "tools", "textile": "cloth", "stonework": "stone", "claywork": "stone", "masonry": "stone", "construction": "stone"}
const CALLINGS: Dictionary = {"soil": "fields", "water": "water", "forest": "woods", "stone": "stone", "deep_earth": "stone", "forge_bench": "tools", "loom": "cloth", "road": "crafts", "word": "crafts", "muse": "crafts"}

static func is_on(city: City) -> bool:
	return not city.quarters.is_empty()

static func turn_on(city: City) -> void:
	if city.quarters.is_empty():
		city.quarters = {"list": [], "prices": {}, "waiting": 0, "chest": {}, "last": {}}

static func get_list(city: City) -> Array:
	return city.quarters.get("list", [])

# {} when there is none by that id.
static func get_quarter(city: City, id: int) -> Dictionary:
	for quarter: Dictionary in get_list(city):
		if int(quarter["id"]) == id:
			return quarter
	return {}

static func is_open(city: City) -> bool:
	return not get_list(city).is_empty()

# --- Counting ---------------------------------------------------------------------------------------

static func count_families(cohort: Dictionary) -> int:
	var count: int = 0
	for stage: Array in cohort["stages"]:
		count += int(stage[FAMILIES])
	return count

static func count_children(cohort: Dictionary) -> int:
	var count: int = 0
	for stage: Array in cohort["stages"]:
		count += int(stage[YOUNG]) + int(stage[OLDER]) + int(stage[GROWN])
	return count

static func count_people(cohort: Dictionary) -> int:
	return count_families(cohort) * 2 - int(cohort["lost"]) + count_children(cohort)

static func count_quarter(quarter: Dictionary) -> Dictionary:
	var families: int = 0
	var people: int = 0
	for cohort: Dictionary in (quarter["cohorts"] as Dictionary).values():
		families += count_families(cohort)
		people += count_people(cohort)
	return {"families": families, "people": people}

static func get_families(city: City) -> int:
	return get_list(city).reduce(func(sum: int, quarter: Dictionary) -> int: return sum + int(count_quarter(quarter)["families"]), 0)

static func get_people(city: City) -> int:
	return get_list(city).reduce(func(sum: int, quarter: Dictionary) -> int: return sum + int(count_quarter(quarter)["people"]), 0)

# The whole town: the core and every quarter.
static func get_town_people(city: City) -> int:
	return city.get_total_population() + get_people(city)

static func get_town_families(city: City) -> int:
	return city.households.size() + get_families(city)

# What the whole town holds to eat and gets through in a day, the old town and its quarters together: {"food", "eaten",
# "days", "old_days", "quarter_days"}. For reading only; each part's families still eat from their own stores.
static func get_larder(city: City) -> Dictionary:
	var old_food: float = float(int(city.resources.get("food", 0)))
	var old_eaten: float = float(city.get_food_consumption_for_population(city.get_total_population()))
	var food: float = 0.0
	var eaten: float = 0.0
	if is_open(city):
		food = float((city.quarters.get("chest", {}) as Dictionary).get("food", 0.0))
		for cohort: Dictionary in QuarterLife.get_cohorts(city):
			food += get_goods(cohort, "food")
			eaten += QuarterLife.get_use(city, cohort, "food") / float(Calendar.DAYS_PER_MONTH)
	return {"food": roundi(old_food + food), "eaten": roundi(old_eaten + eaten), "days": (old_food + food) / maxf(1.0, old_eaten + eaten),
		"old_days": old_food / maxf(1.0, old_eaten), "quarter_days": food / maxf(1.0, eaten)}

static func count_values(quarter: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for cohort: Dictionary in (quarter["cohorts"] as Dictionary).values():
		for value: String in cohort["values"]:
			counts[value] = int(counts.get(value, 0)) + int(cohort["values"][value])
	return counts

static func get_goods(cohort: Dictionary, good: String) -> float:
	return float((cohort["goods"] as Dictionary).get(good, 0.0))

static func add_goods(cohort: Dictionary, good: String, amount: float) -> void:
	cohort["goods"][good] = get_goods(cohort, good) + amount

# --- Cohorts ----------------------------------------------------------------------------------------

static func make_cohort() -> Dictionary:
	return {"stages": [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], "lost": 0, "goods": {}, "purse": 0.0,
		"skill": 0.0, "trust": 0.0, "hardship": 0.0, "rung": 0.0, "hungry": 0, "cold": 0, "income": 0.0, "callings": {}, "values": {}, "origins": {}}

static func get_cohort(quarter: Dictionary, livelihood: String) -> Dictionary:
	var cohorts: Dictionary = quarter["cohorts"]
	if not cohorts.has(livelihood):
		cohorts[livelihood] = make_cohort()
	return cohorts[livelihood]

static func merge(into: Dictionary, part: Dictionary) -> void:
	var before: int = count_families(into)
	var added: int = count_families(part)
	TownOrigins.own(into, before)
	TownOrigins.own(part, added)
	if before + added > 0:
		into["income"] = (float(into["income"]) * before + float(part["income"]) * added) / float(before + added)
	if added > before:
		into["hungry"] = part["hungry"]
		into["cold"] = part["cold"]
	for index: int in STAGES.size():
		for column: int in 4:
			into["stages"][index][column] = int(into["stages"][index][column]) + int(part["stages"][index][column])
	into["lost"] = int(into["lost"]) + int(part["lost"])
	into["purse"] = float(into["purse"]) + float(part["purse"])
	for sum: String in SUMS:
		into[sum] = float(into[sum]) + float(part[sum])
	for good: String in part["goods"]:
		add_goods(into, good, get_goods(part, good))
	for table: String in ["callings", "values", "origins"]:
		for key: String in part[table]:
			into[table][key] = int(into[table].get(key, 0)) + int(part[table][key])

# So many families taken out of a cohort by lot, with the children, goods and values that go with them. `stage` takes
# them all from one stage of life; -1 from any.
static func split(cohort: Dictionary, count: int, rng: RandomNumberGenerator, stage: int = -1) -> Dictionary:
	var part: Dictionary = make_cohort()
	var held: int = count_families(cohort)
	var pool: int = held if stage < 0 else int(cohort["stages"][stage][FAMILIES])
	count = clampi(count, 0, pool)
	if count == 0:
		return part
	var share: float = float(count) / float(held)
	TownOrigins.own(cohort, held)
	deal_each(cohort, part, "origins", count, held, TownOrigins.get_dice(rng))
	var left: int = count
	var remaining: int = pool
	for index: int in STAGES.size():
		if stage >= 0 and index != stage:
			continue
		var from: Array = cohort["stages"][index]
		var here: int = int(from[FAMILIES])
		if here == 0:
			continue
		var taken: int = left if remaining == here else clampi(draw(rng, left, float(here) / float(remaining)), maxi(0, left - (remaining - here)), mini(here, left))
		remaining -= here
		left -= taken
		part["stages"][index][FAMILIES] = taken
		from[FAMILIES] = here - taken
		for column: int in [YOUNG, OLDER, GROWN]:
			var children: int = int(from[column]) if taken == here else draw(rng, int(from[column]), float(taken) / float(here))
			part["stages"][index][column] = children
			from[column] = int(from[column]) - children
	part["income"] = cohort["income"]
	part["hungry"] = cohort["hungry"]
	part["cold"] = cohort["cold"]
	part["lost"] = int(cohort["lost"]) if count == held else mini(count, draw(rng, int(cohort["lost"]), share))
	cohort["lost"] = int(cohort["lost"]) - int(part["lost"])
	for sum: String in SUMS + ["purse"]:
		part[sum] = float(cohort[sum]) if count == held else float(cohort[sum]) * share
		cohort[sum] = float(cohort[sum]) - float(part[sum])
	for good: String in cohort["goods"]:
		part["goods"][good] = get_goods(cohort, good) if count == held else get_goods(cohort, good) * share
		cohort["goods"][good] = get_goods(cohort, good) - float(part["goods"][good])
	deal_each(cohort, part, "callings", count, held, rng)
	for value: String in cohort["values"].keys():
		var holders: int = int(cohort["values"][value])
		# No more can hold it than there are families, on either side.
		var taken: int = clampi(draw(rng, holders, share), maxi(0, holders - (held - count)), mini(holders, count))
		move_count(cohort["values"], part["values"], value, taken)
	return part

# Every family has one calling and comes from one place, so these are dealt until all who go have theirs.
static func deal_each(cohort: Dictionary, part: Dictionary, table: String, count: int, held: int, rng: RandomNumberGenerator) -> void:
	var left: int = count
	var remaining: int = held
	for key: String in cohort[table].keys():
		var here: int = int(cohort[table][key])
		var taken: int = left if remaining <= here else clampi(draw(rng, left, float(here) / float(remaining)), maxi(0, left - (remaining - here)), mini(here, left))
		remaining -= here
		left -= taken
		move_count(cohort[table], part[table], key, taken)

static func move_count(from: Dictionary, to: Dictionary, key: String, count: int) -> void:
	if count <= 0:
		return
	to[key] = int(to.get(key, 0)) + count
	from[key] = int(from[key]) - count
	if int(from[key]) <= 0:
		from.erase(key)

# How many of `count` come up at this chance. One by one while few, so a handful keep ordinary luck.
static func draw(rng: RandomNumberGenerator, count: int, chance: float) -> int:
	chance = clampf(chance, 0.0, 1.0)
	if count <= 0 or chance <= 0.0:
		return 0
	if chance >= 1.0:
		return count
	if count <= 60:
		var hits: int = 0
		for index: int in count:
			hits += 1 if rng.randf() < chance else 0
		return hits
	var mean: float = float(count) * chance
	if mean < 12.0 or float(count) - mean < 12.0:
		# Rare among many: how many fall in a long row of small chances.
		var rare: float = minf(mean, float(count) - mean)
		var limit: float = exp(-rare)
		var product: float = rng.randf()
		var seen: int = 0
		while product > limit:
			seen += 1
			product *= rng.randf()
		return clampi(seen if mean <= float(count) - mean else count - seen, 0, count)
	return clampi(roundi(rng.randfn(mean, sqrt(mean * (1.0 - chance)))), 0, count)

# --- Folding ----------------------------------------------------------------------------------------

static func get_livelihood(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		return str(WORKPLACES.get(BuildingTiers.get_base_type(holding.type), "crafts"))
	return str(FAMILY_TRADES.get(household.family_trade, "crafts"))

# One household as a cohort of one. Its goods leave the town's stores with it.
static func read_household(city: City, household: Household) -> Dictionary:
	var cohort: Dictionary = make_cohort()
	var stage: int = maxi(0, STAGES.find(household.lifecycle_stage))
	cohort["stages"][stage] = [1, household.young_children, household.older_children, household.adult_children]
	# Anyone the couple is short of, counted from the whole so the head count is always the household's own.
	cohort["lost"] = 2 + household.get_total_child_count() - household.total_population
	cohort["goods"]["food"] = household.larder
	household.larder = 0.0
	for good: String in household.stores_share.keys():
		var amount: int = TownLedger.get_share(household, good)
		if amount <= 0:
			continue
		TownLedger.set_share(household, good, 0)
		city.remove_resource(good, amount, "to the quarters")
		add_goods(cohort, good, float(amount))
	var holding: Building = FamilyInitiative.get_holding(city, household)
	var calling: String = BuildingTiers.get_base_type(holding.type) if holding != null else ""
	cohort["callings"][calling] = 1
	cohort["origins"][TownOrigins.get_origin(city, household)] = 1
	cohort["skill"] = float(household.proficiency.get(calling, 0.0))
	cohort["trust"] = float(household.trust)
	cohort["hardship"] = float(household.hardship_points)
	cohort["rung"] = float(household.ladder_rung)
	for category: String in household.values:
		for value: String in household.values[category]:
			cohort["values"][value] = 1
	return cohort

static func fold(city: City, household: Household, quarter: Dictionary, livelihood: String = "") -> void:
	var into: String = livelihood if livelihood != "" else get_livelihood(city, household)
	var part: Dictionary = read_household(city, household)
	QuarterHouses.note_kin(city, household, quarter)
	DaughterTown.leave(city, household)
	merge(get_cohort(quarter, into), part)

# A family of a cohort made a household again, with nothing of its own invented. The caller finds it a home.
static func unfold(city: City, quarter: Dictionary, livelihood: String, rng: RandomNumberGenerator, from_stage: int = -1) -> Household:
	var cohort: Dictionary = get_cohort(quarter, livelihood)
	var held: int = count_families(cohort)
	var part: Dictionary = split(cohort, 1, rng, from_stage)
	if count_families(part) == 0:
		return null
	for value: String in part["values"].keys():
		move_count(part["values"], cohort["values"], value, int(part["values"][value]))
	var household: Household = Household.new(city.get_next_household_id(), -1, Household.WORK_PREF_NEUTRAL, count_people(part), Household.RESIDENCE_TEMPORARY)
	for index: int in STAGES.size():
		var stage: Array = part["stages"][index]
		if int(stage[FAMILIES]) == 1:
			household.lifecycle_stage = STAGES[index]
			household.young_children = int(stage[YOUNG])
			household.older_children = int(stage[OLDER])
			household.adult_children = int(stage[GROWN])
	household.total_population = count_people(part)
	household.working_adults = clampi(2 - int(part["lost"]), 0, 2)
	household.origin_household_id = household.id
	household.came_from = str(part["origins"].keys()[0])
	household.set_values(take_profile(cohort, held, rng))
	household.family_trade = HouseholdMigration.get_family_trade_for_calling(household.values)
	household.trust = roundi(part["trust"])
	household.hardship_points = roundi(part["hardship"])
	household.ladder_rung = clampi(roundi(part["rung"]), 0, 2)
	for calling: String in part["callings"]:
		if calling != "":
			household.proficiency[calling] = part["skill"]
			household.prepared_trade = calling if FoundingPreparation.TRADES.has(calling) else ""
	city.households.append(household)
	var kept: Dictionary = make_cohort()
	for good: String in part["goods"]:
		var amount: float = get_goods(part, good)
		if good == "food":
			household.larder = amount
		elif floorf(amount) > 0.0:
			city.add_resource(good, int(amount), "from the quarters")
			TownLedger.set_share(household, good, int(amount))
			kept["goods"][good] = amount - floorf(amount)
		elif amount > 0.0:
			kept["goods"][good] = amount
	# Odd ends too small to carry stay with the neighbours, and so does what it was owed or owes.
	kept["purse"] = part["purse"]
	merge(get_cohort(quarter, livelihood), kept)
	household.update_labor_capacity()
	return household

# One family's values out of a cohort's: some in every part of life, none at odds, none that no one there held.
static func take_profile(cohort: Dictionary, families: int, rng: RandomNumberGenerator) -> Dictionary:
	var profile: Dictionary = {}
	for category: String in CultureValues.CATEGORY_ORDER:
		var held: Array = (CultureValues.CATEGORY_VALUES[category] as Array).filter(func(value: String) -> bool: return cohort["values"].has(value))
		var total: int = held.reduce(func(sum: int, value: String) -> int: return sum + int(cohort["values"][value]), 0)
		var picks: int = clampi(1 + (1 if rng.randf() < float(total) / float(maxi(1, families)) - 1.0 else 0), 1, CultureValues.MAX_VALUES_PER_CATEGORY)
		var chosen: Array = []
		# What every family there holds, this one holds.
		for value: String in held:
			if int(cohort["values"][value]) >= families and chosen.size() < picks:
				chosen.append(value)
		while chosen.size() < picks:
			var open_to: Array = held.filter(func(value: String) -> bool: return not chosen.has(value) and not chosen.any(func(other: String) -> bool: return CultureValues.values_conflict(value, other)))
			if open_to.is_empty():
				break
			var roll: float = rng.randf() * float(open_to.reduce(func(sum: int, value: String) -> int: return sum + int(cohort["values"][value]), 0))
			for value: String in open_to:
				roll -= float(cohort["values"][value])
				if roll <= 0.0 or value == open_to.back():
					chosen.append(value)
					break
		for value: String in chosen:
			cohort["values"][value] = int(cohort["values"][value]) - 1
			if int(cohort["values"][value]) <= 0:
				cohort["values"].erase(value)
		if not chosen.is_empty():
			profile[category] = chosen
	return profile

# --- The ground on each side ------------------------------------------------------------------------

# What part of a side is each kind of ground, and whether loads can come home from it by water.
static func get_ground(city: City, side: String) -> Dictionary:
	var profile: SettlementSiteProfile = city.site_profile
	if profile == null or profile.sampled_bounds.size == Vector2i.ZERO:
		return {"fields": 0.35, "woods": 0.3, "herds": 0.2, "stone": 0.05, "water": 0.0, "river": false}
	var tiles: float = PI * SettlementSiteProfile.ANALYSIS_RADIUS * SettlementSiteProfile.ANALYSIS_RADIUS / 4.0
	var part: Callable = func(kind: String) -> float: return clampf(float(profile.directional_counts.get("%s_%s" % [kind, side], 0)) / tiles, 0.0, 1.0)
	var water: float = part.call("river")
	var woods: float = part.call("forest")
	var rough: float = part.call("rough")
	var open: float = maxf(0.0, 1.0 - water - woods - rough)
	return {
		"fields": open * clampf(0.25 + profile.fertility, 0.1, 0.8), "woods": woods, "herds": open * 0.25 + rough * 0.4,
		"stone": part.call("resource"), "water": water, "river": water > 0.02,
	}

static func describe_ground(city: City, side: String) -> String:
	var ground: Dictionary = get_ground(city, side)
	var parts: Array[String] = []
	for row: Array in [["fields", "farmland"], ["woods", "woods"], ["herds", "grazing"], ["stone", "stone or ore"]]:
		var amount: float = float(ground[row[0]])
		parts.append("%s %s" % ["much" if amount >= 0.35 else "some" if amount >= 0.12 else "little" if amount >= 0.03 else "no", row[1]])
	var text: String = ", ".join(parts)
	return "%s. %s" % [text.left(1).to_upper() + text.substr(1), "Loads can come home by water." if ground["river"] else "Everything comes home by cart."]

# --- Opening one ------------------------------------------------------------------------------------

static func get_why_not(city: City) -> String:
	if not is_on(city):
		return "The town has no quarters."
	for good: String in EconomyBalance.QUARTER_COST:
		if TownLedger.get_community(city, good) < int(EconomyBalance.QUARTER_COST[good]):
			return "The common store needs %d %s to mark out the ground and clear a way in." % [int(EconomyBalance.QUARTER_COST[good]), good]
	return ""

static func is_wanted(city: City) -> bool:
	if not is_on(city):
		return false
	if not is_open(city):
		return city.households.size() > get_core_most(city) or city.households.size() >= EconomyBalance.QUARTER_CORE and int(city.quarters.get("waiting", 0)) >= EconomyBalance.QUARTER_ASKED_AT
	return get_list(city).all(func(quarter: Dictionary) -> bool: return is_full(city, quarter))

static func get_room(city: City) -> int:
	return int(EconomyBalance.QUARTER_ROOM[city.settlement.stage])

static func is_full(city: City, quarter: Dictionary) -> bool:
	return int(count_quarter(quarter)["families"]) >= get_room(city) * EconomyBalance.QUARTER_FULL

# Where people without a home go: the last quarter opened that has room, or the last of all.
static func get_roomiest(city: City) -> Dictionary:
	var list: Array = get_list(city)
	for index: int in range(list.size() - 1, -1, -1):
		if int(count_quarter(list[index])["families"]) < get_room(city):
			return list[index]
	return list.back()

static func open(city: City, side: String, quarter_name: String = "") -> Dictionary:
	if not SIDES.has(side) or get_why_not(city) != "":
		return {}
	for good: String in EconomyBalance.QUARTER_COST:
		city.remove_resource(good, int(EconomyBalance.QUARTER_COST[good]), "a new quarter")
	return add(city, side, quarter_name)

static func add(city: City, side: String, quarter_name: String = "") -> Dictionary:
	var list: Array = get_list(city)
	var quarter: Dictionary = {"id": list.size() + 1, "name": quarter_name if quarter_name != "" else make_name(city, side), "side": side, "opened": city.construction.day, "homes": 0, "cohorts": {}}
	list.append(quarter)
	city.quarters["waiting"] = 0
	city.settlement.record("quarter_%d" % int(quarter["id"]), "%s was marked out %s of the town" % [quarter["name"], SIDE_NAMES[side]])
	return quarter

static func make_name(city: City, side: String) -> String:
	var ground: Dictionary = get_ground(city, side)
	var words: Array[String] = ["%sgate" % str(SIDE_NAMES[side]).capitalize()]
	if ground["river"]:
		words.append_array(["Waterside", "Ferry End", "Bridgefoot"])
	if float(ground["woods"]) >= 0.25:
		words.append_array(["Woodend", "Oakside", "Clearings"])
	if float(ground["fields"]) >= 0.25:
		words.append_array(["Longfield", "Barley End", "Southcroft" if side == "s" else "Newcroft"])
	if float(ground["stone"]) >= 0.05:
		words.append_array(["Quarry Hill", "Stonerow"])
	var taken: Array = get_list(city).map(func(quarter: Dictionary) -> String: return quarter["name"])
	var start: int = absi(hash([city.founding_seed, side, taken.size()])) % words.size()
	for index: int in words.size():
		var word: String = words[(start + index) % words.size()]
		if not taken.has(word):
			return word
	# A grown city names the new after the old.
	for index: int in words.size() * LATER_NAMES.size():
		var word: String = "%s %s" % [LATER_NAMES[(start + index) % LATER_NAMES.size()], words[(start + index / LATER_NAMES.size()) % words.size()]]
		if not taken.has(word) and not word.begins_with("New New"):
			return word
	return "%s %d" % [words[0], taken.size() + 1]

# A couple or newcomers with nowhere to live in the core. True when a quarter took them.
static func settle(city: City, household: Household) -> bool:
	if not is_open(city):
		return false
	fold(city, household, get_roomiest(city), str(FAMILY_TRADES.get(household.family_trade, "crafts")))
	return true

# How many families the first ground holds before some go to the quarters: as many as it has room for where the player
# rules, and fewer in a town left to its keeper, the more towns there are (Realm.advance_month counts them).
static func get_core_most(city: City) -> int:
	var towns: int = int(city.realm.get("towns", 1))
	if towns < 2 or not TownSteward.is_kept(city) or city.has_meta("no_small_cores"):
		return EconomyBalance.QUARTER_CORE_MOST
	return clampi(EconomyBalance.QUARTER_CORES_IN_ALL / towns, EconomyBalance.QUARTER_CORE_LEAST, EconomyBalance.QUARTER_CORE_MOST)

# --- Out of the old town ----------------------------------------------------------------------------------------------

# The first ground grows crowded, and families go to the quarters: first those with no workplace to leave, then the
# newest of a trade the old town has plenty of. Nobody goes who holds an office, or the only knowledge of a craft's way.
static func leave_old_town(city: City) -> Array[Household]:
	var gone: Array[Household] = []
	var most: int = get_core_most(city)
	var over: int = city.households.size() - most
	if not is_open(city) or over <= 0:
		return gone
	var trades: Dictionary = {}
	for household: Household in city.households:
		var livelihood: String = get_livelihood(city, household)
		trades[livelihood] = int(trades.get(livelihood, 0)) + 1
	for mover: Array in get_movers(city):
		if gone.size() >= ceili(over / EconomyBalance.QUARTER_CORE_LEAVES):
			break
		if mover[0] == 1 and int(trades[mover[3]]) <= ceili(float(EconomyBalance.QUARTER_CORE_SAME * most) / float(EconomyBalance.QUARTER_CORE_MOST)):
			continue
		trades[mover[3]] -= 1
		gone.append(mover[2])
	for household: Household in gone:
		var quarter: Dictionary = get_roomiest(city)
		city.settlement.record("moved_out", "%s and others began to leave the crowded old town for %s" % [FamilyNames.get_full(city, household), quarter["name"]])
		fold(city, household, quarter)
	return gone

# Those who could leave, readiest first: [0 without a workplace or 1 with, order, household, livelihood].
static func get_movers(city: City) -> Array:
	var movers: Array = []
	for household: Household in city.households:
		if not is_needed(city, household):
			movers.append([0 if FamilyInitiative.get_holding(city, household) == null else 1, -household.id, household, get_livelihood(city, household)])
	movers.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	return movers

static func is_needed(city: City, household: Household) -> bool:
	if not QuarterHouses.get_spoken_for(city, household).is_empty() or household == TownRegard.get_speaker(city) or household == TownSteward.get_keeper(city) or not CraftWays.get_held(city, household).is_empty():
		return true
	return TownLaws.get_book(city).any(func(law: Dictionary) -> bool: return int(law["keeper"]) == household.id) or GreatWorks.get_list(city).any(func(work: Dictionary) -> bool: return not GreatWorks.is_done(work) and int(work["master"]) == household.id)

static func get_newest(city: City) -> Dictionary:
	return get_list(city).back()

# The side a sensible leader would open next: fields to feed it, water to bring it home, and fewest at work there yet.
static func get_best_side(city: City) -> String:
	var best: String = ""
	var best_score: float = -INF
	for side: String in SIDES:
		var ground: Dictionary = get_ground(city, side)
		var score: float = float(ground["fields"]) + 0.5 * float(ground["woods"]) + 0.3 * float(ground["herds"]) + (0.4 if ground["river"] else 0.0)
		score -= 0.3 * float(get_list(city).filter(func(quarter: Dictionary) -> bool: return quarter["side"] == side).size())
		if score > best_score:
			best = side
			best_score = score
	return best

# A month in which a couple or a newcomer found no home in the core.
static func note_waiting(city: City) -> void:
	var month: int = int(city.resources.get("migration_month_index", 0))
	if is_on(city) and int(city.quarters.get("waited", -1)) != month:
		city.quarters["waited"] = month
		city.quarters["waiting"] = int(city.quarters.get("waiting", 0)) + 1

# --- What the player reads --------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	if str(option.get("do", "")) == "open":
		open(city, str(option.get("side", "")))
	elif str(option.get("do", "")) == "bread":
		CityBread.act(city, option)
	elif str(option.get("do", "")) == "stalls":
		TownStalls.act(city, option)
	elif str(option.get("do", "")) in ["say", "grant", "chest", "watch"]:
		CitySay.act(city, option)
	else:
		QuarterTroubles.act(city, option)

static func get_blocks(city: City) -> Array:
	if not is_on(city) or not is_wanted(city) and not is_open(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "Beyond the town", "note": "%d people" % get_people(city) if is_open(city) else ""}]
	for quarter: Dictionary in get_list(city):
		blocks.append(get_card(city, quarter))
	blocks.append(get_opening_card(city))
	return blocks

# On the Overview, when people have nowhere to live.
static func get_notices(city: City) -> Array[Dictionary]:
	var asked: Array[Dictionary] = CitySay.get_notices(city) + CityBread.get_notices(city) + TownStalls.get_notices(city) + QuarterTroubles.get_notices(city)
	if not is_wanted(city):
		return asked
	var card: Dictionary = get_opening_card(city)
	card["priority"] = 72 if get_why_not(city) == "" else 45
	return asked + ([card] as Array[Dictionary])

static func get_card(city: City, quarter: Dictionary) -> Dictionary:
	var count: Dictionary = count_quarter(quarter)
	var families: int = maxi(1, int(count["families"]))
	var work: Array = []
	var hungry: int = 0
	var rung: float = 0.0
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var here: int = count_families(cohort)
		if here > 0:
			work.append([here, NAMES[livelihood]])
		hungry += here if int(cohort["hungry"]) > 0 else 0
		rung += float(cohort["rung"])
	work.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	var lines: Array = []
	if work.is_empty():
		lines.append("Marked out and empty. The next couples without a home will build here.")
	else:
		lines.append("Most live by %s." % " and ".join(work.slice(0, 2).map(func(row: Array) -> String: return "%s (%d)" % [row[1], row[0]])))
	var fever: String = QuarterTroubles.describe(city, quarter)
	if fever != "":
		lines.append(fever)
	var voice: String = QuarterHouses.describe_voice(city, quarter)
	if voice != "":
		lines.append(voice)
	var feeling: String = CitySay.describe_feeling(quarter) if CitySay.is_on(city) and not work.is_empty() else ""
	if feeling != "":
		lines.append(feeling)
	var homeless: int = maxi(0, int(count["families"]) - int(quarter["homes"]))
	if int(quarter["homes"]) >= get_room(city):
		lines.append("There is no room for another home." if homeless == 0 else "There is no room for another home, and %d families share one." % homeless)
	elif homeless > 0:
		lines.append("%d families are still building a home." % homeless)
	if hungry > 0:
		lines.append("%d families went short of food last month." % hungry)
	var counts: Dictionary = count_values(quarter)
	var common: Array = counts.keys()
	common.sort_custom(func(a: String, b: String) -> bool: return int(counts[a]) > int(counts[b]) or counts[a] == counts[b] and a < b)
	if not common.is_empty() and int(count["families"]) >= 5:
		lines.append("Most widely held: %s." % ", ".join(common.slice(0, 3).map(func(value: String) -> String: return CultureValues.get_display_name(value).to_lower())))
	return {"kind": "card", "title": quarter["name"], "tag": "%d families · %d people" % [count["families"], count["people"]], "tone": "warning" if hungry * 4 > families or fever != "" else "", "lines": lines}

static func get_opening_card(city: City) -> Dictionary:
	var why_not: String = get_why_not(city)
	var waiting: int = int(city.quarters.get("waiting", 0))
	var lines: Array = []
	if is_open(city) and is_wanted(city):
		lines.append("Every quarter is full. Couples can't find a home, and no one new will come.")
	if waiting > 0 and not is_open(city):
		lines.append("In %d months this year a couple or a newcomer found no home here." % waiting)
	lines.append("Open ground on one side and families will settle it. The ground there decides what they can live by, and it can't be moved.")
	if why_not != "":
		lines.append(why_not)
	var buttons: Array = []
	for side: String in SIDES:
		buttons.append({"text": "Open the %s side" % SIDE_NAMES[side], "detail": describe_ground(city, side), "enabled": why_not == "", "action": {"action": "quarters", "do": "open", "side": side}})
	return {"kind": "card", "title": "Ground for more homes" if not is_open(city) else "Open another side", "lines": lines, "buttons": buttons}
