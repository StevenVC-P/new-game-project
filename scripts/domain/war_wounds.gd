class_name WarWounds
extends RefCounted

# What a battle does to the families who fought it (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, Section 8;
# numbers in EconomyBalance, Battles by cohort). TownBattle counts how many of each cohort fell; here the
# seed picks whom, and each is killed, badly or lightly wounded, or only battered.
#
# - Wounded: the fighter cannot work until healed (Household.wounds), so the family makes less
#   (Household.get_fit_adults) but eats as much. A bad wound can still kill at mid-recovery if the family is
#   then in a month of severe hunger or cold.
# - Killed: the family loses that adult for good. If none is left, a grown child takes over the home; without
#   one the family ends as any does (City.end_household).
# - All who fought remember it, and draw their own lesson (HouseholdMemory, kind "battle").
#
# A family sends a parent while it has two or more, else a grown child, else its only parent.

static func sends_grown_child(household: Household) -> bool:
	return household.get_fit_adults() < 2 and household.adult_children > 0

# Whether the family's children would be left alone if its fighter died: called up last.
static func risks_orphans(household: Household) -> bool:
	return household.working_adults <= 1 and household.adult_children <= 0 and household.get_total_child_count() > 0

# Gives the cohorts' fallen back to their families and adds the town's rows to the report.
static func bring_home(city: City, cohorts: Array[Dictionary], report: Dictionary, broke: bool, rng: RandomNumberGenerator) -> void:
	var won: bool = bool(report["won"])
	var fates: Dictionary = {}
	var guests: Dictionary = {}
	var roles: Dictionary = {}
	for cohort: Dictionary in cohorts:
		var fallen: int = TownBattle.count_fallen(cohort, rng)
		var row: Dictionary = {"name": TownBattle.name_cohort(cohort), "sent": int(cohort["count"]), "killed": 0, "wounded": 0, "battered": 0, "routed": int(cohort["count"]) - fallen if broke else 0}
		var ids: Array = (cohort["household_ids"] as Array).duplicate()
		for index in range(ids.size()):
			var pick: int = rng.randi_range(index, ids.size() - 1)
			var household_id: int = ids[pick]
			ids[pick] = ids[index]
			var fate: String = roll_fate(cohort, broke, rng) if index < fallen else ""
			if fate != "":
				var column: String = "wounded" if fate == "light" or fate == "severe" else fate
				row[column] = int(row[column]) + 1
			if household_id >= 0:
				fates[household_id] = fate
				roles[household_id] = cohort["role"]
			elif RealmGuard.is_guest(household_id):
				guests[household_id] = fate
		(report["town"] as Array).append(row)
	# On its own march the town fights far from its gates, and no one came to stand with it.
	if not bool(report.get("march", false)):
		RealmGuard.on_fight(city, guests, won)
	for household_id: int in fates:
		var household: Household = city.get_household_by_id(household_id)
		if household == null:
			continue
		var fate: String = fates[household_id]
		var grown_child: bool = sends_grown_child(household)
		var label: String = city.get_household_label(household_id)
		if fate == "killed":
			(report["hurt"] as Array).append("%s lost %s." % [label, name_fighter(grown_child)])
		elif fate == "light" or fate == "severe":
			var days: int = EconomyBalance.WOUND_SEVERE_DAYS if fate == "severe" else EconomyBalance.WOUND_LIGHT_DAYS
			household.wounds.append({"days": days, "severe": fate == "severe", "grown_child": grown_child})
			city.defense.wounded += 1
			(report["hurt"] as Array).append("%s: %s is %swounded, about %d days from work." % [label, name_fighter(grown_child), "badly " if fate == "severe" else "", days])
		remember(city, household, won, fate)
		MilitarySkill.learn_fighting(city, household, roles[household_id])
		# Last, since it can end the family.
		if fate == "killed":
			kill(city, household, grown_child, "killed fighting bandits")
	if not fates.is_empty():
		city.update_worker_counts()

static func roll_fate(cohort: Dictionary, broke: bool, rng: RandomNumberGenerator) -> String:
	var roll: float = rng.randf()
	var killed: float = EconomyBalance.BATTLE_KILLED * (1.0 - float(cohort["armour"])) * float(cohort["temper"]["killed"]) * (EconomyBalance.BATTLE_KILLED_BROKEN if broke else 1.0)
	if roll < killed:
		return "killed"
	if roll < killed + EconomyBalance.BATTLE_SEVERE:
		return "severe"
	return "light" if roll < killed + EconomyBalance.BATTLE_SEVERE + EconomyBalance.BATTLE_LIGHT else "battered"

static func name_fighter(grown_child: bool) -> String:
	return "a grown child" if grown_child else "a parent"

static func remember(city: City, household: Household, won: bool, fate: String, foe: String = "the bandits", defensive: bool = true) -> void:
	if not city.social.enabled:
		return
	var cost: int = 2 if fate == "killed" else (1 if fate == "severe" or fate == "light" else 0)
	var text: String = "It stood against %s and %s" % [foe, "held" if won else "was beaten"]
	if fate == "killed":
		text += ", and lost one of its own"
	HouseholdMemory.experience(city, household, "battle", text, null, {"won": won, "cost": cost, "defensive": defensive, "fair": 1, "major": fate == "killed" or fate == "severe"})

# One adult dies for good.
static func kill(city: City, household: Household, grown_child: bool, how: String) -> void:
	# The last of a family may have died of another wound the same day.
	if not city.households.has(household):
		return
	if grown_child and household.adult_children > 0:
		household.adult_children -= 1
	else:
		household.working_adults = maxi(0, household.working_adults - 1)
		if household.working_adults <= 0 and household.adult_children > 0:
			household.adult_children -= 1
			household.working_adults = 1
	household.total_population = household.working_adults + household.get_total_child_count()
	household.update_labor_capacity()
	household.recalculate_succession_pressure()
	city.defense.killed += 1
	var whom: String = name_fighter(grown_child)
	city.log_household_lifecycle_event(0, household.id, "BattleDeath", "who=%s how=%s" % [whom.replace(" ", "_"), how.replace(" ", "_")])
	city.settlement.record("battle_death_%d_%d" % [household.id, city.construction.day], "%s of %s was %s" % [whom.left(1).to_upper() + whom.substr(1), city.get_household_label(household.id), how])
	if household.working_adults <= 0:
		city.end_household(household, "battle")

# Away for a time, by this many days: at war for the nation, or on a march (Household.wounds, "serving"), so the
# family is short its fighter as it would be of a wounded one.
static func send_away(household: Household, days: int) -> void:
	household.wounds.append({"days": days, "severe": false, "grown_child": sends_grown_child(household), "serving": true})

static func is_away(household: Household) -> bool:
	return household.wounds.any(func(wound: Dictionary) -> bool: return bool(wound.get("serving", false)))

static func call_home(household: Household) -> void:
	household.wounds = household.wounds.filter(func(wound: Dictionary) -> bool: return not bool(wound.get("serving", false)))

# Each day the wounded mend.
static func advance_day(city: City) -> void:
	var died: Array[Dictionary] = []
	for household: Household in city.households:
		if household.wounds.is_empty():
			continue
		var still: Array = []
		for wound: Dictionary in household.wounds:
			wound["days"] = int(wound["days"]) - 1
			if bool(wound["severe"]) and int(wound["days"]) == EconomyBalance.WOUND_SEVERE_DAYS / 2 and dies_of_wound(city, household):
				died.append({"household": household, "grown_child": bool(wound["grown_child"])})
			elif int(wound["days"]) > 0:
				still.append(wound)
		household.wounds = still
	for death: Dictionary in died:
		kill(city, death["household"], death["grown_child"], "lost to old wounds in a hard season")
	if not died.is_empty():
		city.update_worker_counts()

static func dies_of_wound(city: City, household: Household) -> bool:
	if not HouseholdMortality.is_on(city) or (household.severe_hunger_months <= 0 and household.severe_cold_months <= 0):
		return false
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, household.id, city.construction.day, "wound"])
	return rng.randf() < EconomyBalance.WOUND_DEATH_CHANCE

# "1 wounded, back at work in about 18 days"; "" when none is.
static func describe(household: Household) -> String:
	var away: Array = household.wounds.filter(func(wound: Dictionary) -> bool: return bool(wound.get("serving", false)))
	var hurt: Array = household.wounds.filter(func(wound: Dictionary) -> bool: return not bool(wound.get("serving", false)) and not bool(wound.get("keeper", false)))
	if hurt.is_empty() and away.is_empty() and TownHalls.is_keeping(household):
		return "one keeps a hall for the town"
	if hurt.is_empty():
		return "" if away.is_empty() else "%d away in service, back in about %d days" % [away.size(), int(away[0]["days"])]
	var days: int = hurt.reduce(func(longest: int, wound: Dictionary) -> int: return maxi(longest, int(wound["days"])), 0)
	return ("%d ill, well in about %d days" if hurt.all(func(wound: Dictionary) -> bool: return bool(wound.get("ill", false))) else "%d wounded or ill, well in about %d days" if WayOfLife.is_ill(household) else "%d wounded, healed in about %d days") % [hurt.size(), days]
