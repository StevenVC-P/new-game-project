extends SceneTree

# Raids fought out by cohort (TownBattle, WarWounds; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M1): the
# roles and soft counters, the five phases, who takes up what, the wounded and the killed, what families
# make of it, the report, and saves. Off, a raid is what it was.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")

const TRIES: int = 300

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_tables", "test_soft_counters", "test_a_seed_fights_one_battle", "test_numbers_arms_and_posts_tell", "test_who_takes_up_what", "test_off_is_the_old_raid", "test_undefended", "test_a_fight_costs_arms", "test_the_wounded_mend", "test_bad_wounds_in_hard_times", "test_the_killed", "test_lessons", "test_the_report", "test_saves", "test_older_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town battle validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town battle validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true, lines: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	TradeTest.lay_road_north(city)
	city.social.set_enabled(true)
	if lines:
		ProductLines.turn_on(city)
		for good: String in EconomyBalance.LINE_ARMS:
			city.resources[good] = 0
	city.defense.battles = on
	return city

func add_post(city: City) -> void:
	city.add_building(Building.new(-1, Building.BUILDING_WATCH_POST, Vector2i(30, 20), Vector2i.ONE), city.households[0])

func band(city: City, strength: int, call_up: bool = true) -> void:
	city.defense.raid_day = city.construction.day + 5
	city.defense.raid_strength = strength
	if call_up:
		city.defense.call_militia()

func side(role: String, number: int, kit: Array[String] = []) -> Dictionary:
	var fighters: Array[Dictionary] = []
	for _one in range(number):
		fighters.append(TownBattle.make_fighter(role, kit))
	return TownBattle.make_side(fighters, 1.0, 0.5, 1000)

func test_the_tables() -> bool:
	var tags: Dictionary = {"": true, TownBattle.SHIELDED: true}
	for role: String in EconomyBalance.BATTLE_ROLES:
		for stat: String in TownBattle.STATS + (["name", "tags"] as Array[String]):
			_check((EconomyBalance.BATTLE_ROLES[role] as Dictionary).has(stat), "%s has %s" % [role, stat])
		for stat: String in ["def_melee", "def_ranged", "def_charge"]:
			_check(float(EconomyBalance.BATTLE_ROLES[role][stat]) > 0.0, "%s has some %s" % [role, stat])
		for tag: String in EconomyBalance.BATTLE_ROLES[role]["tags"]:
			tags[tag] = true
	for good: String in EconomyBalance.LINE_ARMS:
		_check(good == TownArms.ARROWS or EconomyBalance.LINE_ARMS[good]["kind"] == TownArms.MOUNT or EconomyBalance.BATTLE_ARM_ROLES.has(good) or EconomyBalance.BATTLE_KIT.has(good), "%s has a place in a fight" % good)
	for counter: Dictionary in EconomyBalance.BATTLE_COUNTERS:
		_check(tags.has(counter["by"]) and tags.has(counter["on"]), "a counter names known tags: %s" % counter)
		_check(float(counter["factor"]) >= 0.65 and float(counter["factor"]) <= 1.35, "and is soft")
	for strength in range(1, EconomyBalance.BANDIT_MAX_STRENGTH + 1):
		_check(TownBattle.count(TownBattle.make_band(strength)) == strength, "a band of %d is %d" % [strength, strength])
	return true

func test_soft_counters() -> bool:
	var spears: Dictionary = side("spear_levy", 4)["cohorts"][0]
	var riders: Dictionary = side("heavy_horse", 4)["cohorts"][0]
	var foot: Dictionary = side("footmen", 4)["cohorts"][0]
	var bows: Dictionary = side("archers", 4)["cohorts"][0]
	var shielded: Dictionary = side("footmen", 4, ["shields"])["cohorts"][0]
	_check(TownBattle.get_factor("charge", riders, spears, "open") < TownBattle.get_factor("charge", riders, foot, "open"), "spears brace against riders")
	_check(TownBattle.get_factor("melee", riders, foot, "woods") < TownBattle.get_factor("melee", riders, foot, "open"), "riders are poor in the woods")
	_check(TownBattle.get_factor("volley", bows, shielded, "open") < TownBattle.get_factor("volley", bows, foot, "open"), "shields blunt a volley")
	for phase: String in ["volley", "charge", "melee"]:
		for ground: String in EconomyBalance.BATTLE_GROUND:
			for by: Dictionary in [spears, riders, foot, bows, shielded]:
				for on: Dictionary in [spears, riders, foot, bows, shielded]:
					var factor: float = TownBattle.get_factor(phase, by, on, ground)
					_check(factor >= EconomyBalance.BATTLE_COUNTER_CAP[0] and factor <= EconomyBalance.BATTLE_COUNTER_CAP[1], "no matchup decides a fight alone")
	return true

func rng(value: int) -> RandomNumberGenerator:
	var generator: RandomNumberGenerator = RandomNumberGenerator.new()
	generator.seed = hash(value)
	return generator

func test_a_seed_fights_one_battle() -> bool:
	var seen: Dictionary = {}
	for value in range(20):
		var fights: Array[String] = []
		for _twice in range(2):
			var attackers: Dictionary = TownBattle.make_band(5)
			var defenders: Dictionary = side("spear_levy", 4)
			var outcome: Dictionary = TownBattle.fight(attackers, defenders, 1, "open", rng(value))
			fights.append(var_to_str([outcome, attackers, defenders]))
			for each: Dictionary in [attackers, defenders]:
				for cohort: Dictionary in each["cohorts"]:
					_check(float(cohort["standing"]) >= 0.0 and float(cohort["standing"]) <= float(cohort["count"]), "no more fall than came")
		_check(fights[0] == fights[1], "the same seed fights the same battle")
		seen[fights[0]] = true
	_check(seen.size() > 10, "and another seed another")
	return true

# How often a town's guard holds against a band.
func hold(posts: int, militia: int, kit: Array[String], role: String, strength: int) -> float:
	var held: int = 0
	for value in range(TRIES):
		var fighters: Array[Dictionary] = []
		for _post in range(posts):
			fighters.append(TownBattle.make_fighter("spear_levy" if role == "hearth_levy" else role, kit, -1, EconomyBalance.BATTLE_KEEPER_SKILL))
		for _family in range(militia):
			fighters.append(TownBattle.make_fighter(role, kit))
		var defenders: Dictionary = TownBattle.make_side(fighters, EconomyBalance.BATTLE_HOME_DEFENCE, EconomyBalance.BATTLE_HOME_BREAKS, 0)
		if bool(TownBattle.fight(TownBattle.make_band(strength), defenders, posts, "open", rng(value * 7 + strength))["won"]):
			held += 1
	return float(held) / float(TRIES)

func test_numbers_arms_and_posts_tell() -> bool:
	var table: Dictionary = {}
	for guard: Array in [["bare militia", 0, 3, [], "hearth_levy"], ["one post", 1, 0, [], "hearth_levy"], ["post and militia", 1, 3, [], "hearth_levy"], ["spears and shields", 0, 3, ["shields"], "spear_levy"], ["swords, mail, shields", 0, 3, ["mail", "helmets", "shields"], "footmen"]]:
		var kit: Array[String] = []
		kit.assign(guard[3])
		var row: Array[float] = []
		for strength in range(1, EconomyBalance.BANDIT_MAX_STRENGTH + 1):
			row.append(hold(guard[1], guard[2], kit, guard[4], strength))
		table[guard[0]] = row
		print("[BATTLE] %s holds against a band of 1-5: %s" % [guard[0], ", ".join(row.map(func(share: float) -> String: return "%d%%" % roundi(share * 100.0)))])
		for index in range(1, row.size()):
			_check(row[index] <= row[index - 1] + 0.05, "a bigger band is no easier: %s" % [row])
	_check(float(table["bare militia"][0]) > 0.9 and float(table["bare militia"][4]) < 0.3, "bare hands beat one raider, not five")
	# The guard shown before a raid (a militia family 1, a post 2) is an even match or better at its number.
	_check(float(table["bare militia"][2]) >= 0.5 and float(table["post and militia"][4]) >= 0.5, "the guard shown is honest")
	_check(float(table["one post"][1]) > 0.5, "a post holds against two, as its guard says")
	_check(float(table["post and militia"][3]) > 0.1 + float(table["bare militia"][3]), "a post strengthens the militia")
	_check(float(table["spears and shields"][3]) > float(table["bare militia"][3]) and float(table["swords, mail, shields"][4]) > float(table["spears and shields"][4]), "arms tell")
	return true

func roles_of(city: City) -> Dictionary:
	var roles: Dictionary = {}
	for cohort: Dictionary in TownBattle.make_defenders(city)["cohorts"]:
		roles[cohort["role"]] = int(roles.get(cohort["role"], 0)) + int(cohort["count"])
	return roles

func test_who_takes_up_what() -> bool:
	var city: City = town()
	add_post(city)
	band(city, 3)
	_check(roles_of(city) == {"spear_levy": 1, "hearth_levy": 3}, "a bare town: the post's spear and farm tools: %s" % roles_of(city))
	city.resources["weapons"] = 2
	city.resources["bows"] = 4
	_check(roles_of(city) == {"footmen": 2, "hearth_levy": 2}, "bows are left at home without arrows: %s" % roles_of(city))
	_check(TownBattle.make_defenders(city)["idle_bows"] == true, "and it is noticed")
	city.resources["arrows"] = 100
	_check(roles_of(city) == {"footmen": 2, "archers": 2}, "with them, half shoot: %s" % roles_of(city))
	city.resources["ballistas"] = 1
	_check(roles_of(city) == {"engine_crew": 1, "footmen": 1, "archers": 2}, "the post mans its engine: %s" % roles_of(city))
	city.resources["plate_armour"] = 1
	var heavy: Array = (TownBattle.make_defenders(city)["cohorts"] as Array).filter(func(cohort: Dictionary) -> bool: return cohort["kit"] == "heavy")
	_check(heavy.size() == 1 and int(heavy[0]["count"]) == 1, "one suit of plate makes one heavy fighter")
	var plain: City = town(true, false)
	band(plain, 3)
	_check(roles_of(plain) == {"hearth_levy": 3}, "without the product lines the militia comes with farm tools: %s" % roles_of(plain))
	return true

func test_off_is_the_old_raid() -> bool:
	var city: City = town(false)
	_check(not TownDefense.new(city).battles and not TownBattle.is_on(city), "battles are off by default")
	city.resources["food"] = 1000
	city.resources["wood"] = 200
	band(city, 5)
	city.defense.resolve_raid()
	_check(city.defense.battle_reports.is_empty() and city.defense.killed + city.defense.wounded == 0, "no battle is fought")
	_check(int(city.resources["wood"]) == 200 - int(200.0 * EconomyBalance.RAID_TAKE_SHARE * 0.4), "and the band takes what it did: %d wood left" % int(city.resources["wood"]))
	return true

func test_undefended() -> bool:
	var city: City = town(true, false)
	city.resources["food"] = 1000
	city.resources["tools"] = 100
	city.resources["wood"] = 200
	band(city, 3, false)
	city.defense.resolve_raid()
	_check(int(city.resources["food"]) == 700 and int(city.resources["tools"]) == 70 and int(city.resources["wood"]) == 140, "a band no one meets takes its share, as before")
	_check(city.defense.killed + city.defense.wounded == 0 and city.defense.raids == 1 and city.defense.raids_driven_off == 0, "and hurts no one")
	city.resources["food"] = 100000
	band(city, 3, false)
	city.defense.resolve_raid()
	var haul: int = (city.defense.battle_reports.back()["loot"] as Dictionary).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	_check(haul > 300 and haul <= 390, "but no more than three can carry: %d" % haul)
	city.resources["food_consumption_rate"] = 20
	city.resources["food"] = 650
	band(city, 5, false)
	city.defense.resolve_raid()
	_check(int(city.resources["food"]) >= 600, "and never the last month of food")
	return true

func test_a_fight_costs_arms() -> bool:
	var city: City = town()
	for good: String in ["weapons", "bows", "shields"]:
		city.resources[good] = 20
	city.resources["arrows"] = 1000
	var shot: int = 0
	var broken: int = 0
	for _fight in range(6):
		for household: Household in city.households:
			household.wounds = []
		band(city, 3)
		city.defense.resolve_raid()
		var report: Dictionary = city.defense.battle_reports.back()
		shot += int(report["arrows"])
		broken += int((report["broken"] as Dictionary).get("shields", 0))
	_check(shot > 0 and int(city.resources["arrows"]) == 1000 - shot, "the arrows the report counts left the store")
	_check(broken > 0 and int(city.resources["shields"]) == 20 - broken, "and so did the broken shields: %d" % broken)
	_check(city.defense.battle_reports.size() == EconomyBalance.BATTLE_REPORTS_KEPT, "only the last reports are kept")
	return true

func test_the_wounded_mend() -> bool:
	var city: City = town()
	var household: Household = city.households[1]
	household.working_adults = 2
	var whole: float = city.get_family_labor_factor(household)
	var people: int = household.total_population
	household.wounds = [{"days": 3, "severe": false, "grown_child": false}]
	_check(is_equal_approx(city.get_family_labor_factor(household), whole / 2.0), "with one of two wounded a family does half the work")
	_check(household.total_population == people and household.working_adults == 2, "and still eats for all")
	for _day in range(2):
		WarWounds.advance_day(city)
	_check(household.wounds.size() == 1, "not yet healed")
	WarWounds.advance_day(city)
	_check(household.wounds.is_empty() and is_equal_approx(city.get_family_labor_factor(household), whole), "healed, and back at work")
	household.wounds = [{"days": 9, "severe": false, "grown_child": false}, {"days": 9, "severe": false, "grown_child": false}]
	_check(household.is_laid_up(), "both wounded: laid up")
	band(city, 3)
	_check(not city.defense.called_household_ids.has(household.id), "and not called up")
	add_post(city)
	_check(city.defense.get_watch_posts_kept() == 1, "a post is kept")
	city.households[0].wounds = household.wounds.duplicate(true)
	_check(city.defense.get_watch_posts_kept() == 0, "but not by a family laid up")
	return true

func test_bad_wounds_in_hard_times() -> bool:
	var deaths: Dictionary = {}
	for hard: bool in [false, true]:
		deaths[hard] = 0
		for value in range(60):
			var city: City = ConstructionTest.make_city()
			city.founding_seed = value
			var household: Household = city.households[1]
			household.severe_hunger_months = 1 if hard else 0
			household.wounds = [{"days": EconomyBalance.WOUND_SEVERE_DAYS, "severe": true, "grown_child": false}]
			for _day in range(EconomyBalance.WOUND_SEVERE_DAYS):
				WarWounds.advance_day(city)
			deaths[hard] = int(deaths[hard]) + city.defense.killed
			_check(household.wounds.is_empty(), "every wound ends")
	_check(int(deaths[false]) == 0, "a fed family's wounded live")
	_check(int(deaths[true]) > 5 and int(deaths[true]) < 35, "some of a starving one's don't: %d of 60" % int(deaths[true]))
	return true

func test_the_killed() -> bool:
	var city: City = town()
	var household: Household = city.households[1]
	household.working_adults = 2
	household.young_children = 1
	household.older_children = 0
	household.adult_children = 0
	household.total_population = 3
	WarWounds.kill(city, household, false, "killed")
	_check(household.working_adults == 1 and household.total_population == 2 and city.households.has(household), "a family loses an adult and goes on")
	_check(WarWounds.risks_orphans(household), "and its children have only one parent now")
	household.adult_children = 1
	household.total_population = 3
	_check(WarWounds.sends_grown_child(household), "a grown child goes in the last parent's place")
	WarWounds.kill(city, household, false, "killed")
	_check(household.working_adults == 1 and household.adult_children == 0 and city.households.has(household), "a grown child takes over the home")
	WarWounds.kill(city, household, false, "killed")
	_check(not city.households.has(household), "with no adult left the family ends")
	_check(city.households_ended_by_hardship == 0 and city.hardship_deaths.is_empty() and city.defense.killed == 3, "counted as war's doing, not hunger's")
	return true

func test_lessons() -> bool:
	var city: City = town()
	var drawn: Dictionary = {}
	for value: String in ["defenders", "peaceable", "omen_watchers"]:
		var household: Household = city.households[drawn.size()]
		household.values = {}
		household.personality = {}
		household.value_strengths = {value: 3}
		household.value_evidence = {}
		household.memories = []
		WarWounds.remember(city, household, false, "killed")
		_check(household.memories.size() == 1 and household.memories[0]["kind"] == "battle" and float(household.memories[0]["weight"]) == 2.0, "a loss is a weighty memory")
		_check(float(household.value_evidence.get(value, 0.0)) > 0.0, "%s families read it their own way: %s" % [value, household.value_evidence])
		drawn[value] = household.memories[0]["lessons"][0]
	_check(drawn["peaceable"] != drawn["defenders"] and drawn["omen_watchers"] != drawn["defenders"], "one battle, several lessons: %s" % drawn)
	return true

func test_the_report() -> bool:
	var city: City = town()
	add_post(city)
	city.resources["spears"] = 4
	city.resources["bows"] = 2
	city.resources["arrows"] = 60
	var hurt: int = 0
	var people: int = city.get_total_population()
	for day in range(12):
		city.construction.day = 400 + day * 90
		for household: Household in city.households:
			household.wounds = []
		var killed: int = city.defense.killed
		var wounded: int = city.defense.wounded
		band(city, 5)
		city.defense.resolve_raid()
		var report: Dictionary = city.defense.battle_reports.back()
		var named: int = 0
		for row: Dictionary in report["town"]:
			named += int(row["killed"]) + int(row["wounded"])
			_check(int(row["killed"]) + int(row["wounded"]) + int(row["battered"]) + int(row["routed"]) <= int(row["sent"]), "a cohort's fates add up: %s" % row)
		_check(named == city.defense.killed - killed + city.defense.wounded - wounded and (report["hurt"] as Array).size() == named, "each killed or wounded is some family's")
		_check((report["why"] as Array).size() >= 1 and (report["why"] as Array).size() <= 4, "it says what turned it")
		hurt += named
		if day < 2:
			print("[BATTLE] %s\n  %s" % [TownBattle.get_headline(report), "\n  ".join(TownBattle.get_lines(report))])
	_check(hurt > 0 and city.get_total_population() <= people, "battles hurt someone")
	_check(str(SidebarOverviewPage.get_attention(city)).contains("On %s the band had" % EconomyBalance.BATTLE_GROUND[TownBattle.get_ground(city)]["name"]), "the Overview shows the last fight")
	city.construction.day += EconomyBalance.BATTLE_CARD_DAYS + 1
	_check(not str(SidebarOverviewPage.get_attention(city)).contains("the band had"), "for a month")
	band(city, 3)
	_check(str(SidebarOverviewPage.get_attention(city)).contains("wounded or killed"), "and warns before the next")
	return true

# Saved with a band on the road, the militia out and a family wounded, the two towns fight the same battle
# and live the same months after it.
func test_saves() -> bool:
	var city: City = town()
	add_post(city)
	city.resources["spears"] = 3
	city.resources["bows"] = 2
	city.resources["arrows"] = 60
	band(city, 5)
	city.defense.resolve_raid()
	city.households[4].wounds = [{"days": 40, "severe": true, "grown_child": false}]
	band(city, 5)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(restored.defense.battles and restored.defense.battle_reports.size() == 1 and restored.households[4].wounds.size() == 1, "the switch, the reports and the wounds come back")
	for _day in range(90):
		for one: City in [city, restored]:
			one.tick()
	_check(city.defense.raids == 2 and city.defense.battle_reports.size() == 2, "the band came after the save")
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
	return true

func test_older_saves() -> bool:
	var data: Dictionary = GameState.capture_city(town(false))
	for key: String in ["battles", "battle_reports", "wounded", "killed"]:
		(data["defense"] as Dictionary).erase(key)
	for household: Dictionary in data["households"]:
		household.erase("wounds")
	var city: City = GameState.restore_city(data)
	_check(not TownBattle.is_on(city) and city.defense.battle_reports.is_empty() and city.households.all(func(h: Household) -> bool: return h.wounds.is_empty()), "an older save loads with battles off and no one wounded")
	for _day in range(5):
		city.tick()
	return true
