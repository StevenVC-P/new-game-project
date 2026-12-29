class_name TownMarch
extends RefCounted

# Marching out (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M5a; only where raids are fought out). A band that
# raids the town has a camp some days off, and what it stole is there. While the camp stands it grows, and
# bands come oftener. The town may leave it be, send a scout to learn how strong it is, or send a company
# to break it and bring the goods home.
#
# A march costs what a real one would: the fighters' work for all the days there and back, food from the
# community's store, arms, and lives. Meanwhile the town is guarded by whoever stayed. They fight away from
# home, on ground the raiders chose, which some families like better than others (WarCulture, "away").
#
# Kept in TownDefense as plain values: "camp" ({kind, strength, days, ground, loot, scouted, since}, {} for
# none), "march" ({kind "scout" or a company, ids, day}: the day it arrives, {} for none) and "quiet_until".

const SCOUT: String = "scout"

static func is_camp(city: City) -> bool:
	return TownBattle.is_on(city) and not city.defense.camp.is_empty()

static func is_out(city: City) -> bool:
	return not city.defense.march.is_empty()

static func make_rng(city: City, salt: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), city.construction.day, salt])
	return rng

# --- The camp -----------------------------------------------------------------------------------------------

# After a raid: those still on their feet go back to camp with what they took. Enemy soldiers go home instead.
static func settle_band(city: City, report: Dictionary) -> void:
	var left: int = int(report["strength"]) - (report["band"] as Array).reduce(func(total: int, row: Dictionary) -> int: return total + int(row["fallen"]), 0)
	if report["kind"] == "enemy" or report["kind"] == TownFront.ARMY or (left <= 0 and city.defense.camp.is_empty()):
		return
	if city.defense.camp.is_empty():
		var rng: RandomNumberGenerator = make_rng(city, "camp")
		city.defense.camp = {"kind": report["kind"], "strength": left, "days": rng.randi_range(EconomyBalance.CAMP_DAYS[0], EconomyBalance.CAMP_DAYS[1]), "ground": ["woods", "hills", "open"][rng.randi_range(0, 2)], "loot": {}, "scouted": false, "since": city.construction.day}
	else:
		city.defense.camp["strength"] = maxi(1, maxi(left, int(city.defense.camp["strength"]) - (int(report["strength"]) - left)))
	var loot: Dictionary = city.defense.camp["loot"]
	for good: String in report["loot"]:
		loot[good] = int(loot.get(good, 0)) + int(report["loot"][good])

# How much oftener, or less often, bands come for the camp that stands or the one that was burned.
static func get_pull(city: City) -> float:
	if is_camp(city):
		return EconomyBalance.CAMP_TEMPTS
	return EconomyBalance.CAMP_QUIET if city.construction.day < city.defense.quiet_until else 1.0

static func advance_day(city: City) -> void:
	if is_out(city) and city.construction.day >= int(city.defense.march["day"]):
		arrive(city)
	if is_camp(city) and not is_out(city) and (city.construction.day - int(city.defense.camp["since"])) % EconomyBalance.MILITARY_SEASON_DAYS == EconomyBalance.MILITARY_SEASON_DAYS - 1:
		city.defense.camp["strength"] = maxi(int(city.defense.camp["strength"]), mini(mini(EconomyBalance.CAMP_MOST, city.defense.get_most_raiders() + EconomyBalance.CAMP_OVER_BAND), int(city.defense.camp["strength"]) + 1))
		city.defense.camp["scouted"] = false

# --- Setting out --------------------------------------------------------------------------------------------

# Who would go: the militia's own order, from families that can spare someone. A scout is the best at the bow
# or in the saddle.
static func choose(city: City, kind: String) -> Array[int]:
	var keepers: Array[int] = city.defense.get_keepers()
	var able: Array[Household] = city.households.filter(func(household: Household) -> bool: return not keepers.has(household.id) and not city.defense.is_called_up(household.id) and not WarWounds.is_away(household) and not WarWounds.risks_orphans(household) and household.get_fit_adults() + household.adult_children >= 2)
	var ranks: Dictionary = {}
	for household: Household in able:
		var rank: float = float(city.defense.militia_rank(household))
		if kind == SCOUT:
			rank = maxf(MilitarySkill.get_level(city, household, MilitarySkill.ARCHERY), MilitarySkill.get_level(city, household, MilitarySkill.RIDING)) + (0.5 if HouseholdCharacter.get_strength(household, "road") + HouseholdCharacter.get_strength(household, "forest") > 0 else 0.0)
		ranks[household.id] = [-rank, household.id]
	var ids: Array[int] = []
	ids.assign(ranks.keys())
	ids.sort_custom(func(a: int, b: int) -> bool: return ranks[a] < ranks[b])
	return ids.slice(0, 1 if kind == SCOUT else int(EconomyBalance.MARCH_COMPANIES[kind]))

# Days there: one longer when no one knows the way, one shorter for riders all, or people of the road.
static func get_days(city: City, ids: Array[int]) -> int:
	var days: int = int(city.defense.camp["days"]) + (0 if bool(city.defense.camp["scouted"]) else EconomyBalance.MARCH_LOST_DAYS)
	var swift: int = ids.filter(func(id: int) -> bool: return HouseholdCharacter.get_strength(city.get_household_by_id(id), "road") > 0).size()
	var riders: int = TownBattle.assign(city, [], ids).filter(func(fighter: Dictionary) -> bool: return str(fighter["role"]).ends_with("_horse")).size()
	return maxi(1, days - (1 if not ids.is_empty() and (riders == ids.size() or swift * 2 >= ids.size()) else 0))

static func get_food(city: City, ids: Array[int]) -> int:
	return ids.size() * get_days(city, ids) * 2 * EconomyBalance.MARCH_FOOD

# Why they can't set out, "" when they can.
static func get_bar(city: City, kind: String) -> String:
	if not is_camp(city) or is_out(city):
		return "There is no camp to march on." if not is_out(city) else "The town's fighters are already out."
	if city.households.any(func(household: Household) -> bool: return WarWounds.is_away(household) and not is_serving(city, household.id)):
		return "The last who went out are not home yet."
	if city.defense.is_band_coming():
		return "A band is on the road: every hand is wanted here."
	var ids: Array[int] = choose(city, kind)
	if ids.size() < (1 if kind == SCOUT else 2):
		return "Too few families can spare anyone."
	if kind != SCOUT and TownLedger.get_community(city, "food") < get_food(city, ids):
		return "The community has too little food for the road: %d needed." % get_food(city, ids)
	return ""

# Away at the nation's war (NationArms) or as its envoy (ForeignAffairs), not on the town's own march.
static func is_serving(city: City, household_id: int) -> bool:
	return (city.nation.get("serving", []) as Array).any(func(one: Dictionary) -> bool: return int(one["household_id"]) == household_id) or int((city.defense.front.get("abroad", {}) as Dictionary).get("family", -1)) == household_id

static func set_out(city: City, kind: String) -> bool:
	if (kind != SCOUT and not EconomyBalance.MARCH_COMPANIES.has(kind)) or get_bar(city, kind) != "":
		return false
	var ids: Array[int] = choose(city, kind)
	var days: int = 1 if kind == SCOUT else get_days(city, ids)
	if kind == SCOUT:
		days = maxi(1, EconomyBalance.MARCH_SCOUT_DAYS / 2)
	else:
		city.remove_resource("food", get_food(city, ids), "marched")
	for id: int in ids:
		WarWounds.send_away(city.get_household_by_id(id), days * 2)
	city.defense.march = {"kind": kind, "ids": ids, "day": city.construction.day + days, "days": days}
	city.update_worker_counts()
	return true

# --- At the camp --------------------------------------------------------------------------------------------

static func arrive(city: City) -> void:
	var march: Dictionary = city.defense.march
	city.defense.march = {}
	if not is_camp(city):
		return
	if march["kind"] == SCOUT:
		city.defense.camp["scouted"] = true
		city.defense.last_raid_text = "A scout found the camp: %s" % describe_camp(city)
		return
	attack(city, march)

# The company as a side of attackers, and the camp as defenders of their own ground.
static func make_company(city: City, ids: Array[int], paid: bool) -> Dictionary:
	var company: Dictionary = TownBattle.make_guard(city, ids, paid, true)
	company["defence"] = 1.0 if bool(city.defense.camp["scouted"]) else EconomyBalance.MARCH_SURPRISE
	return company

static func make_camp(city: City) -> Dictionary:
	var side: Dictionary = TownBattle.make_band(int(city.defense.camp["strength"]), str(city.defense.camp["kind"]))
	side["defence"] = EconomyBalance.CAMP_DEFENCE
	return side

static func attack(city: City, march: Dictionary) -> void:
	var defense: TownDefense = city.defense
	var ids: Array[int] = []
	var adults: Dictionary = {}
	for id: int in march["ids"]:
		var household: Household = city.get_household_by_id(id)
		if household != null:
			ids.append(id)
			# There, not away, while the fight's dead and wounded are given back.
			WarWounds.call_home(household)
			adults[id] = household.working_adults + household.adult_children
	if ids.is_empty():
		return
	var rng: RandomNumberGenerator = make_rng(city, "march")
	var paid: bool = WarCulture.pay(city, ids, EconomyBalance.WAR_PAY_FIGHT)
	var company: Dictionary = make_company(city, ids, paid)
	var raiders: Dictionary = make_camp(city)
	var strength: int = int(defense.camp["strength"])
	var won: bool = not bool(TownBattle.fight(company, raiders, 0, defense.camp["ground"], rng)["won"])
	var report: Dictionary = {"day": city.construction.day, "strength": strength, "sent": ids.size(), "ground": defense.camp["ground"], "posts": 0, "cover_held": false, "won": won, "why": tell(company, raiders, won, bool(defense.camp["scouted"])), "town": [], "band": [], "arrows": int(company["arrows_spent"]), "broken": {}, "loot": {}, "hurt": [], "kind": defense.camp["kind"], "paid": paid, "culture": company["told"], "march": true}
	var fallen: int = 0
	for cohort: Dictionary in raiders["cohorts"]:
		var lost: int = TownBattle.count_fallen(cohort, rng)
		fallen += lost
		(report["band"] as Array).append({"name": TownBattle.name_cohort(cohort), "sent": int(cohort["count"]), "fallen": lost})
	report["broken"] = TownArms.lose_in_fight(city, company["carried"], int(company["arrows_spent"]), EconomyBalance.ARMS_LOST_A_FIGHT * TownBattle.get_temper(company, "gear"))
	FightingTradition.review(city, company["shown"], false)
	HouseInfluence.after_fight(city, ids, won)
	if won:
		take_camp(city, report)
	else:
		defense.camp["strength"] = maxi(1, strength - fallen)
	WarWounds.bring_home(city, company["cohorts"], report, not won, rng)
	for id: int in ids:
		# The living still have the road home before them.
		var household: Household = city.get_household_by_id(id)
		if household != null and household.working_adults + household.adult_children >= int(adults[id]):
			WarWounds.send_away(household, int(march["days"]))
	defense.add_report(report)
	city.update_worker_counts()

# The camp is burned. What it held comes home to the community, and its hoard with it.
static func take_camp(city: City, report: Dictionary) -> void:
	var loot: Dictionary = (city.defense.camp["loot"] as Dictionary).duplicate()
	var hoard: int = int(EconomyBalance.CAMP_HOARD * float(report["strength"]) / TownCompact.get_value("tools") * TownCompact.get_value("food"))
	if hoard > 0:
		loot["tools"] = int(loot.get("tools", 0)) + hoard
	for good: String in loot:
		city.add_resource(good, int(loot[good]), "won_back")
	report["loot"] = loot
	city.defense.camp = {}
	city.defense.quiet_until = city.construction.day + EconomyBalance.CAMP_QUIET_DAYS
	for household: Household in city.households:
		household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
	city.settlement.record("camp_burned_%d" % city.construction.day, "The town's fighters burned the raiders' camp")

static func tell(company: Dictionary, raiders: Dictionary, won: bool, scouted: bool) -> Array[String]:
	var lines: Array[String] = []
	if not scouted:
		lines.append("No one had scouted the camp, and it was not where or what they thought.")
	if TownBattle.count(raiders) >= TownBattle.count(company) * 2:
		lines.append("The raiders had far greater numbers.")
	var lost: int = roundi(TownBattle.get_lost_share(raiders if won else company) * 100.0)
	lines.append(("The raiders broke after losing about %d%% of their number." if won else "The company fell back after losing about %d%% of its number.") % lost)
	return lines

# --- For the player ----------------------------------------------------------------------------------------

static func describe_camp(city: City) -> String:
	var camp: Dictionary = city.defense.camp
	if bool(camp["scouted"]):
		return "%d %s, %d day%s off, on %s." % [camp["strength"], EconomyBalance.BATTLE_BANDS[camp["kind"]]["name"], camp["days"], "" if int(camp["days"]) == 1 else "s", EconomyBalance.BATTLE_GROUND[camp["ground"]]["name"]]
	return "%s, somewhere within a few days' walk." % ("A handful of raiders" if int(camp["strength"]) <= 3 else "A good many raiders")

const FORECAST: String = "march_forecast"

# How often a company would win, 0-1 (as TownBattle.get_forecast).
static func get_forecast(city: City, ids: Array[int]) -> float:
	var key: Array = [city.get_instance_id(), city.construction.day, ids.size(), city.defense.camp.duplicate(true), TownArms.get_held(city) if ProductLines.is_on(city) else {}, city.defense.pays]
	var known: Dictionary = city._notes.get_or_add(FORECAST, {})
	if known.get(ids.size(), {}).get("key", []) == key:
		return float(known[ids.size()]["odds"])
	var company: Dictionary = make_company(city, ids, city.defense.pays and NationCoin.is_on(city))
	var won: int = 0
	for index in range(EconomyBalance.BATTLE_FORECAST):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([index, "forecast"])
		won += 0 if bool(TownBattle.fight(company.duplicate(true), make_camp(city), 0, city.defense.camp["ground"], rng)["won"]) else 1
	known[ids.size()] = {"key": key, "odds": float(won) / float(EconomyBalance.BATTLE_FORECAST)}
	return float(known[ids.size()]["odds"])

static func describe_odds(odds: float) -> String:
	return "would almost surely win" if odds >= 0.9 else ("would likely win" if odds >= 0.65 else ("could win or lose" if odds >= 0.35 else ("would likely lose" if odds >= 0.1 else "would almost surely lose")))

# The camp as a card's {"lines", "buttons"}; {} when there is nothing to say.
static func get_card(city: City) -> Dictionary:
	if not is_camp(city):
		return {}
	var camp: Dictionary = city.defense.camp
	var lines: Array = [describe_camp(city)]
	if not (camp["loot"] as Dictionary).is_empty():
		lines.append("What they took is there: %s." % TownDefense.list_loot(camp["loot"]))
	var buttons: Array = []
	if is_out(city):
		var days: int = maxi(0, int(city.defense.march["day"]) - city.construction.day)
		lines.append("%s there in %d day%s." % ["A scout will be" if city.defense.march["kind"] == SCOUT else "The company will be", days, "" if days == 1 else "s"])
		return {"lines": lines, "buttons": buttons}
	lines.append("While it stands it grows each season, and bands come oftener.")
	if not bool(camp["scouted"]) and get_bar(city, SCOUT) == "":
		buttons.append({"text": "Send a scout", "action": {"action": "train", "march": SCOUT}})
	for kind: String in EconomyBalance.MARCH_COMPANIES:
		var ids: Array[int] = choose(city, kind)
		var bar: String = get_bar(city, kind)
		if bar != "":
			if not lines.has(bar):
				lines.append(bar)
			continue
		if kind == "host" and ids.size() <= int(EconomyBalance.MARCH_COMPANIES["company"]):
			continue
		# A town that has not looked doesn't know what it faces.
		lines.append("%d fighters: gone about %d days, %d food%s." % [ids.size(), get_days(city, ids) * 2, get_food(city, ids), "; they %s" % describe_odds(get_forecast(city, ids)) if bool(camp["scouted"]) else ""])
		buttons.append({"text": "March with %d" % ids.size(), "action": {"action": "train", "march": kind}})
	return {"lines": lines, "buttons": buttons}
