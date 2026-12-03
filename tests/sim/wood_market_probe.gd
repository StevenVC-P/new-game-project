extends "res://tests/sim/tool_drain_probe.gd"

# Wood market probe (WOOD1; docs/sprint/briefs/TOOLR_tool_reserve.md, "WOOD1"). The tool drain probe's
# season lines plus, each month, one "[WOOD1] M" line on why a toolmaker gets or misses wood: on the
# last day before the market day, each worked toolmaker family's wood (its share, its keep by part:
# its hearth's winter fuel, its workshop's month of inputs, its sites, its want, its food budget), the
# woodcutters' and everyone's wood shares, keeps and offers, all families' wants; after the market,
# what wood cleared and at what price, and what the toolmakers then hold; over the month, the
# toolmakers' days by what limited their wood at the day's end (enough; own wood that the hearths'
# shortfall cancels; none), and the hearths' reserve against the need of the hearths the community
# actually warms (those whose own wood doesn't cover today). Read-only, as the parent probe.
#
#   godot_run.ps1 tests/sim/wood_market_probe.gd -ScriptArgs "--environments=balanced --starts=1 --from=1 --years=4 --arrivals=4 --meta=upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer,tool_reserve --yearly"

var month: Dictionary = {}

func on_day(town: City, day: int, state: Dictionary) -> void:
	super.on_day(town, day, state)
	if bool(state["ended"]) or town.households.is_empty():
		return
	var saved: Dictionary = take_caches(town)
	tally_wood_day(town)
	if day % MONTH_DAYS == MONTH_DAYS - 1:
		month["pre"] = market_view(town)
		month["pre_day"] = day
	elif day % MONTH_DAYS == 0 and month.has("pre"):
		var line: Dictionary = {"town": state["label"], "day": int(month["pre_day"]), "season": town.get_season_index(), "people": town.get_total_population(),
			"pre": month["pre"], "cleared": (town.market_last.get("wood", {}) as Dictionary).duplicate(), "after": toolmaker_wood(town),
			"tally": month.get("tally", {})}
		print("[WOOD1] M " + JSON.stringify(line))
		month = {}
	give_back_caches(town, saved)

func toolmakers(town: City) -> Array[Household]:
	var list: Array[Household] = []
	for building: Building in town.buildings:
		if base_of(building) == "toolmaker" and building.has_worker():
			var household: Household = town.get_household_by_id(building.assigned_household_id)
			if household != null:
				list.append(household)
	return list

func toolmaker_wood(town: City) -> Dictionary:
	var held: Dictionary = {}
	for household: Household in toolmakers(town):
		held[str(household.id)] = TownLedger.get_share(household, "wood")
	return held

func tally_wood_day(town: City) -> void:
	if not month.has("tally"):
		month["tally"] = {}
	var t: Dictionary = month["tally"]
	var reserve: int = TownFuel.get_reserve(town, "wood")
	var community: int = TownLedger.get_community(town, "wood")
	var per_tool: int = EconomyBalance.TOOLMAKER_WOOD_PER_TOOL
	for household: Household in toolmakers(town):
		var own: int = TownLedger.get_share(household, "wood")
		var key: String = "enough"
		if community - reserve + own < per_tool:
			key = "own_cancelled" if own >= per_tool else ("none_own" if own <= 0 else "little_own")
		t[key] = int(t.get(key, 0)) + 1
	# What the hearths the community warms need today: each hearth's need beyond its own wood.
	var season_index: int = town.get_season_index()
	var community_warms: float = 0.0
	for household: Household in town.households:
		var hearth: float = TownFuel.get_household_need(town, household, season_index)
		var own_wood: float = float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed
		community_warms += maxf(0.0, hearth - maxf(0.0, own_wood))
	t["days"] = int(t.get("days", 0)) + 1
	t["reserve_sum"] = int(t.get("reserve_sum", 0)) + reserve
	t["community_sum"] = int(t.get("community_sum", 0)) + community
	t["community_warms_x5_sum"] = int(t.get("community_warms_x5_sum", 0)) + int(ceil(community_warms * EconomyBalance.FUEL_RESERVE_DAYS))

func market_view(town: City) -> Dictionary:
	var makers: Array = []
	for household: Household in toolmakers(town):
		makers.append({"id": household.id, "share": TownLedger.get_share(household, "wood"),
			"keep": TownMarket.get_keep(town, household, "wood"),
			"fuel_keep": int(ceil(TownFuel.get_household_need(town, household, 3) * float(EconomyBalance.MARKET_WANTS_FUEL_DAYS))) if TownFuel.is_on(town) else 0,
			"input_need": TownMarket.get_workshop_input_need(town, household, "wood"), "sites": TownMarket.get_project_need(town, household, "wood"),
			"want": TownMarket.get_want(town, household, "wood"), "food_share": TownLedger.get_share(household, "food"),
			"food_budget": snappedf(TownMarket.get_food_budget(town, household), 0.1), "market_share": TownMarket.get_market_share(household)})
	var groups: Dictionary = {}
	var wants_total: int = 0
	var wanting: int = 0
	# Who could pay at market: food held beyond the market's keep (TownMarket.get_food_budget).
	var payers: int = 0
	var budget_sum: float = 0.0
	var food_shares: int = 0
	var food_keeps: int = 0
	for household: Household in town.households:
		var budget: float = TownMarket.get_food_budget(town, household)
		payers += 1 if budget >= 1.0 else 0
		budget_sum += budget
		food_shares += TownLedger.get_share(household, "food")
		food_keeps += TownMarket.get_keep(town, household, "food")
	for household: Household in town.households:
		var work: String = TownDemographics.occupation_of(town, household)
		var group: String = work if work in ["woodcutter", "toolmaker"] else "others"
		if not groups.has(group):
			groups[group] = {"families": 0, "share": 0, "keep": 0, "offer": 0}
		var g: Dictionary = groups[group]
		g["families"] = int(g["families"]) + 1
		g["share"] = int(g["share"]) + TownLedger.get_share(household, "wood")
		g["keep"] = int(g["keep"]) + TownMarket.get_keep(town, household, "wood")
		g["offer"] = int(g["offer"]) + int(floor(float(maxi(0, int(TownMarket.get_offers(town, household).get("wood", 0)))) * TownMarket.get_market_share(household)))
		var want: int = int(floor(float(maxi(0, TownMarket.get_want(town, household, "wood"))) * TownMarket.get_market_share(household)))
		if want > 0:
			wants_total += want
			wanting += 1
	return {"community": TownLedger.get_community(town, "wood"), "reserve": TownFuel.get_reserve(town, "wood"), "price": TownMarket.get_price(town, "wood"),
		"toolmakers": makers, "groups": groups, "wants_total": wants_total, "families_wanting": wanting,
		"food": {"families_able_to_pay": payers, "budget_sum": roundi(budget_sum), "families_food": food_shares, "families_food_keep": food_keeps,
			"community_food": TownLedger.get_community(town, "food"), "households": town.households.size()},
		"traded_so_far": town.market_traded.duplicate()}
