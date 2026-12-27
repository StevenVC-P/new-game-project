extends "res://tests/sim/growth_pressure_check.gd"

# Who changes work, from what to what, and why. Plays the growth pressure check unchanged (same options)
# and prints one "[CHANGE]" line for each change of work a review makes: the day, the two trades, what
# prompted the look, the margin, and the town then (people, families at each trade, days of food, prices).
# `--reviews` prints the looks that changed nothing too. Only reads the town.
#
#   godot_run.ps1 tests/sim/work_change_trace.gd -ScriptArgs "--environments=fertile_valley --starts=3 --years=6 --meta=..." -Filter '^\[CHANGE\]'

var all_reviews: bool = false
var seen: Dictionary = {}

func run() -> void:
	all_reviews = OS.get_cmdline_user_args().has("--reviews")
	super.run()

func on_day(town: City, day: int, state: Dictionary) -> void:
	super.on_day(town, day, state)
	var log: Array = town.influence._work_review_log
	var key: int = town.get_instance_id()
	var from: int = int(seen.get(key, 0))
	if from > log.size():
		from = 0
	for index: int in range(from, log.size()):
		var entry: Dictionary = log[index]
		if bool(entry.get("deferred", false)) or not (all_reviews or bool(entry.get("changed", false))):
			continue
		print("[CHANGE] " + JSON.stringify({"day": day, "people": town.get_total_population(), "food_days": snappedf(FamilyInitiative.get_food_days(town), 0.1), "trades": count_trades(town), "prices": town.market_prices, "review": entry}))
	seen[key] = log.size()

func count_trades(town: City) -> Dictionary:
	var trades: Dictionary = {}
	for household: Household in town.households:
		var holding: Building = FamilyInitiative.get_holding(town, household)
		var trade: String = BuildingTiers.get_base_type(holding.type) if holding != null else "none"
		trades[trade] = int(trades.get(trade, 0)) + 1
	return trades
