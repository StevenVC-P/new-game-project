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
]
# Construction projects' fields (C2a commissions).
const PROJECT: Array[String] = ["commission_id", "site_note"]
const HOUSEHOLD: Array[String] = ["spun_cloth", "water_share", "water_short_days", "wood_plan", "wood_gap", "wood_plan_reason", "wood_work_camp", "wood_work_share", "wood_work_cutter", "warmth_own_month", "warmth_store_month", "inputs_food_owed", "wounds", "military_proficiency"]
# The battles trial (TownBattle), on the town's defense.
const DEFENSE: Array[String] = ["battles", "battle_reports", "wounded", "killed", "drill", "musters", "mustered_household_ids", "drilling_household_ids", "pays", "raid_kind", "tribute_day", "tradition", "camp", "march", "quiet_until", "front"]

# Dealings with the player's other towns (SisterTowns), on the town's trade.
const TRADE: Array[String] = ["sisters"]

# A deep copy of a GameState.capture_city dictionary without the added fields.
static func strip(data: Dictionary) -> Dictionary:
	var stripped: Dictionary = data.duplicate(true)
	for key: String in CITY:
		(stripped["fields"] as Dictionary).erase(key)
	for key: String in DEFENSE:
		(stripped.get("defense", {}) as Dictionary).erase(key)
	for key: String in TRADE:
		(stripped.get("trade", {}) as Dictionary).erase(key)
	for household: Dictionary in stripped.get("households", []):
		for key: String in HOUSEHOLD:
			household.erase(key)
	for project: Dictionary in stripped.get("projects", []):
		for key: String in PROJECT:
			project.erase(key)
	return stripped
