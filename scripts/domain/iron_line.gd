class_name IronLine
extends RefCounted

# The tools line, C3a "iron comes to town" (docs/TOOLS_LINE_BRIEF.md; meta "c3_iron", off by default).
# Iron is a good. A family on ore land with woods in reach takes up smelting by the work terms every
# trade has (FamilyInitiative): the smelting hearth, then the bloomery, stands on iron tiles
# (TownDeposits.IRON) and supplies itself, digging ORE_PER_IRON of the deposit and felling
# SELF_SMELT_WOOD_PER_IRON wood (its charcoal) for each bar, and makes none in winter (self_supply).
# A toolmaker that can draw iron works it first, TOOLS_PER_IRON tools a bar, in winter too, and wood
# with the rest of its day (work_iron). A town without ore can get iron only from a trader (TownTrade,
# under the meta), the brief's owner call 1 (a): the trader is the outlet, nothing rescues it.
#
# The switch: the meta for comparison runs, copied on the month step to the saved field
# City.iron_line_stage (0 off, 1 C3a; the WinterOptions pattern), which the Town rules trial toggle
# also sets. With both off nothing here runs and nothing is written, so a town plays as before.
# City.iron_line holds the tallies the cards read (made, worked, the month's and last month's), plain
# values that save on their own. Everything here is pure and unseeded.

const META: String = "c3_iron"
const IRON: String = "iron"
const STAGE_IRON: int = 1
# Goods the stores and the market lines show under the meta (TownLedger.get_shown_goods).
const SHOWN_GOODS: Array[String] = [IRON]

static func is_on(city: City) -> bool:
	return city != null and (city.iron_line_stage >= STAGE_IRON or city.has_meta(META))

static func get_stage(city: City) -> int:
	if city == null:
		return 0
	return maxi(city.iron_line_stage, STAGE_IRON if city.has_meta(META) else 0)

# The Town rules trial toggle (GameMenu, App). One way: a town that took up iron keeps it, as a town
# switched to families leading stays so; "Play this start again" gives the town without it.
static func turn_on(city: City) -> void:
	city.iron_line_stage = maxi(city.iron_line_stage, STAGE_IRON)

static func is_bloomery(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_BLOOMERY

static func is_toolmaker(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER

# Monthly (HouseholdMigration.advance_month): the meta becomes the saved stage, and the month's
# tallies become last month's.
static func advance_month(city: City) -> void:
	if city.has_meta(META) and city.iron_line_stage < STAGE_IRON:
		city.iron_line_stage = STAGE_IRON
	if not is_on(city):
		return
	city.iron_line["last_month"] = (city.iron_line.get("month", {}) as Dictionary).duplicate()
	city.iron_line["month"] = {}

# --- Production (City.apply_building_production) ---------------------------------------------------

# What a bloomery or smelting hearth makes today of `amount` (its rate, the deposit factor and its
# family's pace already in it): none in winter, at most what the ore left underfoot gives at
# ORE_PER_IRON a bar, and at most what the wood it fells gives at SELF_SMELT_WOOD_PER_IRON a bar. It
# digs the ore and fells the trees (marked woods first, else the nearest, as a woodcutter does).
# Wood felled short of a whole bar's charcoal is burnt for nothing. Without a town map the land
# sets no limit, as for a woodcutter.
static func self_supply(city: City, building: Building, amount: int) -> int:
	if amount <= 0:
		return 0
	if city.get_season_index() == TownLand.SEASON_WINTER:
		amount = int(floor(float(amount) * EconomyBalance.IRON_SELF_WINTER_FACTOR))
	if amount <= 0 or city.local_map.is_empty():
		return maxi(0, amount)
	amount = mini(amount, TownDeposits.get_left_under(city, building) / EconomyBalance.ORE_PER_IRON)
	if amount <= 0:
		return 0
	var felled: int = city.woodland.take_timber(building, amount * EconomyBalance.SELF_SMELT_WOOD_PER_IRON)
	amount = mini(amount, felled / EconomyBalance.SELF_SMELT_WOOD_PER_IRON)
	TownDeposits.extract(city, building, amount * EconomyBalance.ORE_PER_IRON)
	return amount

# A toolmaker's (or tool mender's) day: `work` is what it would make of wood tools today. While it can
# draw iron (its family's own, then the community's) it works up to TOOLMAKER_IRON_PER_DAY of it for
# each wood tool's work, TOOLS_PER_IRON tools a bar, delivered under the compact as any output is.
# Returns the work left for wood tools.
static func work_iron(city: City, building: Building, work: int) -> int:
	if work <= 0 or not is_on(city):
		return work
	var worker: Household = city.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null
	var capacity: int = int(floor(float(work) * get_iron_per_work()))
	var usable: int = TownLedger.get_community(city, IRON) + (TownLedger.get_share(worker, IRON) if worker != null else 0)
	var iron: int = mini(capacity, usable)
	if iron <= 0:
		return work
	city.remove_resource(IRON, iron, "used")
	var paid: Dictionary = {IRON: TownLedger.charge(worker, IRON, iron)}
	TownCompact.deliver_output(city, building, TownInfluence.ACTIVITY_TOOLS, iron * EconomyBalance.TOOLS_PER_IRON, paid)
	add_tally(city, "worked", iron)
	return maxi(0, work - int(ceil(float(iron) / get_iron_per_work())))

# Iron a toolmaker works for each wood tool's worth of its day.
static func get_iron_per_work() -> float:
	return EconomyBalance.TOOLMAKER_IRON_PER_DAY / EconomyBalance.TOOLMAKER_TOOLS_PER_DAY

static func note_made(city: City, building: Building, made: int) -> void:
	if made <= 0:
		return
	var by_type: Dictionary = city.iron_line.get("made", {})
	by_type[building.type] = int(by_type.get(building.type, 0)) + made
	city.iron_line["made"] = by_type
	add_to_month(city, "made", made)
	city.iron_line["last_made_day"] = city.construction.day

# Iron worked by toolmakers: the month's and the game's.
static func add_tally(city: City, key: String, amount: int) -> void:
	add_to_month(city, key, amount)
	city.iron_line[key] = int(city.iron_line.get(key, 0)) + amount

static func add_to_month(city: City, key: String, amount: int) -> void:
	var month: Dictionary = city.iron_line.get("month", {})
	month[key] = int(month.get(key, 0)) + amount
	city.iron_line["month"] = month

static func get_made_total(city: City) -> int:
	var total: int = 0
	for amount: int in (city.iron_line.get("made", {}) as Dictionary).values():
		total += amount
	return total

# --- What families and readers count -------------------------------------------------------------

# Iron the working toolmakers would draw over `days` (FamilyInitiative.count_use): they are its users,
# so a good with users is not "a pile no one uses", and a second bloomery meets the makers already
# there as any trade does.
static func get_toolmaker_use(city: City, days: int) -> float:
	var use: float = 0.0
	if not is_on(city):
		return use
	for building: Building in city.buildings:
		if is_toolmaker(building) and building.can_produce():
			use += city.get_base_building_output_amount(building.type) * get_iron_per_work() * float(days)
	return use

# Iron the town's smelters bring in over `days`, at the pace its readers count (FamilyInitiative.
# get_working_output), with winter's share of the year making none.
static func get_iron_coming(city: City, days: int) -> float:
	var open_share: float = 1.0 - 0.25 * (1.0 - EconomyBalance.IRON_SELF_WINTER_FACTOR)
	return FamilyInitiative.get_working_output(city, IRON) * float(days) * open_share

# Under the meta, a toolmaker family at the market day wants a month of its iron work beyond what it
# can already draw (TownMarket.get_wants' hook; the TOOLS2 rule for workshop inputs,
# WORKSHOP_INPUT_MARKET_DAYS). So the bloomer's own share of its iron reaches the smith instead of
# stranding. C1's family market replaces this with its own workshop wants when it merges.
static func add_market_wants(city: City, household: Household, wants: Dictionary) -> void:
	if not is_on(city):
		return
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not is_toolmaker(holding) or not holding.can_produce():
		return
	var own: int = TownLedger.get_share(household, IRON)
	var want: int = get_month_of_iron(city, holding) - TownLedger.get_community(city, IRON) - own
	# No more than the other families hold: a want beyond any supply only drives the price up
	# (code review, 2026-12-13).
	want = mini(want, TownLedger.get_shares_total(city, IRON) - own)
	if want > 0:
		wants[IRON] = want

# A month of a toolmaker holding's iron work (WORKSHOP_INPUT_MARKET_DAYS at its base pace).
static func get_month_of_iron(city: City, holding: Building) -> int:
	return int(ceil(city.get_base_building_output_amount(holding.type) * get_iron_per_work() * float(EconomyBalance.WORKSHOP_INPUT_MARKET_DAYS)))

# The iron a toolmaker family keeps back from market for its own work (TownMarket.get_keep): a month of
# it. Without this a smith offered its own iron while wanting more.
static func get_own_keep(city: City, household: Household, good: String) -> int:
	if good != IRON or not is_on(city):
		return 0
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not is_toolmaker(holding) or not holding.can_produce():
		return 0
	return get_month_of_iron(city, holding)

# The trader's pools (TownTrade.arrive): iron joins what traders want and offer under the meta.
static func get_trader_pool(city: City, pool: Array[String]) -> Array[String]:
	if not is_on(city) or pool.has(IRON):
		return pool
	var with_iron: Array[String] = pool.duplicate()
	with_iron.append(IRON)
	return with_iron

# --- Readers for the cards -----------------------------------------------------------------------

# The tools card's iron line (ToolOutlook.get_lines), "" off or with no iron in the town's story.
static func describe_for_outlook(city: City) -> String:
	if not is_on(city):
		return ""
	var last: Dictionary = city.iron_line.get("last_month", {})
	var worked: int = int(last.get("worked", 0))
	var held: int = int(city.resources.get(IRON, 0))
	var made_ever: int = get_made_total(city)
	if worked <= 0 and held <= 0 and made_ever <= 0:
		return ""
	var line: String = "Toolmakers worked %d iron last month (%d tools); %d iron in store." % [worked, worked * EconomyBalance.TOOLS_PER_IRON, held]
	if made_ever > 0:
		var made_last: int = int(last.get("made", 0))
		if made_last > 0:
			line += " The smelters made %d last month." % made_last
		else:
			line += " The smelters made none last month%s." % (", nor do they in winter" if city.get_season_index() == TownLand.SEASON_WINTER else "")
	return line

# The building info's lines (ProductionRequirementHelper).
static func get_building_lines(city: City, building: Building) -> Array[String]:
	var lines: Array[String] = []
	if not is_on(city):
		return lines
	if is_bloomery(building):
		lines.append("Digs its own ore (%d left underfoot) and burns its own charcoal from the trees it fells; no smelting in winter" % TownDeposits.get_left_under(city, building))
	elif is_toolmaker(building):
		var held: int = int(city.resources.get(IRON, 0))
		lines.append("Working iron: %d in store, %d tools a bar" % [held, EconomyBalance.TOOLS_PER_IRON] if held > 0 else "No iron in store: working wood")
	return lines
