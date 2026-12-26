class_name SecondCraft
extends RefCounted

# A second craft at home (docs/FAMILY_WORK_PROPOSAL.md, steps 1 and 2; docs/TOWN_TRADES_PROPOSAL.md, T0). A town of
# six families needs a tenth of a tanner, and could only have a whole one or none. Here a family with time its main
# living doesn't need makes baskets, rope, candles, leather or cut stone at home, by hand.
#
# - Its time is what it already had to spare: the ease of a family that has enough (HouseholdEffort), and the days a
#   workshop stands with all the town wants of its goods made (ProductLines.take_day), up to half of a day.
#   Ease costs the main living nothing, since a family at its ease already makes less for it.
# - It chooses by what the town lacks, what it can reach to work, how many homes already make it, winter, its skill
#   and its values. Hunger or cold ends it (HouseholdEconomy.get_comfort).
# - What it makes is its own, as all side work is. It never makes food nor works it.
# - It learns the trade by it, which draws it to take the trade up in full once the town wants more.
#
# A side-work activity like the others (HouseholdEconomy.decide_time), written "craft:<good>". On with the product
# lines, once chosen: kept in City.product_lines[KEY], so it is saved. The harness's meta is the same word.

const KEY: String = "second_craft"
const PREFIX: String = "craft:"
# The trades whose hand work needs no more than a hearth and a bench.
const HOME_TRADES: Array[String] = ["joiner", "tannery", "weaver", "stoneworks"]
const NAMES: Dictionary = {"baskets": "weaving baskets", "leather": "tanning hides", "candles": "dipping candles", "rope": "twisting rope", "cut_stone": "dressing stone"}

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and (bool(city.product_lines.get(KEY, false)) or city.has_meta(KEY))

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func is_craft(activity: String) -> bool:
	return activity.begins_with(PREFIX)

static func get_good(activity: String) -> String:
	return activity.trim_prefix(PREFIX)

static func name_craft(activity: String) -> String:
	var good: String = get_good(activity)
	return str(NAMES.get(good, "making " + ProductLines.name_good(good).to_lower()))

# {good: {"trade", "recipes": [best first]}} of all that can be made at home.
static func get_crafts() -> Dictionary:
	var crafts: Dictionary = {}
	for trade: String in HOME_TRADES:
		for recipe: Dictionary in ProductLines.get_recipes(trade):
			if int(recipe["level"]) != ProductLines.HAND_WORK or bool(recipe.get("food", false)) or recipe.has("digs") or recipe.has("gathers") or recipe.has("land") or (recipe["inputs"] as Dictionary).has("food"):
				continue
			var good: String = str(recipe["good"])
			if not crafts.has(good):
				crafts[good] = {"trade": trade, "recipes": []}
			(crafts[good]["recipes"] as Array).append(recipe)
	return crafts

static func get_trade(activity: String) -> String:
	return str((get_crafts().get(get_good(activity), {}) as Dictionary).get("trade", ""))

# --- Time ------------------------------------------------------------------------------------------

# The part of a day a family that has enough doesn't work (its main living already goes without it).
static func get_ease(city: City, household: Household) -> float:
	return 1.0 - HouseholdEffort.get_output_factor(city, household)

# The part of a day its workshop has nothing to do, the town having all it wants of its goods.
static func get_slack(city: City, holding: Building) -> float:
	if holding == null:
		return 0.0
	var base: String = BuildingTiers.get_base_type(holding.type)
	var own: String = ProductLines.get_own_good(base)
	if own == "":
		return EconomyBalance.CRAFT_MOST if int((city.product_lines.get(ProductLines.IDLE, {}) as Dictionary).get(str(holding.id), 0)) > 0 else 0.0
	if ProductLines.get_recipes(base).is_empty() or (EconomyBalance.PRODUCTION[base]["inputs"] as Dictionary).is_empty():
		return 0.0
	var full: float = (ProductLines.get_good_fill(city, own) - EconomyBalance.CRAFT_SLACK_FROM) / (1.0 - EconomyBalance.CRAFT_SLACK_FROM)
	return EconomyBalance.CRAFT_MOST * clampf(full, 0.0, 1.0) if full > 0.0 and ProductLines.choose_recipe(city, holding).is_empty() else 0.0

static func get_free_share(city: City, household: Household, holding: Building) -> float:
	return minf(EconomyBalance.CRAFT_MOST, get_ease(city, household) + get_slack(city, holding))

# --- The choice ------------------------------------------------------------------------------------

# How many of its inputs a family may use at home: its own beyond what it keeps, and the community's beyond the
# hearths' reserve and the toolmakers' wood.
static func get_own_spare(city: City, household: Household, input: String) -> int:
	return maxi(0, TownLedger.get_share(household, input) - TownMarket.get_keep(city, household, input))

static func get_usable(city: City, household: Household, good: String, input: String) -> int:
	return get_own_spare(city, household, input) + maxi(0, TownLedger.get_community(city, input) - TownFuel.get_reserve(city, input) - EssentialsFirst.get_kept_for_tools(city, good, input))

# The first way of making a good whose inputs the family can reach ({} for none).
static func get_recipe(city: City, household: Household, good: String) -> Dictionary:
	for recipe: Dictionary in (get_crafts().get(good, {}) as Dictionary).get("recipes", []):
		if (recipe["inputs"] as Dictionary).keys().all(func(input: String) -> bool: return get_usable(city, household, good, input) >= int(recipe["inputs"][input])):
			return recipe
	return {}

# Runs a day of a recipe at home, for a family giving it `share` of the day.
static func get_pace(city: City, household: Household, recipe: Dictionary, share: float) -> float:
	var good: String = str(recipe["good"])
	return share * float(EconomyBalance.LINE_RATE[good]) * EconomyBalance.TIER0_OUTPUT_FRACTION * float(recipe.get("pace", 1.0)) * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, get_trade(PREFIX + good)) * (1.0 + EconomyBalance.LINE_CRAFT_BONUS * ProductLines.get_craft(city, household.id, good))

# How much of what the town still lacks of a good other homes will make over the coming season, 0 to 1.
static func get_others_part(city: City, household: Household, good: String, recipe: Dictionary) -> float:
	var coming: float = 0.0
	for other: Household in city.households:
		if other != household and other.secondary_activity == PREFIX + good:
			coming += get_pace(city, other, recipe, other.secondary_share)
	var lacking: float = ProductLines.get_target(city, good) - float(ProductLines.get_stock(city, good))
	return clampf(coming * float(recipe.get("yield", 1)) * EconomyBalance.CRAFT_AHEAD_DAYS / maxf(1.0, lacking), 0.0, 1.0)

# The activities open to a family now.
static func get_activities(city: City) -> Array[String]:
	var activities: Array[String] = []
	if is_on(city):
		for good: String in get_crafts():
			if ProductLines.get_good_fill(city, good) < 1.0:
				activities.append(PREFIX + good)
	return activities

# As HouseholdEconomy.get_secondary_desire, which calls it.
static func get_desire(city: City, household: Household, holding: Building, activity: String) -> Dictionary:
	var result: Dictionary = {"possible": false, "score": 0.0, "terms": [], "appeal": 0.0, "prepare": 0.0, "pride": 0.0}
	var good: String = get_good(activity)
	var trade: String = get_trade(activity)
	var free: float = get_free_share(city, household, holding)
	var comfort: float = HouseholdEconomy.get_comfort(city, household)
	if trade == "" or BuildingTiers.get_base_type(holding.type) == trade or free < EconomyBalance.CRAFT_LEAST or comfort <= 0.0:
		return result
	var recipe: Dictionary = get_recipe(city, household, good)
	if recipe.is_empty():
		return result
	result["possible"] = true
	var terms: Array = []
	var goods_name: String = ProductLines.name_good(good).to_lower()
	FamilyInitiative.add(terms, EconomyBalance.CRAFT_LACK_WEIGHT * (1.0 - ProductLines.get_good_fill(city, good)) * comfort, "the town lacks " + goods_name)
	FamilyInitiative.add(terms, EconomyBalance.CRAFT_FREE_WEIGHT * free / EconomyBalance.CRAFT_MOST, "it has time to spare")
	var others: float = get_others_part(city, household, good, recipe)
	if others > 0.0:
		FamilyInitiative.add(terms, -EconomyBalance.CRAFT_LACK_WEIGHT * others, "other homes already make " + goods_name)
	if city.get_season_index() == 3:
		FamilyInitiative.add(terms, EconomyBalance.CRAFT_WINTER_WEIGHT, "winter is the time for it")
	var knows: float = maxf(HouseholdEconomy.get_level(household, trade), ProductLines.get_craft(city, household.id, good))
	if knows >= HouseholdEconomy.FORGOTTEN_BELOW:
		FamilyInitiative.add(terms, HouseholdEconomy.KNOWS_WEIGHT * knows, "it knows how")
	if household.get_match_quality(trade) == CultureEffects.MATCH_GOOD:
		FamilyInitiative.add(terms, EconomyBalance.CRAFT_DRAWN_WEIGHT, "it is drawn to such work")
	var diligence: int = HouseholdCharacter.get_axis(household, HouseholdCharacter.DILIGENCE)
	if diligence != 0:
		FamilyInitiative.add(terms, EconomyBalance.CRAFT_VALUE_WEIGHT * diligence, "it is glad of the work" if diligence > 0 else "it guards its rest")
	var self_reliant: int = HouseholdCharacter.get_strength(household, "self_reliant")
	if self_reliant > 0:
		FamilyInitiative.add(terms, EconomyBalance.CRAFT_VALUE_WEIGHT * self_reliant, "it would rather rely on itself")
	result["score"] = FamilyInitiative.sum(terms)
	result["terms"] = terms
	return result

# --- The day --------------------------------------------------------------------------------------

# What a family makes in the time it gives today. Returns the goods made.
static func work(city: City, household: Household, share: float) -> int:
	var good: String = get_good(household.secondary_activity)
	var recipe: Dictionary = get_recipe(city, household, good)
	if recipe.is_empty() or share <= 0.0 or ProductLines.get_good_fill(city, good) >= 1.0:
		return 0
	var key: String = "home:%d:" % household.id
	# A day's practice, once its shares of days add up to one.
	if ProductLines.take_whole(city, key + "days", share) > 0:
		ProductLines.practise(city, household.id, good)
	var runs: int = ProductLines.take_whole(city, key + good, get_pace(city, household, recipe, share))
	for input: String in recipe["inputs"]:
		runs = mini(runs, get_usable(city, household, good, input) / int(recipe["inputs"][input]))
	if runs <= 0:
		return 0
	for input: String in recipe["inputs"]:
		var used: int = runs * int(recipe["inputs"][input])
		var own: int = mini(used, get_own_spare(city, household, input))
		city.remove_resource(input, used, "used")
		TownLedger.set_share(household, input, TownLedger.get_share(household, input) - own)
	var made: int = runs * int(recipe.get("yield", 1))
	if TownCompact.is_set(city):
		TownLedger.credit(city, household, good, made, "made")
	else:
		city.add_resource(good, made, "made")
	for tally_key: String in [ProductLines.MADE, "made_at_home"]:
		var tally: Dictionary = ProductLines.get_table(city, tally_key)
		tally[good] = int(tally.get(good, 0)) + made
	return made

# Once a month: fractions of work left by families who are gone.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var carry: Dictionary = ProductLines.get_table(city, ProductLines.CARRY)
	for key: String in carry.keys():
		if key.begins_with("home:") and city.get_household_by_id(int(key.get_slice(":", 1))) == null:
			carry.erase(key)
