class_name ToolOutlook
extends RefCounted

# TOOLW slice 1 (docs/sprint/briefs/TOOLW_tools_wall.md, "How it works" 1): how long the town's tools
# hold at today's size. A pure reader: it derives everything from saved state, draws no RNG, uses no
# `_flows` (unsaved) and writes nothing, so it reads the same in a loaded game and in the harness.

# What the toolmakers are known to make and the workplaces use, per month, and what that leaves:
#   use          tools a month the workplaces draw (upkeep after grace plus what workshops consume)
#   making_open  tools a month the town's toolmakers make with wood in hand
#   winter_share 0..1, how much of that the winter wood allows (hearths come first)
#   making       the year's average a month: making_open less the winter the wood cannot cover
#   balance      making - use
#   tools        the tools in store
#   cover_months tools / -balance while the balance is negative, else INF ("keeps up")
#   makers       toolmaking workplaces a family works
#   workplaces   workplaces that draw upkeep tools
#   per_maker    how many workplaces one toolmaker keeps in tools (year-averaged)
static func read(city: City) -> Dictionary:
	var days_month: float = float(Calendar.DAYS_PER_MONTH)
	var use: float = FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_TOOLS, Calendar.DAYS_PER_YEAR) / float(Calendar.MONTHS_PER_YEAR)
	var making_open: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_TOOLS) * days_month
	var winter_share: float = get_winter_share(city, making_open)
	# Winter is a quarter of the year.
	var making: float = making_open * (0.75 + 0.25 * winter_share)
	var balance: float = making - use
	var makers: int = 0
	var workplaces: int = 0
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_TOOLS:
			makers += 1
		if building.needs_maintenance() and building.receives_maintenance:
			workplaces += 1
	var tools: int = int(city.resources.get(TownInfluence.ACTIVITY_TOOLS, 0))
	var cover: float = float(tools) / -balance if balance < 0.0 else INF
	var per_maker: float = 0.0
	if makers > 0 and workplaces > 0 and use > 0.0:
		per_maker = (making / float(makers)) / (use / float(workplaces))
	return {
		"use": use, "making_open": making_open, "winter_share": winter_share, "making": making, "balance": balance,
		"tools": tools, "cover_months": cover, "makers": makers, "workplaces": workplaces, "per_maker": per_maker,
	}

# How much of a winter's toolmaking the community's wood allows: what lies beyond the hearths' winter
# need (as City.apply_input_output_production leaves it to workshops), over the wood the winter's
# tools would take. Today usually 0.
static func get_winter_share(city: City, making_open: float) -> float:
	if making_open <= 0.0:
		return 0.0
	var winter_days: float = float(Calendar.DAYS_PER_YEAR) / 4.0
	var hearths: float = TownFuel.get_daily_need(city, 3) * winter_days
	var spare: float = float(TownLedger.get_community(city, "wood")) - hearths
	var wanted: float = making_open * 3.0 * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL)
	return clampf(spare / wanted, 0.0, 1.0)

# The card's test: a negative balance and cover under `months`.
static func is_short(outlook: Dictionary, months: float = EconomyBalance.TOOL_OUTLOOK_WARN_MONTHS) -> bool:
	return float(outlook["balance"]) < 0.0 and float(outlook["cover_months"]) < months
