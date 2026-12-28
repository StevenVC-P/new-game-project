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
	# Under the iron line (C3a) the toolmakers work the iron the town holds and its smelters bring in
	# first, five tools a bar and in winter too, and wood with the rest of their work.
	var iron_worked: float = 0.0
	if IronLine.is_on(city):
		iron_worked = get_iron_worked(city, making_open)
		making = iron_worked * float(EconomyBalance.TOOLS_PER_IRON) + (making_open - iron_worked / IronLine.get_iron_per_work()) * (0.75 + 0.25 * winter_share)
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
	var outlook: Dictionary = {
		"use": use, "making_open": making_open, "winter_share": winter_share, "making": making, "balance": balance,
		"tools": tools, "cover_months": cover, "makers": makers, "workplaces": workplaces, "per_maker": per_maker,
	}
	if IronLine.is_on(city):
		outlook["iron_worked"] = iron_worked
		outlook["iron_line"] = IronLine.describe_for_outlook(city)
	return outlook

# Iron a month the toolmakers can work, year-averaged (C3a): what their work could take
# (making_open's work, TOOLMAKER_IRON_PER_DAY for each wood tool's), against the iron in store and
# what the smelters bring in over a year, spread over its months.
static func get_iron_worked(city: City, making_open: float) -> float:
	var could: float = making_open * IronLine.get_iron_per_work()
	# Under C3b, as far as the forge's charcoal goes too (IronLine.get_flows).
	var held: float = float(IronLine.get_flows(city, Calendar.DAYS_PER_YEAR)["for_smiths"])
	return minf(could, held / float(Calendar.MONTHS_PER_YEAR))

# How much of a winter's toolmaking the community's wood allows. Modelled on the pure TownFuel readers
# that the workshops' draw is built on (TownFuel.get_reserve_ahead: the hearths' need to winter's end
# against the wood the town's work brings the community, TownFuel.get_coming_wood): spare wood is the
# community's store plus the wood coming to winter's end, less the hearths' need to winter's end; over
# the wood the winter's tools would take. City.apply_input_output_production lets workshops draw only
# what lies beyond the hearths' reserve, so wood beyond the hearths' need is what they can use. Where
# nothing burns (TownFuel off) every unit is spare.
static func get_winter_share(city: City, making_open: float) -> float:
	if making_open <= 0.0:
		return 0.0
	var days_left: int = Calendar.DAYS_PER_YEAR - (city.get_day_of_year() - 1)
	var spare: float = float(TownLedger.get_community(city, "wood")) + TownFuel.get_coming_wood(city) - TownFuel.get_need_over(city, days_left)
	var wanted: float = making_open * EconomyBalance.TOOL_WINTER_MONTHS * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL)
	return clampf(spare / wanted, 0.0, 1.0)

# The card's test, a second way (tools_outlook): a town that keeps up over the year can still enter
# winter short. From autumn, the store against the winter's use at the share the wood lets toolmakers
# keep working: use x winter months x (1 - winter_share).
static func is_winter_short(city: City, outlook: Dictionary) -> bool:
	if city.get_season_index() < TownFuel.AHEAD_FROM_SEASON or float(outlook["use"]) <= 0.0:
		return false
	return float(outlook["tools"]) < float(outlook["use"]) * EconomyBalance.TOOL_WINTER_MONTHS * (1.0 - float(outlook["winter_share"]))

# Whether the Overview card and the status chip show: short over the months, or short for the winter.
static func shows_card(city: City, outlook: Dictionary) -> bool:
	return is_short(outlook) or is_winter_short(city, outlook)

# Families (not workplaces) that work toolmaking.
static func count_maker_families(city: City) -> int:
	var families: Dictionary = {}
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == TownInfluence.ACTIVITY_TOOLS:
			families[building.assigned_household_id] = true
	return families.size()

# The card's test: a negative balance and cover under `months`.
static func is_short(outlook: Dictionary, months: float = EconomyBalance.TOOL_OUTLOOK_WARN_MONTHS) -> bool:
	return float(outlook["balance"]) < 0.0 and float(outlook["cover_months"]) < months

# --- Switches (city metas, off by default; no saved fields) ---
const OUTLOOK_META: String = "tools_outlook"
const WORK_META: String = "tools_deficit_work"
# LEAD3: the calling card says what the new work would draw in tools. On by default (SprintDefaults;
# owner, 2026-12-14); "no_calling_tools_cost" turns it off.
const CALLING_COST_META: String = "calling_tools_cost"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, OUTLOOK_META)

static func is_work_on(city: City) -> bool:
	return WholeWorld.has_part(city, WORK_META)

static func is_calling_cost_on(city: City) -> bool:
	return city.has_meta(CALLING_COST_META) or SprintDefaults.is_on(city, CALLING_COST_META)

# --- A calling's tools (calling_tools_cost) ---

# Tools a month a new workplace of this type would draw once it stands and is worked, at the pace
# the readers above count: its upkeep (none for tier 0 work, which needs none) plus any tools its
# production takes as input. The reader's own figures, not a new formula (FamilyInitiative.count_use).
static func get_new_work_draw(city: City, building_type: String) -> float:
	var days_month: float = float(Calendar.DAYS_PER_MONTH)
	var draw: float = 0.0
	if not BuildingTiers.is_tier0(building_type) and not Building.is_unclaimed_type(building_type) and building_type != Building.BUILDING_STOREHOUSE and not building_type.begins_with("house"):
		draw += float(EconomyBalance.MAINTENANCE_TOOL_COST) * days_month / float(EconomyBalance.get_maintenance_interval(building_type))
	var inputs: Dictionary = (EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(building_type), {}) as Dictionary).get("inputs", {})
	if inputs.has(TownInfluence.ACTIVITY_TOOLS):
		draw += city.get_base_building_output_amount(building_type) * float(inputs[TownInfluence.ACTIVITY_TOOLS]) * days_month
	return draw

# What a calling's new work does to the tools, from the outlook as it stands: {"tools_draw_year",
# "tools_months_now", "tools_keeps_up_now", "tools_months", "tools_keeps_up"} (months capped like
# get_reading_fields; "tools_months" and "tools_keeps_up" are the town after, the names the by-law's
# "tools" reading tests). `lost_making` is what the family's leaving takes from the toolmakers a month.
static func get_calling_tools(city: City, building_type: String, lost_making: float = 0.0) -> Dictionary:
	var outlook: Dictionary = read(city)
	var draw: float = get_new_work_draw(city, building_type)
	var cap: float = EconomyBalance.TOOL_OUTLOOK_READING_CAP
	var balance: float = float(outlook["balance"])
	var after: float = balance - draw - lost_making
	var tools: float = float(outlook["tools"])
	var keeps_now: bool = not (balance < 0.0)
	var keeps_after: bool = not (after < 0.0)
	return {
		"tools_draw_year": draw * float(Calendar.MONTHS_PER_YEAR),
		"tools_months_now": cap if keeps_now else minf(tools / -balance, cap), "tools_keeps_up_now": keeps_now,
		"tools_months": cap if keeps_after else minf(tools / -after, cap), "tools_keeps_up": keeps_after,
	}

# --- The surfaces' reading, kept for the day ---
# The status bar and the sidebar ask every frame, so one reading serves a day. Not saved: it is
# rebuilt after a load, and `clear_cache` lets a test read a town it has just changed.
static var _cache: Dictionary = {}
static var _cache_key: String = ""

static func read_cached(city: City) -> Dictionary:
	var key: String = "%d:%d:%d:%d:%d:%d:%d" % [city.get_instance_id(), city.construction.day, int(city.resources.get(TownInfluence.ACTIVITY_TOOLS, 0)), int(city.resources.get("wood", 0)), city.buildings.size(), city.construction.projects.size(), city.households.size()]
	if key != _cache_key:
		_cache = read(city)
		_cache_key = key
	return _cache

static func clear_cache() -> void:
	_cache = {}
	_cache_key = ""

# What a workplace draws a month, on average (what one more family's work adds to upkeep).
static func get_per_workplace(outlook: Dictionary) -> float:
	return float(outlook["use"]) / float(outlook["workplaces"]) if int(outlook["workplaces"]) > 0 else 0.0

# The numbers the newcomer and settler cards and the by-laws read (uncached: a decision reads the town as it stands): {"tools_months" (capped, so it saves
# as a plain number), "tools_keeps_up", "tools_per_family"}.
static func get_reading_fields(city: City) -> Dictionary:
	var outlook: Dictionary = read(city)
	var keeps_up: bool = not (float(outlook["balance"]) < 0.0)
	return {"tools_months": EconomyBalance.TOOL_OUTLOOK_READING_CAP if keeps_up else minf(float(outlook["cover_months"]), EconomyBalance.TOOL_OUTLOOK_READING_CAP), "tools_keeps_up": keeps_up, "tools_per_family": get_per_workplace(outlook), "tools_use": float(outlook["use"])}

# The card's lines (the overview card and the status chip's tooltip).
static func get_lines(outlook: Dictionary) -> Array:
	var lines: Array = []
	var making: String = "no one makes tools" if int(outlook["makers"]) == 0 else "toolmakers make about %d" % roundi(float(outlook["making"]))
	var winter: float = float(outlook["winter_share"])
	if int(outlook["makers"]) > 0 and winter < 1.0:
		making += ", and %s in winter while the hearths need the wood" % ("none" if winter <= 0.0 else "fewer")
	if float(outlook["balance"]) < 0.0:
		lines.append("Workplaces use about %d tools a month; %s. The %d tools in store last about %d months at this size." % [roundi(float(outlook["use"])), making, int(outlook["tools"]), floori(float(outlook["cover_months"]))])
	else:
		# Over the year the toolmakers keep up; the store is short for the coming winter (is_winter_short).
		lines.append("Workplaces use about %d tools a month; %s. Over the year that keeps up, but the %d tools in store won't see the winter: it takes about %d." % [roundi(float(outlook["use"])), making, int(outlook["tools"]), ceili(float(outlook["use"]) * EconomyBalance.TOOL_WINTER_MONTHS * (1.0 - float(outlook["winter_share"])))])
	if float(outlook["per_maker"]) > 0.0:
		lines.append("One toolmaker keeps about %d workplaces in tools; the town has %d." % [maxi(1, roundi(float(outlook["per_maker"]))), int(outlook["workplaces"])])
	if str(outlook.get("iron_line", "")) != "":
		lines.append(str(outlook["iron_line"]))
	return lines

# The line a newcomer's or settler's card adds, "" when nothing is worth saying.
static func describe_for_arrival(fields: Dictionary) -> String:
	if not bool(fields["tools_keeps_up"]):
		return "Tools hold about %d months; each family's work adds about %.1f a month to upkeep." % [floori(float(fields["tools_months"])), float(fields["tools_per_family"])]
	if float(fields["tools_use"]) > 0.0:
		return "The toolmakers keep up with the workplaces' use of tools."
	return ""
