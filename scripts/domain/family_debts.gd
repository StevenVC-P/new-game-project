class_name FamilyDebts
extends RefCounted

# What families owe one another (M4, 2026-12-26; docs/HUNGRY_FAMILIES.md; numbers in EconomyBalance, Family debts).
# A hungry family with work of its own would sooner borrow a month's food than leave its bench to eat at another's
# table. Who lends, and what it asks back, is what the lender believes: the charitable ask for no more than they gave,
# the grasping for half again.
#
# - It pays back out of what it has beyond its own needs, and is glad or sore of it after.
# - A year on and still owing, the lender forgives it, gives it another year, or claims the workshop. Then the player is
#   asked: let it be taken, pay it from the community's store, or forbid it, after which people lend less for a while.
# - A workshop taken makes its old owner a tenant at its own bench (TownTenure). So hungry years gather a town's work
#   into few hands, and towns come to ask for laws on it (TownLaws, "seventh_year" and "no_seizure").
#
# In City.hired: "debts" [{"lender", "borrower", "owed" (food), "due" (day), "late" (years), "claim" (day the workshop
# was claimed, -1), "shop"}], and "shaken" (the day a claim was last forbidden).

static func is_on(city: City) -> bool:
	return HiredHands.is_on(city) and not city.has_meta("no_family_debts")

static func get_debts(city: City) -> Array:
	return city.hired.get("debts", [])

static func get_owed_by(city: City, household_id: int) -> float:
	return get_debts(city).filter(func(debt: Dictionary) -> bool: return int(debt["borrower"]) == household_id).reduce(func(sum: float, debt: Dictionary) -> float: return sum + float(debt["owed"]), 0.0)

static func get_owed_to(city: City, household_id: int) -> float:
	return get_debts(city).filter(func(debt: Dictionary) -> bool: return int(debt["lender"]) == household_id).reduce(func(sum: float, debt: Dictionary) -> float: return sum + float(debt["owed"]), 0.0)

static func get_lean(household: Household, leans: Dictionary) -> float:
	return TownTenure.get_lean(household, leans)

# --- Lending ---------------------------------------------------------------------------------------------------

# Before anyone looks for a place at another's table (HiredHands.plan_day): the hungry who would rather borrow.
static func lend(city: City) -> void:
	if not is_on(city):
		return
	for borrower: Household in city.households:
		if not borrower.short_today or float(borrower.short_days_this_month) < EconomyBalance.DEBT_PRIDE_DAYS or not HiredHands.get_job(city, borrower.id).is_empty():
			continue
		# No one lends to a family with nothing to pay from, or that still owes.
		if FamilyInitiative.get_holding(city, borrower) == null or get_owed_by(city, borrower.id) > 0.0 or get_lean(borrower, EconomyBalance.DEBT_BORROWS) < 0.0:
			continue
		var wanted: float = HouseholdEconomy.get_daily_need(borrower) * EconomyBalance.DEBT_DAYS * TownLaws.get_factor(city, "credit")
		var lender: Household = find_lender(city, borrower, wanted)
		if lender != null:
			make(city, lender, borrower, floori(wanted))

static func find_lender(city: City, borrower: Household, wanted: float) -> Household:
	var best: Household = null
	var best_score: float = 0.0
	var mood: float = EconomyBalance.DEBT_WANTS
	if city.construction.day - int(city.hired.get("shaken", -EconomyBalance.DEBT_SHAKEN_DAYS)) < EconomyBalance.DEBT_SHAKEN_DAYS:
		mood -= EconomyBalance.DEBT_SHAKEN
	for lender: Household in city.households:
		if lender == borrower or float(TownLedger.get_share(lender, "food")) - wanted < HouseholdEconomy.get_daily_need(lender) * EconomyBalance.DEBT_LENDER_KEEPS_DAYS:
			continue
		var score: float = mood + get_lean(lender, EconomyBalance.DEBT_LENDS)
		score += EconomyBalance.HIRED_TIE * float(mini(HouseholdMemory.get_disposition(lender, borrower.id), HouseholdMemory.get_disposition(borrower, lender.id)))
		score += EconomyBalance.DEBT_KIN if HouseholdMemory.is_kin(lender, borrower) else 0.0
		if score > best_score or (best != null and is_equal_approx(score, best_score) and lender.id < best.id):
			best = lender
			best_score = score
	return best

# What is asked back over what was lent, as a part of it.
static func get_rate(lender: Household, borrower: Household) -> float:
	var rate: float = EconomyBalance.DEBT_RATE + get_lean(lender, EconomyBalance.DEBT_ASKS)
	return clampf(rate - (EconomyBalance.DEBT_KIN_RATE if HouseholdMemory.is_kin(lender, borrower) else 0.0), 0.0, EconomyBalance.DEBT_RATE_MOST)

static func make(city: City, lender: Household, borrower: Household, food: int) -> void:
	if food <= 0:
		return
	give(lender, borrower, food)
	if not city.hired.has("debts"):
		city.hired["debts"] = []
	var owed: float = float(food) * (1.0 + get_rate(lender, borrower))
	get_debts(city).append({"lender": lender.id, "borrower": borrower.id, "owed": owed, "due": city.construction.day + Calendar.DAYS_PER_YEAR, "late": 0, "claim": -1, "shop": -1})
	city.social.note(borrower, "Borrowed %d food from %s, to give back %d" % [food, city.get_household_label(lender.id), roundi(owed)])
	city.social.note(lender, "Lent %d food to %s" % [food, city.get_household_label(borrower.id)])

# Whose it is changes, not where it lies.
static func give(from: Household, to: Household, food: int) -> void:
	TownLedger.set_share(from, "food", TownLedger.get_share(from, "food") - food)
	TownLedger.set_share(to, "food", TownLedger.get_share(to, "food") + food)

# --- Paying ----------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	for debt: Dictionary in get_debts(city).duplicate():
		var lender: Household = city.get_household_by_id(int(debt["lender"]))
		var borrower: Household = city.get_household_by_id(int(debt["borrower"]))
		if lender == null or borrower == null:
			get_debts(city).erase(debt)
			if lender != null:
				city.social.note(lender, "Will not see again the %d food it was owed" % roundi(float(debt["owed"])))
			continue
		pay(city, debt, lender, borrower)
		if float(debt["owed"]) < 1.0:
			clear(city, debt, lender, borrower)
		elif int(debt["claim"]) >= 0:
			if city.construction.day - int(debt["claim"]) >= EconomyBalance.DEBT_CLAIM_DAYS:
				take(city, debt, lender, borrower)
		elif city.construction.day >= int(debt["due"]):
			fall_due(city, debt, lender, borrower)

static func pay(_city: City, debt: Dictionary, lender: Household, borrower: Household) -> void:
	var spare: float = float(TownLedger.get_share(borrower, "food")) - HouseholdEconomy.get_daily_need(borrower) * EconomyBalance.DEBT_KEEPS_DAYS
	var food: int = mini(floori(spare * EconomyBalance.DEBT_PAYS), ceili(float(debt["owed"])))
	if food <= 0:
		return
	give(borrower, lender, food)
	debt["owed"] = maxf(0.0, float(debt["owed"]) - float(food))

static func clear(city: City, debt: Dictionary, lender: Household, borrower: Household) -> void:
	get_debts(city).erase(debt)
	HouseholdMemory.touch_tie(city, lender, borrower, 1, "they paid back what they owed")
	if get_rate(lender, borrower) <= EconomyBalance.DEBT_FAIR_RATE:
		HouseholdMemory.touch_tie(city, borrower, lender, 1, "they lent to us and asked for little more")
	city.social.note(borrower, "Paid back all it owed %s" % city.get_household_label(lender.id))

static func fall_due(city: City, debt: Dictionary, lender: Household, borrower: Household) -> void:
	debt["late"] = int(debt["late"]) + 1
	var mild: float = get_lean(lender, EconomyBalance.DEBT_FORGIVES) + (EconomyBalance.DEBT_KIN if HouseholdMemory.is_kin(lender, borrower) else 0.0)
	if mild > EconomyBalance.DEBT_FORGIVES_ABOVE:
		get_debts(city).erase(debt)
		HouseholdMemory.touch_tie(city, borrower, lender, 1, "they forgave what we owed", 1)
		city.social.adjust_standing(lender, EconomyBalance.HIRED_STANDING)
		city.social.note(borrower, "Was forgiven the %d food it owed %s" % [roundi(float(debt["owed"])), city.get_household_label(lender.id)])
		return
	var shop: Building = find_shop(city, borrower)
	if shop != null and not TownLaws.has_law(city, "no_seizure") and float(debt["owed"]) >= float(TownTenure.get_price(shop)) * EconomyBalance.DEBT_CLAIM_WORTH:
		debt["claim"] = city.construction.day
		debt["shop"] = shop.id
		return
	if int(debt["late"]) >= EconomyBalance.DEBT_YEARS_MOST:
		get_debts(city).erase(debt)
		HouseholdMemory.touch_tie(city, lender, borrower, -1, "they never paid what they owed")
		city.social.note(lender, "Gave up the %d food it was owed" % roundi(float(debt["owed"])))
		return
	debt["due"] = int(debt["due"]) + Calendar.DAYS_PER_YEAR
	debt["owed"] = float(debt["owed"]) * (1.0 + get_rate(lender, borrower))
	city.social.note(borrower, "Couldn't pay %s, and owes %d food by next year" % [city.get_household_label(lender.id), roundi(float(debt["owed"]))])

# A workshop the family holds alone.
static func find_shop(city: City, household: Household) -> Building:
	for building: Building in city.buildings:
		if TownTenure.is_workshop(building) and TownTenure.get_owners(city, building) == [household.id]:
			return building
	return null

# The lender has the workshop, and gives back what it is worth over the debt, if it can.
static func take(city: City, debt: Dictionary, lender: Household, borrower: Household) -> void:
	get_debts(city).erase(debt)
	var shop: Building = find_shop(city, borrower)
	if shop == null or shop.id != int(debt["shop"]):
		return
	var over: int = clampi(TownTenure.get_price(shop) - roundi(float(debt["owed"])), 0, maxi(0, TownTenure.get_spare_food(city, lender)))
	if over > 0:
		give(lender, borrower, over)
	TownTenure.get_hold(city, shop)["owners"] = [lender.id]
	city.tenure["forced"] = int(city.tenure["forced"]) + 1
	HouseholdMemory.touch_tie(city, borrower, lender, -1, "they took our workshop for a debt")
	city.social.note(borrower, "Lost its %s to %s for a debt" % [TownTenure.name_shop(shop), city.get_household_label(lender.id)])
	city.settlement.record("seized_%d" % shop.id, "%s lost its %s to %s for a debt of %d food" % [city.get_household_label(borrower.id), TownTenure.name_shop(shop), city.get_household_label(lender.id), roundi(float(debt["owed"]))])
	TownLaws.remember(city, "debt", "the workshop %s lost for a debt" % city.get_household_label(borrower.id))

# When a home ends it pays what it can of what it owes, before its children have anything (Inheritance).
static func settle_estate(city: City, gone: Household) -> void:
	for debt: Dictionary in get_debts(city).duplicate():
		if int(debt["borrower"]) == gone.id:
			var lender: Household = city.get_household_by_id(int(debt["lender"]))
			if lender != null:
				give(gone, lender, mini(TownLedger.get_share(gone, "food"), roundi(float(debt["owed"]))))
			get_debts(city).erase(debt)
		elif int(debt["lender"]) == gone.id:
			var heirs: Array[Household] = Inheritance.get_heirs(city, gone)
			if heirs.is_empty() or heirs[0].id == int(debt["borrower"]):
				get_debts(city).erase(debt)
			else:
				debt["lender"] = heirs[0].id

# The seventh year (TownLaws.forgive).
static func forgive_all(city: City) -> int:
	var count: int = get_debts(city).size()
	for debt: Dictionary in get_debts(city):
		var lender: Household = city.get_household_by_id(int(debt["lender"]))
		if lender != null:
			city.social.adjust_trust(lender, -EconomyBalance.DEBT_TRUST * 0.5, "a debt the town forgave")
	if count > 0:
		city.hired["debts"] = []
	return count

# --- The player ------------------------------------------------------------------------------------------------

static func get_claims(city: City) -> Array:
	return get_debts(city).filter(func(debt: Dictionary) -> bool: return int(debt["claim"]) >= 0)

static func can_pay(city: City, debt: Dictionary) -> bool:
	return TownLedger.get_community(city, "food") >= ceili(float(debt["owed"]))

static func act(city: City, option: Dictionary) -> void:
	for debt: Dictionary in get_claims(city):
		if int(debt["shop"]) != int(option.get("shop", -1)):
			continue
		var lender: Household = city.get_household_by_id(int(debt["lender"]))
		var borrower: Household = city.get_household_by_id(int(debt["borrower"]))
		if lender == null or borrower == null:
			return
		match str(option.get("to", "")):
			"take":
				take(city, debt, lender, borrower)
				city.social.adjust_trust(borrower, -EconomyBalance.DEBT_TRUST * 0.5, "a workshop taken for a debt")
			"pay":
				if not can_pay(city, debt):
					return
				# The community's part is what no family holds, so giving it is only putting it to the lender's name.
				TownLedger.set_share(lender, "food", TownLedger.get_share(lender, "food") + ceili(float(debt["owed"])))
				get_debts(city).erase(debt)
				city.social.adjust_trust(borrower, EconomyBalance.DEBT_TRUST, "a debt the town paid")
			"forbid":
				get_debts(city).erase(debt)
				city.hired["shaken"] = city.construction.day
				city.social.adjust_trust(borrower, EconomyBalance.DEBT_TRUST, "a debt the town struck out")
				city.social.adjust_trust(lender, -EconomyBalance.DEBT_TRUST, "a debt the town struck out")
				TownLaws.feel_as(city, {"private_holdings": 0.4, "honor_bound": 0.3, "acquisitive": 0.3, "egalitarian": -0.3, "sharing": -0.3, "charitable": -0.2}, -EconomyBalance.DEBT_TRUST * 0.5, "a debt the town struck out")
				TownLaws.remember(city, "debt", "the debt of %s the town struck out" % city.get_household_label(borrower.id))
		return

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for debt: Dictionary in get_claims(city):
		var lender: Household = city.get_household_by_id(int(debt["lender"]))
		var borrower: Household = city.get_household_by_id(int(debt["borrower"]))
		var shop: Building = find_shop(city, borrower) if borrower != null else null
		if lender == null or shop == null:
			continue
		var owed: int = ceili(float(debt["owed"]))
		var names: Array = [city.get_household_label(lender.id), city.get_household_label(borrower.id)]
		var action: Dictionary = {"action": "tenure", "do": "debt", "shop": debt["shop"]}
		cards.append({"title": "%s would take %s's %s for a debt" % [names[0], names[1], TownTenure.name_shop(shop)], "lines": [
			"%s borrowed food in a hungry month and still owes %d. The workshop is worth %d." % [names[1], owed, TownTenure.get_price(shop)],
			"Taken, %s works on there as a tenant and gives up a part of what it makes." % names[1],
			"Paid from the community's store, which holds %d food, both keep what is theirs." % TownLedger.get_community(city, "food"),
			"Forbidden, the debt is gone, and for two years people will be slow to lend to anyone hungry."], "buttons": [
			{"text": "Let it be taken", "action": action.merged({"to": "take"})},
			{"text": "Pay the %d food" % owed, "enabled": can_pay(city, debt), "action": action.merged({"to": "pay"})},
			{"text": "Forbid it", "action": action.merged({"to": "forbid"})}]})
	return cards

static func describe(city: City, household: Household) -> String:
	var owes: float = get_owed_by(city, household.id)
	var owed: float = get_owed_to(city, household.id)
	var parts: Array = []
	if owes >= 1.0:
		var debt: Dictionary = get_debts(city).filter(func(each: Dictionary) -> bool: return int(each["borrower"]) == household.id)[0]
		parts.append("Owes %s %d food." % [city.get_household_label(int(debt["lender"])), roundi(owes)])
	if owed >= 1.0:
		parts.append("Is owed %d food by others." % roundi(owed))
	return " ".join(parts)
