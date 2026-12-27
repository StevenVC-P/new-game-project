class_name QuarterTroubles
extends RefCounted

# What only size brings (docs/CITY_QUARTERS.md, Troubles; numbers in EconomyBalance, Quarters): fire and fever.
#
# Both come of how people live there. Fever comes of crowding, bad water, hunger and summer; it goes from quarter to
# quarter and into the old town. Fire comes of thatch and timber close together, in a dry season. Neither can be bought
# off. A town answers them with laws (TownLaws), and those cost somebody something.
#
# On a quarter: "burnt" ({day, homes, share} of its last fire), "fever" (months it has still to run), "dead" (of this fever), "shut" (its gates, while it lasts).

static func has_fever(quarter: Dictionary) -> bool:
	return int(quarter.get("fever", 0)) > 0

static func get_ill(city: City) -> Array:
	return TownQuarters.get_list(city).filter(has_fever)

# Nobody deals with a quarter behind shut gates, and no one moves there.
static func is_shut(city: City, quarter: Dictionary) -> bool:
	return has_fever(quarter) and (bool(quarter.get("shut", false)) or TownLaws.has_law(city, "shut_gates"))

static func get_hungry_share(quarter: Dictionary, families: int) -> float:
	var hungry: int = 0
	for livelihood: String in quarter["cohorts"]:
		if int(quarter["cohorts"][livelihood]["hungry"]) > 0:
			hungry += TownQuarters.count_families(quarter["cohorts"][livelihood])
	return float(hungry) / maxf(1.0, families)

static func get_fever_chance(city: City, quarter: Dictionary, families: int) -> float:
	var crowding: float = pow(float(families) / EconomyBalance.QUARTER_CROWDED, EconomyBalance.QUARTER_FEVER_POWER)
	var season: float = EconomyBalance.QUARTER_FEVER_SEASONS[city.get_season_index()]
	return EconomyBalance.QUARTER_FEVER * crowding * season * (1.0 + 2.0 * get_hungry_share(quarter, families)) * TownLaws.get_factor(city, "fever") * TownHalls.get_fever(city) * GreatWorks.get_factor(city, "fever", quarter["side"]) * TownStalls.get_fever(city)

static func get_fire_chance(city: City, quarter: Dictionary, families: int) -> float:
	var close: float = sqrt(float(quarter["homes"]) / EconomyBalance.QUARTER_CROWDED)
	var rung: float = 0.0
	for livelihood: String in quarter["cohorts"]:
		rung += float(quarter["cohorts"][livelihood]["rung"])
	# The better off roof their homes in tile and slate.
	var thatch: float = clampf(1.3 - 0.4 * rung / maxf(1.0, families), 0.5, 1.3)
	var dry: float = EconomyBalance.QUARTER_FIRE_SEASONS[city.get_season_index()]
	if TownWeather.is_on(city) and TownWeather.get_now(city) == TownWeather.DROUGHT:
		dry *= 2.0
	return EconomyBalance.QUARTER_FIRE * close * thatch * dry * TownLaws.get_factor(city, "fire")

# One quarter's month (QuarterLife.advance_quarter).
static func advance(city: City, quarter: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var families: int = int(TownQuarters.count_quarter(quarter)["families"])
	if families == 0:
		quarter["fever"] = 0
		return
	if has_fever(quarter):
		run_fever(city, quarter, rng, tale)
	elif rng.randf() < minf(0.6, get_fever_chance(city, quarter, families) + get_caught(city, quarter)):
		quarter["fever"] = rng.randi_range(EconomyBalance.QUARTER_FEVER_MONTHS[0], EconomyBalance.QUARTER_FEVER_MONTHS[1])
		quarter["dead"] = 0
		quarter["shut"] = false
		quarter["answered"] = false
		run_fever(city, quarter, rng, tale)
	if rng.randf() < minf(0.3, get_fire_chance(city, quarter, families)):
		burn(city, quarter, rng, tale)

# What is caught from the others: more from those on the same side of the town.
static func get_caught(city: City, quarter: Dictionary) -> float:
	var caught: float = 0.0
	for other: Dictionary in get_ill(city):
		if other != quarter:
			caught += EconomyBalance.QUARTER_FEVER_CAUGHT * (2.0 if other["side"] == quarter["side"] else 1.0) * (0.2 if is_shut(city, other) else 1.0)
	return caught * TownLaws.get_factor(city, "fever") * GreatWorks.get_factor(city, "fever", quarter["side"])

static func run_fever(city: City, quarter: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var before: int = int(tale["died"])
	var rate: float = EconomyBalance.QUARTER_FEVER_KILLS * TownLaws.get_factor(city, "fever_deaths")
	for livelihood: String in quarter["cohorts"]:
		take_sick(quarter["cohorts"][livelihood], rate, rng, tale)
	var dead: int = int(tale["died"]) - before
	quarter["dead"] = int(quarter.get("dead", 0)) + dead
	tale["fever"] = int(tale.get("fever", 0)) + dead
	quarter["fever"] = int(quarter["fever"]) - 1
	if int(quarter["fever"]) <= 0:
		quarter["shut"] = false
		if int(quarter["dead"]) >= EconomyBalance.QUARTER_REMEMBERED:
			var name: String = "the %s fever" % quarter["name"]
			city.settlement.record("fever_%d_%d" % [int(quarter["id"]), city.construction.day], "%s killed %d people" % [name.left(1).to_upper() + name.substr(1), int(quarter["dead"])])
			TownLaws.remember(city, "fever", name)

# The youngest die first, and of the grown the fewest.
static func take_sick(cohort: Dictionary, rate: float, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var families: int = TownQuarters.count_families(cohort)
	if families == 0:
		return
	var deaths: int = 0
	for stage: Array in cohort["stages"]:
		for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
			var taken: int = TownQuarters.draw(rng, int(stage[column]), rate * EconomyBalance.QUARTER_FEVER_AGES[column])
			stage[column] = int(stage[column]) - taken
			deaths += taken
	var adults: int = TownQuarters.draw(rng, maxi(0, families * 2 - int(cohort["lost"])), rate * EconomyBalance.QUARTER_FEVER_AGES[0])
	tale["died"] = int(tale["died"]) + deaths + adults
	QuarterLife.lose_adults(cohort, adults, rng, tale)

static func burn(city: City, quarter: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var share: float = maxf(0.01, pow(rng.randf(), 2.0) * EconomyBalance.QUARTER_FIRE_MOST * TownLaws.get_factor(city, "burn"))
	var homes: int = mini(int(quarter["homes"]), ceili(int(quarter["homes"]) * share))
	if homes <= 0:
		return
	quarter["homes"] = int(quarter["homes"]) - homes
	tale["burnt"] = int(tale.get("burnt", 0)) + homes
	quarter["burnt"] = {"day": city.construction.day, "homes": homes, "share": share}
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		for good: String in cohort["goods"].keys():
			var lost: float = TownQuarters.get_goods(cohort, good) * share * EconomyBalance.QUARTER_FIRE_GOODS
			TownQuarters.add_goods(cohort, good, -lost)
			QuarterLife.note(tale, "used", good, lost)
		cohort["hardship"] = float(cohort["hardship"]) + float(TownQuarters.count_families(cohort)) * share * EconomyBalance.QUARTER_FIRE_HARDSHIP
	if share >= EconomyBalance.QUARTER_FIRE_GREAT and homes >= EconomyBalance.QUARTER_REMEMBERED:
		var name: String = "the %s fire" % quarter["name"]
		city.settlement.record("fire_%d_%d" % [int(quarter["id"]), city.construction.day], "%s took %d homes" % [name.left(1).to_upper() + name.substr(1), homes])
		TownLaws.remember(city, "fire", name)

# How fresh its last fire is: 1 on the day, 0 once the ground has grown over.
static func get_scar(city: City, quarter: Dictionary) -> float:
	var burnt: Dictionary = quarter.get("burnt", {})
	if burnt.is_empty():
		return 0.0
	return clampf(1.0 - float(city.construction.day - int(burnt["day"])) / EconomyBalance.QUARTER_SCAR_DAYS, 0.0, 1.0)

static func is_smoking(city: City, quarter: Dictionary) -> bool:
	var burnt: Dictionary = quarter.get("burnt", {})
	return not burnt.is_empty() and city.construction.day - int(burnt["day"]) < EconomyBalance.QUARTER_SMOKE_DAYS

# --- What the player reads ------------------------------------------------------------------------------------------

static func describe(city: City, quarter: Dictionary) -> String:
	if not has_fever(quarter):
		return ""
	return "Fever is in the quarter: %d dead so far.%s" % [int(quarter.get("dead", 0)), " Its gates are shut." if is_shut(city, quarter) else ""]

# On the Overview: the worst fever whose gates still stand open, once it has killed enough to frighten people.
static func get_notices(city: City) -> Array[Dictionary]:
	var worst: Dictionary = {}
	for quarter: Dictionary in get_ill(city):
		if not is_shut(city, quarter) and not bool(quarter.get("answered", false)) and int(quarter.get("dead", 0)) > int(worst.get("dead", EconomyBalance.QUARTER_REMEMBERED - 1)):
			worst = quarter
	if worst.is_empty():
		return []
	return [{"kind": "card", "priority": 74, "title": "Fever in %s" % worst["name"], "tag": "%d dead" % int(worst["dead"]), "tone": "warning", "lines": [
		"It will go from there to the other quarters and the old town.",
		"Shut its gates and it spreads a fifth as fast. No food goes in either, and its families live on what they have."],
		"buttons": [
			{"text": "Shut its gates until it passes", "action": {"action": "quarters", "do": "shut", "id": int(worst["id"])}},
			{"text": "Leave them open", "action": {"action": "quarters", "do": "leave_open", "id": int(worst["id"])}}]}]

static func act(city: City, option: Dictionary) -> void:
	for quarter: Dictionary in TownQuarters.get_list(city):
		if int(quarter["id"]) == int(option.get("id", 0)) and has_fever(quarter):
			if str(option.get("do", "")) == "shut":
				quarter["shut"] = true
			quarter["answered"] = true
