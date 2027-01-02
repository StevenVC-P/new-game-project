extends RefCounted
# The one list of saved fields sprint experiments added, for every pinned-md5 reference test.
# Each stays empty or at its default with its meta off, so stripping them keeps a pre-experiment
# capture comparable. A new saved field an experiment adds goes here, in this one list.

const CITY: Array[String] = [
	"soft_need_carry", "soft_need_window", "soft_need_share", "cloth_made", "own_clothing_worn",
	"newcomers_waiting", "policies", "policy_unlocked", "policy_log", "founders_values", "policies_enabled",
	"pottery", "winter_tool_reserve", "winter_buys_wood", "winter_bank_wood", "winter_sells_wood", "wood_barter_for",
	"winter_unlocked", "winter_short_mark", "winter_tally",
	# C2a (TownCommissions).
	"commissions", "next_commission_id", "commissions_enabled",
	# C3a (IronLine, meta "c3_iron").
	"iron_line_stage", "iron_line",
	# The product lines (ProductLines).
	"product_lines",
	# Coins (NationCoin).
	"nation",
	# Calls on the families' stores (CommonCall).
	"common_calls",
	# The wagon train (WagonTrain).
	"wagon_train",
	# The rule for the town's woods (CommonWoods).
	"common_woods",
	"town_orders",
	"year_tale",
	# A town kept by a leader, and one founded from another (TownSteward, DaughterTown, Realm).
	"steward", "carried_names", "realm",
	# C1f (FamilyMarket, meta "market_review").
	"market_priced_days", "live_market",
	# Who founded it and the weather it has (FoundingCompany, TownWeather).
	"founding_company", "weather", "mood", "tenure", "hired", "charter", "guide", "menus", "record", "settlers_chest", "quarters", "laws", "makes_do", "works",
	# Who plans the town (WhoPlans): empty in a town that was never asked.
	"founding",
	# What families were promised for their work (Bargains): empty where the player asked for none.
	"bargains",
	# Its weather, robbers and ground (Perils): empty in a town not founded in the game, and in older games.
	"perils",
	# The kinds of wood and stone in its store (LocalMaterials).
	"hardwood_share", "quarried_stone",
	# When a family was last honoured, and how each answered the marking of the woods (FamilyFavours, MarkedLand).
	"favours",
]
# Construction projects' fields (C2a commissions).
const PROJECT: Array[String] = ["commission_id", "site_note", "wood_kind", "stone_kind"]
# What it is built of (LocalMaterials).
const BUILDING: Array[String] = ["wood_kind", "stone_kind", "wear_factor"]
const HOUSEHOLD: Array[String] = ["spun_cloth", "water_share", "water_short_days", "warmth_own_month", "warmth_store_month", "inputs_food_owed", "wounds", "military_proficiency", "grant_days",
	# Where a family came from (TownOrigins).
	"came_from",
	# Its last decisions, told on its page (FamilyInitiative.note).
	"decision_log",
	# What moved its trust, and why (FamilyFavours).
	"trust_log"]
# The battles trial (TownBattle), on the town's defense.
const DEFENSE: Array[String] = ["battles", "battle_reports", "wounded", "killed", "drill", "musters", "mustered_household_ids", "drilling_household_ids", "pays", "raid_kind", "tribute_day", "tradition", "camp", "march", "quiet_until", "front"]

# Dealings with the player's other towns (SisterTowns), on the town's trade.
const TRADE: Array[String] = ["sisters"]

# How yesterday's hours were spent (HouseholdEconomy.plan_day), saved since 2026-12-30.
const INFLUENCE: Array[String] = ["secondary_today", "craft_today"]

# A deep copy of a GameState.capture_city dictionary without the added fields.
static func strip(data: Dictionary) -> Dictionary:
	var stripped: Dictionary = data.duplicate(true)
	for key: String in CITY:
		(stripped["fields"] as Dictionary).erase(key)
	# The number of the newest family to leave, so that it isn't given again (City.let_go_of).
	((stripped["fields"] as Dictionary).get("resources", {}) as Dictionary).erase(City.LAST_NUMBER)
	for key: String in DEFENSE:
		(stripped.get("defense", {}) as Dictionary).erase(key)
	for key: String in TRADE:
		(stripped.get("trade", {}) as Dictionary).erase(key)
	for key: String in INFLUENCE:
		(stripped.get("influence", {}) as Dictionary).erase(key)
	for household: Dictionary in stripped.get("households", []):
		for key: String in HOUSEHOLD:
			household.erase(key)
	for project: Dictionary in stripped.get("projects", []):
		for key: String in PROJECT:
			project.erase(key)
	for building: Dictionary in stripped.get("buildings", []):
		for key: String in BUILDING:
			building.erase(key)
	return unname(stripped, get_numbers(stripped))

# Families were "Household 3" in saved notes and memories before they had names (FamilyNames, 2026-12-24). The
# reference towns' prints are from then, so their text is put back as it was: only the wording may differ.
const REWORDED: Dictionary = {
	" did not return the help": " did not return its help", " shared their food in the shortage": " shared its food in the shortage",
	" did not share their food in the shortage": " did not share its food in the shortage",
}

# {the head's name: the number the family had}
static func get_numbers(data: Dictionary) -> Dictionary:
	var numbers: Dictionary = {}
	for id in range(FamilyNames.HEADS.size()):
		numbers[FamilyNames.pick_at(FamilyNames.HEADS, int(data["fields"]["founding_seed"]), data["fields"]["tile"], id, "head")] = id + 1
	return numbers

static func unname(value: Variant, numbers: Dictionary) -> Variant:
	if value is Dictionary:
		for key: Variant in value:
			value[key] = unname(value[key], numbers)
	elif value is Array:
		for index in range(value.size()):
			value[index] = unname(value[index], numbers)
	elif value is String and value.contains(" "):
		return unname_text(value, numbers)
	return value

static func unname_text(text: String, numbers: Dictionary) -> String:
	var named: RegEx = RegEx.create_from_string("\\b(%s) (?:%s)\\b" % ["|".join(FamilyNames.HEADS), "|".join(FamilyNames.LINEAGES)])
	var found: Array[RegExMatch] = named.search_all(text)
	found.reverse()
	for one: RegExMatch in found:
		text = text.left(one.get_start()) + "Household %d" % int(numbers[one.get_string(1)]) + text.substr(one.get_end())
	if text.contains("Household "):
		for words: String in REWORDED:
			text = text.replace(words, REWORDED[words])
		text = RegEx.create_from_string("(honoured Household \\d+ for) their").sub(text, "$1 its")
		text = RegEx.create_from_string("(Household \\d+ build) their").sub(text, "$1 its")
	# The chronicle told a death by the family's id, one less than its number.
	var death: RegExMatch = RegEx.create_from_string("of Household (\\d+) died of").search(text)
	return text if death == null else text.replace(death.get_string(), "of Household %d died of" % (int(death.get_string(1)) - 1))
