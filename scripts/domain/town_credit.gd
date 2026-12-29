class_name TownCredit
extends RefCounted

# Borrowing (docs/COINS_AND_NATIONS.md, Borrowing). A town that runs out of food, wood or tools can ask for them: of
# its crown, which lends by how it stands with it, or of merchants, who lend less and want more back. The goods come by
# cart in some days, to the community. A year on, after a harvest, they must be paid for.
#
# - Paid in coin, food beyond the town's own needs, or whatever else the community has to spare, now or in part.
# - Paid on time, the crown thinks better of the town. Late, the debt grows and it thinks worse; then its men take
#   what they find; and in the end the debt is written off and no one lends for years.
# - People can be sent to work a debt off, away from their own work for a season.
# - A debt to a crown is gone if the town changes crowns (NationCoin.change_nation). Merchants don't forget.
#
# Kept in City.nation: "loans" ([{"lender", "good", "amount", "owed" (in food's worth), "taken", "due", "arrives"
# (-1 once here), "late"}]) and "credit_shut" (the day until which no one lends).

const CROWN: String = "crown"
const MERCHANTS: String = "merchants"
const GOODS: Array[String] = ["food", "wood", "tools"]

static func is_on(city: City) -> bool:
	return NationCoin.has_crown(city)

static func get_loans(city: City) -> Array:
	return city.nation.get("loans", [])

static func get_owed(city: City, lender: String = "") -> float:
	var owed: float = 0.0
	for loan: Dictionary in get_loans(city):
		owed += float(loan["owed"]) if lender == "" or loan["lender"] == lender else 0.0
	return owed

static func get_lenders(city: City) -> Array[String]:
	if OwnNation.is_ruled(city):
		return [MERCHANTS]
	return [CROWN, MERCHANTS]

static func name_lender(city: City, lender: String) -> String:
	return str(city.nation["name"]) if lender == CROWN else "The merchants"

# How much more a lender would let the town owe.
static func get_room(city: City, lender: String) -> float:
	if int(city.nation.get("credit_shut", 0)) > city.construction.day:
		return 0.0
	var most: float = EconomyBalance.CREDIT_PER_FAMILY * float(city.households.size())
	most *= maxf(0.0, 1.0 + EconomyBalance.CREDIT_BY_STANDING * float(NationArms.get_standing(city))) if lender == CROWN else EconomyBalance.CREDIT_MERCHANTS
	return maxf(0.0, most - get_owed(city, lender))

# What would tide the town over.
static func get_enough(city: City, good: String) -> int:
	match good:
		"food":
			return city.get_food_consumption_for_population(city.get_total_population()) * EconomyBalance.CREDIT_FOOD_DAYS
		"wood":
			return city.households.size() * EconomyBalance.CREDIT_WOOD_PER_FAMILY
	return maxi(EconomyBalance.CREDIT_TOOLS_LEAST, city.households.size())

# What the lender would send: enough, or what it trusts the town for, or 0 where that is too little to matter.
static func get_offer(city: City, lender: String, good: String) -> int:
	var enough: int = get_enough(city, good)
	var amount: int = mini(enough, floori(get_room(city, lender) / (TownMarket.get_base_price(good) * get_interest(lender))))
	return amount if float(amount) >= EconomyBalance.CREDIT_WORTH_IT * float(enough) and amount > 0 else 0

static func get_interest(lender: String) -> float:
	return EconomyBalance.CREDIT_INTEREST if lender == CROWN else EconomyBalance.CREDIT_INTEREST_MERCHANTS

# Whether the town is running out of it.
static func is_short(city: City, good: String) -> bool:
	if get_loans(city).any(func(loan: Dictionary) -> bool: return loan["good"] == good and int(loan["arrives"]) >= 0):
		return false
	match good:
		"food":
			return city.get_food_days_stored() < EconomyBalance.CREDIT_FOOD_SHORT_DAYS
		"wood":
			return float(int(city.resources["wood"])) < TownFuel.get_need_over(city, EconomyBalance.CREDIT_WOOD_SHORT_DAYS)
	return int(city.resources["tools"]) <= 0

static func borrow(city: City, lender: String, good: String) -> bool:
	if not is_on(city) or not get_lenders(city).has(lender) or not GOODS.has(good):
		return false
	var amount: int = get_offer(city, lender, good)
	if amount <= 0:
		return false
	var today: int = city.construction.day
	var loans: Array = get_loans(city)
	loans.append({"lender": lender, "good": good, "amount": amount, "owed": float(amount) * TownMarket.get_base_price(good) * get_interest(lender), "taken": today, "due": today + EconomyBalance.CREDIT_DAYS, "arrives": today + EconomyBalance.CREDIT_CART_DAYS, "late": 0})
	city.nation["loans"] = loans
	for household: Household in city.households:
		if EconomyBalance.CREDIT_SHAMES.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0):
			household.contentment = maxi(0, household.contentment - 1)
	city.settlement.record("borrowed_%d_%s" % [today, good], "The town borrowed %d %s of %s" % [amount, good, name_lender(city, lender).trim_prefix("The ") if lender == CROWN else "the merchants"])
	return true

# --- Paying -------------------------------------------------------------------------------------------------

# What the community can give toward a debt, [good, amount, worth of one]: coin, food it won't need, then goods for
# homes and trade. When the lender takes, more of its food, and its wood
# and tools, but for a tool a family to live by.
static func get_means(city: City, taking: bool = false) -> Array:
	var means: Array = [[NationCoin.COIN, TownLedger.get_community(city, NationCoin.COIN), NationCoin.get_metal_worth(city)]]
	var kept: int = city.get_food_consumption_for_population(city.get_total_population()) * (EconomyBalance.CREDIT_TAKERS_LEAVE_DAYS if taking else EconomyBalance.CREDIT_FOOD_KEPT_DAYS)
	means.append(["food", mini(TownLedger.get_community(city, "food"), int(city.resources["food"]) - kept), 1.0])
	for good: String in NationTrade.get_goods(city):
		if good in [NationCoin.COIN, "food"] or ForeignCoin.is_foreign(good) or (GOODS.has(good) and not taking):
			continue
		var spare: int = TownLedger.get_community(city, good) if good != "tools" else mini(TownLedger.get_community(city, good), int(city.resources["tools"]) - city.households.size())
		means.append([good, spare, TownMarket.get_base_price(good) * EconomyBalance.CREDIT_GOODS_AT])
	return means.filter(func(one: Array) -> bool: return int(one[1]) > 0 and float(one[2]) > 0.0)

static func get_payable(city: City) -> float:
	return get_means(city).reduce(func(sum: float, one: Array) -> float: return sum + float(one[1]) * float(one[2]), 0.0)

# Pays what it can of a loan. Returns what is still owed.
static func pay(city: City, loan: Dictionary, taking: bool = false) -> float:
	for one: Array in get_means(city, taking):
		if float(loan["owed"]) <= 0.0:
			break
		var amount: int = mini(int(one[1]), ceili(float(loan["owed"]) / float(one[2])))
		city.remove_resource(one[0], amount, "debt")
		loan["owed"] = maxf(0.0, float(loan["owed"]) - float(amount) * float(one[2]))
	if float(loan["owed"]) <= EconomyBalance.CREDIT_SETTLED:
		loan["owed"] = 0.0
		get_loans(city).erase(loan)
		# Not for a debt taken and given back the same season.
		if loan["lender"] == CROWN and int(loan["late"]) == 0 and city.construction.day - int(loan["taken"]) >= EconomyBalance.CREDIT_PROVEN_DAYS:
			NationArms.change_standing(city, 1)
		city.settlement.record("debt_paid_%d" % city.construction.day, "The town paid its debt to %s" % (name_lender(city, loan["lender"]) if loan["lender"] == CROWN else "the merchants"))
	return float(loan["owed"])

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	for loan: Dictionary in get_loans(city).duplicate():
		if int(loan["arrives"]) >= 0 and city.construction.day >= int(loan["arrives"]):
			loan["arrives"] = -1
			city.add_resource(loan["good"], int(loan["amount"]), "borrowed")
		if city.construction.day >= int(loan["due"]):
			fall_due(city, loan)

static func fall_due(city: City, loan: Dictionary) -> void:
	var taking: bool = int(loan["late"]) >= EconomyBalance.CREDIT_TAKERS_AFTER
	if pay(city, loan, taking) <= 0.0:
		return
	loan["late"] = int(loan["late"]) + 1
	loan["due"] = city.construction.day + EconomyBalance.CREDIT_LATE_DAYS
	loan["owed"] = float(loan["owed"]) * EconomyBalance.CREDIT_LATE_GROWS
	if loan["lender"] == CROWN:
		NationArms.change_standing(city, -1)
	if taking:
		for household: Household in city.households:
			household.contentment = maxi(0, household.contentment - 1)
		city.settlement.record("debt_taken_%d" % city.construction.day, "Men came for the town's debt, and took what the community had")
	if int(loan["late"]) >= EconomyBalance.CREDIT_LATE_MOST:
		get_loans(city).erase(loan)
		city.nation["credit_shut"] = city.construction.day + EconomyBalance.CREDIT_SHUT_DAYS
		city.settlement.record("debt_failed_%d" % city.construction.day, "The town could not pay its debt, and no one will lend to it for years")

# Who could go to work a debt off: one of each family that keeps another at home, the largest first.
static func choose_workers(city: City) -> Array[Household]:
	var able: Array[Household] = city.households.filter(func(h: Household) -> bool: return h.wounds.is_empty() and h.working_adults >= 2)
	able.sort_custom(func(a: Household, b: Household) -> bool: return a.working_adults > b.working_adults or (a.working_adults == b.working_adults and a.id < b.id))
	return able.slice(0, maxi(1, city.households.size() / EconomyBalance.CREDIT_WORK_ONE_IN))

static func work_off(city: City, loan: Dictionary) -> bool:
	var going: Array[Household] = choose_workers(city)
	if going.is_empty() or float(loan["owed"]) <= 0.0:
		return false
	for household: Household in going:
		WarWounds.send_away(household, EconomyBalance.CREDIT_WORK_DAYS)
		loan["owed"] = maxf(0.0, float(loan["owed"]) - EconomyBalance.CREDIT_WORK_WORTH)
	# While they work, no one comes to collect.
	loan["due"] = maxi(int(loan["due"]), city.construction.day + EconomyBalance.CREDIT_WORK_DAYS)
	city.update_worker_counts()
	if float(loan["owed"]) <= EconomyBalance.CREDIT_SETTLED:
		pay(city, loan)
	city.settlement.record("debt_work_%d" % city.construction.day, "%d went to work off the town's debt" % going.size())
	return true

# Merchants' debts go with the town to a new crown; its old crown's don't (NationCoin.change_nation).
static func get_kept(nation: Dictionary) -> Dictionary:
	var kept: Dictionary = {}
	var loans: Array = (nation.get("loans", []) as Array).filter(func(loan: Dictionary) -> bool: return loan["lender"] == MERCHANTS)
	if not loans.is_empty():
		kept["loans"] = loans
	if nation.has("credit_shut"):
		kept["credit_shut"] = nation["credit_shut"]
	return kept

# --- For the player -----------------------------------------------------------------------------------------

# {"lend": "crown:food"} {"pay_debt": the loan's place} or {"work_debt": its place} (TownDefense.set_training).
static func answer(city: City, change: Dictionary) -> void:
	if change.has("lend"):
		borrow(city, str(change["lend"]).get_slice(":", 0), str(change["lend"]).get_slice(":", 1))
	if change.has("pay_debt") and int(change["pay_debt"]) < get_loans(city).size():
		pay(city, get_loans(city)[int(change["pay_debt"])])
	if change.has("work_debt") and int(change["work_debt"]) < get_loans(city).size():
		work_off(city, get_loans(city)[int(change["work_debt"])])

static func get_buttons(city: City, goods: Array) -> Array:
	var buttons: Array = []
	for good: String in goods:
		for lender: String in get_lenders(city):
			var amount: int = get_offer(city, lender, good)
			if amount > 0:
				buttons.append({"text": "%s: %d %s, %d back" % ["The crown" if lender == CROWN else "Merchants", amount, good, ceili(float(amount) * get_interest(lender))], "action": {"action": "train", "lend": "%s:%s" % [lender, good]}})
	return buttons

static func describe_loan(city: City, loan: Dictionary) -> String:
	var days: int = int(loan["due"]) - city.construction.day
	return "%s: %d food's worth owed, due in %d days%s." % [name_lender(city, loan["lender"]), ceili(float(loan["owed"])), days, ", late already" if int(loan["late"]) > 0 else ""]

static func get_card(city: City) -> Dictionary:
	var lines: Array = []
	var buttons: Array = []
	for index in range(get_loans(city).size()):
		var loan: Dictionary = get_loans(city)[index]
		lines.append(describe_loan(city, loan) + (" On its way." if int(loan["arrives"]) >= 0 else ""))
		if get_payable(city) > 0.0:
			buttons.append({"text": "Pay %s on it" % ("all" if get_payable(city) >= float(loan["owed"]) else "%d food's worth" % floori(get_payable(city))), "action": {"action": "train", "pay_debt": index}})
		buttons.append_array(get_work_button(city, index))
	if int(city.nation.get("credit_shut", 0)) > city.construction.day:
		lines.append("No one will lend to the town for %d days yet." % (int(city.nation["credit_shut"]) - city.construction.day))
	elif lines.is_empty():
		lines.append("The town owes nothing.")
	return {"kind": "card", "title": "Borrowing", "tag": "" if get_loans(city).is_empty() else "%d owed" % ceili(get_owed(city)), "lines": lines, "buttons": buttons + get_buttons(city, GOODS), "columns": 1, "muted": ["Goods come to the community in %d days and are owed for in %d." % [EconomyBalance.CREDIT_CART_DAYS, EconomyBalance.CREDIT_DAYS], "Paid in coin, food beyond %d days' need, or other goods to spare. The crown remembers who paid on time; late, it comes to take." % EconomyBalance.CREDIT_FOOD_KEPT_DAYS]}

static func get_work_button(city: City, index: int) -> Array:
	var going: int = choose_workers(city).size()
	return [] if going == 0 else [{"text": "Send %d to work it off (%d days, %d less)" % [going, EconomyBalance.CREDIT_WORK_DAYS, roundi(EconomyBalance.CREDIT_WORK_WORTH) * going], "action": {"action": "train", "work_debt": index}}]

# For the Overview: what the town is short of and could borrow, and a debt about to fall due.
static func get_warnings(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var short: Array = GOODS.filter(func(good: String) -> bool: return is_short(city, good))
	var buttons: Array = get_buttons(city, short)
	if not buttons.is_empty():
		cards.append({"priority": 76, "title": "The town could borrow", "lines": ["It is running out of %s. A lender's carts would be here in %d days." % [" and ".join(short), EconomyBalance.CREDIT_CART_DAYS], "It must be paid back in a year, with something over."], "buttons": buttons})
	for index in range(get_loans(city).size()):
		var loan: Dictionary = get_loans(city)[index]
		if int(loan["due"]) - city.construction.day <= EconomyBalance.CREDIT_WARN_DAYS:
			var payable: float = get_payable(city)
			cards.append({"priority": 70, "title": "A debt falls due", "lines": [describe_loan(city, loan), "The community could pay it all now." if payable >= float(loan["owed"]) else "The community could pay %d now. Raise its share, or sell, before then." % floori(payable)], "buttons": ([{"text": "Pay what it can", "action": {"action": "train", "pay_debt": index}}] if payable > 0.0 else []) + get_work_button(city, index)})
	return cards
