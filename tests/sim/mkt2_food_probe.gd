extends SceneTree

# Diagnostic (MKT2): why food is never a traded good at the market day. On the last days of each
# month, per family: its food share, its food keep (60 days of eating), its food budget, the goods
# it offers and wants, and whether "food" is among the goods the market lists. Also the food that
# changed hands as payment (market_last[good].food) against market_traded["food"].
#   <godot> --headless --path . --script res://tests/sim/mkt2_food_probe.gd -- --environment=balanced --start=0 --compact=private --days=720 > probe.log

const Divergence = preload("res://tests/sim/divergence_check.gd")
const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var environment: String = "balanced"
	var start: int = 0
	var preset: String = "private"
	var days: int = 720
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--environment="):
			environment = argument.trim_prefix("--environment=")
		elif argument.begins_with("--start="):
			start = int(argument.trim_prefix("--start="))
		elif argument.begins_with("--compact="):
			preset = argument.trim_prefix("--compact=")
		elif argument.begins_with("--days="):
			days = int(argument.trim_prefix("--days="))
	var site: Dictionary = (Divergence.classify(Divergence.collect_pool())[environment] as Array)[start]
	var city: City = Divergence.found(site, start)
	TownCompact.set_preset(city, preset)
	var scenario: Dictionary = Divergence.BASE.duplicate(true)
	scenario["each_day"] = func(town: City, day: int, _player) -> void:
		if day % Calendar.DAYS_PER_MONTH != 0 or day == 0:
			return
		var pool: int = 0
		var goods_paid: Array = []
		for good: String in town.market_last.keys():
			pool += int((town.market_last[good] as Dictionary).get("food", 0))
			goods_paid.append(good)
		print("[MKT2] day %d | last market goods %s food paid as price %d | market_traded food %d | food in SHOWN_GOODS %s | sold-for-food on hungry days %d" % [day, str(goods_paid), pool, int(town.market_traded.get("food", 0)), str(TownLedger.SHOWN_GOODS.has("food")), town.market_emergency_sales])
		for household: Household in town.households:
			var food: int = TownLedger.get_share(household, "food")
			print("[MKT2]   household %d food share %d keep %d (need/day %.1f) budget %.0f | offers %s | wants %s" % [household.id, food, TownMarket.get_keep(town, household, "food"), HouseholdEconomy.get_daily_need(household), TownMarket.get_food_budget(town, household), str(TownMarket.get_offers(town, household)), str(TownMarket.get_wants(town, household))])
	StandInPlayerScript.new().play(city, scenario, days)
	quit()
