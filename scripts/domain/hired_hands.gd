class_name HiredHands
extends RefCounted

# Families that work for others' food (docs/HUNGRY_FAMILIES.md; numbers in EconomyBalance, Hired hands). Over half of
# all hungry days came while a neighbour held food and the hungry family had nothing it could sell. Its hands are
# something to sell: it gives half its day to a family with food behind it, eats from that family's store, and gets on
# with its own work in the other half. The host's workplace makes more for it, and the hired family picks up its trade.
#
# No one sends a family out to work and no one sets what it is paid: it is fed, no more. The proud and those who prize
# standing on their own go hungry for a while first. They go to kin and friends before others; some would have no one
# at their table, some like having people under them. How it ends is remembered: as a kindness, or as having had to.
#
# On City.hired, {} when off: {"jobs": {worker family id: {"host", "since", "carry"}}, "days", "food", "ended"}.

static func is_on(city: City) -> bool:
	return not city.hired.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.hired = {"jobs": {}, "days": 0, "food": 0, "ended": 0}

static func get_job(city: City, household_id: int) -> Dictionary:
	return (city.hired.get("jobs", {}) as Dictionary).get(household_id, {})

static func count(city: City) -> int:
	return (city.hired.get("jobs", {}) as Dictionary).size()

# The part of today a family gives to another's work.
static func get_share_of(city: City, household_id: int) -> float:
	return EconomyBalance.HIRED_SHARE if not get_job(city, household_id).is_empty() else 0.0

static func get_hands(city: City, host_id: int) -> Array[Household]:
	var hands: Array[Household] = []
	for id: int in city.hired.get("jobs", {}):
		var worker: Household = city.get_household_by_id(id)
		if int(city.hired["jobs"][id]["host"]) == host_id and worker != null:
			hands.append(worker)
	return hands

# What hired hands add to a workplace's day (City.get_building_output_amount).
static func get_output_factor(city: City, household: Household) -> float:
	if household == null or count(city) == 0:
		return 1.0
	var more: float = 0.0
	for worker: Household in get_hands(city, household.id):
		more += EconomyBalance.HIRED_ADDS * city.get_family_labor_factor(worker)
	return 1.0 + more

# --- The day --------------------------------------------------------------------------------------------------

# Before the day's work, after eating (HouseholdEconomy.plan_day): who is hired, who goes home, and who is fed.
static func plan_day(city: City) -> void:
	if not is_on(city):
		return
	var jobs: Dictionary = city.hired["jobs"]
	for id: int in jobs.keys():
		var worker: Household = city.get_household_by_id(id)
		var host: Household = city.get_household_by_id(int(jobs[id]["host"]))
		if worker == null or host == null or not is_able(city, worker):
			jobs.erase(id)
		elif get_spare_days(city, host) < EconomyBalance.HIRED_HOST_KEEPS_DAYS or get_food_days(worker) >= EconomyBalance.HIRED_UNTIL_DAYS:
			end(city, worker, host)
	if city.households.any(func(household: Household) -> bool: return household.short_today):
		FamilyDebts.lend(city)
		hire(city)
	for id: int in jobs:
		feed(city, city.get_household_by_id(id), jobs[id])

static func is_able(city: City, household: Household) -> bool:
	return household.labor_capacity > 0 and not city.defense.is_called_up(household.id)

static func get_food_days(household: Household) -> float:
	return HouseholdEconomy.get_own_food(household) / maxf(0.5, HouseholdEconomy.get_daily_need(household))

# How long the food a family could give another from would last itself.
static func get_spare_days(_city: City, host: Household) -> float:
	return float(TownLedger.get_share(host, "food")) / maxf(0.5, HouseholdEconomy.get_daily_need(host))

static func get_lean(household: Household, leans: Dictionary) -> float:
	return TownTenure.get_lean(household, leans)

# Days a family goes hungry in a month before it asks.
static func get_pride_days(household: Household) -> float:
	return maxf(1.0, EconomyBalance.HIRED_PRIDE_DAYS + get_lean(household, EconomyBalance.HIRED_PRIDE))

static func hire(city: City) -> void:
	var seeking: Array[Household] = city.households.filter(func(household: Household) -> bool: return household.short_today and get_job(city, household.id).is_empty() and get_food_days(household) < 1.0 and is_able(city, household) and float(household.short_days_this_month) >= get_pride_days(household))
	if seeking.is_empty():
		return
	seeking.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id if a.short_days_this_month == b.short_days_this_month else a.short_days_this_month > b.short_days_this_month)
	for worker: Household in seeking:
		var host: Household = find_host(city, worker)
		if host == null:
			continue
		city.hired["jobs"][worker.id] = {"host": host.id, "since": city.construction.day, "carry": 0.0}
		city.social.note(worker, "Works half its day for %s, for its food" % city.get_household_label(host.id))
		city.social.note(host, "Took on %s to work for its food" % city.get_household_label(worker.id))

# The family it would soonest go to among those that would have it: kin and friends first, then the best supplied.
static func find_host(city: City, worker: Household) -> Household:
	var best: Household = null
	var best_score: float = 0.0
	for host: Household in city.households:
		if host == worker or not get_job(city, host.id).is_empty() or get_hands(city, host.id).size() >= EconomyBalance.HIRED_MOST:
			continue
		var days: float = get_spare_days(city, host)
		if days < EconomyBalance.HIRED_HOST_NEEDS_DAYS:
			continue
		var holding: Building = FamilyInitiative.get_holding(city, host)
		var score: float = EconomyBalance.HIRED_HOST_WANTS + get_lean(host, EconomyBalance.HIRED_HOSTS)
		score += EconomyBalance.HIRED_TIE * float(mini(HouseholdMemory.get_disposition(host, worker.id), HouseholdMemory.get_disposition(worker, host.id)))
		score += EconomyBalance.HIRED_KIN if HouseholdMemory.is_kin(host, worker) else 0.0
		score += minf(1.0, days / 120.0)
		score += 0.0 if holding != null and holding.can_produce() else -EconomyBalance.HIRED_NO_WORK
		if score > best_score or (best != null and is_equal_approx(score, best_score) and host.id < best.id):
			best = host
			best_score = score
	return best

# A day's food for the family, out of the host's own; whose it is changes, not where it lies.
static func feed(city: City, worker: Household, job: Dictionary) -> void:
	var host: Household = city.get_household_by_id(int(job["host"]))
	var due: float = HouseholdEconomy.get_daily_need(worker) + float(job["carry"])
	var whole: int = mini(floori(due), TownLedger.get_share(host, "food"))
	job["carry"] = minf(1.0, due - float(whole))
	if whole > 0:
		TownLedger.set_share(host, "food", TownLedger.get_share(host, "food") - whole)
		TownLedger.set_share(worker, "food", TownLedger.get_share(worker, "food") + whole)
		city.hired["food"] = int(city.hired["food"]) + whole
	city.hired["days"] = int(city.hired["days"]) + 1

# Back to its own work. A short stay leaves no mark; a longer one is remembered by what each family holds.
static func end(city: City, worker: Household, host: Household) -> void:
	var stayed: int = city.construction.day - int(get_job(city, worker.id)["since"])
	city.hired["jobs"].erase(worker.id)
	city.hired["ended"] = int(city.hired["ended"]) + 1
	if stayed < EconomyBalance.HIRED_REMEMBERED_DAYS:
		return
	var felt: float = EconomyBalance.HIRED_FELT + get_lean(worker, EconomyBalance.HIRED_FELT_LEANS) + get_lean(host, EconomyBalance.HIRED_KIND)
	if felt > 0.0:
		HouseholdMemory.touch_tie(city, worker, host, 1, "they fed us when we had nothing", 1)
	else:
		HouseholdMemory.touch_tie(city, worker, host, -1, "we ate at their table and were made to feel it")
	city.social.adjust_standing(host, EconomyBalance.HIRED_STANDING)

# --- What the player reads --------------------------------------------------------------------------------------

static func describe(city: City, household: Household) -> String:
	var job: Dictionary = get_job(city, household.id)
	if not job.is_empty():
		return "It has no food of its own, and works half its day for %s to eat (%s)." % [city.get_household_label(int(job["host"])), TownPetitions.plural(city.construction.day - int(job["since"]) + 1, "day so far", "days so far")]
	var hands: Array[Household] = get_hands(city, household.id)
	if hands.is_empty():
		return ""
	return "It feeds %s, who work half the day for it." % " and ".join(hands.map(func(hand: Household) -> String: return city.get_household_label(hand.id)))

# The trade a family picks up at its host's work, "" for none.
static func get_trade(city: City, household: Household) -> String:
	var job: Dictionary = get_job(city, household.id)
	var host: Household = null if job.is_empty() else city.get_household_by_id(int(job["host"]))
	var holding: Building = null if host == null else FamilyInitiative.get_holding(city, host)
	return "" if holding == null else BuildingTiers.get_base_type(holding.type)
