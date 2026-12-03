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
	return int((get_tally(city)["last" if last else "this"] as Dictionary).get(key, 0))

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
	var amount: int = int(ceil(TownFuel.get_household_need(city, household, city.get_season_index()) * float(EconomyBalance.WINTER_GIFT_DAYS)))
	if amount <= 0:
		result["reason"] = "no_need"
		return result
	amount = mini(amount, TownLedger.get_community(city, "wood"))
	if amount <= 0:
		result["reason"] = "store_empty"
		return result
	TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") + amount)
	household.grants_received += 1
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
	for key: String in (get_tally(city)["homes"] as Dictionary).keys():
		var home: Array = get_tally(city)["homes"][key]
		own += float(home[0])
		store += float(home[1])
		if str(home[2]) != "":
			reasons[home[2]] = int(reasons.get(home[2], 0)) + 1
	return "Last month homes burned %d wood of their own and %d from the store. Cold homes: %d no woods within reach of home, %d chose other side work, %d the community's wood ran short." % [int(round(own)), int(round(store)), int(reasons.get(NO_WOODS, 0)), int(reasons.get(OTHER_WORK, 0)), int(reasons.get(STORE_SHORT, 0))]
