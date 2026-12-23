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
# C3b, "the line splits" (meta "c3_iron_line", which needs "c3_iron"). Ore and charcoal are goods.
# Separate families dig (the ore pit, then the mine, on the ore: TownDeposits) and burn (the charcoal
# clamp, then the collier's hearth, in the woods: burn). A bloomery that can draw a bar's ore and
# charcoal smelts them at BLOOMERY_IRON_PER_DAY all year (buys_inputs); short of either it supplies
# itself as under C3a. The smith's bar takes TOOLMAKER_CHARCOAL_PER_IRON, except a bar the bloomery
# supplied itself, whose felling paid its forge's charcoal already (the town's "forge_credit", so
# C3a's balance holds and that charcoal isn't a good a bloomery could smelt). Each day a stage holds
# up the next is noted (note_wait), and
# a stage that did so on IRON_LINE_WAIT_DAYS of a month shows on the Overview card, names the stage a
# work petition asks a family to take up (TownPetitions.find_work), and goes into the council's report.
#
# The switch: the metas for comparison runs, copied on the month step to the saved field
# City.iron_line_stage (0 off, 1 C3a, 2 C3b; the WinterOptions pattern), which the Town rules trial
# toggles also set. With both off nothing here runs and nothing is written, so a town plays as before;
# with only C3a's on, C3a plays as it did. City.iron_line holds the tallies the cards read (made,
# worked, the line's waits, the month's and last month's), plain values that save on their own.
# Everything here is pure and unseeded.

const META: String = "c3_iron"
const META_LINE: String = "c3_iron_line"
const IRON: String = "iron"
const ORE: String = "ore"
const CHARCOAL: String = "charcoal"
const STAGE_IRON: int = 1
const STAGE_SPLIT: int = 2
# Goods the stores and the market lines show under the meta (TownLedger.get_shown_goods).
const SHOWN_GOODS: Array[String] = [IRON]
const SPLIT_GOODS: Array[String] = [ORE, CHARCOAL]
# The line's stages upstream first, as the card lists them and a tie in the line note is broken; the
# good each makes is its key, its proper workplace the work a petition asks for.
const STAGES: Array[String] = [ORE, CHARCOAL, IRON]
const STAGE_WORK: Dictionary = {ORE: "mine", CHARCOAL: "collier", IRON: "bloomery"}
const STAGE_NAMES: Dictionary = {ORE: "ore digging", CHARCOAL: "charcoal burning", IRON: "smelting"}
const STAGE_TITLES: Dictionary = {ORE: "Ore", CHARCOAL: "Charcoal", IRON: "Smelting"}
# Month tallies: a stage's wait days ("wait_<stage>", the day last noted in "wait_day_<stage>"), the
# days the toolmakers waited for the line ("smith_waits"), the days a bloomery smelted bought inputs or
# fell back to its own ("bought_days", "self_days").
const SMITH_WAITS: String = "smith_waits"
# Bars the bloomeries supplied themselves not yet worked: their forge charcoal is paid (C3b).
const FORGE_CREDIT: String = "forge_credit"

static func is_on(city: City) -> bool:
	return city != null and (city.iron_line_stage >= STAGE_IRON or city.has_meta(META) or ProductLines.is_on(city))

static func get_stage(city: City) -> int:
	if city == null:
		return 0
	# The product lines run on iron, split into its stages.
	if ProductLines.is_on(city):
		return STAGE_SPLIT
	var stage: int = maxi(city.iron_line_stage, STAGE_IRON if city.has_meta(META) else 0)
	# C3b's meta needs the line on (its own meta or the saved stage).
	if stage >= STAGE_IRON and city.has_meta(META_LINE):
		stage = maxi(stage, STAGE_SPLIT)
	return stage

static func is_split(city: City) -> bool:
	return get_stage(city) >= STAGE_SPLIT

# The Town rules trial toggles (GameMenu, App). One way: a town that took up iron keeps it, as a town
# switched to families leading stays so; "Play this start again" gives the town without it.
static func turn_on(city: City) -> void:
	city.iron_line_stage = maxi(city.iron_line_stage, STAGE_IRON)

static func turn_on_split(city: City) -> void:
	if city.iron_line_stage < STAGE_SPLIT:
		latch_split(city)

# The saved stage becomes C3b's. Iron already held was smelted under C3a, its forge's charcoal paid in
# its felling: it becomes forge credit, so the smiths go on working it as before.
static func latch_split(city: City) -> void:
	city.iron_line_stage = STAGE_SPLIT
	city.iron_line[FORGE_CREDIT] = maxi(int(city.iron_line.get(FORGE_CREDIT, 0)), int(city.resources.get(IRON, 0)))

static func is_bloomery(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_BLOOMERY

static func is_toolmaker(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER

static func is_mine(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_MINE

static func is_collier(building: Building) -> bool:
	return BuildingTiers.get_base_type(building.type) == Building.BUILDING_COLLIER

static func is_line_good(good: String) -> bool:
	return good == IRON or good == ORE or good == CHARCOAL

static func get_shown_goods(city: City) -> Array[String]:
	var goods: Array[String] = SHOWN_GOODS.duplicate()
	if is_split(city):
		goods.append_array(SPLIT_GOODS)
	return goods

# Monthly (HouseholdMigration.advance_month): the metas become the saved stage, and the month's
# tallies become last month's.
static func advance_month(city: City) -> void:
	var before: int = city.iron_line_stage
	if city.has_meta(META) and city.iron_line_stage < STAGE_IRON:
		city.iron_line_stage = STAGE_IRON
	if city.has_meta(META_LINE) and is_on(city) and city.iron_line_stage < STAGE_SPLIT:
		# A town whose metas split the line from the start was split all along (get_stage): only a town
		# that played under C3a's saved stage has iron to credit.
		if before >= STAGE_IRON:
			latch_split(city)
		else:
			city.iron_line_stage = STAGE_SPLIT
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

# C3b: whether a bloomery (or its smelting hearth) smelts bought ore and charcoal today: the line split,
# and it can draw a bar's BLOOMERY_BOUGHT_INPUTS (its family's own, then the community's), and under C1
# they neither outworth the bar nor cost more food than the family can pay (FamilyMarket). Pure: the
# production loop and the land's output factor read it the same day.
static func buys_inputs(city: City, building: Building) -> bool:
	if not is_bloomery(building) or not is_split(city):
		return false
	var worker: Household = city.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null
	for good: String in EconomyBalance.BLOOMERY_BOUGHT_INPUTS.keys():
		var usable: int = TownLedger.get_community(city, good) + (TownLedger.get_share(worker, good) if worker != null else 0)
		if usable < int(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[good]):
			return false
	if FamilyMarket.inputs_outworth(city, IRON, EconomyBalance.BLOOMERY_BOUGHT_INPUTS):
		return false
	if FamilyMarket.buys_inputs(city, worker) and FamilyMarket.get_affordable_output(city, worker, EconomyBalance.BLOOMERY_BOUGHT_INPUTS, 1) < 1:
		return false
	return true

# The base pace of a bloomery smelting bought inputs (a smelting hearth's is hand work's share).
static func get_bought_base(building: Building) -> float:
	var base: float = EconomyBalance.BLOOMERY_IRON_PER_DAY
	return base * EconomyBalance.TIER0_OUTPUT_FRACTION if building.is_tier0() else base

# A bloomery falling back to its own ore and charcoal (C3b): which of its bought inputs held it up.
static func note_short_inputs(city: City, building: Building) -> void:
	if not is_split(city):
		return
	var worker: Household = city.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null
	for good: String in [ORE, CHARCOAL]:
		var usable: int = TownLedger.get_community(city, good) + (TownLedger.get_share(worker, good) if worker != null else 0)
		if usable < int(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[good]):
			note_wait(city, good)
	note_day(city, "self_days")

# A collier's or charcoal clamp's day (C3b): `amount` charcoal at its pace (the felling factor already
# in it), none in winter, each felling CHARCOAL_WOOD_PER_UNIT wood as a woodcutter fells (marked woods
# first); wood felled short of a whole charcoal is burnt for nothing. Without a town map the land
# sets no limit.
static func burn(city: City, building: Building, amount: int) -> int:
	if amount <= 0 or not is_split(city):
		return 0
	if city.get_season_index() == TownLand.SEASON_WINTER:
		amount = int(floor(float(amount) * EconomyBalance.CHARCOAL_WINTER_FACTOR))
	if amount <= 0 or city.local_map.is_empty():
		return maxi(0, amount)
	var felled: int = city.woodland.take_timber(building, amount * EconomyBalance.CHARCOAL_WOOD_PER_UNIT)
	return mini(amount, felled / EconomyBalance.CHARCOAL_WOOD_PER_UNIT)

# A toolmaker's (or tool mender's) day: `work` is what it would make of wood tools today. While it can
# draw iron (its family's own, then the community's) it works up to TOOLMAKER_IRON_PER_DAY of it for
# each wood tool's work, TOOLS_PER_IRON tools a bar, delivered under the compact as any output is.
# Once the line splits (C3b) each bar also takes TOOLMAKER_CHARCOAL_PER_IRON charcoal for the forge,
# and a day it can't work iron in full is a wait on the line: for iron, else for charcoal.
# Returns the work left for wood tools.
static func work_iron(city: City, building: Building, work: int) -> int:
	if work <= 0 or not is_on(city):
		return work
	var worker: Household = city.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null
	var capacity: int = int(floor(float(work) * get_iron_per_work()))
	var usable: int = TownLedger.get_community(city, IRON) + (TownLedger.get_share(worker, IRON) if worker != null else 0)
	var split: bool = is_split(city)
	var iron: int = mini(capacity, usable)
	var credit: int = 0
	if split:
		# Bars whose forge charcoal their felling paid first (no more than the town holds), then a
		# charcoal a bar.
		credit = mini(int(city.iron_line.get(FORGE_CREDIT, 0)), int(city.resources.get(IRON, 0)))
		var charcoal: int = TownLedger.get_community(city, CHARCOAL) + (TownLedger.get_share(worker, CHARCOAL) if worker != null else 0)
		iron = mini(iron, credit + charcoal / EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON)
		if iron < capacity:
			note_wait(city, IRON if usable < capacity else CHARCOAL)
			note_day(city, SMITH_WAITS)
	if iron <= 0:
		return work
	city.remove_resource(IRON, iron, "used")
	var paid: Dictionary = {IRON: TownLedger.charge(worker, IRON, iron)}
	if split:
		var from_credit: int = mini(iron, credit)
		city.iron_line[FORGE_CREDIT] = int(city.iron_line.get(FORGE_CREDIT, 0)) - from_credit
		var fuel: int = (iron - from_credit) * EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON
		if fuel > 0:
			city.remove_resource(CHARCOAL, fuel, "used")
			paid[CHARCOAL] = TownLedger.charge(worker, CHARCOAL, fuel)
	TownCompact.deliver_output(city, building, TownInfluence.ACTIVITY_TOOLS, iron * EconomyBalance.TOOLS_PER_IRON, paid)
	add_tally(city, "worked", iron)
	return maxi(0, work - int(ceil(float(iron) / get_iron_per_work())))

# Iron a toolmaker works for each wood tool's worth of its day.
static func get_iron_per_work() -> float:
	return EconomyBalance.TOOLMAKER_IRON_PER_DAY / EconomyBalance.TOOLMAKER_TOOLS_PER_DAY

# A smelter's bars. Once the line splits, a bar the bloomery supplied itself is forge credit (its
# felling paid the forge's charcoal), so its iron is worked as C3a's was; a bar of bought ore and
# charcoal isn't.
static func note_made(city: City, building: Building, made: int, bought: bool = false) -> void:
	if made <= 0:
		return
	var by_type: Dictionary = city.iron_line.get("made", {})
	by_type[building.type] = int(by_type.get(building.type, 0)) + made
	city.iron_line["made"] = by_type
	add_to_month(city, "made", made)
	city.iron_line["last_made_day"] = city.construction.day
	if not is_split(city):
		return
	if bought:
		add_tally(city, "made_bought", made)
		note_day(city, "bought_days")
	else:
		city.iron_line[FORGE_CREDIT] = int(city.iron_line.get(FORGE_CREDIT, 0)) + made

# Ore dug and charcoal burnt (C3b), the month's and the game's. Anything else, or the line not split:
# nothing.
static func note_stage_made(city: City, good: String, made: int) -> void:
	if made <= 0 or (good != ORE and good != CHARCOAL) or not is_split(city):
		return
	add_tally(city, good + "_made", made)

# A day one stage of the line held up the next (C3b; the WinterOptions.note_wait pattern): counted once
# a day per stage, however many workplaces waited.
static func note_wait(city: City, stage: String) -> void:
	note_day(city, "wait_" + stage)

static func note_day(city: City, key: String) -> void:
	var month: Dictionary = city.iron_line.get("month", {})
	var day_key: String = key + "_day"
	if int(month.get(day_key, -1)) == city.construction.day:
		return
	month[day_key] = city.construction.day
	month[key] = int(month.get(key, 0)) + 1
	city.iron_line["month"] = month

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

# C3b: the ore and charcoal the line's working stages would draw over `days` (FamilyInitiative.
# count_use): each bloomery its bought inputs at the bought pace, each toolmaker its forge's charcoal.
# So "no one makes charcoal" has users behind it, and a pile of ore no bloomery wants is one.
static func get_line_use(city: City, good: String, days: int) -> float:
	var use: float = 0.0
	if (good != ORE and good != CHARCOAL) or not is_split(city):
		return use
	for building: Building in city.buildings:
		if not building.can_produce():
			continue
		if is_bloomery(building):
			use += get_bought_base(building) * float(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[good]) * float(days)
		elif good == CHARCOAL and is_toolmaker(building):
			use += city.get_base_building_output_amount(building.type) * get_iron_per_work() * float(EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON) * float(days)
	return use

# Whether ore or charcoal has no one to use it: no bloomery at work (nor, for charcoal, a forge). Then
# "no one makes ore" is no reason to dig (FamilyInitiative): a family mined four tiles out before any
# bloomery stood (C3b's smoke run; director's call, 2026-12-14). False for any other good or not split.
static func lacks_users(city: City, good: String) -> bool:
	return is_split(city) and (good == ORE or good == CHARCOAL) and get_line_use(city, good, 1) <= 0.0

# What a mine digs today of `amount`: the potter's rule (NO_USE_STOCK, City.apply_building_production).
# With no bloomery at work it stops at NO_USE_STOCK ore in store; with one, at a season of its use and
# NO_USE_STOCK beyond, counting only the ore the bloomeries can draw (the community's and their own
# families'), so ore stranded in the miner's share never stops the mine while a bloomery goes short.
static func limit_digging(city: City, amount: int) -> int:
	if amount <= 0 or not is_split(city):
		return amount
	var use: float = get_line_use(city, ORE, FamilyInitiative.SHORTAGE_HORIZON_DAYS)
	var held: int = int(city.resources.get(ORE, 0))
	if use > 0.0:
		held = TownLedger.get_community(city, ORE)
		for building: Building in city.buildings:
			if is_bloomery(building) and building.assigned_household_id >= 0:
				held += TownLedger.get_share(city.get_household_by_id(building.assigned_household_id), ORE)
	return clampi(int(ceil(use)) + FamilyInitiative.NO_USE_STOCK - held, 0, amount)

# Iron the town's smelters bring in over `days`, at the pace its readers count (FamilyInitiative.
# get_working_output), with winter's share of the year making none.
static func get_iron_coming(city: City, days: int) -> float:
	return float(get_flows(city, days)["iron"])

# What the line brings in over `days`, as the tools outlook reads it: {"iron", "for_smiths"} (the iron
# the toolmakers can work: under C3b, as far as the charcoal coming and in store lets them). Self-
# supplied bars come at the self pace outside winter; once the line splits, bought ones come at the
# bought pace as far as the ore and charcoal coming allow, whichever is more.
static func get_flows(city: City, days: int) -> Dictionary:
	var self_pace: float = FamilyInitiative.get_working_output(city, IRON)
	# C3a's reading, term for term (its pinned town reads it).
	var open_share: float = 1.0 - 0.25 * (1.0 - EconomyBalance.IRON_SELF_WINTER_FACTOR)
	var self_iron: float = self_pace * float(days) * open_share
	var held: float = float(int(city.resources.get(IRON, 0)))
	if not is_split(city):
		return {"iron": self_iron, "for_smiths": held + self_iron}
	var bought_pace: float = self_pace * EconomyBalance.BLOOMERY_IRON_PER_DAY / EconomyBalance.BLOOMERY_SELF_IRON_PER_DAY
	var ore_in: float = FamilyInitiative.get_working_output(city, ORE) * float(days) + float(int(city.resources.get(ORE, 0)))
	var charcoal_in: float = FamilyInitiative.get_working_output(city, CHARCOAL) * (1.0 - 0.25 * (1.0 - EconomyBalance.CHARCOAL_WINTER_FACTOR)) * float(days) + float(int(city.resources.get(CHARCOAL, 0)))
	var ore_per: float = float(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[ORE])
	var charcoal_per: float = float(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[CHARCOAL])
	var bought: float = minf(bought_pace * float(days), minf(ore_in / ore_per, charcoal_in / charcoal_per))
	if bought >= self_iron and bought > 0.0:
		var forge: float = charcoal_in - bought * charcoal_per
		return {"iron": bought, "for_smiths": minf(held + bought, float(int(city.iron_line.get(FORGE_CREDIT, 0))) + forge / float(EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON))}
	# Self-supplied bars paid their forge's charcoal; iron already held needs charcoal, but for its credit.
	var spare: float = float(int(city.iron_line.get(FORGE_CREDIT, 0))) + charcoal_in / float(EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON)
	return {"iron": self_iron, "for_smiths": self_iron + minf(held, spare)}

# Under the meta, a toolmaker family at the market day wants a month of its iron work beyond what it
# can already draw (TownMarket.get_wants' hook; the TOOLS2 rule for workshop inputs,
# WORKSHOP_INPUT_MARKET_DAYS). So the bloomer's own share of its iron reaches the smith instead of
# stranding. C1's family market replaces this with its own workshop wants when it merges. Once the line
# splits (C3b) the toolmaker wants its month's charcoal too, and a bloomery family a month of its
# bought ore and charcoal, so the miner's and collier's shares reach the smelter.
static func add_market_wants(city: City, household: Household, wants: Dictionary) -> void:
	if not is_on(city):
		return
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce():
		return
	for good: String in get_workshop_goods(city, holding):
		var own: int = TownLedger.get_share(household, good)
		var want: int = get_month_of(city, holding, good) - TownLedger.get_community(city, good) - own
		# No more than the other families hold: a want beyond any supply only drives the price up
		# (code review, 2026-12-13).
		want = mini(want, TownLedger.get_shares_total(city, good) - own)
		if want > 0:
			wants[good] = want

# The line's goods a holding works: a toolmaker iron (and charcoal once split), a bloomery its bought
# inputs once split.
static func get_workshop_goods(city: City, holding: Building) -> Array[String]:
	var goods: Array[String] = []
	if is_toolmaker(holding):
		goods.append(IRON)
		if is_split(city):
			goods.append(CHARCOAL)
	elif is_bloomery(holding) and is_split(city):
		goods.append(ORE)
		goods.append(CHARCOAL)
	return goods

# A month of a holding's work in one of the line's goods (WORKSHOP_INPUT_MARKET_DAYS at its base pace).
static func get_month_of(city: City, holding: Building, good: String) -> int:
	var days: float = float(EconomyBalance.WORKSHOP_INPUT_MARKET_DAYS)
	if is_bloomery(holding):
		return int(ceil(get_bought_base(holding) * float(EconomyBalance.BLOOMERY_BOUGHT_INPUTS.get(good, 0)) * days))
	var per_iron: float = 1.0 if good == IRON else float(EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON)
	return int(ceil(city.get_base_building_output_amount(holding.type) * get_iron_per_work() * per_iron * days))

static func get_month_of_iron(city: City, holding: Building) -> int:
	return get_month_of(city, holding, IRON)

# What a family keeps back from market for its own work (TownMarket.get_keep): a month of it. Without
# this a smith offered its own iron while wanting more.
static func get_own_keep(city: City, household: Household, good: String) -> int:
	if not is_line_good(good) or not is_on(city):
		return 0
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce() or not get_workshop_goods(city, holding).has(good):
		return 0
	return get_month_of(city, holding, good)

# The trader's pools (TownTrade.arrive): iron joins what traders want and offer under the meta.
static func get_trader_pool(city: City, pool: Array[String]) -> Array[String]:
	if not is_on(city) or pool.has(IRON):
		return pool
	var with_iron: Array[String] = pool.duplicate()
	with_iron.append(IRON)
	return with_iron

# --- The line note (C3b) -------------------------------------------------------------------------

# Days each stage held up the next, this month or last, whichever is more (a council opens on the
# month's first days): stage -> days.
static func get_waits(city: City) -> Dictionary:
	var month: Dictionary = city.iron_line.get("month", {})
	var last: Dictionary = city.iron_line.get("last_month", {})
	var waits: Dictionary = {}
	for stage: String in STAGES:
		waits[stage] = maxi(int(month.get("wait_" + stage, 0)), int(last.get("wait_" + stage, 0)))
	waits[SMITH_WAITS] = maxi(int(month.get(SMITH_WAITS, 0)), int(last.get(SMITH_WAITS, 0)))
	return waits

# The stages that held up the line on IRON_LINE_WAIT_DAYS or more, the one to blame first: a bloomery's
# missing input before the smelting itself (a smith waiting for iron while the bloomery waits for ore
# is short of ore), more days first, upstream first on a tie. Smelting is listed last whenever the
# toolmakers waited for iron, so a petition finds it if no family can take up the input. [] off.
static func get_short_stages(city: City) -> Array[String]:
	var short: Array[String] = []
	if not is_split(city):
		return short
	var waits: Dictionary = get_waits(city)
	for stage: String in [ORE, CHARCOAL]:
		if int(waits[stage]) >= EconomyBalance.IRON_LINE_WAIT_DAYS:
			short.append(stage)
	if short.size() == 2 and int(waits[CHARCOAL]) > int(waits[ORE]):
		short.reverse()
	if int(waits[IRON]) >= EconomyBalance.IRON_LINE_WAIT_DAYS:
		short.append(IRON)
	return short

# Whether the town's toolmakers waited on the line this month or last (the work petition's condition).
static func smiths_waited(city: City) -> bool:
	return is_split(city) and int(get_waits(city)[SMITH_WAITS]) > 0

# The families working a stage (by its workplaces), in building order.
static func get_stage_workers(city: City, stage: String) -> Array[Building]:
	var workers: Array[Building] = []
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and FamilyInitiative.get_activity(building.type) == stage:
			workers.append(building)
	return workers

# The Overview card's lines (C3b), one a stage, then the toolmakers' waits.
static func get_card_lines(city: City) -> Array:
	var lines: Array = []
	var waits: Dictionary = get_waits(city)
	var bloomeries: Array[Building] = get_stage_workers(city, IRON)
	for stage: String in STAGES:
		var workers: Array[Building] = get_stage_workers(city, stage)
		var who: String = "no one"
		if not workers.is_empty():
			var names: Array[String] = []
			for building: Building in workers:
				names.append("%s's %s" % [city.get_household_label(building.assigned_household_id), BuildingTiers.get_display_name(building.type).to_lower()])
			who = ", ".join(names)
		var line: String = "%s: %s" % [STAGE_TITLES[stage], who]
		match stage:
			ORE:
				if not workers.is_empty():
					line += ", about %s left" % describe_ore_left(city, workers)
				elif not bloomeries.is_empty():
					line += "; the bloomery digs its own"
			CHARCOAL:
				if workers.is_empty() and not bloomeries.is_empty():
					line += "; the bloomery burns its own, a sixth of its pace"
			IRON:
				var last: Dictionary = city.iron_line.get("last_month", {})
				if not workers.is_empty():
					line += "; it smelted bought ore and charcoal on %d days last month, its own on %d" % [int(last.get("bought_days", 0)), int(last.get("self_days", 0))]
		if int(waits[stage]) > 0 and stage != IRON:
			line += " (short on %d days)" % int(waits[stage])
		lines.append(line + ".")
	if int(waits[SMITH_WAITS]) > 0:
		lines.append("The toolmakers waited on the line on %d days: they work wood without iron and charcoal." % int(waits[SMITH_WAITS]))
	return lines

# A mine's years left at its pace, or "a season" under a year.
static func describe_ore_left(city: City, mines: Array[Building]) -> String:
	var left: float = 0.0
	var pace: float = 0.0
	for mine: Building in mines:
		left += float(TownDeposits.get_left_under(city, mine))
		pace += FamilyInitiative.get_building_output(city, mine)
	if pace <= 0.0:
		return "%d baskets" % int(left)
	var years: float = left / pace / float(Calendar.DAYS_PER_YEAR)
	return "%d year%s" % [roundi(years), "" if roundi(years) == 1 else "s"] if years >= 1.0 else "a season"

# The council's report (TownPetitions.get_council_lines): last month's iron made and used, and the
# stage that held the line up. [] off or with nothing to tell.
static func get_council_lines(city: City) -> Array:
	var lines: Array = []
	if not is_split(city):
		return lines
	var last: Dictionary = city.iron_line.get("last_month", {})
	var made: int = int(last.get("made", 0))
	var worked: int = int(last.get("worked", 0))
	var short: Array[String] = get_short_stages(city)
	if made <= 0 and worked <= 0 and short.is_empty():
		return lines
	var line: String = "The iron line last month: %d iron made (%d of bought ore and charcoal), %d worked into %d tools." % [made, int(last.get("made_bought", 0)), worked, worked * EconomyBalance.TOOLS_PER_IRON]
	if not short.is_empty():
		line += " It was held up by %s." % STAGE_NAMES[short[0]]
	lines.append(line)
	return lines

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
		if is_split(city) and buys_inputs(city, building):
			lines.append("Smelting bought ore and charcoal, %d of each a bar, all year" % int(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[ORE]))
		else:
			lines.append("Digs its own ore (%d left underfoot) and burns its own charcoal from the trees it fells; no smelting in winter" % TownDeposits.get_left_under(city, building))
			if is_split(city):
				lines.append("With %d ore and %d charcoal to draw for a bar it smelts six times as fast" % [int(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[ORE]), int(EconomyBalance.BLOOMERY_BOUGHT_INPUTS[CHARCOAL])])
	elif is_toolmaker(building):
		var held: int = int(city.resources.get(IRON, 0))
		lines.append("Working iron: %d in store, %d tools a bar" % [held, EconomyBalance.TOOLS_PER_IRON] if held > 0 else "No iron in store: working wood")
		if is_split(city) and held > 0:
			lines.append("Each bar takes %d charcoal for the forge; %d in store" % [EconomyBalance.TOOLMAKER_CHARCOAL_PER_IRON, int(city.resources.get(CHARCOAL, 0))])
	elif is_mine(building):
		lines.append("Digs ore: %d left underfoot" % TownDeposits.get_left_under(city, building))
		if is_split(city) and limit_digging(city, 1) <= 0:
			lines.append("Resting: no bloomery is at work to use more ore" if lacks_users(city, ORE) else "Resting: the bloomery has a season's ore to draw")
	elif is_collier(building):
		lines.append("Burns charcoal from the trees it fells, %d wood each; none in winter" % EconomyBalance.CHARCOAL_WOOD_PER_UNIT)
	return lines
