class_name WinterOptions
extends RefCounted

# Winter options (WIN1; docs/sprint/briefs/WIN1_winter_options.md): what the community keeps back for
# winter and what it does with the wood it holds, as choices for the player rather than fixed defaults.
# - Keeping for winter: W1 "tool_reserve" (TOOLR: carvers and sculptors leave upkeep tools in store),
#   W2 "community_buys_wood" (WOOD1: market day buys families' spare wood with the community's spare food),
#   W4 "fuel_reserve_ahead" (FUEL1: from autumn workshops leave next winter's hearth wood in store).
# - The community's wood: SELL (market day: sells the wood beyond what it keeps, for food), BARTER (trades
#   it for one chosen good that families offer), donating (an action: a month of a hearth's wood to one
#   family, judged by the others), and offering freely, which is the release (TownRelease), unchanged.
#
# Each option is a plain saved field on City (winter_tool_reserve, winter_buys_wood, winter_bank_wood,
# winter_sells_wood, wood_barter_for); the city meta of the option's id still turns it on for comparison
# runs (is_on reads either), and the month step copies a meta to its field. Switched off, none of this
# changes play: the month step only reads state and writes the saved tallies (count-only).
#
# An option is locked until a problem opens it ("unlocks", advance_month): a month of EconomyBalance.
# WINTER_COLD_MONTH_DAYS short hearth days, or the signal each row names. An unlock is earned and stays
# (City.winter_unlocked). Locked options cannot be set (set_option). Paused: on, but what it needs
# (a compact, for the market's) is gone.

const W1: String = "tool_reserve"
const W2: String = "community_buys_wood"
const W4: String = "fuel_reserve_ahead"
const SELL: String = "community_sells_wood"
const BARTER: String = "wood_barter_for"
const IDS: Array[String] = [W1, W2, W4, SELL, BARTER]
const FIELDS: Dictionary = {W1: "winter_tool_reserve", W2: "winter_buys_wood", W4: "winter_bank_wood", SELL: "winter_sells_wood", BARTER: "wood_barter_for"}
const NAMES: Dictionary = {W1: "Keep the mending tools", W2: "Buy families' spare firewood", W4: "Bank wood for winter", SELL: "Sell spare firewood", BARTER: "Trade spare firewood"}
# Goods the community may trade its wood for (the market's goods that a workplace or site waits for).
const BARTER_GOODS: Array[String] = ["tools", "stone_blocks", "cut_stone", "wool"]

const LOCKED: String = "locked"
const OFF: String = "off"
const ON: String = "on"
const PAUSED: String = "paused"

# Why a cold home was cold, the first that holds (advance_month).
const NO_WOODS: String = "no_woods"
const OTHER_WORK: String = "other_work"
const STORE_SHORT: String = "store_short"
# WOOD4 (meta "wood_reckoning"): "no woods within reach" no longer stands for a family with no home or no
# work to give side time from; each has its own reason.
const NO_HOME: String = "no_home"
const NO_SIDE_TIME: String = "no_side_time"

# --- Reading and setting -------------------------------------------------------------------------

static func get_barter_good(city: City) -> String:
	var good: String = city.wood_barter_for
	if good == "" and city.has_meta(BARTER):
		good = str(city.get_meta(BARTER))
	return good

# Whether the option is chosen: its field, or its comparison meta.
static func is_on(city: City, id: String) -> bool:
	match id:
		W1:
			return city.winter_tool_reserve or city.has_meta(W1)
		W2:
			return city.winter_buys_wood or city.has_meta(W2)
		W4:
			return city.winter_bank_wood or city.has_meta(W4)
		SELL:
			return city.winter_sells_wood or city.has_meta(SELL)
		BARTER:
			return get_barter_good(city) != ""
	return false

# What an option needs to do anything (the market is a compact's).
static func needs_met(city: City, id: String) -> bool:
	if id == W2 or id == SELL or id == BARTER:
		return TownCompact.is_set(city)
	return true

static func is_unlocked(city: City, id: String) -> bool:
	return city.winter_unlocked.has(id)

static func get_state(city: City, id: String) -> String:
	if is_on(city, id):
		return ON if needs_met(city, id) else PAUSED
	return OFF if is_unlocked(city, id) else LOCKED

# The player's switch (WIN1c's "set_winter_option"). A locked option is refused. For BARTER the value is
# the good ("" for off), for the others a bool. Returns whether it changed.
static func set_option(city: City, id: String, value: Variant) -> bool:
	if not IDS.has(id) or not is_unlocked(city, id):
		return false
	if id == BARTER:
		var good: String = str(value)
		if (good != "" and not BARTER_GOODS.has(good)) or city.wood_barter_for == good:
			return false
		city.wood_barter_for = good
		return true
	var on: bool = bool(value)
	if bool(city.get(FIELDS[id])) == on:
		return false
	var before: bool = is_on(city, id)
	city.set(FIELDS[id], on)
	# What changed is the effective state: a meta that keeps it on leaves a switch-off with no effect.
	return is_on(city, id) != before

# --- The tallies --------------------------------------------------------------------------------

# This season's tally, made on first use. Counted from the readers (note), rolled at the month step.
static func get_tally(city: City) -> Dictionary:
	var season: int = city.get_season_index()
	if city.winter_tally.is_empty():
		city.winter_tally = {"season": season, "this": {}, "last": {}, "homes": {}}
	elif int(city.winter_tally["season"]) != season:
		# A new season's first count rolls the tally, whichever reader makes it.
		city.winter_tally["last"] = city.winter_tally["this"]
		city.winter_tally["this"] = {}
		city.winter_tally["season"] = season
	return city.winter_tally

static func note(city: City, key: String, amount: int = 1) -> void:
	var this: Dictionary = get_tally(city)["this"]
	this[key] = int(this.get(key, 0)) + amount

# This season's count, plus last season's (`last`).
static func get_count(city: City, key: String, last: bool = false) -> int:
	return int((peek_tally(city)["last" if last else "this"] as Dictionary).get(key, 0))

# The tally as get_tally would show it, without making or rolling it: the readers (cards, sidebar rebuilds)
# use this so that looking changes no saved state; only note and the month step write.
static func peek_tally(city: City) -> Dictionary:
	if city.winter_tally.is_empty():
		return {"season": city.get_season_index(), "this": {}, "last": {}, "homes": {}}
	if int(city.winter_tally["season"]) != city.get_season_index():
		return {"season": city.get_season_index(), "this": {}, "last": city.winter_tally["this"], "homes": city.winter_tally["homes"]}
	return city.winter_tally

# A workplace that waited (City.apply_input_output_production made nothing): carvers and sculptors for
# upkeep tools under W1, a toolmaker for wood under W4. Count-only.
static func note_wait(city: City, output_key: String, input_costs: Dictionary, building: Building) -> void:
	if output_key == "tools" and input_costs.has("wood") and is_on(city, W4):
		note(city, "toolmaker_waited")
	elif input_costs.has("tools") and building != null and is_on(city, W1):
		var base: String = BuildingTiers.get_base_type(building.type)
		if base == Building.BUILDING_CARVER or base == Building.BUILDING_SCULPTOR:
			note(city, "carving_waited")

# --- The month -----------------------------------------------------------------------------------

# Monthly (HouseholdMigration.advance_month, after the month's hunger and cold are weighed and before
# the month's counters clear): metas copied to their fields, the season's tally rolled, the month's
# warmth and cold homes read, and the signals that unlock options. Changes nothing but the saved fields
# above and the count-only warmth counters.
static func advance_month(city: City) -> void:
	var today: int = city.construction.day
	for id: String in [W1, W2, W4, SELL]:
		if city.has_meta(id) and not bool(city.get(FIELDS[id])):
			city.set(FIELDS[id], true)
			if not is_unlocked(city, id):
				unlock(city, id, "meta", {})
	if city.wood_barter_for == "" and city.has_meta(BARTER):
		city.wood_barter_for = str(city.get_meta(BARTER))
		if not is_unlocked(city, BARTER):
			unlock(city, BARTER, "meta", {})
	var season: int = city.get_season_index()
	get_tally(city)
	# A save from before the options has no mark: its first month counts none of its history as cold.
	if city.winter_short_mark < 0:
		city.winter_short_mark = city.fuel_short_days
	var short_days: int = maxi(0, city.fuel_short_days - city.winter_short_mark)
	city.winter_short_mark = city.fuel_short_days
	read_warmth(city)
	var cold_month: bool = short_days >= EconomyBalance.WINTER_COLD_MONTH_DAYS
	if cold_month and not is_unlocked(city, W2) and TownCompact.is_set(city):
		var own: int = TownLedger.get_shares_total(city, "wood")
		var community: int = TownLedger.get_community(city, "wood")
		if own > community:
			unlock(city, W2, "cold_while_families_hold", {"days": short_days, "own": own, "community": community})
	if cold_month and season == 3 and not is_unlocked(city, W4) and has_working(city, [Building.BUILDING_TOOLMAKER]):
		unlock(city, W4, "cold_while_toolmaker", {"days": short_days})
	if (season == 2 or season == 3) and not is_unlocked(city, W1) and has_working(city, [Building.BUILDING_CARVER, Building.BUILDING_SCULPTOR]):
		var by_hand: Building = get_food_by_hand(city)
		if by_hand != null:
			unlock(city, W1, "food_by_hand_while_carving", {"type": by_hand.type, "household": by_hand.assigned_household_id, "tools": TownLedger.get_community(city, "tools"), "keep": city.get_upkeep_tool_reserve()})
	read_market_signals(city, season)

static func unlock(city: City, id: String, reason: String, data: Dictionary) -> void:
	var entry: Dictionary = data.duplicate()
	entry["day"] = city.construction.day
	entry["signal"] = reason
	city.winter_unlocked[id] = entry

static func has_working(city: City, base_types: Array) -> bool:
	for building: Building in city.buildings:
		if base_types.has(BuildingTiers.get_base_type(building.type)) and building.can_produce():
			return true
	return false

# A farm, fisher or hunter that works by hand for want of tools (null if none).
static func get_food_by_hand(city: City) -> Building:
	for building: Building in city.buildings:
		var base: String = BuildingTiers.get_base_type(building.type)
		if (base == Building.BUILDING_FARM or base == Building.BUILDING_FISHER or base == Building.BUILDING_HUNTER) and building.assigned_workers > 0 and building.is_working_by_hand():
			return building
	return null

# The market's signals (WIN1b), read on market day under a compact.
# SELL: the community holds more wood beyond its keep than a season of the hearths it warms, while
# families want wood. BARTER: a workplace or site waits for a good that families offer, while the
# community has spare wood.
static func read_market_signals(city: City, _season: int) -> void:
	if not TownCompact.is_set(city) or (is_unlocked(city, SELL) and is_unlocked(city, BARTER)):
		return
	var spare: int = TownMarket.get_spare_wood(city)
	if spare <= 0:
		return
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	if not is_unlocked(city, SELL) and float(spare) > TownFuel.get_daily_need(city) * float(EconomyBalance.WINTER_SPARE_SEASON_DAYS):
		var wanted: int = 0
		for units: int in TownMarket.get_wood_wants(city, ordered).values():
			wanted += units
		if wanted > 0:
			unlock(city, SELL, "spare_while_families_want", {"spare": spare, "want": wanted, "price": int(round(TownMarket.get_price(city, "wood") * 100.0))})
	if not is_unlocked(city, BARTER):
		for good: String in BARTER_GOODS:
			var need: int = TownMarket.get_barter_need(city, good)
			if need <= 0:
				continue
			var held: int = 0
			for units: int in TownMarket.get_barter_offers(city, good, ordered).values():
				held += units
			if held > 0:
				unlock(city, BARTER, "waits_for_good_families_offer", {"good": good, "held": held, "need": need, "spare": spare})
				break

# --- Where a home's warmth came from ---------------------------------------------------------------

# The month's warmth, in wood, by source, and one reason per cold home (the first that holds): no woods
# within reach of home, other side work chosen, or the community's wood ran short. Kept in the tally
# ("homes": family id -> [own, store, reason]) for the cards, then the families' counters clear.
static func read_warmth(city: City) -> void:
	var homes: Dictionary = {}
	for household: Household in city.households:
		var reason: String = ""
		if household.cold_days_this_month > 0:
			reason = get_cold_reason(city, household)
			note(city, "cold_" + reason)
		homes[str(household.id)] = [snappedf(household.warmth_own_month, 0.1), snappedf(household.warmth_store_month, 0.1), reason]
		household.warmth_own_month = 0.0
		household.warmth_store_month = 0.0
	get_tally(city)["homes"] = homes

static func get_cold_reason(city: City, household: Household) -> String:
	if FamilyWood.is_on(city):
		if city.logistics.has_map() and household.residence_building_id < 0:
			return NO_HOME
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if (holding == null or household.labor_capacity <= 0 or city.has_meta("economy_no_secondary")) and not is_woodcutting_home(city, household):
			return NO_SIDE_TIME
	if HouseholdEconomy.get_woods_land(city, household) <= 0.0:
		return NO_WOODS
	if household.secondary_activity != TownInfluence.ACTIVITY_WOOD and not is_woodcutting_home(city, household):
		return OTHER_WORK
	return STORE_SHORT

static func is_woodcutting_home(city: City, household: Household) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return holding != null and BuildingTiers.get_base_type(holding.type) == Building.BUILDING_WOODCUTTER

# --- Words (the cards' and notices' text; WIN1c shows them) --------------------------------------

# The problem an unlock names, once, ending as the brief says.
static func get_notice(city: City, id: String) -> String:
	if not is_unlocked(city, id):
		return ""
	var data: Dictionary = city.winter_unlocked[id]
	var text: String = ""
	match id:
		W2:
			text = "Hearths went cold on %d days last month while families held %d wood of their own and the community %d. The community could buy families' spare wood with its food." % [int(data.get("days", 0)), int(data.get("own", 0)), int(data.get("community", 0))]
		W4:
			text = "Hearths went cold on %d days this winter while the toolmaker worked. From autumn the workshops could leave next winter's hearth wood in store." % int(data.get("days", 0))
		W1:
			text = "%s works by hand for want of tools while carvers still draw on the store. Carvers could leave a season of upkeep tools in store." % city.get_household_label(int(data.get("household", -1)))
		_:
			text = get_market_notice(city, id)
	return text + " Community, Winter stores" if text != "" else ""

static func get_market_notice(city: City, id: String) -> String:
	var data: Dictionary = city.winter_unlocked[id]
	if id == SELL:
		return "The community holds %d wood beyond the hearths' needs while families want %d at market. It could sell its spare wood for food." % [int(data.get("spare", 0)), int(data.get("want", 0))]
	if id == BARTER:
		return "The community waits for %s that families hold (%d) while it holds %d spare wood. It could trade wood for it." % [get_good_name(str(data.get("good", ""))), int(data.get("held", 0)), int(data.get("spare", 0))]
	return ""

static func get_good_name(good: String) -> String:
	return good.replace("_", " ")

# What an option would do now, and what it has cost (the row's "would" and cost lines).
static func get_cost_line(city: City, id: String) -> String:
	match id:
		W1:
			return "Kept for upkeep: %d tools; by hand %d. Carving waited %d days." % [city.get_upkeep_tool_reserve(), count_by_hand(city), get_count(city, "carving_waited")]
		W2:
			return "Bought %d wood for %d food this season." % [get_count(city, "wood_bought"), get_count(city, "food_for_bought")]
		W4:
			return "Banked: %d wood. Toolmaker waited for wood %d days; by hand %d." % [TownFuel.get_reserve(city, "wood"), get_count(city, "toolmaker_waited"), count_by_hand(city)]
	return get_market_cost_line(city, id)

static func get_market_cost_line(city: City, id: String) -> String:
	var kept: int = TownMarket.get_wood_keep(city)
	if id == SELL:
		var price: int = get_count(city, "sell_price")
		return "Sold %d wood for %d food at %.2f this season. Kept: %d." % [get_count(city, "wood_sold"), get_count(city, "food_for_sold"), float(price) / 100.0, kept]
	if id == BARTER:
		return "Traded %d wood for %d %s this season. Kept: %d." % [get_count(city, "wood_bartered"), get_count(city, "good_bartered"), get_good_name(get_barter_good(city)), kept]
	return ""

# --- Donating (WIN1b) -----------------------------------------------------------------------------

# Gives a family a month of its hearth's wood from the community's store (the player's action; "Give
# firewood"). It moves the wood from the community's share to the family's own, counts as a grant, and
# where social life is on every other household judges it (TownSocial.judge_distribution): families moved
# by need welcome a gift to a family in need; egalitarian and ambitious ones, and those who gave more help,
# resent a gift to one already favoured. Returns {"ok", "amount", "reason", "approved", "resented"}.
static func donate(city: City, household: Household) -> Dictionary:
	var result: Dictionary = {"ok": false, "amount": 0, "reason": "", "approved": 0, "resented": 0}
	if household == null or not city.households.has(household) or not TownCompact.is_set(city):
		result["reason"] = "no_compact"
		return result
	var amount: int = get_gift_amount(city, household)
	if amount <= 0:
		result["reason"] = "no_need"
		return result
	amount = mini(amount, TownLedger.get_community(city, "wood"))
	if amount <= 0:
		result["reason"] = "store_empty"
		return result
	TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") + amount)
	city.social.count_grant(household)
	note(city, "gifts")
	note(city, "gift_wood", amount)
	if city.social.enabled:
		var verdict: Dictionary = city.social.judge_distribution(household, "The community gave %s %d firewood" % [city.get_household_label(household.id), amount])
		result["approved"] = int(verdict["approved"])
		result["resented"] = int(verdict["resented"])
		note(city, "gifts_approved", int(result["approved"]))
		note(city, "gifts_resented", int(result["resented"]))
	result["ok"] = true
	result["amount"] = amount
	return result

static func count_by_hand(city: City) -> int:
	var count: int = 0
	for building: Building in city.buildings:
		if building.assigned_workers > 0 and building.is_working_by_hand():
			count += 1
	return count

# "Last month homes burned %d wood of their own and %d from the store. Cold homes: ..."
static func get_warmth_line(city: City) -> String:
	var own: float = 0.0
	var store: float = 0.0
	var reasons: Dictionary = {}
	for key: String in (peek_tally(city)["homes"] as Dictionary).keys():
		var home: Array = peek_tally(city)["homes"][key]
		own += float(home[0])
		store += float(home[1])
		if str(home[2]) != "":
			reasons[home[2]] = int(reasons.get(home[2], 0)) + 1
	var line: String = "Last month homes burned %d wood of their own and %d from the store. Cold homes: %d no woods within reach of home, %d chose other side work, %d the community's wood ran short." % [int(round(own)), int(round(store)), int(reasons.get(NO_WOODS, 0)), int(reasons.get(OTHER_WORK, 0)), int(reasons.get(STORE_SHORT, 0))]
	if int(reasons.get(NO_HOME, 0)) + int(reasons.get(NO_SIDE_TIME, 0)) > 0:
		line = line.trim_suffix(".") + ", %d have no home and %d no work to give side time from." % [int(reasons.get(NO_HOME, 0)), int(reasons.get(NO_SIDE_TIME, 0))]
	return line

# --- Readings for the cards (WIN1c; the sidebar's words, read-only) ---------------------------------

# How long an unlock's notice stays on the Overview (days): it names the problem once, near when it opened.
const NOTICE_DAYS: int = 60

# What opens each option, for a locked row (the brief's signals in the player's words).
const OPENS: Dictionary = {
	W1: "Opens in autumn or winter when a food workplace works by hand for want of tools while carvers or sculptors still draw on the store.",
	W2: "Opens after a month of 10 or more cold hearth days under a compact, while families hold more wood than the community.",
	W4: "Opens after a cold winter month while a toolmaker is at work.",
	SELL: "Opens on a market day when the community holds a season of wood beyond what it keeps while families want wood.",
	BARTER: "Opens when a workplace or site waits for a good that families offer at market while the community has spare wood.",
}

# This season's count and last season's together (the tally rolls with the season).
static func get_recent(city: City, key: String) -> int:
	return get_count(city, key) + get_count(city, key, true)

# A month of a family's hearth's wood, what a gift gives (donate).
static func get_gift_amount(city: City, household: Household) -> int:
	return int(ceil(TownFuel.get_household_need(city, household, city.get_season_index()) * float(EconomyBalance.WINTER_GIFT_DAYS)))

static func count_cold_now(city: City) -> int:
	return city.households.filter(func(h: Household) -> bool: return h.cold_today).size()

# What the option does, in the player's words, with the numbers it works from now.
static func get_does_line(city: City, id: String) -> String:
	match id:
		W1:
			return "Carvers and sculptors use only the community's tools beyond a season of upkeep: %d tools now." % city.get_upkeep_tool_reserve()
		W2:
			return "On market day the community buys the wood families can spare, paying from its food beyond the table's reserve."
		W4:
			return "From autumn, workshops leave next winter's hearth wood in store: %d now." % TownFuel.get_reserve(city, "wood")
		SELL:
			return "On market day the community sells the wood beyond what it keeps (the hearths' reserve, a month of the hearths it warms, and any wood banked for winter) to families for food."
		BARTER:
			var good: String = get_barter_good(city)
			return "On market day the community trades its spare wood for %s with families who want wood and offer it, at the market's prices; no food moves." % (get_good_name(good) if good != "" else "the good you choose")
	return ""

# What it costs now: what it would take if off, what it is holding back if on.
static func get_now_line(city: City, id: String) -> String:
	var on: bool = is_on(city, id)
	match id:
		W1:
			var held: int = TownLedger.get_community(city, "tools")
			var keep: int = city.get_upkeep_tool_reserve()
			if on:
				return "The store holds %d tools; carving waits until it holds more than %d. Workplaces by hand now: %d." % [held, keep, count_by_hand(city)]
			return "Would keep %d tools; the store holds %d. Workplaces by hand now: %d." % [keep, held, count_by_hand(city)]
		W2:
			var spare_food: int = maxi(0, TownLedger.get_community(city, "food") - TownCommons.get_reserve(city))
			return "%s up to %d of the community's spare food; woodcutters paid in food may cut less. Wanted now: %d wood." % ["Spends" if on else "Would spend", spare_food, TownMarket.get_community_wood_want(city)]
		W4:
			var banked: int = TownFuel.get_reserve(city, "wood") if on else TownFuel.get_reserve_ahead(city)
			return "%s about %d wood from the workshops; toolmaking waits on it. Workplaces by hand now: %d." % ["Keeps" if on else "Would keep", banked, count_by_hand(city)]
		SELL:
			var price: float = TownMarket.get_price(city, "wood")
			var ordered: Array[Household] = city.households.duplicate()
			ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
			var wanted: int = 0
			for units: int in TownMarket.get_wood_wants(city, ordered).values():
				wanted += units
			# What would change hands is the lesser of the spare wood and what families want: say so,
			# rather than the spare alone, which overstates a sale nobody would buy.
			var spare: int = TownMarket.get_spare_wood(city)
			var keeps: String = "the community keeps %d of the %d it holds" % [TownMarket.get_wood_keep(city), TownLedger.get_community(city, "wood")]
			if wanted <= 0:
				return "No family wants wood at market now; %s, %d of it spare." % [keeps, spare]
			return "%s about %d wood to families who want %d, at %s food each (last price); %s." % ["Sells" if on else "Would sell", mini(spare, wanted), wanted, format_number(price), keeps]
		BARTER:
			var spare: int = TownMarket.get_spare_wood(city)
			var good: String = get_barter_good(city)
			if good == "":
				var data: Dictionary = city.winter_unlocked.get(BARTER, {})
				if data.has("good"):
					return "Would trade up to %d spare wood for %s (families hold %d)." % [spare, get_good_name(str(data["good"])), int(data.get("held", 0))]
				return "The community holds %d spare wood." % spare
			return "Trading up to %d spare wood for %s; the community keeps %d." % [spare, get_good_name(good), TownMarket.get_wood_keep(city)]
	return ""

static func format_number(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0")

# Whether an option that is on is working or misfiring, in words: {"kind": "working" | "misfiring" |
# "quiet" | "paused" | "", "text"}. Reads the season's tally and the town as it stands; changes nothing.
static func get_outcome(city: City, id: String) -> Dictionary:
	var state: String = get_state(city, id)
	if state == PAUSED:
		return {"kind": "paused", "text": "Paused: it needs the compact's market, and does nothing until there is one."}
	if state != ON:
		return {"kind": "", "text": ""}
	var cold: int = count_cold_now(city)
	match id:
		W1:
			var waited: int = get_recent(city, "carving_waited")
			if waited > 0:
				return {"kind": "misfiring", "text": "Carving waited %d days since last season; workplaces by hand %d." % [waited, count_by_hand(city)]}
			return {"kind": "working", "text": "Kept for upkeep: %d tools; by hand %d." % [city.get_upkeep_tool_reserve(), count_by_hand(city)]}
		W2:
			var bought: int = get_recent(city, "wood_bought")
			if TownLedger.get_community(city, "food") <= TownCommons.get_reserve(city):
				return {"kind": "misfiring", "text": "The commons holds no more than the reserve, so there is no spare food to buy with. Bought %d wood since last season." % bought}
			if bought > 0:
				return {"kind": "working", "text": "Bought %d wood for %d food since last season." % [bought, get_recent(city, "food_for_bought")]}
			return {"kind": "quiet", "text": "Nothing bought since last season: families offered no spare wood, or the community wanted none."}
		W4:
			var waited_wood: int = get_recent(city, "toolmaker_waited")
			if waited_wood > 0:
				return {"kind": "misfiring", "text": "The toolmaker waited for wood %d days since last season; workplaces by hand %d." % [waited_wood, count_by_hand(city)]}
			return {"kind": "working", "text": "Banked: %d wood (the hearths need about %d to winter's end)." % [TownFuel.get_reserve(city, "wood"), TownFuel.get_reserve_ahead(city)]}
		SELL:
			var sold: int = get_recent(city, "wood_sold")
			if sold > 0 and cold > 0:
				return {"kind": "misfiring", "text": "%d hearth%s cold now; the store sold %d wood since last season." % [cold, " is" if cold == 1 else "s are", sold]}
			if sold > 0:
				return {"kind": "working", "text": "Sold %d wood for %d food since last season." % [sold, get_recent(city, "food_for_sold")]}
			return {"kind": "quiet", "text": "Nothing sold since last season: the store held no wood beyond its keep, or families wanted none."}
		BARTER:
			var traded: int = get_recent(city, "wood_bartered")
			if traded > 0 and cold > 0:
				return {"kind": "misfiring", "text": "%d hearth%s cold now; the store traded %d wood since last season." % [cold, " is" if cold == 1 else "s are", traded]}
			if traded > 0:
				return {"kind": "working", "text": "Traded %d wood for %d %s since last season." % [traded, get_recent(city, "good_bartered"), get_good_name(get_barter_good(city))]}
			return {"kind": "quiet", "text": "Nothing traded since last season: no family offered %s for wood, or the store had no spare." % get_good_name(get_barter_good(city))}
	return {"kind": "", "text": ""}

# The unlock's notice while it is recent and the option is still off (the Overview shows it once, near
# when it opened). Returns [id, text] pairs.
static func get_open_notices(city: City) -> Array:
	var notices: Array = []
	for id: String in IDS:
		if get_state(city, id) != OFF:
			continue
		var data: Dictionary = city.winter_unlocked[id]
		if city.construction.day - int(data.get("day", 0)) > NOTICE_DAYS or str(data.get("signal", "")) == "meta":
			continue
		var text: String = get_notice(city, id)
		if text != "":
			notices.append([id, text])
	return notices

# One line and the option it points to for the fuel card: an option that is unlocked and off while hearths
# are cold now, or one that is on and costing. {} when there is nothing to say.
static func get_pointer(city: City) -> Dictionary:
	for id: String in IDS:
		var outcome: Dictionary = get_outcome(city, id)
		if str(outcome["kind"]) == "misfiring":
			return {"id": id, "text": "Winter stores: %s is costing something. %s" % [NAMES[id], outcome["text"]]}
	var cold: int = count_cold_now(city)
	if cold > 0:
		for id: String in [W2, W4, SELL, W1, BARTER]:
			if get_state(city, id) == OFF:
				return {"id": id, "text": "Winter stores: %s is open to you while %d hearth%s cold." % [NAMES[id], cold, " is" if cold == 1 else "s are"]}
	return {}

# --- Where homes' wood came from, per town and per family ----------------------------------------------

# Last month's burn by source and the cold homes by reason: {"own", "store", "reasons": {reason: [ids]}}.
static func get_warmth_summary(city: City) -> Dictionary:
	var own: float = 0.0
	var store: float = 0.0
	var reasons: Dictionary = {}
	var homes: Dictionary = peek_tally(city)["homes"]
	for key: String in homes.keys():
		var home: Array = homes[key]
		own += float(home[0])
		store += float(home[1])
		if str(home[2]) != "":
			if not reasons.has(home[2]):
				reasons[home[2]] = []
			(reasons[home[2]] as Array).append(int(key))
	return {"own": own, "store": store, "reasons": reasons}

const COLD_ANSWERS: Dictionary = {
	NO_WOODS: "no woods within reach of home (mark woods to fell, or homes nearer them)",
	OTHER_WORK: "it chose other side work this month (an appeal for wood, or the priority, could draw it)",
	STORE_SHORT: "the community's wood ran short (the wood rate or the release, a woodcutter, an option here, or a gift)",
	NO_HOME: "it has no home to gather from (a home first)",
	NO_SIDE_TIME: "it has no work of its own to give side time to wood from (work of its own first, or the community's wood)",
}

# What answers a cold home's reason. Under "wood_reckoning" the no-woods answer no longer says to mark woods
# to fell: marking woods near homes speeds their loss, and keeping them blocked gathering until WOOD4's fix.
# What works: woods kept near homes, a woodcutter backed to bring wood in, or trade for it.
static func get_cold_answer(city: City, reason: String) -> String:
	if reason == NO_WOODS and FamilyWood.is_on(city):
		return "no woods within reach of home (keep the woods near homes, back a woodcutter to bring wood in, or trade for it)"
	return str(COLD_ANSWERS[reason])

# "Last month homes burned ... Cold homes: ..." as one line, and a single cold home named with its reason.
static func get_town_warmth_lines(city: City) -> Array[String]:
	var lines: Array[String] = []
	if (peek_tally(city)["homes"] as Dictionary).is_empty():
		return lines
	lines.append(get_warmth_line(city))
	var summary: Dictionary = get_warmth_summary(city)
	var cold_ids: Array = []
	for reason: String in (summary["reasons"] as Dictionary).keys():
		cold_ids.append_array(summary["reasons"][reason])
	if cold_ids.size() == 1:
		var household: Household = city.get_household_by_id(int(cold_ids[0]))
		for reason: String in (summary["reasons"] as Dictionary).keys():
			if household != null:
				lines.append("%s went cold: %s." % [city.get_household_label(household.id), get_cold_answer(city, reason)])
	return lines

# "The community holds %d wood; families hold %d (woodcutters %d)." (a compact only).
static func get_holders_line(city: City) -> String:
	if not TownCompact.is_set(city):
		return "The town pools its wood: every hearth burns from the one store (%d)." % TownLedger.get_community(city, "wood")
	var cutters: int = 0
	for household: Household in city.households:
		if is_woodcutting_home(city, household):
			cutters += TownLedger.get_share(household, "wood")
	return "The community holds %d wood; families hold %d (woodcutters %d)." % [TownLedger.get_community(city, "wood"), TownLedger.get_shares_total(city, "wood"), cutters]

# One family's warmth, for its card: the share of last month's wood that was its own, woods near home,
# its side work, and, when it went cold, why and what answers it.
static func get_home_lines(city: City, household: Household) -> Array[String]:
	var lines: Array[String] = []
	if not TownFuel.is_on(city):
		return lines
	var woods: float = HouseholdEconomy.get_woods_land(city, household)
	var near: String = "none" if woods <= 0.0 else ("few" if woods < 0.5 else "plenty")
	var side: String = str(HouseholdEconomy.SECONDARY_NAMES.get(household.secondary_activity, "none")) if household.secondary_share > 0.0 else "none"
	var home: Array = (peek_tally(city)["homes"] as Dictionary).get(str(household.id), [])
	var burned: String = ""
	if not home.is_empty() and float(home[0]) + float(home[1]) > 0.0:
		burned = "Warmth last month: %d%% from its own wood. " % roundi(100.0 * float(home[0]) / (float(home[0]) + float(home[1])))
	lines.append("%sWoods near home: %s. Side work: %s." % [burned, near, side])
	var reason: String = get_cold_reason(city, household) if household.cold_today else (str(home[2]) if not home.is_empty() else "")
	if reason != "":
		lines.append("%s: %s." % ["Cold now" if household.cold_today else "Went cold last month", get_cold_answer(city, reason)])
	return lines

# The Give firewood row: what a gift is, what the store holds, and how the town took the gifts.
static func get_gift_line(city: City, household: Household = null) -> String:
	var need: int = int(ceil(TownFuel.get_daily_need(city) * float(EconomyBalance.WINTER_SPARE_SEASON_DAYS)))
	var line: String = "The community holds %d wood; the hearths need about %d this season." % [TownLedger.get_community(city, "wood"), need]
	if household != null:
		line = "Gives %s a month of its hearth's wood (%d) from the community's store. %s" % [city.get_household_label(household.id), get_gift_amount(city, household), line]
	return line

static func get_gift_outcome(city: City) -> String:
	var gifts: int = get_recent(city, "gifts")
	if gifts <= 0:
		return "No gifts since last season."
	var text: String = "Given since last season: %d gift%s, %d wood." % [gifts, "" if gifts == 1 else "s", get_recent(city, "gift_wood")]
	if city.social.enabled:
		text += " %d thought it right, %d resented it." % [get_recent(city, "gifts_approved"), get_recent(city, "gifts_resented")]
	return text
